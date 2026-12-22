shader_type spatial;
// IST3D dumanı (P6): P5'in puf dokusu; RGB = ışık payı (gri), A = örtme. Renk GÜN kipinden: gölgeli yan `golge`, güneş gören yan `isik`.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, blend_mix;
uniform sampler2D puf : filter_linear_mipmap, repeat_disable;
uniform vec3 isik = vec3(0.62, 0.58, 0.52);
uniform vec3 golge = vec3(0.24, 0.23, 0.22);
varying flat vec2 don;
void vertex() {
	don = vec2(cos(INSTANCE_CUSTOM.x), sin(INSTANCE_CUSTOM.x));
	float s = length(MODEL_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * s, INV_VIEW_MATRIX[1] * s, INV_VIEW_MATRIX[2] * s, MODEL_MATRIX[3]);
}
void fragment() {
	vec2 u = UV - 0.5; u = vec2(u.x * don.x - u.y * don.y, u.x * don.y + u.y * don.x) + 0.5;
	vec4 t = texture(puf, clamp(u, vec2(0.0), vec2(1.0)));
	ALBEDO = mix(golge, isik, clamp(t.r * 1.15 - 0.08, 0.0, 1.0)) * COLOR.rgb;
	ALPHA = t.a * COLOR.a * smoothstep(0.6, 2.2, length(VERTEX));     // yüze yapışmasın
}
