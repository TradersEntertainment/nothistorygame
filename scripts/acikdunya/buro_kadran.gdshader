shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// Dönen yıl silindiri: hücreler serit dokusunda. kay: hangi hücre ortada. Kurulumun ortasındaki nabızda da döner
// (yalnız gölgelendirici değeri değişir). 0. hücre kalkış, sonuncu varış; dönerken aradaki yıllar başa sarar.
uniform sampler2D serit : source_color, filter_linear, repeat_disable;
uniform float adet = 14.0;
uniform vec2 izgara = vec2(3.0, 6.0);      // şeritteki sütun ve satır (hücreler yukarıdan aşağı, sonra sağa)
uniform float kay = 0.0;
uniform float hiz = 0.0;             // hücre / çizim: hareket bulanıklığı
uniform bool don = false;
uniform float guc = 1.0;
void fragment() {
	float y = clamp((UV.y - 0.5) * 1.96, -0.98, 0.98);
	float a = asin(y);
	vec3 c = vec3(0.0);
	for (int k = 0; k < 7; k++) {
		float q = kay + 0.5 + a * 0.62 + (float(k) / 6.0 - 0.5) * hiz;
		float i = floor(q);
		float f = q - i;
		i = don ? 1.0 + mod(i - 1.0, adet - 2.0) : clamp(i, 0.0, adet - 1.0);
		c += textureLod(serit, vec2(floor(i / izgara.y) + clamp(UV.x, 0.003, 0.997), mod(i, izgara.y) + clamp(f, 0.01, 0.99)) / izgara, 0.0).rgb;
	}
	float kn = smoothstep(0.0, 0.03, min(UV.x, 1.0 - UV.x));
	ALBEDO = c / 7.0 * (0.25 + 0.95 * pow(cos(a), 0.8)) * kn * guc;
}
