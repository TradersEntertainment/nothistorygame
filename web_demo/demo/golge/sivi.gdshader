shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_premul_alpha;
// Dökülen sıvı (yağ). tur 0: testiden namluya inen ip (UV.y boyu, UV.x çevresi) · tur 1: namlunun yanından süzülen ince tabaka
// (ağ namlunun yerelinde kurulur) · tur 2: yere düşecek şeyin gölgesi.
uniform int tur = 0;
uniform vec3 renk : source_color = vec3(0.90, 0.62, 0.14);
uniform float guc = 1.0;             // 0..1 görünürlük
uniform vec4 bas = vec4(0.0);        // tur 0: çıkış yeri (dünya)            tur 1: (açı0, z0, yarıçap, açı boyu)
uniform vec4 hizi = vec4(0.0);       // tur 0: ilk hız + uçuş süresi (w)     tur 1: (yarı en, yan: ±1, dolan pay, kuruyan pay)
uniform vec2 pay = vec2(0.0, 1.0);   // tur 0: ipin dolu aralığı (açarken ucu iner, keserken kuyruğu iner)
varying vec3 n_d;
varying vec3 bak;
varying vec2 yol;      // tur 0: (ipin payı, 0) · tur 1: (ortadan uzaklık m, değdiği yerden aşağı m)
float gur(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float puruz(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(gur(i), gur(i + vec2(1, 0)), f.x), mix(gur(i + vec2(0, 1)), gur(i + vec2(1, 1)), f.x), f.y); }
// Yağın kalınlığı: ortada kalın akıntı, iki yanda ayrı boylarda inen sızıntılar, altta ince ıslaklık. w: yana (m), v: aşağı (m)
float kalin(float w, float v) {
	float o = sin(v * 9.0 + 1.3) * 0.010 + sin(v * 23.0 - TIME * 2.1) * 0.004;
	float k = 1.0 * exp(-pow((w - o) / (0.034 + 0.034 * smoothstep(0.0, 0.5, v)), 2.0)) + 1.1 * exp(-(w * w + (v - 0.05) * (v - 0.05)) / 0.0042);
	for (int i = 0; i < 6; i++) {
		float s = float(i), yn = i % 2 == 0 ? 1.0 : -1.0;
		float kol = 0.05 + 0.075 * mod(s * 2.0, 5.0);      // her sızıntı akıntıdan ayrı bir yerde kopar
		float c = yn * (0.030 + 0.024 * s) * smoothstep(kol, kol + 0.42, v) + sin(v * (7.0 + s) + s * 2.4) * 0.010;
		float boy = 0.50 + 0.75 * gur(vec2(s, 3.0));
		k += (0.24 + 0.28 * gur(vec2(s, 9.0))) * exp(-pow((w - c) / (0.011 + 0.006 * gur(vec2(s, 5.0))), 2.0)) * smoothstep(kol, kol + 0.10, v) * (1.0 - smoothstep(boy - 0.05, boy, v));
	}
	return k * (0.86 + 0.28 * puruz(vec2(w * 26.0, v * 7.0 - TIME * 3.2)));
}
void vertex() {
	vec3 p; vec3 n;
	yol = vec2(0.0);
	if (tur == 0) {
		float u = mix(pay.x, pay.y, UV.y), t = u * hizi.w;
		p = bas.xyz + hizi.xyz * t + vec3(0.0, -4.9 * t * t, 0.0);
		vec3 y = normalize(hizi.xyz + vec3(0.0, -9.8 * t, 0.0) + vec3(0.0, -0.001, 0.0));
		vec3 a = normalize(cross(y, vec3(0.31, 0.0, 0.95))), b = cross(a, y);
		float c = UV.x * TAU;
		float r = mix(0.031, 0.013, sqrt(u)) * (1.0 + 0.10 * sin(TIME * 23.0 - u * 15.0) + 0.06 * sin(TIME * 41.0 - u * 31.0)) * guc;
		r *= 1.0 + 0.9 * smoothstep(0.80, 1.0, u);
		float bur = u * 11.0 - TIME * 2.6, yas = 0.42 * smoothstep(0.03, 0.30, u) + 0.55 * (1.0 - smoothstep(0.0, 0.16, u));      // yassı akar, düşerken burulur
		r *= 1.0 + yas * cos(2.0 * (c - bur * smoothstep(0.05, 0.3, u)));
		yol.x = u;
		n = normalize(a * cos(c) + b * sin(c) + (a * sin(c) - b * cos(c)) * yas * 1.4 * sin(2.0 * (c - bur * smoothstep(0.05, 0.3, u))));
		p += (a * cos(c) + b * sin(c) - n) * r;
		p += n * r + a * sin(TIME * 13.0 - u * 7.0) * 0.004;
	} else if (tur == 1) {
		float v = UV.y, x = UV.x * 2.0 - 1.0;
		float en = hizi.x;
		float ac = (bas.x - 0.06 + v * bas.w) * hizi.y;
		yol = vec2(x * en, v * bas.w * bas.z);
		n = vec3(sin(ac), cos(ac), 0.0);
		p = n * (bas.z + 0.012) + vec3(0.0, 0.0, bas.y + x * en);
		p = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
		n = normalize((MODEL_MATRIX * vec4(n, 0.0)).xyz);
	} else {
		p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
		n = vec3(0.0, 1.0, 0.0);
	}
	n_d = n;
	bak = CAMERA_POSITION_WORLD - p;
	POSITION = PROJECTION_MATRIX * (VIEW_MATRIX * vec4(p, 1.0));
	if (guc < 0.01) POSITION = vec4(2.0, 2.0, 2.0, 1.0);
}
void fragment() {
	if (tur == 2) {
		float u = max(0.0, 1.0 - length(UV - 0.5) * 2.0);
		ALBEDO = vec3(0.0);
		ALPHA = smoothstep(0.0, 0.55, u) * guc;
	} else {
		vec3 n = normalize(n_d), b = normalize(bak);
		vec3 g = normalize(vec3(-0.45, 0.72, 0.52));      // günün yönü (parıltı)
		float a = 0.94 * guc * (tur == 0 ? 1.0 - smoothstep(0.86, 1.0, yol.x) : 1.0);      // ipin ucu namludaki birikintiye karışır
		vec3 r = renk;
		if (tur == 1) {
			float x = UV.x * 2.0 - 1.0, v = UV.y;
			float k = kalin(yol.x, yol.y), k2 = kalin(yol.x + 0.006, yol.y), k3 = kalin(yol.x, yol.y + 0.012);
			float dolu = (1.0 - smoothstep(hizi.z - 0.12, hizi.z, v)) * smoothstep(hizi.w - 0.05, hizi.w + 0.2, v + 0.05);
			float ince = 0.20 * (1.0 - smoothstep(0.35, 0.95, abs(x) / (0.35 + 0.65 * smoothstep(0.0, 0.5, v))));      // ıslaklık
			// Sıvının kıyısı bellidir: ince ıslaklığın üstünde, kenarı koyu, ortası bal rengi damarlar
			a = min(0.94, ince * 1.3 + 0.86 * smoothstep(0.10, 0.34, k)) * dolu * smoothstep(1.0, 0.86, v) * (1.0 - smoothstep(0.80, 1.0, abs(x))) * guc;
			n = normalize(n + vec3(0.0, 0.0, (k - k2) * 3.4) + vec3(0.0, (k3 - k) * 1.2, 0.0));
			r = mix(vec3(0.20, 0.085, 0.008), renk, smoothstep(0.12, 0.95, k));
			r *= 0.86 + 0.30 * puruz(vec2(yol.x * 60.0, yol.y * 22.0 - TIME * 5.0));      // kaynayan yağın kıpırtısı
		} else {
			float ic = max(dot(n, b), 0.0);      // ipin ortası koyu bal, kıyısı ışığı geçirir; ince parlak çizgisi burulmayla gezer
			r = mix(renk * vec3(1.18, 1.10, 1.3), vec3(0.52, 0.27, 0.025), smoothstep(0.25, 0.95, ic));
			a = guc * mix(0.70, 0.95, ic) * (1.0 - smoothstep(0.86, 1.0, yol.x));
		}
		float yn = max(dot(normalize(g + b), n), 0.0);
		float p = pow(yn, 90.0) + 0.16 * pow(yn, 14.0);
		float f = pow(1.0 - max(dot(n, b), 0.0), 3.0);
		vec3 c = r * (0.46 + 0.62 * max(dot(n, g) * 0.6 + 0.4, 0.0)) + vec3(0.55, 0.60, 0.62) * f * (tur == 1 ? 0.22 : 0.05);
		ALBEDO = c * a + vec3(1.0, 0.94, 0.78) * p * 1.15 * a;
		ALPHA = a;
	}
	FOG = vec4(0.0);
}
