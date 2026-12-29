// indir.js (kalıcı parça): KOPMAYAN İNDİRME. Dosyayı bir akış olarak verir; bağlantı kesilirse okuyan bunu hiç görmez.
//
// Sorun: motorun kendi indiricisi okurken kopan bağlantıyı yakalamıyor, sayfa çubukta donup kalıyor.
// Çözüm: bayt bayt sayan tek akış. Kopunca (hata, eksik biten dosya ya da SUS saniye hiç bayt gelmemesi) kaldığı yerden yeniden ister
//        (Range; sunucu bilmiyorsa baştan alıp eldekini atlar). Üst üste DENE kez ilerleyemezse koptu() çağrılır: sayfa "yeniden dene" kartını açar,
//        düğmeye basılınca aynı akış yine kaldığı yerden sürer. İnmiş hiçbir bayt boşa gitmez, motor yeniden başlamaz.
//   Indir.akis(adres, boy, {koptu, bozuk, dene, bildir}) → ReadableStream     dene(n): kendiliğinden n. kez deniyor · boy: dosyanın bayt boyu (eksik biteni ancak bu ele verir; bilinmiyorsa 0)
//   Indir.al(ad, liste, olay) → Response                                liste: {sik: {dosya: bayt}, ham: {dosya: bayt}, surum}; sıkıştırılmış ikizi (.sik = gzip, süzgeçli olabilir) varsa
//                                                                       o iner, burada açılır; sunucuda yoksa asıl dosyaya geçilir. surum: adrese eklenir, eski sürüm önbellekten gelmez
//   Indir.taze = true: tarayıcının önbelleğine bakmaz (bozuk inen dosya bir daha önbellekten gelmesin)
'use strict';
window.Indir = (function () {
	const DENE = 2, SUS = 20000, BEKLE = [1000, 3000];
	const asil = window.fetch.bind(window), uyu = (ms) => new Promise((c) => setTimeout(c, ms));
	const o = { inen: 0, kopma: 0, taze: false };

	function akis(adres, boy, olay) {
		let var_ = 0, atla = 0, oku = null, kes = null, iz = '', bos = 0, kod = false;      // var_: verilen bayt · atla: sunucu baştan yollarsa atılacak · bos: üst üste ilerlemesiz deneme
		const ac = async () => {
			kes = new AbortController();
			const bas = {}; if (var_ > 0 && !kod) bas.Range = 'bytes=' + var_ + '-';
			const sure = setTimeout(() => kes.abort(), SUS);
			let r; try { r = await asil(adres, { headers: bas, signal: kes.signal, cache: o.taze ? 'reload' : 'default' }); } finally { clearTimeout(sure); }
			if (r.status === 404 || r.status === 410) throw Object.assign(new Error(adres + ' yok'), { yok: true });
			if (!r.ok) throw new Error(adres + ' ' + r.status);
			const e = r.headers.get('ETag') || r.headers.get('Last-Modified') || '';
			if (iz && e && e !== iz) throw Object.assign(new Error(adres + ' sunucuda degisti'), { yok: true });      // indirirken yeni sürüm kondu: yarısı eski yarısı yeni olamaz
			iz = iz || e; kod = kod || !!r.headers.get('Content-Encoding');      // sunucu yolda bir daha sıkıştırıyorsa Range sıkışmış baytı sayar: baştan alınır
			atla = r.status === 206 ? 0 : var_;
			oku = r.body.getReader();
		};
		const birak = () => { const x = oku; oku = null; try { if (kes) kes.abort(); } catch (e) { /* zaten kapali */ } if (x) x.cancel().catch(() => {}); };
		return new ReadableStream({
			async pull(k) {
				for (;;) {
					try {
						if (!oku) await ac();
						let zil; const s = await Promise.race([oku.read(), new Promise((_, y) => { zil = setTimeout(() => y(new Error('sustu')), SUS); })]).finally(() => clearTimeout(zil));
						if (s.done) {
							if (boy && var_ < boy) throw new Error('eksik bitti: ' + var_ + '/' + boy);
							k.close(); return;
						}
						let b = s.value;
						if (atla > 0) { const n = Math.min(atla, b.length); atla -= n; b = b.subarray(n); }
						if (!b.length) continue;
						var_ += b.length; o.inen += b.length; bos = 0;
						if (olay.bildir) olay.bildir(b.length);
						k.enqueue(b); return;
					} catch (e) {
						birak();
						if (e && e.yok) { if (!var_ && olay.yok) olay.yok(); else if (olay.bozuk) olay.bozuk(e); k.error(e); return; }
						o.kopma++; bos++;
						console.log('OLC KOPTU ' + adres + ' ' + var_ + '/' + boy + ' deneme=' + bos + ' (' + (e && e.message || e) + ')');
						if (bos > DENE) { await olay.koptu(e); bos = 0; } else { if (olay.dene) olay.dene(bos); await uyu(BEKLE[bos - 1] || 3000); }
					}
				}
			},
			cancel() { birak(); },
		}, { highWaterMark: 1 });
	}

	// Süzgeçli paket (alet/suz.mjs): "SUZ1" ile başlıyorsa her dilimin baytları asıl sırasına dizilir; başlamıyorsa olduğu gibi geçer
	function suzgec() {
		let kal = new Uint8Array(0), dilim = -1;      // dilim: -1 daha bakılmadı · 0 süzgeçsiz
		const coz = (s, kod) => {
			const n = s.length, a = kod & 127, d = kod & 128, m = Math.floor(n / a), r = new Uint8Array(n);
			let q = 0;
			for (let k = 0; k < a; k++) { let v = 0; for (let i = k; i < m * a; i += a) { v = d ? (v + s[q++]) & 255 : s[q++]; r[i] = v; } }
			r.set(s.subarray(q), m * a);
			return r;
		};
		const ver = (k, s) => k.enqueue(s[0] ? coz(s.subarray(1), s[0]) : s.slice(1));
		return new TransformStream({
			transform(b, k) {
				if (dilim === 0) { k.enqueue(b); return; }
				const y = new Uint8Array(kal.length + b.length); y.set(kal); y.set(b, kal.length);
				let p = 0;
				if (dilim < 0) {
					if (y.length < 8) { kal = y; return; }
					if (String.fromCharCode(y[0], y[1], y[2], y[3]) !== 'SUZ1') { dilim = 0; kal = null; k.enqueue(y); return; }
					dilim = y[4] | y[5] << 8 | y[6] << 16 | y[7] << 24; p = 8;
				}
				for (; y.length - p > dilim; p += dilim + 1) ver(k, y.subarray(p, p + dilim + 1));
				kal = y.slice(p);
			},
			flush(k) { if (kal && kal.length) { if (dilim > 0) ver(k, kal); else k.enqueue(kal); } },
		});
	}

	o.akis = akis;
	o.al = (ad, liste, olay) => {
		const son = liste.surum ? '?s=' + liste.surum : '';
		let yok = false;
		const ham = () => akis(ad + son, liste.ham[ad] || 0, olay).getReader();
		const sik = () => akis(ad + '.sik' + son, liste.sik[ad], Object.assign({}, olay, { yok: () => { yok = true; } })).pipeThrough(new DecompressionStream('gzip')).pipeThrough(suzgec()).getReader();
		let r = window.DecompressionStream && ad in liste.sik ? sik() : ham(), n = 0;
		const g = new ReadableStream({
			async pull(k) {
				for (;;) {
					try { const s = await r.read(); if (s.done) k.close(); else { n += s.value.length; k.enqueue(s.value); } return; } catch (e) {
						if (yok && !n) { yok = false; console.log('OLC INDIR ' + ad + ' ikizi yok, asil dosya'); r = ham(); continue; }
						if (olay.bozuk) olay.bozuk(e);      // açılırken bozulan paket de sayfaya haber verir: motor bu hatayı yutuyor
						k.error(e); return;
					}
				}
			},
		}, { highWaterMark: 1 });
		return new Response(g, { headers: { 'Content-Type': /\.wasm$/.test(ad) ? 'application/wasm' : 'application/octet-stream' } });
	};
	return o;
}());
