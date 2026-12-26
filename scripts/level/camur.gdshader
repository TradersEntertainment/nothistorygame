shader_type spatial;
render_mode cull_back;
// ÇAMUR TARLASI (camur.gd kurar): tek "islak" sayısı rengi, parlaklığı ve birikintinin boyunu yönetir. Birikinti biçimleri betikle aynı listeden.
uniform sampler2DArray d_renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray d_normal : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform float islak : hint_range(0.0, 1.0) = 1.0;
uniform float bulut : hint_range(0.0, 1.0) = 0.0;      // bulut gölgesinin koyuluğu
uniform float bulut_yer = 0.0;                          // gölgelerin kaydığı yol (m)
uniform int su_n = 0;
uniform vec4 su_a[24];      // merkez xz, yarı boy xz
uniform vec4 su_b[24];      // cos, sin, köşe yarıçapı, kuruyunca çekilme (m)
uniform int tek_n = 0;
uniform vec4 tek[16];       // tekerlek izi parçaları: x, z → x, z
uniform float ayak = 0.0;   // ayak izi yoğunluğu
uniform vec3 c_camur : source_color = vec3(0.182, 0.126, 0.080);
uniform vec3 c_kuru : source_color = vec3(0.215, 0.160, 0.100);      // kuru toprak: 0.33 güneşte patlak kum oluyordu
uniform vec3 c_ot : source_color = vec3(0.158, 0.162, 0.078);
uniform vec3 c_ekin : source_color = vec3(0.29, 0.262, 0.135);
varying vec3 yp;            // tarlanın yereli

const vec3 ORT[4] = vec3[4](vec3(0.100, 0.320, 0.026), vec3(0.371, 0.247, 0.050), vec3(0.245, 0.116, 0.041), vec3(0.046, 0.032, 0.023));

void vertex() {
	yp = VERTEX;
}

vec3 doku(int i, vec2 p, float s) {
	vec3 a = texture(d_renk, vec3(p / s, float(i))).rgb;
	vec3 b = texture(d_renk, vec3(vec2(p.x * 0.8 - p.y * 0.6, p.x * 0.6 + p.y * 0.8) / (s * 1.7) + 0.31, float(i))).rgb;
	return clamp(mix(a, b, 0.45) / ORT[i], vec3(0.2), vec3(2.4));
}
vec2 egim(int i, vec2 p, float s) {
	return texture(d_normal, vec3(p / s, float(i))).rg * 2.0 - 1.0;
}

float rast(vec2 q) {
	return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453);
}

// Tekerlek izi: x derinlik 0..1 (oluğun dibi), y kenara sıkışan çamur, zw oluğun yanına doğru yön
vec4 tekerlek(vec2 p, float kir) {
	vec4 r = vec4(0.0);
	for (int i = 0; i < tek_n; i++) {
		vec2 a = tek[i].xy;
		vec2 v = tek[i].zw - a;
		float u = length(v);
		v /= u;
		vec2 q = p - a;
		float boyuna = dot(q, v);
		vec2 dik = vec2(-v.y, v.x);
		float yana = dot(q, dik) + sin(boyuna * 0.55 + float(i)) * 0.10 + (kir - 0.5) * 0.10;
		float k = abs(yana) - 0.74;
		float uc = smoothstep(-0.6, 0.4, boyuna) * smoothstep(-0.6, 0.4, u - boyuna);
		float o = (1.0 - smoothstep(0.015, 0.085, abs(k) + (kir - 0.5) * 0.05)) * uc;
		float s = smoothstep(0.075, 0.105, abs(k)) * (1.0 - smoothstep(0.12, 0.20, abs(k))) * uc;
		if (o + s > r.x + r.y) {
			r = vec4(o, s, dik * sign(yana) * sign(k) * (o * (1.0 - o) * 4.0 - s * 0.6));
		}
	}
	return r;
}

// Ayak izi: gözde en çok bir taban; dönüş: derinlik
float taban(vec2 p, float yogun) {
	vec2 g = p / 0.46;
	vec2 h = floor(g);
	if (rast(h + 4.7) > yogun) {
		return 0.0;
	}
	float t = (rast(h) - 0.5) * 1.5 + 0.35;
	vec2 q = (fract(g) - 0.5 - (vec2(rast(h + 1.3), rast(h + 2.9)) - 0.5) * 0.24) * 0.46;
	q = vec2(q.x * cos(t) - q.y * sin(t), q.x * sin(t) + q.y * cos(t));
	float on = length((q - vec2(0.0, 0.045)) / vec2(0.047, 0.085));
	float topuk = length((q + vec2(0.0, 0.090)) / vec2(0.036, 0.042));
	return 1.0 - smoothstep(0.82, 1.08, min(on, topuk));
}

void fragment() {
	vec2 p = yp.xz;
	float uzak = length(VERTEX);
	vec2 n1 = texture(gurultu, p / 6.7).rg;
	vec2 n2 = texture(gurultu, p.yx / 23.0 + 0.37).rg;
	vec2 n3 = texture(gurultu, p / 91.0 + 0.13).rg;
	float ince = 1.0 - smoothstep(25.0, 110.0, uzak);

	// Birikinti: betikteki listeden işaretli uzaklık, kenarı gürültüyle kırık
	float d = 100.0;
	for (int i = 0; i < su_n; i++) {
		vec2 q = p - su_a[i].xy;
		q = vec2(q.x * su_b[i].x - q.y * su_b[i].y, q.x * su_b[i].y + q.y * su_b[i].x);
		vec2 e = abs(q) - su_a[i].zw + su_b[i].z;
		float k = length(max(e, vec2(0.0))) + min(max(e.x, e.y), 0.0) - su_b[i].z;
		d = min(d, k + (1.0 - islak) * su_b[i].w);
	}
	d += (n1.x - 0.5) * 0.75 * mix(0.7, 1.0, ince) + (n2.y - 0.5) * 0.9;
	float su = 1.0 - smoothstep(-0.05, 0.05, d);
	float kiyi = (1.0 - smoothstep(0.0, 1.1, d)) * (1.0 - su);

	// Ot: tümsekte (köşe rengi) ve uzakta ekin tarlaları; çiğnenmiş yerde çamur
	float cignenmis = COLOR.g;
	float ot = clamp(COLOR.r + smoothstep(0.30, 0.52, n2.x + (n1.y - 0.5) * 0.35) * (1.0 - cignenmis) * 0.9, 0.0, 1.0);
	ot *= 1.0 - su;
	ot *= 1.0 - kiyi * 0.7 * (1.0 - COLOR.r);
	ot -= COLOR.r * 0.62 * smoothstep(0.46, 0.62, n1.y * 0.65 + n2.x * 0.35);      // tümseğin otu çiğnenmiş: yer yer çamur
	ot = smoothstep(0.25, 0.75, ot + (n1.x - 0.5) * 0.7);
	vec2 hc = floor(vec2(p.x + p.y * 0.12, p.y - p.x * 0.05) / vec2(130.0, 90.0));
	float tar = fract(sin(dot(hc, vec2(12.9898, 78.233))) * 43758.5453);

	vec3 cam = doku(3, p, 2.6) * 0.55 + doku(2, p, 3.1) * 0.45;
	vec3 toprak = c_camur * cam * mix(1.0, 0.86, islak);
	toprak = mix(c_kuru * mix(cam, doku(2, p, 3.1), 0.6), toprak, smoothstep(0.05, 0.75, islak + (n1.y - 0.5) * 0.35 + kiyi * 0.4));
	vec3 yesil = mix(c_ot, c_ekin, clamp(COLOR.b * smoothstep(0.35, 0.8, tar + n3.x * 0.3) + (n2.y - 0.45) * 0.8, 0.0, 1.0)) * mix(doku(0, p, 2.4), doku(1, p, 2.9), 0.45);
	yesil = mix(yesil, toprak, COLOR.r * 0.35);      // ezik ota çamur bulaşmış
	vec3 r = mix(toprak, yesil * mix(1.0, 0.82, islak), ot);
	r *= mix(1.0, 0.46, kiyi * islak);
	r *= mix(1.0, 0.62, (1.0 - smoothstep(0.0, 0.38, d)) * (1.0 - su) * mix(0.35, 1.0, islak));      // suyun hemen kıyısı: koyu ıslak halka
	float yakin = 1.0 - smoothstep(9.0, 26.0, uzak);
	vec4 tk = tekerlek(p, n1.x) * (1.0 - su) * (1.0 - smoothstep(45.0, 90.0, uzak));
	float ay = taban(p, ayak * smoothstep(0.40, 0.62, n2.x) * cignenmis * 0.75) * yakin * (1.0 - su) * (1.0 - ot) * (1.0 - tk.x);
	r *= 1.0 - (0.52 * tk.x + 0.40 * ay) * mix(0.65, 1.0, islak);
	r *= 1.0 + 0.07 * tk.y;
	r *= 0.88 + 0.24 * n3.y;
	// Sürüm yönünde uzun ton geçişleri: çamur uzaktan tek renk duruyordu
	vec2 sr = vec2(dot(p, vec2(0.966, 0.259)), dot(p, vec2(-0.259, 0.966)));
	float sira = texture(gurultu, vec2(sr.x / 70.0, sr.y / 5.5)).r * 0.6 + texture(gurultu, vec2(sr.x / 160.0 + 0.3, sr.y / 19.0)).g * 0.4;
	r *= 1.0 + clamp((sira - 0.5) * 1.5, -0.26, 0.26) * smoothstep(3.0, 14.0, uzak) * (1.0 - ot * 0.6);

	// Yaş çamur yer yer parlar (sığ su filmi); gerçek birikinti gibi durmasın diye kısık ve yalnız yakında
	float film = smoothstep(0.56, 0.72, n1.x * 0.6 + n2.y * 0.4) * islak * (1.0 - ot) * ince;
	r *= 1.0 - 0.38 * film;      // su çekmiş çamur koyudur; yalnız parlasa kireç lekesi gibi okunuyor
	float pur = mix(mix(0.93, 0.66, islak), 0.96, ot);
	pur = mix(pur, 0.34, film * 0.75);
	pur = mix(pur, 0.42, kiyi * islak * 0.8);
	pur = mix(pur, 0.16, clamp(tk.x * smoothstep(0.50, 0.66, n1.y) + ay * 0.55, 0.0, 1.0) * islak);      // olukta ve tabanda su birikmiş

	vec2 eg = mix(egim(3, p, 2.6), egim(0, p, 2.4), ot) * mix(1.0, 0.45, film) * mix(0.35, 1.0, ince);
	vec2 dal = (texture(gurultu, p / 1.9 + vec2(TIME * 0.018, TIME * 0.011)).rg + texture(gurultu, p.yx / 1.3 - vec2(TIME * 0.014, 0.0)).rg - 1.0) * 0.05 * ince;
	eg += tk.zw * 0.5;
	eg = mix(eg * 1.15, dal, su);
	vec3 ny = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * vec3(0.0, 1.0, 0.0));
	vec3 nx = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * vec3(1.0, 0.0, 0.0));
	vec3 nz = normalize(mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX) * vec3(0.0, 0.0, 1.0));
	vec3 n = normalize(mix(NORMAL, ny, su) + nx * eg.x * 0.9 + nz * eg.y * 0.9);
	NORMAL = n;

	float bl = smoothstep(0.42, 0.62, texture(gurultu, (p + vec2(bulut_yer, bulut_yer * 0.35)) / 260.0).r) * bulut;
	ALBEDO = mix(r, c_camur * vec3(0.30, 0.29, 0.28), su) * (1.0 - 0.42 * bl);
	ROUGHNESS = mix(pur, 0.045, su);
	SPECULAR = mix(mix(0.25, 0.5, islak * (1.0 - ot)), 0.72, su);
	METALLIC = 0.0;
}
