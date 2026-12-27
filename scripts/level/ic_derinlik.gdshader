shader_type spatial;
render_mode unshaded, cull_back, shadows_disabled;
// Açık kapının ardındaki oda: kapı boşluğundaki tek yüzeyde ışın izlenir (duvar, döşeme, tavan, eşya bakış açısıyla kayar).
// UV: metre (x kapı ortasından, y eşikten). UV2: kapının eni, boyu. COLOR.r: 0 ev, 1 kilise; COLOR.g: evden eve değişen sayı.
// Yüzeyin normali dışarı (sokağa) bakar.
uniform vec3 gun : source_color = vec3(0.86, 0.80, 0.70);
uniform float guc = 1.0;
varying vec3 yukari;

float h21(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float nz(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

// ışın ile kutu: girişe uzaklık (yoksa 1e5); n: vurulan yüzün normali
float kutu(vec3 p, vec3 d, vec3 c, vec3 b, out vec3 n) {
	vec3 m = 1.0 / d;
	vec3 k = abs(m) * b;
	vec3 q = m * (p - c);
	vec3 a = -q - k;
	vec3 z = -q + k;
	float tn = max(max(a.x, a.y), a.z);
	float tf = min(min(z.x, z.y), z.z);
	n = -sign(d) * step(a.yzx, a.xyz) * step(a.zxy, a.xyz);
	return (tn > tf || tn < 0.0) ? 1e5 : tn;
}

void vertex() {
	yukari = (MODELVIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz;
}

void fragment() {
	vec3 up = normalize(yukari);
	vec3 nn = normalize(NORMAL);
	vec3 sag = normalize(cross(up, nn));
	vec3 d = vec3(dot(-VIEW, sag), dot(-VIEW, up), dot(-VIEW, nn));
	d = normalize(d + vec3(0.00013, 0.00017, 0.0));
	d.z = min(d.z, -0.02);
	vec3 p0 = vec3(UV, 0.0);
	bool kil = COLOR.r > 0.5;
	float tohum = floor(COLOR.g * 63.0 + 0.5);
	vec3 oda = kil ? vec3(3.4, 5.2, 9.5) : vec3(2.1, 2.75, 4.2);       // yarı en, boy, derinlik
	float kay = kil ? 0.0 : (h21(vec2(tohum, 4.0)) - 0.5) * 1.6;
	float tx = ((d.x > 0.0 ? oda.x + kay : kay - oda.x) - p0.x) / d.x;
	float ty = ((d.y > 0.0 ? oda.y : 0.0) - p0.y) / d.y;
	float tz = -oda.z / d.z;
	float t = min(tx, min(ty, tz));
	vec3 p = p0 + d * t;
	vec3 n;
	vec3 c;
	if (t == ty && d.y < 0.0) {
		n = vec3(0.0, 1.0, 0.0);
		if (kil) {
			vec2 g = p.xz / 0.82;
			vec2 f = fract(g);
			c = mix(vec3(0.40, 0.37, 0.33), vec3(0.24, 0.27, 0.25), step(0.5, h21(floor(g))) * 0.6);
			c *= 0.45 + 0.55 * smoothstep(0.0, 0.05, min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)));
		} else {
			float k = floor(p.x / 0.21);
			c = mix(vec3(0.24, 0.15, 0.085), vec3(0.34, 0.23, 0.14), h21(vec2(k, tohum)));
			c *= (0.5 + 0.5 * smoothstep(0.0, 0.07, min(fract(p.x / 0.21), 1.0 - fract(p.x / 0.21)))) * (0.8 + 0.4 * nz(vec2(p.x * 30.0, p.z * 1.6)));
		}
		// yere saçılmış kırıntı, kül
		c = mix(c, vec3(0.10, 0.09, 0.08), smoothstep(0.52, 0.8, nz(p.xz * 1.9 + tohum)) * 0.7);
		c = mix(c, vec3(0.50, 0.45, 0.38), step(0.80, nz(p.xz * 7.0 + tohum * 3.0)) * 0.6);
	} else if (t == ty) {
		n = vec3(0.0, -1.0, 0.0);
		float k = fract(p.z / 0.62);
		c = vec3(0.16, 0.105, 0.065) * (0.35 + 0.65 * step(k, 0.3));
	} else {
		bool arka = t == tz;
		n = arka ? vec3(0.0, 0.0, 1.0) : vec3(-sign(d.x), 0.0, 0.0);
		vec2 w = arka ? p.xy : p.zy;
		if (kil) {
			// altta mermer kaplama, üstte sıra sıra ayakta azizler (hareli, hardal ve gök), arkada ikonalı bölme
			c = mix(vec3(0.42, 0.38, 0.32), vec3(0.30, 0.29, 0.27), smoothstep(0.35, 0.7, nz(w * vec2(1.4, 3.0))));
			c *= 0.6 + 0.4 * smoothstep(0.0, 0.03, abs(fract(w.x / 0.95) - 0.5) * 0.95 - 0.02);
			if (w.y > 1.7) {
				float k = floor(w.x / 1.05);
				vec2 a = vec2((fract(w.x / 1.05) - 0.5) * 1.05, w.y - 1.8);
				c = mix(vec3(0.10, 0.13, 0.22), vec3(0.34, 0.22, 0.08), step(3.9, w.y));
				float gv = smoothstep(0.03, 0.0, abs(a.x) - 0.24 + 0.07 * a.y) * step(a.y, 1.42) * step(0.03, a.y);
				c = mix(c, mix(vec3(0.38, 0.16, 0.10), vec3(0.30, 0.27, 0.18), h21(vec2(k, 2.0))), gv);
				c = mix(c, vec3(0.62, 0.44, 0.14), smoothstep(0.02, 0.0, length(a - vec2(0.0, 1.62)) - 0.24));
				c = mix(c, vec3(0.36, 0.23, 0.15), smoothstep(0.02, 0.0, length(a - vec2(0.0, 1.6)) - 0.115));
				c = mix(c, vec3(0.26, 0.10, 0.07), step(abs(w.y - 1.76), 0.05) + step(abs(abs(a.x) - 0.5), 0.02) * step(w.y, 3.9));
			}
			c *= 0.75 + 0.35 * nz(w * 2.3);
		} else {
			c = vec3(0.44, 0.38, 0.29) * (0.72 + 0.4 * nz(w * 1.7 + tohum));
			c = mix(c, vec3(0.22, 0.15, 0.10), step(w.y, 0.5) * 0.5);
			c = mix(c, vec3(0.045, 0.038, 0.032), smoothstep(0.35, 0.8, w.y / oda.y + (nz(w * 2.6 + tohum * 2.0) - 0.5) * 0.7) * 0.85);       // yukarı doğru is
			// raf ve üstünde birkaç kap
			vec2 s = w - vec2(arka ? kay - 0.5 : -2.4, 1.5);
			float raf = step(abs(s.x), 0.62) * step(abs(s.y), 0.03);
			float kp = fract(s.x / 0.3) - 0.5;
			float var = step(0.45, h21(vec2(floor(s.x / 0.3), tohum)));
			float kap = var * step(abs(s.x), 0.6) * step(0.03, s.y) * step(s.y, 0.24) * step(abs(kp) * 0.3, 0.095 * sqrt(max(0.0, 1.0 - pow((s.y - 0.11) / 0.14, 2.0))));
			c = mix(c, vec3(0.20, 0.13, 0.08), raf);
			c = mix(c, vec3(0.36, 0.19, 0.11), kap);
		}
	}
	// oda içindeki kütleler
	vec3 bn;
	if (kil) {
		for (int i = 0; i < 6; i++) {
			float sx = (i % 2 == 0) ? -1.75 : 1.75;
			vec2 o = p0.xz - vec2(sx, -1.9 - 2.5 * float(i / 2));
			float a = dot(d.xz, d.xz);
			float b = dot(o, d.xz);
			float q = b * b - a * (dot(o, o) - 0.0625);
			if (q > 0.0) {
				float ts = (-b - sqrt(q)) / a;
				if (ts > 0.0 && ts < t) {
					t = ts;
					p = p0 + d * t;
					n = normalize(vec3(p.x - sx, 0.0, p.z + 1.9 + 2.5 * float(i / 2)));
					c = mix(vec3(0.40, 0.42, 0.38), vec3(0.27, 0.31, 0.28), nz(vec2(p.y * 1.6 + n.x * 1.2, float(i)) * 1.5));
					c = mix(c, vec3(0.58, 0.54, 0.46), step(p.y, 0.28) + step(3.5, p.y));
				}
			}
		}
		for (int i = 0; i < 2; i++) {       // ikonalı bölme (templon): ortası açık
			float tb = kutu(p0, d, vec3(i == 0 ? -1.75 : 1.75, 0.95, -7.6), vec3(1.15, 0.95, 0.09), bn);
			if (tb < t) {
				t = tb;
				p = p0 + d * t;
				n = bn;
				vec2 k = vec2(fract((p.x + 0.6) / 0.77) - 0.5, p.y - 1.25);
				c = mix(vec3(0.24, 0.15, 0.07), vec3(0.55, 0.38, 0.12), step(abs(k.x), 0.36) * step(abs(k.y), 0.42));
				c = mix(c, vec3(0.22, 0.09, 0.07), step(length(vec2(k.x * 0.77, max(0.0, abs(k.y + 0.12) - 0.1))), 0.13));
				c = mix(c, vec3(0.42, 0.27, 0.17), step(length(vec2(k.x * 0.77, k.y - 0.16)), 0.075));
			}
		}
	} else {
		float yan = h21(vec2(tohum, 7.0)) < 0.5 ? -1.0 : 1.0;
		vec3 ms = vec3(kay + yan * 0.75, 0.0, -2.5);
		for (int i = 0; i < 4; i++) {       // masa: tabla ve ayaklar; devrik sandık
			vec3 mc = ms + (i == 0 ? vec3(0.0, 0.74, 0.0) : (i == 1 ? vec3(-0.5, 0.36, 0.25) : (i == 2 ? vec3(0.5, 0.36, 0.25) : vec3(-yan * 1.5, 0.22, 0.7))));
			vec3 mb = i == 0 ? vec3(0.62, 0.035, 0.36) : (i == 3 ? vec3(0.36, 0.22, 0.24) : vec3(0.04, 0.36, 0.04));
			float tb = kutu(p0, d, mc, mb, bn);
			if (tb < t) {
				t = tb;
				p = p0 + d * t;
				n = bn;
				c = vec3(0.32, 0.20, 0.11) * (0.7 + 0.5 * nz(vec2(p.x * 3.0, (p.y + p.z) * 24.0)));
				if (i == 3) { c *= 0.7 + 0.5 * step(0.04, abs(abs(p.x - mc.x) - 0.22)); }
			}
		}
	}
	// ışık: kapıdan giren gün; döşemeye kapının biçiminde düşer, derine gittikçe söner
	vec3 kc = vec3(0.0, UV2.y * 0.55, 0.0) - p;
	float uz = length(kc);
	float yay = max(0.0, dot(n, kc / uz)) * 0.75 + 0.25;
	float I = 0.62 * yay / (1.0 + uz * uz * (kil ? 0.10 : 0.26));
	float yol = smoothstep(0.35, -0.25, abs(p.x) - UV2.x * 0.5 - 0.10 * abs(p.z));
	I += 0.40 * max(0.0, n.y) * yol * smoothstep(-3.4, -0.3, p.z);
	vec3 col = c * gun * I * guc;
	if (kil) {       // iki kandil hâlâ yanıyor
		for (int i = 0; i < 2; i++) {
			vec3 g = i == 0 ? vec3(-0.75, 2.35, -6.9) : vec3(0.95, 2.1, -6.6);
			float s = dot(g - p0, d);
			float titre = 0.92 + 0.08 * sin(TIME * (7.0 + float(i) * 2.3)) * sin(TIME * 3.1 + float(i));
			float u2 = dot(p - g, p - g);
			col += c * vec3(1.0, 0.56, 0.22) * 0.65 * titre / (1.0 + u2 * 1.4);
			if (s > 0.0 && s < t + 0.2) {
				float q = length(p0 + d * s - g);
				col += vec3(1.0, 0.62, 0.24) * titre * (0.9 * smoothstep(0.05, 0.015, q) + 0.10 * exp(-q * 5.0));
			}
		}
	}
	// eşik kenarlarında duvar kalınlığının gölgesi
	float kn = min(UV2.x * 0.5 - abs(UV.x), UV2.y - UV.y);
	ALBEDO = col * (0.6 + 0.4 * smoothstep(0.0, 0.12, kn));
}
