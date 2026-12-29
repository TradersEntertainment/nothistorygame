shader_type spatial;
render_mode cull_back;
// Top namlusu: pişmiş setin ağı ve dokusu (dizi, köşe tonu, ortak ışık) + kor (ağza doğru kızarır) + çatlak (kılcal, içi kor) + yağ parlaması.
// Ağın yereli metre: ağız −z. e: 0 kuyruk, 1 ağız (kuyruk_z, agiz_z)
#include "res://pismis/golge/isik.gdshaderinc"
uniform sampler2DArray dizi : source_color, filter_linear_mipmap, repeat_enable;
uniform float kor : hint_range(0.0, 1.0) = 0.0;
uniform float catlak : hint_range(0.0, 1.0) = 0.0;
uniform float yag : hint_range(0.0, 1.0) = 0.0;
uniform float kuyruk_z = 4.92;
uniform float agiz_z = -4.65;
uniform float yan_yon = 1.0;       // çatlak oyuncudan yana (+x: 1)
uniform vec2 catlak_z = vec2(-1.75, -3.15);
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
float gur(float x) { return fract(sin(x * 91.7) * 4375.5); }
void fragment() {
	vec3 t = texture(dizi, vec3(UV, v_k.x)).rgb * v_t;
	float e = (yer.z - kuyruk_z) / (agiz_z - kuyruk_z);
	float l = clamp(dot(t, vec3(0.9)), 0.0, 1.0);
	float s = clamp(smoothstep(0.58, 1.10, e) * kor * (0.55 + l * 1.1), 0.0, 1.0);      // kabartmanın çukuru daha geç kızarır: işleme kaybolmaz
	// çatlak: oyuncudan yana üst omuzda, namlu boyunca zikzak; çevresi isli
	float a = atan(yer.x * yan_yon, yer.y);
	float c = (yer.z - catlak_z.x) / (catlak_z.y - catlak_z.x);
	float k = floor(c * 13.0), f = fract(c * 13.0);
	float zig = mix(gur(k), gur(k + 1.0), f) * 0.15 + sin(c * 6.0) * 0.05 + 0.66;
	float boyca = smoothstep(0.0, 0.08, c) * (1.0 - smoothstep(0.93 * catlak, 0.05 + 0.95 * catlak, c)) * step(0.01, catlak);
	float uz = abs(a - zig);
	float cz = (1.0 - smoothstep(0.010, 0.022, uz)) * boyca;
	t *= 1.0 - 0.65 * (1.0 - smoothstep(0.02, 0.16, uz)) * boyca;
	t *= 1.0 - 0.95 * cz;
	t *= 1.0 - 0.70 * s;      // akkor tunç güneşi yansıtmaz, kendi ışır
	t = mix(t, t * 0.66, yag * 0.7);
	float me = max(v_k.z, 0.0) * (1.0 - s);
	ALBEDO = is_yuzey(is_toprak(t), me, is_t0.w * (1.0 - 0.8 * cz));
	ROUGHNESS = mix(v_k.y, 0.30, yag);
	float n = 0.88 + 0.12 * sin(TIME * 2.3 + e * 9.0) * sin(TIME * 1.1 + a * 2.0);
	vec3 isi = mix(vec3(0.36, 0.016, 0.0), vec3(0.80, 0.15, 0.012), s * s) * s * (0.12 + l * 1.7) * n * 0.85 + vec3(1.0, 0.42, 0.08) * (1.0 - smoothstep(0.0, 0.010, uz)) * boyca * (0.25 + kor * 1.6);
	EMISSION = isi;
	float ny = (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y;
	vec3 y = is_yansi((INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).y, ROUGHNESS);
	vec3 o = mix(mix(is_alt.rgb, is_ust.rgb, is_dik(ny, 0.0)), y, me);
	IRRADIANCE = vec4(o, 1.0);
	RADIANCE = vec4(y * (1.0 - ROUGHNESS) * (1.0 - me) * mix(1.0, 1.6, yag) + 0.004, 1.0);
	is_l = dog(ALBEDO) * o + isi;
	isg_m = vec4(me, ROUGHNESS, 0.04, is_sispay(length(VERTEX)));
	METALLIC = 0.0;
	SPECULAR = 0.5;
}
void light() {
	vec3 e = LIGHT_COLOR * (ATTENUATION / IS_PI);
	if (LIGHT_IS_DIRECTIONAL) e *= is_gun.rgb; else e = is_doy(is_lamba(e) * is_havuz(ATTENUATION));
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
