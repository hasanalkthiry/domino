import { useEffect, useState } from 'react';
import { api } from '../services/api';

interface Overview { totalUsers: number; activeNow: number; liveMatches: number; openRooms: number; finishedMatches: number }
interface UserRow { id: string; username: string; displayName: string; email: string; role: string; bannedAt: string | null; createdAt: string }
interface ReportRow { id: string; reporter: string; reported: string; reason: string; status: string; createdAt: string }
interface EventRow { id: string; actor: string; action: string; targetId: string; createdAt: string }

export default function Admin() {
  const [ov, setOv] = useState<Overview | null>(null);
  const [users, setUsers] = useState<UserRow[]>([]);
  const [reports, setReports] = useState<ReportRow[]>([]);
  const [events, setEvents] = useState<EventRow[]>([]);
  const [q, setQ] = useState('');
  const [tab, setTab] = useState<'users' | 'reports' | 'events' | 'settings'>('users');
  const [settings, setSettings] = useState<Record<string, any>>({});

  const load = () => {
    api.get<Overview>('/admin/overview').then(setOv).catch(() => {});
    api.get<{ users: UserRow[] }>(`/admin/users?q=${encodeURIComponent(q)}`).then(r => setUsers(r.users)).catch(() => {});
    api.get<{ reports: ReportRow[] }>('/admin/reports').then(r => setReports(r.reports)).catch(() => {});
    api.get<{ events: EventRow[] }>('/admin/events').then(r => setEvents(r.events)).catch(() => {});
    api.get<{ settings: Record<string, any> }>('/admin/settings').then(r => setSettings(r.settings)).catch(() => {});
  };
  useEffect(load, [q]);
  const ban = async (id: string, banIt: boolean) => {
    const reason = banIt ? prompt('سبب الحظر:') || '' : '';
    await api.post(`/admin/users/${id}/${banIt ? 'ban' : 'unban'}`, { reason }); load();
  };
  const setRole = async (id: string, role: string) => { await api.post(`/admin/users/${id}/role`, { role }); load(); };
  const reviewReport = async (id: string, status: string) => { await api.post(`/admin/reports/${id}`, { status }); load(); };
  const saveSettings = async () => { await api.post('/admin/settings', settings); load(); };

  return (
    <div className="space-y-6 fade-in">
      <h1 className="title-gold text-2xl">لوحة الإدارة</h1>
      {ov && (
        <div className="grid grid-cols-2 sm:grid-cols-5 gap-3 text-center">
          {[['مستخدم', ov.totalUsers], ['متصل الآن', ov.activeNow], ['مباريات جارية', ov.liveMatches], ['غرف مفتوحة', ov.openRooms], ['مباريات مكتملة', ov.finishedMatches]].map(([l, v]) => (
            <div key={l} className="card !p-3"><div className="text-2xl font-extrabold text-gold-400">{v}</div><div className="text-xs text-slate-400">{l}</div></div>
          ))}
        </div>
      )}
      <div className="flex gap-2">
        {(['users', 'reports', 'events', 'settings'] as const).map(t => (
          <button key={t} className={tab === t ? 'btn-gold !py-1.5 text-sm' : 'btn-ghost !py-1.5 text-sm'} onClick={() => setTab(t)}>
            {t === 'users' ? 'المستخدمون' : t === 'reports' ? 'البلاغات' : t === 'events' ? 'سجل الأحداث' : 'الإعدادات'}
          </button>
        ))}
      </div>
      {tab === 'users' && (
        <section className="card">
          <input className="input max-w-xs mb-3" placeholder="بحث بالاسم أو البريد" value={q} onChange={e => setQ(e.target.value)} />
          {users.map(u => (
            <div key={u.id} className="flex flex-wrap items-center gap-2 bg-navy-950/50 rounded-xl px-4 py-2.5 mb-2 text-sm">
              <span className="font-bold flex-1">{u.displayName} <span className="text-slate-500">@{u.username}</span></span>
              <span className="text-xs text-slate-500" dir="ltr">{u.email}</span>
              <span className={`text-xs ${u.role === 'ADMIN' ? 'text-gold-400' : 'text-slate-400'}`}>{u.role}</span>
              {u.bannedAt ? <span className="text-red-400 text-xs">محظور</span> : null}
              <button className="btn-ghost !px-2 !py-0.5 text-xs" onClick={() => setRole(u.id, u.role === 'ADMIN' ? 'USER' : 'ADMIN')}>{u.role === 'ADMIN' ? 'إزالة إدارة' : 'تعيين مدير'}</button>
              <button className={u.bannedAt ? 'btn-gold !px-2 !py-0.5 text-xs' : 'btn-danger !px-2 !py-0.5 text-xs'} onClick={() => ban(u.id, !u.bannedAt)}>{u.bannedAt ? 'فك الحظر' : 'حظر'}</button>
            </div>
          ))}
        </section>
      )}
      {tab === 'reports' && (
        <section className="card">
          {reports.map(r => (
            <div key={r.id} className="bg-navy-950/50 rounded-xl px-4 py-2.5 mb-2 text-sm">
              <div className="flex justify-between"><span><b>{r.reporter}</b> أبلغ عن <b>{r.reported}</b></span><span className="text-xs text-slate-500">{r.status}</span></div>
              <p className="text-slate-400 my-1">{r.reason}</p>
              {r.status === 'OPEN' && <div className="flex gap-2">
                <button className="btn-gold !px-2 !py-0.5 text-xs" onClick={() => reviewReport(r.id, 'REVIEWED')}>تمت المراجعة</button>
                <button className="btn-ghost !px-2 !py-0.5 text-xs" onClick={() => reviewReport(r.id, 'DISMISSED')}>تجاهل</button>
              </div>}
            </div>
          ))}
          {reports.length === 0 && <p className="text-slate-500 text-sm">لا بلاغات.</p>}
        </section>
      )}
      {tab === 'events' && (
        <section className="card">
          {events.map(e => <div key={e.id} className="text-sm bg-navy-950/50 rounded-lg px-3 py-1.5 mb-1"><b className="text-gold-400">{e.actor}</b> {e.action} <span className="text-slate-500" dir="ltr">{e.targetId}</span> <span className="text-xs text-slate-600">{new Date(e.createdAt).toLocaleString('ar')}</span></div>)}
        </section>
      )}
      {tab === 'settings' && (
        <section className="card space-y-3">
          <p className="text-sm text-slate-400">قواعد الأنماط القابلة للضبط (JSON لكل نمط):</p>
          {Object.entries(settings).map(([k, v]) => (
            <div key={k}>
              <label className="label">{k}</label>
              <textarea className="input font-mono text-xs" dir="ltr" rows={5} value={typeof v === 'string' ? v : JSON.stringify(v, null, 1)}
                onChange={e => setSettings({ ...settings, [k]: e.target.value })} />
            </div>
          ))}
          <button className="btn-gold" onClick={saveSettings}>حفظ الإعدادات</button>
        </section>
      )}
    </div>
  );
}
