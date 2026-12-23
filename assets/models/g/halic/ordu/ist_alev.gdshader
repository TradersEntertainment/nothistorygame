shader_type spatial;
// P11 ocak alevi: göze dönük, arka arkaya dört kat. Ağdaki dört yüz (COLOR.r = sıra × 0,27) burada göze döndürülür. Her kat iki üç AYRI dil çizer: yeri, eni, boyu, evresi kendine ait; dipte alçak geniş gövdede birleşir.
// Oyunun kendi alevi (Flame) kullanılacaksa oba(…) sonucundaki "ates" noktaları yeter, bu ağ gizlenir.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform float guc = 1.0;
uniform float hale = 0.0;      // gece 1: alevin çevresindeki ılık hava ışıması; uzakta alevi seçtirir
uniform vec2 olcu = vec2(0.44, 0.84);      // yüzün yarı eni ve boyu (m); en uzun dil ~0,7 m: kazanın dibini yalar, içine girmez
float h2(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float gr(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h2(i), h2(i + vec2(1.0, 0.0)), f.x), mix(h2(i + vec2(0.0, 1.0)), h2(i + vec2(1.0, 1.0)), f.x), f.y); }
varying float ev;
varying float hl;
varying float kt;
void vertex() {
	kt = floor(COLOR.r / 0.27 + 0.5);
	ev = fract(MODEL_MATRIX[3].x * 0.37 + MODEL_MATRIX[3].z * 0.19) * 40.0 + kt * 13.7;
	hl = COLOR.g;
	vec4 o = MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0);
	float uz = length(o.xyz);
	if (hl > 0.5) {
		vec4 m = MODELVIEW_MATRIX * vec4(0.0, 0.45, 0.0, 1.0);
		m.xy += (UV * 2.0 - 1.0) * mix(1.5, 3.2, smoothstep(20.0, 160.0, uz)) * step(0.01, hale);
		m.z += 1.0;
		POSITION = PROJECTION_MATRIX * m;
	} else {
		float b = mix(1.0, 1.7, hale * smoothstep(50.0, 180.0, uz));
		vec3 yuk = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		vec3 on = normalize(-o.xyz); on = normalize(on - yuk * dot(on, yuk));      // dik eksende göze dönük
		vec3 sag = normalize(cross(yuk, on));
		vec3 m = o.xyz + (sag * (UV.x * 2.0 - 1.0) * olcu.x + on * (kt - 1.5) * 0.105 + yuk * (UV.y * olcu.y - 0.075)) * b;
		POSITION = PROJECTION_MATRIX * vec4(m, 1.0);
	}
}
// Bir dil: k = (yer, yarı en, boy, tohum). Dönen: x derinlik (0 kenar, 1 öz), y dil boyunca oran
vec2 dil(vec2 p, vec4 k, float t) {
	float s = k.w + ev;
	float h = k.z * (0.74 + 0.48 * gr(vec2(t * 0.85 + s * 3.1, s)));      // boyu nefes alır
	float q = p.y / h;
	float sal = (gr(vec2(s, q * 1.25 - t * 1.25)) - 0.5) * 1.9 * q + (gr(vec2(s + 5.0, q * 3.2 - t * 2.3)) - 0.5) * 0.95 * smoothstep(0.1, 0.8, q);      // kıvrılma uca doğru büyür
	float x = (p.x - k.x * (1.0 - 0.30 * q)) / k.y - sal * min(1.0, 0.085 / k.y);
	float en = pow(clamp(1.0 - q, 0.0, 1.0), 0.72) * mix(0.80, 1.0, smoothstep(0.0, 0.28, q));      // altta dolgun, uçta sivri
	float kn = gr(vec2(x * 1.6 + s, p.y * 9.0 - t * 3.0)) - 0.5;
	return vec2((en - abs(x) - kn * 0.55 * smoothstep(0.05, 0.7, q)) / max(en, 0.34) - 1.6 * smoothstep(0.90, 1.12, q), q);
}
void fragment() {
	if (hl > 0.5) {
		float q = max(1.0 - length(UV * 2.0 - 1.0), 0.0);
		ALBEDO = vec3(1.0, 0.46, 0.14);
		ALPHA = hale * q * q * (0.30 + 0.05 * gr(vec2(TIME * 5.0 + ev, ev)));
	} else {
		float t = TIME * (1.30 + 0.13 * kt) + ev;
		vec2 p = vec2((UV.x * 2.0 - 1.0) * olcu.x, UV.y * olcu.y);
		vec4 a1, a2, a3;
		if (kt < 0.5) { a1 = vec4(-0.06, 0.100, 0.68, 1.3); a2 = vec4(0.17, 0.068, 0.46, 7.9); a3 = vec4(-0.25, 0.052, 0.30, 3.7); }
		else if (kt < 1.5) { a1 = vec4(0.09, 0.088, 0.58, 2.1); a2 = vec4(-0.18, 0.068, 0.42, 9.4); a3 = vec4(0.0, 0.250, 0.24, 5.5); }
		else if (kt < 2.5) { a1 = vec4(-0.10, 0.080, 0.48, 4.6); a2 = vec4(0.23, 0.056, 0.32, 8.2); a3 = vec4(0.03, 0.230, 0.22, 6.1); }
		else { a1 = vec4(0.05, 0.072, 0.36, 3.3); a2 = vec4(-0.21, 0.055, 0.28, 0.7); a3 = vec4(0.17, 0.050, 0.25, 9.9); }
		vec2 d1 = dil(p, a1, t), d2 = dil(p, a2, t * 1.13 + 4.0), d3 = dil(p, a3, t * 0.91 + 9.0);
		vec2 d = d1.x > d2.x ? d1 : d2; d = d.x > d3.x ? d : d3;
		float n = gr(vec2(p.x * 13.0 + ev, p.y * 6.0 - t * 3.4)) * 0.6 + gr(vec2(p.x * 29.0 - ev, p.y * 14.0 - t * 5.6)) * 0.4;      // içinden akan damarlar
		float a = smoothstep(0.0, 0.62, d.x + (n - 0.5) * 0.70 * smoothstep(-0.1, 0.6, d.y));
		a *= smoothstep(0.0, 0.13, p.y + 0.05 * (n - 0.5)) * (1.0 - smoothstep(0.86, 0.99, UV.y)) * (1.0 - smoothstep(0.84, 0.98, abs(UV.x * 2.0 - 1.0)));      // dip odunların arasında söner; yüzün kenarı görünmez
		float isi = clamp(d.x * 0.62 + (n - 0.5) * 0.95 - d.y * 0.62 + 0.46 - 0.06 * (1.5 - kt), 0.0, 1.0);
		vec3 c = mix(vec3(0.74, 0.105, 0.012), vec3(1.0, 0.36, 0.045), smoothstep(0.02, 0.36, isi));
		c = mix(c, vec3(1.0, 0.64, 0.17), smoothstep(0.34, 0.68, isi));
		c = mix(c, vec3(1.0, 0.89, 0.56), smoothstep(0.66, 1.0, isi));
		float o = a * mix(0.30, 0.78, smoothstep(0.06, 0.70, isi)) * mix(0.80, 1.22, smoothstep(0.62, 1.0, guc));
		if (kt < 0.5) {      // savrulan birkaç kıvılcım
			vec2 g = vec2(p.x * 15.0 + 3.0 * sin(p.y * 5.0 + ev), p.y * 7.0 - t * 1.9), hc = floor(g); float kv = step(0.965, h2(hc + 17.0)) * (1.0 - smoothstep(0.03, 0.11, length((fract(g) - 0.5) * vec2(0.55, 1.0)))) * smoothstep(0.30, 0.45, p.y) * (1.0 - smoothstep(0.80, 0.98, UV.y));
			c = mix(c, vec3(1.0, 0.62, 0.20), kv); o = max(o, kv * 0.9);
		}
		ALBEDO = c * mix(1.0, 1.35, smoothstep(0.62, 1.0, guc));      // gece alev çevresindeki her şeyden parlak
		ALPHA = clamp(o, 0.0, 0.96);
	}
}
