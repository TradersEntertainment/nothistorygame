shader_type spatial;
// IST3D duman pufu (P5'in puf5 gölgelendiricisi). COLOR.r = koyuluk, COLOR.g = yangın payı, COLOR.a = örtme (yaşam eğrisi);
// ışık ve gölge rengi duman.json'un gün satırından.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D puf : filter_linear_mipmap, repeat_disable;
uniform vec3 isik = vec3(1.18, 1.0, 0.8);
uniform vec3 golge = vec3(0.21, 0.19, 0.17);
uniform float alev_kat = 2.3;
void vertex() {
	mat4 w = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float c = cos(INSTANCE_CUSTOM.x), s = sin(INSTANCE_CUSTOM.x), b = length(MODEL_MATRIX[0].xyz);
	w = w * mat4(vec4(c * b, -s * b, 0.0, 0.0), vec4(s * b, c * b, 0.0, 0.0), vec4(0.0, 0.0, b, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	MODELVIEW_MATRIX = VIEW_MATRIX * w;
}
void fragment() {
	vec4 t = texture(puf, UV);
	ALBEDO = mix(golge, isik, clamp((t.r - 0.34) / 0.66, 0.0, 1.0)) * COLOR.r * 2.2 + COLOR.g * vec3(1.6, 0.52, 0.12) * alev_kat * 0.35;
	ALPHA = t.a * COLOR.a * smoothstep(0.5, 2.0, length(VERTEX));      // P6: yüze yapışmasın
}
