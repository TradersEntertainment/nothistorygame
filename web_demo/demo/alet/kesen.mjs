// KESEN SUNUCU: indirmenin kopmasını sınar. node alet/kesen.mjs <kapı> <klasör> [kip]   (Ctrl+C ya da süreç kimliğiyle kapanır)
// kip: kes%40x2 → .sik dosyaların %40'ında bağlantıyı koparır, dosya başına ilk 2 istekte · hep%30x1: %30'da kopar, sonra /_duzel denene dek hiç yanıt vermez (bağlantı gitti) · eksik%60x1: hata vermeden eksik bitirir
//      sus%30x1: %30'da susar, bağlantı açık kalır · sonuna "_araliksiz": Range bilmez (baştan yollar) · hiz=20: Mbit/s sınırı
// /_durum: isteklerin dökümü · /_duzel: koparmayı bırakır (bağlantı geri geldi)
import http from 'node:http';
import fs from 'node:fs';
import path from 'node:path';
const [kapi, kok, kip = ''] = process.argv.slice(2), m = /(kes|eksik|sus|hep)(?:%(\d+))?x(\d+)/.exec(kip) || [], hiz = +(/hiz=(\d+)/.exec(kip) || [])[1] || 0;
const TUR = { '.html': 'text/html; charset=utf-8', '.js': 'text/javascript', '.wasm': 'application/wasm', '.jpg': 'image/jpeg', '.png': 'image/png', '.ttf': 'font/ttf' };
const say = {}, dok = []; let duzel = false;
http.createServer((q, r) => {
	const u = decodeURIComponent(q.url.split('?')[0]);
	if (u === '/_durum') return r.end(dok.join('\n'));
	if (u === '/_duzel') { duzel = true; return r.end('tamam'); }
	const f = path.join(kok, u); if (!f.startsWith(path.normalize(kok)) || !fs.existsSync(f) || fs.statSync(f).isDirectory()) { r.writeHead(404); return r.end(); }
	const b = fs.readFileSync(f), ar = !/araliksiz/.test(kip) && /bytes=(\d+)-/.exec(q.headers.range || ''), bas = ar ? +ar[1] : 0;
	const n = say[u] = (say[u] || 0) + 1, boz = m[1] && !duzel && /\.sik$/.test(u) && n <= +m[3];
	if (m[1] === 'hep' && !duzel && n > 1 && /\.sik$/.test(u)) { dok.push(u + ' istek=' + n + ' yanitsiz'); return q.socket.destroy(); }
	const son = boz ? Math.max(bas, Math.floor(b.length * (+(m[2] || 40) + (n - 1) * 5) / 100)) : b.length;
	dok.push(`${u} istek=${n} bas=${bas} son=${son}/${b.length} ${boz ? m[1] : 'tam'}`);
	const h = { 'Content-Type': TUR[path.extname(f)] || 'application/octet-stream', 'Cache-Control': 'no-store', ETag: '"' + b.length + '"' };
	if (!(boz && m[1] === 'eksik')) h['Content-Length'] = b.length - bas;      // eksik: boy söylenmez (parça parça), tarayıcı tamam sanır
	if (ar) h['Content-Range'] = `bytes ${bas}-${b.length - 1}/${b.length}`;
	r.writeHead(ar ? 206 : 200, h);
	let y = bas; const adim = hiz ? hiz * 125000 / 20 : 1 << 20;
	const yolla = () => {
		if (r.destroyed) return;
		const e = Math.min(son, y + adim), p = b.subarray(y, e); y = e;
		const dev = () => { if (y < son) return hiz ? setTimeout(yolla, 50) : setImmediate(yolla); if (!boz || m[1] === 'eksik') return r.end(); if (m[1] !== 'sus') return setTimeout(() => r.destroy(), 60); };
		if (r.write(p)) dev(); else r.once('drain', dev);
	};
	yolla();
}).listen(+kapi, '127.0.0.1', () => console.log('kesen sunucu', kapi, 'kimlik', process.pid, kip));
