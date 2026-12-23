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
uniform float ates_guc = 0.1;      // ateşin kendi dumanını alttan aydınlatması (ist3d_ates.gd: GUN satırının ateş ışığından)
uniform vec3 gunes_yon = vec3(0.0, 1.0, 0.0);      // güneşe doğru (dünya); ayda da bu
uniform float ates_y = 0.7;        // ateş dumanının doğduğu dünya yüksekliği (caddede hepsi aynı kotta; parçacıkta NODE_POSITION_WORLD düğümü değil pufu verir)
uniform sampler2D derinlik : hint_depth_texture, repeat_disable, filter_nearest;
varying flat vec2 sec;      // x: 0 puf_a, 1 puf_b · y: yangin_alt
varying float asagi;
varying vec2 ek;            // pufun ekrandaki yeri, −0,5…0,5
varying flat vec3 gy;       // güneş yönü, bakış uzayında
varying flat vec2 yk;       // x: pufun ateşten yüksekliği (m) · y: pufun boyu (m)
void vertex() {
	float ya = step(0.48, COLOR.b);
	sec = vec2(step((COLOR.b * 2.0 - ya) / 0.9, INSTANCE_CUSTOM.z), ya);
	yk = vec2(max(MODEL_MATRIX[3].y - ates_y, 0.0), length(MODEL_MATRIX[0].xyz));
	mat4 w = mat4(normalize(INV_VIEW_MATRIX[0]), normalize(INV_VIEW_MATRIX[1]), normalize(INV_VIEW_MATRIX[2]), MODEL_MATRIX[3]);
	float c = cos(INSTANCE_CUSTOM.x), s = sin(INSTANCE_CUSTOM.x), b = length(MODEL_MATRIX[0].xyz);
	w = w * mat4(vec4(c * b, -s * b, 0.0, 0.0), vec4(s * b, c * b, 0.0, 0.0), vec4(0.0, 0.0, b, 0.0), vec4(0.0, 0.0, 0.0, 1.0));
	ek = vec2(c * VERTEX.x + s * VERTEX.y, c * VERTEX.y - s * VERTEX.x);
	asagi = 0.5 - ek.y;
	gy = (VIEW_MATRIX * vec4(gunes_yon, 0.0)).xyz;
	MODELVIEW_MATRIX = VIEW_MATRIX * w;
}
void fragment() {
	vec4 t = sec.x < 0.5 ? texture(puf_a, UV) : texture(puf_b, UV);
	float ya = sec.x < 0.5 ? textureLod(puf_a, UV, 5.0).a : textureLod(puf_b, UV, 5.0).a;      // 32 piksellik ortalama: kıyı tüylenir, iç doku kalır
	float alt = mix(1.0, smoothstep(0.45, 0.95, asagi), sec.y);
	float ti = mix(sec.x < 0.5 ? textureLod(puf_a, UV, 4.0).r : textureLod(puf_b, UV, 4.0).r, t.r, 0.38);      // iç karşıtlık kısılır: karnabahar gibi okunuyordu
	float yz = 0.5 + dot(vec3(ek * 1.5, 0.5), gy);                                                    // güneşe bakan yan aydınlık, öbür yan gölge
	vec3 r = mix(golge, isik, clamp((ti - 0.28) / 0.60 * mix(0.55, 1.35, clamp(yz, 0.0, 1.0)), 0.0, 1.0)) * COLOR.r * 2.2 + COLOR.g * vec3(1.6, 0.52, 0.12) * alev_kat * 0.35 * alt;
	r += sec.y * ates_guc * exp(-yk.x / 1.1) * vec3(1.15, 0.50, 0.17) * (0.25 + 0.75 * smoothstep(0.2, 0.9, asagi)) * t.r;
	// yüze değen puf kesilmez, söner: opak derinlikle arasındaki aralık pufun boyuna göre
	vec4 o = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(derinlik, SCREEN_UV).r * 2.0 - 1.0, 1.0);
	float ara = VERTEX.z - o.z / o.w;
	ALBEDO = r;
	ALPHA = t.a * smoothstep(0.12, 0.72, ya) * COLOR.a * smoothstep(0.0, clamp(yk.y * 0.45, 0.08, 1.5), ara) * smoothstep(0.5, 2.0, length(VERTEX));      // P6: yüze yapışmasın
}
