shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled, cull_back;
// Büro kapısının açıklığı: içerisi (buro_kabin.gd'nin SubViewport'u) buradan görünür; kapının arkasında oda yoktur.
// Görüntü kendi ortamının ton eğrisinden geçmiş gelir. Dünyanın kamerası aynı eğriyi bir daha uygulamasın diye önce tersi alınır:
// kapıdan girerken görüntü ekranı kapladığında renk sıçramaz.
uniform sampler2D gorunum : source_color, filter_linear, repeat_disable;
uniform float poz = 1.0;             // dünya ortamının pozlaması
uniform float beyaz = 1.0;
uniform bool egri = true;            // dünya FILMIC (değilse düz)
uniform float guc = 1.0;

vec3 filmik(vec3 c) {
	const float A = 0.88;
	const float B = 0.60;
	const float C = 0.10;
	const float D = 0.20;
	const float E = 0.01;
	const float F = 0.30;
	return ((c * (A * c + C * B) + D * E) / (c * (A * c + B) + D * F)) - E / F;
}
vec3 filmik_ters(vec3 y, float w) {
	const float A = 0.88;
	const float B = 0.60;
	const float C = 0.10;
	const float D = 0.20;
	const float E = 0.01;
	const float F = 0.30;
	vec3 k = min(y * filmik(vec3(w)).x + E / F, vec3(0.985));
	vec3 a = A * (1.0 - k);
	vec3 b = B * (C - k);
	vec3 c = D * (E - k * F);
	return (-b + sqrt(max(b * b - 4.0 * a * c, vec3(0.0)))) / (2.0 * a);
}

void fragment() {
	vec3 c = texture(gorunum, UV).rgb * guc;
	ALBEDO = (egri ? filmik_ters(clamp(c, vec3(0.0), vec3(1.0)), beyaz) : c) / max(poz, 0.01);
}
