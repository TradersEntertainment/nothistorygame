shader_type spatial;
// F3 lağım kiti: bütün parçalar tek malzeme (scripts/level/lagim_kit.gd). Katman dizisi sırası docs/_ajan/blender/lagim/doku.py KATMAN.
// UV2 = (katman, ton) · COLOR = (kapanma, —, nem, kir). Toprak katmanı 0..2 arası kesirli: kazma izi, ufalanmış, çamur.
// Işık isik.gdshaderinc'teki ortak doğrusal toplama (is_l tanımlı olduğu için isik.gd bu kodu yamalamaz).
render_mode blend_mix, depth_draw_opaque, cull_back;
#include "res://scripts/shaders/isik.gdshaderinc"

uniform sampler2DArray renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray nrk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 lmb[8];              // sekme kaynağı: dünya yeri, w: güç
uniform vec4 lmr[8];              // rengi (doğrusal), w: yayılma yarıçapı
uniform float lmh[8];            // mum dibindeki dar hale (0: hale yok)
uniform int lmn = 0;
uniform vec4 ayak[8];             // yakındaki kişilerin bastığı yer, w: yarıçap (temas gölgesi)
uniform int ayakn = 0;
uniform float yuz_z = -1000.0;    // kazı yüzünün düzlemi: köşesi koyulur
uniform float catlak = 0.0;       // 0..1 tavan çatlağı (desteksiz kazı)
uniform vec4 catlak_yer = vec4(0.0, 2.4, 0.0, 1.0);
uniform vec4 yarik = vec4(0.0);   // kazı yüzünde vuruştan yayılan yarık: merkez, w yarıçap (21)
uniform float yanik = 0.0;        // 1: kömürleşmiş ağaç (21, kapatma ateşi)

varying vec3 is_l;
varying vec4 isg_m;
varying vec3 v_p;
varying vec3 v_n;
varying flat float v_kat;
varying vec2 v_k2;
varying vec2 v_uv;

const float BU[10] = float[](1.7, 1.3, 1.6, 1.2, 2.0, 1.4, 0.6, 0.5, 0.8, 1.0);

float hs(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

void vertex() {
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_n = normalize(mat3(MODEL_MATRIX) * NORMAL);
	v_uv = UV;
	v_k2 = UV2;
	v_kat = floor(UV2.x + 0.5);
	if (UV2.x < 2.01) {
		v_kat = 0.0;
		v_uv.x = UV.x * length(MODEL_MATRIX[2].xyz) - MODEL_MATRIX[3].z / 1.7;      // dilimden dilime sürer
	} else if (UV2.x < 5.5) {
		v_uv += vec2(hs(floor(MODEL_MATRIX[3].xyz * 4.0)), hs(floor(MODEL_MATRIX[3].zxy * 4.0))) * vec2(1.0, 0.37);
	}
}

void fragment() {
	vec2 uv = v_uv;
	vec4 c, q;
	float ton = v_k2.y, nem = COLOR.b, kir = COLOR.a, ko = COLOR.r;
	bool toprak = v_kat < 0.5;
	// uzak ölçekte ton dalgası: döşemenin tekrarı okunmasın
	float iri = texture(nrk, vec3(v_p.zy * vec2(0.23, 0.31) + v_p.x * 0.17, 2.0)).a;
	float iri2 = texture(nrk, vec3(v_p.xz * vec2(0.41, 0.37) + v_p.y * 0.29, 1.0)).a;
	if (toprak) {
		float k = clamp(v_k2.x, 0.0, 2.0), i0 = min(floor(k), 1.0), f = k - i0;
		vec2 u0 = uv * (1.7 / BU[int(i0)]), u1 = uv.yx * (1.7 / BU[int(i0) + 1]) + 0.37;
		vec4 q0 = texture(nrk, vec3(u0, i0)), q1 = texture(nrk, vec3(u1, i0 + 1.0));
		q1.rg = q1.gr * vec2(-1.0, -1.0) + vec2(1.0, 1.0);
		float m = smoothstep(0.35, 0.65, f + (q1.a - q0.a) * 0.55 + (iri - 0.7) * 0.5);
		c = mix(texture(renk, vec3(u0, i0)), texture(renk, vec3(u1, i0 + 1.0)), m);
		q = mix(q0, q1, m);
	} else {
		c = texture(renk, vec3(uv, v_kat));
		if (v_kat > 3.5 && v_kat < 4.5) c.rgb = mix(c.rgb, textureLod(renk, vec3(uv, 4.0), 5.0).rgb, 0.38);      // damar karşıtlığı: çizgi çizgi okunmasın
		q = texture(nrk, vec3(uv, min(v_kat, 6.0)));      // demir, bez, kil, atlas ortak kabartma
		if (v_kat > 5.5) q.b = v_kat < 6.5 ? 0.46 : q.b;
		if (v_kat > 6.5 && v_kat < 7.5) q.rg = mix(vec2(0.5), q.rg, 0.4);
	}
	vec3 a = dog(c.rgb);
	float par = dot(a, vec3(0.2126, 0.7152, 0.0722));
	if (toprak) {
		a = mix(a, par * vec3(1.08, 0.99, 0.86), 0.30);
		a = mix(a, par * vec3(1.02, 1.0, 0.93), smoothstep(0.45, 0.15, ton) * 0.75) * mix(0.72, 1.0, smoothstep(0.15, 0.45, ton));      // altta boz kil
		a *= mix(vec3(1.0), vec3(1.55, 1.42, 1.22), smoothstep(0.50, 0.90, ton));      // açık çakıllı kuşak
		a *= 0.70 + 0.62 * iri;
	} else if (v_kat < 3.5) {
		a = mix(a, vec3(par), 0.35 * hs(vec3(floor(ton * 37.0)))) * mix(0.42, 1.12, ton) * (0.75 + 0.4 * iri2);
		if (ton > 0.93) a = mix(vec3(par), par * vec3(1.62, 0.74, 0.46), 0.85) * 0.62;      // tuğla kırığı
	} else if (v_kat < 5.5) {        // ağaç: yaşlı, koyu-boz ↔ taze kesik, açık
		vec3 y = mix(a, vec3(par), 0.66) * vec3(0.60, 0.58, 0.57), t = a * vec3(1.75, 1.52, 1.18);
		a = ton < 0.5 ? mix(y, a, ton * 2.0) : mix(a, t, ton * 2.0 - 1.0);
		a *= 0.90 + 0.12 * iri2;
	} else if (v_kat < 8.5) {
		a *= mix(0.5, 1.5, ton);
	}
	// kir: sıkışmış toprak yüzeye yapışır, çukurdan başlar
	if (!toprak && kir > 0.01) {
		vec3 w = abs(v_n);
		vec2 uk = w.y > max(w.x, w.z) ? v_p.xz : (w.x > w.z ? v_p.zy : v_p.xy);
		vec4 kc = texture(renk, vec3(uk / 1.3, 1.0)), kq = texture(nrk, vec3(uk / 1.3, 1.0));
		float m = smoothstep(0.42, 0.62, kir + (kq.a - q.a) * 0.35 + (iri2 - 0.7) * 0.45);
		a = mix(a, dog(kc.rgb) * 0.92, m);
		q = mix(q, vec4(0.5, 0.5, 0.93, kq.a), m * 0.85);
	}
	float su = smoothstep(0.80, 0.93, nem + (0.8 - q.a) * 0.25);
	float is_ = smoothstep(0.12, 0.75, nem + (0.75 - q.a) * 0.35);      // ıslak: koyu ve parlak
	a *= mix(1.0, 0.50, is_);
	a = mix(a, a * vec3(0.55, 0.52, 0.48), su);
	float r = mix(q.b, 0.42, is_ * 0.75);
	r = mix(r, 0.10, su);
	// kabartma: uv türevinden teğet
	vec3 nn = NORMAL, dx = dFdx(VERTEX), dy = dFdy(VERTEX);
	vec2 ux = dFdx(uv), uy = dFdy(uv);
	float dt = ux.x * uy.y - ux.y * uy.x;
	if (abs(dt) > 1e-14) {
		float sg = sign(dt);
		vec3 t = (dx * uy.y - dy * ux.y) * sg, b = (dy * ux.x - dx * uy.x) * sg;
		t = normalize(t - nn * dot(t, nn) + 1e-9);
		b = normalize(b - nn * dot(b, nn) + 1e-9);
		vec2 e = (q.rg * 2.0 - 1.0) * mix(1.0, 0.05, su) * (toprak ? 0.92 : 0.92);
		nn = normalize(nn * sqrt(max(1.0 - dot(e, e), 0.05)) + t * e.x - b * e.y);
	}
	NORMAL = nn;
	if (toprak) ko *= mix(0.62, 1.0, smoothstep(0.0, 0.55, v_p.z - yuz_z));
	// tavan çatlağı: destek konmadıkça açılan koyu damar
	if (catlak > 0.01 && toprak) {
		float e = abs(v_p.x - catlak_yer.x + (iri - 0.7) * 0.55 + (q.a - 0.7) * 0.05 + sin(v_p.z * 3.1) * 0.10);
		float g = smoothstep(0.052 * catlak, 0.012 * catlak, e) * smoothstep(1.6, 2.3, v_p.y) * smoothstep(catlak_yer.w, catlak_yer.w * 0.5, abs(v_p.z - catlak_yer.z));
		a *= 1.0 - 0.94 * g;
		ko *= 1.0 - 0.8 * g;
	}
	if (yarik.w > 0.01 && toprak && abs(v_p.z - yarik.z) < 0.6) {
		vec2 d = v_p.xy - yarik.xy;
		float rr = length(d), ac = atan(d.y, d.x) + (iri - 0.7) * 2.2 + (q.a - 0.7) * 0.25 + sin(rr * 17.0) * 0.10;
		float e = abs(fract(ac * 7.0 / 6.28318) - 0.5) * 6.28318 / 7.0 * rr, e2 = abs(fract(ac * 15.0 / 6.28318 + 0.3) - 0.5) * 6.28318 / 15.0 * rr;
		float w = 0.016 * smoothstep(yarik.w, yarik.w * 0.15, rr);
		float g = max(smoothstep(w, w * 0.35, e), smoothstep(w * 0.6, w * 0.15, e2) * smoothstep(0.18, 0.30, rr)) * step(rr, yarik.w);
		a *= 1.0 - 0.95 * g;
		ko *= 1.0 - 0.85 * g;
	}
	if (v_kat > 3.5 && v_kat < 5.5) {
		a = mix(a, vec3(0.012, 0.010, 0.009) * (0.6 + 0.8 * q.a), yanik);
		r = mix(r, 0.55, yanik);
	}
	// kişinin ayağı yere basar: dar ve koyu temas, çevresinde yumuşak
	float tms = 1.0;
	for (int i = 0; i < ayakn; i++) {
		vec3 d = v_p - ayak[i].xyz;
		float u = dot(d.xz, d.xz) / (ayak[i].w * ayak[i].w);
		tms *= 1.0 - (0.62 * exp(-u * 1.6) + 0.22 * exp(-u * 0.28)) * smoothstep(0.22, 0.05, abs(d.y));
	}
	ko *= tms;
	float kk = ko * mix(1.0, q.a, 0.75);
	a = a * (1.0 - is_t0.w) + is_t0.w * 0.8;
	ALBEDO = cik(a);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	// ortam + lambaların tünelde sektirdiği ışık
	vec3 e = mix(is_alt.rgb, is_ust.rgb, is_dik(nw.y, 0.0));
	bool mumlu = v_kat > 8.5 && uv.x > 0.5 && uv.x < 0.75 && uv.y > 0.25 && uv.y < 0.5;
	for (int i = 0; i < lmn; i++) {
		vec3 d = lmb[i].xyz - v_p;
		float d2 = dot(d, d), u = d2 / (lmr[i].w * lmr[i].w), yn = dot(nw, d) / (sqrt(d2) + 0.25);
		// yakın sekme + odayı dolaşıp gelen, yönü silinmiş uzun kuyruk (ışığa sırtını dönen direk kapkara kalmaz)
		float g = lmb[i].w * ((0.72 + 0.28 * yn) / ((1.0 + u) * sqrt(1.0 + u)) + (0.50 + 0.40 * max(yn, 0.0)) / (1.0 + 0.24 * d2));
		g += lmh[i] * (exp(-d2 * 9.0) * max(yn, 0.0) + (mumlu ? 2.2 * exp(-d2 * 260.0) : 0.0));      // duvarda dar, sıcak hale; mumun gövdesi içinden ışır
		e += lmr[i].rgb * g;
	}
	e *= kk;
	IRRADIANCE = vec4(e, 1.0);
	float yan = (1.0 - r) * pow(1.0 - clamp(dot(nn, VIEW), 0.0, 1.0), 4.0);
	vec3 ey = e * (0.03 + yan * 0.9);
	RADIANCE = vec4(vec3(0.004), 1.0);
	EMISSION = cik(ey);
	is_l = a * e + ey;
	isg_m = vec4(mix(1.0, ko, 0.55) * mix(1.0, tms, 0.5), r, mix(0.030, 0.045, is_), is_sispay(length(VERTEX)));
	METALLIC = 0.0;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}

void light() {
	vec3 e = LIGHT_COLOR * (ATTENUATION / IS_PI);
	if (LIGHT_IS_DIRECTIONAL) e *= is_gun.rgb; else e = is_doy(is_lamba(e) * is_havuz(ATTENUATION));
	e *= isg_m.x;
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	vec3 y = e * nl;
	vec3 p = nl > 0.0 ? e * is_ggx(NORMAL, VIEW, LIGHT, isg_m.y) * isg_m.z * SPECULAR_AMOUNT : vec3(0.0);
	if (SPECULAR_LIGHT.x > 0.0) {
		DIFFUSE_LIGHT += y;
		SPECULAR_LIGHT += p;
	} else {
		vec3 g = ALBEDO * y + p;
		if (g.r + g.g + g.b > 1e-5) SPECULAR_LIGHT += is_ekle(is_l, g, isg_m.w);
	}
}
