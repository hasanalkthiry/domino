import { useEffect, useState } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { api } from '../services/api';
import { getSocket } from '../services/socket';

interface RoomSummary { code: string; name: string; mode: string; players: number; maxPlayers: number; isPrivate: boolean; status: string }

export default function Rooms() {
  const [rooms, setRooms] = useState<RoomSummary[]>([]);
  const [joinCode, setJoinCode] = useState('');
  const [showCreate, setShowCreate] = useState(false);
  const [err, setErr] = useState('');
  const nav = useNavigate();
  const [form, setForm] = useState({ name: '', mode: 'classic', maxPlayers: 2, isPrivate: false, turnSeconds: 30, targetScore: 100, allowSpectators: true, autoStart: true });

  const load = () => api.get<{ rooms: RoomSummary[] }>('/rooms').then(r => setRooms(r.rooms)).catch(() => {});
  useEffect(() => { load(); const t = setInterval(load, 5000); return () => clearInterval(t); }, []);

  const quickMatch = async () => {
    setErr('');
    try {
      const r = await api.post<{ code: string }>('/matchmaking/quick', { mode: 'classic' });
      nav(`/room/${r.code}`);
    } catch (e: any) { setErr(e.message); }
  };
  const [soloMode, setSoloMode] = useState('1v1');
  const solo = async () => {
    setErr('');
    try {
      const body = soloMode === 'teams' ? { maxPlayers: 4, teams: true }
        : { maxPlayers: soloMode === '4ffa' ? 4 : 2 };
      const r = await api.post<{ code: string }>('/rooms/solo', body);
      nav(`/room/${r.code}`);
    } catch (e: any) { setErr(e.message); }
  };
  const create = async () => {
    setErr('');
    try {
      const r = await api.post<{ code: string }>('/rooms', form);
      nav(`/room/${r.code}`);
    } catch (e: any) { setErr(e.message); }
  };
  const joinByCode = () => { if (joinCode.trim()) nav(`/room/${joinCode.trim().toUpperCase()}`); };

  return (
    <div className="space-y-6 fade-in">
      <div className="flex flex-wrap gap-3 items-center justify-between">
        <h1 className="title-gold text-2xl">الغرف</h1>
        <div className="flex gap-2 items-center">
          <button className="btn-gold" onClick={quickMatch}>مباراة سريعة</button>
          <button className="btn-gold" onClick={solo}><img src="/icons/robot.png" alt="" className="w-5 h-5" /> لعب فردي</button>
          <select className="input !w-auto !py-1.5 text-sm" value={soloMode} onChange={e => setSoloMode(e.target.value)} title="وضع اللعب الفردي">
            <option value="1v1">ضد بوت</option>
            <option value="4ffa">ضد 3 بوتات</option>
            <option value="teams">مع بوت ضد بوتين</option>
          </select>
          <button className="btn-ghost" onClick={() => setShowCreate(true)}>إنشاء غرفة</button>
        </div>
      </div>
      <div className="flex gap-2">
        <input className="input max-w-xs" dir="ltr" placeholder="رمز الغرفة" value={joinCode} onChange={e => setJoinCode(e.target.value)} />
        <button className="btn-ghost" onClick={joinByCode}>انضم بالرمز</button>
      </div>
      {err && <p className="text-red-400 text-sm">{err}</p>}
      <div className="grid sm:grid-cols-2 lg:grid-cols-3 gap-4">
        {rooms.map(r => (
          <div key={r.code} className="card !p-4 flex flex-col gap-2">
            <div className="flex justify-between items-center">
              <span className="font-bold">{r.name}</span>
              <span className="text-xs bg-navy-700 rounded-full px-2 py-0.5">{r.mode === 'yemeni' ? 'يمني' : 'كلاسيكي'}</span>
            </div>
            <div className="text-sm text-slate-400">{r.players}/{r.maxPlayers} لاعبين · {r.status === 'playing' ? 'جارية' : 'انتظار'}</div>
            <Link to={`/room/${r.code}`} className="btn-gold !py-1.5 text-sm mt-1">انضمام</Link>
          </div>
        ))}
        {rooms.length === 0 && <p className="text-slate-500">لا غرف عامة الآن. أنشئ واحدة أو العب مباراة سريعة!</p>}
      </div>

      {showCreate && (
        <div className="fixed inset-0 bg-black/70 grid place-items-center z-30 p-4" onClick={() => setShowCreate(false)}>
          <div className="card w-full max-w-md" onClick={e => e.stopPropagation()}>
            <h2 className="title-gold text-xl mb-4">إنشاء غرفة</h2>
            <div className="space-y-3">
              <div><label className="label">اسم الغرفة</label><input className="input" maxLength={40} value={form.name} onChange={e => setForm({ ...form, name: e.target.value })} /></div>
              <div className="grid grid-cols-2 gap-3">
                <div><label className="label">اللاعبون</label>
                  <select className="input" value={form.maxPlayers} onChange={e => setForm({ ...form, maxPlayers: +e.target.value })}>
                    <option value={2}>2</option><option value={4}>4</option>
                  </select></div>
                <div><label className="label">مدة الدور (ث)</label><input className="input" type="number" min={0} max={120} value={form.turnSeconds} onChange={e => setForm({ ...form, turnSeconds: +e.target.value })} /></div>
                <div><label className="label">نقاط الهدف</label><input className="input" type="number" min={10} max={500} value={form.targetScore} onChange={e => setForm({ ...form, targetScore: +e.target.value })} /></div>
              </div>
              <label className="flex items-center gap-2 text-sm"><input type="checkbox" checked={form.isPrivate} onChange={e => setForm({ ...form, isPrivate: e.target.checked })} /> غرفة خاصة (برمز سري)</label>
              <label className="flex items-center gap-2 text-sm"><input type="checkbox" checked={form.allowSpectators} onChange={e => setForm({ ...form, allowSpectators: e.target.checked })} /> السماح بالمتفرجين</label>
              <label className="flex items-center gap-2 text-sm"><input type="checkbox" checked={form.autoStart} onChange={e => setForm({ ...form, autoStart: e.target.checked })} /> بدء تلقائي عند الاكتمال</label>
              <div className="flex gap-2 pt-2">
                <button className="btn-gold flex-1" onClick={create} disabled={!form.name.trim()}>إنشاء</button>
                <button className="btn-ghost" onClick={() => setShowCreate(false)}>إلغاء</button>
              </div>
            </div>
          </div>
        </div>
      )}
    </div>
  );
}
