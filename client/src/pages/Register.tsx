import { useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { auth } from '../services/api';
import { useAuth } from '../store/auth';
import GoogleButton from '../components/GoogleButton';

export default function Register() {
  const [f, setF] = useState({ email: '', username: '', displayName: '', password: '', confirm: '' });
  const [err, setErr] = useState(''); const [busy, setBusy] = useState(false);
  const setUser = useAuth(s => s.setUser); const nav = useNavigate();
  const set = (k: string) => (e: React.ChangeEvent<HTMLInputElement>) => setF({ ...f, [k]: e.target.value });
  const submit = async (e: React.FormEvent) => {
    e.preventDefault(); setErr('');
    if (f.password !== f.confirm) return setErr('كلمتا المرور غير متطابقتين');
    setBusy(true);
    try {
      const r = await auth.register(f.email, f.username, f.password, f.displayName);
      localStorage.setItem('session_token', r.token);
      setUser(r.user); nav('/');
    } catch (e: any) { setErr(e.message); } finally { setBusy(false); }
  };
  return (
    <div className="max-w-md mx-auto card fade-in">
      <h1 className="title-gold text-2xl mb-6 text-center">حساب جديد</h1>
      <form onSubmit={submit} className="space-y-4">
        <div><label className="label">الاسم الظاهر</label><input className="input" required maxLength={30} value={f.displayName} onChange={set('displayName')} /></div>
        <div><label className="label">اسم المستخدم (فريد)</label><input className="input" dir="ltr" required minLength={3} maxLength={20} pattern="[a-zA-Z0-9_]+" value={f.username} onChange={set('username')} /></div>
        <div><label className="label">البريد الإلكتروني</label><input className="input" dir="ltr" type="email" required value={f.email} onChange={set('email')} /></div>
        <div><label className="label">كلمة المرور (8+ أحرف)</label><input className="input" dir="ltr" type="password" required minLength={8} value={f.password} onChange={set('password')} /></div>
        <div><label className="label">تأكيد كلمة المرور</label><input className="input" dir="ltr" type="password" required value={f.confirm} onChange={set('confirm')} /></div>
        {err && <p className="text-red-400 text-sm">{err}</p>}
        <button className="btn-gold w-full" disabled={busy}>{busy ? '…' : 'إنشاء الحساب'}</button>
      </form>
      <GoogleButton />
      <p className="text-sm mt-4 text-center">لديك حساب؟ <Link to="/login" className="text-gold-400">دخول</Link></p>
    </div>
  );
}
