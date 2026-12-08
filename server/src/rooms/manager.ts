// إدارة الغرف والمباريات الحية في الذاكرة + استعادة من قاعدة البيانات
import { customAlphabet } from 'nanoid';
import { MatchEngine, type EngineEvents, type MatchResult } from '../game-engine/match.js';
import { makeRules } from '../../../shared/game-rules/index.js';
import type { GameSystem, RuleSet, MatchStateForPlayer } from '../../../shared/types/index.js';
import { isBotId, makeBot, planBotAction } from '../bots/bot.js';

const genCode = customAlphabet('ABCDEFGHJKMNPQRSTUVWXYZ23456789', 6);

export interface LobbyPlayer { id: string; username: string; displayName: string; seat: number; isHost: boolean; connected: boolean }
export interface RoomOptions {
  name: string; system: GameSystem; maxPlayers: 2 | 4; isPrivate: boolean;
  turnSeconds: number; targetScore: number; allowSpectators: boolean; autoStart: boolean;
  bots?: number;
}
export interface Room {
  code: string; hostId: string; status: 'lobby' | 'playing'; opts: RoomOptions;
  players: { id: string; username: string; displayName: string; connected: boolean; isBot?: boolean }[];
  spectators: { id: string; displayName: string }[];
  engine: MatchEngine | null; matchDbId: string | null;
  createdAt: number;
}

export interface RoomHub {
  broadcastLobby(room: Room): void;
  sendTo(userId: string, event: string, payload: any): void;
  broadcastRoom(code: string, event: string, payload: any): void;
  persistMatchStart(room: Room): Promise<string>;
  persistMatchEnd(room: Room, result: MatchResult): Promise<void>;
  persistSnapshot(matchDbId: string, json: string): Promise<void>;
  loadSnapshot(matchDbId: string): Promise<string | null>;
  listUnfinished(): Promise<{ id: string; json: string }[]>;
}

export class RoomManager {
  rooms = new Map<string, Room>();
  constructor(private hub: RoomHub) {}

  /** يبني القواعد ويتحقق منها (يرمي RulesError لقيمة غير مسموحة، منها هدف خارج القائمة الثابتة) */
  private rulesFor(opts: RoomOptions): RuleSet {
    return makeRules({ system: opts.system, playerCount: opts.maxPlayers, targetScore: opts.targetScore, turnSeconds: opts.turnSeconds });
  }

  create(host: { id: string; username: string; displayName: string }, opts: RoomOptions): Room {
    this.rulesFor(opts); // يرفض الإعدادات غير الصالحة قبل إنشاء الغرفة
    let code = genCode();
    while (this.rooms.has(code)) code = genCode();
    const room: Room = {
      code, hostId: host.id, status: 'lobby', opts,
      players: [{ ...host, connected: true }], spectators: [],
      engine: null, matchDbId: null, createdAt: Date.now(),
    };
    // اللعب الفردي: تعبئة المقاعد المتبقية ببوتات محلية
    const bots = Math.min(opts.bots ?? 0, opts.maxPlayers - 1);
    for (let i = 0; i < bots; i++) room.players.push(makeBot(code, i));
    this.rooms.set(code, room);
    if (opts.autoStart && room.players.length === opts.maxPlayers && room.players.length >= 2) {
      setTimeout(() => { if (room.status === 'lobby') this.start(room, room.hostId); }, 300);
    }
    return room;
  }

  join(code: string, user: { id: string; username: string; displayName: string }): { room?: Room; error?: string; spectator?: boolean } {
    const room = this.rooms.get(code.toUpperCase());
    if (!room) return { error: 'الغرفة غير موجودة' };
    const existing = room.players.find(p => p.id === user.id);
    if (existing) { existing.connected = true; return { room }; }
    if (room.status === 'playing') {
      // استعادة مقعد لاعب منقطع؟ المقاعد تُدار في engine عبر rejoin
      if (room.opts.allowSpectators) { room.spectators.push({ id: user.id, displayName: user.displayName }); return { room, spectator: true }; }
      return { error: 'المباراة جارية' };
    }
    if (room.players.length >= room.opts.maxPlayers) return { error: 'الغرفة ممتلئة' };
    room.players.push({ ...user, connected: true });
    if (room.opts.autoStart && room.players.length === room.opts.maxPlayers) this.start(room, room.hostId);
    return { room };
  }

  leave(code: string, userId: string) {
    const room = this.rooms.get(code.toUpperCase());
    if (!room) return;
    room.spectators = room.spectators.filter(s => s.id !== userId);
    if (room.status === 'lobby') {
      room.players = room.players.filter(p => p.id !== userId);
      if (room.hostId === userId) room.hostId = room.players[0]?.id ?? '';
      if (room.players.length === 0) { this.rooms.delete(room.code); return; }
    } else if (room.engine) {
      room.engine.quit(userId);
      room.players = room.players.filter(p => p.id !== userId);
    }
    this.hub.broadcastLobby(room);
  }

  kick(code: string, hostId: string, userId: string): string | null {
    const room = this.rooms.get(code.toUpperCase());
    if (!room) return 'الغرفة غير موجودة';
    if (room.hostId !== hostId) return 'المضيف فقط يمكنه الطرد';
    if (userId === hostId) return 'لا يمكنك طرد نفسك';
    if (room.status !== 'lobby') return 'لا يمكن الطرد أثناء المباراة';
    room.players = room.players.filter(p => p.id !== userId);
    this.hub.sendTo(userId, 'room:kicked', { code: room.code });
    this.hub.broadcastLobby(room);
    return null;
  }

  async start(room: Room, byUserId: string): Promise<string | null> {
    if (room.status !== 'lobby') return 'المباراة بدأت';
    if (room.hostId !== byUserId && !room.opts.autoStart) return 'المضيف فقط يبدأ';
    if (room.players.length < 2) return 'يلزم لاعبان على الأقل';
    if (room.players.length < room.opts.maxPlayers && room.opts.autoStart && room.hostId !== byUserId) return 'الغرفة لم تكتمل';
    const rules = this.rulesFor(room.opts);
    room.matchDbId = await this.hub.persistMatchStart(room);
    const events = this.makeEvents(room);
    room.engine = new MatchEngine(room.matchDbId!, room.players.map(p => ({ id: p.id, username: p.username, displayName: p.displayName, avatarUrl: null })), rules, events);
    room.status = 'playing';
    this.hub.broadcastRoom(room.code, 'match:started', { code: room.code });
    this.hub.broadcastLobby(room);
    return null;
  }

  /** مستمعو المحرك: بث الحالة، البوتات، حفظ اللقطة (مع بيانات الغرفة لاستعادتها بعد إعادة تشغيل الخادم)، نهاية المباراة */
  private makeEvents(room: Room): EngineEvents {
    return {
      onState: (pid, state) => {
        this.hub.sendTo(pid, 'match:state', state);
        if (isBotId(pid)) this.scheduleBotTurn(room, pid, state);
      },
      onNotice: (text) => this.hub.broadcastRoom(room.code, 'match:notice', text),
      onSnapshot: (json) => {
        if (!room.matchDbId) return;
        const env = {
          fgRoom: 1,
          room: {
            code: room.code, hostId: room.hostId, opts: room.opts,
            players: room.players.map(p => ({ id: p.id, username: p.username, displayName: p.displayName, isBot: !!p.isBot })),
          },
          engine: json,
        };
        this.hub.persistSnapshot(room.matchDbId, JSON.stringify(env)).catch(() => {});
      },
      onEnd: (result) => {
        this.hub.persistMatchEnd(room, result).catch(() => {});
        this.hub.broadcastRoom(room.code, 'match:ended', result);
      },
    };
  }

  /** عند إقلاع الخادم: يعيد المباريات غير المنتهية من لقطاتها. أي لقطة تالفة تُتخطى بأمان ولا تُحذف ولا توقف الإقلاع */
  async restoreAll(): Promise<{ restored: string[]; failed: { id: string; reason: string }[] }> {
    const restored: string[] = []; const failed: { id: string; reason: string }[] = [];
    let rows: { id: string; json: string }[] = [];
    try { rows = await this.hub.listUnfinished(); } catch (e: any) { return { restored, failed: [{ id: '*', reason: 'تعذر قراءة اللقطات: ' + String(e?.message ?? e) }] }; }
    for (const row of rows) {
      try {
        const env = JSON.parse(row.json);
        if (!env || env.fgRoom !== 1 || typeof env.engine !== 'string' || !env.room) throw new Error('لقطة بلا بيانات غرفة');
        const r = env.room;
        if (typeof r.code !== 'string' || !/^[A-Z0-9]{4,10}$/.test(r.code)) throw new Error('كود غرفة غير صالح');
        if (this.rooms.has(r.code)) throw new Error('الغرفة موجودة مسبقاً');
        if (!Array.isArray(r.players) || r.players.length < 2 || r.players.some((p: any) => typeof p?.id !== 'string')) throw new Error('لاعبون غير صالحين');
        const room: Room = {
          code: r.code, hostId: String(r.hostId ?? r.players[0].id), status: 'playing', opts: r.opts,
          players: r.players.map((p: any) => ({ id: p.id, username: String(p.username ?? ''), displayName: String(p.displayName ?? ''), connected: !!p.isBot, isBot: !!p.isBot })),
          spectators: [], engine: null, matchDbId: row.id, createdAt: Date.now(),
        };
        this.rulesFor(room.opts); // يتحقق من القواعد
        const engine = MatchEngine.restore(row.id, env.engine, this.makeEvents(room));
        const ids = room.players.map(p => p.id).join(',');
        if (!engine.playerIds().every(i => room.players.some(p => p.id === i)) || engine.playerIds().length !== room.players.length) { engine.dispose(); throw new Error('لاعبو اللقطة لا يطابقون الغرفة ' + ids); }
        room.engine = engine;
        this.rooms.set(room.code, room);
        restored.push(room.code);
        engine.kick();
      } catch (e: any) {
        failed.push({ id: row.id, reason: String(e?.message ?? e) });
      }
    }
    return { restored, failed };
  }

  // جدولة حركة بوت بعد مهلة قصيرة، مع منع تكرار الحركة لنفس الحالة
  private botSeq = new Map<string, number>();
  private botHandled = new Map<string, string>();
  private scheduleBotTurn(room: Room, botId: string, state: MatchStateForPlayer) {
    if (state.status !== 'playing' || state.currentTurnSeat !== state.yourSeat) return;
    const key = `${state.roundNo}:${state.board.length}:${state.boneyardCount}:${state.yourHand.length}:${state.currentTurnSeat}`;
    if (this.botHandled.get(botId) === key) return;
    this.botHandled.set(botId, key);
    const delay = process.env.BOT_FAST === '1' ? 5 : 900 + Math.floor(Math.random() * 1100);
    setTimeout(() => {
      const engine = room.engine;
      if (!engine || engine.isFinished() || room.status !== 'playing') return;
      const seq = (this.botSeq.get(botId) ?? 0) + 1;
      this.botSeq.set(botId, seq);
      const action = planBotAction(state, state.rules);
      if (action.type === 'play') engine.play(botId, action.tile, action.side, seq);
      else if (action.type === 'draw') engine.draw(botId, seq);
      else engine.pass(botId, seq);
    }, delay);
  }

  rematch(code: string, userId: string): string | null {
    const room = this.rooms.get(code.toUpperCase());
    if (!room || !room.engine?.isFinished()) return 'لا مباراة منتهية';
    room.status = 'lobby';
    room.engine = null;
    this.hub.broadcastLobby(room);
    return null;
  }

  findPublic(): { code: string; name: string; system: string; players: number; maxPlayers: number; targetScore: number; isPrivate: boolean; status: string }[] {
    return [...this.rooms.values()]
      .filter(r => !r.opts.isPrivate && r.status === 'lobby')
      .map(r => ({ code: r.code, name: r.opts.name, system: r.opts.system, players: r.players.length, maxPlayers: r.opts.maxPlayers, targetScore: r.opts.targetScore ?? 100, isPrivate: false, status: r.status }));
  }

  quickMatch(user: { id: string; username: string; displayName: string }, system: GameSystem = 'draw', maxPlayers: 2 | 4 = 2): Room {
    const open = [...this.rooms.values()].find(r =>
      !r.opts.isPrivate && r.status === 'lobby' && r.opts.system === system && r.opts.maxPlayers === maxPlayers &&
      r.opts.autoStart && r.players.length < r.opts.maxPlayers &&
      !r.players.some(p => p.id === user.id));
    if (open) { this.join(open.code, user); return open; }
    return this.create(user, {
      name: `مباراة سريعة`, system, maxPlayers,
      isPrivate: false, turnSeconds: 30, targetScore: 100,
      allowSpectators: true, autoStart: true,
    });
  }

  lobbyState(room: Room, inviteBase: string) {
    return {
      code: room.code, name: room.opts.name, system: room.opts.system, targetScore: room.opts.targetScore, turnSeconds: room.opts.turnSeconds, status: room.status,
      isPrivate: room.opts.isPrivate, maxPlayers: room.opts.maxPlayers, hostId: room.hostId,
      inviteUrl: `${inviteBase}/room/${room.code}`,
      players: room.players.map((p, i) => ({ id: p.id, username: p.username, displayName: p.displayName, seat: i, isHost: p.id === room.hostId, connected: p.connected, isBot: !!p.isBot })),
    };
  }

  get(code: string) { return this.rooms.get(code.toUpperCase()); }
  countOpen() { return [...this.rooms.values()].filter(r => r.status === 'lobby').length; }
  countPlaying() { return [...this.rooms.values()].filter(r => r.status === 'playing').length; }
}
