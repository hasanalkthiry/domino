# النشر على Render

## الخدمات
1. **PostgreSQL** (اسم: bashir-domino-db) — خطة مجانية (تنبيه: قاعدة Render المجانية تنتهي صلاحيتها بعد 30 يوماً، رقّها أو انقلها عند الحاجة).
2. **Web Service** (bashir-domino-api): rootDir=`server`، build=`npm install && npm run build`، start=`npx prisma migrate deploy && node dist/server/src/index.js`. المتغيرات: DATABASE_URL (من القاعدة), SESSION_SECRET (ولّد عشوائياً), CLIENT_ORIGIN (رابط الواجهة), ADMIN_EMAIL, LIVEKIT_URL و LIVEKIT_API_KEY و LIVEKIT_API_SECRET (اختياري).
3. **Static Site** (domino): rootDir=`client`، build=`npm install && npm run build`، publish=`dist`. المتغيرات: VITE_API_URL (رابط الـ API).

## الصوت (LiveKit)
أنشئ حساباً مجانياً على cloud.livekit.io، مشروع جديد، وانسخ URL و API Key و API Secret إلى متغيرات الـ Web Service. بدونها يعمل كل شيء عدا الصوت.

## التحديث المستقبلي
كل push إلى main ثم Manual Deploy من لوحة Render (أو فعّل auto-deploy بربط GitHub). المايجريشن يعمل تلقائياً عند الإقلاع.
