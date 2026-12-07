# النشر على Render

## الخدمات
1. **PostgreSQL** (اسم: bashir-domino-db) — خطة مجانية (تنبيه: قاعدة Render المجانية تنتهي صلاحيتها بعد 30 يوماً، رقّها أو انقلها عند الحاجة).
2. **Web Service** (bashir-domino-api): rootDir=`server`، build=`npm install && npm run build`، start=`npx prisma migrate deploy && node dist/server/src/index.js`. المتغيرات: DATABASE_URL (من القاعدة), SESSION_SECRET (ولّد عشوائياً), CLIENT_ORIGIN (رابط الواجهة), ADMIN_EMAIL, LIVEKIT_URL و LIVEKIT_API_KEY و LIVEKIT_API_SECRET (اختياري).
3. **Static Site** (domino): rootDir=`client`، build=`npm install && npm run build`، publish=`dist`. المتغيرات: VITE_API_URL (رابط الـ API).

## الصوت (LiveKit)
أنشئ حساباً مجانياً على cloud.livekit.io، مشروع جديد، وانسخ URL و API Key و API Secret إلى متغيرات الـ Web Service. بدونها يعمل كل شيء عدا الصوت.

## التحديث المستقبلي
كل push إلى main ثم Manual Deploy من لوحة Render (أو فعّل auto-deploy بربط GitHub). المايجريشن يعمل تلقائياً عند الإقلاع.

## حساب المدير (ADMIN_EMAIL)

أي حساب يُسجَّل ببريد يساوي قيمة ADMIN_EMAIL في متغيرات بيئة خدمة API يحصل تلقائياً على صلاحية المدير (لوحة /admin).
القيمة الحالية مضبوطة على بريد حسن الظاهر في حساباته الموصولة (bashiraitiktok@gmail.com): سجّل في الموقع بنفس البريد ليصبح حسابك مديراً.
لتغيير المدير لاحقاً: Render Dashboard → خدمة bashir-domino-api → Environment → عدّل ADMIN_EMAIL → Save, rebuild, and deploy، ثم سجّل حساباً جديداً بالبريد الجديد.

## الدخول عبر Google (اختياري)

زر «المتابعة عبر Google» يظهر في صفحتي الدخول والتسجيل عند توفر Client ID فقط (لا يحتاج Client Secret):
1. في Google Cloud Console: أنشئ مشروعاً، وفعّل OAuth consent screen (خارجي، بريد المطور فقط يكفي).
2. Credentials ← Create Credentials ← OAuth client ID ← نوعه Web application.
3. أضف في Authorized JavaScript origins: `https://bashir-domino.onrender.com`
4. انسخ Client ID (غير سري، يمكن تمريره في المحادثة) واضبطه:
   - خدمة API: GOOGLE_CLIENT_ID
   - الموقع الثابت: VITE_GOOGLE_CLIENT_ID (ثم أعد النشر)
الخادم يتحقق من رمز الهوية لدى Google ويطابق الجمهور (aud) مع GOOGLE_CLIENT_ID، وينشئ الحساب أو يربطه بالبريد المطابق، ويمنع المحظورين. بدون القيمة يختفي الزر ويرجع الخادم 503.
