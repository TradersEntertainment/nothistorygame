shader_type spatial;
render_mode cull_back;
// Rüzgârda dalgalanan bayrak (BayrakDalga): sırık modelin y ekseninde, kumaş +x'e uzanır. Sırığa yakın yer durur, uç oynar
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 renk : source_color = vec3(1.0);
uniform float direk = 0.03;      // m: bu uzaklığa kadar sırıktır
uniform float boy = 0.9;         // m: kumaşın uzunluğu
uniform float genlik = 0.06;     // m
uniform float hiz = 5.0;
uniform float puruz = 0.95;
void vertex() {
	float u = clamp((VERTEX.x - direk) / boy, 0.0, 1.0);
	float f = TIME * hiz + MODEL_MATRIX[3].x * 0.7 + MODEL_MATRIX[3].z * 0.4;
	float a = u * 6.5 - f + VERTEX.y * 1.3;
	float b = u * 13.0 - f * 1.7;
	float egim = (cos(a) * 6.5 + cos(b) * 13.0 * 0.3) * genlik * u / boy;
	VERTEX.z += (sin(a) + sin(b) * 0.3) * genlik * u;
	VERTEX.y += sin(u * 4.0 - f * 0.6) * 0.022 * u;
	NORMAL = normalize(NORMAL - vec3(egim * NORMAL.z, 0.0, 0.0));
}
void fragment() {
	ALBEDO = texture(doku, UV).rgb * renk;
	ROUGHNESS = puruz;
	SPECULAR = 0.2;
}
