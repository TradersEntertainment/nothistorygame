// Taht salonunun kendi ışığı (F2, KARAR 12). Yer: salonun kökü (EMPEROR_POS), x+ kapı, z+ güney. bizans_ic_kit.gd ist3d ve bizans gölgelendiricilerine ekler.
// Güneş kuzey pencerelerinden girer ve yere, duvara, tahta yumuşak düşer (gölge haritası burada keskin, yapışık bir leke veriyordu); cilalı döşeme kapıyı ve kandilleri yansıtır.
uniform mat4 salon_ters = mat4(1.0);                                         // dünya → salon
uniform vec3 salon_gunes_renk = vec3(0.0);
uniform vec3 salon_kapi_renk = vec3(0.0);
uniform vec3 salon_mum_renk = vec3(0.0);
uniform float salon_yon = 1.0;                                               // güneşin/ayın kapalı salona sızan payı: gece 0 (duvar diplerinde mavi şerit bırakıyordu)
uniform float salon_serin = 0.0;                                             // gece: kandilin erişmediği yer serin, altı sıcak
uniform vec4 salon_havuz_ayar = vec4(0.9, 1.08, 0.66, 1.06);                // kandil altı dışında ve altında çarpan · kuytuda ve açıkta çarpan
const vec3 SGY = vec3(-0.335, -0.743, 0.579);                               // salon.py GUNES

float salon_pencere(vec2 q, float n, float R, float a, float s, float b) {
	float dx = q.x + 2.3 - 3.6 * clamp(floor((q.x + 2.3) / 3.6 + 0.5), 0.0, n - 1.0);
	vec2 kf = vec2(dx, q.y - a) / 0.24; float dl = length((fract(kf) - 0.5) * 0.24), kfs = smoothstep(0.094 + b * 0.5, 0.094 - b * 0.5, dl);      // mermer kafesin yuvarlak delikleri
	return smoothstep(R + b, R - b, length(vec2(dx, max(q.y - s, 0.0)))) * smoothstep(a - b, a + b, q.y) * (0.22 + 1.25 * kfs);
}
vec3 salon_gunes(vec3 p, vec3 N) {
	bool orta = p.z > -4.0 && p.z < 4.01, yan = p.z < -4.7 && p.z > -7.96;
	if (!(orta || yan) || salon_gunes_renk.r < 0.001) { return vec3(0.0); }
	float t = (p.z + (orta ? 4.05 : 8.0)) / SGY.z, b = 0.025 + 0.0055 * t; vec2 q = (p - SGY * t).xy;
	float m = orta ? salon_pencere(q, 4.0, 0.48, 6.85, 7.70, b) : salon_pencere(q, 2.0, 0.42, 3.15, 4.05, b);
	return salon_gunes_renk * m * max(dot(N, -SGY), 0.0);
}
// kuytu derinleşir, ışık alan yer yerinde kalır: yan sahınlar ve köşeler geride durur
vec3 salon_derin(float pay, vec3 p, vec3 N) {
	float bx = p.x - 1.3 - 3.6 * clamp(floor((p.x - 1.3) / 3.6 + 0.5), 0.0, 2.0), yx = p.x + 2.3 - 3.6 * clamp(floor((p.x + 2.3) / 3.6 + 0.5), 0.0, 3.0), yz = abs(p.z) - 6.3, yy = N.y > 0.6 ? 0.0 : p.y - 3.4, tx = p.x + 3.3;
	float h = max(max(exp(-(bx * bx + p.z * p.z) / 3.4), 0.85 * exp(-(yx * yx + yz * yz + 0.5 * yy * yy) / 1.9)), exp(-(tx * tx + p.z * p.z) / 5.0));
	float yan = smoothstep(4.0, 5.6, abs(p.z));                                // yan sahınlar orta sahından koyu
	float nis = smoothstep(-2.95, -3.35, p.x) * smoothstep(1.55, 1.05, abs(p.z)) * smoothstep(3.4, 2.7, p.y) * smoothstep(0.15, 0.5, p.y);      // tahtın içi ve arkasındaki kumaş: önünde duran imparator ayrılsın
	return mix(vec3(1.0), mix(vec3(0.66, 0.90, 1.42), vec3(1.05, 1.0, 0.92), clamp(h * 1.25, 0.0, 1.0)), salon_serin) * (1.0 - 0.40 * nis) * mix(salon_havuz_ayar.z, salon_havuz_ayar.w, smoothstep(0.02, 0.24, pay)) * mix(salon_havuz_ayar.x, salon_havuz_ayar.y, h) * (1.0 - 0.16 * yan) * (1.0 + 0.30 * exp(-(tx * tx + p.z * p.z) / 6.0));
}
// eşiğin içi gün altında bembeyaz patlamasın: parlak uç yumuşak kapanır
vec3 salon_kis(vec3 isi) {
	float l = max(isi.r, max(isi.g, isi.b));
	return l > 0.70 ? isi * ((0.70 + 0.42 * (1.0 - exp(-(l - 0.70) / 0.42))) / l) : isi;
}
// halının kenarındaki değme gölgesi
float salon_hali(vec3 p) {
	if (p.y > 0.03 || p.x < -2.8 || p.x > 8.76) { return 1.0; }
	float z = p.z - 0.016 * sin(p.x * 1.15) - 0.008 * sin(p.x * 2.9 + 1.0);      // salon.py yeniden(): halının eğrisi
	return 1.0 - 0.55 * exp(-max(abs(z) - 0.82, 0.0) / 0.045);
}
vec3 salon_cila(vec3 p, vec3 V, vec3 N, float temiz) {
	if (p.y > 0.06 || N.y < 0.8) { return vec3(0.0); }
	vec3 R = reflect(-V, N), o = vec3(0.0); float F = 0.035 + 0.62 * pow(1.0 - clamp(V.y, 0.0, 1.0), 4.0);
	if (R.x > 0.02 && abs(p.z) < 4.2) {
		float t = (10.5 - p.x) / R.x, b = 0.12 + 0.045 * t; vec2 h = (p + R * t).yz;
		o += salon_kapi_renk * smoothstep(-b, b, h.x) * smoothstep(3.6 + b, 3.6 - 2.0 * b, h.x) * smoothstep(1.2 + b, 1.2 - b, abs(h.y));
	}
	float ry = max(R.y, 0.06), t1 = 4.8 / ry, t2 = 3.5 / ry; vec2 h1 = (p + R * t1).xz, h2 = (p + R * t2).xz;
	float d1 = length(vec2(h1.x - 1.3 - 3.6 * clamp(floor((h1.x - 1.3) / 3.6 + 0.5), 0.0, 2.0), h1.y)), w1 = 0.34 + 0.05 * t1, d2 = length(vec2(h2.x + 2.3 - 3.6 * clamp(floor((h2.x + 2.3) / 3.6 + 0.5), 0.0, 3.0), abs(h2.y) - 6.3)), w2 = 0.26 + 0.04 * t2;
	o += salon_mum_renk * (exp(-d1 * d1 / (w1 * w1 * 2.6)) + 0.45 * exp(-d2 * d2 / (w2 * w2 * 2.0)));
	return o * F * temiz;
}
