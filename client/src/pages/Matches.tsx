import { useEffect, useState } from 'react';
import { api } from '../services/api';

interface M { id: string; mode: string; endedAt: string; result: string; finalScore: number; players: { displayName: string; result: string; finalScore: number }[] }

export default function Matches() {
  const [matches, setMatches] = useState<M[]>([]);
  useEffect(() => { api.get<{ matches: M[] }>('/users/me/matches').then(r => setMatches(r.matches)).catch(() => {}); }, []);
  return (
    <div className="max-w-2xl mx-auto fade-in">
      <h1 className="title-gold text-2xl mb-4">آخر المباريات</h1>
      <div className="space-y-2">
        {matches.map(m => (
          <div key={m.id} className="card !p-4 flex items-center gap-4">
            <span className={`text-lg font-extrabold ${m.result === 'WIN' ? 'text-green-400' : m.result === 'LOSS' ? 'text-red-400' : 'text-slate-400'}`}>
              {m.result === 'WIN' ? 'فوز' : m.result === 'LOSS' ? 'خسارة' : m.result === 'DRAW' ? 'تعادل' : 'انسحاب'}
            </span>
            <div className="flex-1">
              <div className="text-sm">{m.players.map(p => `${p.displayName} (${p.finalScore})`).join(' ضد ')}</div>
              <div className="text-xs text-slate-500">{m.mode === 'yemeni' ? 'يمني' : 'كلاسيكي'} · {new Date(m.endedAt).toLocaleString('ar')}</div>
            </div>
          </div>
        ))}
        {matches.length === 0 && <p className="text-slate-500">لا مباريات بعد — العب أول مباراة!</p>}
      </div>
    </div>
  );
}
