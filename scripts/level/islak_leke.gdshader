shader_type spatial;
render_mode blend_mix, depth_draw_never, diffuse_burley, specular_schlick_ggx;
// Taş döşemede su lekesi: kenarı doku gürültüsüyle dağılır, ortası ıslak ve parlak, kenarı yalnız koyu. UV 0–1; to: lekenin tohumu.
uniform sampler2D doku : filter_linear_mipmap, repeat_enable;
uniform float to = 0.0;
varying vec3 il_w;
void vertex() { il_w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float il_t(vec2 p) { return texture(doku, p).g - 0.816; }
void fragment() {
	vec2 u = (UV - 0.5) * 2.0;
	float kaba = il_t(il_w.xz * 0.22 + to) * 2.2 + il_t(il_w.xz * 0.9 + to) * 0.8;
	float d = 1.0 - length(u) + kaba;
	// bir yana akan ince kol
	float kol = 0.16 - abs(u.y - 0.25 * sin(u.x * 3.0 + to)) + kaba * 0.35;
	d = max(d, kol * smoothstep(-1.0, -0.2, u.x) * smoothstep(1.0, 0.75, abs(u.x)) * 2.0 - 0.1);
	float nem = smoothstep(0.05, 0.42, d);
	float su = smoothstep(0.34, 0.62, d);
	float uc = smoothstep(1.0, 0.86, max(abs(u.x), abs(u.y)));
	ALBEDO = vec3(0.045, 0.040, 0.036);
	ROUGHNESS = mix(0.75, 0.10, su);
	SPECULAR = mix(0.2, 0.55, su);
	ALPHA = (nem * 0.36 + su * 0.16) * uc;
}
