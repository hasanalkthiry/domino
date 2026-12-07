import type { Request, Response, NextFunction } from 'express';
import { resolveToken } from './session.js';

declare global { namespace Express { interface Request { user?: any; token?: string } } }

export async function requireAuth(req: Request, res: Response, next: NextFunction) {
  const token = (req.headers.authorization || '').replace('Bearer ', '');
  const user = token ? await resolveToken(token) : null;
  if (!user) return res.status(401).json({ error: 'يلزم تسجيل الدخول' });
  req.user = user; req.token = token;
  next();
}

export function requireAdmin(req: Request, res: Response, next: NextFunction) {
  if (!req.user || req.user.role !== 'ADMIN') return res.status(403).json({ error: 'صلاحيات المدير مطلوبة' });
  next();
}
