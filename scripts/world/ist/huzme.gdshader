shader_type spatial;
// Pencereden inen gün huzmesi (F2, KARAR 12): çapraz yapraklar, toplamalı; yandan bakınca ve uçlarda söner, yaprak kenarı görünmez.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float guc = 0.1;
uniform vec3 renk = vec3(1.0, 0.90, 0.72);

void fragment() {
	float e = 1.0 - abs(UV.x * 2.0 - 1.0);
	float yan = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float boy = smoothstep(0.0, 0.05, UV.y) * (1.0 - smoothstep(0.25, 1.0, UV.y));
	float yakin = smoothstep(0.4, 2.2, length(VERTEX));                 // içinden geçerken göze perde inmez
	ALBEDO = renk * guc * e * sqrt(e) * smoothstep(0.05, 0.75, yan) * boy * yakin;
}
