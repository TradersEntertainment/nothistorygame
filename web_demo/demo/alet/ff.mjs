// ff.mjs: sayfayı penceresiz FIREFOX'ta açar (web_kare.sh'nin Firefox kardeşi). Kurulu Firefox'u ayrı boş profille açar, sahibininkine dokunmaz,
// yalnız kendi açtığını kapatır. Tarayıcıyla WebDriver BiDi üzerinden konuşur; ek bir şey gerekmez.
//   node alet/ff.mjs "<C:/oyun/web altındaki yol>" --ad=ff1 [--sn=150] [--once=dosya.js] [--an="ad:3,ad2:8"] [--yap="2 tikla #oyna; 5 tus KeyE 0.5"] [--boy=1280x720]
//     --sinir=60   tarayıcının kare hızı (0: serbest, ham süre)      --iz=1   Firefox'un kendi izleyicisini yazar (donmanın hangi işte olduğunu gösterir)
//     --tercih="ad=değer;ad2=değer"  ek Firefox ayarı                --site=http://localhost:8765/   başka sunucu (indirme kesen deneme sunucusu)
//     --sakin=1    kendi açtığı Firefox'u Windows'ta öne alır: makine başka işlerle doluyken bile boş makinedeki hâli ölçülür (bak: TUR2 notu, donma)
//     --gozcu=1    yarım saniyede bir makinenin hâlini de yazar: başka programların yükü sayfanın donmasıyla karışmasın
import { spawn, execFile } from 'node:child_process';
import fs from 'node:fs';
import os from 'node:os';
import net from 'node:net';
import path from 'node:path';

const ay = { sn: '150', ad: 'ff', boy: '1280x720', once: '', an: '', yap: '', sinir: '0', iz: '', tercih: '', site: 'http://localhost:8765/', gozcu: '', sakin: '', suz: 'OLC|KARE|HATA|GOZCU', en: '80', bit: 'OLC BITTI', dil: 'en' };
let yol = '';
for (const s of process.argv.slice(2)) { const m = /^--([a-z]+)=([\s\S]*)$/.exec(s); if (m) ay[m[1]] = m[2]; else yol = s; }
const FF = 'C:/Program Files/Mozilla Firefox/firefox.exe', KARE = process.env.KARE || 'C:/oyun/kare/web/tur2_sayfa', GUN = 'C:/oyun/log/web';
fs.mkdirSync(KARE, { recursive: true });
const [en, boy] = ay.boy.split('x').map(Number), t0 = Date.now(), sn = () => ((Date.now() - t0) / 1000).toFixed(2);
const gunluk = `${GUN}/${ay.ad}.txt`, g = fs.createWriteStream(gunluk), satir = [];
const yaz = (s) => { const x = `${sn()} ${s}`; g.write(x + '\n'); if (new RegExp(ay.suz).test(s)) satir.push(x); };
const uyu = (ms) => new Promise((c) => setTimeout(c, ms));
const kapi = await new Promise((c) => { const s = net.createServer().listen(0, '127.0.0.1', () => { const p = s.address().port; s.close(() => c(p)); }); });
const prof = fs.mkdtempSync(path.join(os.tmpdir(), 'demo_ff_'));
const T = { 'layout.frame_rate': +ay.sinir || 0, 'browser.shell.checkDefaultBrowser': false, 'browser.startup.homepage_override.mstone': 'ignore', 'datareporting.policy.dataSubmissionEnabled': false, 'toolkit.telemetry.reportingpolicy.firstRun': false,
	'app.update.disabledForTesting': true, 'app.normandy.enabled': false, 'network.captive-portal-service.enabled': false, 'network.connectivity-service.enabled': false, 'browser.safebrowsing.update.enabled': false, 'services.settings.server': 'http://127.0.0.1:1/', 'extensions.update.enabled': false,
	'media.autoplay.default': 0, 'media.volume_scale': '0.0', 'remote.active-protocols': 1, 'intl.accept_languages': ay.dil === 'tr' ? 'tr-TR,tr' : 'en-US,en', 'browser.tabs.warnOnClose': false, 'dom.disable_beforeunload': true, 'webgl.force-enabled': true };
for (const x of ay.tercih.split(';').filter(Boolean)) { const [k, v] = x.split('='); T[k.trim()] = v === 'true' ? true : v === 'false' ? false : /^-?\d+$/.test(v) ? +v : v; }
if (+ay.sinir === 0) T['layout.frame_rate'] = 0;
fs.writeFileSync(prof + '/user.js', Object.entries(T).map(([k, v]) => `user_pref(${JSON.stringify(k)}, ${JSON.stringify(v)});`).join('\n'));
const cevre = { ...process.env, MOZ_CRASHREPORTER_DISABLE: '1' }, izd = `${GUN}/${ay.ad}_iz.json`;
if (ay.iz) Object.assign(cevre, { MOZ_PROFILER_STARTUP: '1', MOZ_PROFILER_SHUTDOWN: izd, MOZ_PROFILER_STARTUP_ENTRIES: '40000000', MOZ_PROFILER_STARTUP_INTERVAL: '4', MOZ_PROFILER_STARTUP_FEATURES: 'js,stackwalk,cpu', MOZ_PROFILER_STARTUP_FILTERS: 'GeckoMain,Renderer,CanvasRenderer,Compositor,TaskController,Helper,Wasm,JS,AudioIPC,Socket Thread,MediaTrackGraph,GraphRunner' });
const t = spawn(FF, ['--headless', '--no-remote', '--wait-for-browser', '--profile', prof, `--remote-debugging-port=${kapi}`, `--width=${en}`, `--height=${boy}`, 'about:blank'], { env: cevre, stdio: 'ignore' });
let ws, no = 0, bitti = false; const bek = new Map();
for (let i = 0; i < 120 && !ws; i++) { await uyu(250); ws = await new Promise((c) => { const w = new WebSocket(`ws://127.0.0.1:${kapi}/session`); w.onopen = () => c(w); w.onerror = () => c(null); }); }
if (!ws) { console.log('HATA Firefox baglanmadi'); t.kill(); process.exit(1); }
const de = (method, params = {}) => new Promise((c) => { const id = ++no; bek.set(id, c); ws.send(JSON.stringify({ id, method, params })); });
ws.onclose = () => { bitti = true; for (const c of bek.values()) c({}); };
ws.onmessage = (e) => {
	const m = JSON.parse(e.data);
	if (m.id) { bek.get(m.id)?.(m); bek.delete(m.id); return; }
	if (m.method === 'log.entryAdded') { const s = (m.params.args || []).map((a) => a.value ?? '').join(' ').trim() || m.params.text || ''; for (const x of s.split('\n')) yaz((m.params.level === 'error' ? 'HATA ' : '') + x); const k = /^KARE (\S+)$/.exec(s); if (k) cek(k[1]); if (s.includes(ay.bit)) bitti = true; }
};
const c0 = await de('session.new', { capabilities: {} }); yaz(`SURUM ${c0.result?.capabilities?.browserName} ${c0.result?.capabilities?.browserVersion}`);
await de('session.subscribe', { events: ['log.entryAdded'] });
const bag = (await de('browsingContext.getTree')).result.contexts[0].context;
await de('browsingContext.setViewport', { context: bag, viewport: { width: en, height: boy } });
if (ay.once) await de('script.addPreloadScript', { functionDeclaration: `() => {${fs.readFileSync(ay.once, 'utf8')}}` });
const js = async (x) => { const r = await de('script.evaluate', { expression: x, target: { context: bag }, awaitPromise: true, userActivation: true }); return r.result?.result?.value ?? r.result?.exceptionDetails?.text ?? null; };
const cek = async (ad) => { const r = await Promise.race([de('browsingContext.captureScreenshot', { context: bag, format: { type: 'image/jpeg', quality: 0.9 } }), uyu(9000)]); const d = r?.result?.data; if (!d) return yaz('HATA kare alinamadi ' + ad); const p = `${KARE}/${ay.ad}_${ad}.jpg`; fs.writeFileSync(p, Buffer.from(d, 'base64')); yaz('KARE yazildi ' + p); };
const TUS = { ShiftLeft: '\uE008', Escape: '\uE00C', Enter: '\uE007', Space: ' ' };
async function is(s) {
	const [ne, ...r] = s.trim().split(/\s+/), arg = r.join(' '), eyle = (id, type, actions, ek = {}) => de('input.performActions', { context: bag, actions: [{ type, id, ...ek, actions }] });
	if (ne === 'tikla') { const m = /^(\d+),(\d+)$/.exec(arg); let q = m ? [+m[1], +m[2]] : JSON.parse(await js(`(()=>{const e=document.querySelector(${JSON.stringify(arg)}),b=e&&e.getBoundingClientRect();return JSON.stringify(b&&b.width?[Math.round(b.x+b.width/2),Math.round(b.y+b.height/2)]:null)})()`) || 'null'); if (!q) return yaz('HATA tiklanacak yok: ' + arg); await eyle('fare', 'pointer', [{ type: 'pointerMove', x: q[0], y: q[1] }, { type: 'pointerDown', button: 0 }, { type: 'pause', duration: 60 }, { type: 'pointerUp', button: 0 }], { parameters: { pointerType: 'mouse' } }); }
	else if (ne === 'tus') { const k = TUS[r[0]] || r[0].slice(-1).toLowerCase(); await eyle('klavye', 'key', [{ type: 'keyDown', value: k }, { type: 'pause', duration: 1000 * (parseFloat(r[1]) || 0.06) }, { type: 'keyUp', value: k }]); }
	else if (ne === 'js') yaz('OLC js ' + await js(arg)); else if (ne === 'kare') await cek(arg);
	yaz('YAPILDI ' + s.trim());
}
let gz = null;
if (ay.gozcu) { let son = performance.now(), eski = os.cpus(); gz = setInterval(() => { const an = performance.now(), gec = an - son - 500, y = os.cpus(); son = an; let b = 0, tm = 0; y.forEach((c, i) => { const f = Object.keys(c.times).map((k) => c.times[k] - eski[i].times[k]); tm += f.reduce((p, q) => p + q, 0); b += c.times.idle - eski[i].times.idle; }); eski = y; const s = sn(); execFile('nvidia-smi', ['--query-gpu=utilization.gpu,memory.used,memory.total', '--format=csv,noheader,nounits'], { windowsHide: true }, (e, o) => g.write(`${s} GOZCU islemci=%${Math.round(100 - 100 * b / Math.max(1, tm))} gecikme=${Math.round(gec)}ms kart=${e ? '?' : o.trim()} bos_bellek=${Math.round(os.freemem() / 1048576)}MB\n`)); }, 500); }
await de('browsingContext.navigate', { context: bag, url: ay.site + yol, wait: 'none' });
if (ay.sakin) setTimeout(() => execFile('powershell', ['-NoProfile', '-Command', `$l=Get-CimInstance Win32_Process -Filter "Name='firefox.exe'"; $s=@(${t.pid}); for($i=0;$i -lt 5;$i++){ $s=@($s)+@($l|?{$s -contains $_.ParentProcessId}|%{$_.ProcessId})|Select-Object -Unique }; $s -join ' '`], { windowsHide: true }, (e, o) => { const l = String(o).trim().split(/\s+/).map(Number).filter(Boolean); let n = 0; for (const p of l) try { os.setPriority(p, os.constants.priority.PRIORITY_HIGH); n++; } catch { /* kapandi */ } yaz(`GOZCU one alinan surec ${n}/${l.length}`); }), 2500);
const plan = [...ay.an.split(',').filter(Boolean).map((x) => { const [ad, s] = x.split(':'); return [+s, 'kare ' + ad]; }), ...ay.yap.split(/;\s*(?=[\d.]+\s)/).filter((x) => x.trim()).map((x) => { const m = /^\s*([\d.]+)\s+([\s\S]+)$/.exec(x); return [+m[1], m[2]]; })].sort((x, y) => x[0] - y[0]);
while (!bitti && +sn() < +ay.sn) { while (plan.length && plan[0][0] <= +sn()) await is(plan.shift()[1]); await uyu(30); }
await uyu(300); clearInterval(gz);
await Promise.race([de('browser.close'), uyu(ay.iz ? 90000 : 5000)]);
await Promise.race([new Promise((c) => t.exitCode !== null ? c() : t.on('exit', c)), uyu(ay.iz ? 90000 : 6000)]);
if (t.exitCode === null) spawn('taskkill', ['/PID', String(t.pid), '/T', '/F'], { stdio: 'ignore', windowsHide: true });
g.end();
for (let i = 0; i < 8; i++) { try { fs.rmSync(prof, { recursive: true, force: true }); break; } catch { await uyu(700); } }
console.log(satir.slice(0, +ay.en).map((s) => s.slice(0, 240)).join('\n') + `\nsure ${sn()} sn, gunluk ${gunluk}`);
process.exit(0);
