import { create } from 'zustand';
import { auth, type Me, resetSocketAuth } from './helpers';

interface AuthState {
  user: Me | null;
  loading: boolean;
  load: () => Promise<void>;
  setUser: (u: Me | null) => void;
  logout: () => Promise<void>;
}

export const useAuth = create<AuthState>((set) => ({
  user: null,
  loading: true,
  load: async () => {
    try {
      if (!localStorage.getItem('session_token')) return set({ user: null, loading: false });
      const user = await auth.me();
      set({ user, loading: false });
    } catch { localStorage.removeItem('session_token'); set({ user: null, loading: false }); }
  },
  setUser: (user) => set({ user }),
  logout: async () => {
    try { await auth.logout(); } catch {}
    localStorage.removeItem('session_token');
    resetSocketAuth();
    set({ user: null });
  },
}));
