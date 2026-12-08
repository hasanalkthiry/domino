import { config } from './config.js';

export interface GoogleIdentity { sub: string; email: string; name: string; picture: string | null }

export function googleAuthUrl(state: string): string {
  const q = new URLSearchParams({
    client_id: config.googleClientId, redirect_uri: `${config.publicUrl}/auth/google/callback`,
    response_type: 'code', scope: 'openid email profile', state, prompt: 'select_account',
  });
  return `https://accounts.google.com/o/oauth2/v2/auth?${q}`;
}

/** يبدّل الرمز على الخادم (السر لا يغادره) ثم يتحقق من الهوية: التوقيع عبر tokeninfo + aud + iss + exp + email_verified */
export async function exchangeAndVerify(code: string, f: typeof fetch = fetch): Promise<GoogleIdentity> {
  const r = await f('https://oauth2.googleapis.com/token', {
    method: 'POST', headers: { 'content-type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      code, client_id: config.googleClientId, client_secret: config.googleClientSecret,
      redirect_uri: `${config.publicUrl}/auth/google/callback`, grant_type: 'authorization_code',
    }),
  });
  const tok: any = await r.json();
  if (!r.ok || !tok.id_token) throw new Error('google token exchange failed');
  return verifyIdToken(tok.id_token, f);
}

export async function verifyIdToken(idToken: string, f: typeof fetch = fetch): Promise<GoogleIdentity> {
  const r = await f(`https://oauth2.googleapis.com/tokeninfo?id_token=${encodeURIComponent(idToken)}`);
  const c: any = await r.json();
  if (!r.ok) throw new Error('invalid id_token');
  if (c.aud !== config.googleClientId) throw new Error('aud mismatch');
  if (!['accounts.google.com', 'https://accounts.google.com'].includes(c.iss)) throw new Error('iss mismatch');
  if (+c.exp * 1000 < Date.now()) throw new Error('expired');
  if (String(c.email_verified) !== 'true') throw new Error('email not verified');
  return { sub: c.sub, email: String(c.email).toLowerCase(), name: c.name || String(c.email).split('@')[0], picture: c.picture || null };
}
