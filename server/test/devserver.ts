// خادم محلي لتجارب العميل: PGlite في الذاكرة + دخول الاختبار. لا يُستخدم في الإنتاج.
process.env.ALLOW_TEST_LOGIN = '1'; process.env.ALLOW_MEMORY_DB = '1'; process.env.GOOGLE_CLIENT_ID = 'cid'; process.env.PUBLIC_URL = 'http://localhost';
const { createDb, migrate } = await import('../src/db.js');
const { startApp } = await import('../src/app.js');
const db = await createDb('', true); await migrate(db);
const app = await startApp(db, Number(process.env.PORT || 8787), { verify: async () => { throw new Error('dev'); } });
console.log('DEV SERVER ON', app.port);
