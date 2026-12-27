shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Tahtın arkasındaki bezde sırma işli şemse (Otag): sivri dilimli gövde, palmet kuşağı, lacivert göbekte sekiz yapraklı çiçek,
// altta ve üstte salbek. Çizim parça başına: her uzaklıkta keskin (oylama 2: "düz sarı daire").
uniform float oran = 1.45;      // dörtgenin boyu / eni

float dilim(float a, float n, float ic, float dis, float us) {
	return mix(ic, dis, pow(abs(cos(a * n * 0.5)), us));
}

float dol(float d, float k) {
	return smoothstep(k, -k, d);
}

void fragment() {
	vec2 p = (UV - vec2(0.5)) * 2.0 * vec2(1.0, oran);
	float r = length(p);
	float a = atan(p.x, p.y);
	float k = max(fwidth(p.x), fwidth(p.y)) * 0.8 + 0.001;
	vec3 altin = vec3(0.86, 0.6, 0.2);
	vec3 acik = vec3(0.97, 0.8, 0.42);
	vec3 bordo = vec3(0.5, 0.05, 0.07);
	vec3 laci = vec3(0.1, 0.2, 0.42);
	float disi = r - dilim(a, 16.0, 0.84, 0.99, 0.7);
	float dolu = dol(disi, k);
	vec3 c = altin;
	c = mix(c, bordo, dol(r - dilim(a, 16.0, 0.76, 0.875, 0.7), k));
	// Palmet kuşağı: on altı yaprak, içinde ince damar; aralarında üç nokta
	float la = (fract(a / TAU * 16.0 + 0.5) - 0.5) * TAU / 16.0;
	float yb = sin(PI * clamp((r - 0.55) / 0.27, 0.0, 1.0));
	float yp = abs(la) * r - 0.082 * yb * mix(1.0, 0.55, smoothstep(0.62, 0.82, r));
	c = mix(c, acik, dol(yp, k) * step(0.55, r) * step(r, 0.82));
	c = mix(c, bordo, dol(abs(la) * r - 0.012 * yb, k) * step(0.58, r) * step(r, 0.76));
	float ara = (fract(a / TAU * 16.0) - 0.5) * TAU / 16.0;
	c = mix(c, acik, dol(length(vec2(ara * r, r - 0.72)) - 0.02, k));
	c = mix(c, altin, dol(abs(r - 0.545) - 0.013, k));
	// Göbek
	c = mix(c, acik, dol(r - dilim(a, 8.0, 0.4, 0.52, 0.7), k));
	c = mix(c, laci, dol(r - dilim(a, 8.0, 0.365, 0.48, 0.7), k));
	c = mix(c, acik, dol(r - 0.37 * pow(abs(cos(a * 4.0)), 0.75), k));
	c = mix(c, bordo, dol(r - 0.26 * pow(abs(cos(a * 4.0)), 1.1), k));
	c = mix(c, altin, dol(r - 0.1, k));
	c = mix(c, laci, dol(r - 0.05, k));
	// Salbekler (gövdenin altında ve üstünde sivri damla) ve bağ noktası
	vec2 s = vec2(p.x, abs(p.y) - 1.24);
	float en = 0.15 * sqrt(max(1.0 - pow(abs(s.y) / 0.19, 1.4), 0.0));
	float sal = dol(abs(s.x) - en, k) * step(abs(s.y), 0.19);
	c = mix(c, altin, sal);
	c = mix(c, bordo, dol(abs(s.x) - en * 0.62, k) * step(abs(s.y), 0.125));
	c = mix(c, acik, dol(length(s) - 0.035, k));
	float bag = dol(length(vec2(p.x, abs(p.y) - 1.02)) - 0.035, k);
	c = mix(c, altin, bag);
	dolu = max(dolu, max(sal, bag));
	// Sırma iplik: ince çapraz sarım
	float yak = 1.0 - smoothstep(0.004, 0.02, k);
	c *= 0.93 + 0.12 * yak * sin((p.x + p.y * 0.6) * 170.0);
	ALBEDO = pow(c, vec3(1.2));
	ROUGHNESS = 0.8;
	EMISSION = ALBEDO * 0.1;
	ALPHA = dolu;
}
