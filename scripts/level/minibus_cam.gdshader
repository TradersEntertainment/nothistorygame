shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Yan camlar ve ön cam: içeride koltuk başları seçilir, üstünde sokağın yansıması ve yağmur; kenarı lastik çerçeve.
#include "res://scripts/level/minibus_ortam.gdshaderinc"
varying vec3 vn_yer;
varying vec3 vn_wp;
varying vec3 vn_wn;
void vertex() {
	vn_yer = VERTEX;
	vn_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vn_wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
float vn_kut(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	float vn_uz = length(fwidth(vn_wp));
	bool vn_yanc = abs(vn_yer.z) > 0.150 && vn_yer.x < 0.262 + (0.19 - vn_yer.y) * 0.80 - 0.004;
	vec2 p = vn_yer.xy;
	float ce = 1.0;
	if (vn_yanc && p.x < 0.08) { ce = -vn_kut(p - vec2(-0.1775, 0.117), vec2(0.2395, 0.0620), 0.012); }
	else if (vn_yanc) { ce = min(min(p.y - 0.058, 0.183 - p.y), min(p.x - 0.132 + (p.y - 0.058) * 0.064, (0.303 - (p.y - 0.058) * 0.464 - p.x) * 0.9)); }
	else { ce = min(min(p.y - 0.064, 0.193 - p.y), 0.166 - (p.y - 0.064) * 0.116 - abs(vn_yer.z)); }
	vec3 vn_wnn = normalize(vn_wn);
	vec3 vn_gz = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float vn_f = pow(1.0 - clamp(dot(vn_wnn, vn_gz), 0.0, 1.0), 3.0);
	// içerisi: karşı camdan gelen soluk ışık, önünde koltuk başları (bakışla kayar)
	vec3 vn_k = mix(vec3(0.010, 0.011, 0.014), vec3(0.060, 0.058, 0.062), smoothstep(0.055, 0.175, p.y));
	if (vn_yanc) {
		float kay = vn_gz.x * 0.02 + vn_gz.z * 0.02;
		float kb = 1.0;
		for (int i = 0; i < 4; i++) {
			vec2 q = p - vec2(-0.355 + float(i) * 0.165 + kay, 0.094);
			kb = min(kb, min(vn_kut(q, vec2(0.018, 0.022), 0.008), vn_kut(q + vec2(0.004, 0.050), vec2(0.024, 0.036), 0.010)));
		}
		vn_k = mix(vn_k, vec3(0.007, 0.007, 0.009), 1.0 - smoothstep(-0.001, 0.002, kb));
	}
	float vn_rf = mix(0.32, 0.95, vn_f) * step(0.5, COLOR.r);
	vec3 vn_o = vn_ortam(reflect(-vn_gz, vn_wnn), vn_wp, 1.0) * vn_ort;
	vec3 vn_dm = vn_damla((vn_yanc ? p : vn_yer.zy) * 5.0, 1.0, vn_uz) * step(0.5, COLOR.r);
	float las = 1.0 - smoothstep(0.0030, 0.0036 + vn_uz / 5.3, ce);
	vn_rf *= 1.0 - las;
	vn_k = mix(vn_k * COLOR.rgb, vec3(0.014), las);
	ALBEDO = vn_k * (1.0 - 0.4 * vn_dm.z);
	EMISSION = vn_o * vn_rf * (1.0 - 0.45 * vn_dm.x) + vec3(0.66, 0.62, 0.60) * vn_dm.y * 0.55 * vn_ort;
	ROUGHNESS = mix(0.06, 0.8, las);
	SPECULAR = 0.75;
}
