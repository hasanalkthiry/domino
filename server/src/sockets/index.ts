// طبقة Socket.IO: مصادقة، عضوية الغرف، تمرير الحركات للمحرك، الدردشة
import type { Server, Socket } from 'socket.io';
import { resolveToken } from '../auth/session.js';
import { RoomManager, type RoomHub, type Room } from '../rooms/manager.js';
import { prisma } from '../database/prisma.js';
import { config } from '../config.js';
import { z } from 'zod';

const onlineUsers = new Map<string, Set<string>>(); // userId -> socketIds
export const isOnline = (id: string) => onlineUsers.has(id) && onlineUsers.get(id)!.size > 0;
export const onlineCount = () => [...onlineUsers.values()].filter(s => s.size > 0).length;

const chatRate = new Map<string, number[]>();
function chatAllowed(userId: string): boolean {
  const now = Date.now();
  const arr = (chatRate.get(userId) || []).filter(t => now - t < 5000);
  if (arr.length >= 4) return false;
  arr.push(now); chatRate.set(userId, arr);
  return true;
}

export function setupSockets(io: Server): RoomManager {
  const hub: RoomHub = {
    broadcastLobby: (room) => io.to(`room:${room.code}`).emit('room:update', manager.lobbyState(room, config.clientOrigin)),
    sendTo: (userId, event, payload) => { onlineUsers.get(userId)?.forEach(sid => io.to(sid).emit(event, payload)); },
    broadcastRoom: (code, event, payload) => io.to(`room:${code}`).emit(event, payload),
    persistMatchStart: async (room) => {
      const m = await prisma.match.create({
        data: {
          roomCode: room.code, mode: room.opts.mode, playerCount: room.players.length,
          rulesJson: JSON.stringify({ targetScore: room.opts.targetScore, turnSeconds: room.opts.turnSeconds }),
          players: { create: room.players.map((p, i) => ({ p, i })).filter(x => !x.p.isBot).map(x => ({ userId: x.p.id, seat: x.i })) },
        },
      });
      return m.id;
    },
    persistMatchEnd: async (room, result) => {
      if (!room.matchDbId) return;
      await finalizeMatch(room.matchDbId, result);
    },
    persistSnapshot: async (matchDbId, json) => {
      await prisma.matchSnapshot.upsert({ where: { matchId: matchDbId }, create: { matchId: matchDbId, stateJson: json }, update: { stateJson: json } });
    },
    loadSnapshot: async (matchDbId) => (await prisma.matchSnapshot.findUnique({ where: { matchId: matchDbId } }))?.stateJson ?? null,
  };
  const manager = new RoomManager(hub);

  io.use(async (socket, next) => {
    const token = socket.handshake.auth?.token;
    const user = token ? await resolveToken(token) : null;
    if (!user) return next(new Error('unauthorized'));
    (socket.data as any).user = user;
    next();
  });

  io.on('connection', (socket: Socket) => {
    const user = (socket.data as any).user;
    if (!onlineUsers.has(user.id)) onlineUsers.set(user.id, new Set());
    onlineUsers.get(user.id)!.add(socket.id);
    socket.join(`user:${user.id}`);

    socket.on('room:join', ({ code }: any, cb?: any) => {
      const { room, error } = manager.join(code || '', user);
      if (error || !room) return cb?.({ error: error || 'خطأ' });
      socket.join(`room:${room.code}`);
      room.engine?.setConnected(user.id, true);
      hub.broadcastLobby(room);
      cb?.({ lobby: manager.lobbyState(room, config.clientOrigin) });
    });

    socket.on('room:leave', ({ code }: any) => {
      socket.leave(`room:${(code || '').toUpperCase()}`);
      manager.leave(code || '', user.id);
    });

    socket.on('room:kick', ({ code, userId }: any, cb?: any) => cb?.({ error: manager.kick(code || '', user.id, userId) }));

    socket.on('room:start', ({ code }: any, cb?: any) => {
      const room = manager.get(code || '');
      if (!room) return cb?.({ error: 'الغرفة غير موجودة' });
      manager.start(room, user.id).then(err => cb?.({ error: err }));
    });

    socket.on('match:rejoin', ({ code }: any, cb?: any) => {
      const room = manager.get(code || '');
      if (!room || !room.engine) return cb?.({ error: 'لا مباراة جارية' });
      socket.join(`room:${room.code}`);
      room.engine.setConnected(user.id, true);
      const state = (room.engine as any)['stateFor']((room.engine as any)['seatOf'](user.id));
      if (!state) return cb?.({ error: 'لست لاعباً في هذه المباراة' });
      cb?.({ state });
    });

    socket.on('match:play', ({ code, tile, side, seq }: any, cb?: any) => {
      const room = manager.get(code || '');
      if (!room?.engine) return cb?.({ error: 'لا مباراة' });
      cb?.({ error: room.engine.play(user.id, tile, side, seq | 0) });
    });
    socket.on('match:draw', ({ code, seq }: any, cb?: any) => {
      const room = manager.get(code || '');
      if (!room?.engine) return cb?.({ error: 'لا مباراة' });
      cb?.({ error: room.engine.draw(user.id, seq | 0) });
    });
    socket.on('match:pass', ({ code, seq }: any, cb?: any) => {
      const room = manager.get(code || '');
      if (!room?.engine) return cb?.({ error: 'لا مباراة' });
      cb?.({ error: room.engine.pass(user.id, seq | 0) });
    });
    socket.on('match:rematch', ({ code }: any) => manager.rematch(code || '', user.id));

    socket.on('chat:send', async ({ code, body, kind }: any) => {
      const parsed = z.string().min(1).max(300).safeParse(body);
      if (!parsed.success || !chatAllowed(user.id)) return;
      const room = manager.get(code || '');
      if (!room || !room.players.some(p => p.id === user.id)) return;
      const msg = { from: user.displayName, body: parsed.data, at: Date.now(), kind: kind === 'quick' ? 'quick' : 'text' };
      prisma.message.create({ data: { scope: 'ROOM', roomCode: room.code, senderId: user.id, body: parsed.data, kind: msg.kind.toUpperCase() } }).catch(() => {});
      io.to(`room:${room.code}`).emit('chat:message', msg);
    });

    socket.on('disconnect', () => {
      onlineUsers.get(user.id)?.delete(socket.id);
      if (onlineUsers.get(user.id)?.size === 0) onlineUsers.delete(user.id);
      for (const room of manager.rooms.values()) {
        if (room.players.some(p => p.id === user.id)) {
          const still = onlineUsers.get(user.id)?.size ?? 0;
          if (still === 0) {
            const p = room.players.find(pp => pp.id === user.id);
            if (p) p.connected = false;
            room.engine?.setConnected(user.id, false);
            hub.broadcastLobby(room);
          }
        }
      }
    });
  });

  return manager;
}

// تسجيل نتيجة المباراة وتحديث الإحصائيات والترتيبات
export async function finalizeMatch(matchId: string, result: any) {
  const xpFor = (r: string, score: number) => (r === 'WIN' ? 100 : r === 'QUIT' ? 0 : 25) + Math.min(score, 100);
  await prisma.$transaction(async (tx) => {
    await tx.match.update({ where: { id: matchId }, data: { status: 'FINISHED', endedAt: new Date(), winnerId: result.winnerId, winReason: result.winReason } });
    for (const rd of result.rounds) {
      await tx.round.create({ data: { matchId, roundNo: rd.roundNo, winnerId: rd.winnerId, scoresJson: JSON.stringify(rd.scores), endReason: rd.endReason, endedAt: new Date() } }).catch(() => {});
    }
    const weekStart = startOfWeek(); const monthStart = startOfMonth();
    for (const p of result.players) {
      if (p.id.startsWith('bot-')) continue; // البوتات لا تُحسب في الإحصائيات
      const xp = xpFor(p.result, p.finalScore);
      await tx.matchPlayer.updateMany({ where: { matchId, userId: p.id }, data: { finalScore: p.finalScore, pipsLeft: p.pipsLeft, result: p.result, xpGained: xp } });
      const stats = await tx.playerStats.upsert({ where: { userId: p.id }, create: { userId: p.id }, update: {} });
      const win = p.result === 'WIN';
      const streak = win ? stats.winStreak + 1 : 0;
      const newXp = stats.xp + xp;
      await tx.playerStats.update({
        where: { userId: p.id },
        data: {
          xp: newXp, level: 1 + Math.floor(newXp / 250),
          matchesPlayed: { increment: 1 },
          wins: win ? { increment: 1 } : undefined,
          losses: p.result === 'LOSS' || p.result === 'QUIT' ? { increment: 1 } : undefined,
          winStreak: streak, bestWinStreak: Math.max(stats.bestWinStreak, streak),
          totalPoints: { increment: p.finalScore },
        },
      });
      for (const [period, start] of [['weekly', weekStart], ['monthly', monthStart]] as const) {
        await tx.periodScore.upsert({
          where: { userId_period_periodStart: { userId: p.id, period, periodStart: start } },
          create: { userId: p.id, period, periodStart: start, points: p.finalScore },
          update: { points: { increment: p.finalScore } },
        });
      }
    }
  });
}

function startOfWeek(): Date { const d = new Date(); d.setUTCHours(0, 0, 0, 0); d.setUTCDate(d.getUTCDate() - ((d.getUTCDay() + 1) % 7)); return d; } // أسبوع يبدأ السبت
function startOfMonth(): Date { const d = new Date(); return new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), 1)); }
