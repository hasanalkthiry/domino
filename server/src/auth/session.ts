import crypto from 'crypto';
import { prisma } from '../database/prisma.js';

export function hashToken(token: string): string {
  return crypto.createHmac('sha256', process.env.SESSION_SECRET || 'dev').update(token).digest('hex');
}

export async function createSession(userId: string, userAgent?: string, ip?: string) {
  const token = crypto.randomBytes(32).toString('hex');
  await prisma.session.create({
    data: { userId, tokenHash: hashToken(token), userAgent, ip, expiresAt: new Date(Date.now() + 30 * 86400_000) },
  });
  return token;
}

export async function resolveToken(token: string) {
  const s = await prisma.session.findUnique({ where: { tokenHash: hashToken(token) }, include: { user: true } });
  if (!s || s.revokedAt || s.expiresAt < new Date() || s.user.bannedAt) return null;
  prisma.user.update({ where: { id: s.userId }, data: { lastSeenAt: new Date() } }).catch(() => {});
  return s.user;
}

export async function revokeSession(token: string) {
  await prisma.session.updateMany({ where: { tokenHash: hashToken(token) }, data: { revokedAt: new Date() } });
}
