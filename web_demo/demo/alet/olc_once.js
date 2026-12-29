/* Ölçüm eki (sayfadan önce koşar): web_kare.sh ... --once="$(cat C:/oyun/web/demo/alet/olc_once.js)"
   1) SOĞUK DERLEME: π sayısının son basamakları her koşuda değişir; tarayıcının ve sürücünün diskteki eski derlemesi işe yaramaz, ilk kez gelen oyuncununki ölçülür.
   2) BELLEK: motorun WASM belleği yakalanır (window.WM). Konsola 5 saniyede bir "OLC BELLEK ..." yazar. */
{
	const P = WebGL2RenderingContext.prototype, e = P.shaderSource, z = '3.14159' + String(Math.floor(Math.random() * 1e6)).padStart(6, '1');
	P.shaderSource = function (s, m) { e.call(this, s, m.replace(/3\.14159\d*/g, z)); };
	for (const ad of ['instantiate', 'instantiateStreaming']) { const f = WebAssembly[ad]; WebAssembly[ad] = async (...a) => { const r = await f.apply(WebAssembly, a), x = (r.instance || r).exports; for (const k in x) if (x[k] instanceof WebAssembly.Memory) window.WM = x[k]; return r; }; }
	setInterval(() => { if (window.WM) console.log('OLC BELLEK wasm=' + Math.round(window.WM.buffer.byteLength / 1048576) + ' MB js=' + Math.round((performance.memory || {}).usedJSHeapSize / 1048576) + ' MB'); }, 5000);
}
