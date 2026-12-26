shader_type spatial;
// Kare dizili tek alev levhası (Vfx.sheet, Sprite3D): kameraya döner, yere girdiği yerde eriyerek biter.
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled, ambient_light_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap, repeat_disable;
uniform float zemin = -100000.0;
uniform float erime = 0.8;
varying float wy;

void vertex() {
	mat4 w = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	w = w * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0), vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0),
			vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * w;
	wy = (w * vec4(VERTEX, 1.0)).y;
}

void fragment() {
	vec4 t = texture(doku, UV);
	ALBEDO = t.rgb * COLOR.rgb;
	ALPHA = t.a * COLOR.a * smoothstep(zemin, zemin + erime, wy);
}
