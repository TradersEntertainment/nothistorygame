extends RefCounted
## Blender'da kodla modellenmiş mekân parçaları (kaynak betikler: mstrbought devir/blender, paketleme: paket.py).
## Bir parça = <ad>.glb (yalnız geometri; ışıyan yüzeylerin malzemesi içinde) + _renk / _orm / _kabart dokuları +
## _isik.exr (Cycles'ta pişmiş dolaylı ışık). Statik önbellek YOK: doku belleği mekânla birlikte boşalır.
const KOK := "res://assets/models/g/mekan_b1/"


static func doku(yer: String, ad: String, tur: String) -> Texture2D:
	var y := KOK + yer + "/" + ad + "_" + tur + (".jpg" if tur in ["renk", "orm", "kabart"] else (".png" if tur == "ao" else ".exr"))
	return load(y) as Texture2D if ResourceLoader.exists(y) else null


## Parçanın sahnesi (dokulu ağ + varsa ışıyan yüzeyler); dokulu ağın malzemesini çağıran verir
static func sahne(yer: String, ad: String, m: Material = null) -> Node3D:
	var y := KOK + yer + "/" + ad + ".glb"
	if not ResourceLoader.exists(y):
		push_error("mekân parçası yok: " + y)
		return null
	var n := (load(y) as PackedScene).instantiate() as Node3D
	if m != null:
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var s := mi.mesh.surface_get_material(0) as BaseMaterial3D
			if s == null or not s.emission_enabled:
				mi.material_override = m
	return n


## Tek ağlı parça
static func ag(yer: String, ad: String) -> Mesh:
	var n := sahne(yer, ad)
	if n == null:
		return null
	var r := (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	n.free()
	return r


static func malzeme(yer: String, ad: String, isik_guc := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.albedo_texture = doku(yer, ad, "renk")
	m.normal_enabled = true
	m.normal_texture = doku(yer, ad, "kabart")
	var o := doku(yer, ad, "orm")
	m.roughness = 1.0
	m.roughness_texture = o
	m.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	m.metallic = 1.0
	m.metallic_texture = o
	m.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	m.ao_enabled = true
	m.ao_texture = o
	m.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	m.ao_light_affect = 0.35
	if isik_guc > 0.0:
		var g := doku(yer, ad, "isik")
		if g != null:
			m.emission_enabled = true
			m.emission = Color.BLACK
			m.emission_texture = g
			m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
			m.emission_energy_multiplier = isik_guc
	return m


## Godot'nun Compatibility çizicisi gölgelendiricinin ALBEDO ve EMISSION çıktısını sRGB sayıp kendisi doğrusala çevirir. Pişmiş ışık
## zaten doğrusal olduğundan L^2,2 oluyordu (karanlık siyaha eziliyor, renk doyuyordu). dog(): sRGB → doğrusal (motorunkinin aynısı),
## cik(): onun tersi; EMISSION'a cik(ışık) yazılır. Başka çizicide ikisi de boş.
const KOD_RENK := """
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 dog(vec3 c) { return c * (c * (c * 0.305306011 + 0.682171111) + 0.012522878); }
vec3 cik(vec3 e) {
	e = max(e, vec3(0.0));
	vec3 s = 1.055 * pow(e, vec3(0.41666667));
	for (int i = 0; i < 3; i++) s -= (dog(s) - e) / (s * (s * 0.915918033 + 1.364342222) + 0.012522878);
	return s;
}
#else
vec3 dog(vec3 c) { return c; }
vec3 cik(vec3 e) { return e; }
#endif
"""
## İÇ MEKÂN: bütün ışık pişmiş (üç yönlü, RNM: kabartma pişmiş ışıkta da okunur); gerçek zamanlı lambalardan yalnız katman
## maskesi tutanlar eklenir (telefon ekranı, geçen far). Yansıma: odanın kendi panoraması, kutu düzeltmeli.
const KOD_IC := """shader_type spatial;
render_mode ambient_light_disabled, cull_back, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D kabart : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D is0 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D is1 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D is2 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D yayin : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D yansi : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float isik_guc = 1.0;
uniform float yayin_guc = 1.0;
uniform float yansi_guc = 1.0;
uniform vec3 dolgu = vec3(0.0);     // gözün karanlığa alışması: gölgede kalan yüz bütünüyle siyah olmasın (doğrusal)
uniform float diz = 3.0;             // ışık bunun üstünde yumuşak doyar (pencere çerçevesi patlamasın)
uniform vec3 lamba = vec3(0.0);      // gerçek zamanlı lambanın yeri (dünya) ve abajurun kestiği yükseliş (tanjant: tam ışık, hiç)
uniform vec2 sapka = vec2(1e4, 2e4);
uniform vec3 kutu_a;                 // odanın kutusu ve panoramanın çekildiği nokta (dünya)
uniform vec3 kutu_b;
uniform vec3 kutu_o;
varying vec3 dn;
//RENK
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 doy(vec3 c) {
	float l = max(max(c.r, c.g), c.b);
	float y = l < diz ? l : diz + diz * (1.0 - exp(-(l - diz) / diz));
	return c * (y / max(l, 1e-5));
}
void fragment() {
	vec3 o = texture(orm, UV).rgb;
	vec3 a0 = texture(renk, UV).rgb;
	vec3 a = dog(a0);
	vec3 nm = texture(kabart, UV).rgb;
	NORMAL_MAP = nm;
	vec3 t;
	t.xy = nm.xy * 2.0 - 1.0;
	t.z = sqrt(max(0.0, 1.0 - dot(t.xy, t.xy)));
	vec3 w = max(vec3(dot(t, vec3(0.81649658, 0.0, 0.57735027)), dot(t, vec3(-0.40824829, 0.70710678, 0.57735027)), dot(t, vec3(-0.40824829, -0.70710678, 0.57735027))), 0.0);
	w *= w;
	vec3 L = (texture(is0, UV).rgb * w.x + texture(is1, UV).rgb * w.y + texture(is2, UV).rgb * w.z) / max(w.x + w.y + w.z, 1e-4) * isik_guc;
	L = doy(L);
	vec3 n = normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL * t.z);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-v, nw);
	vec3 u = max((kutu_a - dn) / r, (kutu_b - dn) / r);
	vec3 h = dn + r * max(0.0, min(min(u.x, u.y), u.z)) - kutu_o;
	h = normalize(mix(r, h, 0.85));
	float kaba = clamp(o.g, 0.04, 1.0);
	vec3 F0 = mix(vec3(0.04), a, o.b);
	vec3 F = F0 + (max(vec3(1.0 - kaba), F0) - F0) * pow(1.0 - clamp(dot(nw, v), 0.0, 1.0), 5.0);
	vec3 s = textureLod(yansi, vec2(atan(h.x, -h.z) * 0.15915494 + 0.5, acos(clamp(h.y, -1.0, 1.0)) * 0.31830989), kaba * 7.0).rgb;
	ALBEDO = a0;
	ROUGHNESS = kaba;
	METALLIC = o.b;
	SPECULAR = 0.5;
	EMISSION = cik(a * (1.0 - o.b) * (L + dolgu * o.r) + s * F * o.r * yansi_guc * (1.0 - 0.5 * kaba) + texture(yayin, UV).rgb * yayin_guc);
	vec3 lf = dn - lamba;
	AO = mix(1.0, o.r, 0.7) * (1.0 - smoothstep(sapka.x, sapka.y, lf.y / max(length(lf.xz), 1e-3)));
	AO_LIGHT_AFFECT = 1.0;
}
"""
static var _ic: Shader


static func ic_malzeme(yer: String, ad: String, s := {}) -> ShaderMaterial:
	if _ic == null:
		_ic = Shader.new()
		_ic.code = KOD_IC.replace("//RENK", KOD_RENK)
	var m := ShaderMaterial.new()
	m.shader = _ic
	for t: String in ["renk", "orm", "kabart"]:
		m.set_shader_parameter(t, doku(yer, ad, t))
	for t: String in ["is0", "is1", "is2", "yayin"]:
		m.set_shader_parameter(t, doku(yer, ad, t))
	for k: String in s:
		m.set_shader_parameter(k, s[k])
	return m

## Ortak malzemeli büyük mekân: UV = kütüphane karesi (res://…/mekan_b1/kut/<malz>_*), UV2 = mekânın ışık atlası (<yer>/<grup>_is0..2, _ao)
const KOD_IC2 := """shader_type spatial;
render_mode ambient_light_disabled, cull_back, diffuse_lambert, specular_schlick_ggx;
uniform sampler2D renk : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kabart : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D is0 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D is1 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D is2 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform sampler2D ao : hint_default_white, filter_linear_mipmap, repeat_disable;
uniform sampler2D yansi : hint_default_black, filter_linear_mipmap, repeat_enable;
uniform float isik_guc = 1.0;
uniform float boyuna = 0.0;          // 1: uzun koridor; yansıma panoraması z boyunca bakılan noktayla gider
uniform float kir = 0.55;            // köşe ve dip kiri
uniform vec3 kir_renk : source_color = vec3(0.20, 0.15, 0.10);
uniform float yansi_guc = 1.0;
uniform vec3 dolgu = vec3(0.0);     // gözün karanlığa alışması: gölgede kalan yüz bütünüyle siyah olmasın (doğrusal)
uniform float diz = 3.0;             // ışık bunun üstünde yumuşak doyar (pencere çerçevesi patlamasın)
uniform vec3 kutu_a;                 // odanın kutusu ve panoramanın çekildiği nokta (dünya)
uniform vec3 kutu_b;
uniform vec3 kutu_o;
varying vec3 dn;
//RENK
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 doy(vec3 c) {
	float l = max(max(c.r, c.g), c.b);
	float y = l < diz ? l : diz + diz * (1.0 - exp(-(l - diz) / diz));
	return c * (y / max(l, 1e-5));
}
void fragment() {
	vec3 o = texture(orm, UV).rgb;
	vec3 a = texture(renk, UV).rgb;
	vec2 ko = texture(ao, UV2).rg;
	a *= mix(vec3(1.0), kir_renk + 0.35, kir * (1.0 - smoothstep(0.25, 0.95, ko.r)) * 0.8);
	a *= mix(1.0, 0.55, kir * (1.0 - smoothstep(0.15, 0.85, ko.g)));
	vec3 a0 = a;
	a = dog(a0);
	vec3 nm = texture(kabart, UV).rgb;
	NORMAL_MAP = nm;
	vec3 t;
	t.xy = nm.xy * 2.0 - 1.0;
	t.z = sqrt(max(0.0, 1.0 - dot(t.xy, t.xy)));
	vec3 w = max(vec3(dot(t, vec3(0.81649658, 0.0, 0.57735027)), dot(t, vec3(-0.40824829, 0.70710678, 0.57735027)), dot(t, vec3(-0.40824829, -0.70710678, 0.57735027))), 0.0);
	w *= w;
	vec3 L = (texture(is0, UV2).rgb * w.x + texture(is1, UV2).rgb * w.y + texture(is2, UV2).rgb * w.z) / max(w.x + w.y + w.z, 1e-4) * isik_guc;
	L = doy(L);
	vec3 n = normalize(TANGENT * t.x + BINORMAL * t.y + NORMAL * t.z);
	vec3 nw = normalize((INV_VIEW_MATRIX * vec4(n, 0.0)).xyz);
	vec3 v = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
	vec3 r = reflect(-v, nw);
	vec3 u = max((kutu_a - dn) / r, (kutu_b - dn) / r);
	vec3 o0 = vec3(kutu_o.xy, mix(kutu_o.z, dn.z, boyuna));
	vec3 h = dn + r * max(0.0, min(min(u.x, u.y), u.z)) - o0;
	h = normalize(mix(r, h, 0.85));
	float kaba = clamp(o.g, 0.04, 1.0);
	vec3 F0 = mix(vec3(0.04), a, o.b);
	vec3 F = F0 + (max(vec3(1.0 - kaba), F0) - F0) * pow(1.0 - clamp(dot(nw, v), 0.0, 1.0), 5.0);
	vec3 s = textureLod(yansi, vec2(atan(h.x, -h.z) * 0.15915494 + 0.5, acos(clamp(h.y, -1.0, 1.0)) * 0.31830989), kaba * 7.0).rgb;
	ALBEDO = a0;
	ROUGHNESS = kaba;
	METALLIC = o.b;
	SPECULAR = 0.5;
	EMISSION = cik(a * (1.0 - o.b) * (L + dolgu * o.r * ko.g) + s * F * o.r * mix(0.35, 1.0, ko.r) * yansi_guc * (1.0 - 0.5 * kaba));
	AO = o.r * ko.g;
	AO_LIGHT_AFFECT = 0.7;
}
"""
static var _ic2: Shader


static func ic2_malzeme(yer: String, grup: String, malz: String, s := {}) -> ShaderMaterial:
	if _ic2 == null:
		_ic2 = Shader.new()
		_ic2.code = KOD_IC2.replace("//RENK", KOD_RENK)
	var m := ShaderMaterial.new()
	m.shader = _ic2
	for t: String in ["renk", "orm", "kabart"]:
		m.set_shader_parameter(t, doku("kut", malz, t))
	for t: String in ["is0", "is1", "is2", "ao"]:
		m.set_shader_parameter(t, doku(yer, grup, t))
	for k: String in s:
		m.set_shader_parameter(k, s[k])
	return m
