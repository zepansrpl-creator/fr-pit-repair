// FR Pit Repair: tabela najszybszych napraw (Cloudflare Worker + D1, powiązanie bazy o nazwie DB)
// GET  /            strona z tabelą
// GET  /api         to samo jako JSON
// POST /v1          { server, name, season, rec } -> { rec }  (rec: wpisy "praca~ms~dzień~kierowca~auto" rozdzielone |)
//
// Zapisy są przyjmowane tylko z tych serwerów gry (adres IP). Innym serwerom Worker odpowiada 403.
const SERVERS = ['51.83.129.237'];
const JOBS = ['Koło', 'Koło z wahaczem', 'Przedni zderzak', 'Tylny zderzak', 'Bok auta', 'Spojler', 'Przednia szyba'];
const TOP_GAME = 5, TOP_PAGE = 10;

let ready = false;
async function init(env) {
  if (ready) return;
  await env.DB.prepare('CREATE TABLE IF NOT EXISTS times (server TEXT, season INTEGER, job INTEGER, driver TEXT, ms INTEGER, day INTEGER, car TEXT, PRIMARY KEY (server, season, job, driver))').run();
  await env.DB.prepare('CREATE TABLE IF NOT EXISTS boards (server TEXT PRIMARY KEY, name TEXT, season INTEGER, updated INTEGER)').run();
  ready = true;
}

const json = (status, body) => new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json; charset=utf-8' } });
const clean = (s, n) => String(s ?? '').replace(/[\u0000-\u001f~|`]/g, ' ').trim().slice(0, n);
const esc = (s) => String(s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' })[c]);
const time = (ms) => Math.floor(ms / 60000) + ':' + (Math.floor((ms % 60000) / 100) / 10).toFixed(1).padStart(4, '0');
const title = (job) => JOBS[(job % 20) - 1] + (job > 20 ? ' (z pomocą kolegi)' : '');

export function parse(text) {
  const today = Math.floor(Date.now() / 86400000), out = [];
  for (const part of String(text ?? '').split('|').slice(0, 100)) {
    const f = part.split('~');
    if (f.length !== 5) continue;
    const [job, ms, day] = f.slice(0, 3).map(Number);
    const driver = clean(f[3], 31), car = clean(f[4], 39);
    if (!Number.isInteger(job) || job < 1 || job > 40 || !JOBS[(job % 20) - 1]) continue;
    if (!Number.isInteger(ms) || ms < 1500 || ms > 3600000 || !driver) continue;
    out.push({ job, ms, day: Number.isInteger(day) && day > 20000 && day <= today + 1 ? day : today, driver, car });
  }
  return out;
}

async function rows(env, server, season, top) {
  const q = 'SELECT job, driver, ms, day, car FROM (SELECT *, ROW_NUMBER() OVER (PARTITION BY job ORDER BY ms, driver) AS n FROM times WHERE server = ? AND season = ?) WHERE n <= ? ORDER BY job, n';
  return (await env.DB.prepare(q).bind(server, season, top).all()).results;
}

async function save(req, env) {
  const body = await req.text();
  if (body.length > 20000) return json(413, { error: 'too large' });
  let d;
  try { d = JSON.parse(body); } catch { return json(400, { error: 'bad json' }); }
  const server = String(d?.server ?? ''), season = Number(d?.season);
  if (!/^[0-9.]{7,15}_\d{1,5}$/.test(server) || !Number.isInteger(season) || season < 0 || season > 30000) return json(400, { error: 'bad data' });
  if (!SERVERS.includes(server.split('_')[0])) return json(403, { error: 'unknown server' });
  await init(env);
  const list = parse(d.rec);
  if (list.length) {
    // jedno zapytanie na całą paczkę; zostaje tylko lepszy czas
    await env.DB.prepare("INSERT INTO times (server, season, job, driver, ms, day, car) SELECT ?1, ?2, json_extract(value, '$.job'), json_extract(value, '$.driver'), json_extract(value, '$.ms'), json_extract(value, '$.day'), json_extract(value, '$.car') FROM json_each(?3) WHERE true " +
      'ON CONFLICT (server, season, job, driver) DO UPDATE SET ms = excluded.ms, day = excluded.day, car = excluded.car WHERE excluded.ms < times.ms').bind(server, season, JSON.stringify(list)).run();
  }
  await env.DB.prepare('INSERT INTO boards (server, name, season, updated) VALUES (?, ?, ?, ?) ON CONFLICT (server) DO UPDATE SET name = excluded.name, season = excluded.season, updated = CASE WHEN ?5 THEN excluded.updated ELSE boards.updated END')
    .bind(server, clean(d.name, 80) || server, season, Date.now(), list.length ? 1 : 0).run();
  const best = await rows(env, server, season, TOP_GAME);
  return json(200, { rec: best.map((r) => [r.job, r.ms, r.day, r.driver, r.car].join('~')).join('|') });
}

async function boards(env) {
  await init(env);
  const out = [];
  for (const b of (await env.DB.prepare('SELECT * FROM boards ORDER BY updated DESC LIMIT 10').all()).results) {
    const list = await rows(env, b.server, b.season, TOP_PAGE);
    if (list.length) out.push({ server: b.server, name: b.name, season: b.season, updated: b.updated, times: list });
  }
  return out;
}

const when = (ms) => new Intl.DateTimeFormat('pl-PL', { timeZone: 'Europe/Warsaw', day: '2-digit', month: '2-digit', year: 'numeric', hour: '2-digit', minute: '2-digit' }).format(new Date(ms));
const groups = (times) => { const m = new Map(); for (const t of times) m.set(t.job, [...(m.get(t.job) ?? []), t]); return [...m]; };

export function discord(b) { // limit wiadomości na Discordzie to 2000 znaków
  let text = '';
  for (let top = 5; top >= 1; top--) {
    text = `**Najszybsze naprawy · ${b.name} · ${when(b.updated).split(',')[0]}**\n\`\`\`\n` + groups(b.times).map(([job, list]) =>
      title(job) + '\n' + list.slice(0, top).map((t, i) => `${i + 1}. ${time(t.ms)}  ${t.driver.padEnd(20)}  ${t.car}`).join('\n')).join('\n\n') + '\n```';
    if (text.length < 1950) break;
  }
  return text;
}

export function page(list) {
  const body = list.length ? list.map((b, n) => `<section>
<header><h2>${esc(b.name)}</h2><p>Ostatni rekord: ${esc(when(b.updated))}</p><button data-n="${n}">Kopiuj na Discorda</button></header>
<div class="grid">${groups(b.times).map(([job, times]) => `<article><h3>${esc(title(job))}</h3><ol>${times.map((t) =>
    `<li><b>${time(t.ms)}</b><span>${esc(t.driver)}<small>${esc(t.car)}</small></span></li>`).join('')}</ol></article>`).join('')}</div>
</section>`).join('') : '<p class="empty">Jeszcze nikt nic nie wymienił. Pierwszy rekord pojawi się tu zaraz po naprawie w boksie.</p>';
  const texts = JSON.stringify(list.map(discord)).replace(/</g, '\\u003c');
  return `<!doctype html><html lang="pl"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><meta name="robots" content="noindex"><title>Najszybsze naprawy</title>
<style>
:root{--bg:#f3f4f2;--card:#fff;--ink:#181b1e;--dim:#5d666e;--line:#dfe3e0;--key:#ffd11f}
@media(prefers-color-scheme:dark){:root{--bg:#131517;--card:#1d2023;--ink:#f1f3f4;--dim:#9ba5ad;--line:#2e3337}}
*{box-sizing:border-box}body{margin:0;background:var(--bg);color:var(--ink);font:16px/1.45 system-ui,sans-serif}
main{max-width:1060px;margin:auto;padding:28px 16px 48px}h1{font-size:28px;line-height:1.15;margin:0 0 24px}
header{display:flex;flex-wrap:wrap;align-items:center;gap:4px 16px;margin-bottom:14px}h2{font-size:19px;margin:0}header p{margin:0;color:var(--dim);font-size:14px;flex:1 1 200px}
button{font:600 15px system-ui,sans-serif;background:var(--key);color:#181b1e;border:0;border-radius:6px;padding:11px 16px;cursor:pointer}button:focus-visible{outline:3px solid var(--ink);outline-offset:2px}
.grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(290px,1fr));gap:12px}section+section{margin-top:40px}
article{background:var(--card);border:1px solid var(--line);border-radius:8px;padding:14px 16px}h3{font-size:16px;margin:0 0 6px}
ol{list-style:none;margin:0;padding:0}li{display:flex;gap:14px;padding:7px 0;border-top:1px solid var(--line)}li b{font-variant-numeric:tabular-nums;min-width:62px}li:first-child b{background:var(--key);color:#181b1e;border-radius:4px;padding:0 6px;margin-left:-6px;min-width:68px;height:24px}
li span{min-width:0;overflow-wrap:anywhere}small{display:block;color:var(--dim);font-size:13px}.empty{color:var(--dim)}
</style></head><body><main><h1>Najszybsze naprawy w boksie</h1>${body}</main>
<script>const T=${texts};document.querySelectorAll('button').forEach(b=>b.onclick=async()=>{const t=T[b.dataset.n],o='Kopiuj na Discorda';try{await navigator.clipboard.writeText(t)}catch{const a=document.createElement('textarea');a.value=t;document.body.append(a);a.select();document.execCommand('copy');a.remove()}b.textContent='Skopiowane';setTimeout(()=>b.textContent=o,2000)})</script></body></html>`;
}

export async function handle(req, env) {
  const path = new URL(req.url).pathname;
  if (path === '/v1' && req.method === 'POST') return save(req, env);
  if (req.method !== 'GET') return json(405, { error: 'method' });
  if (path === '/api') return json(200, await boards(env));
  if (path === '/') return new Response(page(await boards(env)), { headers: { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store' } });
  return json(404, { error: 'not found' });
}
export default { fetch: handle };
