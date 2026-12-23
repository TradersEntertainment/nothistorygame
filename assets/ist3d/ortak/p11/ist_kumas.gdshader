shader_type spatial;
// Kaynak: mstrbought wip/ist3d-p11 + tools/ist3d/ortak_al.py (elle değiştirilmez)
// P11 kumaş, ip, ağaç ve pirinç (çadır, sancak, yelken). Işık KARAR 1–2: ortam EMISSION'da, güneş sRGB'de farkla toplanır (dis_isik ile aynı).
// Köşe: COLOR.rgb ton × 0,5 × örnek rengi · COLOR.a 1 bez, 0 ağaç/ip · UV2 (ön gök payı, ön yer payı) · CUSTOM0 (arka gök payı, ön iç ışıma, arka iç ışıma, bezde rüzgâr / öbürlerinde ton × 0,5)
// Örnek verisi (INSTANCE_CUSTOM): x rüzgâr evresi · y içerideki kandil (0–1) · z saçak şeridinin boyası (0 lacivert; 0,2 yeşil; 0,4 kestane; 0,6 aşı sarısı; 0,8 kara; 1 soluk mavi) · w yıpranma (0–1: çamurlu etek, güneş solması). MultiMesh'te use_colors = true şart.
render_mode ambient_light_disabled, cull_disabled;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrk : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;      // R,G normal xy (−eğim) · B geçirgenlik (pirinçte 1) · A örtme
uniform vec4 ince_yer = vec4(0.875, 0.875, 0.125, 0.125);
uniform vec3 gok_ust = vec3(0.57, 0.76, 1.10);
uniform vec3 gok_ufuk = vec3(0.84, 0.87, 0.91);
uniform vec3 yer_sekme = vec3(0.57, 0.49, 0.38);
uniform sampler2D ist_dunya : filter_linear, repeat_disable, hint_default_white;
uniform mat4 ist_dunya_xf = mat4(vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.5, 0.0, 0.5, 1.0));
uniform vec3 ic_gun = vec3(0.30, 0.24, 0.16);      // gündüz bezin içeriye verdiği ışık (ışınım/π), yükleyici hesaplar
uniform vec3 kandil = vec3(3.2, 1.55, 0.52);       // içerideki yağ kandili (1 m'de ışınım)
uniform float kandil_k = 0.0;                      // gece 1, gündüz 0
uniform vec3 suz = vec3(1.0, 0.84, 0.62);          // bezden süzülen ışığın rengi
uniform float gecir = 0.55;                        // bezin geçirgenliği (atlas B ile çarpılır)
uniform float poz = 0.92;
uniform vec3 gunes_carpan = vec3(1.0); uniform float son = 1.0;
uniform float golgeli = 1.0;
uniform float islak = 0.0;
uniform float ruzgar = 1.0;
uniform float bayrak = 0.0;                        // 1: sancak/flama dalgası (yerel +x boyunca)
varying vec3 v_p;
varying vec3 v_n;
varying float v_duz;
varying vec3 v_ton;
varying vec3 v_kan;       // bezin arkasına kandilden gelen
varying vec3 v_kon;       // önüne gelen
varying vec4 v_k;
varying vec2 dun_o;
varying vec3 is_l;
varying vec3 al_l;
varying vec3 ge_l;
varying vec3 f0_l;
varying float ao_l;
varying float v_sic;      // uzaktaki kandilli çadır: göz fenere uyar, bezin ay payı çekilir
varying float ge_or;      // 1: bez
varying vec3 v_es;        // yerel yükseklik, şerit boyası, yıpranma
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 dog(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 cik(vec3 e) {
	e = max(e, vec3(0.0));
	vec3 s = 1.055 * pow(e, vec3(0.41666667));
	for (int i = 0; i < 2; i++) s -= (dog(s) - e) / (s * (s * 0.915918033 + 1.364342222) + 0.012522878);
	return s;
}
#else
vec3 dog(vec3 c) { return c; }
vec3 cik(vec3 e) { return e; }
#endif
vec3 T(vec3 x) { x *= poz; if (son > 0.5) { return cik(x); } vec3 f = (x * (x * 0.88 + 0.06) + 0.002) / (x * (x * 0.88 + 0.6) + 0.06) - 0.0333333; return cik(f / 0.578355); }
vec3 Ti(vec3 y) {
	if (son > 0.5) { return dog(y) / poz; }
	vec3 f = dog(clamp(y, vec3(0.0), vec3(0.999))) * 0.578355 + 0.0333333;
	vec3 a = 0.88 * (f - 1.0);
	vec3 b = 0.6 * f - 0.06;
	return (-b - sqrt(max(b * b - 4.0 * a * (0.06 * f - 0.002), vec3(0.0)))) / (2.0 * a) / poz;
}
vec3 gokyuzu(float y) { return mix(gok_ufuk, gok_ust, clamp(0.25 + 0.35 * y, 0.0, 1.0)); }
/// SARTNAME §4 dünya kapanma haritası (ist3d.gdshader ile aynı okuma): x komşu yapıların açık bıraktığı gök, y güneş gören zemin payı. Harita verilmezse 1
vec2 dun_oku(vec3 w, vec3 n) {
	vec3 d = (ist_dunya_xf * vec4(w + vec3(n.x, 0.0, n.z) * 0.15, 1.0)).xyz; vec4 h = textureLod(ist_dunya, d.xz, 0.0); float yk = clamp(d.y / max(h.g * 32.0, 0.5), 0.0, 1.0);
	return vec2(mix(mix(h.r, h.a, 1.0 - abs(n.y)), 1.0, yk * yk), h.b);
}
/// KARAR 4 seken ışık: kapanan gök yönünden komşu yapının yüzü, gölgedeki zeminden gök görünür; dip kapalı yerde söner (yer_sekme ile çarpılır)
float sekme(float g, float y, vec2 d) { return (g * (1.0 - d.x) * (0.40 + 0.45 * d.y) + y * (1.0 - d.y) * 0.35) * (0.25 + 0.75 * smoothstep(0.0, 0.45, d.x)); }
void vertex() {
	vec3 olc2 = vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz));
	vec3 o = MODEL_MATRIX[3].xyz;
	float evre = o.x * 0.61 + o.z * 0.47 + INSTANCE_CUSTOM.x * 6.283;
	float bez = step(0.5, COLOR.a);
	float w = CUSTOM0.w * bez * ruzgar;
	vec3 nl = NORMAL;
	if (bayrak > 0.5) {
		float f1 = VERTEX.x * 3.3 - TIME * 5.2 + evre + VERTEX.y * 0.7;
		float f2 = VERTEX.x * 6.1 - TIME * 8.3 + evre * 1.7 - VERTEX.y * 1.6;
		float a = 0.20 * w;
		VERTEX.z += a * (sin(f1) + 0.38 * sin(f2)) + 0.10 * w * sin(TIME * 0.9 + evre);
		VERTEX.y += -0.05 * w * (1.0 + sin(f1 * 0.5 + 1.0));
		float eg = a * (3.3 * cos(f1) + 0.38 * 6.1 * cos(f2));
		nl = normalize(nl - vec3(eg * nl.z, 0.0, 0.0) * bez);
	} else {
		float es = 0.5 + 0.5 * sin(TIME * 0.7 + evre);
		VERTEX += NORMAL / sqrt(olc2) * (0.030 * w * (0.35 + es) * sin(TIME * 2.6 + evre + dot(VERTEX, vec3(3.1, 1.7, 2.3))));
	}
	float duz = 0.0;
	float inr = COLOR.a < 0.5 ? COLOR.a * 0.25 : 0.0;      // ince boru yarıçapı (m): uzakta bir pikselden incelip noktalanmasın
	if (inr > 0.002 && PROJECTION_MATRIX[3][3] < 0.5) {
		float piks = 2.0 * length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		float kal = clamp(piks * 0.54 - inr, 0.0, 0.16);
		VERTEX += NORMAL / sqrt(olc2) * kal;
		duz = smoothstep(0.0, 0.45, kal / (kal + inr));      // incelen borunun aydınlık ve karanlık yüzü piksel piksel yer değiştirmesin
	}
	if (PROJECTION_MATRIX[3][3] > 0.5 && bez > 0.5) {      // gölge geçişi: bez ışıktan geri çekilir ki kendi üstüne leke leke gölge düşürmesin. Güneş yalayarak geliyorsa pay açıyla büyür (dik uzaklık hep 5,5 cm)
		float ci = abs(normalize(mat3(MODELVIEW_MATRIX) * (nl / olc2)).z);
		VERTEX += (inverse(MODELVIEW_MATRIX) * vec4(0.0, 0.0, -clamp(0.055 / max(ci, 0.05), 0.06, 0.42), 0.0)).xyz;
	}
	NORMAL = nl;
	v_n = normalize(mat3(MODEL_MATRIX) * (nl / olc2));
	v_n = normalize(mix(v_n, vec3(0.0, 1.0, 0.0), 0.95 * duz));
	v_duz = duz;
	v_ton = duz > 0.0 ? textureLod(renk, UV, 4.0).rgb : vec3(0.0);      // bir piksellik üçgende UV gözün dışına taşar: renk köşeden gelir
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_p = wp - CAMERA_POSITION_WORLD;
	dun_o = dun_oku(wp, v_n);
	vec3 kn = (MODEL_MATRIX * vec4(clamp(VERTEX.x, -0.22, 0.22), 1.15, 0.0, 1.0)).xyz - wp;
	float d2 = dot(kn, kn) + 0.12;
	float c = dot(v_n, kn) / sqrt(d2);
	float tit = 0.92 + 0.08 * sin(TIME * 7.3 + evre * 3.0) * sin(TIME * 11.9 + evre);
	vec3 L = kandil * (INSTANCE_CUSTOM.y * kandil_k * tit * 2.2);      // kandilli çadır yakında da uzakta da içinden aydınlık okunsun
	v_sic = INSTANCE_CUSTOM.y * kandil_k * mix(0.55, 1.0, smoothstep(35.0, 150.0, length(v_p)));
	L *= mix(vec3(1.0), vec3(1.10, 1.08, 0.44), v_sic);
	float aci_ = atan(VERTEX.z, VERTEX.x);      // içerideki direk, sandık ve insanların bezdeki yumuşak gölgesi: ışık eşit yayılmaz
	float bas_ = mix(1.0, mix(1.65, 0.20, smoothstep(0.25, 2.3, VERTEX.y)) * mix(0.50, 1.45, smoothstep(0.45, 0.95, VERTEX.z / (length(VERTEX.xz) + 0.02))), v_sic);      // uzakta: dip ve kapı parlak, tepe sönük; çadır boyanmış turuncu külah gibi durmaz
	float ic_g = bas_ * (0.66 + 0.58 * sin(aci_ * 2.0 + evre * 5.0) * sin(aci_ * 3.0 - evre * 3.0 + VERTEX.y)) * mix(0.30, 1.0, smoothstep(0.05, 1.05, VERTEX.y));
	v_kan = L * (max(-c, 0.0) / d2 * 9.0 * ic_g + mix(0.40, 1.0, v_sic) * bas_ * CUSTOM0.z) * 0.318;      // bez içinde saçılan pay: kandil gecede okunur
	v_kon = L * (max(c, 0.0) / d2 * step(0.02, CUSTOM0.y) + 0.10 * CUSTOM0.y) * 0.318;
	v_k = CUSTOM0;
	v_es = vec3(VERTEX.y, INSTANCE_CUSTOM.z, INSTANCE_CUSTOM.w);
}
void fragment() {
	float bez = step(0.5, COLOR.a);
	vec4 q = mix(texture(nrk, UV), vec4(0.5, 0.5, 0.8, 0.9), v_duz);
	vec3 ham0 = texture(renk, UV).rgb;
	if (bez > 0.5 && v_es.y > 0.05) {      // saçak şeridi ve dilim biyesi her çadırda ayrı boya
		float bm = smoothstep(0.012, 0.075, ham0.b - ham0.r);
		float bi = floor(v_es.y * 5.0 + 0.5);
		vec3 by = bi < 1.5 ? vec3(0.21, 0.31, 0.19) : bi < 2.5 ? vec3(0.37, 0.22, 0.13) : bi < 3.5 ? vec3(0.60, 0.42, 0.17) : bi < 4.5 ? vec3(0.17, 0.15, 0.13) : vec3(0.38, 0.45, 0.52);
		ham0 = mix(ham0, by * clamp(dot(ham0, vec3(0.33)) / 0.19, 0.5, 1.7), bm);
	}
	vec3 a0 = mix(ham0, v_ton, v_duz) * mix(vec3(v_k.w * 2.0), COLOR.rgb * 2.0, bez);
	if (bez > 0.5 && v_es.z > 0.01) {      // yıpranma: eteğe sıçrayan çamur (düz çizgi değil, dil dil), geniş solma lekesi
		vec2 wz = (v_p + CAMERA_POSITION_WORLD).xz;
		float g1 = sin(wz.x * 4.7 + wz.y * 2.1) * sin(wz.y * 5.3 - wz.x * 1.7), g2 = sin(wz.x * 13.1 - wz.y * 7.9) * sin(wz.y * 11.7 + wz.x * 9.3);
		float yk = max(v_es.x - 0.06, 0.0) / (0.24 + 0.15 * g1 + 0.07 * g2);
		a0 *= 1.0 + 0.10 * v_es.z * sin(wz.x * 1.9 + v_es.x * 1.3) * sin(wz.y * 2.3 - v_es.x * 0.9);
		a0 = mix(a0, vec3(0.43, 0.335, 0.235) * (0.92 + 0.14 * g2), v_es.z * 0.95 * exp(-yk * sqrt(yk)) * (1.0 - v_duz));
	}
	vec2 nm = q.xy * 2.0 - 1.0;
	float uz = length(v_p);
	float yakin = bez * (1.0 - smoothstep(1.8, 4.5, uz));
	vec2 gx = dFdx(UV) * 64.0, gy = dFdy(UV) * 64.0;
	vec3 inc = textureGrad(nrk, ince_yer.xy + (fract(UV * 64.0) * 0.98 + 0.01) * ince_yer.zw, gx * ince_yer.zw, gy * ince_yer.zw).xyz;
	float it = textureGrad(renk, ince_yer.xy + (fract(UV * 64.0) * 0.98 + 0.01) * ince_yer.zw, gx * ince_yer.zw, gy * ince_yer.zw).g;
	nm += (inc.xy * 2.0 - 1.0) * 0.42 * yakin;
	a0 *= 1.0 + (it - 0.5) * 0.40 * yakin;
	// teğet çatısı UV türevinden (işaretli)
	vec3 px = dFdx(v_p), py = dFdy(v_p);
	vec2 ux = dFdx(UV), uy = dFdy(UV);
	float dt = ux.x * uy.y - ux.y * uy.x;
	float sg = dt < 0.0 ? -1.0 : 1.0;
	vec3 tu = (px * uy.y - py * ux.y) * sg;
	vec3 tv = (py * ux.x - px * uy.x) * sg;
	vec3 N0 = normalize(v_n);
	tu -= N0 * dot(tu, N0);
	tv -= N0 * dot(tv, N0);
	tu /= max(length(tu), 1e-9);
	tv /= max(length(tv), 1e-9);
	vec3 n = normalize(N0 * sqrt(max(0.05, 1.0 - dot(nm, nm))) + tu * nm.x + tv * nm.y);
	bool on = FRONT_FACING;
	vec3 Nw = on || v_duz > 0.5 ? n : -n;
	float gok_o = mix(on ? UV2.x : v_k.x, 0.75, v_duz);
	float yer_o = mix(on ? UV2.y : v_k.x * 0.6, 0.45, v_duz);
	float ici = bez * (1.0 - v_duz) * smoothstep(0.06, 0.30, (on ? v_k.x : UV2.x) - (on ? UV2.x : v_k.x));      // görünen yüz çadırın içi mi (gök öbür yüzde; çatı üçgenleri içe dönük sarılı, FRONT_FACING buna yetmez)
	float ic_o = on ? v_k.y : v_k.z;
	float gok_a = on ? v_k.x : UV2.x;
	float ic_a = on ? v_k.z : v_k.y;
	vec3 kan_o = on ? v_kon : v_kan;
	vec3 kan_a = on ? v_kan : v_kon;
	float metal = (1.0 - bez) * smoothstep(0.85, 0.97, q.z);
	vec3 a = dog(clamp(a0, vec3(0.0), vec3(1.0)));
	a *= 1.0 - 0.35 * islak;
	float ao = q.w;
	vec3 ham = a;
	a *= 1.0 - 0.42 * bez * dot(a, vec3(0.2126, 0.7152, 0.0722));      // ağartılmış bez güneşte patlamasın: açık ton çok, kırmızı ve lacivert az kısılır
	a *= mix(vec3(1.0), vec3(0.50, 0.56, 0.70), kandil_k * bez);      // ay ışığında ağartılmamış bez gri-mavi okunur, gündüz beyazı gibi parlamaz
	a *= mix(vec3(1.0), vec3(0.66, 0.50, 0.30), v_sic * bez);      // yoksa ay mavisi + kandil = somon pembesi
	al_l = a * (1.0 - metal);
	ge_l = ham * suz * (bez * gecir * q.z);
	vec3 yb = mix(vec3(1.0), COLOR.rgb * 2.0, bez);
	vec3 oda = ic_gun * yb;
	vec3 sk_o = yer_sekme * sekme(gok_o, yer_o, dun_o), sk_a = yer_sekme * sekme(gok_a, gok_a * 0.4, dun_o); gok_o *= dun_o.x; gok_a *= dun_o.x; yer_o *= dun_o.y;
	vec3 on_is = gokyuzu(Nw.y) * gok_o + yer_sekme * yer_o + sk_o + oda * ic_o + kan_o;
	vec3 ark_is = gokyuzu(-Nw.y) * gok_a + yer_sekme * (gok_a * 0.4) + sk_a + oda * ic_a + kan_a;
	is_l = (al_l * on_is) * ao + ge_l * ark_is * mix(1.0, ao, 0.5);
	if (on && bayrak < 0.5) { ge_l *= 0.0; }      // dış yüzden bakarken arkadan gelen güneş zaten başka bir bezden geçmiştir (payı ic_gun'de); kapıdan giren ışık duvarda leke gibi görünmesin
	if (bayrak < 0.5) { float lo = mix(1.0, 0.42, ici * smoothstep(9.0, 26.0, uz) * (1.0 - kandil_k)); is_l *= lo; ge_l *= lo; al_l *= lo; }      // güneşe uyan göz için uzaktaki kapının içi loştur; bezden süzülen gün kandil gibi yanmasın
	vec3 v = -normalize(v_p);
	f0_l = mix(vec3(0.0), a, metal);
	vec3 r = reflect(-v, Nw);
	is_l += f0_l * mix(gokyuzu(r.y) * smoothstep(-0.35, 0.25, r.y), yer_sekme, 0.35) * ao * (0.35 + 0.65 * gok_o);
	ao_l = mix(1.0, ao, 0.45);
	ge_or = bez * (1.0 - v_duz) * (1.0 - bayrak);
	ALBEDO = clamp(a0, vec3(0.0), vec3(1.0));
	ROUGHNESS = mix(1.0, 0.38, metal);
	METALLIC = metal;
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(Nw, 0.0)).xyz);
	EMISSION = cik(is_l);
}
void light() {
	vec3 lc_ = LIGHT_IS_DIRECTIONAL ? LIGHT_COLOR * gunes_carpan : LIGHT_COLOR;
	float c = dot(NORMAL, LIGHT);
	vec3 ng = normalize((VIEW_MATRIX * vec4(v_n, 0.0)).xyz);
	float cg = abs(dot(ng, LIGHT));
	if (ge_or > 0.0) {      // bez: ışık yalayarak gelince kabartma leke leke yanıp sönmesin; geçiş yumuşak
		if (dot(ng, NORMAL) < 0.0) { ng = -ng; }
		c = mix(c, dot(ng, LIGHT), 0.75 * (1.0 - smoothstep(0.10, 0.50, cg)));
	}
	float nl = ge_or > 0.0 ? max(0.5 * (c + sqrt(c * c + 0.012)) - 0.005, 0.0) : max(c, 0.0);
	vec3 g = (al_l * nl * ao_l + ge_l * max(-c, 0.0)) / PI;
	if (!LIGHT_IS_DIRECTIONAL) { g += al_l * ao_l * (0.12 * (1.0 - nl) * (0.6 + 0.4 * c)) / PI; }
	if (f0_l.x > 0.01 && nl > 0.0) {
		vec3 h = normalize(VIEW + LIGHT);
		float al = ROUGHNESS * ROUGHNESS;
		float nh = max(dot(NORMAL, h), 0.0);
		float nv = max(dot(NORMAL, VIEW), 1e-3);
		float d = nh * nh * (al * al - 1.0) + 1.0;
		g += f0_l * (al * al / (PI * d * d) * 0.5 / max(mix(2.0 * nl * nv, nl + nv, al), 1e-4) * nl * ao_l);
	}
	float egik = LIGHT_IS_DIRECTIONAL ? 1.0 - smoothstep(0.08, 0.30, cg) : 0.0;      // güneş beze yalayarak geliyorsa kendi gölgesi çizgi çizgi olur: orada gölge yerine ortası
	g *= lc_ * (LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION, 0.55, max(v_duz, egik)) : ATTENUATION * (1.0 - 0.58 * bayrak));      // bir piksellik ip kendi kaba gölgesiyle benek benek olmasın
	if (LIGHT_IS_DIRECTIONAL && golgeli > 0.5) { g = max(Ti(T(is_l + g) - T(is_l)), vec3(0.0)); }
	SPECULAR_LIGHT += g;
}
