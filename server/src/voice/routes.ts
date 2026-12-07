import { Router } from 'express';
import { AccessToken } from 'livekit-server-sdk';
import { config, livekitEnabled } from '../config.js';
import { requireAuth } from '../auth/middleware.js';

export const voiceRouter = Router();

// يصدر توكن مؤقت لعضو الغرفة فقط — مفاتيح LiveKit السرية تبقى في الخادم
voiceRouter.post('/token', requireAuth, async (req, res) => {
  if (!livekitEnabled) return res.status(503).json({ error: 'خدمة الصوت غير مهيأة بعد' });
  const { roomCode } = req.body || {};
  if (!roomCode || typeof roomCode !== 'string') return res.status(400).json({ error: 'رمز الغرفة مطلوب' });
  // التحقق من العضوية يتم عبر مدير الغرف المشترك (يُحقن)
  const isMember = (req.app.locals.roomManager as any)?.get(roomCode)?.players.some((p: any) => p.id === req.user.id);
  if (!isMember) return res.status(403).json({ error: 'لست عضواً في هذه الغرفة' });
  const at = new AccessToken(config.livekit.apiKey, config.livekit.apiSecret, {
    identity: req.user.id, name: req.user.displayName, ttl: '2h',
  });
  at.addGrant({ roomJoin: true, room: `domino-${roomCode.toUpperCase()}`, canPublish: true, canSubscribe: true });
  res.json({ token: await at.toJwt(), url: config.livekit.url });
});
