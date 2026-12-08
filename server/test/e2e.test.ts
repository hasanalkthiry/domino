// اختبارات تكامل حقيقية: خادم حقيقي + عملاء WebSocket حقيقيون + قاعدة PostgreSQL (PGlite في الذاكرة)
import { describe, it, expect, beforeAll, afterAll } from 'vitest';
import WebSocket from 'ws';
process.env.BOT_FAST = '1'; process.env.ALLOW_TEST_LOGIN = '1'; process.env.ALLOW_MEMORY_DB = '1'; process.env.GOOGLE_CLIENT_ID = 'cid'; process.env.PUBLIC_URL = 'http://localhost';
const { createDb, migrate } = await import('../src/db.js');
const { startApp } = await import('../src/app.js');
import type { AppHandle } from '../src/app.js';

let app: AppHandle; let base: string;
class Client {
  ws!: WebSocket; events: any[] = []; pending = new Map<number, (m: any) => void>(); rid = 0; user: any; token = ''; state: any = null; lobby: any = null;
  constructor(public name: string) {}
  async login(admin = false) {
    const r = await fetch(base + '/auth/test-login', { method: 'POST', body: JSON.stringify({ name: this.name, admin }) }); const j: any = await r.json();
    this.token = j.token; this.user = j.user; await this.connect(); return this;
  }
  connect() {
    return new Promise<void>((resolve) => {
      this.ws = new WebSocket(base.replace('http', 'ws') + '/ws');
      this.ws.on('message', (raw) => {
        const m = JSON.parse(String(raw));
        if (m.t === 'res') { this.pending.get(m.rid)?.(m); this.pending.delete(m.rid); return; }
        if (m.t === 'auth') { resolve(); return; }
        if (m.t === 'evt') {
          this.events.push(m);
          if (m.e === 'match:state') this.state = m.d;
          if (m.e === 'room:lobby') this.lobby = m.d;
          if (m.e === 'room:resume') { this.state = m.d.state; this.lobby = m.d.lobby; }
        }
      });
      this.ws.on('open', () => this.ws.send(JSON.stringify({ t: 'auth', token: this.token })));
    });
  }
  call(t: string, extra: any = {}): Promise<any> {
    const rid = ++this.rid; return new Promise(res => { this.pending.set(rid, res); this.ws.send(JSON.stringify({ t, rid, ...extra })); });
  }
  async waitFor(pred: () => boolean, ms = 8000) { const t0 = Date.now(); while (!pred()) { if (Date.now() - t0 > ms) throw new Error('timeout waiting: ' + this.name); await new Promise(r => setTimeout(r, 20)); } }
  close() { this.ws.close(); }
}
const sleep = (ms: number) => new Promise(r => setTimeout(r, ms));

// لاعب بسيط عبر الواجهة العامة فقط: يلعب أول حركة صالحة، وإلا يسحب، وإلا يمرّر
function autoplay(c: Client, code: string) {
  let seq = 0; let last = '';
  const iv = setInterval(async () => {
    const s = c.state; if (!s || s.status !== 'playing' || s.currentTurnSeat !== s.yourSeat) return;
    const key = `${s.roundNo}:${s.board.length}:${s.boneyardCount}:${s.yourHand.length}:${s.currentTurnSeat}`; if (key === last) return; last = key;
    const fits = (t: number[], e: number | null) => e === null || t[0] === e || t[1] === e;
    const tile = s.yourHand.find((t: number[]) => s.board.length === 0 || fits(t, s.leftEnd) || fits(t, s.rightEnd));
    if (tile) { const side = s.board.length === 0 || fits(tile, s.leftEnd) ? 'left' : 'right'; await c.call('match:play', { code, tile, side, seq: ++seq }); }
    else if (s.boneyardCount > 0) await c.call('match:draw', { code, seq: ++seq });
    else await c.call('match:pass', { code, seq: ++seq });
  }, 15);
  return () => clearInterval(iv);
}

beforeAll(async () => {
  const db = await createDb('', true); await migrate(db); app = await startApp(db, 0, {
    verify: async (code) => { if (code !== 'good') throw new Error('bad'); return { sub: 'g-123', email: 'hasan@example.com', name: 'Hasan G', picture: null }; },
  });
  base = `http://localhost:${app.port}`;
}, 60000);
afterAll(async () => { await app.close(); });

describe('Google flow (التحقق عبر الخادم؛ استدعاء Google نفسه مُحاكى في الاختبار فقط)', () => {
  it('flow → callback → poll تسلّم الرمز مرة واحدة', async () => {
    const f: any = await (await fetch(base + '/auth/flow', { method: 'POST' })).json();
    expect(f.url).toContain('accounts.google.com'); expect(f.url).toContain(f.state);
    expect((await (await fetch(`${base}/auth/flow/poll?state=${f.state}`)).json() as any).status).toBe('pending');
    const cb = await fetch(`${base}/auth/google/callback?code=good&state=${f.state}`); expect(cb.status).toBe(200);
    const p: any = await (await fetch(`${base}/auth/flow/poll?state=${f.state}`)).json(); expect(p.status).toBe('done'); expect(p.token.length).toBeGreaterThan(20);
    expect((await fetch(`${base}/auth/flow/poll?state=${f.state}`)).status).toBe(404);
    const c = new Client('x'); c.token = p.token; await c.connect(); const me = await c.call('me'); expect(me.data.user.email).toBe('hasan@example.com'); c.close();
  });
  it('رمز خاطئ وstate مجهول يُرفضان', async () => {
    const f: any = await (await fetch(base + '/auth/flow', { method: 'POST' })).json();
    expect((await fetch(`${base}/auth/google/callback?code=bad&state=${f.state}`)).status).toBe(400);
    expect(((await (await fetch(`${base}/auth/flow/poll?state=${f.state}`)).json()) as any).status).toBe('error');
    expect((await fetch(`${base}/auth/google/callback?code=good&state=nope`)).status).toBe(400);
  });
  it('اتصال بدون جلسة صالحة مرفوض', async () => {
    const c = new Client('bad'); c.token = 'garbage';
    const ws = new WebSocket(base.replace('http', 'ws') + '/ws'); const r: any = await new Promise(res => { ws.on('message', m => res(JSON.parse(String(m)))); ws.on('open', () => ws.send(JSON.stringify({ t: 'auth', token: 'garbage' }))); });
    expect(r.ok).toBe(false); ws.close(); void c;
  });
});

describe('مباراة 1 ضد 1 حقيقية بين عميلين', () => {
  it('غرفة خاصة، انضمام، بدء، لعب حتى النهاية، إحصائيات وسجل', async () => {
    const a = await new Client('alice').login(); const b = await new Client('bob').login();
    const cr = await a.call('room:create', { opts: { name: 'غرفتي', system: 'draw', maxPlayers: 2, isPrivate: true, turnSeconds: 0, targetScore: 50 } });
    expect(cr.ok).toBe(true); const code = cr.data.lobby.code;
    expect((await b.call('room:join', { code })).ok).toBe(true);
    expect((await b.call('room:start', { code })).ok).toBe(false); // غير المضيف لا يبدأ
    expect((await a.call('room:start', { code })).ok).toBe(true);
    await a.waitFor(() => !!a.state); await b.waitFor(() => !!b.state);
    expect(a.state.yourHand.length).toBe(7); expect(b.state.yourHand.length).toBe(7);
    // منع الغش: حجر ليس في اليد، ودور ليس دوري
    const turner = a.state.currentTurnSeat === a.state.yourSeat ? a : b; const other = turner === a ? b : a;
    const notMine = (() => { for (let x = 0; x < 7; x++) for (let y = x; y < 7; y++) if (!turner.state.yourHand.some((t: number[]) => t[0] === x && t[1] === y || t[0] === y && t[1] === x)) return [x, y]; })();
    const r1 = await other.call('match:play', { code, tile: other.state.yourHand[0], side: 'left', seq: 1 }); expect(r1.ok).toBe(false); // ليس دوره
    const r2 = await turner.call('match:play', { code, tile: notMine, side: 'left', seq: 1 }); expect(r2.ok).toBe(false); // حجر ليس معه
    const stopA = autoplay(a, code), stopB = autoplay(b, code);
    await a.waitFor(() => a.events.some(e => e.e === 'match:ended'), 60000); stopA(); stopB();
    const end = a.events.find(e => e.e === 'match:ended').d; expect(end.winnerId).toBeTruthy(); expect(end.players.length).toBe(2);
    await sleep(300);
    const sa: any = (await a.call('me')).data.stats; const sb: any = (await b.call('me')).data.stats;
    expect(sa.matchesPlayed).toBe(1); expect(sb.matchesPlayed).toBe(1); expect(sa.wins + sb.wins).toBe(1);
    const h: any = await a.call('history'); expect(h.data.matches.length).toBe(1);
    a.close(); b.close();
  }, 90000);
});

describe('غرفة 4 لاعبين: فرق، طرد، غرفة ممتلئة، انقطاع وإعادة اتصال', () => {
  it('2 ضد 2 مع تحقق من ازدحام الغرفة والطرد وإعادة الاتصال', async () => {
    const cs = await Promise.all(['p1', 'p2', 'p3', 'p4', 'p5'].map(n => new Client(n).login()));
    const [p1, p2, p3, p4, p5] = cs;
    const cr = await p1.call('room:create', { opts: { name: 'فرق', system: 'block', maxPlayers: 4, isPrivate: true, turnSeconds: 0, targetScore: 50 } }); const code = cr.data.lobby.code;
    await p2.call('room:join', { code }); await p3.call('room:join', { code });
    expect((await p5.call('room:start', { code })).ok).toBe(false);
    // طرد
    expect((await p2.call('room:kick', { code, userId: p3.user.id })).ok).toBe(false); // غير المضيف
    expect((await p1.call('room:kick', { code, userId: p3.user.id })).ok).toBe(true);
    await p3.waitFor(() => p3.events.some(e => e.e === 'room:kicked'));
    await p3.call('room:join', { code }); await p4.call('room:join', { code });
    const full = await p5.call('room:join', { code }); expect(full.ok).toBe(false); // الخامس ممنوع
    expect((await p1.call('room:start', { code })).ok).toBe(true);
    await Promise.all([p1, p2, p3, p4].map(p => p.waitFor(() => !!p.state)));
    expect(p1.state.rules.playerCount).toBe(4); expect(p1.state.players.length).toBe(4);
    // انقطاع p2 ثم عودته: يستعيد حالته
    p2.close(); await sleep(200);
    const p2b = new Client('p2'); p2b.token = p2.token; p2b.user = p2.user; await p2b.connect();
    await p2b.waitFor(() => !!p2b.state); expect(p2b.state.yourHand.length).toBeGreaterThan(0); expect(p2b.state.yourSeat).toBe(1);
    const stops = [autoplay(p1, code), autoplay(p2b, code), autoplay(p3, code), autoplay(p4, code)];
    await p1.waitFor(() => p1.events.some(e => e.e === 'match:ended'), 80000); stops.forEach(s => s());
    const end = p1.events.find(e => e.e === 'match:ended').d; expect(end.players.length).toBe(4);
    cs.forEach(c => c.close()); p2b.close();
  }, 120000);
});

describe('الأصدقاء، الحظر، الدردشة، الإبلاغ، الإدارة', () => {
  it('طلب صداقة، دعوة، دردشة، حظر يمنع الرسائل، بلاغ، لوحة الإدارة', async () => {
    const a = await new Client('fa').login(); const b = await new Client('fb').login(); const adm = await new Client('boss').login(true);
    expect((await a.call('friend:add', { playerTag: b.user.playerTag })).data.status).toBe('sent');
    await b.waitFor(() => b.events.some(e => e.e === 'friend:request'));
    expect((await a.call('chat:dm', { userId: b.user.id, body: 'hi' })).ok).toBe(false); // ليسا صديقين بعد
    expect((await b.call('friend:accept', { userId: a.user.id })).ok).toBe(true);
    expect((await a.call('friends')).data.friends[0]).toMatchObject({ status: 'friend', online: true });
    expect((await a.call('chat:dm', { userId: b.user.id, body: 'مرحبا' })).ok).toBe(true);
    await b.waitFor(() => b.events.some(e => e.e === 'chat:dm' && e.d.body === 'مرحبا'));
    const room: any = await a.call('room:create', { opts: { name: 'x', maxPlayers: 2, turnSeconds: 0 } }); const code = room.data.lobby.code;
    expect((await a.call('room:invite', { code, userId: b.user.id })).ok).toBe(true);
    await b.waitFor(() => b.events.some(e => e.e === 'room:invite' && e.d.code === code));
    await b.call('room:join', { code });
    expect((await a.call('chat:room', { code, body: 'أحسنت!', kind: 'quick' })).ok).toBe(true);
    expect((await a.call('chat:room', { code, body: 'نص حر خارج القائمة', kind: 'quick' })).ok).toBe(false);
    await b.waitFor(() => b.events.some(e => e.e === 'chat:message' && e.d.body === 'أحسنت!'));
    // حظر: b يحظر a فلا تصله رسائل a ويُفك الصداقة
    await b.call('block', { userId: a.user.id }); const before = b.events.length;
    await a.call('chat:room', { code, body: 'بعد الحظر' }); await sleep(300);
    expect(b.events.slice(before).some(e => e.e === 'chat:message')).toBe(false);
    expect((await a.call('chat:dm', { userId: b.user.id, body: 'x' })).ok).toBe(false);
    expect((await a.call('friend:add', { playerTag: b.user.playerTag })).ok).toBe(false);
    // بلاغ
    expect((await b.call('report', { userId: a.user.id, reason: 'إساءة', details: 'test' })).ok).toBe(true);
    expect((await b.call('report', { userId: b.user.id, reason: 'نفسي' })).ok).toBe(false);
    // الإدارة: مستخدم عادي ممنوع، المشرف يرى البلاغ ويحظر
    expect((await fetch(base + '/admin/api/users', { headers: { authorization: 'Bearer ' + a.token } })).status).toBe(403);
    const rep: any = await (await fetch(base + '/admin/api/reports', { headers: { authorization: 'Bearer ' + adm.token } })).json(); expect(rep.reports.length).toBe(1);
    await fetch(base + '/admin/api/ban', { method: 'POST', headers: { authorization: 'Bearer ' + adm.token }, body: JSON.stringify({ userId: a.user.id, banned: true }) });
    const ws = new WebSocket(base.replace('http', 'ws') + '/ws'); const r: any = await new Promise(res => { ws.on('message', m => res(JSON.parse(String(m)))); ws.on('open', () => ws.send(JSON.stringify({ t: 'auth', token: a.token }))); });
    expect(r.ok).toBe(false); ws.close();
    const logs: any = await (await fetch(base + '/admin/api/logs', { headers: { authorization: 'Bearer ' + adm.token } })).json(); expect(logs.logs.some((l: any) => l.event === 'admin.ban')).toBe(true);
    [a, b, adm].forEach(c => c.close());
  }, 30000);
});

describe('التركيبات الأربع عبر الخادم الحقيقي مع بوتات + سجل الجولات + رفض القديم', () => {
  it('إعدادات قديمة وأهداف غير مسموحة تُرفض عبر WebSocket', async () => {
    const h = await new Client('strict').login();
    const bads: any[] = [{ mode: 'yemeni' }, { layout: '1v3' }, { teams: true }, { system: 'yemeni' }, { maxPlayers: 3 }, { targetScore: 25 }, { targetScore: 501 }, { targetScore: 100.5 }, { targetScore: '100' }];
    for (const b of bads) expect((await h.call('room:create', { opts: { name: 'x', ...b } })).ok, JSON.stringify(b)).toBe(false);
    const ok = await h.call('room:create', { opts: { name: 'x' } }); expect(ok.ok).toBe(true); // الافتراضي: draw، 2، هدف 100
    h.close();
  });
  for (const [system, maxPlayers] of [['draw', 2], ['block', 2], ['draw', 4], ['block', 4]] as const) {
    it(`${maxPlayers} لاعبين + ${system}: مباراة كاملة حتى الهدف 20 مع قرعة مسجلة لكل جولة`, async () => {
      const h = await new Client(`bots-${system}-${maxPlayers}`).login();
      const cr = await h.call('room:create', { opts: { name: 'b', system, maxPlayers, bots: maxPlayers - 1, isPrivate: true, turnSeconds: 0, targetScore: 20 } });
      expect(cr.ok).toBe(true); const code = cr.data.lobby.code;
      expect((await h.call('room:start', { code })).ok).toBe(true);
      await h.waitFor(() => !!h.state);
      expect(h.state.system).toBe(system); expect(h.state.rules.playerCount).toBe(maxPlayers);
      expect(h.state.boneyardCount).toBe(system === 'draw' && maxPlayers === 2 ? 14 : 0);
      expect(h.state.yourHand.length).toBe(7);
      const stop = autoplay(h, code);
      await h.waitFor(() => h.events.some(e => e.e === 'match:ended'), 100000); stop();
      const end = h.events.find(e => e.e === 'match:ended').d;
      expect(end.players.length).toBe(maxPlayers); expect(end.rounds.length).toBeGreaterThan(0);
      end.rounds.forEach((r: any) => { expect(r.turnOrder.length).toBe(maxPlayers); expect(r.starterSeat).toBeLessThan(maxPlayers); });
      if (maxPlayers === 4) { const w = end.players.map((p: any) => p.result); expect(w[0]).toBe(w[2]); expect(w[1]).toBe(w[3]); }
      await sleep(300);
      const rows: any = (await app.db.query('SELECT * FROM round_log WHERE match_id=(SELECT id FROM matches WHERE room_code=$1)', [code])).rows;
      expect(rows.length).toBe(end.rounds.length);
      h.close();
    }, 130000);
  }
  it('المتصدرون: ترتيب حقيقي مرتب، بلا بريد، ولاعب جديد بلا ترتيب', async () => {
    const x = await new Client('lb_new').login();
    const r = await x.call('leaderboard');
    expect(r.ok).toBe(true);
    const ps: any[] = r.data.players;
    expect(Array.isArray(ps)).toBe(true);
    for (let i = 0; i < ps.length; i++) {
      expect(ps[i].rank).toBe(i + 1);
      expect(ps[i]).not.toHaveProperty('email');
      expect(ps[i].matchesPlayed).toBeGreaterThanOrEqual(1);
      if (i > 0) expect(ps[i - 1].wins).toBeGreaterThanOrEqual(ps[i].wins);
    }
    expect(r.data.me).toBeNull();
  });
  it('صفحتا الخصوصية والشروط تُخدمان بلا اسم المنصة القديمة', async () => {
    for (const p of ['/privacy', '/terms']) {
      const r = await fetch(base + p); const h = await r.text();
      expect(r.status).toBe(200); expect(r.headers.get('content-type')).toContain('text/html');
      expect(h).toContain('قروب الأصدقاء'); expect(h).not.toMatch(/bashir/i.source ? /باشير|Bashir Domino/ : /x/);
    }
  });
});

describe('سلامة المقعد وبيانات الجولة عند الانقطاع', () => {
  it('المقعد واليد واللوحة والنقاط والدور لا تتغير بعد الانقطاع، والخصم يرى منقطع ثم متصل', async () => {
    const [a, b] = await Promise.all(['sa', 'sb'].map(n => new Client(n).login()));
    const cr = await a.call('room:create', { opts: { name: 'سلامة', system: 'block', maxPlayers: 2, isPrivate: true, turnSeconds: 0, targetScore: 50 } }); const code = cr.data.lobby.code;
    await b.call('room:join', { code }); expect((await a.call('room:start', { code })).ok).toBe(true);
    await Promise.all([a, b].map(p => p.waitFor(() => !!p.state)));
    await sleep(400);
    const before = JSON.parse(JSON.stringify(b.state));
    b.close();
    await a.waitFor(() => a.state?.players?.some((p: any) => p.connected === false), 5000);
    const b2 = new Client('sb'); b2.token = b.token; b2.user = b.user; await b2.connect();
    await b2.waitFor(() => !!b2.state);
    const after = b2.state;
    for (const k of ['yourSeat', 'yourHand', 'board', 'roundNo', 'currentTurnSeat', 'boneyardCount', 'leftEnd', 'rightEnd', 'status']) expect(after[k]).toEqual(before[k]);
    await a.waitFor(() => a.state.players.every((p: any) => p.connected === true), 5000);
    [a, b2].forEach(c => c.close());
  }, 30000);
});
