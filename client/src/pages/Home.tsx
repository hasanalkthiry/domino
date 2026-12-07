import { Link } from 'react-router-dom';
import { useAuth } from '../store/auth';
import { useEffect, useState } from 'react';
import { api } from '../services/api';

interface RoomSummary { code: string; name: string; mode: string; players: number; maxPlayers: number; isPrivate: boolean; status: string }
interface LeaderRow { username: string; displayName: string; xp: number; level: number; wins: number }

export default function Home() {
  const { user } = useAuth();
  const [rooms, setRooms] = useState<RoomSummary[]>([]);
  const [top, setTop] = useState<LeaderRow[]>([]);
  useEffect(() => {
    api.get<{ rooms: RoomSummary[] }>('/rooms').then(r => setRooms(r.rooms)).catch(() => {});
    api.get<{ top: LeaderRow[] }>('/stats/leaderboard?limit=5').then(r => setTop(r.top)).catch(() => {});
  }, []);
  return (
    <div className="space-y-8 fade-in">
      <section className="card text-center py-10 bg-gradient-to-b from-navy-800 to-navy-900">
        <img src="/icons/domino.png" alt="دومينو" className="w-24 h-24 mx-auto mb-4 drop-shadow-[0_0_18px_rgba(224,154,53,.45)]" />
        <h1 className="text-3xl sm:text-4xl font-extrabold title-gold mb-2">Bashir Domino</h1>
        <p className="text-slate-400 mb-6">دومينو أونلاين مع أصدقائك — غرف عامة وخاصة، صوت مباشر، وتصنيف أسبوعي</p>
        <div className="flex gap-3 justify-center">
          {user ? <Link to="/rooms" className="btn-gold text-lg !px-8">العب الآن</Link> : <>
            <Link to="/register" className="btn-gold text-lg !px-8">ابدأ اللعب</Link>
            <Link to="/login" className="btn-ghost text-lg">تسجيل الدخول</Link>
          </>}
        </div>
      </section>

      <div className="grid md:grid-cols-2 gap-6">
        <section className="card">
          <h2 className="font-bold text-lg mb-3 flex justify-between">الغرف المتاحة <Link to="/rooms" className="text-gold-400 text-sm">الكل ←</Link></h2>
          {rooms.length === 0 && <p className="text-slate-500 text-sm">لا غرف عامة حالياً — أنشئ غرفتك!</p>}
          <ul className="space-y-2">
            {rooms.slice(0, 5).map(r => (
              <li key={r.code} className="flex items-center justify-between bg-navy-950/50 rounded-xl px-4 py-2.5">
                <span className="font-bold">{r.name}</span>
                <span className="text-xs text-slate-400">{r.mode === 'yemeni' ? 'يمني' : 'كلاسيكي'} · {r.players}/{r.maxPlayers}</span>
                <Link to={`/room/${r.code}`} className="btn-gold !px-3 !py-1 text-xs">انضم</Link>
              </li>
            ))}
          </ul>
        </section>
        <section className="card">
          <h2 className="font-bold text-lg mb-3">المتصدرون</h2>
          <ul className="space-y-2">
            {top.map((t, i) => (
              <li key={t.username} className="flex items-center gap-3 bg-navy-950/50 rounded-xl px-4 py-2.5">
                <span className={i === 0 ? 'text-gold-400 font-extrabold' : 'text-slate-400'}>#{i + 1}</span>
                <span className="font-bold flex-1">{t.displayName}</span>
                <span className="text-xs text-slate-400">مستوى {t.level}</span>
                <span className="text-gold-400 text-sm font-bold">{t.xp} XP</span>
              </li>
            ))}
            {top.length === 0 && <p className="text-slate-500 text-sm">لا لاعبون بعد.</p>}
          </ul>
        </section>
      </div>
    </div>
  );
}
