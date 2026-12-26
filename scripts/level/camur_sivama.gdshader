shader_type spatial;
render_mode cull_back, depth_draw_never;
// Üstüne çamur sıçramış kişi ya da eşya (Camur.sivan): ağın ikinci geçişi. oran 0 temiz … 1 baştan aşağı; kuru: açılıp matlaşır
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform float oran : hint_range(0.0, 1.0) = 0.0;
uniform float kuru : hint_range(0.0, 1.0) = 0.0;
varying vec3 yp;
varying vec3 yn;
void vertex() {
	yp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - MODEL_MATRIX[3].xyz;
	yn = abs(NORMAL);
}
void fragment() {
	vec3 w = pow(yn, vec3(4.0));
	w /= w.x + w.y + w.z + 0.0001;
	float n = texture(gurultu, yp.zy * 1.7).r * w.x + texture(gurultu, yp.xz * 1.7).r * w.y + texture(gurultu, yp.xy * 1.7).r * w.z;
	float i = texture(gurultu, yp.xy * 6.3 + yp.z).g;
	// oran gerçekten kaplanan paydır (gürültünün ortası 0,5, sapması 0,13): ayakta çok, yüzde az; kuruyunca dökülür
	float c = clamp(oran * mix(1.20, 0.62, smoothstep(0.5, 1.6, yp.y)) * (1.0 - 0.25 * kuru), 0.0, 0.97);
	float e = 0.5 + 0.13 * 4.91 * (pow(1.0 - c, 0.14) - pow(c, 0.14));
	float a = smoothstep(e - 0.02, e + 0.03, n * 0.75 + i * 0.25) * step(0.001, oran);
	ALBEDO = mix(vec3(0.130, 0.088, 0.054), vec3(0.36, 0.285, 0.19), kuru) * (0.75 + 0.5 * i);
	ROUGHNESS = mix(0.28, 0.95, kuru);
	SPECULAR = mix(0.6, 0.2, kuru);
	ALPHA = a * 0.97;
}
