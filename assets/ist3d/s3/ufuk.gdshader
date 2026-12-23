// UFUK (S3): veri sınırının ötesi — sırtlar, Adalar, solgun dağlar. Işık ve pus kendi içinde; motorun sisi kapalı.
// Köşe rengi rgb = örtü (sRGB), a = orman payı. Düz levha görünmesin: vadi gölgesi, tarla yaması ve koru lekesi noktada üretilir,
// piksel altına inen desen söner (titremez).
shader_type spatial;
render_mode unshaded, cull_disabled, fog_disabled, shadows_disabled;
#include "res://assets/ist3d/s3/ufuk_ortak.gdshaderinc"
varying vec3 yp;
varying vec3 nw;
varying vec3 dw;

void vertex() {
	yp = VERTEX;
	nw = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	dw = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
}

float vadi(vec2 p) { return gn(p) * 0.62 + (1.0 - abs(gn(p * 2.3 + 7.7) * 2.0 - 1.0)) * 0.38; }

void fragment() {
	float d = length(dw);
	vec2 q = yp.xz * desen;
	vec3 c = dog(COLOR.rgb);
	float orman = COLOR.a;
	float iz = length(fwidth(q));                                          // piksel başına metre
	vec3 n = normalize(nw);
	// yamaç kolları: sırttan bakana inen vadiler (teğet yönünde sık, ışınsal yönde uzun); adada küçük ölçek
	float ada = step(0.96, orman);
	float r = length(q), tg = atan(yp.x, -yp.z) * mix(yay * desen, r, ada);
	float a1 = 1.0 - smoothstep(40.0, 200.0, iz);
	float dag = step(22600.0, r / desen) * step(0.935, orman) * (1.0 - ada);                                   // Uludağ: dik perde, deseni (yön, yükseklik) düzleminde
	vec2 pv = vec2(tg / mix(mix(210.0, 62.0, ada), 105.0, dag) + gn(q / 380.0) * 1.3 * (1.0 - dag), mix(r / mix(700.0, 210.0, ada), yp.y / 260.0, dag));
	float gr = (vadi(pv + vec2(0.10, 0.0)) - vadi(pv - vec2(0.10, 0.0))) / 0.20;
	float ortu = 1.0 - yapili * step(orman, 0.02);
	vec3 yan = normalize(vec3(-yp.z, 0.0, yp.x));
	n = normalize(n - yan * gr * mix(mix(0.30, 0.26, ada), 0.75, dag) * (0.25 + 0.75 * a1) * ortu);
	// Uludağ: nisan sonunda 1700 m'nin üstü karlı (KAYNAK.md); kar oluklarda aşağı iner, sırtlar kaya kalır
	if (dag > 0.5) {
		float ust = yp.y + (vadi(vec2(tg / 74.0 + yp.y / 420.0, yp.y / 150.0)) - 0.5) * 300.0 + (vadi(pv) - 0.5) * 240.0;
		c = mix(c, vec3(0.52, 0.55, 0.60), smoothstep(470.0, 640.0, ust));
	}
	// tarla yamaları: yamaç boyunca yatık uzun parseller
	float acik = ortu * (1.0 - orman) * (1.0 - smoothstep(18.0, 70.0, iz));
	if (acik > 0.01) {
		vec2 h = vec2(tg / 74.0, r / 46.0 + yp.y * desen / 4.5);
		h.x += hs(vec2(floor(h.y), 3.0)) * 7.0 + 0.35 * gn(h * 0.7);
		vec2 i = floor(h), f = fract(h);
		float ra = hs(i), kenar = smoothstep(0.0, 0.14, min(f.x, 1.0 - f.x)) * smoothstep(0.0, 0.18, min(f.y, 1.0 - f.y));
		vec3 t = ra < 0.26 ? vec3(0.36, 0.27, 0.18) : ra < 0.52 ? vec3(0.40, 0.46, 0.20) : ra < 0.74 ? vec3(0.62, 0.54, 0.31) : ra < 0.88 ? vec3(0.50, 0.50, 0.28) : vec3(0.22, 0.29, 0.14);
		c = mix(c, mix(dog(vec3(0.27, 0.33, 0.18)), dog(t), kenar), acik * 0.85 * smoothstep(0.30, 0.55, gn(q / 420.0 + 3.0) + 0.12));
	}
	// koru lekesi: ağaç kümesi ölçeği
	float a2 = 1.0 - smoothstep(6.0, 26.0, iz);
	c *= 1.0 + (gn(q / 13.0) - 0.5) * 0.75 * a2 * (0.35 + 0.65 * orman) * (1.0 - dag) * ortu;
	c *= mix(0.86 + 0.28 * gn(q / 95.0 + 11.0), 1.0, max(dag, 1.0 - ortu));
	float sar = 0.14 + 0.24 * yapili;
	float nl = max(dot(n, normalize(gunes_yon)) * (1.0 - sar) + sar, 0.0);
	vec3 isikli = vec3(0.0);                                               // geceleyin üç pencereden biri
	if (yapili > 0.5 && orman > 0.004 && orman < 0.02) isikli = vec3(0.95, 0.46, 0.14) * gece * step(0.62, hs(floor(yp.xz / 2.6)));
	ALBEDO = puslu(isikli + topla(c * ortam * (0.62 + 0.38 * n.y) * (1.0 + (1.0 - ortu) * (0.35 + 2.4 * gece)), c * gunes * nl), d, yp.y, dw);
}
