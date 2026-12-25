shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled;
// Pınar suyu: akis 0 = tekne/göze yüzü (düşen suyun çevresinde halkalar), 1 = taştan inen şerit (UV.x en, UV.y metre)
uniform float akis = 0.0;
uniform vec2 dusme = vec2(0.0, 0.0);
uniform float halka = 0.0;      // > 0: suyun düştüğü sekiz yer bu yarıçapta bir halkaya dizili (fıskiyeli havuz)
uniform vec3 derin : source_color = vec3(0.07, 0.13, 0.12);
uniform vec3 acik : source_color = vec3(0.52, 0.66, 0.66);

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

void fragment() {
	if (akis > 0.5) {
		float s = nz(vec2(UV.x * 7.0, UV.y * 2.6 - TIME * 3.4)) * 0.6 + nz(vec2(UV.x * 17.0 + 3.0, UV.y * 6.0 - TIME * 5.6)) * 0.4;
		float k = smoothstep(0.0, 0.22, UV.x + 0.10 * (s - 0.5)) * smoothstep(1.0, 0.78, UV.x + 0.10 * (s - 0.5));
		ALBEDO = mix(acik * 0.62, vec3(0.93, 0.97, 0.98), smoothstep(0.42, 0.78, s));
		ALPHA = k * mix(0.34, 0.92, smoothstep(0.34, 0.72, s)) * COLOR.a;
		ROUGHNESS = 0.16;
		SPECULAR = 0.6;
	} else {
		vec2 p = UV;
		if (halka > 0.0) {
			float dl = 6.2831853 / 8.0;
			float ac = mod(atan(p.x, p.y), dl) - dl * 0.5;
			p = length(p) * vec2(cos(ac), sin(ac)) - vec2(halka, 0.0) + dusme;
		}
		float d = length(p - dusme);
		float h = sin(d * 46.0 - TIME * 7.0) * exp(-d * 4.2) * 0.8 + (nz(p * 9.0 + vec2(TIME * 0.5, -TIME * 0.35)) - 0.5) * 0.7;
		float e = 0.02;
		float hx = (nz((p + vec2(e, 0.0)) * 9.0 + vec2(TIME * 0.5, -TIME * 0.35)) - 0.5) * 0.7 + sin(length(p + vec2(e, 0.0) - dusme) * 46.0 - TIME * 7.0) * exp(-d * 4.2) * 0.8;
		float hz = (nz((p + vec2(0.0, e)) * 9.0 + vec2(TIME * 0.5, -TIME * 0.35)) - 0.5) * 0.7 + sin(length(p + vec2(0.0, e) - dusme) * 46.0 - TIME * 7.0) * exp(-d * 4.2) * 0.8;
		vec3 n = normalize(vec3((h - hx) * 0.55, 1.0, (h - hz) * 0.55));
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
		float fr = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
		float kopuk = smoothstep(0.17, 0.02, d) * smoothstep(0.35, 0.75, nz(p * 26.0 + vec2(TIME * 1.7, TIME * 1.1)));
		ALBEDO = mix(mix(derin, acik, 0.10 + 0.55 * fr + 0.16 * h), vec3(0.95), kopuk);
		ALPHA = mix(0.86, 1.0, max(fr, kopuk)) * COLOR.a;
		ROUGHNESS = 0.06;
		SPECULAR = 0.8;
	}
}
