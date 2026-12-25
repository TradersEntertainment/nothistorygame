shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Büro minibüsünün kasası (minibus_kasa.gd): düz parlak boya, keskin panel aralıkları, yuvarlak köşeli fitilli camlar, çamurluk ağzı,
// etekte çamur, ıslaksa damla. Ölçü model birimi (ön +x, boy 1). vn_ öneki ortak ışık koduyla çakışmasın diye.
#include "res://scripts/level/minibus_ortam.gdshaderinc"
uniform vec3 vn_renk = vec3(0.41, 0.43, 0.45);
varying vec3 vn_yer;
varying vec3 vn_dn;
varying vec3 vn_wp;
varying vec3 vn_wn;
varying vec3 vn_tip;      // xy: ayna camının yüzü (-1..1), z: 1 kasa, 0.2 ayna camı
void vertex() {
	vn_yer = VERTEX;
	vn_dn = NORMAL;
	vn_tip = vec3(UV, COLOR.r);
	vn_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vn_wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
float vn_dq(vec2 a, vec2 b, vec2 p) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
float vn_kut(vec2 p, vec2 b, float r) { vec2 q = abs(p) - b + r; return length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0) - r; }
// dörtgenin işaretli uzaklığı (ön kapı camı)
float vn_dort(vec2 p, vec2 a, vec2 b, vec2 c, vec2 d) {
	vec2 k[4] = vec2[4](a, b, c, d);
	float u = dot(p - a, p - a);
	float s = 1.0;
	for (int i = 0; i < 4; i++) {
		vec2 vi = k[i];
		vec2 vj = k[(i + 3) % 4];
		vec2 e = vj - vi;
		vec2 w = p - vi;
		vec2 q = w - e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
		u = min(u, dot(q, q));
		bvec3 cc = bvec3(p.y >= vi.y, p.y < vj.y, e.x * w.y > e.y * w.x);
		if (all(cc) || all(not(cc))) { s = -s; }
	}
	return s * sqrt(u);
}
// camların kenarı (eksi: cam). yan: yan yüz, on: ön cam, ark: arka cam
float vn_camlar(vec3 y, bool yan, bool on, bool ark) {
	float ce = 9.0;
	if (yan) {
		ce = min(vn_kut(y.xy - vec2(-0.2890, 0.119), vec2(0.1230, 0.0600), 0.018), vn_kut(y.xy - vec2(-0.0365, 0.119), vec2(0.0970, 0.0600), 0.018));
		ce = min(ce, vn_dort(y.xy, vec2(0.150, 0.077), vec2(0.318, 0.077), vec2(0.244, 0.163), vec2(0.142, 0.163)) - 0.016);
	} else if (on) { ce = vn_kut(vec2(y.z / (1.115 - 1.05 * (y.y - 0.02)), y.y - 0.1275), vec2(0.158, 0.0620), 0.020); }
	else if (ark) { ce = vn_kut(vec2(y.z, y.y - 0.131), vec2(0.142, 0.050), 0.020); }
	return ce;
}
void fragment() {
	vec2 vn_t1 = (vn_yer.xy - vec2(-0.2605, -0.1693)) * vec2(1.0, 0.885);
	vec2 vn_t2 = (vn_yer.xy - vec2(0.2555, -0.1693)) * vec2(1.0, 0.885);
	float vn_arc = min(length(vn_t1), length(vn_t2));
	if (vn_tip.z > 0.5 && vn_arc < 0.0811 && abs(vn_yer.z) > 0.10) { discard; }      // çamurluk ağzı
	float vn_yan = abs(vn_yer.z);
	float vn_uz = length(fwidth(vn_wp));
	float vn_px = vn_uz / 5.3;
	vec3 vn_nn = normalize(vn_dn);
	bool vn_ykk = abs(vn_nn.z) > 0.6;
	bool vn_ark = vn_nn.x < -0.6 && vn_yer.x < -0.44;
	// boya: açık gümüş gri; büyük parçalı ton farkı, modelin kendi gölgesi
	vec3 vn_k = vn_renk * (1.0 + vn_n(vn_yer.xy * 1.7 + vn_yer.z) * 0.25);
	float vn_pur = 0.30;
	float vn_par = 0.5;
	float vn_yn = 1.0;      // yansıma payı
	// panel aralıkları
	float d = 1.0;
	vec2 p = vn_yer.xy;
	if (vn_ykk) {
		d = min(d, vn_dq(vec2(0.105, -0.128), vec2(0.097, 0.193), p));
		d = min(d, vn_dq(vec2(-0.150, -0.128), vec2(-0.150, 0.190), p));
		d = min(d, min(vn_dq(vec2(-0.150, -0.128), vec2(0.165, -0.128), p), vn_dq(vec2(-0.150, 0.190), vec2(0.097, 0.193), p)));
		d = min(d, vn_dq(vec2(0.346, -0.098), vec2(0.349, 0.058), p));
		d = min(d, min(vn_dq(vec2(0.097, 0.193), vec2(0.246, 0.193), p), vn_dq(vec2(0.246, 0.193), vec2(0.349, 0.058), p)));
		d = min(d, abs(vn_kut(p - vec2(-0.392, 0.004), vec2(0.019, 0.026), 0.006)));
	} else if (vn_ark) {
		p = vn_yer.zy;
		d = min(d, abs(vn_kut(p - vec2(0.0, 0.062), vec2(0.166, 0.138), 0.024)));
	} else if (vn_nn.y > 0.4 && vn_yer.x > 0.3 && vn_yer.y < 0.075) {
		p = vn_yer.zx;
		d = min(d, abs(vn_kut(p - vec2(0.0, 0.415), vec2(0.150, 0.048), 0.014)));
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
	vec2 vn_d1 = vn_t1;
	vec2 vn_d2 = vn_t2;
	float vn_cm = vn_n(vn_yer.xy * vec2(3.0, 7.0) + vn_yer.z) * 0.35 + vn_n(vn_yer.xy * 17.0) * 0.12;
	float vn_kir = smoothstep(-0.055, -0.160, vn_yer.y + vn_cm * 0.35) * 0.75;
	vn_kir = max(vn_kir, (1.0 - smoothstep(0.10, 0.17, min(length(vn_d1 + vec2(0.05, 0.0)), length(vn_d2 + vec2(0.05, 0.0))) + vn_cm * 0.20)) * 0.6);
	if (vn_ark) { vn_kir = max(vn_kir, smoothstep(0.10, -0.10, vn_yer.y + vn_cm * 0.5) * 0.38); }
	vn_k = mix(vn_k, vec3(0.115, 0.098, 0.078), vn_kir * 0.62);
	vn_pur = mix(vn_pur, 0.8, vn_kir);
	vn_yn *= 1.0 - vn_kir * 0.8;
	// marşpiyel ve ızgara çukuru: siyah plastik
	float vn_izg = vn_nn.x > 0.6 && vn_yer.x > 0.42 ? vn_kut(vn_yer.zy - vec2(0.0, -0.044), vec2(0.176, 0.0300), 0.008) : 1.0;
	if (vn_yer.y < -0.140 || vn_izg < 0.0) { vn_k = vec3(0.024, 0.025, 0.027); vn_pur = 0.62; vn_par = 0.35; vn_yn = 0.12; }
	else if (vn_izg < 0.0022) { vn_k = vec3(0.34, 0.35, 0.37); vn_pur = 0.22; vn_yn = 1.3; }
	vec3 vn_wnn = normalize(vn_wn);
	vec3 vn_gz = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float vn_f = pow(1.0 - clamp(dot(vn_wnn, vn_gz), 0.0, 1.0), 4.0);
	vec3 vn_ref = reflect(-vn_gz, vn_wnn);
	float vn_dik = 1.0 - step(0.6, abs(vn_nn.y));
	vec2 vn_mp = (vn_ykk ? vn_yer.xy : (vn_dik > 0.5 ? vn_yer.zy : vn_yer.xz)) * 5.0;
	vec3 vn_dm = vn_damla(vn_mp, vn_dik, vn_uz);
	vn_dm *= mix(0.12, 1.0, smoothstep(-0.05, 0.05, vn_n(vn_mp * 0.31 + 3.7) + vn_n(vn_mp * 0.11) * 0.8));      // yer yer seyrelir, yer yer toplanır
	float vn_rf = mix(0.085, 0.66, vn_f) * vn_yn;
	// camlar: yuvarlak köşeli, kabarık lastik fitilli; içeride koltuk başları, arkada ısıtma telleri
	bool vn_on = !vn_ykk && vn_nn.x > 0.45 && vn_yer.y > 0.050;
	float vn_ce = vn_camlar(vn_yer, vn_ykk, vn_on, !vn_ykk && vn_nn.x < -0.6);
	float vn_kes = 0.0;
	float vn_kn = max(vn_px, 0.0002);
	float vn_cam = 1.0 - smoothstep(-vn_kn, vn_kn, vn_ce);
	float vn_fit = (1.0 - smoothstep(0.0052 - vn_kn, 0.0052 + vn_kn, vn_ce)) * (1.0 - vn_cam);
	vn_k *= 1.0 - 0.45 * (1.0 - vn_fit) * (1.0 - vn_cam) * exp(-max(vn_ce - 0.0052, 0.0) * 420.0);      // fitilin sacdaki gölgesi
	if (vn_fit > 0.0) {      // fitil: dış kenarı ışık alan yuvarlak lastik
		float fy = clamp(vn_ce / 0.0052, 0.0, 1.0);
		vn_k = mix(vn_k, vec3(0.020) + vec3(0.085) * exp(-pow((fy - 0.62) * 4.5, 2.0)), vn_fit);
		vn_pur = mix(vn_pur, 0.48, vn_fit);
		vn_rf *= 1.0 - 0.9 * vn_fit;
	}
	if (vn_cam > 0.0) {
		vec3 ci = mix(vec3(0.010, 0.011, 0.014), vec3(0.052, 0.051, 0.056), smoothstep(0.055, 0.175, vn_yer.y));
		float cb = 1.0;
		if (vn_ykk) {
			float kay = (vn_gz.x + vn_gz.z) * 0.02;
			for (int i = 0; i < 4; i++) {
				vec2 q = vn_yer.xy - vec2(-0.345 + float(i) * 0.170 + kay, 0.096);
				cb = min(cb, min(vn_kut(q, vec2(0.018, 0.021), 0.008), vn_kut(q + vec2(0.004, 0.050), vec2(0.024, 0.036), 0.010)));
			}
			// sürgülü camın ve ön kelebek camının dikmesi
			float dk = min(abs(vn_yer.x + 0.0365), abs(vn_yer.x - 0.268));
			ci = mix(ci, vec3(0.022), 1.0 - smoothstep(0.0018, 0.0018 + vn_kn, dk));
		} else if (vn_on) {
			for (int i = 0; i < 2; i++) { cb = min(cb, vn_kut(vn_yer.zy - vec2(-0.085 + 0.170 * float(i) + vn_gz.z * 0.03, 0.100), vec2(0.026, 0.026), 0.010)); }
			cb = min(cb, length((vn_yer.zy - vec2(0.085 - vn_gz.z * 0.02, 0.066)) * vec2(1.0, 1.4)) - 0.036);      // direksiyon
		} else {
			float vn_cy = vn_yer.y - 0.081;
			float tel = 1.0 - smoothstep(0.0004, 0.0004 + vn_px, abs(fract(vn_cy / 0.0115) - 0.5) * 0.0115);
			ci = mix(ci, vec3(0.16, 0.085, 0.045), tel * 0.45 * step(vn_ce, -0.012));
		}
		ci = mix(ci, vec3(0.006, 0.006, 0.008), 1.0 - smoothstep(-0.001, 0.002, cb));
		ci *= 0.35 + 0.65 * smoothstep(0.0, 0.010, -vn_ce);      // çerçevenin gölgesi
		vn_k = mix(vn_k, ci, vn_cam);
		vn_pur = mix(vn_pur, 0.06, vn_cam);
		vn_par = mix(vn_par, 0.75, vn_cam);
		vn_rf = mix(vn_rf, mix(0.30, 0.95, vn_f), vn_cam);
		vn_kes = vn_cam;
	}
	if (vn_tip.z < 0.5) {      // yan aynanın camı: kara çerçeve içinde gerçek yansıma
		float ay = vn_kut(vn_tip.xy, vec2(0.97, 0.97), 0.22);
		float ai = 1.0 - smoothstep(-0.06, -0.03, ay);
		if (ay > 0.0) { discard; }
		vn_k = mix(vec3(0.016), vec3(0.03, 0.032, 0.036), ai);
		vn_rf = ai * 0.95;
		vn_pur = mix(0.6, 0.04, ai);
		vn_kes = 1.0;
		vn_dm *= 0.5;
	}
	vec3 vn_o = vn_ortam(vn_ref, vn_wp, vn_kes) * vn_ort;
	vn_k *= 1.0 - vn_rf * 0.6;
	vn_k *= 1.0 - 0.42 * vn_dm.z;
	ALBEDO = vn_k;
	EMISSION = vn_o * (vn_rf + vn_dm.x * 0.10) + vec3(0.62, 0.58, 0.56) * vn_dm.y * 0.55 * vn_ort;
	ROUGHNESS = mix(vn_pur, 0.08, vn_dm.x);
	SPECULAR = vn_par;
	if (!FRONT_FACING) { ALBEDO = vec3(0.008); EMISSION = vec3(0.0); ROUGHNESS = 1.0; SPECULAR = 0.0; }      // çamurluğun içi
}
