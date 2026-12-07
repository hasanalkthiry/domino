export const config = {
  port: +(process.env.PORT || 4000),
  databaseUrl: process.env.DATABASE_URL || '',
  publicUrl: (process.env.PUBLIC_URL || 'http://localhost:4000').replace(/\/$/, ''),
  googleClientId: process.env.GOOGLE_CLIENT_ID || '',
  googleClientSecret: process.env.GOOGLE_CLIENT_SECRET || '',
  adminEmail: (process.env.ADMIN_EMAIL || '').toLowerCase(),
  /** للاختبارات فقط: يفتح /auth/test-login. يجب أن يبقى فارغاً في الإنتاج */
  allowTestLogin: process.env.ALLOW_TEST_LOGIN === '1',
  /** للاختبارات فقط: قاعدة بيانات في الذاكرة (PGlite) بدل PostgreSQL */
  allowMemoryDb: process.env.ALLOW_MEMORY_DB === '1',
};
