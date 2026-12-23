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
uniform sampler2D ince_doku : hint_default_black, filter_linear_mipmap_anisotropic, repeat_enable;      // R tane, oyuk, keski izi · G,B eğim (tas_ince.py)
uniform float ince = 0.0;            // yakın taşın ince dokusu: iri doku yakında düz boya gibi kalıyordu (0: yok, öbür sahneler aynı)
uniform float tugla_kis = 0.0;       // doygun tuğla kırmızısını toprağa çeker (0: yok)
uniform float ince_boy = 0.9;        // dokunun bir karosu, m
uniform float harc = 0.0;            // tuğlanın yüzüne derzden bulaşmış harç, is, birkaç kırık tuğla (0: yok; ince_doku ister)
uniform float kemer = 0.0;           // 1: köşe rengi kopyanın rengi; COLOR.a tuğlanın solukluğu (0 taze, 1 solmuş toprak)
varying vec3 d_p;
varying vec3 d_n;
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
void vertex() {
	d_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	d_n = abs(mat3(MODEL_MATRIX) * NORMAL);
}
void fragment() {
	vec3 o = texture(orm, UV).rgb;
	vec3 a0 = texture(renk, UV).rgb * ton * mix(vec3(1.0), COLOR.rgb, kose);
	vec3 nm = texture(kabart, UV).rgb;
	vec3 d1 = vec3(0.0), d2 = vec3(0.0);
	if (ince > 0.0) {
		vec2 du = (d_n.y > max(d_n.x, d_n.z) ? d_p.xz : d_n.x > d_n.z ? d_p.zy + 0.37 : d_p.xy + 0.71) / ince_boy;
		d1 = texture(ince_doku, du).rgb - 0.5; d2 = texture(ince_doku, vec2(du.y - du.x, du.x + du.y) * 0.283 + 0.13).rgb - 0.5;      // ikinci, 2,5 kat iri ve dönük okuma: karo tekrarı kırılır
		float g = d1.r * 1.15 + d2.r * 0.95;
		a0 = clamp(a0 * (1.0 + ince * g * 1.5), vec3(0.0), vec3(1.0));
		nm.xy = clamp(nm.xy + ince * (d1.gb * 0.75 + d2.gb * 0.45), vec2(0.0), vec2(1.0));
	}
	if (tugla_kis > 0.0) {
		float tk = smoothstep(0.30, 0.62, (a0.r - max(a0.g, a0.b)) / max(a0.r, 0.05));
		float kz = tk * mix(tugla_kis, COLOR.a, kemer);
		a0 = mix(a0, vec3(dot(a0, vec3(0.42, 0.40, 0.18))) * vec3(1.42, 0.92, 0.72), kz);
		if (harc > 0.0) {
			vec2 q = vec2(d_n.x > d_n.z ? d_p.z + 0.37 : d_p.x, d_p.y);
			vec3 e1 = texture(ince_doku, q * vec2(0.55, 1.7) + 0.21).rgb - 0.5, e2 = texture(ince_doku, q * vec2(1.9, 3.1) + 0.67).rgb - 0.5;
			float b = smoothstep(-0.03, 0.11, e1.r * 1.1 + e2.r * 0.5 + d1.r * 0.35);
			a0 = mix(a0, a0 * vec3(0.66, 0.70, 0.76), tk * harc * smoothstep(0.02, 0.16, -e1.r - e2.g * 0.5));      // is ve kir
			a0 = mix(a0, vec3(0.63, 0.55, 0.45) * (1.0 + 1.3 * d1.r), tk * harc * (0.10 + 0.58 * b));
			// kırık: tuğlanın bir parçası düşmüş, yeri gölgede kalan harç
			vec2 hc = floor(q / vec2(0.62, 0.42)), hf = q - (hc + 0.5) * vec2(0.62, 0.42);
			float h1 = fract(sin(dot(hc, vec2(12.9898, 78.233))) * 43758.5453), h2 = fract(h1 * 57.31);
			vec2 kd = (hf - (vec2(h2, fract(h2 * 31.7)) - 0.5) * vec2(0.34, 0.20)) / vec2(0.105, 0.062);
			float ku = length(kd) + e2.r * 2.4 + d1.r * 1.2;
			float kr = (1.0 - smoothstep(0.80, 0.96, ku)) * step(h1, 0.62) * tk * harc;
			a0 = mix(a0, vec3(0.30, 0.24, 0.19) * (1.0 + 1.6 * d1.r) * mix(0.62, 1.25, smoothstep(0.5, -0.6, kd.y)), kr);
			nm = mix(nm, vec3(0.5 + 0.8 * d1.g, 0.5 + 0.8 * d1.b, nm.z), kr);
			o.g = mix(o.g, 0.95, kr);
		}
	}
	vec3 a = dog(a0);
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
static var _ekran: Array[WeakRef] = []      # yalnız poz ve kat alanlar (ekranı okuyan su, çarpan katman)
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


## Kendi ışığı olan ama ekranla çarpışan/ekranı okuyan malzeme: yalnız `poz` ve `kat` (glow açıkken karenin saklandığı ¼'ün tersi)
static func ekranla(m: ShaderMaterial) -> void:
	_ekran.append(weakref(m))
	for k: String in ["poz", "kat"]:
		if _ort.has(k):
			m.set_shader_parameter(k, _ort[k])


## Sahnenin göğünden ortam: yordamsal gökte üst/ufuk rengi, yoksa düz ortam rengi. `yer`: yerden/sudan seken ışığın rengi.
static func ortam(e: Environment, yer := Color("8a8272"), golge := true) -> void:
	_cevre = weakref(e)
	_yer = yer
	_golge = golge
	tazele(e)


## Göğü yordamsal olmayan sahne (18B, P8 göğü): üç ortam rengi elden verilir, doğrusal ışınım
static func elle(e: Environment, gok: Vector3, ufuk: Vector3, zemin: Vector3) -> void:
	_cevre = weakref(e)
	e.set_meta("dis_ortam", [gok, ufuk, zemin])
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
	if e.has_meta("dis_ortam"):
		var o: Array = e.get_meta("dis_ortam")
		_ort["gok"] = o[0]
		_ort["ufuk"] = o[1]
		_ort["zemin"] = o[2]
	var kalan: Array[WeakRef] = []
	for w in _hepsi:
		var m := w.get_ref() as ShaderMaterial
		if m != null:
			kalan.append(w)
			for a: String in _ort:
				m.set_shader_parameter(a, _ort[a])
	_hepsi = kalan
	kalan = []
	for w in _ekran:
		var m := w.get_ref() as ShaderMaterial
		if m != null:
			kalan.append(w)
			m.set_shader_parameter("poz", _ort["poz"])
			m.set_shader_parameter("kat", _ort["kat"])
	_ekran = kalan
