// PAKETİ KÜÇÜLT (kayıpsız): node alet/pck_ac.mjs <index.pck>
// Godot .scn ve .res dosyalarını 4 KB'lık küçük parçalar hâlinde sıkıştırır (RSCC); paket tarayıcıya zaten bütün hâlde gzip ile iner. Parçaları açıp
// (RSRC) bütününü sıkıştırmak inen boyu yaklaşık %9 azaltır, açılışta motorun parça parça açma işini de kaldırır. Görüntü ve veri aynıdır.
// Açılan dosyada iç kaynakların yer tablosu 4 bayt kayar (baştaki "RSRC" imzası); tablo okunup düzeltilir, tutmayan dosya olduğu gibi bırakılır.
import fs from 'node:fs';
import z from 'node:zlib';
import { createHash } from 'node:crypto';

const yol = process.argv[2], b = fs.readFileSync(yol);
if (b.toString('latin1', 0, 4) !== 'GDPC' || b.readUInt32LE(4) !== 2) { console.log('UYARI pck_ac: tanimayan paket bicimi, dokunulmadi'); process.exit(0); }
const HIZA = 32, taban = Number(b.readBigUInt64LE(24));

function ac(d) {      // RSCC → RSRC; olmazsa null
	const kip = d.readUInt32LE(4), bs = d.readUInt32LE(8), top = d.readUInt32LE(12), n = Math.floor(top / bs) + 1, l = [];
	if (kip !== 2) return null;
	let o = 16 + 4 * n;
	for (let i = 0; i < n; i++) {
		const s = d.readUInt32LE(16 + 4 * i), ham = i < n - 1 ? bs : top % bs;
		if (ham) l.push(z.zstdDecompressSync(d.subarray(o, o + s)).subarray(0, ham));
		o += s;
	}
	const r = Buffer.concat([Buffer.from('RSRC'), ...l]);
	if (r.length !== top + 4) return null;
	let p = 4;
	const u = () => (p += 4, r.readUInt32LE(p - 4)), yazi = () => { const k = u(); p += k; return r.toString('latin1', p - k, p - 1); };
	if (u() !== 0) return null;                          // büyük uçlu yazılmış
	u(); u(); u(); u(); yazi(); p += 8;                  // gerçel boy, sürüm (3), tür, içe aktarma yeri
	const bayrak = u(); p += 8;                          // kimlik
	if (bayrak & 8) yazi();                              // betik sınıfı
	p += 44;
	for (let i = u(); i > 0; i--) yazi();
	for (let i = u(); i > 0; i--) { yazi(); yazi(); if (bayrak & 2) p += 8; }
	const say = u();
	for (let i = 0; i < say; i++) {
		yazi();
		const y = Number(r.readBigUInt64LE(p)) + 4;
		if (y + 4 > r.length) return null;
		const k = r.readUInt32LE(y);
		if (k < 2 || k > 80 || !/^[A-Za-z0-9_]+$/.test(r.toString('latin1', y + 4, y + 3 + k))) return null;      // orada bir tür adı olmalı
		r.writeBigUInt64LE(BigInt(y), p); p += 8;
	}
	return r;
}

let p = 96 + 4; const say = b.readUInt32LE(96), l = [];
for (let i = 0; i < say; i++) {
	const k = b.readUInt32LE(p), ad = b.subarray(p + 4, p + 4 + k); p += 4 + k;
	const yer = Number(b.readBigUInt64LE(p)) + taban, boy = Number(b.readBigUInt64LE(p + 8)), byr = b.readUInt32LE(p + 32); p += 36;
	l.push({ ad, veri: b.subarray(yer, yer + boy), byr });
}
let acilan = 0, kalan = 0;
for (const f of l) {
	if (f.byr || f.veri.toString('latin1', 0, 4) !== 'RSCC') continue;
	const r = ac(f.veri);
	if (r) { f.veri = r; acilan++; } else { kalan++; console.log('UYARI pck_ac: acilamadi', f.ad.toString().replace(/\0+$/, '')); }
}
const boyu = 100 + l.reduce((t, f) => t + 4 + f.ad.length + 36, 0), hiza = (x) => Math.ceil(x / HIZA) * HIZA, tbn = hiza(boyu);
const bas = Buffer.alloc(tbn); b.copy(bas, 0, 0, 100); bas.writeBigUInt64LE(BigInt(tbn), 24);
const par = [bas]; let q = 100, o = 0;
for (const f of l) {
	bas.writeUInt32LE(f.ad.length, q); f.ad.copy(bas, q + 4); q += 4 + f.ad.length;
	bas.writeBigUInt64LE(BigInt(o), q); bas.writeBigUInt64LE(BigInt(f.veri.length), q + 8);
	createHash('md5').update(f.veri).digest().copy(bas, q + 16); bas.writeUInt32LE(f.byr, q + 32); q += 36;
	const son = hiza(o + f.veri.length); par.push(f.veri, Buffer.alloc(son - o - f.veri.length)); o = son;
}
const yeni = Buffer.concat(par);
fs.writeFileSync(yol, yeni);
console.log(`PCK ${say} dosya, ${acilan} acildi, ${kalan} oldugu gibi: ${(b.length / 1048576).toFixed(1)} -> ${(yeni.length / 1048576).toFixed(1)} MB ham`);
