shader_type spatial;
// P11 ocak dumanı (ağ: Duman_0_k*). Üç şerit; köşe gölgelendiricisi dik eksende göze döndürür, yukarı doğru genişletir, rüzgâra eğer. UV: x en, y boy (0 dip, 1 tepe); COLOR.r = 0,1 + 0,15 × şerit.
// Ağ zemine (Ocak'la aynı dönüşüme) konur; kendisi kazanın yanından, 0,55 m yukarıdan başlar.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float guc = 1.0;       // 0 kapalı, 1 tam
uniform float gece = 0.0;      // 1: gövde koyulaşır, dibi ateşten ılık ışır
uniform vec3 hava = vec3(1.0);   // göğün rengi (parlaklığı 1'e çekilmiş): akşam dumanı da göğün rengini alır
uniform vec3 ruzgar = vec3(0.85, 0.0, 0.32);      // yön ve hız (dünya)
uniform float boy = 4.2;
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float gr(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }
varying float ev;
varying float kt;
varying float yak;
varying float uzk;
varying float yog;      // ocaktan ocağa değişen yoğunluk
void vertex() {
	kt = floor((COLOR.r - 0.1) / 0.15 + 0.5);
	vec3 o = MODEL_MATRIX[3].xyz;
	ev = fract(o.x * 0.37 + o.z * 0.19) * 40.0 + kt * 17.3;
	uzk = smoothstep(35.0, 150.0, distance(CAMERA_POSITION_WORLD, o));      // uzaktan ordugâhı ele veren duman: daha yüksek, daha geniş, daha dolgun
	float r1 = h2(floor(o.xz * 3.0) + 7.0), r2 = h2(floor(o.zx * 3.0) + 31.0), r3 = h2(floor(o.xz * 5.0) + 3.0);
	yog = mix(1.0, mix(0.30, 1.0, r2 * r2), uzk);      // uzakta her ocak başka tüter: kimi incecik, kimi dolgun
	float boyu = boy * mix(1.0, mix(1.5, 3.1, r1), uzk);
	float s = UV.y, t = TIME * 0.42 + ev;
	vec2 yon = normalize(ruzgar.xz);
	vec2 yan = vec2(-yon.y, yon.x);
	float eg = mix(s * s * 1.55 + s * 0.12, (pow(s, mix(1.1, 2.1, r3)) * mix(0.9, 2.6, r2) + sin(s * 6.0 + r1 * 6.3) * 0.16 * s) , uzk);      // yukarıda daha çok yatan gövde
	float kv = (sin(t * 1.3 - s * 5.0) * 0.16 + sin(t * 2.1 - s * 9.0 + 1.7) * 0.07) * smoothstep(0.05, 0.6, s);
	vec3 m = o + vec3(0.0, 0.55 + s * (boyu - 0.55), 0.0);
	m.xz += yon * (eg * mix(1.0, 1.7, uzk) + 0.27 + (kt - 1.0) * 0.10 * s) + yan * (kv * mix(1.0, 2.2, uzk) + (kt - 1.0) * (0.05 + mix(0.16, 0.55, uzk) * s));
	vec3 g = CAMERA_POSITION_WORLD - m; g.y = 0.0; g = normalize(g + vec3(1e-4, 0.0, 0.0));
	vec3 sag = normalize(cross(vec3(0.0, 1.0, 0.0), g));
	float en = mix(mix(0.17, 0.95, pow(s, 0.80)), mix(0.34, mix(2.4, 3.8, r3), pow(s, 0.62)), uzk) * (1.0 - 0.16 * kt);
	m += sag * (UV.x * 2.0 - 1.0) * en + g * (kt - 1.0) * 0.12;
	yak = smoothstep(0.6, 2.2, distance(CAMERA_POSITION_WORLD, m));      // içinden geçerken perde gibi kapanmaz
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(m, 1.0);
}
void fragment() {
	float s = clamp(UV.y, 0.0, 1.0), x = clamp(UV.x * 2.0 - 1.0, -1.0, 1.0), t = TIME * 0.42 + ev;      // MSAA köşe dışına taşırır: kelepçesiz pow(eksi) göğe ince çizgi basıyordu
	vec2 p = vec2(x * mix(0.5, 1.6, s) + ev, s * 4.6 - t * 1.05);
	float bz = gr(p * 0.9 + 3.1) - 0.5;
	float n = gr(p * vec2(1.5, 1.1) + bz * 1.3) * 0.55 + gr(p * vec2(3.1, 2.4) + bz * 1.8 + 7.0) * 0.30 + gr(p * vec2(6.5, 5.2) - 4.0) * 0.15;
	float kn = 1.0 - smoothstep(0.15, 1.0, abs(x + bz * 0.55));      // kenarı hiç görünmez
	float d = smoothstep(mix(0.12, 0.40, s), mix(0.52, 0.78, s), n + kn * 0.36 - 0.10);      // yukarıda parçalanır
	float a = d * kn * smoothstep(0.0, 0.20, s) * pow(1.0 - s, 0.62) * smoothstep(1.0, 0.80, s) * (1.0 - smoothstep(0.35, 0.98, abs(x)));
	vec3 gunduz = mix(vec3(0.60, 0.64, 0.70), vec3(0.74, 0.77, 0.81), n) * hava;
	vec3 karanlik = mix(mix(vec3(0.150, 0.165, 0.215), vec3(0.205, 0.215, 0.260), n), vec3(1.05, 0.50, 0.20), exp(-s * 5.5) * 0.90);
	ALBEDO = mix(gunduz, karanlik, gece);
	ALPHA = clamp(a * mix(0.30, 0.34, uzk) * yog * guc * yak, 0.0, 0.45);
}
