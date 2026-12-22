shader_type spatial;
// IST3D duman pufu (P5'in puf5 gölgelendiricisi). COLOR.r = koyuluk, COLOR.g = yangın payı, COLOR.a = örtme (yaşam eğrisi);
// ışık ve gölge rengi duman.json'un gün satırından. COLOR.b = (0,9 · puf_a payı + yangin_alt) / 2: iki puf dokusu tek sistemde (tek çizim,
// puflar birbirine göre uzaklık sırasında); yangin_alt: alev rengi yalnız pufun ekrandaki alt yarısında.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform sampler2D puf_a : filter_linear_mipmap, repeat_disable;
uniform sampler2D puf_b : filter_linear_mipmap, repeat_disable;
uniform vec3 isik = vec3(1.18, 1.0, 0.8);
uniform vec3 golge = vec3(0.21, 0.19, 0.17);
uniform float alev_kat = 2.3;
varying flat vec2 sec;      // x: 0 puf_a, 1 puf_b · y: yangin_alt
varying float asagi;
void vertex() {
	float ya = step(0.48, COLOR.b);
	sec = vec2(step((COLOR.b * 2.0 - ya) / 0.9, INSTANCE_CUSTOM.z), ya);
	mat4 w = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float c = cos(INSTANCE_CUSTOM.x), s = sin(INSTANCE_CUSTOM.x), b = length(MODEL_MATRIX[0].xyz);
	w = w * mat4(vec4(c * b, -s * b, 0.0, 0.0), vec4(s * b, c * b, 0.0, 0.0), vec4(0.0, 0.0, b, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	asagi = 0.5 - (c * VERTEX.y - s * VERTEX.x);
	MODELVIEW_MATRIX = VIEW_MATRIX * w;
}
void fragment() {
	vec4 t = sec.x < 0.5 ? texture(puf_a, UV) : texture(puf_b, UV);
	float alt = mix(1.0, smoothstep(0.45, 0.95, asagi), sec.y);
	ALBEDO = mix(golge, isik, clamp((t.r - 0.34) / 0.66, 0.0, 1.0)) * COLOR.r * 2.2 + COLOR.g * vec3(1.6, 0.52, 0.12) * alev_kat * 0.35 * alt;
	ALPHA = t.a * COLOR.a * smoothstep(0.5, 2.0, length(VERTEX));      // P6: yüze yapışmasın
}
