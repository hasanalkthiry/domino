import { useEffect, useState } from 'react';
import { useParams, useNavigate, Link } from 'react-router-dom';
import { getSocket } from '../services/socket';
import { useAuth } from '../store/auth';

interface LobbyPlayer { id: string; username: string; displayName: string; seat: number; isHost: boolean; connected: boolean; isBot?: boolean }
interface LobbyState {
  code: string; name: string; mode: string; status: string; isPrivate: boolean;
  maxPlayers: number; players: LobbyPlayer[]; hostId: string; inviteUrl: string | null;
}
interface ChatMsg { from: string; body: string; at: number; kind?: string }

export default function RoomLobby() {
  const { code = '' } = useParams();
  const nav = useNavigate();
  const { user } = useAuth();
  const [lobby, setLobby] = useState<LobbyState | null>(null);
  const [chat, setChat] = useState<ChatMsg[]>([]);
  const [msg, setMsg] = useState('');
  const [err, setErr] = useState('');

  useEffect(() => {
    const s = getSocket();
    s.emit('room:join', { code }, (res: any) => {
      if (res?.error) { setErr(res.error); return; }
      setLobby(res.lobby);
      if (res.lobby.status === 'playing') nav(`/game/${code}`);
    });
    const onLobby = (l: LobbyState) => setLobby(l);
    const onChat = (m: ChatMsg) => setChat(c => [...c.slice(-99), m]);
    const onStart = () => nav(`/game/${code}`);
    s.on('room:update', onLobby); s.on('chat:message', onChat); s.on('match:started', onStart);
    return () => { s.off('room:update', onLobby); s.off('chat:message', onChat); s.off('match:started', onStart); };
  }, [code]);

  const start = () => getSocket().emit('room:start', { code }, (r: any) => r?.error && setErr(r.error));
  const leave = () => { getSocket().emit('room:leave', { code }); nav('/rooms'); };
  const kick = (id: string) => getSocket().emit('room:kick', { code, userId: id }, (r: any) => r?.error && setErr(r.error));
  const send = (e: React.FormEvent) => {
    e.preventDefault(); if (!msg.trim()) return;
    getSocket().emit('chat:send', { code, body: msg.trim() });
    setMsg('');
  };

  if (err && !lobby) return <div className="card text-center"><p className="text-red-400 mb-4">{err}</p><Link className="btn-ghost" to="/rooms">عودة للغرف</Link></div>;
  if (!lobby) return <p className="text-center text-slate-400">جاري الدخول للغرفة…</p>;

  const isHost = user?.id === lobby.hostId;
  return (
    <div className="grid md:grid-cols-2 gap-6 fade-in">
      <section className="card">
        <div className="flex justify-between items-center mb-4">
          <h1 className="title-gold text-xl">{lobby.name}</h1>
          <span className="text-xs bg-navy-700 rounded-full px-3 py-1">{lobby.mode === 'yemeni' ? 'يمني' : 'كلاسيكي'}</span>
        </div>
        <div className="bg-navy-950/60 rounded-xl p-3 mb-4 text-sm flex items-center justify-between" dir="ltr">
          <span className="text-slate-400">رمز الغرفة:</span>
          <span className="font-mono text-gold-400 text-lg tracking-widest">{lobby.code}</span>
          <button className="btn-ghost !px-2 !py-1 text-xs" onClick={() => navigator.clipboard.writeText(lobby.inviteUrl || lobby.code)}>نسخ الدعوة</button>
        </div>
        <ul className="space-y-2 mb-4">
          {lobby.players.map(p => (
            <li key={p.id} className="flex items-center gap-3 bg-navy-950/50 rounded-xl px-4 py-2.5">
              <span className={`w-2.5 h-2.5 rounded-full ${p.connected ? 'bg-green-400' : 'bg-slate-600'}`}></span>
              <span className="font-bold flex-1">{p.displayName}{p.isHost && <span className="text-gold-400 text-xs mr-2">المضيف</span>}{p.isBot && <span className="text-slate-400 text-xs mr-2">كمبيوتر</span>}</span>
              {isHost && p.id !== lobby.hostId && <button className="btn-danger !px-2 !py-0.5 text-xs" onClick={() => kick(p.id)}>طرد</button>}
            </li>
          ))}
          {Array.from({ length: lobby.maxPlayers - lobby.players.length }).map((_, i) => (
            <li key={i} className="bg-navy-950/30 rounded-xl px-4 py-2.5 text-slate-600 text-sm">مقعد فارغ…</li>
          ))}
        </ul>
        {err && <p className="text-red-400 text-sm mb-2">{err}</p>}
        <div className="flex gap-2">
          {isHost && <button className="btn-gold flex-1" onClick={start} disabled={lobby.players.length < 2}>بدء المباراة</button>}
          <button className="btn-ghost" onClick={leave}>مغادرة</button>
        </div>
      </section>
      <section className="card flex flex-col">
        <h2 className="font-bold mb-3">دردشة الغرفة</h2>
        <div className="flex-1 min-h-[300px] max-h-[400px] overflow-y-auto space-y-2 mb-3">
          {chat.map((m, i) => (
            <div key={i} className="bg-navy-950/50 rounded-xl px-3 py-2 text-sm">
              <span className="text-gold-400 font-bold ml-2">{m.from}</span>{m.body}
            </div>
          ))}
        </div>
        <form onSubmit={send} className="flex gap-2">
          <input className="input" maxLength={300} placeholder="اكتب رسالة…" value={msg} onChange={e => setMsg(e.target.value)} />
          <button className="btn-gold !px-4">أرسل</button>
        </form>
      </section>
    </div>
  );
}
