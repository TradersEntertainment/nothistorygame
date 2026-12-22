extends RefCounted
## Hikmet'in garajı: Blender'da kodla modellenmiş, ışığı pişmiş (docs/_ajan/blender/garaj/atolye.py). Eski ilkel görünüş gizlenir;
## çarpışma, etkileşim ve hareketli düğümler Garage'ındır.
## Işık üç katmanda pişti: taban (tezgâh lambası ve ufak lambalar, üç yönlü), floresan (titrer), makine (güçlendikçe parlar).
static var ACIK := OS.get_environment("CEVRE3D") == "1"
const MM := preload("res://scripts/level/mekan_model.gd")
const YOL := "garaj"
const KATMAN := 1 << 15                              # garajın duran ağları: gerçek zamanlı kişi lambaları bunlara değmez (ışıkları pişmiş)
const HALKA := 1 << 14                               # dönen halkalar: kişi lambaları bunlara da değmez
const TUP := Vector3(0, 2.96, 0.3)                   # floresanın gölge düşüren noktası
const CEKIRDEK := Vector3(0, 1.3, -1.6)
const GOLGE_MENZIL := 15.0
const GOLGE_PAY := 0.5                               # kişinin ve halkaların gölgesi floresanın yalnız bu payını keser (uzun tüpün gölgesi yumuşaktır)
const KISI_MAKINE := 5.0                             # makinenin kişiye vurduğu turkuaz (omuz, saç, yanak)
static var _sh: Shader


## MM.KOD_IC + pişmiş floresan/makine katmanları. Gölge lambası (lamba) enerji taşımaz: yalnız hareketlilerin gölgesini bildirir,
## ışığın kendisi pişmiş dokudan gelir (duran eşyanın yumuşak gölgesi orada).
static func _kod() -> Shader:
	if _sh != null:
		return _sh
	var k := MM.KOD_IC.replace("//RENK", MM.KOD_RENK).replace("//TOPLA", MM.KOD_TOPLA)
	k = _yerine(k, "varying float kes;", """varying float kes;
varying vec3 dg_l;
uniform sampler2D is3 : hint_default_black, filter_linear_mipmap, repeat_disable;
uniform vec3 fl_renk = vec3(1.0);
uniform vec3 mk_renk = vec3(1.0);
uniform float fl = 1.0;
uniform float mk = 1.0;
uniform float pay = 0.5;
uniform vec3 mk_yer = vec3(0.0);
// Kişinin yerdeki gölgesi (yalnız zemin): bacak ve gövde birer kapsül; makineden ve tezgâh lambasından düşen yumuşak gölge + pabuç teması
uniform int kap_n = 0;
uniform vec4 kap_a[6];
uniform vec4 kap_b[6];
uniform int ayk_n = 0;
uniform vec4 ayk_a[4];
uniform vec4 ayk_b[4];
uniform vec3 tz_yer = vec3(0.0);
float kap_golge(vec3 o, vec3 l, vec3 a, vec3 b, float r, float k) {
	vec3 d = normalize(l - o);
	vec3 ba = b - a;
	vec3 oa = o - a;
	float oad = dot(oa, d);
	float dba = dot(d, ba);
	float bb = dot(ba, ba);
	float ob = dot(oa, ba);
	vec2 th = vec2(-oad * bb + dba * ob, ob - oad * dba) / max(bb - dba * dba, 1e-4);
	th = vec2(max(th.x, 1e-3), clamp(th.y, 0.0, 1.0));
	float u = length(a + ba * th.y - o - d * th.x) - r;
	float s = clamp(k * u / th.x + 0.5, 0.0, 1.0);
	return s * s * (3.0 - 2.0 * s);
}
vec3 kisi_golge(vec3 p) {              // x: taban, y: makine, z: çevre
	vec3 g = vec3(1.0);
	for (int i = 0; i < kap_n; i++) {
		vec3 a = kap_a[i].xyz;
		vec3 b = kap_b[i].xyz;
		float r = kap_a[i].w;
		g.y = min(g.y, kap_golge(p, mk_yer, a, b, r, 4.5));
		g.x = min(g.x, kap_golge(p, tz_yer, a, b, r, 6.0));
		vec3 q = a - p + (b - a) * clamp(dot(p - a, b - a) / dot(b - a, b - a), 0.0, 1.0);
		float l = max(length(q), r);
		g.z *= 1.0 - 0.85 * clamp(q.y / l, 0.0, 1.0) * min(r * r / (l * l), 1.0);
	}
	for (int i = 0; i < ayk_n; i++) {
		vec2 a = ayk_a[i].xz;
		vec2 e = ayk_b[i].xz - a;
		vec2 q = p.xz - a;
		float u = length(q - e * clamp(dot(q, e) / max(dot(e, e), 1e-5), 0.0, 1.0));
		g.z *= max(0.06, 1.0 - ayk_a[i].w * (0.70 * (1.0 - smoothstep(0.040, 0.105, u)) + 0.30 * (1.0 - smoothstep(0.05, 0.36, u))));
	}
	return vec3(mix(0.34, 1.0, g.x) * g.z, mix(0.06, 1.0, g.y) * g.z, g.z * mix(0.80, 1.0, g.y));
}
float egim(vec3 n, vec3 g, vec3 d) { return clamp((max(dot(n, d), 0.0) + 0.3) / (max(dot(g, d), 0.0) + 0.3), 0.45, 1.6); }""")
	# Taban ışığı: is0 = ortalama renk (EXR), oran = üç RNM yönünün payı (JPG, 0…3): üç EXR'nin yarı boyu
	k = _yerine(k, "vec3 L = (texture(is0, UV).rgb * w.x + texture(is1, UV).rgb * w.y + texture(is2, UV).rgb * w.z) / max(w.x + w.y + w.z, 1e-4) * isik_guc;",
		"vec3 L = texture(is0, UV).rgb * (dot(texture(oran, UV).rgb, w) * 3.0 / max(w.x + w.y + w.z, 1e-4) * isik_guc);")
	k = _yerine(k, "uniform sampler2D is1 : hint_default_black, filter_linear_mipmap, repeat_disable;\nuniform sampler2D is2 : hint_default_black, filter_linear_mipmap, repeat_disable;",
		"uniform sampler2D oran : hint_default_white, filter_linear_mipmap, repeat_disable;")
	k = _yerine(k, "	L = doy(L);", """	vec3 kt = texture(is3, UV).rgb;
	if (kap_n + ayk_n > 0) {
		vec3 kg = kisi_golge(dn);
		L *= kg.x;
		kt *= kg.zzy;
		o.r *= kg.z;
	}
	vec3 nd = normalize((INV_VIEW_MATRIX * vec4(TANGENT * t.x + BINORMAL * t.y + NORMAL * t.z, 0.0)).xyz);
	vec3 gd = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	dg_l = fl_renk * (fl * kt.r * egim(nd, gd, normalize(lamba - dn)) * isik_guc);
	L += dg_l * (1.0 - pay) + (fl_renk * (fl * kt.g) + mk_renk * (mk * kt.b * egim(nd, gd, normalize(mk_yer - dn)))) * isik_guc;
	L = doy(L);
	dg_l *= pay;""")
	k = _yerine(k, "	vec3 g = LIGHT_COLOR", """	bool ana = dot(normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz), normalize(lamba - dn)) > 0.9999;
	float q = length(dn - lamba) / %.1f;
	q *= q; q *= q; q = max(1.0 - q, 0.0); q *= q;
	vec3 g = ana ? dg_l * (al_l + fr * dv * 0.6) * clamp(ATTENUATION / max(q, 1e-3), 0.0, 1.0) : LIGHT_COLOR""" % GOLGE_MENZIL)
	k = _yerine(k, "	bool ana = dot(normalize((INV_VIEW_MATRIX * vec4(LIGHT, 0.0)).xyz), normalize(lamba - dn)) > 0.9999;\n	SPECULAR_LIGHT", "	SPECULAR_LIGHT")
	k = _yerine(k, "(L + dolgu * o.r)", "(L + dolgu * mix(0.5, 1.0, o.r))")      # dar aralıkta (koli–ayna, raf altı) dolgu bütünüyle sönmesin
	_sh = Shader.new()
	_sh.code = k
	return _sh


static func _yerine(k: String, a: String, b: String) -> String:
	if k.find(a) < 0:
		push_error("garaj_model: MM.KOD_IC değişmiş, bulunamadı: " + a.left(60))
	return k.replace(a, b)


static func _malz(ad: String, sec: Dictionary) -> ShaderMaterial:
	var m := MM.ic_malzeme(YOL, ad, sec)
	m.shader = _kod()
	m.set_shader_parameter("is3", MM.doku(YOL, ad, "is3"))
	var oy := MM.KOK + YOL + "/" + ad + "_oran.jpg"
	if ResourceLoader.exists(oy):
		m.set_shader_parameter("oran", load(oy))
	if ad in ["afis", "levha"] and TranslationServer.get_locale().begins_with("en"):
		var en := MM.doku(YOL, ad + "_en", "renk")
		if en != null:
			m.set_shader_parameter("renk", en)
	return m


static func _ekle(ust: Node3D, ad: String, m: Material, katman := KATMAN) -> MeshInstance3D:
	var ag := MM.ag(YOL, ad)
	if ag == null or not is_instance_valid(ust):
		return null
	var mi := MeshInstance3D.new()
	mi.name = "M_" + ad
	mi.mesh = ag
	mi.material_override = m
	mi.layers = katman
	mi.set_meta("model", true)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(mi)
	return mi


static func _gizle(n: Node, kalan: Array) -> void:
	for c in n.get_children():
		if c in kalan:
			continue
		if c is MeshInstance3D or c is Sprite3D:
			(c as GeometryInstance3D).visible = false
		_gizle(c, kalan)


## Kişilere vuran lamba (odanın payı pişmiş)
static func _kisi(ust: Node3D, ad: String, yer: Vector3, renk: Color, guc: float, menzil: float, sonum := 1.0, parilti := 0.5) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = ad
	l.position = yer
	l.light_color = renk
	l.light_energy = guc
	l.omni_range = menzil
	l.omni_attenuation = sonum
	l.light_specular = parilti
	l.light_cull_mask = 0xFFFFFFFF ^ (KATMAN | HALKA | Mirror.HIDE_LAYER)
	ust.add_child(l)
	return l


static func giydir(g: Garage) -> void:
	preload("res://scripts/npc/kisi_isik.gd").mekan(g, 0.74)
	var kalan: Array = [g.fluoro_tube, g.frame_inner, g._core, g._beacon_ball] + g._needles
	for n in g.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.material_override is ShaderMaterial or mi.has_meta("kalsin"):
			kalan.append(mi)
	_gizle(g, kalan)
	# Baskıya geçen yazılar (patent, takvim, gerilim levhası, pano notları): dokuda; tabela ve panel ekranı kalır
	for l: Label3D in g.find_children("*", "Label3D", true, false):
		var y := g.to_local(l.global_position) if l.is_inside_tree() else l.position
		if y.x < -3.9 or y.distance_to(Vector3(2.46, 2.07, -2.975)) < 0.05 or y.distance_to(Vector3(1.38, 1.62, -1.74)) < 0.05:
			l.visible = false
	var o := g.global_position
	var isg := float(OS.get_environment("GI")) if OS.has_environment("GI") else 1.0
	var yn := MM.KOK + YOL + "/yansima.exr"
	var sec := {"isik_guc": isg, "yayin_guc": 1.0, "yansi": load(yn) if ResourceLoader.exists(yn) else null, "yansi_guc": isg, "diz": 1.6,
		"dolgu": Vector3(0.010, 0.013, 0.016) if not OS.has_environment("DOLGU") else Vector3.ONE * float(OS.get_environment("DOLGU")), "kutu_a": o + Vector3(-4, 0, -3), "kutu_b": o + Vector3(4, 3.2, 3), "kutu_o": o + Vector3(0, 1.5, 0.6),
		"lamba": o + TUP, "mk_yer": o + CEKIRDEK, "pay": GOLGE_PAY,
		"fl_renk": _dogru("dce8f0"), "mk_renk": _dogru("62e8d2")}
	var mal: Array[ShaderMaterial] = []
	var koy := func(ust: Node3D, ad: String, katman := KATMAN) -> MeshInstance3D:
		var m := _malz(ad, sec)
		mal.append(m)
		return _ekle(ust, ad, m, katman)
	for ad: String in ["zemin", "duvar", "tavan", "duvar_on", "esya_sol", "esya_sag", "afis"]:
		koy.call(g, ad)
	var zz := mal[0]
	zz.set_shader_parameter("tz_yer", o + Vector3(-3.20, 1.93, -0.36))
	for m: ShaderMaterial in [mal[2]]:                 # tavan: turkuaz sekmesi kısılır (oda tek renge boğulmasın)
		m.set_shader_parameter("mk_renk", _dogru("62e8d2").lerp(Vector3.ONE * 0.45, 0.35) * 0.62)
	for ad: String in ["duvar_sag", "ayna"]:      # aynanın arkası: yansımada görünmez
		koy.call(g, ad, Mirror.HIDE_LAYER)
	# Makine ve panel kendi düğümlerinde: hikâyede gidince parçaları da gider
	var zm := g.get_node_or_null("Zamanator") as Node3D
	if zm:
		var mk: MeshInstance3D = koy.call(zm, "makine")
		if mk:
			mk.position = -zm.position
			(mk.material_override as ShaderMaterial).set_shader_parameter("yayin_guc", 0.5)      # ışık oluğu ve tüpler: düz beyaz değil, nane
		koy.call(zm, "levha")
	if g.panel_node:
		var pn: MeshInstance3D = koy.call(g.panel_node, "panel")
		if pn:
			pn.transform = g.panel_node.transform.affine_inverse()
		if g.panel_screen:      # yazı camın üstünde ve ortada
			g.panel_screen.position = Vector3(0, 1.247, -0.1105)
			g.panel_screen.pixel_size *= 1.25
	if g._core:
		var cs := Shader.new()
		cs.code = KOD_CEKIRDEK
		var cm := ShaderMaterial.new()
		cm.shader = cs
		g._core.material_override = cm
	# Boş çerçevenin içi: aynı düğüm (gizli sonda yerine düğün fotoğrafı gelir)
	g.frame_inner.mesh = MM.ag(YOL, "ic")
	var im := _malz("ic", sec)
	mal.append(im)
	g.frame_inner.material_override = im
	g.frame_inner.layers = KATMAN
	g.frame_inner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Kepenk: Kanat0…6 (açıkken üçü lentonun altında), alt çıta en alttaki dilimle gider
	var kt := MM.sahne(YOL, "kanat")
	var km := _malz("kepenk", sec)
	mal.append(km)
	if kt:
		for i in (3 if g.outside else 7):
			var d := kt.find_child("Kanat%d" % i, true, false) as MeshInstance3D
			if d == null:
				continue
			var kn := MeshInstance3D.new()
			kn.name = "Kanat%d" % i
			kn.mesh = d.mesh
			kn.material_override = km
			kn.layers = KATMAN
			kn.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			kn.position = Vector3(0, (1.875 if g.outside else 0.25) + i * 0.345, Garage.D / 2 - 0.02)
			g.add_child(kn)
		kt.free()
	var ac: MeshInstance3D = koy.call(g, "altcita")
	if ac and g.outside:
		ac.position.y = 1.625
	# Dönenler (halkalar, kol): gerçek zamanlı ışık + ortam yansıması; gölgeleri duvara ve yere düşer
	for i in 3:
		var h := _ekle(g.rings[i], "halka%d" % i, MM.malzeme(YOL, "halka%d" % i), HALKA)
		if h:
			h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_isit(h, "halka%d" % i)
	var kl := _ekle(g.lever, "kol", MM.malzeme(YOL, "kol"), 1)
	if kl:
		kl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	for a: Mirror in g.find_children("*", "Mirror", true, false):
		a.eskit()
	_lambalar(g, zm, mal)
	_toz(g)
	_havada(g)
	for l in g.find_children("*", "WorldEnvironment", true, false):
		var e := (l as WorldEnvironment).environment
		e.ambient_light_energy = float(OS.get_environment("ORTAM")) if OS.has_environment("ORTAM") else 0.34
		e.ambient_light_color = Color("8d9496")
		if sec["yansi"] != null:
			var ps := PanoramaSkyMaterial.new()
			ps.panorama = sec["yansi"]
			var sk := Sky.new()
			sk.sky_material = ps
			sk.radiance_size = Sky.RADIANCE_SIZE_256
			e.sky = sk
			e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY


static func _dogru(h: String) -> Vector3:
	var c := Color(h).srgb_to_linear()
	return Vector3(c.r, c.g, c.b)


## Halkanın ışıyan şeridi (pişmiş ışıma dokusu)
static func _isit(h: MeshInstance3D, ad: String) -> void:
	var y := MM.doku(YOL, ad, "yayin")
	var m := h.material_override as StandardMaterial3D
	if y == null or m == null:
		return
	m.emission_enabled = true
	m.emission = Color.BLACK
	m.emission_texture = y
	m.emission_operator = BaseMaterial3D.EMISSION_OP_ADD
	m.emission_energy_multiplier = 1.0


static func _lambalar(g: Garage, zm: Node3D, mal: Array[ShaderMaterial]) -> void:
	# Garage'ın kendi lambaları yalnız kişilere (ve dönen halkalara) vurur: odanın payı pişmiş
	var maske := 0xFFFFFFFF ^ (KATMAN | Mirror.HIDE_LAYER)
	for l: Light3D in [g.fluoro_light, g.machine_light]:
		l.light_cull_mask = maske
		l.shadow_enabled = false
	g.fluoro_light.light_color = Color("cfdde6") * 0.72      # kişide önden gelen düz beyaz azalır; renk iki yandan gelir
	for l in g.find_children("*", "SpotLight3D", false, false):
		(l as SpotLight3D).light_cull_mask = maske
		(l as SpotLight3D).position = Vector3(-3.20, 1.97, -0.36)
	# Gölge lambası: enerjisi yok sayılır (gölgelendirici yalnız gölgesini okur); duran ağlar gölge haritasına girmez
	var s := OmniLight3D.new()
	s.name = "GolgeLambasi"
	s.position = TUP
	s.light_energy = 1.0
	s.omni_range = GOLGE_MENZIL
	s.omni_attenuation = 0.0
	s.light_cull_mask = KATMAN | Mirror.HIDE_LAYER
	s.shadow_enabled = true
	s.omni_shadow_mode = OmniLight3D.SHADOW_CUBE
	s.shadow_blur = 2.6
	s.shadow_bias = 0.06
	g.add_child(s)
	g.get_viewport().positional_shadow_atlas_quad_0 = Viewport.SHADOW_ATLAS_QUADRANT_SUBDIV_1
	# Makinenin turkuazı arkadan omuza ve saça, tezgâhın sıcağı yandan yüze vurur
	var t := _kisi(g, "TezgahKisi", Vector3(-2.6, 1.7, 0.0), Color("ffa850"), 2.6, 5.0, 1.0, 0.35)
	var k := _kisi(g, "MakineKisi", Vector3(0.75, 1.85, -0.75), Color("4fe6cc"), KISI_MAKINE, 4.6, 0.9, 0.25)      # parıltı kısık: hırka deri gibi parlıyordu
	var e := Esle.new()
	e.name = "IsikEsle"
	e.g = g
	e.mal = mal
	e.kisi = k
	e.zm = zm
	e.zemin = mal[0]
	g.add_child(e)
	t.set_meta("kisi", true)


## Pişmiş katmanların gücü gerçek lambaları izler: floresanın titremesi, makinenin ısınması, makinenin yokluğu
class Esle extends Node:
	var g: Garage
	var mal: Array[ShaderMaterial] = []
	var kisi: OmniLight3D
	var zm: Node3D
	var zemin: ShaderMaterial
	var _fl := -1.0
	var _mk := -1.0
	var _isk: Array[Skeleton3D] = []      # yerde gölgesi olan kişiler (en çok iki)
	var _say := 0.0
	var _esya := false
	const ESYA := {"cube": 0.62, "tape": 0.66, "thermos": 0.80, "cologne": 0.85}      # yalnız görünüş: rafta gerçek boya yakın (etkileşim kutusu aynı)

	func _process(d: float) -> void:
		if not _esya and not g.items.is_empty():
			_esya = true
			for id: String in ESYA:
				if g.items.has(id):
					for c in (g.items[id]["node"] as Node3D).get_children():
						if c is Node3D and not c is CollisionObject3D:
							(c as Node3D).position *= ESYA[id]
							(c as Node3D).scale *= ESYA[id]
		_say -= d
		if _say <= 0.0:
			_say = 0.5
			_isk.clear()
			for gr: String in ["persons_hikmet", "persons"]:
				for n in get_tree().get_nodes_in_group(gr):
					if n is Node3D and _isk.size() < 2 and (n as Node3D).is_visible_in_tree() and g.to_local((n as Node3D).global_position).abs() < Vector3(4.2, 1.0, 3.2):
						for sk in n.find_children("*", "Skeleton3D", true, false):
							if (sk as Skeleton3D).find_bone("L_Foot") >= 0 and not sk in _isk:
								_isk.append(sk)
								break
		_golge()
		var fl := clampf(g.fluoro_light.light_energy / 1.3, 0.0, 2.0) if g.fluoro_light.is_visible_in_tree() else 0.0
		fl = lerpf(0.16, 1.0, clampf((fl - 0.27) / 0.73, 0.0, 1.0)) if fl > 0.0 else 0.0
		var var_mi := g.machine_light != null and (zm == null or zm.is_visible_in_tree())
		var mk := (1.0 + (g.machine_light.light_energy / 0.7 - 1.0) * 0.32) if var_mi else 0.0
		if not is_equal_approx(fl, _fl):
			_fl = fl
			for m in mal:
				m.set_shader_parameter("fl", fl)
		if not is_equal_approx(mk, _mk):
			_mk = mk
			for m in mal:
				m.set_shader_parameter("mk", mk)
			if kisi:
				kisi.light_energy = KISI_MAKINE * minf(mk, 2.0)
				kisi.visible = var_mi


	## Bacak ve gövde kapsülleri, pabuçlar → zemin gölgelendiricisi
	func _golge() -> void:
		var ka := PackedVector4Array()
		var kb := PackedVector4Array()
		var aa := PackedVector4Array()
		var ab := PackedVector4Array()
		var y0 := g.global_position.y
		for sk in _isk:
			if not is_instance_valid(sk) or not sk.is_visible_in_tree():
				continue
			var yer := func(ad: String) -> Vector3:
				var i := sk.find_bone(ad)
				return sk.global_transform * sk.get_bone_global_pose(i).origin if i >= 0 else Vector3.INF
			var bas: Vector3 = yer.call("Head")
			for y: String in ["L_", "R_"]:
				var f: Vector3 = yer.call(y + "Foot")
				var t: Vector3 = yer.call(y + "Thigh")
				var u: Vector3 = yer.call(y + "ToeBase")
				if f == Vector3.INF or t == Vector3.INF:
					continue
				if u == Vector3.INF:
					u = f + sk.global_transform.basis.z.normalized() * 0.13
				ka.append(Vector4(f.x, f.y, f.z, 0.065))
				kb.append(Vector4(t.x, t.y, t.z, 0.0))
				var il := Vector3(u.x - f.x, 0, u.z - f.z).normalized()
				var bs := 1.0 - smoothstep(0.10, 0.28, f.y - y0)      # kalkan ayağın teması söner
				var w := f - il * 0.035
				var q := f + il * 0.175
				aa.append(Vector4(w.x, y0, w.z, bs))
				ab.append(Vector4(q.x, y0, q.z, 0.0))
			var p: Vector3 = yer.call("Pelvis")
			if p == Vector3.INF:
				p = yer.call("Hip")
			if p != Vector3.INF and bas != Vector3.INF:
				ka.append(Vector4(p.x, p.y, p.z, 0.17))
				kb.append(Vector4(bas.x, bas.y, bas.z, 0.0))
		var n := ka.size()
		var m := aa.size()
		ka.resize(6)
		kb.resize(6)
		aa.resize(4)
		ab.resize(4)
		zemin.set_shader_parameter("kap_n", n)
		zemin.set_shader_parameter("ayk_n", m)
		if n + m > 0:
			zemin.set_shader_parameter("kap_a", ka)
			zemin.set_shader_parameter("kap_b", kb)
			zemin.set_shader_parameter("ayk_a", aa)
			zemin.set_shader_parameter("ayk_b", ab)


## Makinenin çekirdeği: düz beyaz top yerine kaynayan nane ışığı (ortası ak, kenarı renkli)
const KOD_CEKIRDEK := """shader_type spatial;
render_mode unshaded, shadows_disabled;
varying vec3 yer;
void vertex() { yer = normalize(VERTEX); }
void fragment() {
	vec3 p = yer * 3.2;
	float n = 0.0;
	float g = 0.55;
	for (int i = 0; i < 4; i++) {
		p += sin(p.yzx * 1.7 + TIME * (0.9 + 0.3 * float(i))) * 0.55;
		n += g * sin(p.x + p.y * 0.7 - p.z);
		p *= 1.7;
		g *= 0.6;
	}
	float f = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
	float a = smoothstep(0.30, 1.05, f + 0.24 * n);
	float s = smoothstep(0.55, 0.95, abs(n)) * 0.5;
	ALBEDO = mix(vec3(0.05, 0.62, 0.52), vec3(0.92, 1.0, 0.96), clamp(a + s * f, 0.0, 1.0)) * (0.9 + 0.7 * a);
}"""


## Toz zerresi yakında altıgen parça gibi görünüyordu: yumuşak nokta, kameranın dibinde söner
static func _toz(g: Garage) -> void:
	for p: CPUParticles3D in g.find_children("*", "CPUParticles3D", true, false):
		if p.amount != 140:
			continue
		var q := QuadMesh.new()
		q.size = Vector2(0.008, 0.008)
		var tm := Vfx._soft_mat(Color(1.0, 0.95, 0.85, 0.30))
		tm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		tm.distance_fade_min_distance = 0.9
		tm.distance_fade_max_distance = 1.9
		q.material = tm
		p.mesh = q
		p.amount = 70


const KOD_HAVA := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 renk : source_color = vec3(1.0, 0.75, 0.45);
uniform float guc = 0.1;
uniform float koni = 0.0;      // 1: lamba konisi (UV.y: 0 tepe, 1 dip), 0: yuvarlak pus
varying vec3 yn;
void vertex() { yn = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float a;
	if (koni > 0.5) {
		float k = abs(dot(normalize(NORMAL), normalize(VIEW)));
		a = pow(k, 1.6) * pow(1.0 - UV.y, 1.5) * smoothstep(0.0, 0.05, UV.y);
	} else {
		vec2 u = UV * 2.0 - 1.0;
		a = pow(max(1.0 - dot(u, u), 0.0), 2.0);
	}
	a *= smoothstep(0.3, 1.2, length(yn));
	ALBEDO = renk;
	ALPHA = a * guc;
}"""


## Havadaki ışık: tezgâh lambasının altında ince tozlu koni, halkaların arkasında turkuaz pus (siluet duvardan ayrılır)
static func _havada(g: Garage) -> void:
	var sh := Shader.new()
	sh.code = KOD_HAVA
	var k := CylinderMesh.new()
	k.top_radius = 0.17
	k.bottom_radius = 0.74
	k.height = 1.02
	k.radial_segments = 40
	k.rings = 1
	k.cap_top = false
	k.cap_bottom = false
	var c := _hava(g, sh, k, Vector3(-3.20, 1.965 - 0.51, -0.36), Color("ffc27a"), 0.075, 1.0)
	c.name = "LambaKonisi"
	var zm := g.get_node_or_null("Zamanator") as Node3D
	if zm:
		var q := QuadMesh.new()
		q.size = Vector2(3.4, 3.0)
		_hava(zm, sh, q, Vector3(0, 1.35, -0.75), Color("4fd8c4"), 0.085, 0.0).name = "MakinePusu"


static func _hava(ust: Node3D, sh: Shader, ag: Mesh, yer: Vector3, renk: Color, guc: float, koni: float) -> MeshInstance3D:
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("renk", renk)
	m.set_shader_parameter("guc", guc)
	m.set_shader_parameter("koni", koni)
	var mi := MeshInstance3D.new()
	mi.mesh = ag
	mi.material_override = m
	mi.position = yer
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ust.add_child(mi)
	return mi
