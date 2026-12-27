// Büro minibüsünün boyası ve camı: yansıyan sokak (gök, karşı cepheler ve yanan pencereler, ıslak yol, lambalar) ile yağmur damlası.
uniform vec3 vn_gok1 : source_color = vec3(0.52, 0.42, 0.42);
uniform vec3 vn_gok2 : source_color = vec3(0.24, 0.24, 0.31);
uniform float vn_islak = 1.0;
uniform float vn_ort = 1.0;
uniform float vn_gun = 0.0;      // 1: gündüz (cepheler aydınlık, pencere ve lamba yanmaz)
uniform sampler2D vn_gur : source_color, filter_linear_mipmap_anisotropic, repeat_enable;

float vn_h(vec2 p) { vec3 q = fract(vec3(p.xyx) * 0.1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
float vn_n(vec2 p) { return texture(vn_gur, p).g - 0.816; }

// r: dünyada yansıma yönü; keskin 0: bulanık (boya), 1: cam
vec3 vn_ortam(vec3 r, vec3 yer, float keskin) {
	float az = atan(r.x, r.z) * 3.1831 + (yer.x + yer.z) * 0.10;
	float y = r.y + (yer.y - 1.3) * 0.05;
	vec3 g = mix(vn_gok1, vn_gok2, smoothstep(0.05, 0.80, y));
	float yum = mix(0.05, 0.008, keskin);
	float bi = floor(az * 0.8);
	float bh = 0.36 + 0.30 * vn_h(vec2(bi, 3.0));
	vec2 pn = vec2(fract(az * 0.8) * 4.0, y / 0.115);
	vec2 pf = abs(fract(pn) - 0.5);
	float py = mix(0.14, 0.03, keskin);
	float pen = (1.0 - smoothstep(0.27 - py, 0.27 + py, pf.x)) * (1.0 - smoothstep(0.31 - py, 0.31 + py, pf.y)) * step(0.0, y);
	float yan = step(0.66, vn_h(floor(pn) + bi * 7.0));
	// karşı cephe: kat silmesi, pencerenin açık pervazı, sokak lambasından aşağı doğru ısınan duvar
	vec3 bina = mix(vec3(0.150, 0.092, 0.060), vec3(0.085, 0.080, 0.095), step(0.5, vn_h(vec2(bi, 15.0)))) * (0.6 + 0.8 * vn_h(vec2(bi, 9.0)));
	bina *= mix(1.55, 0.70, smoothstep(0.0, 0.45, y));
	bina *= 1.0 + 0.45 * (1.0 - smoothstep(0.035, 0.035 + py, abs(fract(pn.y) - 0.04)));
	float pvz = (1.0 - smoothstep(0.33 - py, 0.33 + py, pf.x)) * (1.0 - smoothstep(0.38 - py, 0.38 + py, pf.y)) * step(0.0, y);
	bina *= 1.0 + 0.55 * pvz * (1.0 - pen);
	bina = mix(bina, vec3(0.44, 0.36, 0.29) * (0.65 + 0.6 * vn_h(vec2(bi, 9.0))), vn_gun);
	bina = mix(bina, mix(mix(vec3(0.050, 0.052, 0.068), vec3(0.120, 0.110, 0.130), smoothstep(0.35, -0.35, fract(pn.y) - 0.5)), vec3(0.50, 0.30, 0.13) * (0.7 + 0.5 * fract(pn.y)), yan * (1.0 - vn_gun)), pen);
	g = mix(g, bina, 1.0 - smoothstep(bh - yum, bh + yum, y));
	float yr = 1.0 - smoothstep(-0.05, 0.02, y);
	g = mix(g, vec3(0.050, 0.048, 0.054) * (1.0 + y * 0.5), yr);
	for (int i = 0; i < 4; i++) {
		float dx = az - (-7.6 + 5.1 * float(i));
		g += vec3(1.0, 0.62, 0.28) * (1.0 - vn_gun) * (exp(-dx * dx * mix(16.0, 70.0, keskin) - (y - 0.27) * (y - 0.27) * mix(200.0, 900.0, keskin)) * 1.3 + exp(-dx * dx * 12.0) * 0.32 * yr * exp(y * 1.4));
	}
	return g;
}

// x: damlanın kaplaması, y: içindeki parıltı, z: kenar gölgesi. p metre; dik 1: aşağı süzülen iz de var
vec3 vn_damla(vec2 p, float dik, float uzak) {
	vec3 s = vec3(0.0);
	for (int k = 0; k < 2; k++) {
		float bo = k == 0 ? 0.026 : 0.012;
		vec2 g = p / bo + float(k) * 17.3;
		vec2 c = floor(g);
		float h1 = vn_h(c + 5.0);
		vec2 m = c + 0.5 + (vec2(vn_h(c), vn_h(c + 40.0)) - 0.5) * 0.45;
		float r = mix(0.10, 0.30, h1 * h1);
		vec2 d = (g - m) / r * vec2(1.0, mix(1.0, 0.82, dik));
		float u = length(d);
		float v = step(0.42, vn_h(c + 80.0));
		float ic = (1.0 - smoothstep(0.82, 1.05, u)) * v;
		s.x = max(s.x, ic);
		s.y = max(s.y, ic * (1.0 - smoothstep(0.10, 0.42, length(d - vec2(-0.25, 0.42)))));
		s.z = max(s.z, ic * smoothstep(0.45, 0.95, u) * smoothstep(0.6, -0.8, d.y));
	}
	if (dik > 0.5) {
		float kx = p.x / 0.062;
		float kc = floor(kx);
		float hb = vn_h(vec2(kc, 11.0));
		if (hb > 0.55) {
			float bas = mix(-0.2, 1.4, vn_h(vec2(kc, 23.0)));
			float x = (kx - kc - 0.5) * 0.062 + vn_n(vec2(kc * 0.31, p.y * 0.7)) * 0.05;
			float iz = (1.0 - smoothstep(0.0016, 0.0030, abs(x))) * step(bas, p.y) * exp(-(p.y - bas) * 2.2);
			s.x = max(s.x, iz * 0.7);
			s.y = max(s.y, iz * 0.25);
			float b = 1.0 - smoothstep(0.75, 1.0, length(vec2(x, (p.y - bas) * 0.7)) / 0.0062);
			s.x = max(s.x, b);
			s.z = max(s.z, b * 0.5);
		}
	}
	return s * clamp(1.5 - uzak * 160.0, 0.0, 1.0) * vn_islak;
}
