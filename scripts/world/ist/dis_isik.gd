extends RefCounted
## class_name YOK (preload ile). Blender'da kodla modellenmiş DIŞ mekân parçalarının (sur ailesi, top, mevzi eşyası) ortak malzemesi.
## Motorun kendi malzemesi güneşi iki kat topluyordu (Compatibility gölgeli ışığı ekran eğrisinden SONRA ekler: 0,85 olması gereken taş 1,00
## çıkıyor, gölge sınırı yırtık oluyor). Burada ortam üç renkli (gök, ufuk, yerden seken), güneş doğru toplanır: T(ortam + güneş).
## Sahne bir kez `ortam(e, …)` çağırır; Look pozlamayı/ortamı değiştirince `tazele(e)`.
const KOD := """shader_type spatial;
render_mode ambient_light_disabled, cull_back;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kabart : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ton = vec3(1.0);        // sRGB çarpan
uniform float kose = 0.0;            // 1: köşe rengi (aynı atlas her panoda başka ton)
uniform vec3 gok = vec3(0.30, 0.42, 0.60);      // doğrusal ışınım (enerjiyle çarpılmış)
uniform vec3 ufuk = vec3(0.42, 0.46, 0.50);
uniform vec3 zemin = vec3(0.16, 0.15, 0.13);
uniform float poz = 1.0;
uniform float son = 1.0;             // 1: glow/renk ayarı açık (Look): ton eşleme en sonda, geçişler yalnız sRGB'de toplanır; 0: düz sahne
uniform float golgeli = 1.0;         // güneş gölge düşürüyor mu (düşürmüyorsa motor zaten doğru toplar)
varying vec3 is_l;
varying vec3 al_l;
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
vec3 ortam(float y) { return mix(mix(zemin, ufuk, smoothstep(-0.9, 0.25, y)), gok, smoothstep(0.0, 1.0, y)); }
void fragment() {
	vec3 o = texture(orm, UV).rgb;
	vec3 a0 = texture(renk, UV).rgb * ton * mix(vec3(1.0), COLOR.rgb, kose);
	vec3 a = dog(a0);
	vec3 nm = texture(kabart, UV).rgb;
	vec3 t;
	t.xy = nm.xy * 2.0 - 1.0;
	t.z = sqrt(max(0.0, 1.0 - dot(t.xy, t.xy)));
	NORMAL_MAP = nm;
	vec3 n = normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL * t.z);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 nx = dFdx(nw);
	vec3 ny = dFdy(nw);
	float kaba = clamp(o.g, 0.06, 1.0);
	kaba = sqrt(sqrt(kaba * kaba * kaba * kaba + min(0.18, 0.5 * (dot(nx, nx) + dot(ny, ny)))));
	f0_l = mix(vec3(0.04), a, o.b);
	al_l = a * (1.0 - o.b);
	vec3 F = f0_l + (max(vec3(1.0 - kaba), f0_l) - f0_l) * pow(1.0 - clamp(dot(nw, v), 0.0, 1.0), 5.0);
	vec3 r = reflect(-v, nw);
	vec3 yan = mix(ortam(clamp(r.y * 2.2, -1.0, 1.0)), ortam(r.y), kaba);
	is_l = al_l * ortam(nw.y) * o.r + yan * F * o.r * (1.0 - 0.45 * kaba);
	ao_l = mix(1.0, o.r, 0.35);
	ALBEDO = a0;
	METALLIC = o.b;
	ROUGHNESS = kaba;
	SPECULAR = 0.5;
	EMISSION = cik(is_l);
}
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	float nv = max(dot(NORMAL, VIEW), 1e-3);
	vec3 h = normalize(VIEW + LIGHT);
	float nh = max(dot(NORMAL, h), 0.0);
	float al = max(ROUGHNESS * ROUGHNESS, 0.004);
	float d = nh * nh * (al * al - 1.0) + 1.0;
	float dv = al * al / (PI * d * d) * 0.5 / max(mix(2.0 * nl * nv, nl + nv, al), 1e-4);
	vec3 fr = f0_l + (1.0 - f0_l) * pow(1.0 - max(dot(VIEW, h), 0.0), 5.0);
	vec3 g = LIGHT_COLOR * (ATTENUATION * ao_l * nl) * (al_l / PI + fr * dv * SPECULAR_AMOUNT);
	if (LIGHT_IS_DIRECTIONAL && golgeli > 0.5) {
		g = max(Ti(T(is_l + g) - T(is_l)), vec3(0.0));
	}
	SPECULAR_LIGHT += g;
}
"""
## ORTAK IŞIK türevi: aynı atlas ve aynı doğru toplama, ama gök, yer, güneş ve lamba payları oyunun tek ışık sisteminden
## (scripts/level/isik.gd genel değerleri) gelir: yanındaki kişi, ova ve eşyayla aynı ışıkta durur. Kapalıysa (GDERI_ISIK0) KOD kalır.
const KOD_ORTAK := """shader_type spatial;
render_mode ambient_light_disabled, cull_back;
#include "res://scripts/shaders/isik.gdshaderinc"
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kabart : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 ton = vec3(1.0);        // sRGB çarpan
uniform float kose = 0.0;            // 1: köşe rengi (aynı atlas her panoda başka ton)
uniform float yans = 1.0;            // gök yansıması payı (metal)
uniform vec3 golge_ton = vec3(0.50, 0.565, 0.69);     // açık havada gündüz ortamın payı: gölge mavi-gri, güneşin dörtte biri
uniform float gunes_k = 1.24;        // açık havada güneşin payı (akşamda alçak güneş baskın: saat())
uniform float parca_ao = 0.35;       // güneşin pişmiş kuytudan payı
uniform float golgeli = 1.0;         // güneş gölge düşürüyor mu
varying vec3 is_l;
varying vec3 al_l;
varying vec3 f0_l;
varying float ao_l;
varying float sis_l;
void fragment() {
	vec3 o = texture(orm, UV).rgb;
	vec3 a0 = texture(renk, UV).rgb * ton * mix(vec3(1.0), COLOR.rgb, kose);
	vec3 a = dog(a0);
	vec3 nm = texture(kabart, UV).rgb;
	vec3 t;
	t.xy = nm.xy * 2.0 - 1.0;
	t.z = sqrt(max(0.0, 1.0 - dot(t.xy, t.xy)));
	NORMAL_MAP = nm;
	vec3 n = normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL * t.z);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	float dy = (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).y - CAMERA_POSITION_WORLD.y;
	vec3 nx = dFdx(nw);
	vec3 ny = dFdy(nw);
	float kaba = clamp(o.g, 0.06, 1.0);
	kaba = sqrt(sqrt(kaba * kaba * kaba * kaba + min(0.18, 0.5 * (dot(nx, nx) + dot(ny, ny)))));
	f0_l = mix(vec3(0.04), a, o.b) * smoothstep(0.0, 0.07, max(a0.r, max(a0.g, a0.b)));      // is ve kurum: namlu içi kapkara, göğü yansıtmaz
	al_l = a * (1.0 - o.b);
	// yalayan bakışta pütürün normali ufkun arkasına düşüyor, Fresnel tam güce çıkıp tuncun kenarında bembeyaz kıymık bırakıyordu
	float nv = max(dot(nw, v), 0.5 * max(dot(normalize(NORMAL), VIEW), 0.0) + 0.16);
	vec3 F = f0_l + (max(vec3(1.0 - kaba), f0_l) - f0_l) * pow(1.0 - min(nv, 1.0), 5.0);
	vec3 r = reflect(-v, nw);
	vec3 e = mix(is_alt.rgb, is_ust.rgb, is_dik(nw.y, dy)) * is_yuk(nw.y, dy);
	e *= is_t0.y < 1.001 ? golge_ton : vec3(1.0);
	is_l = al_l * e * o.r + is_yansi(r.y, kaba) * F * o.r * (1.0 - 0.45 * kaba) * yans;
	ao_l = mix(1.0, o.r, parca_ao);
	sis_l = is_sispay(length(VERTEX));
	ALBEDO = a0;
	METALLIC = o.b;
	ROUGHNESS = kaba;
	SPECULAR = 0.5;
	EMISSION = cik(is_l);
}
void light() {
	float nl = max(dot(NORMAL, LIGHT), 0.0);
	vec3 e = LIGHT_COLOR * (ATTENUATION * ao_l / IS_PI);
	if (LIGHT_IS_DIRECTIONAL) e *= is_gun.rgb * (is_t0.y < 1.001 ? gunes_k : 1.0); else e = is_doy(is_lamba(e) * is_havuz(ATTENUATION));
	vec3 g = e * nl * al_l;
	if (nl > 0.0) {
		vec3 fr = f0_l + (1.0 - f0_l) * pow(1.0 - max(dot(VIEW, normalize(VIEW + LIGHT)), 0.3), 5.0) * step(1e-4, f0_l.r);
		g += e * is_ggx(NORMAL, VIEW, LIGHT, ROUGHNESS) * fr * SPECULAR_AMOUNT;
	}
	if (LIGHT_IS_DIRECTIONAL && golgeli > 0.5) {
		SPECULAR_LIGHT += max(is_ekle(is_l, g, sis_l), vec3(0.0));
	} else {
		SPECULAR_LIGHT += g;
	}
}
"""
## Çarpan katman (su izi, nem, yol kiri). Glow açıkken motor sahneyi ¼ parlaklıkta saklar; MUL karışımının çıktısı da ¼'e iner ve
## altındaki duvar simsiyah olurdu (ölçüldü: 0,60 yerine 0,11) → `kat` = 4. Glow kapalıyken 1.
const KOD_CARPAN := """shader_type spatial;
render_mode unshaded, blend_mul, fog_disabled, shadows_disabled;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float poz = 1.0;
uniform float kat = 4.0;
vec3 dog(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c)); }
vec3 cik(vec3 c) { return mix(c * 12.92, 1.055 * pow(c, vec3(0.41666667)) - 0.055, step(vec3(0.0031308), c)); }
void fragment() { ALBEDO = cik(dog(texture(renk, UV).rgb * kat) / poz); }
"""
static var _kod := {}
static var _hepsi: Array[WeakRef] = []
static var _ort := {}
static var _cevre: WeakRef
static var _yer := Color("8a8272")
static var _golge := true


static func _golgelendirici(cift: bool) -> Shader:
	if not _kod.has(cift):
		var s := Shader.new()
		s.code = KOD.replace("cull_back", "cull_disabled") if cift else KOD
		_kod[cift] = s
	return _kod[cift]


## renk, orm, kabart dokuları; s: ek değişkenler (ton: Color, kose)
static func malzeme(renk: Texture2D, orm: Texture2D, kabart: Texture2D, s := {}, cift := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _golgelendirici(cift)
	m.set_shader_parameter("renk", renk)
	m.set_shader_parameter("orm", orm)
	m.set_shader_parameter("kabart", kabart)
	for k: String in s:
		var v: Variant = s[k]
		m.set_shader_parameter(k, Vector3(v.r, v.g, v.b) if v is Color else v)
	for k: String in _ort:
		m.set_shader_parameter(k, _ort[k])
	_hepsi.append(weakref(m))
	return m


## Malzemeyi ortak ışık türevine geçirir (kod: KOD_ORTAK'tan türetilmiş özel kod olabilir)
static func ortakla(m: ShaderMaterial, kod := KOD_ORTAK) -> ShaderMaterial:
	if OS.has_environment("GDERI_ISIK0"):
		return m
	var k := kod.hash()
	if not _kod.has(k):
		var s := Shader.new()
		s.code = kod
		_kod[k] = s
	m.shader = _kod[k]
	return m


static func carpan(renk: Texture2D) -> ShaderMaterial:
	if not _kod.has("carpan"):
		var s := Shader.new()
		s.code = KOD_CARPAN
		_kod["carpan"] = s
	var m := ShaderMaterial.new()
	m.shader = _kod["carpan"]
	m.set_shader_parameter("renk", renk)
	for k: String in ["poz", "kat"]:
		if _ort.has(k):
			m.set_shader_parameter(k, _ort[k])
	_hepsi.append(weakref(m))
	return m


## Günün saati: gölgenin rengi ve güneşin payı (yalnız KOD_ORTAK türevleri okur). Akşamda gölge morarır, alçak güneş kenarı yakar.
static func saat(golge: Vector3, gunes: float) -> void:
	for w in _hepsi:
		var m := w.get_ref() as ShaderMaterial
		if m != null:
			m.set_shader_parameter("golge_ton", golge)
			m.set_shader_parameter("gunes_k", gunes)


## Sahnenin göğünden ortam: yordamsal gökte üst/ufuk rengi, yoksa düz ortam rengi. `yer`: yerden/sudan seken ışığın rengi.
static func ortam(e: Environment, yer := Color("8a8272"), golge := true) -> void:
	_cevre = weakref(e)
	_yer = yer
	_golge = golge
	tazele(e)


## Look (kalite, gece/gündüz) Environment'ı değiştirdikten sonra: yalnız kayıtlı sahne için
static func tazele(e: Environment) -> void:
	if e == null or _cevre == null or _cevre.get_ref() != e:
		return
	var g := e.ambient_light_color.srgb_to_linear()
	var u := g
	if e.sky != null and e.sky.sky_material is ProceduralSkyMaterial:
		var p := e.sky.sky_material as ProceduralSkyMaterial
		g = p.sky_top_color.srgb_to_linear()
		u = p.sky_horizon_color.srgb_to_linear()
	var y := _yer.srgb_to_linear()
	var k := e.ambient_light_energy
	_ort = {"gok": Vector3(g.r, g.g, g.b) * k, "ufuk": Vector3(u.r, u.g, u.b) * k, "zemin": Vector3(y.r, y.g, y.b) * k,
		"poz": e.tonemap_exposure, "golgeli": 1.0 if _golge else 0.0, "kat": 4.0 if e.glow_enabled else 1.0, "son": 1.0 if e.glow_enabled or e.adjustment_enabled else 0.0}
	var kalan: Array[WeakRef] = []
	for w in _hepsi:
		var m := w.get_ref() as ShaderMaterial
		if m != null:
			kalan.append(w)
			for a: String in _ort:
				m.set_shader_parameter(a, _ort[a])
	_hepsi = kalan
