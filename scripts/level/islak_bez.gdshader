shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Suya batmış bez ya da çamura bulanmış el (Camur.islat kurar): altındaki dokunun üstüne yarı saydam ıslaklık. Geçişi yumuşaktır, leke çizmez.
// Çarpımlı geçiş (blend_mul) KULLANMA: OpenGL'de ton eşlemesi geçişe de uygulanıyor, kollar simsiyah kalıyordu.
// renk: ıslağın rengi · koyu: en çok örtme · taban ve oynak: örtmenin ortası ve yer yer farkı · kuru: kuruyunca açılır.
// leke 1: bütünü değil yer yer (çamurlu el) · sinir: ağın yerel z'sinde bittiği yer (kolda parmaklar eksi, dirsek artı: çamur yen ucunda biter).
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform float koyu : hint_range(0.0, 1.0) = 0.0;
uniform vec3 renk = vec3(0.120, 0.108, 0.092);
uniform float taban = 0.75;
uniform float oynak = 0.8;
uniform float leke : hint_range(0.0, 1.0) = 0.0;
uniform vec2 sinir = vec2(1000.0, 1001.0);
uniform float kuru : hint_range(0.0, 1.0) = 0.0;
varying vec3 yp;
varying float alt;

void vertex() {
	yp = VERTEX;
	alt = 0.5 - 0.5 * normalize(mat3(MODEL_MATRIX) * NORMAL).y;
}

void fragment() {
	float g = texture(gurultu, yp.xy * 1.6 + yp.z, 2.0).r * 0.6 + texture(gurultu, yp.zy * 2.3 + 0.4, 2.0).g * 0.4;
	ALBEDO = renk * mix(1.0, 1.7, kuru);
	ROUGHNESS = mix(0.38, 0.95, kuru);
	SPECULAR = mix(0.5, 0.15, kuru);
	float b = texture(gurultu, yp.xz * 4.6 + yp.y * 3.1, 1.0).r * 0.7 + texture(gurultu, yp.xz * 11.0 - yp.y * 5.0, 1.0).g * 0.3;
	float ort = mix(clamp(taban + 0.25 * (alt - 0.5) + (g - 0.5) * oynak, 0.0, 1.0), smoothstep(0.43, 0.59, b), leke);
	ALPHA = koyu * ort * (1.0 - smoothstep(sinir.x, sinir.y, yp.z + (b - 0.5) * 0.16)) * mix(1.0, 0.6, kuru);
}
