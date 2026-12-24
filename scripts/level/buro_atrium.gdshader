shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// Zaman Bürosu, çağlar salonu. tur 0 duvar (ceviz lambri, lacivert şam kumaşı, yaldızlı friz), 1 tavan (kasetler, yıldızlar), 2 mermer zemin
// (çapraz dama, pusula gülü, sarkaç halkası). Aplik ışığı ve köşe gölgesi yüzeyin içinde.
uniform int tur = 0;
uniform vec3 ofset;
uniform sampler2D kagit : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D siva : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wq;
varying vec3 wn;
const vec4 SINIR = vec4(2.2, -55.5, 16.0, -36.5);
void vertex() {
	wq = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - ofset;
	wn = normalize(mat3(MODEL_MATRIX) * NORMAL);
}
float cizgi(float d, float y, float w) { return 1.0 - smoothstep(y - w, y + w, abs(d)); }
vec3 mermer(vec3 r, vec3 dam, vec2 q) {
	vec2 k = q + (texture(siva, q * 0.31).rg - 0.5) * 0.9;
	float a = abs(texture(siva, k * vec2(0.16, 0.09)).g - 0.5);
	float b = abs(texture(siva, k.yx * vec2(0.37, 0.21) + 0.4).g - 0.5);
	r = mix(r, dam, 0.8 * (1.0 - smoothstep(0.0, 0.05, a)));
	r = mix(r, dam, 0.5 * (1.0 - smoothstep(0.0, 0.035, b)));
	r = mix(r, dam, 0.35 * smoothstep(0.45, 0.75, texture(siva, k * 0.07).g));
	return r * mix(0.86, 1.1, texture(siva, q * 0.11).g);
}
void fragment() {
	vec3 altin = vec3(0.62, 0.40, 0.13);
	vec3 r;
	vec3 nn = wn;
	float puruz = 0.8;
	float metal = 0.0;
	vec3 isi = vec3(0.0);
	float w = max(fwidth(wq.x) + fwidth(wq.z), 0.002);
	if (tur == 2) {
		vec2 q = wq.xz;
		w = max(max(fwidth(q.x), fwidth(q.y)), 0.0015);
		vec2 g = vec2(q.x + q.y, q.x - q.y) * 0.7071 / 0.92;
		vec2 c = floor(g);
		vec2 f = fract(g);
		float kare = mod(c.x + c.y, 2.0);
		vec2 kay = c * 3.7;
		vec3 krem = mermer(vec3(0.70, 0.64, 0.53), vec3(0.42, 0.34, 0.25), q + kay);
		vec3 laci = mermer(vec3(0.055, 0.085, 0.17), vec3(0.34, 0.40, 0.52), q + kay);
		r = mix(krem, laci, kare);
		vec2 e = min(f, 1.0 - f) * 0.92;
		r = mix(r, altin * 0.8, (1.0 - smoothstep(0.004, 0.006 + w, min(e.x, e.y))) * clamp(1.3 - w * 60.0, 0.25, 1.0));
		// duvar dibi kuşağı
		float d = min(min(q.x - SINIR.x, SINIR.z - q.x), min(q.y - SINIR.y, SINIR.w - q.y));
		r = mix(r, laci, step(d, 0.55));
		r = mix(r, krem, cizgi(d - 0.36, 0.07, w));
		float pir = max(cizgi(d - 0.55, 0.014, w), cizgi(d - 0.2, 0.01, w));
		// pusula gülü
		vec2 p = q - vec2(7.0, -46.0);
		float R = length(p);
		float a = atan(p.x, -p.y);
		if (R < 3.35) {
			r = mix(r, krem, 1.0 - smoothstep(3.32, 3.35, R));
			r = mix(r, laci, step(R, 2.86));
			for (int k = 1; k >= 0; k--) {
				float n = k == 0 ? 8.0 : 16.0;
				float boy = k == 0 ? 2.8 : 2.45;
				float s = 6.28318 / n;
				float t = mod(a + (k == 0 ? 0.0 : 0.0) + s * 0.5, s) - s * 0.5;
				float gen = s * 0.5 * clamp(1.0 - R / boy, 0.0, 1.0) * 1.55;
				float ic = 1.0 - smoothstep(gen - w / max(R, 0.2), gen, abs(t));
				vec3 kol = t > 0.0 ? (k == 0 ? krem : vec3(0.42, 0.19, 0.09)) : (k == 0 ? vec3(0.50, 0.30, 0.10) : vec3(0.22, 0.07, 0.05));
				r = mix(r, kol, ic);
			}
			float say = 6.28318 / 60.0;
			float ti = abs(mod(a + say * 0.5, say) - say * 0.5) * R;
			float bes = 6.28318 / 12.0;
			float tb = abs(mod(a + bes * 0.5, bes) - bes * 0.5) * R;
			r = mix(r, laci, (1.0 - smoothstep(0.008, 0.008 + w, ti)) * step(2.98, R) * step(R, 3.14));
			r = mix(r, laci, (1.0 - smoothstep(0.03, 0.03 + w, tb)) * step(2.95, R) * step(R, 3.22));
			pir = max(pir, max(cizgi(R - 3.3, 0.02, w), cizgi(R - 2.88, 0.016, w)));
		}
		// sarkacın halkası
		vec2 s2 = q - vec2(12.0, -38.5);
		float R2 = length(s2);
		if (R2 < 1.5) {
			r = mix(r, laci, 1.0 - smoothstep(1.28, 1.3, R2));
			float s = 6.28318 / 72.0;
			float ti = abs(mod(atan(s2.x, s2.y) + s * 0.5, s) - s * 0.5) * R2;
			pir = max(pir, (1.0 - smoothstep(0.006, 0.006 + w, ti)) * step(0.98, R2) * step(R2, 1.18));
			pir = max(pir, max(cizgi(R2 - 1.29, 0.018, w), max(cizgi(R2 - 0.94, 0.012, w), cizgi(s2.y, 0.01, w) * step(R2, 0.94))));
		}
		r = mix(r, altin, pir);
		puruz = mix(0.16, 0.3, pir) + 0.12 * texture(siva, q * 0.9).g;
		float gol = smoothstep(0.0, 0.5, d);
		r *= mix(0.55, 1.0, gol);
		SPECULAR = 0.55;
	} else if (tur == 1) {
		vec2 q = wq.xz;
		r = vec3(0.035, 0.05, 0.12) * mix(0.8, 1.25, texture(siva, q * 0.13).g);
		vec2 g = q / 0.9;
		vec2 c = floor(g);
		float h = fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
		float h3 = fract(h * 57.3);
		vec2 p = (fract(g) - 0.5 - (vec2(h, h3) - 0.5) * 0.6) * 0.9;
		float bo = mix(0.03, 0.10, h3 * h3);
		float yl = max(0.0, 1.0 - (abs(p.x) + abs(p.y) + 7.0 * sqrt(abs(p.x * p.y))) / bo);
		r = mix(r, altin * 1.3, smoothstep(0.0, 0.3, yl) * step(0.35, h));
		isi = altin * smoothstep(0.0, 0.3, yl) * step(0.35, h) * 0.35;
	} else {
		float u = abs(wn.x) > 0.5 ? wq.z : wq.x;
		float y = wq.y;
		w = max(max(fwidth(u), fwidth(y)), 0.0015);
		vec3 ceviz = mix(vec3(0.085, 0.040, 0.020), vec3(0.185, 0.092, 0.046), texture(siva, vec2(u * 0.9, y * 0.09)).g) * mix(0.85, 1.15, texture(siva, vec2(u * 3.1, y * 0.21)).g);
		float dal = texture(kagit, vec2(u, y) / vec2(1.15, 1.6)).r;
		vec3 kumas = mix(vec3(0.040, 0.062, 0.150), vec3(0.115, 0.135, 0.215), dal);
		kumas *= mix(0.88, 1.1, texture(siva, vec2(u, y) * 0.35).g);
		r = kumas;
		puruz = mix(0.85, 0.55, dal);
		float ey = 0.0;
		if (y < 1.86) {
			r = ceviz;
			puruz = 0.42;
			vec2 pn = vec2(mod(u, 1.15) - 0.575, y - 0.92);
			vec2 dd = abs(pn) - vec2(0.42, 0.56);
			float d = max(dd.x, dd.y);
			float yon = dd.x > dd.y ? 1.0 : 0.0;
			float pah = step(-0.05, d) * step(d, 0.0) - step(-0.12, d) * step(d, -0.07);
			vec3 yatay = abs(wn.x) > 0.5 ? vec3(0.0, 0.0, 1.0) : vec3(1.0, 0.0, 0.0);
			nn = normalize(wn + (yon > 0.5 ? yatay * sign(pn.x) : vec3(0.0, sign(pn.y), 0.0)) * pah * 0.9);
			r *= 1.0 - 0.35 * cizgi(d, 0.006, w);
			r = mix(r, altin * 0.8, cizgi(d + 0.06, 0.007, w));
			ey = (step(y, 0.2) + step(1.74, y));
			r *= mix(1.0, 1.25, ey) * (1.0 - 0.5 * cizgi(y - 0.2, 0.008, w)) * (1.0 - 0.5 * cizgi(y - 1.74, 0.01, w));
			r *= mix(0.62, 1.0, smoothstep(0.0, 0.35, y));
		} else {
			r *= mix(0.6, 1.0, smoothstep(1.86, 2.0, y));
			r = mix(r, altin, cizgi(y - 1.88, 0.02, w));
			// üst friz: iki yaldız çizgi arasında sekizgen yıldızlar
			float fr = step(6.05, y) * step(y, 6.55);
			r = mix(r, vec3(0.045, 0.05, 0.10), fr);
			vec2 s = vec2(mod(u, 0.5) - 0.25, y - 6.3);
			float a1 = max(abs(s.x), abs(s.y));
			float a2 = (abs(s.x) + abs(s.y)) * 0.7071;
			float yil = min(a1, a2);
			r = mix(r, altin, fr * (1.0 - smoothstep(0.12, 0.12 + w, yil)));
			r = mix(r, vec3(0.05, 0.07, 0.15), fr * (1.0 - smoothstep(0.075, 0.075 + w, yil)));
			r = mix(r, altin, max(cizgi(y - 6.05, 0.025, w), cizgi(y - 6.55, 0.025, w)));
			r *= mix(1.0, 0.6, smoothstep(6.6, 7.5, y));
		}
		// köşe gölgesi ve apliklerin sıcak havuzu
		float ku = abs(wn.x) > 0.5 ? min(u - SINIR.y, SINIR.w - u) : min(u - SINIR.x, SINIR.z - u);
		r *= mix(0.6, 1.0, smoothstep(0.0, 0.8, ku));
		if (abs(wn.z) > 0.5) {
			for (int i = 0; i < 3; i++) {
				vec2 k = vec2(u - (5.0 + float(i) * 4.0 + (i == 1 ? 0.2 : 0.0)), (y - 3.2) * 0.8);
				isi += (r * vec3(1.0, 0.62, 0.30) * 5.0 + vec3(0.11, 0.060, 0.022) * (0.55 + dal * 0.9)) * exp(-dot(k, k) * 0.85);
			}
		}
	}
	ALBEDO = r;
	EMISSION = isi;
	METALLIC = metal;
	ROUGHNESS = puruz;
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
}
