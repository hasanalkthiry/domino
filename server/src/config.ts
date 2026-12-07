export const config = {
  port: +(process.env.PORT || 4000),
  databaseUrl: process.env.DATABASE_URL || '',
  sessionSecret: process.env.SESSION_SECRET || 'dev-secret-change-me',
  clientOrigin: process.env.CLIENT_ORIGIN || 'http://localhost:5173',
  adminEmail: (process.env.ADMIN_EMAIL || '').toLowerCase(),
  googleClientId: process.env.GOOGLE_CLIENT_ID || '',
  livekit: {
    url: process.env.LIVEKIT_URL || '',
    apiKey: process.env.LIVEKIT_API_KEY || '',
    apiSecret: process.env.LIVEKIT_API_SECRET || '',
  },
};
export const livekitEnabled = !!(config.livekit.url && config.livekit.apiKey && config.livekit.apiSecret);
