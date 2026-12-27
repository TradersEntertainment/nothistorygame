shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Kapalı kanatların arasından, altından ve kenarından sızan ışık. UV açıklığın tamamı; boy metre.
uniform vec3 renk : source_color = vec3(0.90, 0.95, 1.0);
uniform vec2 boy = vec2(1.07, 2.28);
uniform float guc = 1.0;
uniform float ara = 0.0;             // kanatların açıklığı (her yana, m)
void fragment() {
	vec2 p = vec2((UV.x - 0.5) * boy.x, (1.0 - UV.y) * boy.y);
	float x = max(abs(p.x) - ara, 0.0);
	float px = max(fwidth(p.x), 0.0005);
	float c = exp(-pow(x / max(0.0030, px * 0.8), 2.0)) * 1.4 * clamp(0.0060 / px, 0.35, 1.0) + exp(-x / 0.030) * 0.20 + exp(-x / 0.14) * 0.035;
	float y = p.y;
	c += (exp(-y / 0.010) * 1.1 + exp(-y / 0.07) * 0.22) * smoothstep(0.0, 0.10, boy.x * 0.5 - abs(p.x) + 0.05);
	c += exp(-(boy.y - y) / 0.020) * 0.35 + exp(-(boy.x * 0.5 - abs(p.x)) / 0.010) * 0.18;
	ALBEDO = renk * c * guc;
}
