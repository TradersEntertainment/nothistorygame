shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// 2026 caddesi: tur 0 asfalt (şerit çizgisi, yaya geçidi, durak cebi, yama, çatlak), tur 1 kaldırım (kilit taşı, sarı hissedilebilir yüzey)
uniform int tur = 0;
uniform vec2 merkez = vec2(0.0);
uniform sampler2D siva : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec2 yp;
void vertex() { yp = VERTEX.xz + merkez; }
float h2(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float bant(float d, float y, float w) { return 1.0 - smoothstep(y - w, y + w, abs(d)); }
void fragment() {
	float w = max(max(fwidth(yp.x), fwidth(yp.y)), 0.002);
	float buyuk = texture(siva, yp * 0.061).g;
	float orta = texture(siva, yp * 0.23 + 0.3).g;
	float ince = texture(siva, yp * 1.7).g;
	float yakin = clamp(1.0 - w * 45.0, 0.0, 1.0);
	vec3 r;
	if (tur == 0) {
		r = mix(vec3(0.19, 0.192, 0.197), vec3(0.32, 0.316, 0.306), buyuk);
		r *= mix(0.82, 1.2, orta);
		r *= 1.0 + (h2(floor(yp * 90.0)) - 0.5) * 0.5 * yakin;                      // mıcır
		float iz = exp(-pow((abs(abs(yp.y - 2.1) - 1.55) - 0.75) * 2.8, 2.0));         // tekerlek izi
		r *= 1.0 - 0.2 * iz;
		r = mix(r, vec3(0.09), 0.5 * smoothstep(0.62, 0.78, texture(siva, vec2(yp.x * 0.11, yp.y * 0.33) + 0.7).g) * (1.0 - iz));   // yağ lekesi
		// yama: kesilip yeniden dökülmüş dikdörtgenler, kenarı zift
		vec2 yh = floor(vec2(yp.x / 7.0, (yp.y + 1.0) / 3.1));
		vec2 yo = (yh + vec2(0.3 + 0.4 * h2(yh), 0.5)) * vec2(7.0, 3.1) - vec2(0.0, 1.0);
		vec2 yb = vec2(0.6 + 1.1 * h2(yh + 3.0), 0.45 + 0.6 * h2(yh + 9.0));
		if (h2(yh + 21.0) > 0.55) {
			vec2 k = abs(yp - yo) - yb;
			float d = max(k.x, k.y);
			r = mix(r, vec3(0.165, 0.166, 0.172) * mix(0.85, 1.15, ince), 1.0 - smoothstep(-w, w, d));
			r = mix(r, vec3(0.05), bant(d, 0.018, w) * 0.8);
		}
		// çatlaklar
		float ct = abs(texture(siva, yp * 0.17 + 0.11).g - 0.5);
		r *= 1.0 - 0.45 * yakin * (1.0 - smoothstep(0.0, 0.006, ct)) * step(0.55, buyuk);
		// boya: orta kesik çizgi, kenar çizgisi, yaya geçidi, durak cebi
		float boya = bant(yp.y - 2.1, 0.06, w) * step(fract(yp.x / 6.0), 0.5) * step(8.0, abs(yp.x - 13.0) + 4.0);
		boya = max(boya, bant(yp.y - 4.92, 0.05, w));
		float gec = step(abs(yp.x - 13.0), 2.0) * step(-0.75, yp.y) * step(yp.y, 5.0) * step(fract(yp.y / 0.95), 0.55);
		boya = max(boya, gec);
		float asinma = smoothstep(0.28, 0.5, ince * 0.6 + orta * 0.55) * (1.0 - 0.45 * iz);
		r = mix(r, vec3(0.8, 0.79, 0.74), boya * asinma);
		float sari = bant(yp.y + 0.78, 0.05, w) * step(-15.0, yp.x) * step(yp.x, 3.5);
		r = mix(r, vec3(0.82, 0.56, 0.1), sari * asinma);
		// kaldırım dibinde toz
		r = mix(r, vec3(0.27, 0.25, 0.215), 0.45 * (smoothstep(-0.55, -1.0, yp.y) + smoothstep(4.8, 5.2, yp.y)) * smoothstep(0.3, 0.7, orta));
		ROUGHNESS = 0.9 - 0.14 * iz;
		SPECULAR = 0.3;
	} else {
		vec2 s = vec2(0.2, 0.1);
		vec2 g = yp / s;
		g.x += 0.5 * mod(floor(g.y), 2.0);
		vec2 c = floor(g);
		vec2 e = min(fract(g), 1.0 - fract(g)) * s;
		float gor = clamp(1.6 - w / 0.022, 0.0, 1.0);
		float n = mix(0.5, h2(c), gor);
		r = mix(vec3(0.46, 0.44, 0.41), vec3(0.60, 0.58, 0.54), n);
		r = mix(r, vec3(0.52, 0.27, 0.20) * mix(0.85, 1.15, n), step(0.5, fract(yp.x / 4.8)) * step(fract(yp.x / 4.8), 0.625));   // kırmızı taş kuşak
		float sariy = bant(yp.y + 1.62, 0.2, w);                                       // görme engelli yolu
		vec2 kb = abs(fract(yp / 0.066) - 0.5);
		r = mix(r, vec3(0.86, 0.63, 0.18) * mix(0.8, 1.05, n) * (1.0 + 0.22 * yakin * (1.0 - smoothstep(0.2, 0.32, length(kb)))), sariy);
		float tas = mix(1.0, smoothstep(0.002, 0.006 + w, min(e.x, e.y)), gor);
		r *= mix(0.55, 1.0, tas) * mix(0.8, 1.15, orta) * mix(0.9, 1.1, ince);
		r = mix(r, vec3(0.2), 0.35 * smoothstep(0.66, 0.8, texture(siva, yp * 0.37 + 0.5).g));      // sakız, leke
		ROUGHNESS = 0.92;
		SPECULAR = 0.3;
	}
	ALBEDO = r;
}
