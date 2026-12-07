import { Link, NavLink, Outlet, useNavigate } from 'react-router-dom';
import { useAuth } from '../store/auth';
import { useEffect, useState } from 'react';
import { api } from '../services/api';

export default function Layout() {
  const { user, logout } = useAuth();
  const nav = useNavigate();
  const [notifs, setNotifs] = useState<number>(0);
  useEffect(() => {
    if (!user) return;
    api.get<{ count: number }>('/users/notifications/count').then(r => setNotifs(r.count)).catch(() => {});
  }, [user]);
  return (
    <div className="min-h-full flex flex-col">
      <header className="sticky top-0 z-20 bg-navy-900/90 backdrop-blur border-b border-navy-700/60">
        <div className="max-w-6xl mx-auto px-4 h-16 flex items-center gap-4">
          <Link to="/" className="flex items-center gap-2">
            <img src="/icons/domino.png" alt="" className="w-8 h-8" />
            <span className="title-gold text-lg">Bashir Domino</span>
          </Link>
          <nav className="flex-1 flex items-center gap-1 text-sm">
            {user && <>
              <NavLink className={({ isActive }) => `nav-link ${isActive ? 'active' : ''}`} to="/rooms"><img src="/icons/play.png" alt="" className="w-4 h-4 opacity-80" />الغرف</NavLink>
              <NavLink className={({ isActive }) => `nav-link ${isActive ? 'active' : ''}`} to="/friends"><img src="/icons/users.png" alt="" className="w-4 h-4 opacity-80" />الأصدقاء</NavLink>
              <NavLink className={({ isActive }) => `nav-link ${isActive ? 'active' : ''}`} to="/leaderboard"><img src="/icons/trophy.png" alt="" className="w-4 h-4 opacity-80" />المتصدرون</NavLink>
              <NavLink className={({ isActive }) => `nav-link ${isActive ? 'active' : ''}`} to="/matches">مبارياتي</NavLink>
              {user.role === 'ADMIN' && <NavLink className={({ isActive }) => `nav-link text-gold-400 ${isActive ? 'active' : ''}`} to="/admin"><img src="/icons/crown.png" alt="" className="w-4 h-4" />الإدارة</NavLink>}
            </>}
            {!user && <NavLink className={({ isActive }) => `nav-link ${isActive ? 'active' : ''}`} to="/leaderboard"><img src="/icons/trophy.png" alt="" className="w-4 h-4 opacity-80" />المتصدرون</NavLink>}
          </nav>
          {user ? (
            <div className="flex items-center gap-2">
              <Link to="/profile" className="relative flex items-center gap-2 px-3 py-1.5 rounded-xl bg-navy-800 hover:bg-navy-700">
                <span className="w-7 h-7 rounded-full bg-gold-500/80 grid place-items-center text-navy-900 font-bold text-sm">
                  {user.avatarUrl ? <img src={user.avatarUrl} className="w-7 h-7 rounded-full object-cover" /> : user.displayName[0]}
                </span>
                <span className="text-sm font-bold hidden sm:inline">{user.displayName}</span>
                {notifs > 0 && <span className="absolute -top-1 -left-1 bg-red-500 text-white text-xs rounded-full w-5 h-5 grid place-items-center">{notifs}</span>}
              </Link>
              <button className="btn-ghost text-sm !px-3 !py-1.5" onClick={async () => { await logout(); nav('/'); }}>خروج</button>
            </div>
          ) : (
            <div className="flex gap-2">
              <Link className="btn-ghost !px-4 !py-1.5 text-sm" to="/login">دخول</Link>
              <Link className="btn-gold !px-4 !py-1.5 text-sm" to="/register">حساب جديد</Link>
            </div>
          )}
        </div>
      </header>
      <main className="flex-1 max-w-6xl w-full mx-auto px-4 py-6">
        <Outlet />
      </main>
      <footer className="text-center text-xs text-slate-500 pb-4 space-y-1">
        <p>Bashir Domino — لعبة اجتماعية ترفيهية، بلا أموال حقيقية</p>
        <p>الأيقونات من <a href="https://www.flaticon.com" target="_blank" rel="noreferrer" className="underline hover:text-slate-300">Flaticon</a></p>
        <p><a href="/privacy" className="underline hover:text-slate-300">سياسة الخصوصية</a> · <a href="/terms" className="underline hover:text-slate-300">شروط الاستخدام</a></p>
      </footer>
    </div>
  );
}
