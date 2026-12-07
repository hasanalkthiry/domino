# Bashir Domino 🁡

منصة دومينو أونلاين متكاملة: غرف عامة وخاصة، صوت مباشر (LiveKit)، دردشة، حسابات وأصدقاء، مستويات وتصنيفات، لوحة إدارة، PWA.

## البنية
- `client/` — React + TypeScript + Vite + Tailwind + Zustand + Socket.IO client + LiveKit client (PWA).
- `server/` — Node + Express + TypeScript + Socket.IO + Prisma (PostgreSQL). خادم موثوق يملك قواعد اللعبة.
- `shared/` — أنواع وقواعد اللعبة المشتركة (قابلة للضبط: كلاسيكي / يمني).
- `docs/` — المعمارية وقاعدة البيانات وتدفق اللعبة.

## التشغيل المحلي
```bash
# قاعدة بيانات PostgreSQL محلية ثم:
cd server && cp ../.env.example ../.env  # عبّئ DATABASE_URL
npm install && npx prisma migrate deploy && npm run dev
# في نافذة أخرى:
cd client && npm install && npm run dev
```

## الاختبارات
```bash
cd server && npm run test
```

## النشر على Render
انظر `docs/deployment.md`. المتغيرات المطلوبة: `DATABASE_URL`, `SESSION_SECRET`, `CLIENT_ORIGIN`, `ADMIN_EMAIL`, واختيارياً `LIVEKIT_*` لتفعيل الصوت.
