import { useEffect, useRef, useState } from 'react';
import { api } from '../services/api';
import { useAuth } from '../store/auth';
import { useNavigate } from 'react-router-dom';

const CLIENT_ID = import.meta.env.VITE_GOOGLE_CLIENT_ID || '';

declare global { interface Window { google?: any } }

function loadGsi(): Promise<void> {
  return new Promise((resolve, reject) => {
    if (window.google?.accounts?.id) return resolve();
    const s = document.createElement('script');
    s.src = 'https://accounts.google.com/gsi/client';
    s.async = true; s.defer = true;
    s.onload = () => resolve();
    s.onerror = () => reject(new Error('تعذر تحميل Google'));
    document.head.appendChild(s);
  });
}

export default function GoogleButton() {
  const divRef = useRef<HTMLDivElement>(null);
  const [err, setErr] = useState('');
  const setUser = useAuth(s => s.setUser);
  const nav = useNavigate();

  useEffect(() => {
    if (!CLIENT_ID || !divRef.current) return;
    let cancelled = false;
    loadGsi().then(() => {
      if (cancelled || !divRef.current) return;
      window.google.accounts.id.initialize({
        client_id: CLIENT_ID,
        callback: async (resp: any) => {
          try {
            const r = await api.post<{ token: string; user: any }>('/auth/google', { credential: resp.credential });
            localStorage.setItem('session_token', r.token);
            setUser(r.user); nav('/');
          } catch (e: any) { setErr(e.message || 'فشل الدخول عبر Google'); }
        },
      });
      window.google.accounts.id.renderButton(divRef.current, { theme: 'filled_black', size: 'large', width: 320, text: 'continue_with', locale: 'ar' });
    }).catch(() => setErr('تعذر تحميل زر Google'));
    return () => { cancelled = true; };
  }, []);

  if (!CLIENT_ID) return null;
  return (
    <div className="mt-4">
      <div className="flex items-center gap-3 my-4">
        <div className="flex-1 h-px bg-navy-600" /><span className="text-slate-500 text-xs">أو</span><div className="flex-1 h-px bg-navy-600" />
      </div>
      <div ref={divRef} className="flex justify-center" dir="ltr" />
      {err && <p className="text-red-400 text-sm mt-2 text-center">{err}</p>}
    </div>
  );
}
