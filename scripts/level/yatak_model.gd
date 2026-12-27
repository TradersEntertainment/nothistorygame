extends RefCounted
## DENEME: Blender'da kodla modellenmiş yatak odası (devir/blender/yatak). Bedroom'un çarpışmaları ve oyun düğümleri aynı
## kalır; ilkel görüntüler gizlenir, pencereden Bölüm 1'in kendi sokağı görünür: Tolga'nın evi tamirhanenin tam karşısında.
const MM := preload("res://scripts/level/mekan_model.gd")
const SM := preload("res://scripts/level/sokak_model.gd")
const ODA_KATMAN := 1 << 12      # odanın pişmiş ışığı: ay lambası yalnız oyuncunun eline vurur. 18 olamaz: Player.VM_LAYER ile aynıydı, başka kamera etkinken oda kayboluyordu
const SOKAK_Y := -4.72           # ikinci kat
const TELEFON_ISIK := Vector3(-0.44, 0.690, -1.41)      # telefon ekranının 18 cm üstü (daha alçakta tahtada ekrandan parlak bir leke bırakıyordu)
const LAMBA := Vector3(-1.10, 1.05, -4.60)      # odaya vuran sokak lambası (isik.py ile aynı)
const DIREK := Vector3(4.5, 4.5, -7.1)      # caddenin yüksek direği: soğuk beyaz dili yorganın üstünden geçer (isik.py "direk")

const CAM := """shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec3 damla(vec2 uv, float t, float ol) {          // akan damla + izi (n.xy, m)
	vec2 g = vec2(6.0, 1.2) * ol;
	vec2 q = uv * g;
	float s = floor(q.x);
	q.y += t * (0.10 + 0.25 * h21(vec2(s, 3.0))) + h21(vec2(s, 1.0)) * 7.0;
	vec2 i = vec2(s, floor(q.y));
	vec2 f = vec2(fract(q.x), fract(q.y)) - 0.5;
	float h = h21(i);
	float x = (h - 0.5) * 0.55 + sin(uv.y * 34.0 + h * 9.0) * 0.06;
	float y = (h21(i + 5.0) - 0.5) * 0.5;
	vec2 d = (f - vec2(x, y)) / g * ol * 6.0;
	float m = smoothstep(0.085, 0.045, length(d * vec2(1.0, 0.75))) * step(0.35, h);
	float iz = smoothstep(0.045, 0.0, abs(f.x - x)) * smoothstep(y - 0.02, y + 0.03, f.y) * smoothstep(0.5, y, f.y) * 0.5 * step(0.35, h);
	return vec3(d * m * 9.0, max(m, iz));
}
vec3 nokta(vec2 uv, float ol) {
	vec2 q = uv * ol;
	vec2 i = floor(q);
	vec2 f = fract(q) - 0.5;
	float h = h21(i);
	vec2 d = f - (vec2(h, h21(i + 2.3)) - 0.5) * 0.6;
	float m = smoothstep(0.20 * h + 0.03, 0.0, length(d)) * step(0.45, h21(i + 7.7));
	return vec3(d * m * 5.0, m);
}
void fragment() {
	vec2 uv = UV * vec2(0.36, 0.83) * 3.0;
	uv.y = 2.5 - uv.y;
	// Damla ekranda iki pikselden küçükken tek tek parlak noktaya dönüyordu: uzaklaştıkça söner
	float px = max(length(dFdx(uv)), length(dFdy(uv)));
	vec3 a = (damla(uv, TIME, 1.0) + damla(uv + 3.7, TIME * 1.3, 1.7)) * smoothstep(0.012, 0.005, px) + nokta(uv, 8.0) * 0.8 * smoothstep(0.010, 0.004, px) + nokta(uv + 1.3, 15.0) * 0.6 * smoothstep(0.006, 0.0025, px);
	// Ekran dokusu okunmaz (Compatibility'de ikinci kez tonlanıyor, gök camın arkasında lacivert, açık kanatta siyah kalıyordu): ince saydam cam
	float bugu = smoothstep(0.55, 1.0, UV.y) * 0.5 + 0.12;
	vec2 ke = min(UV, 1.0 - UV) * vec2(0.36, 0.83);
	float m = clamp(a.z, 0.0, 1.0) * smoothstep(0.004, 0.016, min(ke.x, ke.y));      // fitile değen damla siyah benek gibi duruyordu
	vec3 dr = mix(vec3(0.010, 0.014, 0.026), vec3(0.17, 0.14, 0.11), smoothstep(-0.22, 0.32, -a.y));      // damla mercek gibi ters çevirir: üstü karanlık, altı sokak
	vec3 c = mix(vec3(0.034, 0.042, 0.060), dr, m);
	// Açık kanadın camı (yüzü yana bakar) sokağı eğik yansıtır: sabit camdan bir bakışta ayrılsın
	float yan = smoothstep(0.30, 0.50, abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).x));
	float ser = smoothstep(0.30, 0.42, fract(UV.x * 0.55 + UV.y * 0.75)) * smoothstep(0.86, 0.70, fract(UV.x * 0.55 + UV.y * 0.75));
	c = mix(c, vec3(0.075, 0.088, 0.120), yan * (1.0 - m));
	ALPHA = mix(0.05 + 0.16 * bugu + yan * (0.12 + 0.20 * ser), 0.62, m);
	ALBEDO = c;
}
"""

## Pencerenin dışı: lacivert gece göğü, aya bakan yanı ışıyan birkaç bulut, altta mahallenin damları ve minareleri. Yastıktan bakınca pencerede
## yalnız gök görünür (yön 56..70°, yükseliş 9..41°): biçimsiz gri bulut camın içini duvar gibi gösteriyordu.
const GOK := """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;
uniform float parlak = 1.7;
varying vec3 dy;
void vertex() { dy = VERTEX; }
float h(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float g(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float kab(vec2 p) { return 1.0 - abs(2.0 * g(p) - 1.0); }      // kabarık (pamuk) gürültü
float bul(vec2 p) { return g(p * 0.62) * 0.50 + g(p * 1.5 + 3.7) * 0.24 + kab(p * 2.3 + 9.1) * 0.13 + kab(p * 5.1 + 1.3) * 0.08 + g(p * 11.0 + 6.1) * 0.05; }
float kutu(vec2 p, vec2 m, vec2 b, float px) { vec2 q = abs(p - m) - b; return smoothstep(px, -px, max(q.x, q.y)); }
// bir sıra dam: her yapı ayrı boyda; bacası, anteni, birkaç yanan penceresi var. x: örtü, y: ışıklı pencere, z: dama vuran ay
vec3 damlar(vec2 q, float en, float dip, float oyn, float tohum, float px) {
	float i = floor(q.x / en);
	float x = fract(q.x / en) * en;
	float r = h(vec2(i, tohum));
	float r2 = h(vec2(i, tohum + 4.7));
	float ust = dip + oyn * r;
	float cati = r2 > 0.45 ? 0.32 * (en * 0.5 - abs(x - en * 0.5)) : 0.0;      // kırma dam ya da düz teras
	float o = smoothstep(px, -px, q.y - ust - cati);
	o = max(o, kutu(vec2(x, q.y), vec2(en * (0.25 + 0.5 * r2), ust + cati * 0.6 + 0.35), vec2(0.20, 0.55), px));
	o = max(o, 0.8 * kutu(vec2(x, q.y), vec2(en * 0.82, ust + 0.8), vec2(max(0.03, px * 0.6), 0.9), px) * step(0.5, h(vec2(i, tohum + 9.0))));
	vec2 w = vec2(1.05, 1.30);
	vec2 c = vec2(x, ust - 0.55 - q.y);
	vec2 k = floor(c / w);
	vec2 f = c - (k + 0.5) * w;
	float yan = step(0.70, h(k + vec2(i * 7.3, tohum))) * step(0.0, c.y) * step(0.35, x) * step(x, en - 0.35);
	float pn = yan * kutu(f, vec2(0.0), vec2(0.24, 0.34), px) * (1.0 - 0.75 * kutu(f, vec2(0.0), vec2(0.022, 0.5), px));
	return vec3(o, pn, o * smoothstep(0.42, 0.0, ust + cati - q.y));
}
float minare(vec2 q, float x, float ust, float px) {
	vec2 p = vec2(abs(q.x - x), q.y - ust);
	float o = smoothstep(px, -px, max(p.x - 0.20, p.y));
	o = max(o, smoothstep(px, -px, max(p.x - 0.30 * clamp(-p.y / 3.0 + 1.0, 0.0, 1.0), max(p.y - 3.0, -p.y - 0.3))) * step(-0.3, p.y));      // külah
	o = max(o, kutu(p, vec2(0.0, -1.55), vec2(0.40, 0.20), px));      // şerefe
	return max(o, kutu(p, vec2(0.0, -1.85), vec2(0.30, 0.14), px));
}
void fragment() {
	vec3 d = normalize(dy);
	vec2 q = vec2(atan(d.x, -d.z), asin(clamp(d.y, -1.0, 1.0)));
	vec2 a = degrees(q);
	float px = max(fwidth(a.y), 0.02) * 0.75;
	vec3 m = normalize(vec3(0.42, 1.0, -1.45));
	vec2 qm = vec2(atan(m.x, -m.z), asin(m.y));
	float ay = max(dot(d, m), 0.0);
	// gök: tepede koyu lacivert, ufukta kentin soluk sıcaklığı
	vec3 c = mix(vec3(0.115, 0.170, 0.300), vec3(0.030, 0.056, 0.135), smoothstep(0.24, 0.90, q.y));
	c = mix(vec3(0.235, 0.205, 0.235), c, smoothstep(0.08, 0.40, q.y));
	c += vec3(0.030, 0.045, 0.070) * pow(ay, 6.0);
	// yıldızlar: bulut açıklığında, tek tek
	vec2 yq = vec2(a.x * cos(q.y), a.y) / 2.4;
	vec2 iy = floor(yq);
	vec2 yf = (fract(yq) - 0.5 - (vec2(h(iy + 3.1), h(iy + 7.7)) - 0.5) * 0.7) * 2.4;
	float yb = h(iy + 1.9);
	// ekranda yuvarlak nokta: açıyla ölçülen yıldız geniş merceğin kenarında kısa bir çizik oluyordu
	vec2 ya = vec2(a.x * cos(q.y), a.y);
	vec2 jx = dFdx(ya);
	vec2 jy = dFdy(ya);
	float yd = max(abs(jx.x * jy.y - jx.y * jy.x), 1e-9);
	vec2 yp = vec2(yf.x * jy.y - yf.y * jy.x, yf.y * jx.x - yf.x * jx.y) / yd;
	float yl = step(0.42, h(iy + 5.5)) * smoothstep(0.85 + 0.75 * yb * yb + 0.6, 0.35, length(yp)) * (0.30 + 0.85 * yb * yb);
	// bulut: yatay uzanan ince katmanlar (kabaran duman değil): altı düz, üst kıyısı ay ışığında parlak
	vec2 p = vec2(q.x * 3.1 + q.y * 1.3 + TIME * 0.003, q.y * 13.5) + vec2(YBX, YBY);
	float b = bul(p) * 0.80 + bul(p * vec2(3.1, 2.3) + 7.0) * 0.20;
	float ust = bul(p + vec2(0.0, 0.22)) * 0.80 + bul((p + vec2(0.0, 0.22)) * vec2(3.1, 2.3) + 7.0) * 0.20;
	float ort = smoothstep(0.470, 0.600, b);
	float yamac = clamp(0.34 + (b - ust) * 4.2, 0.0, 1.0);
	float ince = ort * (1.0 - smoothstep(0.58, 0.70, b));
	vec3 bl = mix(vec3(0.050, 0.072, 0.135), vec3(0.300, 0.375, 0.530), yamac * (0.62 + 0.38 * ay));
	bl += vec3(0.090, 0.115, 0.165) * ince * (0.4 + 0.6 * ay) + vec3(0.075, 0.045, 0.030) * smoothstep(0.55, 0.10, q.y);
	c += vec3(0.62, 0.72, 0.95) * yl * (1.0 - smoothstep(0.40, 0.50, b)) * smoothstep(0.24, 0.40, q.y);
	c = mix(c, bl, ort * 0.94);
	c += vec3(0.10, 0.12, 0.17) * pow(ay, 60.0) + vec3(0.9, 0.95, 1.05) * smoothstep(0.99985, 0.99990, ay) * (1.0 - 0.6 * ort);
	// mahalle: uzakta minareler, önde damlar
	float cm = max(minare(a, 60.6, 26.0, px), minare(a, 56.4, 24.0, px));
	c = mix(c, mix(vec3(0.034, 0.048, 0.090), vec3(0.085, 0.084, 0.110), smoothstep(22.0, 11.0, a.y)), cm);
	c += vec3(0.95, 0.62, 0.26) * 0.42 * cm * (kutu(a, vec2(60.6, 24.75), vec2(0.36, 0.07), px) + kutu(a, vec2(56.4, 22.75), vec2(0.36, 0.07), px));      // şerefe kandili
	vec3 u1 = damlar(a + vec2(0.6, 0.0), 4.7, 14.2, 4.4, 2.0, px);
	c = mix(c, vec3(0.050, 0.062, 0.100) + vec3(0.070, 0.092, 0.135) * u1.z, u1.x);
	c += vec3(1.0, 0.60, 0.24) * 0.52 * u1.y;
	vec3 u2 = damlar(a + vec2(1.7, 0.0), 7.3, 9.6, 3.4, 6.0, px);
	c = mix(c, vec3(0.020, 0.025, 0.044) + vec3(0.036, 0.050, 0.080) * u2.z, u2.x);
	c += vec3(1.0, 0.66, 0.30) * 0.65 * u2.y;
	// sağ camda karşı köşenin apartmanı: alttan sokak lambası vurur, iki katta ışık yanar (yastıktan bakınca dışarısı böyle okunur)
	float ap = kutu(a, vec2(71.4, 8.0), vec2(8.4, 19.6), px);
	ap = max(ap, kutu(a, vec2(71.4, 27.8), vec2(8.75, 0.30), px));
	ap = max(ap, kutu(a, vec2(66.2, 28.9), vec2(0.45, 1.1), px));
	ap = max(ap, 0.85 * max(kutu(a, vec2(64.1, 29.3), vec2(max(0.05, px * 0.6), 1.5), px), kutu(a, vec2(64.1, 30.3), vec2(0.62, max(0.05, px * 0.6)), px)));
	vec2 l = a - vec2(64.95, 13.2);      // sokak lambasının başı
	float lu = length(l * vec2(1.0, 0.92));
	vec3 yuz = vec3(0.044, 0.050, 0.082) * (0.85 + 0.30 * g(a * 1.7)) + vec3(0.050, 0.070, 0.110) * smoothstep(1.0, 0.0, a.x - 63.0);
	yuz += vec3(0.40, 0.155, 0.036) * (exp(-lu * 0.30) * 0.85 + 0.10) * (0.90 + 0.20 * g(a * 2.3 + 4.0));
	yuz *= 1.0 - 0.45 * kutu(vec2(a.x, mod(26.9 - a.y, 4.3)), vec2(71.4, 0.0), vec2(9.0, 0.16), px);
	yuz = mix(yuz, vec3(0.075, 0.092, 0.140), kutu(a, vec2(71.4, 27.8), vec2(8.75, 0.30), px));
	vec2 aw = vec2(a.x - 63.25, 26.6 - a.y);
	vec2 ak = floor(aw / vec2(3.3, 4.3));
	vec2 af = aw - (ak + 0.5) * vec2(3.3, 4.3);
	float ic = step(0.0, aw.y) * step(0.0, aw.x);
	float sv = ic * kutu(af, vec2(0.0), vec2(1.12, 1.42), px);
	float cm2 = ic * kutu(af, vec2(0.0), vec2(0.96, 1.26), px) * (1.0 - kutu(af, vec2(0.0), vec2(0.07, 1.5), px));
	float y1 = step(abs(ak.x) + abs(ak.y), 0.5);
	float y2 = step(abs(ak.x) + abs(ak.y - 1.0), 0.5);
	float tul = smoothstep(0.25, 0.85, abs(af.x)) * (0.75 + 0.25 * sin(af.x * 26.0));      // iki yana toplanmış perde
	yuz = mix(yuz, yuz * 1.5 + vec3(0.02), sv);
	yuz = mix(yuz, vec3(0.018, 0.024, 0.044) + vec3(0.030, 0.044, 0.075) * smoothstep(-0.6, 0.9, af.x - af.y), cm2);
	yuz = mix(yuz, mix(vec3(1.00, 0.60, 0.25), vec3(0.62, 0.29, 0.10), tul) * (0.80 + 0.25 * smoothstep(1.2, -1.2, af.y)), cm2 * y1);
	yuz = mix(yuz, mix(vec3(0.56, 0.31, 0.13), vec3(0.30, 0.13, 0.05), tul), cm2 * y2);
	yuz = mix(yuz, vec3(0.05, 0.03, 0.025), cm2 * y2 * smoothstep(px, -px, min(length((af - vec2(-0.35, 0.55)) * vec2(1.0, 0.9)) - 0.26, max(abs(af.x + 0.35) - 0.42 + 0.25 * (1.26 - af.y), 0.78 - af.y))));      // pencerede oturan biri
	c = mix(c, yuz, ap);
	// lamba: direk, kol, baş ve yağmurda büyüyen hale
	float dr = max(kutu(l, vec2(0.66, -5.2), vec2(0.10, 5.6), px), kutu(l, vec2(0.32, 0.36), vec2(0.42, 0.07), px));
	c = mix(c, vec3(0.034, 0.030, 0.036) + vec3(0.46, 0.215, 0.070) * exp(-lu * 0.55), dr);      // direğin başa yakın yanı kendi ışığını alır
	c += vec3(0.62, 0.255, 0.058) * (exp(-lu * 1.15) * 0.95 + exp(-lu * 0.42) * 0.30);
	c = mix(c, vec3(1.9, 1.05, 0.40), smoothstep(px, -px, length(l * vec2(0.52, 1.0)) - 0.20));
	ALBEDO = c * parlak;
}
"""


## Karşıdaki yanan pencere: tül perde, sıcak lamba, içeride saksı ve pervazda oturan kedi. Cephenin kendi dokusu bu uzaklıkta lekeli, taralı görünüyordu
const KARSI := """shader_type spatial;
render_mode unshaded, shadows_disabled;
float yum(float d, float p) { return smoothstep(p, -p, d); }
void fragment() {
	vec2 u = vec2(UV.x, 1.0 - UV.y);
	vec2 q = u * vec2(1.30, 1.50);
	float p = max(fwidth(q.y), 0.002) * 0.8;
	float lam = exp(-dot(q - vec2(0.92, 1.12), q - vec2(0.92, 1.12)) * 1.6);
	vec3 c = mix(vec3(0.42, 0.165, 0.045), vec3(1.05, 0.62, 0.26), 0.25 + 0.75 * lam);
	c *= mix(0.72, 1.0, smoothstep(0.0, 0.5, q.y));
	// içeride: saksı ve kedi (karanlık silüet)
	float s = max(yum(abs(q.x - 0.36) - 0.075 + 0.10 * (0.16 - q.y), p) * step(q.y, 0.16), 0.0);
	for (int i = 0; i < 5; i++) { float a = float(i) * 0.62 + 0.35; vec2 v = q - vec2(0.36, 0.17) - vec2(cos(a), sin(a)) * 0.13; v = vec2(v.x * cos(a) + v.y * sin(a), -v.x * sin(a) + v.y * cos(a)); s = max(s, yum(length(v * vec2(1.0, 2.6)) - 0.125, p)); }
	vec2 k = q - vec2(0.90, 0.0);
	s = max(s, yum(length((k - vec2(0.0, 0.13)) * vec2(1.35, 1.0)) - 0.165, p));
	s = max(s, yum(length(k - vec2(-0.03, 0.345)) - 0.082, p));
	for (int i = 0; i < 2; i++) { vec2 e = k - vec2(i == 0 ? -0.083 : 0.023, 0.405); s = max(s, yum(max(abs(e.x) + e.y * 0.42 - 0.032, -e.y - 0.03), p)); }
	c = mix(c, c * 0.10, s);
	// tül: iki yanda toplanmış, geniş yumuşak kıvrım
	float t = max(smoothstep(0.30, 0.20, q.x - 0.05 * sin(q.y * 2.2)), smoothstep(1.02, 1.12, q.x + 0.04 * sin(q.y * 2.0 + 1.0)));
	c = mix(c, vec3(0.80, 0.42, 0.155) * (0.72 + 0.28 * sin(q.x * 42.0 + 1.2 * sin(q.y * 1.7))), t * 0.80);
	// doğrama
	float cer = max(yum(abs(q.x - 0.65) - 0.030, p), yum(min(min(q.x, 1.30 - q.x), min(q.y, 1.50 - q.y)) - 0.040, p));
	c = mix(c, vec3(0.070, 0.036, 0.020), cer);
	ALBEDO = c;
}
"""


## Komodindeki su bardağı: ince cam, parlak ağız halkası, ışığı toplayan kalın dip, içinde su; odanın panoramasını yansıtır, telefon yanınca parlar.
## Ekran dokusu okunmaz (tonlanmış görüntü ikinci kez tonlanıp grileşiyordu): ön çarpımlı saydamlık. UV.x: 0 cam, 0,25 ağız, 0,4 dip, 1 su
const BARDAK := """shader_type spatial;
render_mode unshaded, blend_premul_alpha, cull_disabled, depth_draw_never;
uniform sampler2D yansi : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float yansi_guc = 1.0;
uniform vec3 telefon = vec3(0.0);
uniform vec3 telefon_yer;
varying vec3 dn;
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 pano(vec3 r, float lod) { return textureLod(yansi, vec2(atan(r.x, -r.z) * 0.15915494 + 0.5, acos(clamp(r.y, -1.0, 1.0)) * 0.31830989), lod).rgb * yansi_guc; }
void fragment() {
	float su = step(0.7, UV.x);
	float agiz = step(0.18, UV.x) * step(UV.x, 0.32);
	float dip = step(0.34, UV.x) * step(UV.x, 0.5);
	float on = FRONT_FACING ? 1.0 : 0.0;
	vec3 n0 = FRONT_FACING ? NORMAL : -NORMAL;
	float nv = clamp(dot(n0, VIEW), 0.12, 1.0);      // kenar dokusunda bakış açısı üçgenin dışına taşıyor: ışıltı nokta nokta kırılıyordu
	float f = 0.04 + 0.40 * pow(1.0 - nv, 5.0);
	vec3 r = normalize((INV_VIEW_MATRIX * vec4(reflect(-VIEW, n0), 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(n0, 0.0)).xyz);
	vec3 s = min(pano(r, 1.2), vec3(0.9)) * f;
	vec3 l = normalize(telefon_yer - dn);
	vec3 hv = normalize(l + v);
	// yan yüzde telefonun dikey, dar parıltısı: camın yuvarlaklığı oradan okunur
	float yat = max(dot(normalize(vec3(n.x, 0.0001, n.z)), normalize(vec3(hv.x, 0.0, hv.z))), 0.0);
	float serit = (pow(yat, 420.0) * 0.75 + pow(yat, 60.0) * 0.10) * smoothstep(0.16, 0.55, UV.y) * smoothstep(0.98, 0.82, UV.y);
	s += telefon * (serit * 1.7 * on * (1.0 - su) + 0.26 * pow(1.0 - nv, 2.6));
	// suyun içinden geçen ışık ters döner: karşı yanın görüntüsü, kenarda koyu halka
	vec3 k = refract(-v, n, 0.75);
	vec3 ic = min(pano(normalize(vec3(-k.x, k.y, -k.z)), 4.0), vec3(0.6)) * 0.045 + telefon * 0.10 * max(dot(-n, l), 0.0);
	float koyu = mix(0.04 + 0.62 * pow(1.0 - nv, 2.6), 0.08 + 0.30 * pow(1.0 - nv, 1.8), su);
	vec3 c = s + ic * su * on;
	// ağız: kesintisiz ince parlak çizgi; dip: kalın camın topladığı ışık, telefonun karşısında hilal
	c += agiz * telefon * (0.40 + 1.5 * max(dot(n, l), 0.0) + 0.8 * max(dot(-n, l), 0.0));
	float hil = max(dot(normalize(vec3(-n.x, 0.0001, -n.z)), normalize(vec3(l.x, 0.0, l.z))), 0.0);
	c += dip * telefon * (0.26 + 0.95 * pow(hil, 7.0) + 0.55 * pow(yat, 90.0) + 0.30 * pow(1.0 - nv, 3.0)) * on;
	c += su * telefon * 0.55 * smoothstep(0.035, 0.0, abs(UV.y - 0.56)) * (0.35 + 0.65 * pow(1.0 - nv, 1.5)) * on;      // su yüzünün camda bıraktığı çizgi
	koyu = mix(koyu, 0.30, agiz);
	koyu = mix(koyu, 0.10 + 0.24 * pow(1.0 - nv, 1.8), dip);
	ALBEDO = c;
	ALPHA = FRONT_FACING ? koyu : koyu * 0.45;
}
"""

## Bardağın komodindeki teması: dibinde ince koyu halka, telefonun karşı yanında camın topladığı soluk ışık
const TEMAS := """shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, shadows_disabled;
uniform vec3 telefon = vec3(0.0);
uniform vec2 yon = vec2(0.0, -1.0);      // telefondan bardağa (oda düzlemi)
void fragment() {
	vec2 p = (UV - 0.5) * vec2(0.20, 0.20);
	float r = length(p);
	float g = smoothstep(0.043, 0.029, r) * 0.55 + 0.30 * smoothstep(0.070, 0.030, length(p - yon * 0.020));
	vec2 q = vec2(dot(p, yon), dot(p, vec2(-yon.y, yon.x)));
	float k = smoothstep(0.012, 0.0, abs(q.y) - 0.012 * (1.0 - smoothstep(0.03, 0.085, q.x))) * smoothstep(0.030, 0.040, q.x) * smoothstep(0.088, 0.045, q.x);
	ALPHA = clamp(g * smoothstep(0.099, 0.070, r), 0.0, 0.85);
	ALBEDO = telefon * k * 0.55;
}
"""


## Pencereden giren iki ışın (ay ve sokak lambası): havadaki ince toz ışığı görünür kılar. Her cam gözünün ışını dışbükey bir cisimdir; bakış
## ışınının içinde kaldığı uzunluk düzlem kesişimiyle bulunur (örnekleme yok, kum yok). Önündeki eşya derinlik dokusundan keser.
const HUZME := """shader_type spatial;
render_mode unshaded, blend_add, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform sampler2D derinlik : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 oda;                    // odanın dünya yeri
uniform vec3 kutu_a;
uniform vec3 kutu_b;
uniform vec3 ay_yon;                 // ışığın gittiği yön
uniform vec3 lamba_yer;              // oda yereli
uniform vec3 ay_renk = vec3(0.50, 0.68, 1.10);
uniform vec3 lamba_renk = vec3(0.42, 0.60, 0.95);
uniform float ay_guc = 0.30;
uniform float lamba_guc = 0.05;
uniform float zw = -1.90;            // cam düzlemi
varying vec3 dn;
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
float gur(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void kes(float a, float b, inout vec2 t) {      // a + b*t >= 0
	if (abs(b) < 1e-6) { if (a < 0.0) { t.y = t.x - 1.0; } return; }
	float q = -a / b;
	if (b > 0.0) { t.x = max(t.x, q); } else { t.y = min(t.y, q); }
}
// q.xy = p.xy - s*(p.z - zw)
vec2 ay_dilim(vec3 o, vec3 v, float tm, vec4 r) {
	vec2 s = ay_yon.xy / ay_yon.z;
	vec2 a = o.xy - s * (o.z - zw);
	vec2 b = v.xy - s * v.z;
	vec2 t = vec2(0.0, tm);
	kes(a.x - r.x, b.x, t); kes(r.z - a.x, -b.x, t); kes(a.y - r.y, b.y, t); kes(r.w - a.y, -b.y, t); kes(o.z - zw, v.z, t);
	return t;
}
vec2 lamba_dilim(vec3 o, vec3 v, float tm, vec4 r) {
	vec3 p = o - lamba_yer;
	vec4 e = (r - lamba_yer.xyxy) / (zw - lamba_yer.z);
	vec2 t = vec2(0.0, tm);
	kes(p.x - e.x * p.z, v.x - e.x * v.z, t); kes(e.z * p.z - p.x, e.z * v.z - v.x, t);
	kes(p.y - e.y * p.z, v.y - e.y * v.z, t); kes(e.w * p.z - p.y, e.w * v.z - v.y, t); kes(o.z - zw, v.z, t);
	return t;
}
// Işının arkasında dolap varsa sönsün: ince sis koyu ahşabı sütlü cam gibi gösteriyordu; duvarın ve kilimin önünde ışın kalır
float dolap(vec3 o, vec3 v, float tm) {
	vec3 a = o + v * tm;
	return 1.0 - 0.85 * smoothstep(0.80, 1.00, a.x) * (1.0 - smoothstep(-1.10, -0.70, a.z));
}
void fragment() {
	vec3 g = INV_VIEW_MATRIX[3].xyz;
	vec3 v = normalize(dn - g);
	vec4 d = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, texture(derinlik, SCREEN_UV).x) * 2.0 - 1.0, 1.0);
	float tm = length(d.xyz / d.w);
	vec3 u = max((kutu_a - g) / v, (kutu_b - g) / v);
	tm = min(tm, min(min(u.x, u.y), u.z));
	vec3 o = g - oda;
	float ay = 0.0;
	float lm = 0.0;
	// iki cam gözü (soldaki sabit, sağdaki açık kanadın boşluğu); beş iç içe dikdörtgen kenarı yumuşatır
	for (int i = 0; i < 2; i++) {
		vec4 r = i == 0 ? vec4(-0.135, 1.075, 0.265, 1.925) : vec4(0.335, 1.075, 0.735, 1.925);
		for (int k = 0; k < 5; k++) {
			vec4 q = r + vec4(1.0, 1.0, -1.0, -1.0) * (float(k) * 0.040 - 0.060);
			vec2 t = ay_dilim(o, v, tm, vec4(q.x, max(q.y, 1.19 + float(k) * 0.03), q.zw));      // altını denizlik keser
			float m = 0.5 * (t.x + t.y);
			vec3 p = o + v * m;
			ay += max(t.y - t.x, 0.0) * exp(-0.55 * length(p - vec3(0.3, 1.5, zw))) * smoothstep(0.02, 0.75, p.z - zw) * dolap(o, v, tm) * (0.72 + 0.56 * gur(p * 2.6 + vec3(TIME * 0.05, -TIME * 0.03, TIME * 0.02)));
			t = lamba_dilim(o, v, tm, q);
			m = 0.5 * (t.x + t.y);
			p = o + v * m;
			float u2 = length(p - lamba_yer) / length(vec3(0.3, 1.5, zw) - lamba_yer);
			lm += max(t.y - t.x, 0.0) / (u2 * u2) * (0.72 + 0.56 * gur(p * 2.6 + vec3(-TIME * 0.04, TIME * 0.03, 7.0)));
		}
	}
	// toz ışığı ileri saçar: ışığa doğru bakınca ışın belirginleşir
	float ca = dot(v, -normalize(ay_yon));
	vec3 c = ay_renk * (1.0 - exp(-ay / 5.0 * ay_guc * (0.22 + 1.25 * smoothstep(-0.1, 0.9, ca))));
	c += lamba_renk * (1.0 - exp(-lm / 5.0 * lamba_guc));
	ALBEDO = max(c + (h3(vec3(FRAGCOORD.xy, 1.0)) - 0.5) / 512.0, vec3(0.0));      // koyu geçişte bant kalmasın
}
"""


## Odanın renk tablosu (sRGB, 32³): en koyu uç siyaha ezilmez, ay mavisine yaslanır; parlak ve sıcak yer (sodyum lekesi) somona kaymaz,
## dar turuncuda kalır. Orta tonlar ve soğuk renkler olduğu gibi geçer.
## Garajla ortak göz (garaj_model.gd EGRI): iki oda art arda oynanır; koyu uç aynı eğriyle derinleşir, açık uç aynı eğriyle açılır.
const EGRI := [0.0, 0.0, 0.02, 0.012, 0.05, 0.032, 0.10, 0.072, 0.15, 0.118, 0.20, 0.168, 0.25, 0.220, 0.30, 0.275, 0.35, 0.334, 0.40, 0.392, 0.45, 0.449, 0.50, 0.512, 0.60, 0.630, 0.70, 0.738, 0.80, 0.844, 0.90, 0.945, 1.0, 1.0]
static func _eg(x: float) -> float:
	for i in range(2, EGRI.size(), 2):
		if x <= EGRI[i]:
			return lerpf(EGRI[i - 1], EGRI[i + 1], (x - EGRI[i - 2]) / (EGRI[i] - EGRI[i - 2]))
	return 1.0


static func _ton() -> ImageTexture3D:
	var n := 32
	var MOR := float(OS.get_environment("YMOR")) if OS.has_environment("YMOR") else 0.45
	var SOGUK := float(OS.get_environment("YSOGUK")) if OS.has_environment("YSOGUK") else 0.16
	var TUR := float(OS.get_environment("YTUR")) if OS.has_environment("YTUR") else 0.07
	var ML := float(OS.get_environment("YML")) if OS.has_environment("YML") else 0.25      # sıcak izin yarı gölgesi de solgun sarı: tam soğutunca lekenin çevresinde mavi hâle kalıyordu
	var EG := float(OS.get_environment("YEGRI")) if OS.has_environment("YEGRI") else 1.0
	var k: Array[Image] = []
	for bi in n:
		var im := Image.create(n, n, false, Image.FORMAT_RGB8)
		for gi in n:
			for ri in n:
				var c := Vector3(ri, gi, bi) / float(n - 1)
				# gece görüşü: gölgede renk söner, lacivert kalır (sodyumun ahşaptan sekmesi karanlığı kahverengiye boyuyordu); ışık alan yer renkli
				var mor := MOR * (1.0 - smoothstep(0.08, 0.40, maxf(c.x, maxf(c.y, c.z)))) * (1.0 - 0.45 * smoothstep(0.02, 0.12, c.x - c.z))
				c = c.lerp(Vector3(0.80, 0.99, 1.42) * c.dot(Vector3(0.2126, 0.7152, 0.0722)), mor)
				# ay ışığı boyayı ve kumaşı tek renge (kraliyet mavisi) boyuyordu: soğuk tonların doygunluğu kısılır
				var ys := c.dot(Vector3(0.2126, 0.7152, 0.0722))
				c = Vector3.ONE * ys + (c - Vector3.ONE * ys) * (1.0 - SOGUK * smoothstep(0.0, 0.16, c.z - c.x))
				var u := maxf(c.x, maxf(c.y, c.z))
				# yalnız turuncu (yeşil/kırmızı oranı yüksek): kilimin kırmızısı ay ışığında gündüz gibi doyuyordu
				var w := smoothstep(0.40, 0.70, u) * smoothstep(0.10, 0.34, c.x - c.z) * smoothstep(-0.02, 0.10, c.x - c.y) * smoothstep(0.38, 0.56, c.y / maxf(c.x, 0.001)) * (1.0 - smoothstep(0.70, 0.80, c.y / maxf(c.x, 0.001)))
				var y := c.dot(Vector3(0.2126, 0.7152, 0.0722))
				c = Vector3.ONE * y + (c - Vector3.ONE * y) * (1.0 + 0.10 * w)
				c.z *= 1.0 - 0.20 * w
				# AgX parlak turuncuyu hardal sarısına çeviriyordu (akşam güneşi gibi okunuyordu): sodyum yanık turuncuda kalır
				c.y *= 1.0 - TUR * w
				# ay ışığında göz kırmızıyı göremez (Purkinje): turuncu olmayan, orta parlaklıktaki kırmızı sönüp morumsu griye kayar
				var kz := smoothstep(0.06, 0.26, c.x - maxf(c.y, c.z)) * (1.0 - w) * (1.0 - smoothstep(0.55, 0.80, u)) * (1.0 - smoothstep(0.42, 0.62, c.y / maxf(c.x, 0.001)))
				c = c.lerp(Vector3(1.12, 0.94, 1.12) * c.dot(Vector3(0.30, 0.60, 0.10)), 0.36 * kz)
				# ayın vurduğu beyaz kâğıt beyazı değil, buz mavisi (AgX parlakta rengi yiyordu)
				# ayın vurduğu parke güneş vurmuş gibi saman sarısına kaçıyordu: açık, solgun sarı soğur
				var ml := smoothstep(0.72, 0.84, c.y / maxf(c.x, 0.001)) * smoothstep(0.0, 0.06, c.x - c.z) * smoothstep(0.18, 0.40, u) * (1.0 - smoothstep(0.60, 0.76, u))      # karşıdaki yanan pencere sıcak kalır
				c = c.lerp(Vector3(0.88, 1.0, 1.18) * c.dot(Vector3(0.2126, 0.7152, 0.0722)), 0.80 * ML * ml)
				var sg := smoothstep(0.24, 0.62, u) * smoothstep(-0.08, 0.03, c.z - c.x) * (1.0 - w)
				c *= Vector3.ONE.lerp(Vector3(0.84, 0.95, 1.05), sg)
				var a := Vector3(0.031, 0.043, 0.068) * (1.0 - smoothstep(0.0, 0.27, u))
				c = c.clamp(Vector3.ZERO, Vector3.ONE)
				c = c.lerp(Vector3(_eg(c.x), _eg(c.y), _eg(c.z)), EG)
				c = c * (Vector3.ONE - a) + a
				im.set_pixel(ri, gi, Color(c.x, c.y, c.z))
		k.append(im)
	var t := ImageTexture3D.new()
	t.create(Image.FORMAT_RGB8, n, n, n, false, k)
	return t


## Odanın kendi ton ayarı: oyunun genel renk düzeltmesi gece ışığını siyaha eziyor, çerçeveyi patlatıyordu
static func _ortam(b: Bedroom) -> void:
	var l := b.get_parent().find_children("*", "WorldEnvironment", true, false)
	if l.is_empty():
		return
	var we := l[0] as WorldEnvironment
	var eski := we.environment
	var e := eski.duplicate() as Environment
	e.set_meta("kendi_tonu", true)      # Look dokunmaz
	# AgX doygunluğu yiyor (sodyum somon rengine, gece mavisi griye kayıyordu): odanın kendi ayarı biraz geri verir
	e.adjustment_enabled = true
	e.adjustment_brightness = 1.0
	e.adjustment_contrast = float(OS.get_environment("YKON")) if OS.has_environment("YKON") else 1.0
	e.adjustment_saturation = float(OS.get_environment("YDOY")) if OS.has_environment("YDOY") else 1.05
	e.adjustment_color_correction = _ton()
	e.tonemap_mode = Environment.TONE_MAPPER_AGX
	e.tonemap_exposure = float(OS.get_environment("YPOZ")) if OS.has_environment("YPOZ") else 1.35
	e.tonemap_white = 8.0
	e.ambient_light_color = Color("3a4a6a")
	e.ambient_light_energy = 0.25
	e.fog_enabled = false
	e.background_mode = Environment.BG_COLOR      # pencerede kentin aydınlattığı bulutlu gece göğü (siyah boşluk değil)
	e.background_color = Color(0.03, 0.045, 0.09)
	e.glow_intensity = 0.35
	e.glow_bloom = 0.0
	e.glow_hdr_threshold = 1.0
	we.environment = e
	b.tree_exiting.connect(func():
		if is_instance_valid(we):
			we.environment = eski
			Look.refresh(we))


static func terlik() -> Node3D:
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = MM.ag("yatak", "terlik")
	var m := MM.malzeme("yatak", "terlik")
	preload("res://scripts/npc/kisi_isik.gd").uygula(m, 0.9)
	mi.material_override = m
	n.add_child(mi)
	return n


## Gözün karanlığa alışma payı (dolgu) her yüze eşit gelince eşya düz lekeye dönüyordu: pencereye bakan yüz açılır, sırtı koyulaşır; pencereye yakın
## kenarda ince soğuk çizgi (başucu direği, dolap, perde kıvrımı, şemsiye). Yaprağın arkasından gök geçer; tavandaki biçimsiz ay lekesi söner.
static var _yon: Shader
static var _yon_g: Shader      # duvar ve kumaş: telefonun gölgesini almaz (saatle komodinin gölgesi başlığın yanında köşeli, çarşafta kahverengi, kaynağı belirsiz bir leke bırakıyordu)
static func _yonlu(m: ShaderMaterial, pen: Vector3, yonlu: float, kenar: float, tavan := 0.0, kumas := 0.0, dolap := 0.0, temas := 0.0) -> void:
	if _yon == null:
		_yon = Shader.new()
		var k := m.shader.code
		k = k.replace("uniform float diz = 3.0;", "uniform vec3 pen;\nuniform float yonlu = 0.0;\nuniform float kenar = 0.0;\nuniform float tavan = 0.0;\nuniform float kumas = 0.0;\nuniform float dolap = 0.0;\nuniform float temas = 0.0;\nuniform float diz = 3.0;")
		k = k.replace("void vertex() {", "float yh(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }\nfloat yg(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(yh(i), yh(i + vec2(1, 0)), f.x), mix(yh(i + vec2(0, 1)), yh(i + vec2(1, 1)), f.x), f.y); }\nvoid vertex() {")
		# keten dokusu: iki yönde ince iplik; göze 1 m'den yakında görünür, uzakta söner (çarşaf telefon karesinde pürüzsüz, plastik gibi duruyordu)
		k = k.replace("	vec3 a = dog(a0);", """	if (kumas > 0.0) {
		vec3 ng = abs((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
		vec2 ip = (ng.y > 0.55 ? dn.xz : vec2(dn.x + dn.z, dn.y)) * 330.0;
		float ey = 1.0 - smoothstep(0.22, 0.60, max(length(dFdx(ip)), length(dFdy(ip))));
		float dk = (yg(ip * vec2(1.0, 0.42)) + yg(ip * vec2(0.42, 1.0) + 17.0)) - 1.0;
		vec2 iq = ip * 0.36;
		float ez = 1.0 - smoothstep(0.30, 0.80, max(length(dFdx(iq)), length(dFdy(iq))));
		float dz = (yg(iq * vec2(1.0, 0.30)) + yg(iq * vec2(0.30, 1.0) + 41.0)) - 1.0;
		// yarım metreden yakında bir buçuk milimetrelik bez ayağı ve uzun iplikler; iri atkı orada bulut gibi duruyordu
		vec2 ir = ip * 1.9;
		float fr = max(length(dFdx(ir)), length(dFdy(ir)));
		float er = 1.0 - smoothstep(0.26, 0.52, fr);
		float dr = sin(6.2832 * ir.x) * sin(6.2832 * ir.y) * 0.45 + (yg(vec2(ir.x, ir.y * 0.035)) + yg(vec2(ir.x * 0.035, ir.y) + 9.0) - 1.0);
		a0 *= 1.0 + kumas * (er * dr * 0.12 + (1.0 - er) * (ey * dk * 0.07 + ez * smoothstep(0.14, 0.26, min(length(dFdx(iq)), length(dFdy(iq)))) * dz * 0.10));
	}
	vec3 a = dog(a0);""")
		k = k.replace("	is_l = a * (1.0 - o.b) * (L + dolgu * o.r)", """	vec3 nd = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 pd = pen - dn;
	float pu = length(pd);
	pd /= max(pu, 0.05);
	float pn = dot(nd, pd);
	float sk = clamp((L.b - L.r) / max(L.b, 1e-4) * 1.6, 0.0, 1.0);
	L *= 1.0 - tavan * 0.42 * sk * smoothstep(0.75, 0.95, -nd.y);
	vec3 od = dn - (kutu_a + kutu_b) * 0.5;
	float yer = dn.y - kutu_a.y;
	// oda köşelerine doğru söner (duvar baştan başa eşit açık mavi, eşya üstüne yapıştırılmış gibi duruyordu); lambanın sıcak izi sönmez
	vec3 yk_ = (kutu_b - kutu_a) * 0.5 - abs(od);
	float ks = 0.42 * (1.0 - smoothstep(0.0, 1.05, max(yk_.x, yk_.z)));
	ks = max(ks, 0.30 * (1.0 - smoothstep(0.0, 0.55, max(min(yk_.x, yk_.z), kutu_b.y - dn.y))));
	ks = max(ks, 0.26 * tavan * (1.0 - smoothstep(0.05, 0.85, yer)));
	ks += 0.30 * smoothstep(1.7, 3.3, pu) * (1.0 - ks);
	float so = 1.0 - ks * mix(0.25, 1.0, sk);
	L *= so;
	// dolabın pencereye bakan yanı ön yüzünden çok parlaktı: iki ayrı mobilya gibi duruyordu
	L *= mix(vec3(1.0), vec3(1.0, 0.76, 0.72), dolap * smoothstep(-0.55, -0.90, nd.x) * smoothstep(0.90, 0.94, od.x));
	L *= 1.0 - dolap * 0.72 * smoothstep(-0.55, -0.90, nd.x) * smoothstep(0.90, 0.94, od.x) * (1.0 - 0.45 * smoothstep(1.2, 1.9, yer));
	L += dolap * vec3(0.0150, 0.0165, 0.0225) * (0.35 + 1.5 * pow(clamp(dot(nd, normalize(vec3(-0.75, 0.25, 0.60))), 0.0, 1.0), 2.0)) * mix(0.55, 1.35, smoothstep(0.2, 1.9, yer)) * smoothstep(0.15, 0.6, nd.z) * smoothstep(0.90, 0.94, od.x) * smoothstep(-0.9, -1.1, od.z) * o.r;      // ön yüz: odanın geri kalanından dönen soluk ışık (kapaklar simsiyah kalıyordu)
	float kmd = dolap * smoothstep(-0.638, -0.650, od.x) * smoothstep(-0.70, -0.68, od.x) * smoothstep(-1.10, -1.20, od.z) * smoothstep(0.505, 0.490, yer);
	L = mix(L, vec3(0.50, 0.90, 1.70) * dot(L, vec3(0.2126, 0.7152, 0.0722)) * 0.62, kmd);
	a = mix(a, vec3(dot(a, vec3(0.2126, 0.7152, 0.0722))) * vec3(1.10, 1.0, 0.95), 0.55 * kmd);
	// parkeye düşen soğuk dil sıcak kahveye dönüyordu: duvardaki devamıyla aynı renkte kalır
	a = mix(a, vec3(dot(a, vec3(0.2126, 0.7152, 0.0722))) * vec3(0.96, 1.02, 1.12), 0.62 * temas * 2.2 * sk * smoothstep(0.012, 0.06, L.b));
	// sodyum ahşapta turuncuya, gölgesi koyu kırmızıya kaçıyordu: ışığın doygunluğu düşer, malzeme aynı kalır
	float ilk = clamp((L.r - L.b) / max(L.r, 1e-4), 0.0, 1.0);
	L = mix(L, dot(L, vec3(0.2126, 0.7152, 0.0722)) * vec3(1.42, 0.96, 0.66), dolap * 0.55 * ilk);
	// kapı duvarı pencereden uzağa ve yere doğru söner (afişle duvar baştan başa eşit parlaktı)
	float sag = smoothstep(1.25, 1.70, od.z) * smoothstep(0.75, -1.80, od.x);
	float kis = 1.0 - sag * (0.34 + 0.16 * smoothstep(1.30, 0.30, yer));
	L *= kis * mix(1.0, o.r, temas);
	// kumaş: telefonun gölgesinde yalnız saatin kırmızısı kalınca çarşafta kahverengi leke, sodyum vuran perdede patlamış pembe şerit görünüyordu
	float kz = kumas * smoothstep(0.95, 0.70, dn.y) * smoothstep(-0.72, -0.82, dn.x - kutu_o.x + 0.20);
	L = mix(L, vec3(0.72, 0.96, 1.30) * dot(L, vec3(0.15, 0.55, 0.30)) + vec3(0.004, 0.006, 0.010), kz * max(smoothstep(0.10, 0.03, L.r), smoothstep(-0.95, -1.15, od.z)));      // yalnız saatin sönük kızılı; yorgana vuran sokak lambası sıcak kalır
	L *= 1.0 - 0.62 * kumas * smoothstep(0.90, 0.96, od.x) * smoothstep(1.0, 1.1, yer) * smoothstep(-0.5, -1.0, od.z);      // dolaptaki takımın yan yüzü pencereye bitişik: kolu tek başına parlıyordu
	L = mix(L, min(L, vec3(0.030, 0.032, 0.044)), kumas * step(od.x, 0.0) * smoothstep(-1.48, -1.56, od.z) * smoothstep(0.55, 0.65, yer) * step(-0.80, od.x));
	// şiltenin yan yüzü yatağın kenarına doğru koyulaşır; parlak çarşafla karanlık tahta arasındaki basamaklı kenar göze batıyordu
	L *= 1.0 - 0.45 * kumas * smoothstep(0.45, 0.85, nd.x) * smoothstep(0.62, 0.50, yer) * smoothstep(-0.55, -0.70, od.x);
	float lm = max(L.r, max(L.g, L.b));
	L *= mix(1.0, 1.0 / (1.0 + max(lm - mix(0.40, 1.10, smoothstep(0.95, 0.80, yer)), 0.0) * mix(1.3, 0.45, smoothstep(0.95, 0.80, yer))), kumas);      // yalnız en parlak kıvrım yumuşar: lambanın dili yorganda parlak kalır
	float yo = mix(1.0, 0.42 + 1.30 * smoothstep(-0.55, 1.0, pn), yonlu);
	float per = kumas * smoothstep(-1.48, -1.56, od.z) * smoothstep(0.90, 1.0, yer);      // perde
	float ke = kenar * (1.0 - per) * pow(1.0 - clamp(dot(nd, v), 0.0, 1.0), 3.0) * smoothstep(-0.15, 0.60, pn) * o.r / (0.55 + 0.30 * pu * pu);
	float yap = kenar * smoothstep(1.12, 1.45, a.g / max(a.r, 1e-3)) * smoothstep(1.05, 1.4, a.g / max(a.b, 1e-3)) * smoothstep(0.15, 0.75, -pn) * smoothstep(0.75, 0.40, pu);
	ke *= 1.0 - 0.90 * dolap * smoothstep(0.90, 0.94, od.x);
	L += yap * vec3(0.10, 0.16, 0.16);
	// sodyum tek renk ışıktır: altında boya kendi rengini yitirir, yalnız açıklığı kalır (yorganın mavi çizgisi griye, dolap kızıla kaçıyordu)
	a = mix(a, vec3(dot(a, vec3(0.2126, 0.7152, 0.0722))) * vec3(1.18, 0.98, 0.84), dolap * 0.42 * smoothstep(0.20, 0.03, max(L.r, max(L.g, L.b))));      // gece gözü: dolabın gölgedeki yüzü koyu kırmızı değil, koyu ceviz
	float sod = clamp((L.r - L.b) / max(L.r, 1e-4), 0.0, 1.0);
	vec3 ae = mix(a, vec3(dot(a, vec3(0.42, 0.46, 0.12))), (0.62 - 0.50 * dolap) * sod * sod);
	// kenar çizgisi boyayla çarpılmaz: koyu ahşapta mavisi yutulup dolabın yanını, masayı, sandalyeyi sarıya boyuyordu
	is_l = (1.0 - o.b) * (ae * L * mix(vec3(1.0), vec3(1.14, 0.90, 0.50), kumas * sod) + ke * vec3(0.033, 0.050, 0.091) + a * dolgu * mix(o.r, 1.0, 0.55 * per) * yo * mix(1.0, kis, 0.75) * so)""")
		# telefonun ışığı kumaşta yumuşak döner: kırışığın ters yüzü saatin kızılıyla kalıp çarşafta leke gibi okunuyordu
		k = k.replace("float nl = max(dot(NORMAL, LIGHT), 0.0);", "float sar = 0.06 + 0.52 * kumas;\n	float nl = max((dot(NORMAL, LIGHT) + sar) / (1.0 + sar), 0.0) * (1.0 - 0.38 * kumas * smoothstep(0.22, 0.50, dot(al_l, vec3(0.333)))) * (1.0 - 0.36 * step(0.5, tavan)) * mix(1.0, 0.42, kumas * smoothstep(0.42, 1.05, length(lamba - dn)));      // telefondan uzaklaşan çarşaf karanlığa döner")
		_yon.code = k
		_yon_g = Shader.new()
		_yon_g.code = k.replace("render_mode ", "render_mode shadows_disabled, ")
	m.shader = _yon_g if tavan > 0.0 or kumas > 0.0 else _yon
	m.set_shader_parameter("pen", pen)
	m.set_shader_parameter("yonlu", yonlu)
	m.set_shader_parameter("kenar", kenar)
	m.set_shader_parameter("tavan", tavan)
	m.set_shader_parameter("kumas", kumas)
	m.set_shader_parameter("dolap", dolap)
	m.set_shader_parameter("temas", temas)


static func giydir(b: Bedroom) -> void:
	for n in b.find_children("*", "", true, false):
		if n is MeshInstance3D or n is Label3D or n is CPUParticles3D:
			(n as Node3D).visible = false
	_ortam(b)
	var isik := float(OS.get_environment("YISIK")) if OS.has_environment("YISIK") else 12.0
	var dolgu := float(OS.get_environment("YDOLGU")) if OS.has_environment("YDOLGU") else 0.55
	var o := b.global_position
	var sec := {"isik_guc": isik, "dolgu": Vector3(0.052, 0.070, 0.122) * dolgu, "yansi": load(MM.KOK + "yatak/yansima.exr") if ResourceLoader.exists(MM.KOK + "yatak/yansima.exr") else null, "yansi_guc": isik,
		"kutu_a": o + Vector3(-Bedroom.W / 2, 0, -Bedroom.D / 2), "kutu_b": o + Vector3(Bedroom.W / 2, Bedroom.H, Bedroom.D / 2), "kutu_o": o + Vector3(0.2, 1.3, 0.1),
		# Odanın tek gölgeli lambası telefon: saat, kitap ve bardak duvara, yatağa gölge düşürür (mekan_model.gd gölgeli lambayı doğru toplasın diye yeri verilir)
		"lamba": o + TELEFON_ISIK}
	for ad: String in ["zemin", "oda", "mob", "ortu", "esya"]:
		var mi := MeshInstance3D.new()
		mi.name = "Y_" + ad
		mi.mesh = MM.ag("yatak", ad)
		# Mat boya ve kumaş panoramayı ancak belli belirsiz taşır: duvarda kaynağı görünmeyen parıltı, ceketin eteğinde beyaz pus kalıyordu
		var sk := sec.duplicate()
		sk["yansi_guc"] = isik * float({"oda": 0.30, "ortu": 0.35, "mob": 0.26, "zemin": 0.10}.get(ad, 0.9))
		# Koyu parke ve ahşap gölgede zifiri kalıyor, açık duvar aynı dolguyla düzleşiyordu: dolgu yüzeye göre
		sk["dolgu"] = (sec.dolgu as Vector3) * float({"oda": 0.8, "zemin": 2.6, "mob": 2.7, "ortu": 1.9}.get(ad, 1.25))
		var im := MM.ic_malzeme("yatak", ad, sk)
		_yonlu(im, o + Vector3(0.30, 1.50, -1.72), float({"oda": 0.35, "zemin": 0.0, "mob": 0.55}.get(ad, 1.0)), float({"oda": 0.0, "zemin": 0.0, "mob": 1.0, "ortu": 1.0}.get(ad, 1.2)) * (float(OS.get_environment("YKENAR")) if OS.has_environment("YKENAR") else 1.0), 1.0 if ad == "oda" else 0.0, 1.0 if ad == "ortu" else 0.0, 1.0 if ad == "mob" else 0.0, 0.45 if ad == "zemin" else 0.0)
		mi.material_override = im
		mi.layers = ODA_KATMAN
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if ad == "esya" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
	var ism := MM.ag("yatak", "isikli")
	if ism:
		var mi := MeshInstance3D.new()
		mi.name = "Y_isikli"
		mi.mesh = ism
		for i in ism.get_surface_count():      # saat rakamı doygun kırmızı kalsın: AgX parlak kırmızıyı pembeye çeviriyordu
			var km := StandardMaterial3D.new()
			km.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			km.albedo_color = Color(0.80, 0.045, 0.026) if ism.surface_get_material(i).resource_name.begins_with("KIRMIZI") else Color(0.55, 0.68, 0.95)
			mi.set_surface_override_material(i, km)
		mi.layers = ODA_KATMAN
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
	for l in b.find_children("*", "OmniLight3D", true, false):
		if l != b.phone_light:
			(l as OmniLight3D).light_cull_mask = 0xFFFFFFFF ^ ODA_KATMAN
	# Telefon ışığı: ekranın soğuk beyazı. Gücü bedroom.gd her karede yazar (0,12 / 0,15 / 0,45); burada rengin çarpanı ve sönümü
	# ayarlanır: çalarken komodinin üstü, arkadaki duvar, saat, bardak, başlık ve yastığın yanı ışır, 1,35 m'de biter.
	var tg := float(OS.get_environment("YTEL")) if OS.has_environment("YTEL") else 0.80
	b.phone_light.light_color = Color(0.44 * tg, 0.67 * tg, 0.94 * tg)
	b.phone_light.omni_range = 1.35
	b.phone_light.omni_attenuation = 2.3
	b.phone_light.light_specular = 0.22      # tahtadaki parıltı ekrandan parlak görünüyordu
	b.phone_light.position = TELEFON_ISIK
	b.phone_light.shadow_enabled = true
	# Komodinin tablası ve yatak yalnız gölge verir: başlığın çubukları duvarda tel gibi ışık çizgileri bırakıyordu
	for g: Array in [[Vector3(0.44, 0.02, 0.39), Vector3(-0.45, 0.480, -1.50)], [Vector3(1.04, 0.30, 1.98), Vector3(-1.32, 0.30, -0.72)]]:
		var gv := MeshInstance3D.new()
		gv.name = "Y_golge"
		var gb := BoxMesh.new()
		gb.size = g[0]
		gv.mesh = gb
		gv.position = g[1]
		gv.layers = ODA_KATMAN
		gv.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		b.add_child(gv)
	b.phone_light.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
	b.phone_light.shadow_bias = 0.02
	b.phone_light.shadow_normal_bias = 0.6
	b.phone_light.shadow_blur = 3.0
	b.phone_light.shadow_opacity = 0.40      # ekran küçük bir yüzey: gölgesi yarı saydam, zifiri değil
	# Telefon: gövde model, ekran gelen arama. PHONE komodinin 5 cm üstünde kalıyordu; görüntü tahtaya oturur (sabit ve oyun aynı)
	var t := MeshInstance3D.new()
	t.mesh = MM.ag("yatak", "telefon")
	t.material_override = MM.malzeme("yatak", "telefon")
	# Üst ucu yanındaki kitabın sırtına yaslanır, ekran yastıktaki göze döner (dümdüz yatınca arayanın adı okunmuyordu); telefonun yeri aynı
	var yon := Basis(Vector3.UP, deg_to_rad(-85.5))
	var yat := yon * Basis(Vector3.RIGHT, deg_to_rad(12.4))
	t.transform = Transform3D(yat, Vector3(0, 0.5002 - Bedroom.PHONE.y, 0) + yon * Vector3(0, 0, 0.076) + yat * Vector3(0, 0.0046, -0.076))
	b.phone.add_child(t)
	var ek := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.0690, 0.1440)
	ek.mesh = q
	ek.transform = t.transform * Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, 0.0052, 0))
	var em := StandardMaterial3D.new()
	em.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	em.albedo_texture = load(MM.KOK + "yatak/arama.png")
	em.albedo_color = Color(2.15, 2.40, 2.65)
	em.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	ek.material_override = em
	b.phone.add_child(ek)
	# Su bardağı
	var bm := MM.ag("yatak", "bardak")
	if bm:
		var mi := MeshInstance3D.new()
		mi.name = "Y_bardak"
		mi.mesh = bm
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = BARDAK
		m.set_shader_parameter("yansi", sec.yansi)
		m.set_shader_parameter("yansi_guc", isik)
		var tl := Vector3(0.34, 0.52, 0.66)
		m.set_shader_parameter("telefon", tl)
		m.set_shader_parameter("telefon_yer", o + b.phone_light.position)
		mi.material_override = m
		mi.layers = ODA_KATMAN
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(mi)
		m.render_priority = 2
		var by := Vector3(-0.318, 0.5010, -1.588)
		var tq := MeshInstance3D.new()
		tq.name = "Y_bardak_temas"
		var tp := PlaneMesh.new()
		tp.size = Vector2(0.20, 0.20)
		tq.mesh = tp
		var tm := ShaderMaterial.new()
		tm.shader = Shader.new()
		tm.shader.code = TEMAS
		tm.render_priority = 1
		tm.set_shader_parameter("telefon", tl)
		var ty := Vector2(by.x - TELEFON_ISIK.x, by.z - TELEFON_ISIK.z).normalized()
		tm.set_shader_parameter("yon", ty)
		tq.material_override = tm
		tq.position = by
		tq.layers = ODA_KATMAN
		tq.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.add_child(tq)
	# Belgenin yazısı (çevrilen metin): düz mürekkep; kontursuz, kesiksiz kenar, kâğıdın üstünde
	var y := Props.label(b, b.tr("UI_BED_CERT"), Vector3(Bedroom.W / 2 - 0.0075, 1.555, 0.35), 38, Color(0.015, 0.017, 0.03, 0.88), Vector3(0, -90, 0), 0.36)
	y.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	y.outline_size = 0
	y.visible = false
	# Başlık, ad ve ay ayrı boyda dizilir: tek boy kalın yazı geçici metin gibi duruyordu. Yazı tipinin kopyası küçük kademe (mipmap) üretir:
	# uzaktan harfler kırık çizgiye dönmez
	var sat := y.text.split("\n")
	for i in sat.size():
		var yf := (load("res://assets/fonts/title.ttf" if i == 0 else "res://assets/fonts/ui_bold.ttf") as FontFile).duplicate() as FontFile
		yf.generate_mipmaps = true
		var yl := y.duplicate() as Label3D
		yl.name = "Y_belge_yazi%d" % i
		yl.text = sat[i].trim_prefix("(").trim_suffix(")")
		yl.font = yf
		yl.font_size = 96
		yl.pixel_size = [0.00033, 0.00034, 0.00025][mini(i, 2)]
		yl.pixel_size *= minf(1.0, 0.35 / maxf(yf.get_string_size(yl.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 96).x * yl.pixel_size, 0.001))
		yl.modulate = Color(0.10, 0.11, 0.16)
		yl.transform = y.transform * Transform3D(Basis(), Vector3(0, [0.030, -0.012, -0.044][mini(i, 2)], 0))
		yl.layers = ODA_KATMAN
		yl.visible = true
		b.add_child(yl)
	# Işınlar
	var hz := MeshInstance3D.new()
	hz.name = "Y_huzme"
	var hb := BoxMesh.new()
	hb.size = Vector3(Bedroom.W, Bedroom.H, Bedroom.D + 0.2)
	hz.mesh = hb
	hz.position = Vector3(0.0, Bedroom.H / 2.0, -0.1)
	var hm := ShaderMaterial.new()
	hm.shader = Shader.new()
	hm.shader.code = HUZME
	hm.render_priority = 20
	hm.set_shader_parameter("oda", o)
	hm.set_shader_parameter("kutu_a", o + Vector3(-Bedroom.W / 2, 0.0, -Bedroom.D / 2 - 0.2))
	hm.set_shader_parameter("kutu_b", o + Vector3(Bedroom.W / 2, Bedroom.H, Bedroom.D / 2))
	hm.set_shader_parameter("ay_yon", Vector3(-0.42, -1.0, 1.45).normalized())
	hm.set_shader_parameter("lamba_yer", DIREK)      # havada görünen ışın yatağa inen
	if OS.has_environment("YHUZME"):
		var hv := OS.get_environment("YHUZME").split_floats("/")
		hm.set_shader_parameter("ay_guc", hv[0])
		hm.set_shader_parameter("lamba_guc", hv[1])
	hz.material_override = hm
	hz.layers = ODA_KATMAN
	hz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(hz)
	# Cam: yağmur damlaları
	var c := MeshInstance3D.new()
	c.mesh = MM.ag("yatak", "camlar")
	var cm := ShaderMaterial.new()
	cm.shader = Shader.new()
	cm.shader.code = CAM
	c.material_override = cm
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(c)
	# Dışarısı: Hikmet'in sokağı (bizim cephe karşı yakada, z 17,5 → -2,0)
	var dis := Node3D.new()
	dis.position = Vector3(-1.3, SOKAK_Y, -19.5)      # tamirhane pencerenin tam karşısında; bir buçuk metre sola: ışığı yanan pencere odanın içinden görünsün
	b.add_child(dis)
	var s := SM.kur(dis, {"x": 26.0, "z": 16.4, "kepenk": true, "ek_lamba": [LAMBA - dis.position]})
	_gece(s)
	var gk := MeshInstance3D.new()
	gk.name = "Y_gok"
	var gq := SphereMesh.new()      # kubbe: yastıktan pencereye çapraz bakınca düz levhanın dışına düşülüyordu
	gq.radius = 160.0
	gq.height = 320.0
	gq.radial_segments = 48
	gq.rings = 24
	gk.mesh = gq
	var gm := ShaderMaterial.new()
	gm.shader = Shader.new()
	var yb := (OS.get_environment("YBULUT") if OS.has_environment("YBULUT") else "1.35/1.15").split("/")
	gm.shader.code = GOK.replace("YBX", yb[0]).replace("YBY", yb[1])
	gk.material_override = gm
	gk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gk.position = Vector3(0, SOKAK_Y, 0)
	b.add_child(gk)
	SM.yagmur(dis, s, Vector3(0, 9.0, 13.0), Vector3(9, 0.8, 4.2), 700)
	# Damla teli bir pikselden ince kalıp kesik kesik noktalara dönüyordu: bu örnekte daha geniş, daha soluk
	for ry: CPUParticles3D in dis.find_children("Yagmur", "CPUParticles3D", true, false):
		var rq := ry.mesh.duplicate() as QuadMesh
		rq.size = Vector2(0.026, 0.30)
		var rm := (ry.mesh as QuadMesh).material.duplicate() as ShaderMaterial
		rm.shader = rm.shader.duplicate() as Shader
		rm.shader.code = rm.shader.code.replace("ALPHA = k *", "ALPHA = 0.34 * k *")
		rq.material = rm
		ry.mesh = rq
	var kp := MeshInstance3D.new()
	kp.name = "Y_karsi"
	var kq := QuadMesh.new()
	kq.size = Vector2(1.14, 1.35)
	kp.mesh = kq
	var kma := ShaderMaterial.new()
	kma.shader = Shader.new()
	kma.shader.code = KARSI
	kp.material_override = kma
	kp.position = Vector3(1.476, 0.262, -16.02)
	kp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.add_child(kp)


## Pencereden görünen sokak saat 03.00'te: gölgelendirici, ağ ve lamba yerleri ortak (sokak_model.gd değişmez); yalnız bu odanın örneğinde
## cephe ve kaldırımın pişmiş ışığı kısılır, sokak lambaları sodyum sarısına döner ve zayıflar.
static func _gece(s: Node3D) -> void:
	var g := float(OS.get_environment("YSOKAK")) if OS.has_environment("YSOKAK") else 0.60
	var bak := {}
	for mi: MeshInstance3D in s.find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if m == null or bak.has(m):
			continue
		bak[m] = true
		var e = m.get_shader_parameter("isik_guc")
		m.set_shader_parameter("isik_guc", (float(e) if e != null else 2.2) * g)
		m.set_shader_parameter("gok", Color(0.016, 0.022, 0.044))
		m.set_shader_parameter("pus", Color(0.030, 0.034, 0.052))
	# Kaldırımdaki ağacın tacı cephe duvarını geçip odanın içine yaprak sarkıtıyordu: bu örnekte biraz küçülür ve yola doğru çekilir
	var parca := s.find_children("*", "MeshInstance3D", true, false)
	for ag: MeshInstance3D in parca.filter(func(n: Node) -> bool: return n.get_meta("parca", "") == "agac"):
		var ab := ag.get_aabb()
		var c := ab.position + ab.size * Vector3(0.5, 0.0, 0.5)
		ag.transform = ag.transform * Transform3D(Basis.from_scale(Vector3.ONE * 0.8), c * 0.2 + Vector3(0, 0, -0.6))
	# Odaya vuran lambanın başı pencere hizasında: direği boyuna uzar (ortak model 5,07 m)
	for lb: MeshInstance3D in parca.filter(func(n: Node) -> bool: return n.get_meta("parca", "") == "lamba"):
		if absf(lb.position.x - (LAMBA.x - (s.get_parent() as Node3D).position.x)) < 0.05:
			lb.scale.y = (LAMBA.y - SOKAK_Y) / 5.07
	for l: OmniLight3D in s.find_children("*", "OmniLight3D", true, false):
		l.light_color = Color(1.0, 0.58, 0.20)
		l.light_energy *= 0.50
