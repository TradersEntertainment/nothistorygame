/* Takılma avcısı (sayfadan önce koşar): --once="$(cat C:/oyun/web/demo/alet/uzun_cagri.js)" --suz="OLC|UZUN"
   15 ms'den uzun süren her WebGL ve ses çağrısını, bir karedeki toplamı 60 ms'yi geçen çağrı türlerini konsola yazar. */
{
	let t = {};
	const sar = (P, ad) => { const d = Object.getOwnPropertyDescriptor(P, ad); if (!d || typeof d.value !== 'function') return; const f = d.value; P[ad] = function (...a) { const x = performance.now(), r = f.apply(this, a), s = performance.now() - x; t[ad] = (t[ad] || 0) + s; if (s > 15) console.log('OLC CAGRI ' + ad + ' ' + Math.round(s) + ' ms ' + (typeof a[0] === 'number' ? a.filter(q => typeof q === 'number').join(',') : '')); return r; }; };
	for (const ad of Object.getOwnPropertyNames(WebGL2RenderingContext.prototype)) sar(WebGL2RenderingContext.prototype, ad);
	for (const P of [window.BaseAudioContext, window.AudioContext, window.AudioBufferSourceNode, window.AudioBuffer, window.AudioNode, window.AudioParam]) if (P) for (const ad of Object.getOwnPropertyNames(P.prototype)) if (ad !== 'constructor') sar(P.prototype, ad);
	const k = () => { let s = 0; for (const a in t) s += t[a]; if (s > 60) console.log('OLC CAGRI KARE toplam ' + Math.round(s) + ' ms ' + Object.entries(t).sort((a, b) => b[1] - a[1]).slice(0, 4).map(x => x[0] + '=' + Math.round(x[1])).join(' ')); t = {}; requestAnimationFrame(k); };
	requestAnimationFrame(k);
	try { new PerformanceObserver(l => { for (const e of l.getEntries()) if (e.duration > 80) console.log('OLC UZUN IS ' + Math.round(e.duration) + ' ms, sayfanin ' + Math.round(e.startTime) + '. ms'); }).observe({ entryTypes: ['longtask'] }); } catch (e) { /* yok */ }
}
