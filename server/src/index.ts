import express from 'express';
import http from 'http';
import cors from 'cors';
import helmet from 'helmet';
import rateLimit from 'express-rate-limit';
import { Server } from 'socket.io';
import { config } from './config.js';
import { authRouter } from './auth/routes.js';
import { usersRouter } from './users/routes.js';
import { friendsRouter } from './users/friends.js';
import { statsRouter } from './users/stats.js';
import { chatRouter } from './chat/routes.js';
import { voiceRouter } from './voice/routes.js';
import { adminRouter } from './admin/routes.js';
import { requireAuth } from './auth/middleware.js';
import { setupSockets } from './sockets/index.js';
import { z } from 'zod';

const app = express();
app.set('trust proxy', 1);
const server = http.createServer(app);
const io = new Server(server, { cors: { origin: config.clientOrigin, credentials: true } });

app.use(helmet());
app.use(cors({ origin: config.clientOrigin, credentials: true }));
app.use(express.json({ limit: '100kb' }));
app.use('/api/', rateLimit({ windowMs: 60_000, max: 120, standardHeaders: true, legacyHeaders: false, message: { error: 'طلبات كثيرة، انتظر قليلاً' } }));
app.use('/api/auth/', rateLimit({ windowMs: 60_000, max: 15, message: { error: 'محاولات كثيرة، انتظر قليلاً' } }));

app.get('/api/health', (_req, res) => res.json({ ok: true, ts: Date.now() }));

app.use('/api/auth', authRouter);
app.use('/api/users', usersRouter);
app.use('/api/friends', friendsRouter);
app.use('/api/stats', statsRouter);
app.use('/api/chat', chatRouter);
app.use('/api/voice', voiceRouter);
app.use('/api/admin', adminRouter);

const roomManager = setupSockets(io);
app.locals.roomManager = roomManager;

// الغرف عبر REST (للواجهة)
import { Router } from 'express';
const roomsRouter = Router();
roomsRouter.get('/', (_req, res) => res.json({ rooms: roomManager.findPublic() }));
roomsRouter.post('/', requireAuth, (req, res) => {
  const parsed = z.object({
    name: z.string().min(1).max(40), mode: z.enum(['classic', 'yemeni']),
    maxPlayers: z.union([z.literal(2), z.literal(4)]), isPrivate: z.boolean(),
    turnSeconds: z.number().min(0).max(120), targetScore: z.number().min(10).max(500),
    allowSpectators: z.boolean(), autoStart: z.boolean(),
    bots: z.number().int().min(0).max(3).optional(),
  }).safeParse(req.body);
  if (!parsed.success) return res.status(400).json({ error: 'إعدادات غرفة غير صالحة' });
  const room = roomManager.create(req.user, parsed.data);
  res.json({ code: room.code });
});
// اللعب الفردي: غرفة خاصة كلاسيكية تمتلئ بالبوتات وتبدأ فوراً
roomsRouter.post('/solo', requireAuth, (req, res) => {
  const maxPlayers = req.body?.maxPlayers === 4 ? 4 : 2;
  const teams = req.body?.teams === true && maxPlayers === 4;
  const targetScore = [100, 150, 200].includes(req.body?.targetScore) ? req.body.targetScore : 100;
  const room = roomManager.create(req.user, {
    name: 'لعب فردي', mode: 'classic', maxPlayers: maxPlayers as 2 | 4, isPrivate: true,
    turnSeconds: 30, targetScore, allowSpectators: false, autoStart: true,
    bots: (maxPlayers - 1) as 1 | 3, teams,
  });
  res.json({ code: room.code });
});
roomsRouter.post('/matchmaking/quick', requireAuth, (req, res) => {
  const mode = req.body?.mode === 'yemeni' ? 'yemeni' : 'classic';
  const room = roomManager.quickMatch(req.user, mode);
  res.json({ code: room.code });
});
app.use('/api/rooms', roomsRouter);
// المسار الصحيح للـ matchmaking
app.post('/api/matchmaking/quick', requireAuth, (req, res) => {
  const mode = req.body?.mode === 'yemeni' ? 'yemeni' : 'classic';
  const room = roomManager.quickMatch(req.user, mode);
  res.json({ code: room.code });
});

server.listen(config.port, () => console.log(`Bashir Domino API on :${config.port}`));
