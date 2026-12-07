import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../database/prisma.js';
import { requireAuth, requireAdmin } from '../auth/middleware.js';
import { onlineCount } from '../sockets/index.js';
import { CLASSIC_RULES, YEMENI_RULES } from '../../../shared/types/index.js';

export const adminRouter = Router();
adminRouter.use(requireAuth, requireAdmin);

const log = (actorId: string, action: string, targetType?: string, targetId?: string, meta?: any) =>
  prisma.adminEvent.create({ data: { actorId, action, targetType, targetId, metaJson: JSON.stringify(meta || {}) } }).catch(() => {});

adminRouter.get('/overview', async (req, res) => {
  const rm = req.app.locals.roomManager as any;
  const [totalUsers, finishedMatches] = await Promise.all([
    prisma.user.count(), prisma.match.count({ where: { status: 'FINISHED' } }),
  ]);
  res.json({
    totalUsers, activeNow: onlineCount(),
    liveMatches: rm?.countPlaying() ?? 0, openRooms: rm?.countOpen() ?? 0, finishedMatches,
  });
});

adminRouter.get('/users', async (req, res) => {
  const q = (req.query.q as string) || '';
  const users = await prisma.user.findMany({
    where: q ? { OR: [{ username: { contains: q, mode: 'insensitive' } }, { displayName: { contains: q, mode: 'insensitive' } }, { email: { contains: q, mode: 'insensitive' } }] } : {},
    orderBy: { createdAt: 'desc' }, take: 50,
    select: { id: true, username: true, displayName: true, email: true, role: true, bannedAt: true, createdAt: true },
  });
  res.json({ users });
});

adminRouter.post('/users/:id/ban', async (req, res) => {
  await prisma.user.update({ where: { id: req.params.id }, data: { bannedAt: new Date(), banReason: String(req.body?.reason || '') } });
  await prisma.session.updateMany({ where: { userId: req.params.id }, data: { revokedAt: new Date() } });
  await log(req.user.id, 'ban_user', 'user', req.params.id, { reason: req.body?.reason });
  res.json({ ok: true });
});
adminRouter.post('/users/:id/unban', async (req, res) => {
  await prisma.user.update({ where: { id: req.params.id }, data: { bannedAt: null, banReason: null } });
  await log(req.user.id, 'unban_user', 'user', req.params.id);
  res.json({ ok: true });
});
adminRouter.post('/users/:id/role', async (req, res) => {
  const parsed = z.object({ role: z.enum(['USER', 'ADMIN']) }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'دور غير صالح' });
  if (req.params.id === req.user.id) return res.status(400).json({ error: 'لا يمكنك تغيير دورك' });
  await prisma.user.update({ where: { id: req.params.id }, data: { role: parsed.data.role } });
  await log(req.user.id, 'set_role', 'user', req.params.id, { role: parsed.data.role });
  res.json({ ok: true });
});

adminRouter.get('/reports', async (req, res) => {
  const rows = await prisma.report.findMany({ orderBy: { createdAt: 'desc' }, take: 50 });
  const users = await prisma.user.findMany({ where: { id: { in: [...new Set(rows.flatMap(r => [r.reporterId, r.reportedId]))] } }, select: { id: true, displayName: true } });
  const name = new Map(users.map(u => [u.id, u.displayName]));
  res.json({ reports: rows.map(r => ({ id: r.id, reporter: name.get(r.reporterId) || '?', reported: name.get(r.reportedId) || '?', reason: r.reason, status: r.status, createdAt: r.createdAt })) });
});
adminRouter.post('/reports/:id', async (req, res) => {
  const parsed = z.object({ status: z.enum(['REVIEWED', 'DISMISSED']) }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'حالة غير صالحة' });
  await prisma.report.update({ where: { id: req.params.id }, data: { status: parsed.data.status, reviewedById: req.user.id, reviewedAt: new Date() } });
  await log(req.user.id, 'review_report', 'report', req.params.id, { status: parsed.data.status });
  res.json({ ok: true });
});

adminRouter.get('/events', async (req, res) => {
  const rows = await prisma.adminEvent.findMany({ orderBy: { createdAt: 'desc' }, take: 100 });
  const users = await prisma.user.findMany({ where: { id: { in: [...new Set(rows.map(r => r.actorId))] } }, select: { id: true, displayName: true } });
  const name = new Map(users.map(u => [u.id, u.displayName]));
  res.json({ events: rows.map(r => ({ id: r.id, actor: name.get(r.actorId) || r.actorId, action: r.action, targetId: r.targetId || '', createdAt: r.createdAt })) });
});

adminRouter.get('/settings', async (req, res) => {
  const rows = await prisma.appSetting.findMany();
  const map: Record<string, any> = { classic_rules: CLASSIC_RULES, yemeni_rules: YEMENI_RULES };
  rows.forEach(r => { map[r.key] = JSON.parse(r.valueJson); });
  res.json({ settings: map });
});
adminRouter.post('/settings', async (req, res) => {
  for (const [key, value] of Object.entries(req.body || {})) {
    if (!/^[a-z_]+$/.test(key)) continue;
    let v = value;
    if (typeof v === 'string') { try { v = JSON.parse(v); } catch { continue; } }
    await prisma.appSetting.upsert({ where: { key }, create: { key, valueJson: JSON.stringify(v) }, update: { valueJson: JSON.stringify(v) } });
  }
  await log(req.user.id, 'update_settings', 'settings', undefined, { keys: Object.keys(req.body || {}) });
  res.json({ ok: true });
});
