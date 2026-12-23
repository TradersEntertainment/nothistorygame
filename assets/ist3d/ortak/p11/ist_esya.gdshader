shader_type spatial;
// Kaynak: mstrbought wip/ist3d-p11 + tools/ist3d/ortak_al.py (elle değiştirilmez)
// P11 eşya, gemi, köprü. Işık KARAR 1–2: ortam EMISSION'da, güneş sRGB'de farkla toplanır (dis_isik ile aynı).
// Köşe: COLOR.rgb ton × 0,5 × örnek rengi · COLOR.a 1 örnek rengi işler (bez, boya), 0 işlemez · UV2 (ön gök payı, ön yer payı)
// CUSTOM0 (arka gök payı (eksi: ocağın kendi parçalarına vuran ateş ısısı), kor ışıması (eksi: fener camı, yalnız `fener` ile yanar), 0–0,5 bez geçirgenliği × 2 / 1 maden, a = 1'de rüzgâr · a = 0'da ton × 0,5). MultiMesh'te use_colors = true şart.
render_mode ambient_light_disabled, cull_disabled;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D nrk : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;      // R,G normal xy (−eğim) · B pürüz · A örtme
uniform vec3 gok_ust = vec3(0.57, 0.76, 1.10);
uniform vec3 gok_ufuk = vec3(0.84, 0.87, 0.91);
uniform vec3 yer_sekme = vec3(0.57, 0.49, 0.38);
uniform sampler2D ist_dunya : filter_linear, repeat_disable, hint_default_white;
uniform mat4 ist_dunya_xf = mat4(vec4(0.0), vec4(0.0), vec4(0.0), vec4(0.5, 0.0, 0.5, 1.0));
uniform float kor_guc = 2.6;                      // korun parlaklığı (gündüz de görünür)
uniform vec3 isi_renk = vec3(3.6, 1.20, 0.22);     // ateşin yakınındaki yüze vuran sıcak ışık (ısı 1 iken)
uniform float fener = 0.0;                        // fener camı (CUSTOM0.y eksi): 0 gündüz sönük, 1 gece yanık, akşam arada; ordugah3d.gd isik() yazar
uniform vec3 suz = vec3(1.0, 0.84, 0.62);          // bezden süzülen ışığın rengi
uniform float gecir = 0.55;                        // bezin geçirgenliği 
uniform float poz = 0.92;
uniform vec3 gunes_carpan = vec3(1.0); uniform float son = 1.0;
uniform float golgeli = 1.0;
uniform float islak = 0.0;
uniform float ruzgar = 1.0;
varying vec3 v_p;
varying vec3 v_n;
varying float v_duz;
varying vec3 v_ton;
varying vec4 v_k;
varying vec2 dun_o;
varying vec3 is_l;
varying vec3 al_l;
varying vec3 ge_l;
varying vec3 f0_l;
varying float ao_l;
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
	float w = CUSTOM0.w * step(0.5, COLOR.a) * ruzgar;
	float f = dot(VERTEX, vec3(3.1, 1.3, 3.4)) - TIME * 4.6 + o.x * 0.61 + o.z * 0.47;
	VERTEX += NORMAL * (0.13 * w * (sin(f) + 0.4 * sin(f * 1.9 + 1.0)));
	float duz = 0.0;
	float inr = COLOR.a < 0.5 ? COLOR.a * 0.25 : 0.0;      // ince boru yarıçapı (m): uzakta bir pikselden incelip noktalanmasın
	if (inr > 0.002 && PROJECTION_MATRIX[3][3] < 0.5) {
		float piks = 2.0 * length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y);
		float kal = clamp(piks * 0.54 - inr, 0.0, 0.16);
		VERTEX += NORMAL / sqrt(olc2) * kal;
		duz = smoothstep(0.0, 0.45, kal / (kal + inr));      // incelen borunun aydınlık ve karanlık yüzü piksel piksel yer değiştirmesin
	}
	v_n = normalize(mat3(MODEL_MATRIX) * (NORMAL / olc2));
	v_n = normalize(mix(v_n, vec3(0.0, 1.0, 0.0), 0.95 * duz));
	v_duz = duz;
	v_ton = duz > 0.0 ? textureLod(renk, UV, 4.0).rgb : vec3(0.0);      // bir piksellik üçgende UV gözün dışına taşar: renk köşeden gelir
	v_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; dun_o = dun_oku(v_p, v_n);
	v_p -= CAMERA_POSITION_WORLD;
	v_k = CUSTOM0;
}
void fragment() {
	float ornek = step(0.5, COLOR.a);
	vec4 q = mix(texture(nrk, UV), vec4(0.5, 0.5, 0.8, 0.9), v_duz);
	vec3 a0 = clamp(mix(texture(renk, UV).rgb, v_ton, v_duz) * mix(vec3(v_k.w * 2.0), COLOR.rgb * 2.0, ornek), vec3(0.0), vec3(1.0));
	vec2 nm = q.xy * 2.0 - 1.0;
	// teğet çatısı UV türevinden (işaretli)
	vec3 px = dFdx(v_p), py = dFdy(v_p);
	vec2 ux = dFdx(UV), uy = dFdy(UV);
	float sg = ux.x * uy.y - ux.y * uy.x < 0.0 ? -1.0 : 1.0;
	vec3 N0 = normalize(v_n);
	vec3 tu = (px * uy.y - py * ux.y) * sg;
	vec3 tv = (py * ux.x - px * uy.x) * sg;
	tu -= N0 * dot(tu, N0);
	tv -= N0 * dot(tv, N0);
	tu /= max(length(tu), 1e-9);
	tv /= max(length(tv), 1e-9);
	vec3 n = normalize(N0 * sqrt(max(0.05, 1.0 - dot(nm, nm))) + tu * nm.x + tv * nm.y);
	bool on = FRONT_FACING;
	vec3 Nw = on || v_duz > 0.5 ? n : -n;
	float isi = max(-v_k.x, 0.0), arka = max(v_k.x, 0.0), metal = step(0.75, v_k.z);
	float ge = (1.0 - metal) * min(v_k.z * 2.0, 1.0);
	float gok_o = mix(on ? UV2.x : arka, 0.75, v_duz);
	float yer_o = mix(on ? UV2.y : arka * 0.6, 0.45, v_duz);
	float gok_a = on ? arka : UV2.x;
	vec3 sk_o = yer_sekme * sekme(gok_o, yer_o, dun_o), sk_a = yer_sekme * sekme(gok_a, gok_a * 0.4, dun_o); gok_o *= dun_o.x; gok_a *= dun_o.x; yer_o *= dun_o.y;
	vec3 a = dog(a0) * (1.0 - 0.35 * islak);
	float ao = q.w;
	vec3 v = -normalize(v_p);
	vec3 nx = dFdx(Nw), ny = dFdy(Nw);
	float kaba = clamp(q.z - 0.25 * islak, 0.12, 1.0);
	kaba = sqrt(sqrt(kaba * kaba * kaba * kaba + min(0.18, 0.5 * (dot(nx, nx) + dot(ny, ny)))));
	al_l = a * (1.0 - metal);
	ge_l = al_l * suz * (gecir * ge);
	f0_l = mix(vec3(0.04), a, metal);
	vec3 F = f0_l + (max(vec3(1.0 - kaba), f0_l) - f0_l) * pow(1.0 - clamp(dot(Nw, v), 0.0, 1.0), 5.0);
	vec3 r = reflect(-v, Nw);
	vec3 yan = mix(yer_sekme * 0.6, gokyuzu(r.y), smoothstep(-0.35, 0.25, r.y)) * (0.25 + 0.75 * gok_o);
	is_l = (al_l * (gokyuzu(Nw.y) * gok_o + yer_sekme * yer_o + sk_o)) * ao + ge_l * ((gokyuzu(-Nw.y) + yer_sekme * 0.4) * gok_a + sk_a) + yan * F * ao * (1.0 - 0.45 * kaba);
	is_l += a * a * (kor_guc * (v_k.y < 0.0 ? -v_k.y * fener : v_k.y) * (0.85 + 0.15 * sin(TIME * 3.1 + UV.x * 90.0)));
	is_l += (a * 0.85 + 0.022) * isi_renk * (isi * ao * (0.88 + 0.08 * sin(TIME * 9.1 + UV.x * 9.0) + 0.06 * sin(TIME * 15.7)));
	ao_l = mix(1.0, ao, 0.40);
	ALBEDO = a0;
	ROUGHNESS = kaba;
	METALLIC = metal;
	SPECULAR = 0.5;
	NORMAL = normalize((VIEW_MATRIX * vec4(Nw, 0.0)).xyz);
	EMISSION = cik(is_l);
}
void light() {
	vec3 lc_ = LIGHT_IS_DIRECTIONAL ? LIGHT_COLOR * gunes_carpan : LIGHT_COLOR;
	float c = dot(NORMAL, LIGHT);
	float nl = max(c, 0.0);
	vec3 g = (al_l * nl * ao_l + ge_l * max(-c, 0.0)) / PI;
	if (nl > 0.0) {
		vec3 h = normalize(VIEW + LIGHT);
		float al = max(ROUGHNESS * ROUGHNESS, 0.004);
		float nh = max(dot(NORMAL, h), 0.0);
		float nv = max(dot(NORMAL, VIEW), 1e-3);
		float d = nh * nh * (al * al - 1.0) + 1.0;
		g += (f0_l + (1.0 - f0_l) * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0)) * (al * al / (PI * d * d) * 0.5 / max(mix(2.0 * nl * nv, nl + nv, al), 1e-4) * nl * ao_l);
	}
	if (!LIGHT_IS_DIRECTIONAL) { g += al_l * ao_l * (0.16 * (1.0 - nl) * (0.6 + 0.4 * c)) / PI; }      // ocağın yerden ve bezden seken payı: ışığa sırtını dönen yüz delik gibi kararmasın
	g *= lc_ * (LIGHT_IS_DIRECTIONAL ? mix(ATTENUATION, 0.62, v_duz) : min(ATTENUATION, 0.75) * (v_k.x < -0.0008 ? mix(0.10, 1.0, smoothstep(0.002, 0.050, -v_k.x)) : 1.0));      // ocak ağı ateş ışığının gölgesini kendi taşır: kazanın içi, ayakların dış yüzü, odunun arkası. bir piksellik ip kendi kaba gölgesiyle benek benek olmasın
	if (LIGHT_IS_DIRECTIONAL && golgeli > 0.5) { g = max(Ti(T(is_l + g) - T(is_l)), vec3(0.0)); }
	SPECULAR_LIGHT += g;
}
