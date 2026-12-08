# الخدمات الخارجية
- **GitHub** `hasanalkthiry/domino` الفرع `friends-group`: الشيفرة.
- **Render** (خدمة `friends-group-server`، خطة Free): الخادم https://friends-group-server.onrender.com . ينام بعد 15 دقيقة. التحديث يحتاج Manual Deploy.
- **Neon** (مشروع `friends-group`، Free): PostgreSQL. الترحيلات في `server/migrations`.
- **Google Cloud** (مشروع Bashir Domino): OAuth Web client «Friends Group server»، الحالة In production.
- **Gofile**: استضافة ملف APK.
- **مفتاح التوقيع**: `friendsgroup-release.jks` (الاسم المستعار friendsgroup). كلمة السر في خزنة حسن باسم «Friends Group Android signing key». فقدان الملف أو كلمة السر يمنع تحديث التطبيق مستقبلاً على الأجهزة المثبّت عليها.
