# قروب الأصدقاء | Friends Group Domino
- `client/` مشروع Godot 4.3 (GDScript)، 16 شاشة، تصدير Android (`export_presets.cfg`). الاختبار الآلي: `client/qa/`.
- `server/` خادم Node 22 (HTTP + WebSocket)، `migrations/`، لوحة الإدارة `/admin`.
- `shared/` قواعد اللعبة والأنواع. `brand/` الهوية. `docs/` الوثائق وتقرير الاختبار.
- بناء APK: JDK 17 + Android SDK (build-tools 34، platform 34) + قوالب Godot 4.3، ثم `godot --headless --path client --export-release Android out.apk` مع متغيرات `GODOT_ANDROID_KEYSTORE_RELEASE_*`.
