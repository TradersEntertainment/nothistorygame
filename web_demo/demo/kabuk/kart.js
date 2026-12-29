// kart.js (kalıcı parça): BİTİŞ TUTANAĞI. Oyuncunun kendi sayılarını ve son karesini tek resme çizer; sayfada görünen de, kaydedilen de,
// paylaşılan da aynı resimdir. Yazılar dışarıdan gelir, burada hiçbir metin yoktur.
//   await Kart.ciz(tuval, {no, buro, baslik, tarih, dosya, satirlar: [[etiket, değer]], damga, ad1, ad2, alt, adres}, resim)
//   resim: yüklenmiş <img> ya da ImageBitmap (oyunun son karesi). Arkada oyun çizmeyi sürdürür: iş her karede bir dilim yapılır, takılma olmaz. Tuval 1600x900'e ayarlanır. Zar "no"dan atılır: aynı dosya hep aynı lekeyi, aynı eğimi alır.
'use strict';
window.Kart = (function () {
	const B = 1600, Y = 900, MUREKKEP = '#33230f', KAHVE = '#79592c', KIZIL = '#a02418';
	// Resmi işlemci çizer: ekran kartına çizdirince tarayıcı her yeni fırça için gölgelendirici derliyor, arkada süren oyun 270 ms donuyordu
	const ISLEMCI = { willReadFrequently: true };
	const zar_yap = (s) => { let h = 2166136261; for (const c of String(s)) h = Math.imul(h ^ c.charCodeAt(0), 16777619); return () => { h = Math.imul(h ^ (h >>> 15), 2246822507) + 0x6d2b79f5 | 0; return ((h ^ (h >>> 13)) >>> 0) / 4294967296; }; };

	const nefes = () => new Promise((r) => { let t = 0; const c = () => { clearTimeout(t); r(); }; t = setTimeout(c, 120); requestAnimationFrame(() => setTimeout(c, 0)); });      // sıradaki kareye bırak (sekme gizliyse beklemez)

	async function kagit(g, z) {
		const d = g.createLinearGradient(0, 0, B, Y); d.addColorStop(0, '#f6ebcf'); d.addColorStop(0.55, '#eedfb9'); d.addColorStop(1, '#dfca98');
		g.fillStyle = d; g.fillRect(0, 0, B, Y);
		for (let i = 0; i < 7; i++) {      // eski lekeler
			const x = z() * B, y = z() * Y, r = 60 + z() * 230, l = g.createRadialGradient(x, y, r * 0.2, x, y, r);
			l.addColorStop(0, 'rgba(150,104,42,.10)'); l.addColorStop(0.86, 'rgba(150,104,42,.06)'); l.addColorStop(1, 'rgba(150,104,42,0)');
			g.fillStyle = l; g.fillRect(x - r, y - r, 2 * r, 2 * r);
		}
		for (let i = 0; i < 1500; i++) {      // lif
			if (i % 250 === 0) await nefes();
			const x = z() * B, y = z() * Y, a = z() * 6.28, u = 4 + z() * 15;
			g.strokeStyle = z() < 0.5 ? 'rgba(92,62,24,.10)' : 'rgba(255,252,238,.22)'; g.lineWidth = 0.7 + z();
			g.beginPath(); g.moveTo(x, y); g.lineTo(x + Math.cos(a) * u, y + Math.sin(a) * u); g.stroke();
		}
		const k = g.createRadialGradient(B / 2, Y / 2, 480, B / 2, Y / 2, 1010); k.addColorStop(0, 'rgba(96,62,20,0)'); k.addColorStop(1, 'rgba(96,62,20,.36)');
		g.fillStyle = k; g.fillRect(0, 0, B, Y);
		g.strokeStyle = 'rgba(94,62,22,.75)'; g.lineWidth = 3; g.strokeRect(28, 28, B - 56, Y - 56);
		g.lineWidth = 1; g.strokeRect(37, 37, B - 74, Y - 74);
	}

	// Gümüş koli bandı parçası: iplik dokusu, ışık yolu, tırtıklı uçlar
	function bant(g, z, x, y, a, en, boy) {
		g.save(); g.translate(x, y); g.rotate(a);
		g.beginPath(); g.moveTo(-en / 2, -boy / 2); g.lineTo(en / 2, -boy / 2);
		for (let i = 1; i <= 10; i++) g.lineTo(en / 2 + (i % 2 ? 6 : -1) * (0.6 + z() * 0.6), -boy / 2 + boy * i / 10);
		g.lineTo(-en / 2, boy / 2);
		for (let i = 9; i >= 0; i--) g.lineTo(-en / 2 - (i % 2 ? 6 : -1) * (0.6 + z() * 0.6), -boy / 2 + boy * i / 10);
		g.closePath();
		g.shadowColor = 'rgba(30,18,6,.45)'; g.shadowBlur = 9; g.shadowOffsetY = 4; g.fillStyle = '#b9bcc0'; g.fill();
		g.shadowColor = 'transparent'; g.clip();
		const d = g.createLinearGradient(0, -boy / 2, 0, boy / 2); d.addColorStop(0, '#9da1a6'); d.addColorStop(0.3, '#e3e6e9'); d.addColorStop(0.55, '#c2c6ca'); d.addColorStop(1, '#8e9297');
		g.fillStyle = d; g.fillRect(-en, -boy, en * 2, boy * 2);
		g.lineWidth = 1;
		for (let i = -en / 2; i < en / 2; i += 5) { g.strokeStyle = 'rgba(70,74,80,.17)'; g.beginPath(); g.moveTo(i, -boy); g.lineTo(i, boy); g.stroke(); }
		for (let i = 0; i < 4; i++) { const u = (z() - 0.5) * en; g.strokeStyle = 'rgba(255,255,255,.4)'; g.beginPath(); g.moveTo(u, -boy / 2); g.lineTo(u + (z() - 0.5) * 26, boy / 2); g.stroke(); }
		g.restore();
	}

	function foto(g, z, resim, yazi) {
		const en = 800, ic = 764, bo = Math.round(ic * 9 / 16);
		g.save(); g.translate(482, 372); g.rotate(-0.026);
		g.shadowColor = 'rgba(40,24,8,.5)'; g.shadowBlur = 30; g.shadowOffsetY = 14;
		g.fillStyle = '#fbf8ef'; g.fillRect(-en / 2, -bo / 2 - 18, en, bo + 84);
		g.shadowColor = 'transparent';
		g.fillStyle = '#17110b'; g.fillRect(-ic / 2, -bo / 2, ic, bo);
		if (resim && resim.width) {
			const k = Math.max(ic / resim.width, bo / resim.height), w = ic / k, h = bo / k;
			g.drawImage(resim, (resim.width - w) / 2, (resim.height - h) / 2, w, h, -ic / 2, -bo / 2, ic, bo);
		}
		g.strokeStyle = 'rgba(0,0,0,.3)'; g.lineWidth = 1; g.strokeRect(-ic / 2, -bo / 2, ic, bo);
		g.fillStyle = MUREKKEP; g.font = '700 25px Yazi'; g.textAlign = 'center'; g.fillText(yazi, 0, bo / 2 + 42);
		bant(g, z, -en / 2 + 26, -bo / 2 - 4, -0.72, 176, 52); bant(g, z, en / 2 - 26, -bo / 2 - 4, 0.72, 176, 52);
		g.restore();
	}

	// Kırmızı mühür: çift çerçeve, eğik, mürekkebi yer yer tutmamış
	async function damga(g, z, x, y, yazi, alt) {
		const t = document.createElement('canvas'); t.width = 620; t.height = 220; const m = t.getContext('2d', ISLEMCI);
		m.font = '400 46px Baslik'; let w = m.measureText(yazi).width; const k = Math.min(1, 470 / w); m.font = 46 * k + 'px Baslik'; w *= k;
		const en = w + 64;
		m.translate(310, 110); m.strokeStyle = m.fillStyle = KIZIL; m.lineWidth = 7; m.strokeRect(-en / 2, -58, en, 116); m.lineWidth = 2; m.strokeRect(-en / 2 + 10, -48, en - 20, 96);
		m.textAlign = 'center'; m.fillText(yazi, 0, 8); m.font = '700 19px Yazi'; m.letterSpacing = '5px'; m.fillText(alt, 2, 36);
		m.globalCompositeOperation = 'destination-out';
		for (let i = 0; i < 900; i++) { if (i % 300 === 0) await nefes(); m.fillStyle = 'rgba(0,0,0,' + (0.25 + z() * 0.7) + ')'; m.beginPath(); m.arc((z() - 0.5) * 620, (z() - 0.5) * 220, z() * z() * 2.6, 0, 7); m.fill(); }
		g.save(); g.translate(x, y); g.rotate(-0.105); g.globalAlpha = 0.88; g.globalCompositeOperation = 'multiply'; g.drawImage(t, -310, -110); g.restore();
	}

	function sigdir(g, yazi, bicim, boy, en) { do { g.font = bicim.replace('%', boy); boy -= 1; } while (g.measureText(yazi).width > en && boy > 14); }

	// Uzun söz satırlara bölünür; kısaysa tek satır (o zaman büyük yazılır)
	const UZUN = '700 20px Yazi';
	function sar(g, yazi, en) {
		g.font = '700 25px Yazi'; if (g.measureText(yazi).width <= en) return [yazi];
		g.font = UZUN; const l = ['']; for (const k of yazi.split(' ')) { const y = l[l.length - 1] ? l[l.length - 1] + ' ' + k : k; if (g.measureText(y).width > en) l.push(k); else l[l.length - 1] = y; }
		return l;
	}

	async function ciz(tuval, v, resim) {
		await Promise.all(['400 40px Baslik', '400 20px Yazi', '700 20px Yazi'].map((f) => document.fonts.load(f, 'AĞİŞ').catch(() => {})));
		tuval.width = B; tuval.height = Y;
		const g = tuval.getContext('2d', ISLEMCI), z = zar_yap(v.no);
		await kagit(g, z); await nefes(); foto(g, z, resim, v.tarih); await nefes();
		// başlık
		const sol = 942, en = 1536 - sol;
		g.textAlign = 'left'; g.fillStyle = KAHVE; g.font = '700 23px Yazi'; g.letterSpacing = '6px'; g.fillText(v.buro, sol, 96); g.letterSpacing = '0px';
		g.fillStyle = MUREKKEP; sigdir(g, v.baslik, '400 %px Baslik', 78, en); g.fillText(v.baslik, sol - 3, 172);
		g.fillStyle = KAHVE; g.font = '400 22px Yazi'; g.fillText(v.dosya + '  ' + v.no, sol, 210);
		// satırlar
		const l = v.satirlar.map(([a, b]) => [a, b, sar(g, b, en)]), uzun = l.reduce((t, x) => t + (x[2].length > 1 ? x[2].length : 0), 0), kisa = l.filter((x) => x[2].length < 2).length;
		const ara = Math.min(84, (424 - uzun * 25 - (l.length - kisa) * 40) / Math.max(1, kisa)); let y = 238;
		for (const [a, b, c] of l) {
			g.strokeStyle = 'rgba(94,62,22,.42)'; g.lineWidth = 1.5; g.beginPath(); g.moveTo(sol, y); g.lineTo(sol + en, y); g.stroke();
			g.fillStyle = KAHVE; g.font = '400 20px Yazi'; g.fillText(a, sol, y + (c.length > 1 ? 26 : ara * 0.36));
			g.fillStyle = MUREKKEP;
			if (c.length > 1) { g.font = UZUN; c.forEach((s, i) => g.fillText(s, sol, y + 52 + i * 25)); y += c.length * 25 + 40; continue; }
			sigdir(g, b, '700 %px Yazi', Math.min(30, ara * 0.4), en); g.fillText(b, sol, y + ara * 0.78);
			y += ara;
		}
		g.beginPath(); g.moveTo(sol, y); g.lineTo(sol + en, y); g.stroke();
		if (v.damga) await damga(g, z, sol + en / 2 + 26, 764, v.damga, v.buro);
		// oyunun adı
		g.textAlign = 'left'; g.font = '400 58px Baslik'; const w1 = g.measureText(v.ad1 + ' ').width, w2 = g.measureText(v.ad2).width, k = Math.min(1, 800 / (w1 + w2));
		g.font = 58 * k + 'px Baslik'; g.fillStyle = MUREKKEP; g.fillText(v.ad1, 82, 770); g.fillStyle = KIZIL; g.fillText(v.ad2, 82 + w1 * k, 770);
		g.fillStyle = KAHVE; g.font = '700 24px Yazi'; g.fillText(v.alt + (v.adres ? '  ·  ' + v.adres : ''), 84, 814);
		return tuval;
	}
	return { ciz };
}());
