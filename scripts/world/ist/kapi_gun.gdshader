shader_type spatial;
// Kapı boşluğunda gün pusu (F2): içeriden bakana dışarısı parlak ve soluk görünür; tek yüzlü, dışarıdan yok.
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled, fog_disabled;
uniform float guc = 0.2;
uniform vec3 renk = vec3(0.86, 0.93, 1.0);

void fragment() {
	float uzak = smoothstep(1.5, 9.0, length(VERTEX));                  // eşiğe yaklaşınca göz alışır
	ALBEDO = renk * guc * uzak * (0.75 + 0.35 * (1.0 - UV.y));
}
