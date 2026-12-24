shader_type spatial;
// Pencereden inen gün huzmesi (F2, KARAR 12): çapraz yapraklar, toplamalı; yandan bakınca ve uçlarda söner, yaprak kenarı görünmez.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float guc = 0.1;
uniform vec3 renk = vec3(1.0, 0.90, 0.72);

void fragment() {
	float x = UV.x * 2.0 - 1.0, g = mix(0.30, 0.42, smoothstep(0.0, 0.9, UV.y));                     // yola çıktıkça açılır
	float e = max(exp(-x * x / (2.0 * g * g)) - exp(-1.0 / (2.0 * g * g)), 0.0);                    // kenarda tam sıfır, çan eğrisi
	float yan = abs(dot(normalize(NORMAL), normalize(VIEW)));
	float boy = smoothstep(0.0, 0.10, UV.y) * mix(1.0, 0.30, smoothstep(0.15, 0.95, UV.y));       // yere değdiği lekeye dek iner
	float yakin = smoothstep(0.4, 2.6, length(VERTEX));                                             // içinden geçerken göze perde inmez
	ALBEDO = renk * guc * e * smoothstep(0.05, 0.75, yan) * boy * yakin;
}
