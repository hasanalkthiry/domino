export function adminPage(): string {
  return `<!doctype html><html lang=ar dir=rtl><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>لوحة الإدارة</title>
<style>body{background:#12110d;color:#f1e7d2;font-family:system-ui,sans-serif;margin:16px}h1{color:#e9bd68}table{width:100%;border-collapse:collapse;margin:8px 0 24px}td,th{border-bottom:1px solid #3a3322;padding:6px;text-align:right;font-size:13px}button,input{background:#1d5a41;color:#f1e7d2;border:1px solid #d6a13d;border-radius:8px;padding:6px 10px}</style>
<h1>لوحة إدارة قروب الأصدقاء</h1><p>رمز الجلسة (للمشرف): <input id=t size=44 type=password> <button onclick="load()">دخول</button></p><div id=o></div>
<script>
const $=id=>document.getElementById(id);let T='';
const api=(p,b)=>fetch('/admin/api/'+p,{method:b?'POST':'GET',headers:{authorization:'Bearer '+T,'content-type':'application/json'},body:b?JSON.stringify(b):undefined}).then(r=>r.json());
const esc=s=>String(s??'').replace(/[&<>"]/g,c=>({'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}[c]));
async function load(){T=$('t').value;const [s,u,r,l]=await Promise.all([api('stats'),api('users'),api('reports'),api('logs')]);if(s.error){$('o').textContent=s.error;return}
$('o').innerHTML='<p>لاعبون: '+s.users+' | مباريات: '+s.matches+' | غرف حية: '+s.rooms+' | متصلون: '+s.online+'</p><h3>البلاغات</h3><table>'+r.reports.map(x=>'<tr><td>#'+x.id+'</td><td>'+esc(x.target_name)+'</td><td>'+esc(x.reason)+'</td><td>'+esc(x.details)+'</td><td>'+x.status+'</td><td><button onclick="res('+x.id+')">تم</button></td></tr>').join('')+'</table><h3>اللاعبون</h3><table>'+u.users.map(x=>'<tr><td>'+esc(x.display_name)+'</td><td>'+x.player_tag+'</td><td>'+(x.online?'●':'')+'</td><td>'+x.role+'</td><td>'+(x.banned?'محظور':'')+'</td><td><button onclick="ban(\\''+x.id+'\\','+!x.banned+')">'+(x.banned?'فك الحظر':'حظر')+'</button></td></tr>').join('')+'</table><h3>السجلات</h3><table>'+l.logs.map(x=>'<tr><td>'+esc(x.ts)+'</td><td>'+x.level+'</td><td>'+esc(x.event)+'</td><td>'+esc(JSON.stringify(x.data))+'</td></tr>').join('')+'</table>'}
async function ban(id,b){await api('ban',{userId:id,banned:b});load()}async function res(id){await api('report-resolve',{id});load()}
</script></html>`;
}
