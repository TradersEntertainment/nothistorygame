// node alet/sakin.mjs "demo_cikti/index.html" --ad=kontrol --sn=110 --bit="KONTROL SON" --once="$(cat alet/gpu_kontrol.js)"   takılma oyundan mı makineden mi: burada da çıkıyorsa makineden
// KONTROL: oyunsuz sayfa; kendi tuvaline sabit iş çizer, 100 ms'yi geçen kareyi ve bekleyen WebGL çağrısını yazar (makinenin kendi takılması)
addEventListener('load', () => {
	const c = document.createElement('canvas'); c.width = 1280; c.height = 720; c.style.cssText = 'position:fixed;inset:0;z-index:999'; document.body.appendChild(c);
	const g = c.getContext('webgl2', { antialias: true }), p = g.createProgram();
	const s = (t, k) => { const x = g.createShader(t); g.shaderSource(x, k); g.compileShader(x); g.attachShader(p, x); };
	s(g.VERTEX_SHADER, '#version 300 es\nvoid main(){ vec2 a=vec2(gl_VertexID&1,(gl_VertexID>>1)&1)*4.-1.; gl_Position=vec4(a,0,1); }');
	s(g.FRAGMENT_SHADER, '#version 300 es\nprecision highp float; uniform float z; out vec4 o; void main(){ vec2 u=gl_FragCoord.xy*.01; float v=0.; for(int i=0;i<60;i++){ v+=sin(u.x*float(i)+z)*cos(u.y-float(i)); } o=vec4(v*.01+.5); }');
	g.linkProgram(p); g.useProgram(p); const z = g.getUniformLocation(p, 'z'), b = new Float32Array(200000), bf = g.createBuffer(); g.bindBuffer(g.ARRAY_BUFFER, bf); g.bufferData(g.ARRAY_BUFFER, b.byteLength, g.DYNAMIC_DRAW);
	let son = 0, n = 0, uz = 0, t0 = performance.now(), en = 0;
	const k = (t) => { const a = performance.now(); for (let i = 0; i < 100; i++) { g.uniform1f(z, t * .001 + i); if (i % 10 === 0) g.bufferSubData(g.ARRAY_BUFFER, 0, b); g.drawArrays(g.TRIANGLES, 0, i ? 0 : 3); } g.drawArrays(g.TRIANGLES, 0, 3); const d = performance.now() - a;
		if (son) { const m = a - son; en = Math.max(en, m); if (m > 100 || d > 100) { uz++; console.log('OLC KONTROL UZUN ' + Math.round(m) + ' ms, cagri ' + Math.round(d) + ' ms, ' + ((a - t0) / 1000).toFixed(1) + '. sn'); } } son = a; n++;
		if (a - t0 > 90000) { console.log('OLC KONTROL SON kare=' + n + ' uzun=' + uz + ' enuzun=' + Math.round(en)); return; } requestAnimationFrame(k); };
	requestAnimationFrame(k);
});
