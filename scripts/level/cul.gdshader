shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
// Çul çuval: sık bez dokuma (3 mm iplik), yanda sarma dikişi ve yaması, dibinde çamur, elle tutulan yerde kir. UV metre.
uniform vec3 renk : source_color = vec3(0.62, 0.48, 0.31);
uniform float dikis_u = 1.05;
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
float cl_h(float p) { p = fract(p * 0.1031); p *= p + 33.33; p *= p + p; return fract(p); }
float cl_n(vec2 p) { return texture(doku, p).g - 0.816; }
void fragment() {
	vec2 u = UV;
	vec2 g = (u + vec2(cl_n(u * 1.3), cl_n(u * 1.1 + 0.4)) * 0.018) / 0.0031;
	float sik = max(fwidth(g.x), fwidth(g.y));
	float ya = clamp(1.35 - sik * 1.5, 0.0, 1.0);
	vec2 c = floor(g);
	vec2 f = fract(g) - 0.5;
	float ust = mod(c.x + c.y, 2.0);
	float ip = ust > 0.5 ? 1.0 - 3.6 * f.x * f.x : 1.0 - 3.6 * f.y * f.y;
	float bosluk = (1.0 - smoothstep(0.34, 0.5, abs(f.x))) + (1.0 - smoothstep(0.34, 0.5, abs(f.y)));
	float ao = mix(0.86, mix(0.42, 1.10, clamp(ip * 0.75 + 0.2, 0.0, 1.0)) * mix(0.7, 1.0, clamp(bosluk, 0.0, 1.0)), ya);
	float ton = 1.0 + ((cl_h(c.x + 3.0) - 0.5) * 0.14 + (cl_h(c.y + 71.0) - 0.5) * 0.18) * ya;
	vec3 r = renk * ton * ao * (1.0 + cl_n(u * 0.55) * 0.9 + cl_n(u * 3.1) * 0.35);
	// dikiş: üst üste bindirilmiş iki kenar, kalın kendirle çapraz sarma
	float d = u.x - dikis_u + cl_n(vec2(0.3, u.y * 0.9)) * 0.03;
	float bind = smoothstep(-0.0165, -0.0145, d) * (1.0 - smoothstep(0.0125, 0.0145, d));
	r *= 1.0 - 0.34 * (1.0 - smoothstep(0.0, 0.004, abs(d + 0.0165))) ;
	float s = u.y / 0.021 + d * 34.0;
	float dk = (1.0 - smoothstep(0.10, 0.17, abs(fract(s) - 0.5))) * bind;
	r = mix(r, vec3(0.70, 0.60, 0.43) * (0.82 + 0.3 * cl_h(floor(s))), dk * 0.92);
	r *= 1.0 - 0.45 * bind * (1.0 - smoothstep(0.17, 0.26, abs(fract(s + 0.12) - 0.5))) * (1.0 - dk);
	// yama
	vec2 ym = abs(u - vec2(dikis_u - 0.78, 0.60)) - vec2(0.075, 0.062);
	float yk = max(ym.x, ym.y) + cl_n(u * 2.2) * 0.02;
	float yic = 1.0 - smoothstep(-0.001, 0.001, yk);
	r = mix(r, vec3(dot(r, vec3(0.4))) * vec3(0.92, 0.80, 0.62), yic * 0.75);
	float yd = (1.0 - smoothstep(0.0015, 0.0035, abs(yk + 0.006))) * step(0.42, fract((abs(ym.x) < abs(ym.y) ? u.x : u.y) / 0.013));
	r = mix(r, vec3(0.20, 0.14, 0.09), yd * 0.85);
	r *= 1.0 - 0.4 * (1.0 - smoothstep(0.0, 0.004, abs(yk - 0.002)));
	// kir: dipte çamur kuşağı, ortada el kiri, birkaç su lekesi halkası
	float cam = smoothstep(0.30 + cl_n(u * 0.9) * 1.6, 0.10, u.y - 0.33);
	r = mix(r, r * vec3(0.62, 0.55, 0.46), clamp(cam, 0.0, 1.0) * 0.85);
	float lk = cl_n(u * 0.42 + 0.23);
	r *= 1.0 - 0.15 * smoothstep(0.035, 0.095, lk) - 0.16 * (1.0 - smoothstep(0.0, 0.010, abs(lk - 0.036)));
	ALBEDO = clamp(r * COLOR.rgb, vec3(0.0), vec3(1.0));
	ROUGHNESS = 1.0;
	SPECULAR = 0.08;
}
