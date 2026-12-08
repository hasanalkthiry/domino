// محاكاة بيئة Render محلياً: عملية Node حقيقية من الكود المبني (dist) بوضع production، قاعدة بيانات مستمرة على القرص،
// إنهاء العملية بـ SIGKILL (كما يفعل Render عند إعادة التشغيل/النوم) ثم تشغيل عملية جديدة والتحقق من استعادة المباراة.
// الفروق عن Render الحقيقي: PGlite على القرص بدل Neon PostgreSQL، ودخول الاختبار مفعّل (غير مفعّل في الإنتاج).
import { describe, it, expect } from 'vitest';
import WebSocket from 'ws';
import { spawn, execSync, type ChildProcess } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';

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


function startProc(port: number, dir: string): Promise<ChildProcess> {
  return new Promise((resolve, reject) => {
    const p = spawn('node', ['dist/server/src/index.js'], { cwd: path.resolve(__dirname, '..'), env: { ...process.env, NODE_ENV: 'production', PORT: String(port), ALLOW_MEMORY_DB: '1', PGLITE_DIR: dir, ALLOW_TEST_LOGIN: '1', GOOGLE_CLIENT_ID: 'cid', PUBLIC_URL: 'http://localhost', BOT_FAST: '' } });
    let out = ''; const t = setTimeout(() => reject(new Error('server start timeout: ' + out)), 20000);
    p.stdout!.on('data', d => { out += d; if (out.includes('listening on')) { clearTimeout(t); (p as any).log = () => out; resolve(p); } });
    p.stderr!.on('data', d => { out += d; });
    p.on('exit', () => {});
  });
}
const killHard = (p: ChildProcess) => new Promise<void>(r => { p.on('exit', () => r()); p.kill('SIGKILL'); });

describe('محاكاة Render: قتل العملية وإعادة التشغيل', () => {
  it('مباراة جارية تُستعاد كاملة بعد SIGKILL ثم تُكمل', async () => {
    execSync('npx tsc -p tsconfig.json', { cwd: path.resolve(__dirname, '..') });
    const dir = fs.mkdtempSync(path.join(os.tmpdir(), 'fgsim-')); const port = 18700 + Math.floor(Math.random() * 500);
    let proc = await startProc(port, dir); const base = `http://127.0.0.1:${port}`;
    const a = await new C(base, 'sa').login(); const b = await new C(base, 'sb').login();
    const cr = await a.call('room:create', { opts: { name: 'sim', system: 'draw', maxPlayers: 2, isPrivate: true, turnSeconds: 0, targetScore: 20 } }); const code = cr.data.lobby.code;
    await b.call('room:join', { code }); expect((await a.call('room:start', { code })).ok).toBe(true);
    await Promise.all([a, b].map(p => p.waitFor(() => !!p.state)));
    let seq = 0;
    for (let i = 0; i < 8; i++) {
      const mover = a.state.currentTurnSeat === a.state.yourSeat ? a : b; const before = JSON.stringify(mover.state.board) + mover.state.boneyardCount + mover.state.yourHand.length;
      const pr = await playOne(mover, code, ++seq); if (!pr.ok) throw new Error('play failed ' + JSON.stringify(pr));
      await mover.waitFor(() => (JSON.stringify(mover.state.board) + mover.state.boneyardCount + mover.state.yourHand.length) !== before || mover.state.currentTurnSeat !== mover.state.yourSeat); await sleep(40);
    }
    await sleep(600);
    const keys = ['yourSeat', 'yourHand', 'board', 'roundNo', 'currentTurnSeat', 'boneyardCount', 'leftEnd', 'rightEnd', 'status'];
    const sa = JSON.parse(JSON.stringify(a.state)); const sb = JSON.parse(JSON.stringify(b.state));
    await killHard(proc); // موت مفاجئ بلا إغلاق نظيف
    await sleep(500);
    proc = await startProc(port, dir);
    expect((proc as any).log()).toContain('match restore');
    const a2 = new C(base, 'sa'); a2.token = a.token; a2.user = a.user; await a2.connect();
    const b2 = new C(base, 'sb'); b2.token = b.token; b2.user = b.user; await b2.connect();
    await Promise.all([a2, b2].map(p => p.waitFor(() => !!p.state)));
    for (const k of keys) { expect(a2.state[k]).toEqual(sa[k]); expect(b2.state[k]).toEqual(sb[k]); }
    expect(a2.state.players.map((p: any) => p.score)).toEqual(sa.players.map((p: any) => p.score));
    const t0 = Date.now(); let ended = false;
    while (!ended && Date.now() - t0 < 100000) {
      for (const c of [a2, b2]) if (c.state?.status === 'playing' && c.state.currentTurnSeat === c.state.yourSeat) { await playOne(c, code, ++seq + 1000); await sleep(15); }
      ended = [a2, b2].some(c => c.events.some(e => e.e === 'match:ended')); await sleep(15);
    }
    expect(ended).toBe(true);
    await killHard(proc); fs.rmSync(dir, { recursive: true, force: true });
  }, 170000);
});
