import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../database/prisma.js';
import { requireAuth } from '../auth/middleware.js';
import { isOnline } from '../sockets/index.js';

export const usersRouter = Router();
usersRouter.use(requireAuth);

usersRouter.patch('/me', async (req, res) => {
  const parsed = z.object({
    displayName: z.string().min(1).max(30).optional(),
    avatarUrl: z.string().url().max(500).or(z.literal('')).optional(),
    privacy: z.object({ showOnline: z.boolean(), allowFriendRequests: z.boolean() }).partial().optional(),
  }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'بيانات غير صالحة' });
  const data: any = {};
  if (parsed.data.displayName) data.displayName = parsed.data.displayName;
  if (parsed.data.avatarUrl !== undefined) data.avatarUrl = parsed.data.avatarUrl || null;
  if (parsed.data.privacy) {
    const current = JSON.parse(req.user.privacyJson || '{}');
    data.privacyJson = JSON.stringify({ ...current, ...parsed.data.privacy });
  }
  const u = await prisma.user.update({ where: { id: req.user.id }, data });
  res.json({ displayName: u.displayName, avatarUrl: u.avatarUrl });
});

usersRouter.get('/me/matches', async (req, res) => {
  const rows = await prisma.matchPlayer.findMany({
    where: { userId: req.user.id, match: { status: 'FINISHED' } },
    orderBy: { match: { endedAt: 'desc' } }, take: 20,
    include: { match: { include: { players: { include: {} } } } },
  });
  const userNames = new Map<string, string>();
  const ids = [...new Set(rows.flatMap(r => r.match.players.map(p => p.userId)))];
  (await prisma.user.findMany({ where: { id: { in: ids } }, select: { id: true, displayName: true } })).forEach(u => userNames.set(u.id, u.displayName));
  res.json({
    matches: rows.map(r => ({
      id: r.matchId, mode: r.match.mode, endedAt: r.match.endedAt, result: r.result, finalScore: r.finalScore,
      players: r.match.players.map(p => ({ displayName: userNames.get(p.userId) || '?', result: p.result, finalScore: p.finalScore })),
    })),
  });
});

usersRouter.get('/notifications/count', async (req, res) => {
  const count = await prisma.friendship.count({ where: { addresseeId: req.user.id, status: 'PENDING' } });
  res.json({ count });
});
