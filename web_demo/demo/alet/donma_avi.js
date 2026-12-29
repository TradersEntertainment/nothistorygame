/* DONMA AVCISI (sayfadan önce koşar; Chrome, Edge ve Firefox): --once="$(cat .../alet/donma_avi.js)" ya da ff.mjs --once=alet/donma_avi.js
   60 ms'yi geçen her boşluğu nedenine ayırıp "OLC DONMA" diye yazar:
     kare  = süre oyunun kendi kare işinin içinde geçti (yanında o karenin en ağır WebGL/ses çağrıları)
     ana   = ana kol kare işinin DIŞINDA doluydu (çöp toplama, derlenmiş kodun yerleşmesi, ses çözme)
     kart  = ana kol boştu ama tarayıcı yeni kare istemedi (ekran kartı süreci yetişemiyor ya da başka programın yükü)
   cop: boşluk sırasında çöp toplama oldu mu (izlenen küçük nesne yok olduysa evet). */
{
	let t = {}, cagri = 0;
	const sar = (P, ad) => { const d = Object.getOwnPropertyDescriptor(P, ad); if (!d || typeof d.value !== 'function') return; const f = d.value; P[ad] = function (...a) { const x = performance.now(), r = f.apply(this, a), s = performance.now() - x; cagri += s; t[ad] = (t[ad] || 0) + s; return r; }; };
	for (const ad of Object.getOwnPropertyNames(WebGL2RenderingContext.prototype)) sar(WebGL2RenderingContext.prototype, ad);
	for (const P of [window.BaseAudioContext, window.AudioContext, window.AudioBufferSourceNode, window.AudioBuffer, window.AudioNode, window.AudioParam]) if (P) for (const ad of Object.getOwnPropertyNames(P.prototype)) if (ad !== 'constructor') sar(P.prototype, ad);
	let nabiz = performance.now(), enNabiz = 0, son = 0, isSon = 0, iz = new WeakRef({}), cop = 0;
	const at = () => { const a = performance.now(); enNabiz = Math.max(enNabiz, a - nabiz); nabiz = a; };
	setInterval(at, 5);
	const asil = window.requestAnimationFrame.bind(window);
	window.requestAnimationFrame = (f) => asil((z) => {
		at(); const a = performance.now(), bos = son ? a - son : 0, dis = son ? a - isSon : 0;
		if (iz.deref() === undefined) { cop = 1; iz = new WeakRef({}); }
		if (bos > 60) {
			const ic = isSon - son, ne = ic > bos * 0.5 ? 'kare' : enNabiz > dis * 0.5 ? 'ana' : 'kart';
			console.log('OLC DONMA ' + ne + ' ' + Math.round(bos) + ' ms (kare isi ' + Math.round(ic) + ', disarida ' + Math.round(dis) + ', ana kolun en uzun suskunlugu ' + Math.round(enNabiz) + ', cagrilar ' + Math.round(cagri) + ': ' + Object.entries(t).sort((x, y) => y[1] - x[1]).slice(0, 3).map((x) => x[0] + '=' + Math.round(x[1])).join(' ') + ') cop=' + cop + ' sayfa ' + (a / 1000).toFixed(1) + ' sn');
		}
		son = a; t = {}; cagri = 0; enNabiz = 0; cop = 0;
		try { f(z); } finally { isSon = performance.now(); nabiz = isSon; }
	});
}
