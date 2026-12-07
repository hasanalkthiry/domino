import { Router } from 'express';
import { z } from 'zod';
import crypto from 'crypto';
import { prisma } from '../database/prisma.js';
import { hashPassword, verifyPassword } from './password.js';
import { createSession, resolveToken, revokeSession, hashToken } from './session.js';
import { config } from '../config.js';

export const authRouter = Router();

const registerSchema = z.object({
  email: z.string().email().max(120),
  username: z.string().regex(/^[a-zA-Z0-9_]{3,20}$/),
  password: z.string().min(8).max(100),
  displayName: z.string().min(1).max(30),
});

function publicUser(u: any) {
  return { id: u.id, email: u.email, username: u.username, displayName: u.displayName, avatarUrl: u.avatarUrl, role: u.role };
}

authRouter.post('/register', async (req, res) => {
  const parsed = registerSchema.safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'بيانات غير صالحة: تحقق من الحقول' });
  const { email, username, password, displayName } = parsed.data;
  const exists = await prisma.user.findFirst({ where: { OR: [{ email: email.toLowerCase() }, { username }] } });
  if (exists) return res.status(409).json({ error: 'البريد أو اسم المستخدم مستخدم مسبقاً' });
  const isAdmin = config.adminEmail && email.toLowerCase() === config.adminEmail;
  const user = await prisma.user.create({
    data: {
      email: email.toLowerCase(), username, displayName,
      passwordHash: await hashPassword(password),
      role: isAdmin ? 'ADMIN' : 'USER',
      stats: { create: {} },
    },
  });
  const token = await createSession(user.id, req.headers['user-agent'], req.ip);
  res.json({ token, user: publicUser(user) });
});

authRouter.post('/login', async (req, res) => {
  const parsed = z.object({ email: z.string().email(), password: z.string() }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'بيانات غير صالحة' });
  const user = await prisma.user.findUnique({ where: { email: parsed.data.email.toLowerCase() } });
  if (!user || !user.passwordHash || !(await verifyPassword(parsed.data.password, user.passwordHash)))
    return res.status(401).json({ error: 'بريد أو كلمة مرور خاطئة' });
  if (user.bannedAt) return res.status(403).json({ error: 'هذا الحساب محظور' });
  const token = await createSession(user.id, req.headers['user-agent'], req.ip);
  res.json({ token, user: publicUser(user) });
});


// الدخول عبر Google: نتحقق من رمز الهوية لدى Google وننشئ/نربط الحساب
authRouter.post('/google', async (req, res) => {
  if (!config.googleClientId) return res.status(503).json({ error: 'الدخول عبر Google غير مهيأ بعد' });
  const credential = typeof req.body?.credential === 'string' ? req.body.credential : '';
  if (!credential) return res.status(400).json({ error: 'رمز Google مطلوب' });
  let payload: any;
  try {
    const r = await fetch(`https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(credential)}`);
    if (!r.ok) return res.status(401).json({ error: 'رمز Google غير صالح' });
    payload = await r.json();
  } catch { return res.status(502).json({ error: 'تعذر التحقق من Google حالياً' }); }
  if (payload.aud !== config.googleClientId) return res.status(401).json({ error: 'رمز Google غير صالح' });
  const email = String(payload.email || '').toLowerCase();
  if (!email || payload.email_verified !== 'true') return res.status(401).json({ error: 'بريد Google غير مؤكد' });
  const googleId = String(payload.sub);

  let user = await prisma.user.findFirst({ where: { OR: [{ googleId }, { email }] } });
  if (user?.bannedAt) return res.status(403).json({ error: 'هذا الحساب محظور' });
  if (user) {
    if (!user.googleId) user = await prisma.user.update({ where: { id: user.id }, data: { googleId, emailVerifiedAt: user.emailVerifiedAt ?? new Date(), avatarUrl: user.avatarUrl ?? (payload.picture || null) } });
  } else {
    // توليد اسم مستخدم فريد من البريد
    const base = (email.split('@')[0].replace(/[^a-zA-Z0-9_]/g, '_') || 'player').slice(0, 14);
    let username = base; let i = 1;
    while (await prisma.user.findUnique({ where: { username } })) username = `${base}_${++i}`;
    user = await prisma.user.create({
      data: {
        email, username, googleId,
        displayName: String(payload.name || base).slice(0, 30),
        avatarUrl: payload.picture || null,
        emailVerifiedAt: new Date(),
        role: config.adminEmail && email === config.adminEmail ? 'ADMIN' : 'USER',
        stats: { create: {} },
      },
    });
  }
  const token = await createSession(user.id, req.headers['user-agent'], req.ip);
  res.json({ token, user: publicUser(user) });
});

authRouter.post('/logout', async (req, res) => {
  const token = (req.headers.authorization || '').replace('Bearer ', '');
  if (token) await revokeSession(token);
  res.json({ ok: true });
});

authRouter.get('/me', async (req, res) => {
  const token = (req.headers.authorization || '').replace('Bearer ', '');
  const user = token ? await resolveToken(token) : null;
  if (!user) return res.status(401).json({ error: 'غير مسجل' });
  const stats = await prisma.playerStats.findUnique({ where: { userId: user.id } });
  res.json({ ...publicUser(user), stats });
});

authRouter.post('/forgot-password', async (req, res) => {
  const parsed = z.object({ email: z.string().email() }).safeParse(req.body);
  if (!parsed.success) return res.json({ ok: true });
  const user = await prisma.user.findUnique({ where: { email: parsed.data.email.toLowerCase() } });
  if (user) {
    const token = crypto.randomBytes(24).toString('hex');
    await prisma.passwordReset.create({ data: { userId: user.id, tokenHash: hashToken(token), expiresAt: new Date(Date.now() + 3600_000) } });
    // لا خدمة بريد مهيأة حالياً: يُسجل الحدث، والمدير يمكنه تمرير الرمز. عند توفر SMTP يُرسل بريداً.
    await prisma.adminEvent.create({ data: { actorId: user.id, action: 'password_reset_requested', targetType: 'user', targetId: user.id } });
  }
  res.json({ ok: true });
});

authRouter.post('/reset-password', async (req, res) => {
  const parsed = z.object({ token: z.string(), password: z.string().min(8).max(100) }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'بيانات غير صالحة' });
  const pr = await prisma.passwordReset.findUnique({ where: { tokenHash: hashToken(parsed.data.token) } });
  if (!pr || pr.usedAt || pr.expiresAt < new Date()) return res.status(400).json({ error: 'رمز غير صالح أو منتهي' });
  await prisma.user.update({ where: { id: pr.userId }, data: { passwordHash: await hashPassword(parsed.data.password) } });
  await prisma.passwordReset.update({ where: { id: pr.id }, data: { usedAt: new Date() } });
  await prisma.session.updateMany({ where: { userId: pr.userId }, data: { revokedAt: new Date() } });
  res.json({ ok: true });
});
