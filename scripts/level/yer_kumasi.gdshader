shader_type spatial;
render_mode cull_disabled, specular_disabled, diffuse_lambert_wrap;
// Yere serili kumaş ve kilim (Kir.yer_bezleri). UV: 0..1 en boy, UV2: metre, COLOR.rgb zemin rengi, COLOR.a > 0.5 kilim.
// Dokuma çizgisi, iki uçta şerit takımı, kenar dikişi; kilimde bordür ve basamaklı baklavalar. Tersi soluk.

float h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float nz(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y);
}

float bant(float e, float a, float b) {
	float k = max(fwidth(e), 0.001);
	return smoothstep(a - k, a + k, e) * (1.0 - smoothstep(b - k, b + k, e));
}

void fragment() {
	vec2 boy = UV2 / max(abs(UV), vec2(0.001));
	float ex = min(UV.x, 1.0 - UV.x) * boy.x;      // kısa uca uzaklık (m)
	float ey = min(UV.y, 1.0 - UV.y) * boy.y;
	vec3 z = pow(COLOR.rgb, vec3(2.2));
	vec3 krem = vec3(0.40, 0.32, 0.20);
	vec3 koyu = vec3(0.045, 0.055, 0.085);
	vec3 c = z;
	if (COLOR.a > 0.5) {
		vec2 p = (UV2 - boy * 0.5) / vec2(0.36, 0.36);
		vec2 q = abs(fract(p + 0.5) - 0.5);
		float d = floor((q.x + q.y) * 9.0) / 9.0;
		c = mix(c, krem, step(0.55, d) * step(d, 0.6));
		c = mix(c, koyu, step(0.3, d) * step(d, 0.4));
		c = mix(c, krem * vec3(1.0, 0.72, 0.38), step(d, 0.12));
		float e = min(ex, ey);
		c = mix(c, koyu, bant(e, 0.02, 0.15));
		vec2 z2 = floor(UV2 / 0.045);
		c = mix(c, krem, bant(e, 0.07, 0.10) * step(0.5, fract((z2.x + z2.y) * 0.5)));
		c = mix(c, krem * 0.8, bant(e, 0.15, 0.165));
	} else {
		c = mix(c, krem, bant(ex, 0.09, 0.12));
		c = mix(c, koyu, bant(ex, 0.135, 0.16));
		c = mix(c, krem, bant(ex, 0.175, 0.185) + bant(ex, 0.2, 0.21));
		c = mix(c, z * 0.6, bant(min(ex, ey), 0.012, 0.02));      // kenar dikişi
	}
	c = mix(c, krem * 0.9, step(ex, 0.0));      // saçak
	float yakin = 1.0 - smoothstep(0.004, 0.012, max(fwidth(UV2.x), fwidth(UV2.y)));
	c *= 1.0 + (nz(UV2 * vec2(60.0, 420.0)) - 0.5) * 0.4 * yakin;
	c *= 0.86 + 0.28 * nz(UV2 * 3.1 + 4.0);
	c = mix(c, vec3(0.15, 0.115, 0.075), 0.45 * smoothstep(0.42, 0.85, nz(UV2 * 4.3) * 0.65 + nz(UV2 * 17.0) * 0.35));      // toz, çamur
	if (!FRONT_FACING) {
		c = mix(c, vec3(dot(c, vec3(0.33))), 0.45) * 0.85;
	}
	ALBEDO = c;
	ROUGHNESS = 1.0;
}
