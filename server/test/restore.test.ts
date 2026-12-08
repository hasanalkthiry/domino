// استعادة المباريات بعد إعادة تشغيل الخادم (محاكاة: إغلاق التطبيق ثم تشغيل تطبيق جديد على نفس قاعدة البيانات)
import { describe, it, expect } from 'vitest';
import WebSocket from 'ws';
process.env.BOT_FAST = '1'; process.env.ALLOW_TEST_LOGIN = '1'; process.env.ALLOW_MEMORY_DB = '1'; process.env.GOOGLE_CLIENT_ID = 'cid'; process.env.PUBLIC_URL = 'http://localhost';
const { createDb, migrate } = await import('../src/db.js');
const { startApp } = await import('../src/app.js');

class C {
  ws!: WebSocket; state: any = null; lobby: any = null; token = ''; user: any; pending = new Map<number, (m: any) => void>(); rid = 0; events: any[] = [];
  constructor(public base: string, public name: string) {}
  async login() { const j: any = await (await fetch(this.base + '/auth/test-login', { method: 'POST', body: JSON.stringify({ name: this.name }) })).json(); this.token = j.token; this.user = j.user; await this.connect(); return this; }
  connect() {
    return new Promise<void>((res) => {
      this.ws = new WebSocket(this.base.replace('http', 'ws') + '/ws');
      this.ws.on('message', (raw) => {
        const m = JSON.parse(String(raw));
        if (m.t === 'res') { this.pending.get(m.rid)?.(m); this.pending.delete(m.rid); return; }
        if (m.t === 'auth') { res(); return; }
        if (m.t === 'evt') { this.events.push(m); if (m.e === 'match:state') this.state = m.d; if (m.e === 'room:resume') { this.state = m.d.state; this.lobby = m.d.lobby; } }
      });
      this.ws.on('open', () => this.ws.send(JSON.stringify({ t: 'auth', token: this.token })));
    });
  }
  call(t: string, extra: any = {}): Promise<any> { const rid = ++this.rid; return new Promise(r => { this.pending.set(rid, r); this.ws.send(JSON.stringify({ t, rid, ...extra })); }); }
  async waitFor(p: () => boolean, ms = 8000) { const t0 = Date.now(); while (!p()) { if (Date.now() - t0 > ms) throw new Error('timeout ' + this.name); await new Promise(r => setTimeout(r, 20)); } }
}
const sleep = (ms: number) => new Promise(r => setTimeout(r, ms));
const fits = (t: number[], e: number | null) => e === null || t[0] === e || t[1] === e;
async function playOne(c: C, code: string, seq: number) {
  const s = c.state; const tile = s.yourHand.find((t: number[]) => s.board.length === 0 || fits(t, s.leftEnd) || fits(t, s.rightEnd));
  if (tile) { const side = s.board.length === 0 || fits(tile, s.leftEnd) ? 'left' : 'right'; return c.call('match:play', { code, tile, side, seq }); }
  if (s.boneyardCount > 0) return c.call('match:draw', { code, seq });
  return c.call('match:pass', { code, seq });
}

describe('استعادة المباراة بعد إعادة تشغيل الخادم', () => {
  it('المقاعد والأحجار والنقاط والدور تعود كاملة، وتُكمل المباراة للنهاية', async () => {
    const db = await createDb('', true); await migrate(db);
    let app = await startApp(db, 0, {});
    let base = `http://localhost:${app.port}`;
    const a = await new C(base, 'ra').login(); const b = await new C(base, 'rb').login();
    const cr = await a.call('room:create', { opts: { name: 'استعادة', system: 'block', maxPlayers: 2, isPrivate: true, turnSeconds: 0, targetScore: 20 } }); const code = cr.data.lobby.code;
    await b.call('room:join', { code }); expect((await a.call('room:start', { code })).ok).toBe(true);
    await Promise.all([a, b].map(p => p.waitFor(() => !!p.state)));
    // نلعب عدة حركات حقيقية
    let seq = 0;
    for (let i = 0; i < 6; i++) {
      const mover = a.state.currentTurnSeat === a.state.yourSeat ? a : b;
      const before = JSON.stringify(mover.state.board) + mover.state.boneyardCount;
      const pr = await playOne(mover, code, ++seq); if (!pr.ok) throw new Error('play failed: ' + JSON.stringify(pr) + ' turn=' + mover.state.currentTurnSeat + ' me=' + mover.state.yourSeat + ' ' + mover.name);
      await mover.waitFor(() => (JSON.stringify(mover.state.board) + mover.state.boneyardCount) !== before || mover.state.currentTurnSeat !== mover.state.yourSeat);
      await sleep(30);
    }
    await sleep(500); // لقطة محفوظة (غير متزامنة)
    const keys = ['yourSeat', 'yourHand', 'board', 'roundNo', 'currentTurnSeat', 'boneyardCount', 'leftEnd', 'rightEnd', 'status'];
    const snapA = JSON.parse(JSON.stringify(a.state)); const snapB = JSON.parse(JSON.stringify(b.state));
    expect(snapA.board.length).toBeGreaterThan(0);
    // إيقاف الخادم كاملاً ثم تشغيل جديد على نفس قاعدة البيانات
    await app.close();
    app = await startApp(db, 0, {}); base = `http://localhost:${app.port}`;
    expect(app.manager.rooms.has(code)).toBe(true);
    expect(app.manager.rooms.get(code)!.status).toBe('playing');
    const a2 = new C(base, 'ra'); a2.token = a.token; a2.user = a.user; await a2.connect();
    const b2 = new C(base, 'rb'); b2.token = b.token; b2.user = b.user; await b2.connect();
    await Promise.all([a2, b2].map(p => p.waitFor(() => !!p.state)));
    for (const k of keys) { expect(a2.state[k]).toEqual(snapA[k]); expect(b2.state[k]).toEqual(snapB[k]); }
    expect(a2.state.players.map((p: any) => p.score)).toEqual(snapA.players.map((p: any) => p.score));
    // المباراة قابلة للعب بعد الاستعادة حتى تنتهي
    const t0 = Date.now(); let ended = false;
    while (!ended && Date.now() - t0 < 90000) {
      for (const c of [a2, b2]) {
        if (c.state?.status === 'playing' && c.state.currentTurnSeat === c.state.yourSeat) {
          const key = `${c.state.roundNo}:${c.state.board.length}:${c.state.boneyardCount}:${c.state.yourHand.length}`;
          await playOne(c, code, ++seq + 1000); await sleep(15); void key;
        }
      }
      ended = [a2, b2].some(c => c.events.some(e => e.e === 'match:ended'));
      await sleep(15);
    }
    expect(ended).toBe(true);
    await app.close();
  }, 120000);

  it('لقطات تالفة أو ناقصة تُتخطى بأمان: الإقلاع يعمل ولا تُنشأ غرف ولا تُحذف اللقطات', async () => {
    const db = await createDb('', true); await migrate(db);
    const bad: [string, string][] = [['m-garbage', 'not json {{{'], ['m-empty', '{}'], ['m-oldfmt', JSON.stringify({ v: 2, rules: {} })], ['m-nohands', JSON.stringify({ fgRoom: 1, room: { code: 'ZZZZZZ', hostId: 'x', opts: {}, players: [{ id: 'a' }, { id: 'b' }] }, engine: JSON.stringify({ v: 2 }) })]];
    for (const [id, json] of bad) {
      await db.query("INSERT INTO matches(id,room_code,mode,layout) VALUES ($1,'ZZZZZZ','block','1v1')", [id]);
      await db.query('INSERT INTO match_snapshots(match_id,json) VALUES ($1,$2)', [id, json]);
    }
    const app = await startApp(db, 0, {});
    expect(app.manager.rooms.size).toBe(0);
    const r = await app.manager.restoreAll();
    expect(r.restored).toEqual([]); expect(r.failed.length).toBe(bad.length);
    const left = (await db.query('SELECT count(*)::int AS n FROM match_snapshots')).rows[0].n; expect(left).toBe(bad.length);
    await app.close();
  }, 30000);

  it('مباراة منتهية لا تُستعاد', async () => {
    const db = await createDb('', true); await migrate(db);
    let app = await startApp(db, 0, {}); const base = `http://localhost:${app.port}`;
    const a = await new C(base, 'ea').login(); const b = await new C(base, 'eb').login();
    const cr = await a.call('room:create', { opts: { name: 'x', system: 'block', maxPlayers: 2, isPrivate: true, turnSeconds: 0, targetScore: 20 } }); const code = cr.data.lobby.code;
    await b.call('room:join', { code }); await a.call('room:start', { code });
    await Promise.all([a, b].map(p => p.waitFor(() => !!p.state)));
    await sleep(300); await a.call('room:leave', { code }); await sleep(500);
    await app.close(); app = await startApp(db, 0, {});
    expect(app.manager.rooms.has(code)).toBe(false);
    await app.close();
  }, 30000);
});
