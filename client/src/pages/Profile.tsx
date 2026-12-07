import { useState } from 'react';
import { useAuth } from '../store/auth';
import { api } from '../services/api';

export default function Profile() {
  const { user, setUser } = useAuth();
  const [displayName, setDisplayName] = useState(user?.displayName || '');
  const [avatarUrl, setAvatarUrl] = useState(user?.avatarUrl || '');
  const [msg, setMsg] = useState(''); const [err, setErr] = useState('');
  const [privacy, setPrivacy] = useState({ showOnline: true, allowFriendRequests: true });
  if (!user) return null;
  const s = user.stats;
  const save = async () => {
    setMsg(''); setErr('');
    try { const u = await api.patch<any>('/users/me', { displayName, avatarUrl, privacy }); setUser({ ...user, ...u }); setMsg('تم الحفظ'); }
    catch (e: any) { setErr(e.message); }
  };
  const winRate = s && s.matchesPlayed ? Math.round((s.wins / s.matchesPlayed) * 100) : 0;
  return (
    <div className="max-w-2xl mx-auto space-y-6 fade-in">
      <section className="card">
        <h1 className="title-gold text-2xl mb-4">ملفي</h1>
        <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 mb-6 text-center">
          <div className="bg-navy-950/50 rounded-xl p-3"><div className="text-2xl font-extrabold text-gold-400">{s?.level ?? 1}</div><div className="text-xs text-slate-400">المستوى</div></div>
          <div className="bg-navy-950/50 rounded-xl p-3"><div className="text-2xl font-extrabold">{s?.xp ?? 0}</div><div className="text-xs text-slate-400">XP</div></div>
          <div className="bg-navy-950/50 rounded-xl p-3"><div className="text-2xl font-extrabold">{s?.matchesPlayed ?? 0}</div><div className="text-xs text-slate-400">مباراة</div></div>
          <div className="bg-navy-950/50 rounded-xl p-3"><div className="text-2xl font-extrabold">{winRate}%</div><div className="text-xs text-slate-400">نسبة الفوز</div></div>
          <div className="bg-navy-950/50 rounded-xl p-3"><div className="text-2xl font-extrabold text-green-400">{s?.wins ?? 0}</div><div className="text-xs text-slate-400">فوز</div></div>
          <div className="bg-navy-950/50 rounded-xl p-3"><div className="text-2xl font-extrabold text-red-400">{s?.losses ?? 0}</div><div className="text-xs text-slate-400">خسارة</div></div>
          <div className="bg-navy-950/50 rounded-xl p-3"><div className="text-2xl font-extrabold">{s?.bestWinStreak ?? 0}</div><div className="text-xs text-slate-400">أفضل سلسلة</div></div>
          <div className="bg-navy-950/50 rounded-xl p-3"><div className="text-2xl font-extrabold">{s?.totalPoints ?? 0}</div><div className="text-xs text-slate-400">مجموع النقاط</div></div>
        </div>
        <div className="space-y-3">
          <div><label className="label">الاسم الظاهر</label><input className="input" value={displayName} maxLength={30} onChange={e => setDisplayName(e.target.value)} /></div>
          <div><label className="label">رابط الصورة الشخصية</label><input className="input" dir="ltr" value={avatarUrl} onChange={e => setAvatarUrl(e.target.value)} placeholder="https://…" /></div>
          <label className="flex items-center gap-2 text-sm"><input type="checkbox" checked={privacy.showOnline} onChange={e => setPrivacy({ ...privacy, showOnline: e.target.checked })} /> إظهار حالة اتصالي</label>
          <label className="flex items-center gap-2 text-sm"><input type="checkbox" checked={privacy.allowFriendRequests} onChange={e => setPrivacy({ ...privacy, allowFriendRequests: e.target.checked })} /> السماح بطلبات الصداقة</label>
          {msg && <p className="text-green-400 text-sm">{msg}</p>}{err && <p className="text-red-400 text-sm">{err}</p>}
          <button className="btn-gold" onClick={save}>حفظ</button>
        </div>
      </section>
    </div>
  );
}
