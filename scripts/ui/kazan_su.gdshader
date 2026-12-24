shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx;
// Kazan oyununun çorbası: girdap yapan yağ halkaları, ısındıkça büyüyen ve patlayan kabarcıklar
uniform vec3 renk : source_color = vec3(0.55, 0.36, 0.16);
uniform float isi = 0.0;
uniform float zaman = 0.0;
uniform float don = 0.0;
varying vec2 kp;

float h1(vec2 q) { return fract(sin(dot(q, vec2(127.1, 311.7))) * 43758.5453); }
float gur(vec2 q) {
	vec2 i = floor(q), f = fract(q);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h1(i), h1(i + vec2(1.0, 0.0)), f.x), mix(h1(i + vec2(0.0, 1.0)), h1(i + vec2(1.0, 1.0)), f.x), f.y);
}
// x: kabarcığın kubbesi (0–1), yz: eğimi, w: halkası
vec4 kabar(vec2 q, float hiz, float esik) {
	vec4 en = vec4(0.0);
	vec2 b = floor(q);
	for (int j = -1; j <= 1; j++) {
		for (int i = -1; i <= 1; i++) {
			vec2 c = b + vec2(float(i), float(j));
			float t = zaman * hiz + h1(c) * 7.0;
			float tur = floor(t), e = fract(t);
			if (h1(c + tur * 3.7) > esik) continue;
			vec2 m = c + 0.5 + 0.34 * (vec2(h1(c + tur), h1(c + tur + 9.1)) - 0.5) * 2.0;
			float r = 0.4 * smoothstep(0.0, 0.8, e) * (0.55 + 0.45 * h1(c + 4.0));
			vec2 d = q - m;
			float l = length(d) / max(r, 0.001);
			if (l < 1.0 && e < 0.92) {
				float k = sqrt(1.0 - l * l);
				if (k > en.x) en = vec4(k, d / max(r, 0.001), smoothstep(0.72, 0.95, l));
			}
		}
	}
	return en;
}
void vertex() { kp = VERTEX.xz; }
void fragment() {
	float l = length(kp);
	float a = don * (1.0 - l * 0.55) + l * 1.6;
	mat2 m = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a)));
	vec2 q = m * kp;
	float yag = gur(q * 9.0 + 3.0) * 0.6 + gur(q * 22.0) * 0.4;
	vec3 c = renk * mix(0.72, 1.18, smoothstep(0.25, 0.75, yag));
	c = mix(c, renk * 1.5 + 0.06, smoothstep(0.62, 0.7, gur(q * 14.0 + 20.0)) * 0.4);
	vec4 k1 = kabar(q * 7.0, 0.55, 0.18 + 0.7 * isi);
	vec4 k2 = kabar(q * 15.0 + 7.0, 0.9, 0.3 + 0.6 * isi);
	vec4 k = k1.x > 0.02 ? k1 : k2;
	c = mix(c, renk * 1.35 + 0.05, k.x * 0.55);
	c = mix(c, renk * 1.9 + 0.14, k.w * 0.7);
	c *= mix(1.0, 0.5, smoothstep(0.82, 1.0, l / 0.57));
	ALBEDO = c;
	EMISSION = c * (0.22 + 0.2 * isi);      // altındaki ocağın sıcaklığı, kazanın içi gölgede kararmasın
	ROUGHNESS = 0.62;
	SPECULAR = 0.22;
	NORMAL = normalize((VIEW_MATRIX * vec4(normalize(vec3(k.y * 0.8 + (yag - 0.5) * 0.3, 1.0, k.z * 0.8)), 0.0)).xyz);
}
