const BASE = import.meta.env.VITE_API_URL || '';

export class ApiError extends Error {
  constructor(public status: number, message: string) { super(message); }
}

async function req<T>(path: string, opts: RequestInit = {}): Promise<T> {
  const token = localStorage.getItem('session_token');
  const res = await fetch(`${BASE}/api${path}`, {
    ...opts,
    headers: {
      'Content-Type': 'application/json',
      ...(token ? { Authorization: `Bearer ${token}` } : {}),
      ...(opts.headers || {}),
    },
  });
  if (!res.ok) {
    let msg = 'خطأ غير متوقع';
    try { msg = (await res.json()).error || msg; } catch {}
    throw new ApiError(res.status, msg);
  }
  return res.json();
}

export const api = {
  get: <T>(p: string) => req<T>(p),
  post: <T>(p: string, body?: unknown) => req<T>(p, { method: 'POST', body: JSON.stringify(body ?? {}) }),
  patch: <T>(p: string, body?: unknown) => req<T>(p, { method: 'PATCH', body: JSON.stringify(body ?? {}) }),
  del: <T>(p: string) => req<T>(p, { method: 'DELETE' }),
};

export interface Me {
  id: string; username: string; displayName: string; avatarUrl: string | null;
  role: 'USER' | 'ADMIN'; email: string;
  stats?: { xp: number; level: number; matchesPlayed: number; wins: number; losses: number; draws: number; bestWinStreak: number; totalPoints: number };
}
export const auth = {
  me: () => api.get<Me>('/auth/me'),
  login: (email: string, password: string) => api.post<{ token: string; user: Me }>('/auth/login', { email, password }),
  register: (email: string, username: string, password: string, displayName: string) =>
    api.post<{ token: string; user: Me }>('/auth/register', { email, username, password, displayName }),
  logout: () => api.post('/auth/logout'),
};
