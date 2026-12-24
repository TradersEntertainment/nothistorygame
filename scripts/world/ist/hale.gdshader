shader_type spatial;
// Alev halesi (F2, KARAR 12): dört köşesi aynı noktada duran dörtgen, kameraya dönük açılır (yarıçap UV2.x, m). Toplamalı, derinliğe yazmaz, gölge almaz.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float guc = 0.34;
uniform vec3 renk = vec3(1.0, 0.66, 0.30);

void vertex() {
	vec4 g = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	g.xyz += normalize(-g.xyz) * 0.05;                  // kâsenin içinde kalmasın
	g.xy += (UV * 2.0 - 1.0) * UV2.x;
	POSITION = PROJECTION_MATRIX * g;
}

void fragment() {
	float d = length(UV * 2.0 - 1.0), h = clamp(1.0 - d, 0.0, 1.0);
	ALBEDO = renk * guc * (0.55 * h * h * h + 0.45 * pow(h, 9.0));
}
