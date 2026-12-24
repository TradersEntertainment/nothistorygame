shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
// 1977 caddesi: tur 0 parke taşı yol (sıra sıra küçük granit), tur 1 kaldırım karosu (40 cm). Derzler uzakta erir (titremez).
uniform int tur = 0;
uniform sampler2D siva : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float h1(float n) { return fract(sin(n * 91.345) * 47453.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 p = wp.xz;
	vec2 s = tur == 0 ? vec2(0.135, 0.19) : vec2(0.4, 0.4);
	vec2 g = p / s;
	if (tur == 0) { float k = floor(g.x); g.y += k * 0.5 + (h1(k) - 0.5) * 0.3; }
	vec2 c = floor(g);
	vec2 f = fract(g);
	float w = max(fwidth(p.x), fwidth(p.y));
	vec2 e = min(f, 1.0 - f) * s;
	float ko = tur == 0 ? 0.03 : 0.024;
	vec2 q = max(vec2(ko) - e, vec2(0.0));
	float d = min(min(e.x, e.y), ko - length(q));
	float gor = clamp(1.6 - w / (s.x * 0.22), 0.0, 1.0);
	float ince = tur == 0 ? 0.007 : 0.003;
	float tas = mix(1.0, smoothstep(ince, ince + 0.006 + w, d), gor);
	float leke = texture(siva, p * 0.21).g;
	float ince_l = texture(siva, p * 1.3).g;
	float n = mix(0.5, h2(c), gor);
	vec3 r;
	if (tur == 0) {
		r = mix(vec3(0.165, 0.158, 0.148), vec3(0.285, 0.27, 0.248), n);
		r = mix(r, r * vec3(1.12, 0.98, 0.84), step(0.8, h2(c + 7.0)) * gor);
		// tekerlek izleri cilalı ve koyu, ortada yağ damlası, kenarda toz
		float iz = exp(-pow((abs(abs(p.y) - 1.35) - 0.72) * 3.2, 2.0));
		r *= 1.0 - 0.2 * iz;
		r = mix(r, vec3(0.30, 0.27, 0.22), 0.35 * smoothstep(2.2, 3.0, abs(p.y)) * smoothstep(0.35, 0.7, leke));
		ROUGHNESS = mix(0.95, 0.62, tas) - 0.12 * iz;
	} else {
		r = mix(vec3(0.36, 0.335, 0.295), vec3(0.44, 0.415, 0.365), n);
		vec2 yiv = abs(fract(f * 4.0) - 0.5);
		r *= 1.0 - 0.13 * gor * clamp(1.0 - w * 60.0, 0.0, 1.0) * smoothstep(0.42, 0.49, max(yiv.x, yiv.y));
		ROUGHNESS = 0.92;
	}
	r *= mix(0.78, 1.18, leke) * mix(0.88, 1.12, ince_l);
	ALBEDO = mix(tur == 0 ? vec3(0.055, 0.05, 0.043) : vec3(0.17, 0.155, 0.13), r, tas);
	if (tur == 0) {
		vec2 k = (f - 0.5) * gor * clamp(1.0 - w * 26.0, 0.0, 1.0);
		vec3 nn = normalize(vec3(k.x * 0.55, 1.0, k.y * 0.55));
		NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	}
	SPECULAR = 0.35;
}
