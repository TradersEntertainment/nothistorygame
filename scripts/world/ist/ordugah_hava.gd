extends RefCounted
## class_name YOK (preload ile). F1: 1453 ordugâhının havası ve bitki örtüsü. Yalnız GÖRÜNÜŞ; çarpışmalar eski düğümlerde kalır.
##   giydir(gun_sahnesi, gece)   bulutlu gök perdesi · servi, çınar, fıstık çamı · ocak dumanları · ince kuru ot
## Kaynak: Haliç ekibinin göğü, ağaçları, alevi ve dumanı (assets/models/g/halic); burada ikinci kez yapılmadı.
## Gök: bölümler ProceduralSkyMaterial'ın renklerini okuduğu için env.sky'a dokunulmaz; aynı gölgelendirici uzak düzleme çizilen perdedir
## (batarya_kit.gd'deki yöntem). Ortam ışığı renkten geldiği için ışık hesabı değişmez.
const KIT := preload("res://scripts/world/ist/ordugah_yakin_kit.gd")
const KADEME := preload("res://scripts/world/ist/ordugah_kademe.gd")
const H := "res://assets/models/g/halic/"
static var _gok_kod: Shader
static var _mal := {}
static var _ag := {}


static func var_mi() -> bool:
	return OS.get_environment("ORDUGAH0") != "1" and ResourceLoader.exists(H + "gok/ist_gok.gd") and ResourceLoader.exists(H + "bitki/servi.glb")


static func giydir(kok: Node3D, gunes: DirectionalLight3D, gece := false) -> void:
	if not var_mi() or kok.has_node("Hava"):
		return
	var h := Node3D.new()
	h.name = "Hava"
	kok.add_child(h)
	gok(h, "gece" if gece else "gunduz", gunes)
	agaclar(kok, h)
	dumanlar(kok, h, gece)
	otlar(kok, h)
	yer_ortusu(kok)
	kalabalik(kok)


## Zeminin kendi örtüsü (zemin.gd): turuncu dal yığını ve kütük kalkar; bembeyaz parlayan çakıl toprağın rengine iner; döküm yerinin
## ortasına otsuz, taşsız çiğnenmiş toprak kalır
static func yer_ortusu(kok: Node3D) -> void:
	var bos: Rect2 = kok.get("bos_alan") if kok.get("bos_alan") is Rect2 else Rect2()
	for o in kok.find_children("ZeminOrtu", "", true, false):
		if not o.get("ayar") is Dictionary:
			continue
		var ay: Dictionary = o.get("ayar")
		ay["dal"] = 0.0
		ay["tas"] = 0.8
		if bos.has_area():
			var ic := bos.grow(-2.0)
			ay["tut"] = func(x: float, z: float) -> bool: return not ic.has_point(Vector2(x, z))
		var tas := o.get_node_or_null("Ortu_tas") as MultiMeshInstance3D
		if tas:
			if not _mal.has("cakil"):
				var m := StandardMaterial3D.new()
				m.vertex_color_use_as_albedo = true
				m.vertex_color_is_srgb = true
				m.albedo_color = Color(0.70, 0.64, 0.56)
				m.roughness = 1.0
				m.metallic_specular = 0.1
				_mal["cakil"] = m
			tas.material_override = _mal["cakil"]


## Gece kurulurken: gök ve duman gece hâline geçer
static func geceye(kok: Node3D, gunes: DirectionalLight3D) -> void:
	var h := kok.get_node_or_null("Hava") as Node3D
	if h == null:
		return
	var g := h.get_node_or_null("Gok")
	if g:
		g.name = "GokEski"
		g.queue_free()
	gok(h, "gece", gunes)
	if _mal.has("duman"):
		(_mal["duman"] as ShaderMaterial).set_shader_parameter("gece", 1.0)
	_bitki_isik("gece", 0.92)


# ================================================================ gök
static func gok(h: Node3D, kip: String, gunes: DirectionalLight3D) -> void:
	var q := QuadMesh.new()
	q.size = Vector2(2, 2)
	var n := MeshInstance3D.new()
	n.name = "Gok"
	n.mesh = q
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	n.set_meta("no_outline", true)
	n.set_meta("no_walk", true)
	var kay: ShaderMaterial = (load(H + "gok/ist_gok.gd") as GDScript).kur(Environment.new(), kip, null)
	if _gok_kod == null:
		_gok_kod = Shader.new()
		_gok_kod.code = kay.shader.code.replace("shader_type sky;", "shader_type spatial;") \
			.replace("render_mode disable_fog;", "render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;\nglobal uniform vec4 is_t0;\nuniform vec3 gunes_yon = vec3(0.3, 0.7, -0.5);\nuniform float pay = 1.0;\nvarying vec3 bak;") \
			.replace("void sky() {", "void vertex() {\n	vec4 q = INV_PROJECTION_MATRIX * vec4(VERTEX.xy, 0.5, 1.0);\n	bak = mat3(INV_VIEW_MATRIX) * (q.xyz / q.w);\n	POSITION = vec4(VERTEX.xy, CLIP_SPACE_FAR, 1.0);\n}\nvoid fragment() {") \
			.replace("vec3 d = EYEDIR;", "vec3 d = normalize(bak);") \
			.replace("LIGHT0_ENABLED ? LIGHT0_DIRECTION : normalize(vec3(0.3, 0.7, -0.5))", "gunes_yon") \
			.replace("AT_CUBEMAP_PASS", "false") \
			.replace("COLOR = cik(hava)", "ALPHA = pay;\n	ALBEDO = cik(hava * is_t0.x)")
	var m := ShaderMaterial.new()
	m.shader = _gok_kod
	for u: Dictionary in kay.shader.get_shader_uniform_list():
		var v: Variant = kay.get_shader_parameter(u["name"])
		if v != null:
			m.set_shader_parameter(u["name"], v)
	m.render_priority = -100
	m.set_shader_parameter("gunes_yon", gunes.global_basis.z if gunes != null and gunes.is_inside_tree() else Vector3(0.37, 0.67, -0.64))
	if kip == "gunduz":          # kuzeye (otağa) bakışta kümeler tepelerin üstünde dursun; tepe mavisi doygun
		m.set_shader_parameter("yon_kayma", 0.80)
		m.set_shader_parameter("sirus", 0.34)
		for a: String in ["tepe", "orta"]:
			m.set_shader_parameter(a, (kay.get_shader_parameter(a) as Vector3) * Vector3(0.80, 0.95, 1.10))
	n.material_override = m
	h.add_child(n)


# ================================================================ ağaçlar
static func _bitki_isik(kip: String, poz: float) -> void:
	var g: Dictionary = (load(H + "gok/ist_gok.gd") as GDScript).satir(kip).duplicate()
	g["poz"] = poz
	(load(H + "bitki/bitki3d.gd") as GDScript).isik(g)


## Eski çoklu ağlar gizlenir (çarpışma kutuları durur), aynı noktalara Haliç'in ağaçları dikilir. Yakın halka 1., ötesi 2. kademe
static func agaclar(kok: Node3D, h: Node3D) -> void:
	var B := load(H + "bitki/bitki3d.gd") as GDScript
	_bitki_isik("gunduz", 0.88)
	var servi := Scenery.cypress_mesh()
	var cinar := Scenery.plane_tree_mesh()
	var ser := {}
	for n in kok.find_children("*", "MultiMeshInstance3D", true, false):
		var mi := n as MultiMeshInstance3D
		if mi.multimesh == null or not mi.has_meta("xforms") or (mi.multimesh.mesh != servi and mi.multimesh.mesh != cinar):
			continue
		var tur := 0 if mi.multimesh.mesh == servi else 1
		var ab := mi.multimesh.mesh.get_aabb()
		var tb := kok.global_transform.affine_inverse() * mi.global_transform
		var i := 0
		for x: Transform3D in mi.get_meta("xforms"):
			var w := tb * x
			i += 1
			var uz := Vector2(w.origin.x, w.origin.z + 24.0).length()
			var ad: String = "servi" if tur == 0 else ["fistik_cami", "cinar", "zeytin", "fistik_cami"][i % 4]
			var ces := i % 2
			var boy: float = ab.end.y * w.basis.y.length() * {"servi": 1.0, "fistik_cami": 1.25, "cinar": 1.35, "zeytin": 0.95}[ad]
			var a: String = "%s|%d|%d" % [ad, 1 if uz < 78.0 else 2, ces]
			if not ser.has(a):
				ser[a] = []
			var ag: Mesh = B.agac(ad, 1, ces)
			var o := boy / maxf(ag.get_aabb().end.y, 0.1)
			ser[a].append(Transform3D(Basis(Vector3.UP, fposmod(i * 2.39996, TAU)).scaled(Vector3.ONE * o), w.origin))
		mi.multimesh.visible_instance_count = 0
		mi.layers = 0      # görünür örneği 0 olan çoklu ağı motor yine de bir kez çiziyor
	for a: String in ser:
		var p := a.split("|")
		_coklu(h, B.agac(p[0], int(p[1]), int(p[2])), ser[a], null, "Agac_" + a.replace("|", "_"), true)


## Örnek özel verisi + beyaz renk birlikte açık olmalı (bitki3d.gd: yalnız özel veri açılırsa Compatibility COLOR'ı 0 ile çarpar)
static func _coklu(h: Node3D, ag: Mesh, xf: Array, mal: Material, ad: String, ton := false) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = ton
	mm.use_custom_data = ton
	mm.mesh = ag
	mm.instance_count = xf.size()
	for i in xf.size():
		mm.set_instance_transform(i, xf[i])
		if ton:
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, Color(0.05 + 0.95 * fposmod(i * 0.61803, 1.0), 0, 0, 0))
	var mi := MultiMeshInstance3D.new()
	mi.name = ad
	mi.multimesh = mm
	if mal != null:
		mi.material_override = mal
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_outline", true)
	mi.set_meta("soft", true)
	mi.set_meta("no_walk", true)
	mi.set_meta("olc_xf", xf)
	h.add_child(mi)
	return mi


# ================================================================ duman ve alev
static func duman_ag() -> ArrayMesh:
	if not _ag.has("duman"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := 14
		for k in 3:
			for i in n + 1:
				for s in 2:
					st.set_uv(Vector2(s, float(i) / n))
					st.set_color(Color(0.1 + 0.15 * k, 0, 0))
					st.add_vertex(Vector3(s - 0.5, 4.2 * i / n, 0.02 * k))
		for k in 3:
			for i in n:
				var a := (k * (n + 1) + i) * 2
				for q: int in [a, a + 1, a + 2, a + 1, a + 3, a + 2]:
					st.add_index(q)
		var m := st.commit()
		m.custom_aabb = AABB(Vector3(-7, 0, -7), Vector3(14, 14, 14))
		_ag["duman"] = m
	return _ag["duman"]


static func duman_mal() -> ShaderMaterial:
	if not _mal.has("duman"):
		var m := ShaderMaterial.new()
		m.shader = load(H + "ordu/ist_duman.gdshader")
		m.set_shader_parameter("hava", Vector3(1.02, 1.0, 0.98))
		m.set_shader_parameter("guc", 1.25)
		_mal["duman"] = m
	return _mal["duman"]


## Ordugâhın bütün ocak dumanları tek çoklu çizim (eskiden her biri düz dairelerden bir parçacık kümesiydi)
static func dumanlar(kok: Node3D, h: Node3D, gece: bool) -> void:
	var xf: Array = []
	var ters := kok.global_transform.affine_inverse()
	for n in kok.get_tree().get_nodes_in_group("scenery_smoke"):
		var p := n as CPUParticles3D
		if p == null or not kok.is_ancestor_of(p):
			continue
		xf.append(Transform3D(Basis(), ters * p.global_position - Vector3(0, 1.2, 0)))
		p.emitting = false
		p.visible = false
	if xf.is_empty():
		return
	duman_mal().set_shader_parameter("gece", 1.0 if gece else 0.0)
	_coklu(h, duman_ag(), xf, duman_mal(), "Dumanlar")


## Tek ocağın dumanı (kazan, kamp ateşi). p: ateşin dibi
static func duman(h: Node3D, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "OcakDumani"
	mi.mesh = duman_ag()
	mi.material_override = duman_mal()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	h.add_child(mi)
	mi.position = p
	return mi


static func alev_ag() -> ArrayMesh:
	if not _ag.has("alev"):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 5:
			for q: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(1, 1), Vector2(-1, 1)]:
				st.set_uv(Vector2(q.x * 0.5 + 0.5, q.y if i < 4 else q.y))
				st.set_color(Color(i * 0.27, 0, 0) if i < 4 else Color(0, 1, 0))
				st.add_vertex(Vector3(q.x * 0.4, q.y, 0))
		for i in 5:
			for q: int in [0, 1, 2, 0, 2, 3]:
				st.add_index(i * 4 + q)
		var m := st.commit()
		m.custom_aabb = AABB(Vector3(-1.5, -0.5, -1.5), Vector3(3, 3, 3))
		_ag["alev"] = m
	return _ag["alev"]


## Odun ateşi: göze dönük dört kat alev dili. olcu: yüzün yarı eni ve boyu (m)
static func alev(h: Node3D, p: Vector3, olcu := Vector2(0.44, 0.84), gece := false) -> MeshInstance3D:
	var ad := "alev%.2f_%.2f" % [olcu.x, olcu.y]
	if not _mal.has(ad):
		var m := ShaderMaterial.new()
		m.shader = load(H + "ordu/ist_alev.gdshader")
		m.set_shader_parameter("olcu", olcu)
		_mal[ad] = m
	(_mal[ad] as ShaderMaterial).set_shader_parameter("guc", 1.0 if gece else 0.72)
	(_mal[ad] as ShaderMaterial).set_shader_parameter("hale", 1.0 if gece else 0.0)
	var mi := MeshInstance3D.new()
	mi.name = "Alev"
	mi.mesh = alev_ag()
	mi.material_override = _mal[ad]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	h.add_child(mi)
	mi.position = p
	return mi


# ================================================================ ot
## İnce saplı kuru ot öbeği: 16 sap, boy 6–21 cm, uca doğru kıvrık. Köşe rengi R kökten uca, G solukluk
static func ot_ag(tohum: int) -> ArrayMesh:
	var ad := "ot%d" % tohum
	if not _ag.has(ad):
		var r := RandomNumberGenerator.new()
		r.seed = 40 + tohum
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 18:
			var a := r.randf() * TAU
			var y := Vector3(cos(a), 0, sin(a))
			var b := y * 0.075 * sqrt(r.randf()) + Vector3(0, -0.01, 0)
			var hh := r.randf_range(0.06, 0.16) * (1.35 if i % 6 == 0 else 1.0)
			var eg := y * hh * r.randf_range(0.15, 0.95)
			var yan := Vector3(-y.z, 0, y.x).rotated(Vector3.UP, r.randf_range(-0.9, 0.9)) * r.randf_range(0.0022, 0.0042)
			var o := b + eg * 0.30 + Vector3(0, hh * 0.62, 0)
			var u := b + eg + Vector3(0, hh, 0)
			var so := clampf(r.randf_range(0.25, 1.15), 0.0, 1.0)
			var nn := (y * 0.35 + Vector3.UP).normalized()
			for v: Array in [[b - yan, 0.0], [b + yan, 0.0], [o + yan * 0.8, 0.6], [b - yan, 0.0], [o + yan * 0.8, 0.6], [o - yan * 0.8, 0.6], [o - yan * 0.8, 0.6], [o + yan * 0.8, 0.6], [u, 1.0]]:
				st.set_normal(nn)
				st.set_color(Color(v[1], so, 0))
				st.set_uv(Vector2.ZERO)
				st.set_tangent(Plane(1, 0, 0, 1))
				st.add_vertex(v[0])
		_ag[ad] = st.commit()
	return _ag[ad]


## Uzaktaki otun sadesi: aynı öbek, yedi geniş yaprak, yaprak başına tek üçgen
static func ot_uzak(tohum: int) -> ArrayMesh:
	var ad := "otuzak%d" % tohum
	if not _ag.has(ad):
		var r := RandomNumberGenerator.new()
		r.seed = 90 + tohum
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 7:
			var a := TAU * i / 7.0 + r.randf_range(-0.3, 0.3)
			var y := Vector3(cos(a), 0, sin(a))
			var b := y * r.randf_range(0.01, 0.06) + Vector3(0, -0.01, 0)
			var hh := r.randf_range(0.08, 0.17)
			var yan := Vector3(-y.z, 0, y.x).rotated(Vector3.UP, r.randf_range(-0.9, 0.9)) * r.randf_range(0.007, 0.011)
			for v: Array in [[b - yan, 0.0], [b + yan, 0.0], [b + y * hh * r.randf_range(0.2, 0.8) + Vector3(0, hh, 0), 1.0]]:
				st.set_normal((y * 0.35 + Vector3.UP).normalized())
				st.set_color(Color(v[1], clampf(r.randf_range(0.25, 1.1), 0.0, 1.0), 0))
				st.set_uv(Vector2.ZERO)
				st.set_tangent(Plane(1, 0, 0, 1))
				st.add_vertex(v[0])
		_ag[ad] = st.commit()
	return _ag[ad]


## Dikenli kaba tutamların yerine: aynı noktalarda ikişer ince öbek; çiğnenmiş yolda seyrek
static func otlar(kok: Node3D, h: Node3D) -> void:
	var tuft := Nature.tuft()
	var xf := {}      # 24 m'lik hücre → örnekler
	var ters := kok.global_transform.affine_inverse()
	var r := RandomNumberGenerator.new()
	r.seed = 9
	for n in kok.find_children("*", "MultiMeshInstance3D", true, false):
		var mi := n as MultiMeshInstance3D
		if mi.multimesh == null or mi.multimesh.mesh != tuft or not mi.has_meta("xforms"):
			continue
		var tb := ters * mi.global_transform
		for x: Transform3D in mi.get_meta("xforms"):
			var w := tb * x
			if absf(w.origin.x) > 60.0 or w.origin.z < -95.0 or w.origin.z > 50.0:
				continue
			for k in (3 if r.randf() < 0.5 else 2):
				var p := w.origin + Vector3(r.randf_range(-0.16, 0.16), 0, r.randf_range(-0.16, 0.16)) * float(k)
				var hc := Vector2i(floori(p.x / 24.0), floori(p.z / 24.0))
				if not xf.has(hc):
					xf[hc] = []
				(xf[hc] as Array).append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.35)), p))
		mi.multimesh.visible_instance_count = 0
		mi.layers = 0      # görünür örneği 0 olan çoklu ağı motor yine de bir kez çiziyor
	for hc: Vector2i in xf:
		var k := posmod(hc.x + hc.y, 2)
		var m := _coklu(h, ot_ag(k), xf[hc], KIT.ot_malzeme(), "Ot")
		m.set_meta("kademe_ag", [ot_uzak(k), null, null])
		m.set_meta("kademe_esik", [13.0, 400.0, 500.0])


# ================================================================ uzaktaki ordugâh halkı


## Eski bebekten pişmiş siviller (kutu gövde, "gderi_yok") kadro modeline geçer; sonra bütün ordugâh kademeli ağa bağlanır
## (ordugah_kademe.gd; eskiden 150 m'ye kadar tam ağ, ötesinde kutu siluet). Yerleri, çarpışmaları aynı.
static func kalabalik(kok: Node3D) -> void:
	for n in kok.find_children("*", "MultiMeshInstance3D", true, false):
		var mi := n as MultiMeshInstance3D
		if not mi.has_meta("crowd_spec") or mi.multimesh == null:
			continue
		var sp: Dictionary = mi.get_meta("crowd_spec")
		if str(sp.get("side", "O")) == "C" and str(sp.get("tip", "")) == "" and str(sp.get("pose", "")) == "":
			var yeni := sp.duplicate()
			yeni["tip"] = "osm_azap"
			var ag := Crowd._near_mesh(yeni)
			if ag != null and ag.has_meta("gderi"):
				mi.multimesh.mesh = ag
				mi.material_override = Crowd.mat_for(ag)
				mi.set_meta("crowd_spec", yeni)
	KADEME.kur(kok)
