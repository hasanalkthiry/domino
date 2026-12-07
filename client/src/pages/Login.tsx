import { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { auth, api } from '../services/api';
import { useAuth } from '../store/auth';
import GoogleButton from '../components/GoogleButton';

export default function Login() {
  const [email, setEmail] = useState(''); const [password, setPassword] = useState('');
  const [err, setErr] = useState(''); const [busy, setBusy] = useState(false);
  const [resetSent, setResetSent] = useState(false);
  const setUser = useAuth(s => s.setUser); const nav = useNavigate();
  const submit = async (e: React.FormEvent) => {
    e.preventDefault(); setBusy(true); setErr('');
    try {
      const r = await auth.login(email, password);
      localStorage.setItem('session_token', r.token);
      setUser(r.user); nav('/');
    } catch (e: any) { setErr(e.message); } finally { setBusy(false); }
  };
  const forgot = async () => {
    if (!email) return setErr('أدخل بريدك أولاً');
    try { await api.post('/auth/forgot-password', { email }); setResetSent(true); } catch (e: any) { setErr(e.message); }
  };
  return (
    <div className="max-w-md mx-auto card fade-in">
      <h1 className="title-gold text-2xl mb-6 text-center">تسجيل الدخول</h1>
      <form onSubmit={submit} className="space-y-4">
        <div><label className="label">البريد الإلكتروني</label><input className="input" dir="ltr" type="email" required value={email} onChange={e => setEmail(e.target.value)} /></div>
        <div><label className="label">كلمة المرور</label><input className="input" dir="ltr" type="password" required value={password} onChange={e => setPassword(e.target.value)} /></div>
        {err && <p className="text-red-400 text-sm">{err}</p>}
        {resetSent && <p className="text-green-400 text-sm">إن كان البريد مسجلاً ستصلك رسالة استعادة.</p>}
        <button className="btn-gold w-full" disabled={busy}>{busy ? '…' : 'دخول'}</button>
      </form>
      <GoogleButton />
      <div className="flex justify-between mt-4 text-sm">
        <button onClick={forgot} className="text-slate-400 hover:text-gold-400">نسيت كلمة المرور؟</button>
        <Link to="/register" className="text-gold-400">حساب جديد</Link>
      </div>
    </div>
  );
}