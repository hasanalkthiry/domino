import { Router } from 'express';
import { prisma } from '../database/prisma.js';

export const statsRouter = Router();

statsRouter.get('/leaderboard', async (req, res) => {
  const period = (req.query.period as string) || 'global';
  const limit = Math.min(+(req.query.limit || 20), 100);
  if (period === 'global') {
    const rows = await prisma.playerStats.findMany({ orderBy: { xp: 'desc' }, take: limit, include: { user: { select: { username: true, displayName: true } } } });
    return res.json({ top: rows.map(r => ({ username: r.user.username, displayName: r.user.displayName, xp: r.xp, level: r.level, wins: r.wins, matchesPlayed: r.matchesPlayed })) });
  }
  const start = period === 'weekly' ? startOfWeek() : startOfMonth();
  const rows = await prisma.periodScore.findMany({ where: { period, periodStart: start }, orderBy: { points: 'desc' }, take: limit });
  const users = await prisma.user.findMany({ where: { id: { in: rows.map(r => r.userId) } }, include: { stats: true } });
  const byId = new Map(users.map(u => [u.id, u]));
  res.json({
    top: rows.map(r => {
      const u = byId.get(r.userId)!;
      return { username: u.username, displayName: u.displayName, points: r.points, xp: u.stats?.xp ?? 0, level: u.stats?.level ?? 1, wins: u.stats?.wins ?? 0, matchesPlayed: u.stats?.matchesPlayed ?? 0 };
    }),
  });
});

function startOfWeek(): Date { const d = new Date(); d.setUTCHours(0, 0, 0, 0); d.setUTCDate(d.getUTCDate() - ((d.getUTCDay() + 1) % 7)); return d; }
function startOfMonth(): Date { const d = new Date(); return new Date(Date.UTC(d.getUTCFullYear(), d.getUTCMonth(), 1)); }
