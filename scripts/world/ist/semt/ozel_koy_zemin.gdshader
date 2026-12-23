shader_type spatial;
// Karşı kıyı köylerinin zemin yaması (ozel_koy.gd): köşe rengi, UV ile sıra (omca, tarh, pulluk izi), kenarda yok olur.
// Yama arazinin ÜSTÜNE çizilir: titreşmesin diye köşe göze doğru ışın boyunca binde üç çekilir (izdüşüm değişmez).
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_lambert, specular_disabled, shadows_disabled;

uniform vec2 kose;       // arazi parçalarının başlangıcı (IstDunya.CX0, CZ0)
uniform float parca = 768.0;
uniform vec3 sinir = vec3(150.0, 700.0, 1900.0);
uniform float pay = 40.0;
uniform float cek = 0.003;     // köşenin göze çekilme payı
// P10'un zemin dokusu (assets/ist3d/ortak/p10, 9 katman; A yükseklik). Renk köşeden gelir, doku yalnız ayrıntıyı verir: doku / katman ortalaması.
uniform float doku_var = 0.0;
uniform sampler2DArray d_renk : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray d_normal : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 dp;
const vec3 ORT_OT = vec3(0.117, 0.104, 0.039);
const vec3 ORT_TOPRAK = vec3(0.200, 0.128, 0.064);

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
	POSITION = PROJECTION_MATRIX * vec4(e * (1.0 - cek), 1.0);
}

vec3 dogrusal(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }

void fragment() {
	// UV.x sıranın sırası (tam sayı = sıra ortası), UV.y sıranın gücü; COLOR.a yamanın payı
	vec2 p = dp.xz;
	float fw = fwidth(UV.x), sr = cos(UV.x * 6.28318), s = 0.5 + 0.5 * sr;
	s = mix(smoothstep(0.35, 0.75, s), 0.45, smoothstep(0.35, 0.9, fw)) * UV.y;
	float g = gur(p * 0.35) * 0.55 + gur(p * 1.7) * 0.45;
	vec3 a = COLOR.rgb;
	a = mix(a, vec3(0.105, 0.155, 0.050) * (0.8 + 0.5 * g), clamp(s, 0.0, 1.0));      // sıranın yeşili
	float yuk = 0.45;
	vec3 n = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (doku_var > 0.5) {
		float ot = smoothstep(-0.015, 0.035, a.g - a.r + (g - 0.5) * 0.03);
		vec2 u1 = p / 2.6, u2 = mat2(vec2(0.80, 0.60), vec2(-0.60, 0.80)) * p / 6.1;       // ikinci örnek döşemenin tekrarını kırar
		vec4 t0 = mix(texture(d_renk, vec3(u1, 0.0)), texture(d_renk, vec3(u2, 0.0)), 0.35);
		vec4 t1 = mix(texture(d_renk, vec3(u1, 8.0)), texture(d_renk, vec3(u2, 2.0)), 0.35);
		vec3 k = mix(dogrusal(t1.rgb) / ORT_TOPRAK, dogrusal(t0.rgb) / ORT_OT, ot);
		yuk = mix(t1.a, t0.a, ot);
		a *= clamp(k, vec3(0.30), vec3(2.6));
		vec2 nd = mix(texture(d_normal, vec3(u1, 8.0)).rg, texture(d_normal, vec3(u1, 0.0)).rg, ot) * 2.0 - 1.0;
		// sürülmüş toprağın karığı: sıra dalgasının dünya düzlemindeki eğimi (uzakta söner)
		vec2 px = dFdx(p), py = dFdy(p);
		float det = px.x * py.y - px.y * py.x, ux = dFdx(UV.x), uy = dFdy(UV.x);
		vec2 gr = abs(det) > 1e-9 ? vec2(ux * py.y - uy * px.y, uy * px.x - ux * py.x) / det : vec2(0.0);
		float kr = step(0.01, UV.y) * (1.0 - smoothstep(0.12, 0.45, fw));
		n = normalize(n + vec3(nd.x, 0.0, nd.y) * 0.8 + vec3(gr.x, 0.0, gr.y) * sin(UV.x * 6.28318) * 0.55 * kr);
		a *= 1.0 - kr * 0.28 * smoothstep(0.2, 1.0, -sr);                                 // karığın dibi koyu
		NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	}
	ALBEDO = a * (0.80 + 0.40 * g);
	// kenar toprağın taneliğinden aşınır: düz üçgen kenarı görünmez
	float kn = COLOR.a + (g - 0.5) * 0.55 + (gur(p * 5.3) - 0.5) * 0.22 + (yuk - 0.45) * 0.35 * doku_var;
	ALPHA = smoothstep(0.34, 0.60, kn) * smoothstep(0.02, 0.20, COLOR.a);
	ROUGHNESS = 1.0;
}
