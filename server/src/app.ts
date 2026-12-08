// خادم «قروب الأصدقاء»: HTTP (مصادقة Google، لوحة الإدارة) + WebSocket عادي (اللعب، الأصدقاء، الدردشة)
import { legalPage, homePage } from './legal.js';
import { TARGET_SCORES } from '../../shared/types/index.js';
import http from 'node:http';
import crypto from 'node:crypto';
import { WebSocketServer, WebSocket } from 'ws';
import { customAlphabet, nanoid } from 'nanoid';
import { z } from 'zod';
import { config } from './config.js';
import type { Db } from './db.js';
import { googleAuthUrl, exchangeAndVerify, type GoogleIdentity } from './google.js';
import { RoomManager, type Room, type RoomHub, type RoomOptions } from './rooms/manager.js';
import type { MatchResult } from './game-engine/match.js';
import { adminPage } from './adminPage.js';

const sha = (s: string) => crypto.createHash('sha256').update(s).digest('hex');
const tagGen = customAlphabet('0123456789', 6);
const SESSION_DAYS = 90;

export interface AppHandle { port: number; close(): Promise<void>; manager: RoomManager; db: Db }

type User = { id: string; playerTag: string; displayName: string; avatarUrl: string | null; role: string; email?: string };

export async function startApp(db: Db, port = 0, opts: { verify?: (code: string) => Promise<GoogleIdentity> } = {}): Promise<AppHandle> {
  const verify = opts.verify ?? ((c: string) => exchangeAndVerify(c));
  const log = (level: string, event: string, userId: string | null, data: any = {}) => {
    db.query('INSERT INTO server_logs(level,event,user_id,data) VALUES ($1,$2,$3,$4)', [level, event, userId, JSON.stringify(data)]).catch(() => {});
  };

  // ───────── المستخدمون والجلسات
  const publicUser = (r: any): User => ({ id: r.id, playerTag: r.player_tag, displayName: r.display_name, avatarUrl: r.avatar_url, role: r.role, email: r.email });
  async function upsertUser(g: { sub: string; email: string; name: string; picture: string | null }): Promise<User> {
    const ex = (await db.query('SELECT * FROM users WHERE google_sub=$1 OR email=$2', [g.sub, g.email])).rows[0];
    if (ex) {
      await db.query('UPDATE users SET google_sub=$1 WHERE id=$2', [g.sub, ex.id]);
      return publicUser(ex);
    }
    const id = nanoid(16);
    const role = config.adminEmail && g.email === config.adminEmail ? 'ADMIN' : 'USER';
    let tag = tagGen();
    for (let i = 0; i < 5; i++) {
      try {
        await db.query('INSERT INTO users(id,google_sub,email,player_tag,display_name,avatar_url,role) VALUES ($1,$2,$3,$4,$5,$6,$7)', [id, g.sub, g.email, tag, g.name.slice(0, 30), g.picture, role]);
        break;
      } catch (e: any) { if (i === 4) throw e; tag = tagGen(); }
    }
    await db.query('INSERT INTO player_stats(user_id) VALUES ($1) ON CONFLICT DO NOTHING', [id]);
    log('info', 'user.created', id);
    return publicUser((await db.query('SELECT * FROM users WHERE id=$1', [id])).rows[0]);
  }
  async function newSession(userId: string): Promise<string> {
    const token = crypto.randomBytes(32).toString('base64url');
    await db.query('INSERT INTO sessions(token_hash,user_id,expires_at) VALUES ($1,$2,now() + ($3 || \' days\')::interval)', [sha(token), userId, String(SESSION_DAYS)]);
    return token;
  }
  async function userByToken(token: string): Promise<(User & { banned: boolean }) | null> {
    if (!token) return null;
    const r = (await db.query('SELECT u.* FROM sessions s JOIN users u ON u.id=s.user_id WHERE s.token_hash=$1 AND s.expires_at>now()', [sha(token)])).rows[0];
    return r ? { ...publicUser(r), banned: r.banned } : null;
  }

  // ───────── الاتصال والحضور
  type Conn = { ws: WebSocket; user: User | null; alive: boolean; chatTimes: number[] };
  const conns = new Set<Conn>();
  const online = new Map<string, Set<Conn>>();
  const send = (ws: WebSocket, m: any) => { if (ws.readyState === WebSocket.OPEN) ws.send(JSON.stringify(m)); };
  const push = (userId: string, e: string, d: any) => online.get(userId)?.forEach(c => send(c.ws, { t: 'evt', e, d }));
  const isOnline = (id: string) => (online.get(id)?.size ?? 0) > 0;

  // ───────── الغرف
  const roomMembers = (room: Room) => [...room.players.filter(p => !(p as any).isBot).map(p => p.id), ...room.spectators.map(s => s.id)];
  const hub: RoomHub = {
    broadcastLobby: (room) => roomMembers(room).forEach(id => push(id, 'room:lobby', manager.lobbyState(room, config.publicUrl))),
    sendTo: (id, e, d) => push(id, e, d),
    broadcastRoom: (code, e, d) => { const r = manager.get(code); if (r) roomMembers(r).forEach(id => push(id, e, d)); },
    async persistMatchStart(room) {
      const id = nanoid(14);
      const layout = room.opts.maxPlayers === 2 ? '1v1' : '2v2';
      await db.query('INSERT INTO matches(id,room_code,mode,layout) VALUES ($1,$2,$3,$4)', [id, room.code, room.opts.system, layout]);
      for (let i = 0; i < room.players.length; i++) {
        const p = room.players[i]; if ((p as any).isBot) continue;
        await db.query('INSERT INTO match_players(match_id,user_id,seat) VALUES ($1,$2,$3)', [id, p.id, i]);
      }
      return id;
    },
    persistMatchEnd: (room, result) => finalizeMatch(room.matchDbId!, result),
    persistSnapshot: async (id, json) => { await db.query('INSERT INTO match_snapshots(match_id,json) VALUES ($1,$2) ON CONFLICT (match_id) DO UPDATE SET json=$2, updated_at=now()', [id, json]); },
    listUnfinished: async () => (await db.query("SELECT s.match_id AS id, s.json FROM match_snapshots s JOIN matches m ON m.id=s.match_id WHERE m.ended_at IS NULL AND s.updated_at > now() - interval '24 hours'")).rows as { id: string; json: string }[],
    loadSnapshot: async (id) => (await db.query('SELECT json FROM match_snapshots WHERE match_id=$1', [id])).rows[0]?.json ?? null,
  };
  const manager = new RoomManager(hub);

  async function finalizeMatch(matchId: string, result: MatchResult) {
    await db.query('UPDATE matches SET ended_at=now(), winner_id=$2, win_reason=$3, result=$4 WHERE id=$1', [matchId, result.winnerId, result.winReason, JSON.stringify(result)]);
    for (const p of result.players) {
      if (p.id.startsWith('bot-')) continue;
      await db.query('UPDATE match_players SET final_score=$3, pips_left=$4, result=$5 WHERE match_id=$1 AND user_id=$2', [matchId, p.id, p.finalScore, p.pipsLeft, p.result]);
      const win = p.result === 'WIN';
      const xp = (win ? 100 : p.result === 'QUIT' ? 0 : 25) + Math.min(p.finalScore, 100);
      const st = (await db.query('SELECT * FROM player_stats WHERE user_id=$1', [p.id])).rows[0] ?? { xp: 0, win_streak: 0, best_win_streak: 0 };
      const streak = win ? st.win_streak + 1 : 0;
      await db.query(
        `INSERT INTO player_stats(user_id,xp,level,matches_played,wins,losses,win_streak,best_win_streak,total_points)
         VALUES ($1,$2,$3,1,$4,$5,$6,$7,$8)
         ON CONFLICT (user_id) DO UPDATE SET xp=player_stats.xp+$2, level=1+((player_stats.xp+$2)/250), matches_played=player_stats.matches_played+1,
           wins=player_stats.wins+$4, losses=player_stats.losses+$5, win_streak=$6, best_win_streak=GREATEST(player_stats.best_win_streak,$6), total_points=player_stats.total_points+$8`,
        [p.id, xp, 1 + Math.floor((st.xp + xp) / 250), win ? 1 : 0, win ? 0 : 1, streak, Math.max(st.best_win_streak, streak), p.finalScore]);
    }
    for (const r of result.rounds) {
      await db.query('INSERT INTO round_log(match_id,round_no,starter_seat,turn_order,end_reason,winner_side,points,remaining_pips,scores_after) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)',
        [matchId, r.roundNo, r.starterSeat, JSON.stringify(r.turnOrder), r.endReason, r.winnerSide, r.points, JSON.stringify(r.remainingPips), JSON.stringify(r.scoresAfter)]);
    }
    log('info', 'match.ended', null, { matchId, winner: result.winnerId, reason: result.winReason });
  }

  // ───────── العلاقات
  const pair = (a: string, b: string) => [a, b].sort().join('|');
  const blockedEither = async (a: string, b: string) => (await db.query('SELECT 1 FROM blocks WHERE (blocker=$1 AND blocked=$2) OR (blocker=$2 AND blocked=$1)', [a, b])).rows.length > 0;
  const areFriends = async (a: string, b: string) => (await db.query("SELECT 1 FROM friendships WHERE status='ACCEPTED' AND ((requester=$1 AND addressee=$2) OR (requester=$2 AND addressee=$1))", [a, b])).rows.length > 0;
  async function friendsList(uid: string) {
    const rows = (await db.query(
      `SELECT f.status, f.requester, f.addressee, u.id, u.player_tag, u.display_name, u.avatar_url
       FROM friendships f JOIN users u ON u.id = CASE WHEN f.requester=$1 THEN f.addressee ELSE f.requester END
       WHERE f.requester=$1 OR f.addressee=$1`, [uid])).rows;
    return rows.map(r => ({
      id: r.id, playerTag: r.player_tag, displayName: r.display_name, avatarUrl: r.avatar_url,
      status: r.status === 'ACCEPTED' ? 'friend' : (r.requester === uid ? 'sent' : 'incoming'), online: isOnline(r.id),
    }));
  }
  const statsOf = async (uid: string) => {
    const s = (await db.query('SELECT * FROM player_stats WHERE user_id=$1', [uid])).rows[0] ?? {};
    return { xp: s.xp ?? 0, level: s.level ?? 1, matchesPlayed: s.matches_played ?? 0, wins: s.wins ?? 0, losses: s.losses ?? 0, winStreak: s.win_streak ?? 0, bestWinStreak: s.best_win_streak ?? 0, totalPoints: s.total_points ?? 0 };
  };

  // ───────── معالجة رسائل WebSocket
  const roomOpts = z.object({
    name: z.string().min(1).max(30).default('غرفة'), system: z.enum(['draw', 'block']).default('draw'),
    maxPlayers: z.union([z.literal(2), z.literal(4)]).default(2), isPrivate: z.boolean().default(true),
    turnSeconds: z.number().int().min(0).max(120).default(30),
    // قيم ثابتة فقط (D-10): أي رقم خارج القائمة يُرفض
    targetScore: z.number().refine(v => (TARGET_SCORES as readonly number[]).includes(v), 'هدف النقاط غير مسموح').default(100),
    allowSpectators: z.boolean().default(false), autoStart: z.boolean().default(false),
    bots: z.number().int().min(0).max(3).default(0),
  }).strict();
  const tileSchema = z.tuple([z.number().int().min(0).max(6), z.number().int().min(0).max(6)]);
  const asPlayer = (u: User) => ({ id: u.id, username: u.playerTag, displayName: u.displayName });
  const roomOf = (uid: string) => [...manager.rooms.values()].find(r => r.players.some(p => p.id === uid) || r.spectators.some(s => s.id === uid));
  const QUICK = new Set(['أحسنت!', 'لعبة حلوة', 'استعجل شوي', 'يا سلام', 'حظ أوفر', 'مرة ثانية؟', 'شكراً']);
  const REACT = new Set(['👏', '😂', '🔥', '😮', '👍', '😢']);

  async function handle(c: Conn, m: any): Promise<any> {
    const u = c.user!;
    switch (m.t) {
      case 'me': return { user: u, stats: await statsOf(u.id) };
      case 'profile:update': {
        const p = z.object({ displayName: z.string().min(1).max(30).optional(), avatarUrl: z.string().url().max(300).nullable().optional() }).parse(m);
        if (p.displayName !== undefined) await db.query('UPDATE users SET display_name=$2 WHERE id=$1', [u.id, p.displayName.trim()]);
        if (p.avatarUrl !== undefined) await db.query('UPDATE users SET avatar_url=$2 WHERE id=$1', [u.id, p.avatarUrl]);
        const r = (await db.query('SELECT * FROM users WHERE id=$1', [u.id])).rows[0]; c.user = publicUser(r); return { user: c.user };
      }
      case 'history': {
        const rows = (await db.query(
          `SELECT m.id, m.mode, m.layout, m.started_at, m.ended_at, m.winner_id, mp.final_score, mp.result FROM match_players mp JOIN matches m ON m.id=mp.match_id
           WHERE mp.user_id=$1 AND m.ended_at IS NOT NULL ORDER BY m.ended_at DESC LIMIT 50`, [u.id])).rows;
        return { matches: rows };
      }
      case 'leaderboard': {
        // D-16: ترتيب حقيقي. الأكثر فوزاً، ثم الأعلى نسبة فوز، ثم الأكثر نقاطاً. المحظورون ومن لم يلعب خارج الترتيب.
        const rows = (await db.query(
          `SELECT u.id, u.display_name, u.avatar_url, s.level, s.matches_played, s.wins, s.total_points
           FROM player_stats s JOIN users u ON u.id=s.user_id
           WHERE u.banned=FALSE AND s.matches_played>=1
           ORDER BY s.wins DESC, (s.wins::float/s.matches_played) DESC, s.total_points DESC, u.created_at ASC LIMIT 100`)).rows;
        const list = rows.map((r: any, i: number) => ({ rank: i + 1, userId: r.id, displayName: r.display_name, avatarUrl: r.avatar_url, level: r.level, matchesPlayed: r.matches_played, wins: r.wins, totalPoints: r.total_points, isMe: r.id === u.id }));
        const top = list.slice(0, 50);
        const me = list.find((x: any) => x.isMe) ?? null;
        return { players: top, me };
      }
      case 'friends': return { friends: await friendsList(u.id) };
      case 'friend:add': {
        const tag = z.string().regex(/^\d{6}$/).parse(m.playerTag);
        const t = (await db.query('SELECT id FROM users WHERE player_tag=$1', [tag])).rows[0];
        if (!t) throw new Error('لا يوجد لاعب بهذا المعرف');
        if (t.id === u.id) throw new Error('لا يمكنك إضافة نفسك');
        if (await blockedEither(u.id, t.id)) throw new Error('لا يمكن إرسال الطلب');
        const rev = (await db.query('SELECT status FROM friendships WHERE requester=$1 AND addressee=$2', [t.id, u.id])).rows[0];
        if (rev) { await db.query("UPDATE friendships SET status='ACCEPTED' WHERE requester=$1 AND addressee=$2", [t.id, u.id]); push(t.id, 'friends:changed', {}); return { status: 'friend' }; }
        await db.query('INSERT INTO friendships(requester,addressee) VALUES ($1,$2) ON CONFLICT DO NOTHING', [u.id, t.id]);
        push(t.id, 'friend:request', { from: u }); return { status: 'sent' };
      }
      case 'friend:accept': {
        const r = await db.query("UPDATE friendships SET status='ACCEPTED' WHERE requester=$1 AND addressee=$2 AND status='PENDING' RETURNING 1", [m.userId, u.id]);
        if (!r.rows.length) throw new Error('لا يوجد طلب'); push(m.userId, 'friends:changed', {}); return {};
      }
      case 'friend:remove': {
        await db.query('DELETE FROM friendships WHERE (requester=$1 AND addressee=$2) OR (requester=$2 AND addressee=$1)', [u.id, String(m.userId)]); push(String(m.userId), 'friends:changed', {}); return {};
      }
      case 'block': {
        const id = String(m.userId); if (id === u.id) throw new Error('لا يمكنك حظر نفسك');
        const t = (await db.query('SELECT 1 FROM users WHERE id=$1', [id])).rows[0]; if (!t) throw new Error('المستخدم غير موجود');
        await db.query('INSERT INTO blocks(blocker,blocked) VALUES ($1,$2) ON CONFLICT DO NOTHING', [u.id, id]);
        await db.query('DELETE FROM friendships WHERE (requester=$1 AND addressee=$2) OR (requester=$2 AND addressee=$1)', [u.id, id]); return {};
      }
      case 'unblock': await db.query('DELETE FROM blocks WHERE blocker=$1 AND blocked=$2', [u.id, String(m.userId)]); return {};
      case 'blocks': return { blocked: (await db.query('SELECT u.id,u.display_name,u.player_tag FROM blocks b JOIN users u ON u.id=b.blocked WHERE b.blocker=$1', [u.id])).rows };
      case 'report': {
        const p = z.object({ userId: z.string().min(1), reason: z.string().min(2).max(60), details: z.string().max(500).optional() }).parse(m);
        if (p.userId === u.id) throw new Error('لا يمكنك الإبلاغ عن نفسك');
        const t = (await db.query('SELECT 1 FROM users WHERE id=$1', [p.userId])).rows[0]; if (!t) throw new Error('المستخدم غير موجود');
        await db.query('INSERT INTO reports(reporter,target,reason,details) VALUES ($1,$2,$3,$4)', [u.id, p.userId, p.reason, p.details ?? null]);
        log('warn', 'report.created', u.id, { target: p.userId, reason: p.reason }); return {};
      }
      case 'room:create': {
        if (roomOf(u.id)) throw new Error('أنت بالفعل في غرفة');
        const o = roomOpts.parse(m.opts ?? {}) as RoomOptions;
        const room = manager.create(asPlayer(u), o);
        return { lobby: manager.lobbyState(room, config.publicUrl) };
      }
      case 'room:join': {
        if (roomOf(u.id) && roomOf(u.id)!.code !== String(m.code).toUpperCase()) throw new Error('أنت بالفعل في غرفة أخرى');
        const room0 = manager.get(String(m.code ?? ''));
        if (room0 && await blockedEither(u.id, room0.hostId)) throw new Error('لا يمكن الانضمام');
        const { room, error } = manager.join(String(m.code ?? ''), asPlayer(u)); if (error || !room) throw new Error(error || 'خطأ');
        room.engine?.setConnected(u.id, true); hub.broadcastLobby(room);
        return { lobby: manager.lobbyState(room, config.publicUrl) };
      }
      case 'room:list': return { rooms: manager.findPublic() };
      case 'room:quick': { const room = manager.quickMatch(asPlayer(u), m.system === 'block' ? 'block' : 'draw', m.maxPlayers === 4 ? 4 : 2); hub.broadcastLobby(room); return { lobby: manager.lobbyState(room, config.publicUrl) }; }
      case 'room:leave': { manager.leave(String(m.code ?? ''), u.id); return {}; }
      case 'room:kick': { const e = manager.kick(String(m.code ?? ''), u.id, String(m.userId)); if (e) throw new Error(e); return {}; }
      case 'room:start': {
        const room = manager.get(String(m.code ?? '')); if (!room) throw new Error('الغرفة غير موجودة');
        const e = await manager.start(room, u.id); if (e) throw new Error(e); return {};
      }
      case 'room:invite': {
        const room = manager.get(String(m.code ?? '')); if (!room || !room.players.some(p => p.id === u.id)) throw new Error('لست في هذه الغرفة');
        const id = String(m.userId); if (!(await areFriends(u.id, id))) throw new Error('ليس صديقك');
        if (await blockedEither(u.id, id)) throw new Error('لا يمكن الدعوة');
        if (!isOnline(id)) throw new Error('الصديق غير متصل');
        push(id, 'room:invite', { code: room.code, from: u, roomName: room.opts.name }); return {};
      }
      case 'match:state': {
        const room = roomOf(u.id); const st = room?.engine?.stateForPlayer(u.id); if (!room || !st) throw new Error('لا مباراة');
        return { code: room.code, state: st };
      }
      case 'match:play': {
        const room = manager.get(String(m.code ?? '')); if (!room?.engine) throw new Error('لا مباراة');
        const tile = tileSchema.parse(m.tile); const side = z.enum(['left', 'right']).parse(m.side);
        const e = room.engine.play(u.id, tile, side, m.seq | 0); if (e) throw new Error(e); return {};
      }
      case 'match:draw': { const room = manager.get(String(m.code ?? '')); if (!room?.engine) throw new Error('لا مباراة'); const e = room.engine.draw(u.id, m.seq | 0); if (e) throw new Error(e); return {}; }
      case 'match:pass': { const room = manager.get(String(m.code ?? '')); if (!room?.engine) throw new Error('لا مباراة'); const e = room.engine.pass(u.id, m.seq | 0); if (e) throw new Error(e); return {}; }
      case 'match:rematch': { const e = manager.rematch(String(m.code ?? ''), u.id); if (e) throw new Error(e); return {}; }
      case 'chat:room': {
        const now = Date.now(); c.chatTimes = c.chatTimes.filter(t => now - t < 5000); if (c.chatTimes.length >= 6) throw new Error('رسائل كثيرة، انتظر قليلاً'); c.chatTimes.push(now);
        const room = manager.get(String(m.code ?? '')); if (!room || !room.players.some(p => p.id === u.id)) throw new Error('لست في هذه الغرفة');
        const kind = m.kind === 'quick' ? 'QUICK' : m.kind === 'emoji' ? 'EMOJI' : 'TEXT';
        const body = z.string().min(1).max(300).parse(m.body);
        if (kind === 'QUICK' && !QUICK.has(body)) throw new Error('رسالة غير معتمدة');
        if (kind === 'EMOJI' && !REACT.has(body)) throw new Error('رمز غير معتمد');
        await db.query('INSERT INTO chat_messages(scope,room_code,sender,kind,body) VALUES ($1,$2,$3,$4,$5)', ['ROOM', room.code, u.id, kind, body]);
        const msg = { from: u.displayName, fromId: u.id, body, kind: kind.toLowerCase(), at: Date.now(), code: room.code };
        for (const id of roomMembers(room)) { if (id !== u.id && await blockedEither(u.id, id)) continue; push(id, 'chat:message', msg); }
        return {};
      }
      case 'chat:dm': {
        const to = String(m.userId); const body = z.string().min(1).max(500).parse(m.body);
        if (!(await areFriends(u.id, to))) throw new Error('يمكنك مراسلة الأصدقاء فقط');
        if (await blockedEither(u.id, to)) throw new Error('لا يمكن إرسال الرسالة');
        await db.query('INSERT INTO chat_messages(scope,dm_pair,sender,body) VALUES ($1,$2,$3,$4)', ['DM', pair(u.id, to), u.id, body]);
        push(to, 'chat:dm', { from: u.displayName, fromId: u.id, body, at: Date.now() }); return {};
      }
      case 'chat:dm-history': {
        const other = String(m.userId); if (!(await areFriends(u.id, other))) throw new Error('ليس صديقك');
        const rows = (await db.query('SELECT sender,body,created_at FROM chat_messages WHERE scope=$1 AND dm_pair=$2 ORDER BY id DESC LIMIT 50', ['DM', pair(u.id, other)])).rows;
        return { messages: rows.reverse() };
      }
      case 'ping': return { now: Date.now() };
    }
    throw new Error('أمر غير معروف');
  }

  function onClose(c: Conn) {
    conns.delete(c);
    const u = c.user; if (!u) return;
    const set = online.get(u.id); set?.delete(c);
    if (set && set.size === 0) {
      online.delete(u.id);
      db.query('UPDATE users SET last_seen_at=now() WHERE id=$1', [u.id]).catch(() => {});
      for (const room of manager.rooms.values()) {
        const p = room.players.find(pp => pp.id === u.id); if (!p) continue;
        p.connected = false; room.engine?.setConnected(u.id, false); hub.broadcastLobby(room);
      }
      friendsList(u.id).then(fs => fs.filter(f => f.status === 'friend').forEach(f => push(f.id, 'friend:presence', { id: u.id, online: false }))).catch(() => {});
    }
  }

  async function onAuth(c: Conn, token: string) {
    const u = await userByToken(token);
    if (!u) { send(c.ws, { t: 'auth', ok: false, error: 'جلسة غير صالحة' }); return; }
    if (u.banned) { send(c.ws, { t: 'auth', ok: false, error: 'الحساب محظور' }); c.ws.close(); return; }
    c.user = u;
    if (!online.has(u.id)) online.set(u.id, new Set());
    const first = online.get(u.id)!.size === 0; online.get(u.id)!.add(c);
    send(c.ws, { t: 'auth', ok: true, user: u });
    // استعادة المباراة/الغرفة بعد إعادة الاتصال
    const room = roomOf(u.id);
    if (room) {
      const p = room.players.find(pp => pp.id === u.id); if (p) p.connected = true; room.engine?.setConnected(u.id, true);
      hub.broadcastLobby(room);
      const st = room.engine?.stateForPlayer(u.id);
      send(c.ws, { t: 'evt', e: 'room:resume', d: { lobby: manager.lobbyState(room, config.publicUrl), state: st ?? null } });
    }
    if (first) friendsList(u.id).then(fs => fs.filter(f => f.status === 'friend').forEach(f => push(f.id, 'friend:presence', { id: u.id, online: true }))).catch(() => {});
  }

  // ───────── HTTP
  const readBody = (req: http.IncomingMessage) => new Promise<string>((res) => { let b = ''; req.on('data', d => { b += d; if (b.length > 1e5) req.destroy(); }); req.on('end', () => res(b)); });
  const json = (res: http.ServerResponse, code: number, o: any) => { res.writeHead(code, { 'content-type': 'application/json; charset=utf-8' }); res.end(JSON.stringify(o)); };
  const page = (res: http.ServerResponse, code: number, body: string) => { res.writeHead(code, { 'content-type': 'text/html; charset=utf-8' }); res.end(`<!doctype html><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><body style="background:#12110d;color:#f1e7d2;font-family:sans-serif;text-align:center;padding:48px" dir=rtl>${body}`); };
  async function adminUser(req: http.IncomingMessage) {
    const t = (req.headers.authorization || '').replace(/^Bearer /, ''); const u = await userByToken(t);
    return u && u.role === 'ADMIN' && !u.banned ? u : null;
  }

  const server = http.createServer(async (req, res) => {
    try {
      const url = new URL(req.url || '/', 'http://x');
      const p = url.pathname;
      if (p === '/privacy' || p === '/terms') { res.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'public, max-age=300' }); res.end(legalPage(p === '/privacy' ? 'privacy' : 'terms', config.publicUrl)); return; }
      if (p === '/') { res.writeHead(200, { 'content-type': 'text/html; charset=utf-8', 'cache-control': 'public, max-age=300' }); res.end(homePage(config.publicUrl)); return; }
      if (p === '/health') return json(res, 200, { ok: true, rooms: manager.rooms.size, online: online.size });
      if (p === '/auth/flow' && req.method === 'POST') {
        if (!config.googleClientId) return json(res, 503, { error: 'تسجيل Google غير مهيأ على الخادم' });
        const state = crypto.randomBytes(24).toString('base64url');
        await db.query('DELETE FROM auth_flows WHERE created_at < now() - interval \'15 minutes\'');
        await db.query('INSERT INTO auth_flows(state) VALUES ($1)', [state]);
        return json(res, 200, { state, url: googleAuthUrl(state) });
      }
      if (p === '/auth/flow/poll') {
        const state = url.searchParams.get('state') || '';
        const r = (await db.query('SELECT token,error,created_at FROM auth_flows WHERE state=$1 AND created_at > now() - interval \'15 minutes\'', [state])).rows[0];
        if (!r) return json(res, 404, { status: 'expired' });
        if (r.error) { await db.query('DELETE FROM auth_flows WHERE state=$1', [state]); return json(res, 200, { status: 'error', error: r.error }); }
        if (!r.token) return json(res, 200, { status: 'pending' });
        await db.query('DELETE FROM auth_flows WHERE state=$1', [state]); // تُسلَّم مرة واحدة
        return json(res, 200, { status: 'done', token: r.token });
      }
      if (p === '/auth/google/callback') {
        const state = url.searchParams.get('state') || ''; const code = url.searchParams.get('code') || '';
        const flow = (await db.query('SELECT 1 FROM auth_flows WHERE state=$1 AND token IS NULL', [state])).rows[0];
        if (!flow) return page(res, 400, '<h2>انتهت صلاحية الطلب</h2><p>ارجع للتطبيق وحاول مرة أخرى.</p>');
        if (!code) { await db.query('UPDATE auth_flows SET error=$2 WHERE state=$1', [state, 'ألغيت العملية']); return page(res, 200, '<h2>ألغيت العملية</h2>'); }
        try {
          const g = await verify(code); const u = await upsertUser(g);
          if ((await db.query('SELECT banned FROM users WHERE id=$1', [u.id])).rows[0]?.banned) throw new Error('الحساب محظور');
          const token = await newSession(u.id); await db.query('UPDATE auth_flows SET token=$2 WHERE state=$1', [state, token]);
          log('info', 'auth.google', u.id); return page(res, 200, '<h2>تم تسجيل الدخول ✔</h2><p>ارجع إلى تطبيق «قروب الأصدقاء».</p>');
        } catch (e: any) {
          log('warn', 'auth.google.failed', null, { error: String(e.message).slice(0, 120) });
          await db.query('UPDATE auth_flows SET error=$2 WHERE state=$1', [state, 'فشل التحقق من حساب Google']);
          return page(res, 400, '<h2>فشل تسجيل الدخول</h2><p>ارجع للتطبيق وحاول مرة أخرى.</p>');
        }
      }
      if (p === '/auth/test-login' && req.method === 'POST' && config.allowTestLogin) {
        const b = JSON.parse((await readBody(req)) || '{}');
        const u = await upsertUser({ sub: 'test-' + b.name, email: `${b.name}@test.invalid`, name: b.name, picture: null });
        if (b.admin) await db.query("UPDATE users SET role='ADMIN' WHERE id=$1", [u.id]);
        return json(res, 200, { token: await newSession(u.id), user: u });
      }
      if (p === '/auth/logout' && req.method === 'POST') {
        const t = (req.headers.authorization || '').replace(/^Bearer /, ''); if (t) await db.query('DELETE FROM sessions WHERE token_hash=$1', [sha(t)]); return json(res, 200, {});
      }
      if (p === '/admin' || p === '/admin/') { res.writeHead(200, { 'content-type': 'text/html; charset=utf-8' }); return res.end(adminPage()); }
      if (p.startsWith('/admin/api/')) {
        const a = await adminUser(req); if (!a) return json(res, 403, { error: 'ممنوع' });
        if (p === '/admin/api/users') return json(res, 200, { users: (await db.query('SELECT u.id,u.player_tag,u.display_name,u.email,u.role,u.banned,u.last_seen_at,u.created_at,s.matches_played,s.wins FROM users u LEFT JOIN player_stats s ON s.user_id=u.id ORDER BY u.created_at DESC LIMIT 200')).rows.map(r => ({ ...r, online: isOnline(r.id) })) });
        if (p === '/admin/api/logs') return json(res, 200, { logs: (await db.query('SELECT id,ts,level,event,user_id,data FROM server_logs ORDER BY id DESC LIMIT 200')).rows });
        if (p === '/admin/api/reports') return json(res, 200, { reports: (await db.query('SELECT r.id,r.reason,r.details,r.status,r.created_at,r.reporter,r.target,ut.display_name AS target_name FROM reports r JOIN users ut ON ut.id=r.target ORDER BY r.id DESC LIMIT 200')).rows });
        if (p === '/admin/api/stats') return json(res, 200, { users: +(await db.query('SELECT count(*) FROM users')).rows[0].count, matches: +(await db.query('SELECT count(*) FROM matches')).rows[0].count, rooms: manager.rooms.size, online: online.size });
        if (req.method === 'POST') {
          const b = JSON.parse((await readBody(req)) || '{}');
          if (p === '/admin/api/ban') {
            if (b.userId === a.id) return json(res, 400, { error: 'لا يمكنك حظر نفسك' });
            await db.query('UPDATE users SET banned=$2 WHERE id=$1', [String(b.userId), !!b.banned]);
            if (b.banned) { await db.query('DELETE FROM sessions WHERE user_id=$1', [String(b.userId)]); online.get(String(b.userId))?.forEach(c => c.ws.close()); }
            log('warn', b.banned ? 'admin.ban' : 'admin.unban', a.id, { target: b.userId }); return json(res, 200, {});
          }
          if (p === '/admin/api/report-resolve') { await db.query("UPDATE reports SET status='RESOLVED' WHERE id=$1", [+b.id]); log('info', 'admin.report.resolve', a.id, { id: b.id }); return json(res, 200, {}); }
        }
      }
      json(res, 404, { error: 'not found' });
    } catch (e: any) { log('error', 'http.error', null, { error: String(e.message).slice(0, 200) }); json(res, 500, { error: 'خطأ في الخادم' }); }
  });

  const wss = new WebSocketServer({ server, path: '/ws', maxPayload: 16 * 1024 });
  wss.on('connection', (ws) => {
    const c: Conn = { ws, user: null, alive: true, chatTimes: [] }; conns.add(c);
    ws.on('pong', () => { c.alive = true; });
    const authTimer = setTimeout(() => { if (!c.user) ws.close(); }, 10000);
    ws.on('message', async (raw) => {
      let m: any; try { m = JSON.parse(String(raw)); } catch { return; }
      if (m.t === 'auth') { await onAuth(c, String(m.token || '')).catch(() => send(ws, { t: 'auth', ok: false, error: 'خطأ' })); return; }
      if (!c.user) { send(ws, { t: 'res', rid: m.rid, ok: false, error: 'سجّل الدخول أولاً' }); return; }
      try { const data = await handle(c, m); send(ws, { t: 'res', rid: m.rid, ok: true, data }); }
      catch (e: any) { send(ws, { t: 'res', rid: m.rid, ok: false, error: e instanceof z.ZodError ? 'بيانات غير صالحة' : String(e.message || e) }); }
    });
    ws.on('close', () => { clearTimeout(authTimer); onClose(c); });
    ws.on('error', () => {});
  });
  const hb = setInterval(() => { for (const c of conns) { if (!c.alive) { c.ws.terminate(); continue; } c.alive = false; c.ws.ping(); } }, 20000);

  const rest = await manager.restoreAll();
  if (rest.restored.length || rest.failed.length) { console.log('match restore:', JSON.stringify(rest)); log('info', 'match_restore', null, rest); }
  await new Promise<void>(r => server.listen(port, r));
  const actual = (server.address() as any).port as number;
  return {
    port: actual, manager, db,
    close: async () => { clearInterval(hb); for (const r of manager.rooms.values()) r.engine?.dispose(); for (const c of conns) c.ws.terminate(); wss.close(); await new Promise<void>(r => server.close(() => r())); },
  };
}
