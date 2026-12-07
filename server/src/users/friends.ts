import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../database/prisma.js';
import { requireAuth } from '../auth/middleware.js';
import { isOnline } from '../sockets/index.js';

export const friendsRouter = Router();
friendsRouter.use(requireAuth);

friendsRouter.get('/', async (req, res) => {
  const rows = await prisma.friendship.findMany({
    where: { status: 'ACCEPTED', OR: [{ requesterId: req.user.id }, { addresseeId: req.user.id }] },
    include: { requester: true, addressee: true },
  });
  const friends = rows.map(r => {
    const u = r.requesterId === req.user.id ? r.addressee : r.requester;
    const privacy = JSON.parse(u.privacyJson || '{}');
    return { id: u.id, username: u.username, displayName: u.displayName, online: privacy.showOnline === false ? false : isOnline(u.id) };
  });
  res.json({ friends });
});

friendsRouter.get('/requests', async (req, res) => {
  const rows = await prisma.friendship.findMany({ where: { addresseeId: req.user.id, status: 'PENDING' }, include: { requester: true } });
  res.json({ requests: rows.map(r => ({ id: r.id, from: { id: r.requester.id, username: r.requester.username, displayName: r.requester.displayName, online: isOnline(r.requester.id) } })) });
});

friendsRouter.post('/request', async (req, res) => {
  const parsed = z.object({ username: z.string() }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'اسم مستخدم غير صالح' });
  const target = await prisma.user.findUnique({ where: { username: parsed.data.username } });
  if (!target) return res.status(404).json({ error: 'المستخدم غير موجود' });
  if (target.id === req.user.id) return res.status(400).json({ error: 'لا يمكنك إضافة نفسك' });
  const blocked = await prisma.block.findFirst({ where: { OR: [{ blockerId: target.id, blockedId: req.user.id }, { blockerId: req.user.id, blockedId: target.id }] } });
  if (blocked) return res.status(403).json({ error: 'لا يمكن إرسال الطلب' });
  const privacy = JSON.parse(target.privacyJson || '{}');
  if (privacy.allowFriendRequests === false) return res.status(403).json({ error: 'هذا اللاعب لا يستقبل طلبات صداقة' });
  await prisma.friendship.upsert({
    where: { requesterId_addresseeId: { requesterId: req.user.id, addresseeId: target.id } },
    create: { requesterId: req.user.id, addresseeId: target.id },
    update: { status: 'PENDING', createdAt: new Date() },
  });
  res.json({ ok: true });
});

friendsRouter.post('/respond', async (req, res) => {
  const parsed = z.object({ requestId: z.string(), accept: z.boolean() }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'بيانات غير صالحة' });
  const fr = await prisma.friendship.findUnique({ where: { id: parsed.data.requestId } });
  if (!fr || fr.addresseeId !== req.user.id || fr.status !== 'PENDING') return res.status(404).json({ error: 'الطلب غير موجود' });
  await prisma.friendship.update({ where: { id: fr.id }, data: { status: parsed.data.accept ? 'ACCEPTED' : 'BLOCKED', respondedAt: new Date() } });
  res.json({ ok: true });
});

friendsRouter.delete('/:userId', async (req, res) => {
  await prisma.friendship.deleteMany({
    where: { status: 'ACCEPTED', OR: [{ requesterId: req.user.id, addresseeId: req.params.userId }, { requesterId: req.params.userId, addresseeId: req.user.id }] },
  });
  res.json({ ok: true });
});

friendsRouter.post('/block', async (req, res) => {
  const parsed = z.object({ userId: z.string() }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'بيانات غير صالحة' });
  await prisma.block.upsert({
    where: { blockerId_blockedId: { blockerId: req.user.id, blockedId: parsed.data.userId } },
    create: { blockerId: req.user.id, blockedId: parsed.data.userId }, update: {},
  });
  await prisma.friendship.deleteMany({
    where: { OR: [{ requesterId: req.user.id, addresseeId: parsed.data.userId }, { requesterId: parsed.data.userId, addresseeId: req.user.id }] },
  });
  res.json({ ok: true });
});

friendsRouter.post('/invite', async (req, res) => {
  const parsed = z.object({ userId: z.string(), roomCode: z.string() }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'بيانات غير صالحة' });
  // تصل كرسالة خاصة تحمل رمز الغرفة
  await prisma.message.create({ data: { scope: 'DM', senderId: req.user.id, recipientId: parsed.data.userId, body: `دعوة لغرفة: ${parsed.data.roomCode.toUpperCase()}`, kind: 'INVITE' } });
  res.json({ ok: true });
});
