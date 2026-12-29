// YAVAŞ MAKİNE TAKLİDİ (sayfadan önce koşar: web_kare.sh --once="$(cat alet/yavas.js)"). Kalite'nin kararını sınar; adres ?kalite=oto&yavas=… ister.
//   yavas=30kilit        tarayıcı kareyi 30'a kilitler, iş kısa kalır (pil tasarrufu): basamak İNMEMELİ
//   yavas=kart           karenin işi kalite basamağıyla azalır (60, 45, 38, 30, 24, 18, 14 ms); 25 sn sonra makine rahatlar (5 ms): inip geri ÇIKMALI
//   yavas=islemci        iş hep 40 ms, basamakla azalmaz: iki kez denemeli, sonra geri çıkıp BEKLEMELİ
//   yavas=esik           yalnız ilk iki basamak ağır (45 ms), altı rahat (8 ms): bir kez yukarı denemeli, tutmayınca bir daha DENEMEMELİ (gidip gelme yok)
(() => {
	const kip = new URLSearchParams(location.search).get('yavas'); if (!kip) return;
	const YUK = [60, 45, 38, 30, 24, 18, 14], asil = window.requestAnimationFrame.bind(window); let bas = 1, son = 0, t0 = 0, n = 0;
	const y = console.log; console.log = (...a) => { const s = a.join(' '), m = /OLC KALITE basamak=(\d)/.exec(s); if (m) bas = +m[1]; if (/OLC BASLADI/.test(s)) t0 = performance.now(); y.apply(console, a); };
	window.requestAnimationFrame = (f) => asil(function k(t) {
		if (kip === '30kilit') { if (t - son < 31) return asil(k); son = t; return f(t); }
		const b = performance.now(); f(t);
		if (!t0) return;
		const yuk = kip === 'islemci' ? 40 : kip === 'esik' ? (bas < 2 ? 45 : 8) : b - t0 > 25000 ? 5 : YUK[bas];
		while (performance.now() - b < yuk);
		n++;
	});
})();
