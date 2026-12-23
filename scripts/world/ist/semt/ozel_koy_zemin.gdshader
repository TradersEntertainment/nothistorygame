shader_type spatial;
// Karşı kıyı köylerinin zemin yaması (ozel_koy.gd): köşe rengi, UV ile sıra (omca, tarh, pulluk izi), kenarda yok olur.
// Yama arazinin ÜSTÜNE çizilir: titreşmesin diye köşe göze doğru ışın boyunca binde üç çekilir (izdüşüm değişmez).
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled, shadows_disabled;

uniform vec2 kose;       // arazi parçalarının başlangıcı (IstDunya.CX0, CZ0)
uniform float parca = 768.0;
uniform vec3 sinir = vec3(150.0, 700.0, 1900.0);
uniform float pay = 40.0;
varying vec3 dp;

// Arazi uzakta kaba ağla çizilir ve yamanın üstüne çıkar: köşe, parçanın o anki kademesinin yüksekliğine iner ya da çıkar.
// Kural dunya.gd _istenen_lod ile aynı; kademe değişirken (pay) iki kademenin yükseği alınır.
float kademe_y(vec4 y, vec3 p, vec3 goz) {
	vec2 a = kose + floor((p.xz - kose) / parca) * parca;
	vec2 u = max(max(a - goz.xz, goz.xz - a - parca), vec2(0.0));
	float d = length(u) + max(goz.y - 40.0, 0.0) * 0.6;
	float o = d < sinir.x + pay ? y.x : -1e4;
	if (d >= sinir.x && d < sinir.y + pay) o = max(o, y.y);
	if (d >= sinir.y && d < sinir.z + pay) o = max(o, y.z);
	if (d >= sinir.z) o = max(o, y.w);
	return o;
}

float kar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float gur(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(kar(i), kar(i + vec2(1, 0)), f.x), mix(kar(i + vec2(0, 1)), kar(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	dp.y = kademe_y(CUSTOM0, dp, CAMERA_POSITION_WORLD);
	vec3 e = (VIEW_MATRIX * vec4(dp, 1.0)).xyz;
	POSITION = PROJECTION_MATRIX * vec4(e * 0.997, 1.0);
}

void fragment() {
	// UV.x sıranın sırası (tam sayı = sıra ortası), UV.y sıranın gücü; COLOR.a yamanın payı
	float fw = fwidth(UV.x), s = 0.5 + 0.5 * cos(UV.x * 6.28318);
	s = mix(smoothstep(0.35, 0.75, s), 0.45, smoothstep(0.35, 0.9, fw)) * UV.y;
	float g = gur(dp.xz * 0.35) * 0.55 + gur(dp.xz * 1.7) * 0.45;
	vec3 a = COLOR.rgb;
	a = mix(a, vec3(0.105, 0.155, 0.050) * (0.8 + 0.5 * g), clamp(s, 0.0, 1.0));      // sıranın yeşili
	ALBEDO = a * (0.80 + 0.40 * g);
	ALPHA = smoothstep(0.18, 0.62, COLOR.a + (g - 0.5) * 0.45);
	ROUGHNESS = 1.0;
}
