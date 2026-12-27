shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back;
// Suya batmış bez ya da çamura bulanmış el (Camur.islat kurar): altındaki dokunun üstüne yarı saydam ıslaklık. Geçişi yumuşaktır, leke çizmez.
// Çarpımlı geçiş (blend_mul) KULLANMA: OpenGL'de ton eşlemesi geçişe de uygulanıyor, kollar simsiyah kalıyordu.
// renk: ıslağın rengi · koyu: en çok örtme · taban ve oynak: örtmenin ortası ve yer yer farkı · kuru: kuruyunca açılır.
// leke 1: çamurlu el: ince bir film, avuçta ve parmak aralarında (desen: altındaki dokunun koyu yerleri) yumuşak kenarlı sürülme · sinir: ağın yerel z'sinde bittiği yer (kolda parmaklar eksi, dirsek artı: çamur yen ucunda biter).
uniform sampler2D gurultu : filter_linear_mipmap, repeat_enable;
uniform float koyu : hint_range(0.0, 1.0) = 0.0;
uniform vec3 renk = vec3(0.120, 0.108, 0.092);
uniform float taban = 0.75;
uniform float oynak = 0.8;
uniform sampler2D desen : source_color, filter_linear_mipmap, hint_default_white;
uniform float leke : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D maske : filter_linear_mipmap, hint_default_black;      // dokuya oturan hazır leke (tools/donem1815/el_camur.py): parmak kıvrılınca kaymaz
uniform vec2 maske_sec = vec2(0.0);      // maskenin kanalı (1,0) ya da (0,1); 0: maske yok, leke gürültüden
uniform vec2 sinir = vec2(1000.0, 1001.0);
uniform float kuru : hint_range(0.0, 1.0) = 0.0;
varying vec3 yp;
varying float alt;
varying vec3 yn;

void vertex() {
	yp = VERTEX;
	yn = NORMAL;
	alt = 0.5 - 0.5 * normalize(mat3(MODEL_MATRIX) * NORMAL).y;
}

void fragment() {
	float g = texture(gurultu, yp.xy * 1.6 + yp.z, 2.0).r * 0.6 + texture(gurultu, yp.zy * 2.3 + 0.4, 2.0).g * 0.4;
	ALBEDO = renk * mix(1.0, 1.7, kuru);
	ROUGHNESS = mix(0.38, 0.95, kuru);
	SPECULAR = mix(0.5, 0.15, kuru);
	// Gürültünün kendisi ince: sık örnekleyince benek benek, yanık izi gibi duruyordu. Üç yüzden ayrı örneklenir (dik yüzde çizgi olmasın)
	vec3 w = abs(normalize(yn));
	w /= w.x + w.y + w.z;
	float b = textureLod(gurultu, yp.xz * 1.1, 3.0).r * w.y + textureLod(gurultu, yp.xy * 1.1 + 0.3, 3.0).r * w.z + textureLod(gurultu, yp.zy * 1.1 + 0.6, 3.0).r * w.x;
	float d3 = dot(textureLod(desen, UV, 3.0).rgb, vec3(0.3, 0.59, 0.11));
	float d0 = dot(textureLod(desen, UV, 0.0).rgb, vec3(0.3, 0.59, 0.11));
	float el = 0.16 + 0.42 * smoothstep(0.36, 0.66, b) + 0.24 * alt + 0.45 * (1.0 - smoothstep(0.07, 0.21, d3)) + clamp((d3 - d0) * 5.0, 0.0, 0.35);
	float ort = mix(clamp(taban + 0.25 * (alt - 0.5) + (g - 0.5) * oynak, 0.0, 1.0), clamp(el, 0.0, 1.0), leke);
	if (maske_sec.x + maske_sec.y > 0.5) {
		float m = dot(texture(maske, UV).rg, maske_sec);
		m = clamp(m - kuru * 0.28, 0.0, 1.0) / (1.0 - kuru * 0.28);      // kurudukça önce ince yerler açılır
		m += clamp((d3 - d0) * 6.0, 0.0, 0.35) * smoothstep(0.0, 0.2, m);      // çizgiler ve tırnak kenarı koyu kalır
		ALBEDO *= clamp(0.55 + d0 / 0.42, 0.6, 1.35);
		ROUGHNESS = mix(0.66, 0.95, kuru);      // deride ince çamur: ıslak bez gibi parlayınca el cilalı eldivene dönüyordu
		SPECULAR = mix(0.2, 0.12, kuru);
		ALPHA = koyu * clamp(m, 0.0, 1.0) * mix(1.0, 0.65, kuru);
	} else ALPHA = koyu * ort * (1.0 - smoothstep(sinir.x, sinir.y, yp.z + (b - 0.5) * 0.16)) * mix(1.0, 0.5, kuru);
}
