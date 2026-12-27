shader_type spatial;
render_mode cull_back, depth_draw_never;
// Üstüne çamur sıçramış kişi ya da eşya (camur_sivama.gd kurar): ağın ikinci geçişi. Leke sıçramanın geldiği yüzdedir; etek ve
// bacakta sık ve ince, göğüste birkaç iri damla, damladan aşağı akan iz; yüz okunur kalır. oran 0 temiz … 1 baştan aşağı.
// Yaşken koyu ve hafif parlak, kuruyunca açılıp matlaşır ve çoğu dökülür (kuru). Desen kişinin yerelindedir: kişi dönünce kaymaz.
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform float oran : hint_range(0.0, 1.0) = 0.0;
uniform float kuru : hint_range(0.0, 1.0) = 0.0;
uniform mat4 yerel = mat4(1.0);         // dünya → kişinin yereli
uniform vec3 kaynak = vec3(0.0);        // sıçramanın geldiği yön (yerel, birim); sıfır: her yandan
uniform float boy = 1.75;               // ayaktan tepeye (m): yoğunluk buna göre dağılır
varying vec3 yp;
varying vec3 yn;

void vertex() {
	yp = (yerel * MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	yn = mat3(yerel) * (MODEL_NORMAL_MATRIX * NORMAL);
}

float rast(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float uclu(vec3 p, vec3 w) {
	return texture(gurultu, p.zy).r * w.x + texture(gurultu, p.xz).r * w.y + texture(gurultu, p.xy).r * w.z;
}

void fragment() {
	vec3 n = normalize(yn);
	vec3 w = pow(abs(n), vec3(4.0));
	w /= w.x + w.y + w.z + 0.0001;
	float yonlu = step(0.5, length(kaynak));
	float yuz = mix(1.0, smoothstep(-0.10, 0.55, dot(n, kaynak)), yonlu);
	float y = yp.y / boy;
	float kalan = oran * mix(1.0, 0.36, kuru);      // kuruyan çamurun çoğu dökülür
	// 1. İnce serpinti: dizde sık, belde seyrek, omuzdan yukarı yok. Gürültünün ortası 0,5, bu karışımın sapması 0,094
	float dik = mix(1.05, 0.50, smoothstep(0.10, 0.45, y)) * mix(1.0, 0.30, smoothstep(0.42, 0.68, y)) * (1.0 - smoothstep(0.70, 0.84, y));
	float c = clamp(kalan * dik * yuz, 0.0, 0.93);
	float g = uclu(yp * vec3(3.6, 2.3, 3.6), w) * 0.6 + uclu(yp * 11.0 + 0.37, w) * 0.4;
	float e = 0.5 + 0.094 * 4.91 * (pow(1.0 - c, 0.14) - pow(c + 0.0001, 0.14));
	float a = smoothstep(e - 0.035, e + 0.055, g) * step(0.004, c);
	// 2. İri damlalar ve akıntıları: gövdeyi saran ızgarada, göz başına en çok bir damla
	vec3 dis = yonlu > 0.5 ? kaynak : vec3(0.0, 0.0, 1.0);
	float yan = dot(yp, normalize(cross(vec3(0.0, 1.0, 0.0), dis + vec3(0.0001, 0.0, 0.0))));
	for (int k = 0; k < 2; k++) {
		vec2 olcu = k == 0 ? vec2(0.150, 0.30) : vec2(0.083, 0.17);
		vec2 q = vec2(yan, yp.y) / olcu + vec2(float(k) * 5.3 + 0.21, float(k) * 2.7);
		vec2 goz = floor(q);
		vec2 f = (q - goz) * olcu;
		float z = rast(goz + 3.1);
		float bas = smoothstep(0.78, 0.86, y);
		float olur = step(rast(goz + 17.7), kalan * mix(0.80, 0.30, bas));
		float r = mix(0.011, k == 0 ? 0.032 : 0.017, z * z) * mix(1.0, 0.6, bas);
		vec2 m = vec2(mix(0.3, 0.7, rast(goz + 9.4)), mix(0.72, 0.86, rast(goz + 5.9))) * olcu;
		vec2 d = f - m;
		float kir = (texture(gurultu, yp.xy * 5.0 + yp.z * 3.0).r - 0.5) * 0.05;
		float damla = 1.0 - smoothstep(r * 0.72, r * 1.12, length(d * vec2(1.0, 0.86)) + kir * r * 14.0);
		float boyu = mix(0.25, 0.62, rast(goz + 23.0)) * olcu.y;
		float ak = clamp(-d.y / boyu, 0.0, 1.0);
		float en = r * mix(0.50, 0.20, ak) * step(d.y, 0.0) * step(-d.y, boyu);
		float egri = d.x + (texture(gurultu, vec2(yp.y * 2.2, z)).r - 0.5) * 0.022 * ak;
		float iz = (1.0 - smoothstep(en * 0.55, en * 1.05 + 0.0004, abs(egri))) * step(0.0005, en) * mix(0.95, 0.45, ak);
		a = max(a, max(damla, iz) * olur * smoothstep(0.25, 0.60, yuz));
	}
	float ince = texture(gurultu, yp.xy * 6.3 + yp.z).g;
	ALBEDO = mix(vec3(0.100, 0.068, 0.043), vec3(0.290, 0.228, 0.152), kuru) * (0.80 + 0.40 * ince) * mix(1.12, 0.92, a);
	ROUGHNESS = mix(0.26, 0.95, kuru);
	SPECULAR = mix(0.55, 0.15, kuru);
	ALPHA = a * mix(0.95, 0.80, kuru);
}
