shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Büro minibüsünün gövdesi: düz parlak boya, keskin panel aralıkları, sac jant, etekte çamur, ıslaksa damla. Modelin kendi dokusu bulanıktı:
// yalnız kabın içi ve ızgara için kullanılır. Ölçü model birimi (ön +x, boy 1). vn_ öneki ortak ışık koduyla çakışmasın diye.
#include "res://scripts/level/minibus_ortam.gdshaderinc"
uniform vec3 vn_renk = vec3(0.41, 0.43, 0.45);
uniform sampler2D vn_doku : source_color, filter_linear_mipmap_anisotropic;
varying vec3 vn_yer;
varying vec3 vn_dn;
varying vec3 vn_wp;
varying vec3 vn_wn;
void vertex() {
	vn_yer = VERTEX;
	vn_dn = NORMAL;
	vn_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vn_wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
float vn_dq(vec2 a, vec2 b, vec2 p) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
float vn_kut(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r; }
void fragment() {
	vec3 vn_t = texture(vn_doku, UV).rgb;
	float vn_l = dot(vn_t, vec3(0.33));
	float vn_yan = abs(vn_yer.z);
	float vn_uz = length(fwidth(vn_wp));
	float vn_px = vn_uz / 5.3;
	vec3 vn_nn = normalize(vn_dn);
	bool vn_ykk = abs(vn_nn.z) > 0.6;
	bool vn_ark = vn_nn.x < -0.6 && vn_yer.x < -0.44;
	// boya: açık gümüş gri; büyük parçalı ton farkı, modelin kendi gölgesi
	vec3 vn_k = vn_renk * mix(0.70, 1.0, smoothstep(0.03, 0.17, vn_l)) * (1.0 + vn_n(vn_yer.xy * 1.7 + vn_yer.z) * 0.25);
	float vn_pur = 0.30;
	float vn_par = 0.5;
	float vn_yn = 1.0;      // yansıma payı
	// panel aralıkları
	float d = 1.0;
	vec2 p = vn_yer.xy;
	if (vn_ykk) {
		d = min(d, vn_dq(vec2(0.105, -0.128), vec2(0.105, 0.196), p));
		d = min(d, vn_dq(vec2(-0.150, -0.128), vec2(-0.150, 0.046), p));
		d = min(d, vn_dq(vec2(-0.150, -0.128), vec2(0.160, -0.128), p));
		d = min(d, vn_dq(vec2(0.322, -0.046), vec2(0.318, 0.058), p));
		d = min(d, vn_dq(vec2(0.108, 0.196), vec2(0.236, 0.196), p));
		d = min(d, abs(vn_kut(p - vec2(-0.392, 0.004), vec2(0.019, 0.026), 0.006)));
	} else if (vn_ark) {
		p = vn_yer.zy;
		d = min(d, abs(vn_kut(p - vec2(0.0, 0.062), vec2(0.171, 0.140), 0.022)));
	} else if (vn_nn.y > 0.4 && vn_yer.x > 0.3 && vn_yer.y < 0.075) {
		p = vn_yer.zx;
		d = min(d, abs(vn_kut(p - vec2(0.0, 0.42), vec2(0.168, 0.052), 0.012)));
	}
	float vn_w = 0.00085;
	float vn_ara = 1.0 - smoothstep(vn_w, vn_w + max(vn_px * 1.2, 0.0004), d);
	vn_ara *= clamp(vn_w * 2.2 / max(vn_px, 0.0001), 0.25, 1.0);
	vn_k *= 1.0 + 0.16 * (1.0 - smoothstep(0.0, 0.0022, abs(d - 0.0022)));      // kıvrılan sacın kenarı
	vn_k = mix(vn_k, vec3(0.018), vn_ara * 0.92);
	vn_yn *= 1.0 - vn_ara;
	if (vn_ykk) {
		// sürgülü kapının rayı, omuz çizgisi
		float ry = abs(vn_yer.y - 0.0425) - 0.0017;
		float ray = (1.0 - smoothstep(0.0, 0.0010 + vn_px, ry)) * step(-0.440, vn_yer.x) * step(vn_yer.x, -0.155);
		vn_k = mix(vn_k, vec3(0.030), ray * 0.85);
		vn_yn *= 1.0 - ray;
		float om = vn_yer.y - 0.0035;
		vn_k *= 1.0 - 0.20 * exp(-om * om * 90000.0) + 0.14 * exp(-(om - 0.006) * (om - 0.006) * 90000.0);
		if (vn_yer.y > -0.031 && vn_yer.y < -0.016 && vn_yer.x > -0.462 && vn_yer.x < 0.43) { vn_k = vec3(0.022, 0.060, 0.175) * (1.0 - vn_ara * 0.8); }
		if (vn_yer.y > -0.0355 && vn_yer.y < -0.0335 && vn_yer.x > -0.462 && vn_yer.x < 0.43) { vn_k = vec3(0.022, 0.060, 0.175); }
	}
	// etek çamuru: tekerlek arkasında sıçrama
	vec2 vn_d1 = vn_yer.xy - vec2(-0.2605, -0.160);
	vec2 vn_d2 = vn_yer.xy - vec2(0.2555, -0.162);
	float vn_cm = vn_n(vn_yer.xy * vec2(3.0, 7.0) + vn_yer.z) * 0.35 + vn_n(vn_yer.xy * 17.0) * 0.12;
	float vn_kir = smoothstep(-0.055, -0.160, vn_yer.y + vn_cm * 0.35) * 0.75;
	vn_kir = max(vn_kir, (1.0 - smoothstep(0.10, 0.17, min(length(vn_d1 + vec2(0.05, 0.0)), length(vn_d2 + vec2(0.05, 0.0))) + vn_cm * 0.20)) * 0.6);
	if (vn_ark) { vn_kir = max(vn_kir, smoothstep(0.10, -0.10, vn_yer.y + vn_cm * 0.5) * 0.38); }
	vn_k = mix(vn_k, vec3(0.115, 0.098, 0.078), vn_kir * 0.62);
	vn_pur = mix(vn_pur, 0.8, vn_kir);
	vn_yn *= 1.0 - vn_kir * 0.8;
	// tampon, etek altı: siyah plastik
	if ((vn_yer.x > 0.415 && vn_yer.y < -0.088) || (vn_yer.x < -0.438 && vn_yer.y < -0.083) || vn_yer.y < -0.142) { vn_k = vec3(0.028, 0.029, 0.031) * (0.8 + vn_l * 0.8); vn_pur = 0.62; vn_par = 0.35; vn_yn = 0.12; }
	if (vn_yer.x > 0.440 && vn_yer.y > -0.088 && vn_yer.y < -0.004) { vn_k = vn_t; vn_yn = 0.3; }      // ızgara ve farlar kendi dokusu
	// tekerlek: kara lastik (yanakta halka), delikli sac jant, göbek kapağı
	vec2 vn_dj = length(vn_d1) < length(vn_d2) ? vn_d1 : vn_d2;
	float vn_r = length(vn_dj);
	if (vn_r < 0.0835 && vn_yan > 0.150 && vn_yan < 0.2145) {
		vn_yn = 0.0;
		if (vn_r > 0.0475) {
			vn_k = vec3(0.020, 0.020, 0.022) * (0.75 + 0.5 * smoothstep(0.0555, 0.0570, vn_r) - 0.35 * smoothstep(0.0725, 0.0735, vn_r) + 0.4 * step(0.076, vn_r) * step(0.5, fract(atan(vn_dj.y, vn_dj.x) * 9.5)));
			vn_k = mix(vn_k, vec3(0.085, 0.074, 0.060), clamp(0.35 + vn_cm * 1.6, 0.0, 0.7));
			vn_pur = 0.88;
		} else {
			float aj = atan(vn_dj.y, vn_dj.x);
			vec2 dl = vec2((fract(aj / 6.2832 * 10.0) - 0.5) * 6.2832 / 10.0 * 0.0335, vn_r - 0.0335);
			float del = 1.0 - smoothstep(0.0034, 0.0044, length(dl * vec2(0.8, 1.0)));
			vn_k = vec3(0.30, 0.31, 0.32) * (0.75 + 0.35 * smoothstep(0.047, 0.043, vn_r) - 0.4 * (1.0 - smoothstep(0.0, 0.0012, abs(vn_r - 0.0405))) - 0.35 * (1.0 - smoothstep(0.0, 0.0012, abs(vn_r - 0.0225))));
			vn_k = mix(vn_k, vec3(0.012), del);
			if (vn_r < 0.0135) { vn_k = vec3(0.42, 0.43, 0.45) * (0.7 + 0.6 * smoothstep(-0.0135, 0.0135, vn_dj.y)); vn_yn = 0.5; }
			vn_k = mix(vn_k, vec3(0.115, 0.098, 0.078), clamp(0.22 + vn_cm * 1.3, 0.0, 0.6));
			vn_pur = 0.45;
		}
	}
	// iç: karanlık döşeme
	float vn_en = 0.207 - 0.205 * max(vn_yer.y - 0.05, 0.0) - 0.0035;
	bool vn_dir = vn_ykk && vn_yer.x > 0.064 && vn_yer.x < 0.131 && vn_yan > vn_en - 0.030;      // iki cam arasındaki direk boyalı
	if (!vn_dir && vn_yer.y > 0.058 && vn_yer.y < 0.196 && vn_yan < vn_en - 0.004 && vn_yer.x > -0.452 && vn_yer.x < 0.262 + (0.19 - vn_yer.y) * 0.80) { vn_k = vn_t * 0.16; vn_pur = 0.9; vn_par = 0.2; vn_yn = 0.0; }
	vec3 vn_wnn = normalize(vn_wn);
	vec3 vn_gz = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float vn_f = pow(1.0 - clamp(dot(vn_wnn, vn_gz), 0.0, 1.0), 4.0);
	vec3 vn_ref = reflect(-vn_gz, vn_wnn);
	float vn_dik = 1.0 - step(0.6, abs(vn_nn.y));
	vec2 vn_mp = (vn_ykk ? vn_yer.xy : (vn_dik > 0.5 ? vn_yer.zy : vn_yer.xz)) * 5.0;
	vec3 vn_dm = vn_damla(vn_mp, vn_dik, vn_uz);
	float vn_rf = mix(0.055, 0.62, vn_f) * vn_yn;
	// arka cam: koyu, ısıtma telleri, lastik çerçeve, sokağın yansıması
	float vn_cy = vn_yer.y - 0.079;
	float vn_ce = min(min(vn_cy, 0.1815 - vn_yan * 0.04 - vn_yer.y), 0.1435 - vn_cy * 0.07 - vn_yan);
	float vn_kes = 0.0;
	if (vn_yer.x < -0.445 && vn_ce > -0.006) {
		if (vn_ce < 0.0) { vn_k = vec3(0.016); vn_pur = 0.7; vn_rf = 0.03; }
		else {
			vn_k = mix(vec3(0.012, 0.014, 0.018), vec3(0.040, 0.044, 0.050), smoothstep(0.0, 0.1, vn_cy));
			float tel = 1.0 - smoothstep(0.0004, 0.0004 + vn_px, abs(fract(vn_cy / 0.0115) - 0.5) * 0.0115);
			vn_k = mix(vn_k, vec3(0.16, 0.085, 0.045), tel * 0.45 * step(0.012, vn_ce));
			vn_pur = 0.06;
			vn_par = 0.75;
			vn_rf = mix(0.34, 0.95, vn_f);
			vn_kes = 1.0;
		}
	}
	vec3 vn_o = vn_ortam(vn_ref, vn_wp, vn_kes) * vn_ort;
	vn_k *= 1.0 - vn_rf * 0.6;
	vn_k *= 1.0 - 0.42 * vn_dm.z;
	ALBEDO = vn_k;
	EMISSION = vn_o * (vn_rf + vn_dm.x * 0.10) + vec3(0.62, 0.58, 0.56) * vn_dm.y * 0.55 * vn_ort;
	ROUGHNESS = mix(vn_pur, 0.08, vn_dm.x);
	SPECULAR = vn_par;
}
