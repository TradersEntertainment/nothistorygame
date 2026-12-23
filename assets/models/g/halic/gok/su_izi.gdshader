shader_type spatial;
// Gövdenin su çizgisindeki köpük: dibinde kesik kesik parlak hat, ardında seyrelen dantel, dışında bir iki ince halka. Gündüz sahnesi (18B).
// UV.x halka boyunca m, UV.y gövdeden uzaklık m
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec3 renk : source_color = vec3(0.80, 0.86, 0.88);
varying vec3 w;
float h(vec2 p) { p = fract(p * vec2(0.1031, 0.1030)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.y); }
float gur(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1.0, 0.0)), f.x), mix(h(i + vec2(0.0, 1.0)), h(i + vec2(1.0, 1.0)), f.x), f.y); }
void vertex() {
	w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	v.xyz *= 1.0 - 0.40 / max(length(v.xyz), 1.0);      // dalga yükselince altında kalmasın
	POSITION = PROJECTION_MATRIX * v;
}
void fragment() {
	float t = TIME, d = UV.y, px = max(fwidth(d), 1e-4);
	float a = gur(w.xz * 1.3 + t * 0.10) * 0.6 + gur(w.xz * 3.7 - t * 0.14) * 0.4, b = gur(w.xz * 7.5 + t * 0.2) * 0.6 + gur(w.xz * 17.0 - t * 0.3) * 0.4;
	float e = d - 0.05 * sin(t * 0.9 + w.x * 0.8 + w.z * 0.6);
	float hat = (1.0 - smoothstep(0.02 + 0.07 * a, 0.06 + 0.13 * a + px, e)) * smoothstep(0.34, 0.60, a * 0.6 + b * 0.4);
	float agi = (1.0 - smoothstep(0.10, 0.20 + 0.75 * smoothstep(0.35, 0.75, a), e)) * smoothstep(0.42, 0.66, b);
	float hal = exp(-pow((e - 0.42 - 0.16 * a) / (0.035 + px), 2.0)) * smoothstep(0.46, 0.70, gur(w.xz * 1.9 + 5.0)) * 0.24 + exp(-pow((e - 0.74 - 0.12 * a) / (0.045 + px), 2.0)) * smoothstep(0.45, 0.65, gur(w.xz * 0.7 + 15.0)) * 0.08;
	ALBEDO = renk * (0.88 + 0.12 * b);
	ALPHA = clamp(max(max(hat * 0.62, agi * 0.50), hal), 0.0, 1.0);
}
