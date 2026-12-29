shader_type spatial;
render_mode cull_back;
// Top namlusu: pişmiş setin ağı ve dokusu (dizi, köşe tonu, ortak ışık) + kor (ağza doğru kızarır) + çatlak (kılcal, içi kor) + yağ parlaması.
// Ağın yereli metre: ağız −z. Isı: namlu boyunca 12 dilim (isi_z.x arka ucu … isi_z.y ağız); "islak" o dilimin yağla ne kadar soğuduğu.
#include "res://pismis/golge/isik.gdshaderinc"
uniform sampler2DArray dizi : source_color, filter_linear_mipmap, repeat_enable;
uniform float kor : hint_range(0.0, 1.0) = 0.0;
uniform float catlak : hint_range(0.0, 1.0) = 0.0;
uniform float yag : hint_range(0.0, 1.0) = 0.0;
uniform float islak[12];
uniform vec2 isi_z = vec2(-0.2, -4.65);
uniform float yan_yon = 1.0;       // çatlak oyuncudan yana (+x: 1)
uniform vec2 catlak_z = vec2(-1.86, -2.86);
varying vec3 is_l;
varying vec4 isg_m;
varying flat vec3 v_k;
varying vec3 v_t;
varying vec3 yer;
void vertex() {
	yer = VERTEX;
	v_t = COLOR.rgb * 2.0;
	v_k = vec3(floor(UV2.x + 0.5), COLOR.a, UV2.y);
}
varying float sogur;      // ışığa kalan pay: kor yüzey güneşi yansıtmaz
float gur(float x) { return fract(sin(x * 91.7) * 4375.5); }
float gur3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yzx + 33.33); return fract((p.x + p.y) * p.z); }
float puruz(vec3 p) {
	vec3 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(gur3(i), gur3(i + vec3(1, 0, 0)), f.x), mix(gur3(i + vec3(0, 1, 0)), gur3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(gur3(i + vec3(0, 0, 1)), gur3(i + vec3(1, 0, 1)), f.x), mix(gur3(i + vec3(0, 1, 1)), gur3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void fragment() {
	vec3 t = texture(dizi, vec3(UV, v_k.x)).rgb * v_t;
	float l = clamp(dot(t, vec3(0.9)), 0.0, 1.0);
	// ISI: ağza doğru artar, yağ değen yerde düşer. Yüzeyde koyu bir kabuk vardır; kor onun arasından ve kabartmanın çukurundan ışır.
	float s = 0.0, is = 0.0, kabuk = 0.0;
	if (kor > 0.004) {
		float e = clamp((yer.z - isi_z.x) / (isi_z.y - isi_z.x), 0.0, 1.0);
		float q = e * 11.0;
		int qi = int(min(q, 10.0));
		is = mix(islak[qi], islak[qi + 1], smoothstep(0.0, 1.0, q - float(qi)));
		kabuk = puruz(yer * vec3(2.6, 2.6, 1.7)) * 0.62 + puruz(yer * 8.5 + 7.0) * 0.38;
		float ic = (1.0 - smoothstep(0.66, 0.80, length(yer.xy))) * smoothstep(-4.55, -3.7, yer.z);      // namlunun içi dibe doğru kararır
		s = kor * smoothstep(-0.14, 0.64, e) * mix(0.52, 1.10, smoothstep(0.22, 0.72, kabuk)) * (1.16 - 0.62 * l);
		s = clamp(s * (1.0 - 0.88 * is) * (1.0 - 0.75 * ic), 0.0, 1.0);
	}
	float yanik = smoothstep(0.0, 0.16, s + kor * is * 0.045);      // ısınan tunç önce kararır: güneşli ve gölgeli yanı bir olur, ışıma tek başına görünür
	// çatlak: oyuncudan yana üst omuzda, namlu boyunca zikzak; çevresi isli
	float a = atan(yer.x * yan_yon, yer.y);
	float c = (yer.z - catlak_z.x) / (catlak_z.y - catlak_z.x);
	float k = floor(c * 13.0), f = fract(c * 13.0);
	float zig = mix(gur(k), gur(k + 1.0), f) * 0.15 + sin(c * 6.0) * 0.05 + 0.66;
	float boyca = smoothstep(0.0, 0.08, c) * (1.0 - smoothstep(0.93 * catlak, 0.05 + 0.95 * catlak, c)) * step(0.01, catlak);
	float uz = abs(a - zig);
	float cz = (1.0 - smoothstep(0.012, 0.027, uz)) * boyca;
	t *= 1.0 - 0.65 * (1.0 - smoothstep(0.02, 0.16, uz)) * boyca;
	t *= 1.0 - 0.95 * cz;
	t = mix(t, vec3(dot(t, vec3(0.33))) * vec3(0.36, 0.29, 0.25), yanik);
	float ya = max(yag, is * step(0.01, kor));
	t = mix(t, t * vec3(0.66, 0.47, 0.27), ya * 0.80);      // yağlı tunç: koyu, sıcak, parlak
	float me = max(v_k.z, 0.0) * (1.0 - yanik);
	ALBEDO = is_yuzey(is_toprak(t), me, is_t0.w * (1.0 - 0.8 * cz) * (1.0 - 0.85 * yanik));
	sogur = 1.0 - 0.72 * yanik;
	ROUGHNESS = mix(v_k.y, 0.40, ya);
	float n = 0.90 + 0.10 * sin(TIME * 1.7 + kabuk * 14.0);
	float cev = 0.66 + 0.34 * max(dot(NORMAL, VIEW), 0.0);      // kenara dönen yüz biraz söner: yuvarlaklık kaybolmaz
	vec3 isi = (vec3(1.0, 0.045, 0.012) * smoothstep(0.08, 0.80, s) * 0.88 + vec3(0.06, 0.36, 0.03) * pow(smoothstep(0.24, 1.02, s), 1.7)) * n * cev
		+ vec3(1.0, 0.42, 0.08) * (1.0 - smoothstep(0.0, 0.013, uz)) * boyca * (0.55 + kor * 1.3);
	EMISSION = isi;
	float ny = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	vec3 y = is_yansi((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).y, ROUGHNESS);
	vec3 o = mix(mix(is_alt.rgb, is_ust.rgb, is_dik(ny, 0.0)), y, me);
	IRRADIANCE = vec4(o, 1.0);
	RADIANCE = vec4(y * (1.0 - ROUGHNESS) * (1.0 - me) * mix(1.0, 1.25, ya) + 0.004, 1.0);
	is_l = dog(ALBEDO) * o + isi;
	isg_m = vec4(me, ROUGHNESS, 0.04, is_sispay(length(VERTEX)));
	METALLIC = 0.0;
	SPECULAR = 0.5;
}
void light() {
	vec3 e = LIGHT_COLOR * (ATTENUATION / IS_PI);
	if (LIGHT_IS_DIRECTIONAL) e *= is_gun.rgb; else e = is_doy(is_lamba(e) * is_havuz(ATTENUATION));
	e *= sogur;
	vec3 y = e * max(dot(NORMAL, LIGHT), 0.0) * (1.0 - isg_m.x);
	vec3 p = vec3(0.0);
	if (dot(NORMAL, LIGHT) > 0.0) p = e * is_ggx(NORMAL, VIEW, LIGHT, isg_m.y) * mix(vec3(isg_m.z), ALBEDO, isg_m.x) * SPECULAR_AMOUNT;
	if (SPECULAR_LIGHT.x > 0.0) {
		DIFFUSE_LIGHT += y;
		SPECULAR_LIGHT += p;
	} else {
		vec3 g = ALBEDO * y + p;
		if (g.r + g.g + g.b > 1e-5) SPECULAR_LIGHT += is_ekle(is_l, g, isg_m.w);
	}
}
