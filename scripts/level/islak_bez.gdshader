shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, cull_back;
// Suya batmış bez ya da çamura bulanmış el (Camur.islat kurar): kendi dokusunu koyultur, geçişi yumuşaktır. Altta su birikir, daha koyudur.
// oynak: yer yer farkın büyüklüğü (bezde az, elde çok). kuru: kuruyunca açılır.
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform float koyu : hint_range(0.0, 1.0) = 0.0;
uniform vec3 su_tonu = vec3(0.43, 0.40, 0.37);      // çarpan
uniform float oynak = 0.7;
uniform float kuru : hint_range(0.0, 1.0) = 0.0;
varying vec3 yp;
varying float alt;

void vertex() {
	yp = VERTEX;
	alt = 0.5 - 0.5 * normalize(mat3(MODEL_MATRIX) * NORMAL).y;
}

void fragment() {
	float g = texture(gurultu, yp.xy * 1.6 + yp.z, 2.0).r * 0.6 + texture(gurultu, yp.zy * 2.3 + 0.4, 2.0).g * 0.4;
	float k = koyu * clamp(0.70 + 0.30 * alt + (g - 0.5) * oynak, 0.0, 1.0) * mix(1.0, 0.5, kuru);
	ALBEDO = mix(vec3(1.0), su_tonu, k);
}
