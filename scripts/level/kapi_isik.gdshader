shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
// Saha kapısının aralığından ve eşiğinden toprağa düşen ışık. UV.x enine (0,5 orta aralık), UV.y kapıdan uzağa.
uniform vec3 renk : source_color = vec3(0.72, 0.85, 1.0);
uniform float guc = 0.5;
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 ki_wp;
void vertex() { ki_wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float y = UV.y;
	float x = (UV.x - 0.5) * 2.0;
	float ac = mix(0.42, 1.0, y);                      // ışık uzaklaştıkça açılır
	float govde = 1.0 - smoothstep(ac * 0.55, ac, abs(x));
	float cizgi = exp(-pow(x / mix(0.020, 0.13, y), 2.0)) * 1.3;      // iki kanadın arası
	float son = pow(1.0 - y, 1.7);
	float esik = exp(-y * 16.0) * 0.9;
	float g = 0.55 + (texture(doku, ki_wp.xz * 1.9).g - 0.816) * 2.2 + (texture(doku, ki_wp.xz * 8.0).g - 0.816) * 1.6;      // toprağın pürüzü
	ALBEDO = renk * guc * son * (govde * 0.45 + cizgi * 0.6 + esik * govde) * clamp(g, 0.1, 1.3);
}
