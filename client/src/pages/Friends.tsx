import { useEffect, useState } from 'react';
import { api } from '../services/api';

interface Friend { id: string; username: string; displayName: string; online: boolean }
interface Request { id: string; from: Friend }

export default function Friends() {
  const [friends, setFriends] = useState<Friend[]>([]);
  const [requests, setRequests] = useState<Request[]>([]);
  const [addName, setAddName] = useState('');
  const [msg, setMsg] = useState(''); const [err, setErr] = useState('');
  const [dmWith, setDmWith] = useState<Friend | null>(null);
  const [dm, setDm] = useState<{ from: string; body: string }[]>([]);
  const [dmText, setDmText] = useState('');

  const load = () => {
    api.get<{ friends: Friend[] }>('/friends').then(r => setFriends(r.friends)).catch(() => {});
    api.get<{ requests: Request[] }>('/friends/requests').then(r => setRequests(r.requests)).catch(() => {});
  };
  useEffect(load, []);
  const add = async () => {
    setMsg(''); setErr('');
    try { await api.post('/friends/request', { username: addName.trim() }); setMsg('أُرسل الطلب'); setAddName(''); }
    catch (e: any) { setErr(e.message); }
  };
  const respond = async (id: string, accept: boolean) => {
    await api.post(`/friends/respond`, { requestId: id, accept }); load();
  };
  const remove = async (id: string) => { await api.del(`/friends/${id}`); load(); };
  const block = async (id: string) => { await api.post('/friends/block', { userId: id }); load(); };
  const invite = (id: string) => {
    const code = prompt('رمز الغرفة للدعوة:');
    if (code) api.post('/friends/invite', { userId: id, roomCode: code.toUpperCase() }).then(() => setMsg('أُرسلت الدعوة')).catch((e) => setErr(e.message));
  };
  const openDm = async (f: Friend) => {
    setDmWith(f);
    const r = await api.get<{ messages: any[] }>(`/chat/dm/${f.id}`);
    setDm(r.messages);
  };
  const sendDm = async (e: React.FormEvent) => {
    e.preventDefault(); if (!dmWith || !dmText.trim()) return;
    await api.post(`/chat/dm/${dmWith.id}`, { body: dmText.trim() });
    setDmText(''); openDm(dmWith);
  };

  return (
    <div className="max-w-2xl mx-auto space-y-6 fade-in">
      <h1 className="title-gold text-2xl">الأصدقاء</h1>
      <div className="flex gap-2">
        <input className="input" dir="ltr" placeholder="اسم المستخدم" value={addName} onChange={e => setAddName(e.target.value)} />
        <button className="btn-gold" onClick={add}>إضافة</button>
      </div>
      {msg && <p className="text-green-400 text-sm">{msg}</p>}{err && <p className="text-red-400 text-sm">{err}</p>}
      {requests.length > 0 && (
        <section className="card">
          <h2 className="font-bold mb-2">طلبات الصداقة</h2>
          {requests.map(r => (
            <div key={r.id} className="flex items-center gap-3 bg-navy-950/50 rounded-xl px-4 py-2 mb-2">
              <span className="flex-1 font-bold">{r.from.displayName}</span>
              <button className="btn-gold !px-3 !py-1 text-xs" onClick={() => respond(r.id, true)}>قبول</button>
              <button className="btn-danger !px-3 !py-1 text-xs" onClick={() => respond(r.id, false)}>رفض</button>
            </div>
          ))}
        </section>
      )}
      <section className="card">
        <h2 className="font-bold mb-2">أصدقائي ({friends.length})</h2>
        {friends.map(f => (
          <div key={f.id} className="flex items-center gap-3 bg-navy-950/50 rounded-xl px-4 py-2.5 mb-2">
            <span className={`w-2.5 h-2.5 rounded-full ${f.online ? 'bg-green-400' : 'bg-slate-600'}`}></span>
            <span className="flex-1 font-bold">{f.displayName}</span>
            <button className="btn-ghost !px-2 !py-1 text-xs" onClick={() => openDm(f)}>رسالة</button>
            <button className="btn-ghost !px-2 !py-1 text-xs" onClick={() => invite(f.id)}>دعوة لغرفة</button>
            <button className="btn-ghost !px-2 !py-1 text-xs" onClick={() => remove(f.id)}>إزالة</button>
            <button className="btn-danger !px-2 !py-1 text-xs" onClick={() => block(f.id)}>حظر</button>
          </div>
        ))}
        {friends.length === 0 && <p className="text-slate-500 text-sm">لا أصدقاء بعد — أضف باسم المستخدم.</p>}
      </section>
      {dmWith && (
        <div className="fixed inset-0 bg-black/70 grid place-items-center z-30 p-4" onClick={() => setDmWith(null)}>
          <div className="card w-full max-w-md" onClick={e => e.stopPropagation()}>
            <h3 className="title-gold mb-3">محادثة مع {dmWith.displayName}</h3>
            <div className="max-h-64 overflow-y-auto space-y-1 mb-3">
              {dm.map((m, i) => <div key={i} className="text-sm bg-navy-950/50 rounded-lg px-2 py-1"><b className="text-gold-400 ml-1">{m.from}</b>{m.body}</div>)}
            </div>
            <form onSubmit={sendDm} className="flex gap-2">
              <input className="input" maxLength={300} value={dmText} onChange={e => setDmText(e.target.value)} />
              <button className="btn-gold !px-4">أرسل</button>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
