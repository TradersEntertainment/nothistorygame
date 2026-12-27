shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Kapı dioraması: ışığı dokuya pişmiş. UV2.x = rüzgârda kımıldama payı (bayrak, ot, yaprak), UV2.y = 1 ise renk tepe renginden (Compatibility köşe rengini kendisi doğrusala çevirir; pow eklenirse otlar kapkara çıkar).
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform float ruzgar = 1.0;

void vertex() {
	float p = UV2.x * ruzgar;
	if (p > 0.001) {
		float a = TIME * 3.1 + VERTEX.x * 31.0 + VERTEX.y * 17.0 + VERTEX.z * 23.0;
		VERTEX.z += sin(a) * p * 0.0055;
		VERTEX.x += sin(a * 0.61 + 1.7) * p * 0.0035;
		VERTEX.y += cos(a * 0.8) * p * 0.0016;
	}
}

void fragment() {
	ALBEDO = mix(texture(doku, UV).rgb, COLOR.rgb, step(0.5, UV2.y));
}
