import { useEffect, useState } from 'react';
import { api } from '../services/api';

interface Row { username: string; displayName: string; xp: number; level: number; wins: number; matchesPlayed: number; points?: number }

export default function Leaderboard() {
  const [tab, setTab] = useState<'global' | 'weekly' | 'monthly'>('global');
  const [rows, setRows] = useState<Row[]>([]);
  useEffect(() => {
    api.get<{ top: Row[] }>(`/stats/leaderboard?period=${tab}&limit=50`).then(r => setRows(r.top)).catch(() => {});
  }, [tab]);
  return (
    <div className="max-w-2xl mx-auto fade-in">
      <h1 className="title-gold text-2xl mb-4">المتصدرون</h1>
      <div className="flex gap-2 mb-4">
        {(['global', 'weekly', 'monthly'] as const).map(t => (
          <button key={t} className={tab === t ? 'btn-gold !py-1.5 text-sm' : 'btn-ghost !py-1.5 text-sm'} onClick={() => setTab(t)}>
            {t === 'global' ? 'عام' : t === 'weekly' ? 'أسبوعي' : 'شهري'}
          </button>
        ))}
      </div>
      <div className="card !p-2">
        {rows.map((r, i) => (
          <div key={r.username} className={`flex items-center gap-3 rounded-xl px-4 py-2.5 ${i < 3 ? 'bg-gold-400/10' : ''}`}>
            <span className={`w-8 font-extrabold ${i === 0 ? 'text-gold-400' : 'text-slate-400'}`}>{i === 0 ? '🥇' : i === 1 ? '🥈' : i === 2 ? '🥉' : `#${i + 1}`}</span>
            <span className="flex-1 font-bold">{r.displayName} <span className="text-slate-500 text-xs">@{r.username}</span></span>
            <span className="text-xs text-slate-400">مستوى {r.level}</span>
            <span className="text-gold-400 font-bold text-sm">{tab === 'global' ? `${r.xp} XP` : `${r.points ?? 0} نقطة`}</span>
          </div>
        ))}
        {rows.length === 0 && <p className="text-slate-500 text-sm p-3">لا بيانات بعد.</p>}
      </div>
    </div>
  );
}
