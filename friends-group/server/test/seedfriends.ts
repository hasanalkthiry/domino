// أداة QA: تجهّز علاقات صداقة للمستخدم qa على الخادم المحلي (وارد، صديق متصل، مُرسَل) وتبقي الاتصالات مفتوحة.
import WebSocket from 'ws';
const base = process.env.BASE || 'http://127.0.0.1:8787';
async function login(name: string) {
  const j: any = await (await fetch(base + '/auth/test-login', { method: 'POST', body: JSON.stringify({ name }) })).json();
  const ws = new WebSocket(base.replace('http', 'ws') + '/ws'); let rid = 0; const pending = new Map<number, (m: any) => void>();
  await new Promise<void>(res => { ws.on('message', raw => { const m = JSON.parse(String(raw)); if (m.t === 'res') { pending.get(m.rid)?.(m); pending.delete(m.rid); } if (m.t === 'auth') res(); }); ws.on('open', () => ws.send(JSON.stringify({ t: 'auth', token: j.token }))); });
  const call = (t: string, extra: any = {}) => new Promise<any>(r => { const id = ++rid; pending.set(id, r); ws.send(JSON.stringify({ t, rid: id, ...extra })); });
  return { user: j.user, call, ws };
}
const qa = await login('qa'); const bob = await login('bob'); const carol = await login('carol'); const dave = await login('dave');
await bob.call('friend:add', { playerTag: qa.user.playerTag });          // وارد إلى qa
await qa.call('friend:add', { playerTag: carol.user.playerTag });         // qa يرسل
await carol.call('friend:accept', { userId: qa.user.id });                // يصيران صديقين، carol متصلة
await qa.call('friend:add', { playerTag: dave.user.playerTag });          // مُرسَل بانتظار القبول
console.log('seeded');
await new Promise(r => setTimeout(r, Number(process.env.HOLD_MS || 110000)));
process.exit(0);
