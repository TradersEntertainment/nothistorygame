// SIKIŞTIR (kayıpsız): node alet/suz.mjs <dosya> [duz]  → <dosya>.sik (gzip). "duz": süzgeç denenmez (motor dosyası).
// IYI=1 ortam değişkeni: makinede 7-Zip varsa gzip'i o yazar (yavaş, %4-5 küçük; yayın yapımı için). Eldeki .sik aynı dosyayı veriyorsa yeniden yapılmaz.
// SÜZGEÇ ("SUZ1" + veri): Ağ ve doku verisi aynı boyda kayıtlardan oluşur (8 baytlık köşe, 16 baytlık blok);
// kaydın aynı sıradaki baytları yan yana dizilince gzip daha iyi sıkıştırır. Her 32 KB'lık dilim için en iyi dizilim ayrı seçilir.
// Tarayıcıda kabuk/indir.js dilim dilim geri dizer. Yazılan dosya burada geri açılıp aslıyla karşılaştırılır; tutmazsa düz gzip yazılır.
// Biçim (gzip'in içi): "SUZ1", u32 dilim, sonra dilimler: 1 bayt kod (alt 7 bit adım, üst bit farklı mı; 0: olduğu gibi) + veri.
import fs from 'node:fs';
import z from 'node:zlib';
import os from 'node:os';
import { execFileSync } from 'node:child_process';
import { Worker, isMainThread, parentPort, workerData } from 'node:worker_threads';

const YEDI = [process.env.YEDI, 'C:/Program Files/7-Zip/7z.exe', 'C:/Program Files/NVIDIA Corporation/NVIDIA App/7z.exe'].find((y) => y && fs.existsSync(y)), IYI = process.env.IYI === '1' && YEDI;
const DILIM = 32768, KOD = [2, 4, 8, 12, 16, 20, 24, 2 | 128, 4 | 128, 6 | 128, 8 | 128, 12 | 128, 16 | 128];

export function diz(s, kod) {
	const n = s.length, a = kod & 127, d = kod & 128, m = Math.floor(n / a), r = Buffer.alloc(n);
	let q = 0;
	for (let k = 0; k < a; k++) { let o = 0; for (let i = k; i < m * a; i += a) { const v = s[i]; r[q++] = d ? v - o : v; o = v; } }
	s.copy(r, q, m * a);
	return r;
}
export function coz(s, kod) {
	const n = s.length, a = kod & 127, d = kod & 128, m = Math.floor(n / a), r = new Uint8Array(n);
	let q = 0;
	for (let k = 0; k < a; k++) { let o = 0; for (let i = k; i < m * a; i += a) { o = d ? (o + s[q++]) & 255 : s[q++]; r[i] = o; } }
	r.set(s.subarray(q), m * a);
	return r;
}

if (!isMainThread) {
	const b = Buffer.from(workerData.b), l = [], olc = (x) => z.deflateRawSync(x, { level: 4 }).length;
	for (const p of workerData.yer) {
		const s = b.subarray(p, p + DILIM);
		let en = olc(s) * 0.985, kod = 0;
		if (en < s.length * 0.97) for (const k of KOD) { const u = olc(diz(s, k)); if (u < en) { en = u; kod = k; } }
		l.push([p, kod]);
	}
	parentPort.postMessage(l);
} else {
	const yol = process.argv[2], b = fs.readFileSync(yol), ad = yol.split(/[\\/]/).pop(), hedef = yol + '.sik';
	// gzip başlığının 10. baytı yazan programı söyler: 10 = node
	const ac = (y) => { try { const s = fs.readFileSync(y), g = z.gunzipSync(s); return { s, g: g.toString('latin1', 0, 4) === 'SUZ1' ? geri(g) : g }; } catch { return null; } };
	const geri = (g) => { const dl = g.readUInt32LE(4), l = []; for (let p = 8; p < g.length; p += dl + 1) { const s = g.subarray(p + 1, p + 1 + dl); l.push(g[p] ? coz(s, g[p]) : s); } return Buffer.concat(l); };
	const eski = ac(hedef);
	if (eski && eski.g.equals(b) && (!IYI || eski.s[9] !== 10)) { console.log(`SIK ${ad} ayni, elde olan kaldi: ${eski.s.length}`); process.exit(0); }
	const yaz = (v) => {
		if (!IYI) { fs.writeFileSync(hedef, z.gzipSync(v, { level: 9 })); return; }
		fs.writeFileSync(yol + '.ara', v); fs.rmSync(hedef, { force: true });
		execFileSync(YEDI, ['a', '-tgzip', '-mx=9', '-mfb=258', '-mpass=10', '-bso0', '-bsp0', hedef, yol + '.ara']); fs.rmSync(yol + '.ara');
	};
	const bitir = (not) => { const y = ac(hedef), olur = y && y.g.equals(b); if (!olur) fs.writeFileSync(hedef, z.gzipSync(b, { level: 9 })); console.log(`SIK ${ad} ${b.length} -> ${fs.statSync(hedef).size} ${not} ${IYI ? '7-zip' : 'zlib'} ${olur ? 'geri acildi, ayni' : 'UYARI tutmadi, duz gzip'}`); };
	if (process.argv[3] === 'duz') { yaz(b); bitir('duz'); process.exit(0); }
	const ort = new SharedArrayBuffer(b.length), n = Math.max(1, Math.min(12, os.cpus().length - 2));
	Buffer.from(ort).set(b);
	const is = Array.from({ length: n }, () => []);
	for (let p = 0, i = 0; p < b.length; p += DILIM, i++) is[i % n].push(p);
	const l = (await Promise.all(is.map((yer) => new Promise((c, y) => { const w = new Worker(new URL(import.meta.url), { workerData: { b: ort, yer } }); w.on('message', c); w.on('error', y); })))).flat().sort((a, c) => a[0] - c[0]);
	const bas = Buffer.alloc(8); bas.write('SUZ1', 'latin1'); bas.writeUInt32LE(DILIM, 4);
	const par = [bas];
	for (const [p, kod] of l) { const s = b.subarray(p, p + DILIM); par.push(Buffer.from([kod]), kod ? diz(s, kod) : s); }
	yaz(Buffer.concat(par));
	bitir(`${l.filter((x) => x[1]).length}/${l.length} dilim dizildi`);
}
