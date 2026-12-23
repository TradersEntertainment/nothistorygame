shader_type spatial;
// P11 oba izi: arazinin üstüne serilen çiğnenmiş toprak (COLOR.r iz kuvveti). Işık KARAR 1–2 (dis_isik ile aynı); araziyle kavga etmesin diye derinlikte göze kayar.
render_mode ambient_light_disabled, blend_mix, depth_draw_never, cull_disabled;
uniform float gunes_kat = 1.0;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 yer = vec4(0.625, 0.609375, 0.25, 0.125);      // esya atlasında "toprak" gözü
uniform vec3 ton = vec3(1.0);
// P10 zemini bağlıysa (Oba.zemin) toprak onun kendi katmanlarından okunur: toprak (2), çiğnenmiş (8), çakıl (4); iz ile arazi arasında dil farkı kalmaz
uniform sampler2DArray z_renk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray z_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float z_var = 0.0;
uniform vec4 c_toprak : source_color = vec4(0.463, 0.349, 0.231, 1.0);
uniform vec4 c_cakil : source_color = vec4(0.533, 0.502, 0.439, 1.0);
uniform vec3 gok_ust = vec3(0.57, 0.76, 1.10);
uniform vec3 gok_ufuk = vec3(0.84, 0.87, 0.91);
uniform vec3 yer_sekme = vec3(0.57, 0.49, 0.38);
uniform float poz = 0.92;
uniform float son = 1.0;
uniform float islak = 0.0;
uniform float ates = 0.0;      // gece 1: COLOR.g ocağa yakınlık; gerçek ocak ışığı 90–120 m'de sönerken bu devralır
uniform vec2 gunes_yon = vec2(0.0);      // 1 m yüksekliğin yerdeki gölgesi (x, z)
uniform float golge_k = 0.3;
uniform float golge_m = 45.0;      // gerçek gölgenin bittiği uzaklık: ötesinde yama çizer
varying vec3 wp;
varying vec4 v_m;
varying vec3 is_l;
varying vec3 al_l;
vec3 dog(vec3 c) { c = max(c, vec3(0.0)); return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 cik(vec3 e) { e = max(e, vec3(0.0)); return mix(12.92 * e, 1.055 * pow(e, vec3(0.41666667)) - 0.055, step(vec3(0.0031308), e)); }
vec3 T(vec3 x) { x *= poz; if (son > 0.5) { return cik(x); } vec3 f = (x * (x * 0.88 + 0.06) + 0.002) / (x * (x * 0.88 + 0.6) + 0.06) - 0.0333333; return cik(f / 0.578355); }
vec3 Ti(vec3 y) {
	if (son > 0.5) { return dog(y) / poz; }
	vec3 f = dog(clamp(y, vec3(0.0), vec3(0.999))) * 0.578355 + 0.0333333;
	vec3 a = 0.88 * (f - 1.0);
	vec3 b = 0.6 * f - 0.06;
	return (-b - sqrt(max(b * b - 4.0 * a * (0.06 * f - 0.002), vec3(0.0)))) / (2.0 * a) / poz;
}
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float gr(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }
vec3 goz(vec2 p) { vec2 t = abs(fract(p * 0.5) * 2.0 - 1.0); return textureGrad(renk, yer.xy + (0.02 + 0.96 * t) * yer.zw, dFdx(p) * yer.zw, dFdy(p) * yer.zw).rgb; }
/// iki yarıçaplı kapsül (p.y ekseni boyunca h)
float kup(vec2 p, float r1, float r2, float h) {
	p.x = abs(p.x); float b = clamp((r1 - r2) / h, -0.999, 0.999); float a = sqrt(1.0 - b * b); float k = dot(p, vec2(-b, a));
	if (k < 0.0) { return length(p) - r1; }
	if (k > a * h) { return length(p - vec2(0.0, h)) - r2; }
	return dot(p, vec2(a, b)) - r1;
}
void vertex() {
	v_m = CUSTOM0;
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 q = PROJECTION_MATRIX * (MODELVIEW_MATRIX * vec4(VERTEX, 1.0));
	vec4 m = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	float uz_ = max(length(m.xyz), 0.5);
	vec3 ny = normalize(mat3(MODEL_MATRIX) * NORMAL); if (ny.y < 0.0) { ny = -ny; }
	float dik = max(dot(CAMERA_POSITION_WORLD - wp, ny), 0.0) + 0.25; float yuk = mix(0.020, 0.035, smoothstep(4.0, 24.0, uz_)); if (COLOR.b > 0.5) { yuk += 0.009; }
	m.xyz *= 1.0 - 0.002 - min(yuk / dik, min(0.08, 1.6 / uz_));      // göze doğru, 2 (yakın) – 3,5 cm (uzak) yükselmiş kadar: arazi ağı kaba olsa da iz altında kalmaz; pay yerin kendi düzlemine göre: yamaçta çadırın duvarını örtmez
	vec4 q2 = PROJECTION_MATRIX * m;
	q.z = q2.z / q2.w * q.w;
	POSITION = q;
}
vec2 don(vec2 p, float a) { float c = cos(a), s = sin(a); return vec2(p.x * c - p.y * s, p.x * s + p.y * c); }
vec4 kat(vec2 p, float no, float m, vec3 ort, float guc, inout vec2 eg) {
	vec4 r = texture(z_renk, vec3(p / m, no)); vec2 t = texture(z_normal, vec3(p / m, no)).rg * 2.0 - 1.0; eg = t / sqrt(max(1.0 - dot(t, t), 0.1));
	vec3 o = max(r.rgb / ort, vec3(0.1)); o = pow(o - max(o - 1.18, vec3(0.0)) * 0.6, vec3(2.2)); float l = dot(o, vec3(0.2126, 0.7152, 0.0722)); o = mix(vec3(l), o, 0.6) * pow(max(l, 0.05), guc); return vec4(o, r.a);
}
void golge(vec2 q, vec2 boy, float us, float koyu, float kandil, float derin, out vec3 renk_, out float ort) {
	if (us < 1.5) {      // ocağın altı: kenarı dağınık is ve kül
		float n1 = gr(wp.xz * 2.6) * 0.6 + gr(wp.xz * 7.1 + 4.0) * 0.4; float r0 = length(q) + (n1 - 0.5) * 0.62;
		float kul = (1.0 - smoothstep(0.18, 0.52, r0)) * (0.45 + 0.55 * gr(wp.xz * 11.0 + 9.0));
		renk_ = mix(vec3(0.020, 0.016, 0.013), vec3(0.15, 0.14, 0.13), kul * 0.55); ort = 0.80 * (1.0 - smoothstep(0.34, 0.98, r0)); return;
	}
	vec2 aq = abs(q) + 1e-4;
	float r = pow(pow(aq.x, us) + pow(aq.y, us), 1.0 / us);
	float olc = 1.0 / max(length(v_m.xy), length(v_m.zw));      // birim → metre
	float dm = (r - 1.0) * olc;
	float ao = 0.56 * mix(exp(-max(dm, 0.0) / 0.34), exp(-max(dm, 0.0) / 0.10), 0.35) * mix(koyu * koyu * 0.6, 1.0, smoothstep(0.35, 0.9, koyu)) * mix(1.0, 0.55, smoothstep(28.0, 90.0, derin)) * smoothstep(1.5 * min(olc, 1.0), 0.3 * min(olc, 1.0), dm);
	if (koyu > 0.95) { ao *= mix(smoothstep(-0.02, 0.26, dm), 1.0, smoothstep(50.0, 70.0, derin)); }      // çadırda duvar dibinin koyuluğunu bastırılmış toprak sırtı taşır; yama onun eteğinden başlar
	if (us > 5.5) { ao *= mix(1.0, 0.55 * smoothstep(0.05, -1.1, dm), smoothstep(-0.2, 0.3, q.y)); }      // önü açık çadır: içerideki loşluk kapı ağzında kesilmez, eriyerek biter
	vec2 d = vec2(dot(v_m.xy, gunes_yon), dot(v_m.zw, gunes_yon));
	float u = length(d); vec2 e = u > 1e-4 ? d / u : vec2(0.0, 1.0);
	vec2 p = vec2(dot(q, vec2(e.y, -e.x)), dot(q, e));
	float h1 = u * boy.x; float h2 = max(u * (boy.y - boy.x), 0.0);
	float ko = mix(1.0, 0.80, step(6.0, us) * 0.0 + step(us, 3.0));
	float s1 = length(vec2(p.x, p.y - clamp(p.y, 0.0, h1))) - 0.97;
	float s2 = h2 > ko * 1.05 ? kup(vec2(p.x, p.y - h1), ko, 0.04, h2) : 9.0;
	float yum = 0.10 / olc;
	float g = (1.0 - smoothstep(-yum, yum, min(s1, s2))) * koyu * golge_k * smoothstep(golge_m * 0.76, golge_m * 0.97, derin);
	float k = 1.0 - (1.0 - ao) * (1.0 - g);
	float la = kandil * exp(-max(dm, 0.0) / 1.25) * (0.35 + 0.65 * smoothstep(-0.2, 1.0, q.y / max(length(q), 1e-3))) * smoothstep(-0.2, 0.15, dm + 0.15);
	renk_ = mix(vec3(0.030, 0.034, 0.060), vec3(1.0, 0.50, 0.17) * 0.62, clamp(la * 1.6, 0.0, 1.0));
	ort = max(k * (1.0 - 0.7 * la), la * 0.50);
}
void fragment() {
	if (COLOR.b > 0.5) {
		vec3 c; float o; golge(UV, UV2, COLOR.r * 8.0, COLOR.g, COLOR.a, -VERTEX.z, c, o);
		al_l = vec3(0.0); is_l = vec3(0.0); ALBEDO = vec3(0.0); EMISSION = c; ALPHA = o; ROUGHNESS = 1.0; SPECULAR = 0.0;
	} else {
	if (!FRONT_FACING) { NORMAL = -NORMAL; }
	vec2 p = wp.xz;
	float n = gr(p * 0.9) * 0.5 + gr(p * 2.7 + 5.0) * 0.3 + gr(p * 8.0 + 2.0) * 0.2;
	float w = smoothstep(0.30, 0.66, COLOR.r + (n - 0.5) * 0.62); vec2 egim = vec2(0.0);
	vec3 a0 = mix(goz(p / vec2(1.5, 0.75)), goz(vec2(p.y, p.x) / vec2(1.9, 0.97) + 0.37), 0.5);
	a0 = mix(vec3(0.422, 0.330, 0.232), a0, exp(-length(wp - CAMERA_POSITION_WORLD) / 28.0));      // uzakta göz tekrarı okunmaz
	a0 *= ton * (0.90 + 0.26 * mix(gr(p * 0.35), gr(p * 0.11), 0.4)) * (1.0 - 0.10 * smoothstep(0.75, 1.0, COLOR.r));
	vec3 a = clamp(a0, vec3(0.0), vec3(1.0));
	al_l = dog(a);
	if (z_var > 0.5) {
		float uz = length(wp - CAMERA_POSITION_WORLD); float yk = 1.0 - smoothstep(42.0, 62.0, uz); vec2 pd = don(p, 0.62); float g1 = gr(pd * 0.29 + 9.0) * 0.6 + gr(pd * 0.83 + 1.0) * 0.4, g2 = gr(pd * 0.61 + 3.0);
		vec3 kt = dog(c_toprak.rgb) * (0.93 + 0.16 * g1); kt = mix(kt, vec3(dot(kt, vec3(0.2126, 0.7152, 0.0722))) * vec3(1.05, 1.0, 0.84), 0.38); vec3 kc = dog(c_cakil.rgb);
		vec2 e1, e2, e3; vec4 r1 = kat(p, 2.0, 2.1, vec3(0.4762, 0.3717, 0.2564), 0.30, e1); vec4 r2 = kat(don(p, 2.31) * 0.885 + 0.4, 8.0, 2.0, vec3(0.4844, 0.3906, 0.2788), 0.20, e2); vec4 r3 = kat(don(p, 0.9), 4.0, 2.0, vec3(0.5673, 0.5242, 0.4551), 0.0, e3);
		e2 = don(e2, -2.31); e3 = don(e3, -0.9);
		float k2 = 0.85 * smoothstep(-0.25, 0.45, (g2 - 0.56) * 1.8 + (r2.a - r1.a) * 0.9 + (COLOR.r - 0.8) * 0.4);
		float k3 = smoothstep(-0.10, 0.10, (gr(p * 0.42 + 31.0) - 1.02) * 1.5 + (r3.a - 0.50) * 0.9) * (0.25 + 0.65 * k2);      // yer yer çakıl
		r1.rgb = mix(vec3(1.0), min(r1.rgb, vec3(1.35)), 0.72); r2.rgb = mix(vec3(1.0), min(r2.rgb, vec3(1.35)), 0.72);      // basılmış toprakta ufak taş göze batmaz
		vec3 c1 = mix(kt * 0.96 * r1.rgb, mix(kt * 1.12, kc, 0.20) * r2.rgb, k2); vec3 c2 = mix(kc, kt, 0.4) * 0.86 * r3.rgb; float h = mix(mix(r1.a, r2.a, k2), r3.a, k3);
		// uzakta katman okunmaz: büyütülmüş çakıl karosu yolu kaldırım gibi gösteriyordu; yerine iki ölçekli yumuşak ton ve basılmış orta
		float ul = 0.86 + 0.20 * gr(pd * 0.42 + 13.0) + 0.14 * gr(pd * 1.3 + 41.0) - 0.10 * smoothstep(0.80, 0.97, COLOR.r); vec3 ku = dog(c_toprak.rgb); ku = mix(ku, vec3(dot(ku, vec3(0.2126, 0.7152, 0.0722))) * vec3(1.05, 1.0, 0.84), 0.20);
		al_l = mix(mix(ku * 0.98, kc, 0.05) * ul * mix(1.0, 0.88, smoothstep(50.0, 140.0, uz)), mix(c1, c2, k3), yk) * (0.96 + 0.10 * gr(pd * 0.13));
		al_l *= 1.0 - 0.12 * smoothstep(0.62, 0.95, COLOR.r) * gr(pd * 0.7 + 60.0) * (0.4 + 0.6 * yk);      // en çok basılan yer koyu ve sıkı
		egim = mix(mix(e1 * 1.15, e2 * 0.95, k2), e3 * 0.9, k3) * yk * mix(0.35, 1.0, 1.0 - smoothstep(12.0, 50.0, uz));
		w = smoothstep(0.34, 0.60, COLOR.r + (n - 0.5) * 0.55 + (h - 0.5) * 0.34 * yk + (gr(p * 7.0 + 11.0) - 0.5) * 0.22 * yk);
		float wu = smoothstep(0.30, 0.78, COLOR.r + (gr(p * 0.85 + 7.0) - 0.5) * 0.62 + (gr(p * 0.24 + 19.0) - 0.5) * 0.50 + (gr(p * 2.6 + 3.0) - 0.5) * 0.26) * (0.70 + 0.26 * gr(p * 0.6 + 71.0));      // uzakta kıyısı otla bozulan, içinde ezik ot kalmış iz
		w = mix(wu, w, yk);
		a = clamp(cik(al_l), vec3(0.0), vec3(1.0));
	}
	al_l *= 1.0 - 0.50 * COLOR.a;      // eteğe ve kazık dibine bastırılmış taze toprak, bezin dibindeki koyuluk
	al_l *= 1.0 - 0.35 * islak;
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz + vec3(egim.x, 0.0, egim.y) * 0.9); NORMAL = normalize((VIEW_MATRIX * vec4(nw, 0.0)).xyz);
	is_l = al_l * mix(gok_ufuk, gok_ust, clamp(0.25 + 0.35 * nw.y, 0.0, 1.0));
	is_l += al_l * vec3(1.0, 0.42, 0.13) * (3.2 * ates * COLOR.g * smoothstep(80.0, 125.0, length(wp - CAMERA_POSITION_WORLD)) * (0.9 + 0.2 * gr(vec2(TIME * 4.0, floor(wp.x / 60.0)))));
	EMISSION = cik(is_l);
	ALBEDO = a;
	ALPHA = w;
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
	}
}
void light() {
	vec3 g = al_l * (LIGHT_COLOR * (LIGHT_IS_DIRECTIONAL ? gunes_kat : 1.0)) * (ATTENUATION * max(dot(NORMAL, LIGHT), 0.0) / PI);
	if (LIGHT_IS_DIRECTIONAL) { g = max(Ti(T(is_l + g) - T(is_l)), vec3(0.0)); }
	SPECULAR_LIGHT += g;
}
