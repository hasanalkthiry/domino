import { Router } from 'express';
import { z } from 'zod';
import { prisma } from '../database/prisma.js';
import { requireAuth } from '../auth/middleware.js';

export const chatRouter = Router();
chatRouter.use(requireAuth);

async function areFriends(a: string, b: string) {
  const f = await prisma.friendship.findFirst({
    where: { status: 'ACCEPTED', OR: [{ requesterId: a, addresseeId: b }, { requesterId: b, addresseeId: a }] },
  });
  return !!f;
}

chatRouter.get('/dm/:userId', async (req, res) => {
  const other = req.params.userId;
  if (!(await areFriends(req.user.id, other))) return res.status(403).json({ error: 'المحادثة الخاصة بين الأصدقاء فقط' });
  const msgs = await prisma.message.findMany({
    where: { scope: 'DM', OR: [{ senderId: req.user.id, recipientId: other }, { senderId: other, recipientId: req.user.id }] },
    orderBy: { createdAt: 'asc' }, take: 100, include: { sender: { select: { displayName: true } } },
  });
  res.json({ messages: msgs.map(m => ({ from: m.sender.displayName, body: m.body, at: m.createdAt, mine: m.senderId === req.user.id })) });
});

chatRouter.post('/dm/:userId', async (req, res) => {
  const other = req.params.userId;
  const parsed = z.object({ body: z.string().min(1).max(300) }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'رسالة غير صالحة' });
  if (!(await areFriends(req.user.id, other))) return res.status(403).json({ error: 'المحادثة الخاصة بين الأصدقاء فقط' });
  const recent = await prisma.message.count({ where: { senderId: req.user.id, createdAt: { gt: new Date(Date.now() - 5000) } } });
  if (recent >= 4) return res.status(429).json({ error: 'أرسلت بسرعة كبيرة، مهلاً' });
  await prisma.message.create({ data: { scope: 'DM', senderId: req.user.id, recipientId: other, body: parsed.data.body } });
  res.json({ ok: true });
});

chatRouter.post('/report', async (req, res) => {
  const parsed = z.object({ userId: z.string(), reason: z.string().min(3).max(500) }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'بيانات غير صالحة' });
  await prisma.report.create({ data: { reporterId: req.user.id, reportedId: parsed.data.userId, reason: parsed.data.reason } });
  res.json({ ok: true });
});
