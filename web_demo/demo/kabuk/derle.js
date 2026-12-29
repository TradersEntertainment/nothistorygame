// derle.js (kalıcı parça): Godot web oyununun açılış derlemesini kısaltır. Motor (gl_compatibility, 4.4) değişmeden çalışır.
//
// Sorun: motor her WebGL2 programını tek tek derleyip bekler; ışıklı tek bir malzeme bile saniyeler tutar.
// Çözüm: 1) KAYIT: sayfa ?kayit=1 ile açılır, oyun bütün ışık hâlleriyle bir kez gezilir; motorun derlediği metinler ve hangisinin
//           gerçekten ÇİZİLDİĞİ yazılır (derleme.json.gz).
//        2) ÇALIŞMA: sayfa açılır açılmaz (oyun daha inerken) çizilen programlar tuvalin kendi bağlamında HEP BİRDEN derlenir
//           (KHR_parallel_shader_compile). Motor aynı metni isteyince hazır program verilir. Hiç çizilmeyenlerin yerine boş program
//           konur: motor her malzemenin ışık haritalı varsayılan türünü de derler, ama ışık haritası olmayan oyunda hiç çizmez.
//           Yalnız o tür boş bırakılır; küçük yardımcı programlar kayıtta görünmese de gerçekten derlenir.
// Listede olmayan metin eskisi gibi derlenir: liste eskirse oyun bozulmaz, yalnız yavaşlar. Boş program çizilmeye kalkılırsa konsola yazılır.
window.Derle = (function () {
  const P = WebGL2RenderingContext.prototype, ham = {}, saat = () => performance.now();
  const o = { n: 0, cev: 0, bag: 0, hazir: 0, bos: 0, kacak: 0, liste: [], kayit: false, bitti: true, hal: null };
  let bilinen = null, prog = null, bosP = null, simdi = null;      // bilinen: metin → numara; prog: "v|f" → {q, k}
  const sar = (ad, f) => { const e = ham[ad] = P[ad]; P[ad] = f(e) };
  const gercek = (g, s) => { if (s.tembel) { s.tembel = false; ham.shaderSource.call(g, s, s.metin); ham.compileShader.call(g, s) } };
  sar('shaderSource', e => function (s, m) { s.metin = m; s.tembel = !!bilinen && bilinen.has(m); if (!s.tembel) e.call(this, s, m) });
  sar('compileShader', e => function (s) { if (s.tembel) return; const t = saat(); e.call(this, s); o.cev += saat() - t });
  sar('getShaderParameter', e => function (s, a) { if (s.tembel) return a == this.COMPILE_STATUS ? true : e.call(this, s, a); const t = saat(), r = e.call(this, s, a); o.cev += saat() - t; return r });
  sar('getShaderInfoLog', e => function (s) { return s.tembel ? '' : e.call(this, s) });
  sar('attachShader', e => function (p, s) { (p.gol = p.gol || []).push(s); e.call(this, p, s) });
  sar('transformFeedbackVaryings', e => function (p, a, b) { p.tf = [a, b]; e.call(this, p, a, b) });
  sar('linkProgram', e => function (p) {
    const t = saat(); o.n++;
    if (prog) {
      const a = p.gol.map(s => bilinen.get(s.metin)).join('|'), h = prog.get(a);
      if (h) { prog.delete(a); if (h.k) { p.es = h.ver(); o.hazir++ } else { p.es = bosP; p.bosMu = true; o.bos++ } o.bag += saat() - t; return }
      for (const s of p.gol) gercek(this, s);
      o.kacak++;
    }
    e.call(this, p); p.sure = saat() - t; o.bag += p.sure; if (o.kayit) o.liste.push(p) });
  sar('getProgramParameter', e => function (p, a) { if (a != this.LINK_STATUS) return e.call(this, p.es || p, a); const t = saat(), r = e.call(this, p.es || p, a), d = saat() - t; o.bag += d; p.sure = (p.sure || 0) + d; return r });
  sar('useProgram', e => function (p) { simdi = p; e.call(this, p && p.es || p) });
  sar('deleteProgram', e => function (p) { if (p && p.es) { if (!p.bosMu) e.call(this, p.es) } e.call(this, p) });
  for (const ad of ['getUniformLocation', 'getActiveUniform', 'getActiveAttrib', 'getAttribLocation', 'getUniformBlockIndex', 'uniformBlockBinding', 'getActiveUniformBlockParameter', 'getActiveUniformBlockName', 'getActiveUniforms', 'getUniformIndices', 'getUniform', 'getProgramInfoLog', 'getFragDataLocation', 'getTransformFeedbackVarying', 'validateProgram'])
    sar(ad, e => function (p, ...a) { return e.call(this, p && p.es || p, ...a) });
  // KIRPMA SORUSU: motor her karenin sonunda "kırpma açık mı" diye sorar (emscripten blitOffscreenFramebuffer). Yanıt ekran kartı sürecinden gelir;
  // o ana dek ana kol bekler, iki süreç hiç yan yana çalışamaz. Hâli burada tutulur, soru sorulmaz. Gerçekten beklemek isteyen Derle.bekle(gl) der.
  sar('enable', e => function (x) { if (x === 3089) this.kirpma = true; e.call(this, x) });
  sar('disable', e => function (x) { if (x === 3089) this.kirpma = false; e.call(this, x) });
  sar('getParameter', e => function (x) { return x === 3089 ? !!this.kirpma : e.call(this, x) });
  o.bekle = g => ham.getParameter.call(g, 3089);      // ekran kartı süreci sıradakileri bitirmeden dönmez
  const cizim = ['drawArrays', 'drawElements', 'drawArraysInstanced', 'drawElementsInstanced', 'drawRangeElements'];
  o.gozle = () => { for (const ad of cizim) sar(ad, e => function (...a) { if (simdi) { if (simdi.bosMu) console.error('Derle: bos program cizildi, kayit eksik'); simdi.cizildi = true } e.apply(this, a) }) };      // yalnız kayıt ve denemede: her çizime iş ekler
  o.oku = () => { const r = [o.n, o.cev, o.bag, o.hazir, o.bos, o.kacak].map(x => Math.round(x * 10) / 10).join('|'); o.n = o.cev = o.bag = 0; return r };
  const varsayilan = m => /^#define BASE_PASS/m.test(m) && !/^#define DISABLE_LIGHTMAP/m.test(m);      // motorun hiç çizmediği tür: ışık haritası açık sahne programı
  o.dok = g => {      // metinler satır satır tekilleşir: motorun uzun metni her programda yinelenir
    const sn = new Map(), satir = [], mn = new Map(), metin = [];
    const no = m => { if (!mn.has(m)) { mn.set(m, metin.length); metin.push(m.split('\n').map(x => { if (!sn.has(x)) { sn.set(x, satir.length); satir.push(x) } return sn.get(x) })) } return mn.get(m) };
    const pr = o.liste.map(p => ({ s: p.gol.map(s => [ham.getShaderParameter.call(g, s, g.SHADER_TYPE), no(s.metin)]), tf: p.tf, t: Math.round(p.sure), k: p.cizildi || !varsayilan(p.gol[0].metin) ? 1 : 0 }));
    return JSON.stringify({ oz: g.getContextAttributes(), satir, metin, prog: pr }) };
  // tuval: motorun kullanacağı tuval. d: dok()'un verdiği. bildir(biten, toplam). Söz döner; motor beklemeden başlatılabilir.
  o.hazirla = (tuval, d, bildir) => new Promise(bit => {
    const g = tuval.getContext('webgl2', d.oz), t0 = saat(); if (!g) return bit(null);
    const metin = d.metin.map(m => m.map(i => d.satir[i]).join('\n')), gol = new Map(), kur = (tf, ...s) => {
      const q = ham.createProgram.call(g); for (const [t, i] of s) { let y = gol.get(i); if (!y) { y = g.createShader(t); ham.shaderSource.call(g, y, typeof i == 'string' ? i : metin[i]); ham.compileShader.call(g, y); gol.set(i, y) } ham.attachShader.call(g, q, y) }
      if (tf) ham.transformFeedbackVaryings.call(g, q, tf[0], tf[1]); ham.linkProgram.call(g, q); return q };
    const k = g.getExtension('KHR_parallel_shader_compile'); o.bitti = false;
    bosP = kur(null, [g.VERTEX_SHADER, '#version 300 es\nvoid main(){gl_Position=vec4(0.);}'], [g.FRAGMENT_SHADER, '#version 300 es\nprecision lowp float;out vec4 c;void main(){c=vec4(0.);}']);
    bilinen = new Map(metin.map((m, i) => [m, i])); prog = new Map(); const l = [], is = [];
    for (const p of [...d.prog].sort((a, b) => b.t - a.t)) {      // ağır olan önce
      const h = { k: p.k, ver: () => { if (!h.q) l.push(h.q = kur(p.tf, ...p.s)); return h.q } };      // sırası gelmeden motor isterse o an derlenir
      if (p.k) is.push(h.ver); prog.set(p.s.map(s => s[1]).join('|'), h) }
    const son = () => { o.bitti = true; o.hal = { program: is.length, bos: d.prog.length - is.length, ms: Math.round(saat() - t0), hata: l.filter(q => !ham.getProgramParameter.call(g, q, g.LINK_STATUS)).length, kosut: !!k }; bit(o.hal) };
    if (k) for (const f of is) f();
    let n = 0;
    const bak = () => {
      let h = 0;
      if (k) { for (const q of l) if (ham.getProgramParameter.call(g, q, k.COMPLETION_STATUS_KHR)) h++ }
      else if (n < is.length) { ham.getProgramParameter.call(g, is[n](), g.LINK_STATUS); h = ++n }      // koşut derleme yok (Firefox): hepsi birden istenirse sayfa 5-9 sn donar; birer birer, arada sayfaya soluk
      if (bildir) bildir(h, is.length);
      if (h < is.length) return setTimeout(bak, k ? 25 : 0);
      son() };
    setTimeout(bak, 0) });
  ham.createProgram = P.createProgram;
  return o;
})();
