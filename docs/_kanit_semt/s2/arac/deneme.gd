extends RefCounted
## Dizim denemesi (YALNIZ kanıt karesi, kanca değildir): hazır parçaları parça deposundan çalışma anında yükler, yer_s2a/yer_s2b kayıtlarını dizer.
## PARCA=<parça ağaçlarının kökü> ortam değişkeni; içinde p12/devir/ist3d/p12/cikti, p14/devir/ist3d/p14/{cikti,arac/godot}.
## P12 ve P14 aynı gölgelendirici ailesindedir. Oyunun güneşi KISI değerindedir; ist3d kitindeki gibi gunes_carpan ile kitin güneşine çıkarılır.
const GUN := preload("res://scripts/world/ist/ist3d_gun.gd")
const HARF := {"a": ["p12_a", "p12"], "b": ["p12_b", "p12"], "c": ["p12_c", "p12"], "d": ["p12_d", "p12"], "e": ["p12_d", "p12_kesik"], "f": ["p12_f", "p12_uzak"], "g": ["p12_g", "p12_uzak"],
	"h": ["p14_h", "p12"], "v": ["p14_u", "p12"], "u": ["p14_u", "p12_uzak"], "k": ["p14_u", "p14_delik"]}
static var _m := {}
static var _d := {}
static var _s := {}
static var _p := {}
static var konan: Array = []
static var sayac := {"konan": 0, "eksik": 0, "gizli": 0}


static func kok_() -> String: return OS.get_environment("PARCA")
static func cikti(p: String) -> String: return "%s/%s/devir/ist3d/%s/cikti" % [kok_(), p, p]


static func doku(ad: String) -> Texture2D:
	if _d.has(ad):
		return _d[ad]
	var yol := cikti("p12" if ad.begins_with("p12_") else "p14") + "/" + ad
	var ob := "user://s2_%s_%d.res" % [ad.get_basename(), FileAccess.get_modified_time(yol)]
	if not FileAccess.file_exists(ob):
		var i := Image.new()
		if i.load(yol) != OK:
			push_error("DENEME doku yok " + yol)
			return null
		i.generate_mipmaps()
		i.compress(Image.COMPRESS_S3TC, Image.COMPRESS_SOURCE_GENERIC)
		ResourceSaver.save(ImageTexture.create_from_image(i), ob)
	_d[ad] = load(ob)
	return _d[ad]


static func golge(ad: String) -> Shader:
	if not _s.has(ad):
		var y := "%s/p14/devir/ist3d/p14/arac/godot/" % kok_()
		var ic := FileAccess.get_file_as_string(y + "p12.gdshaderinc")
		ic = ic.replace("ALBEDO = cik(a);", "ALBEDO = cik(a * gunes_carpan);").replace("uniform float poz = 1.0;", "uniform float poz = 1.0;\nuniform vec3 gunes_carpan = vec3(1.0);")
		var s := Shader.new()
		s.code = FileAccess.get_file_as_string(y + ad + ".gdshader").replace("#include \"res://p12.gdshaderinc\"", ic)
		_s[ad] = s
	return _s[ad]


static func malzeme(h: String) -> Material:
	if _m.has(h):
		return _m[h]
	if not HARF.has(h):
		var t := StandardMaterial3D.new()
		t.vertex_color_use_as_albedo = true
		t.roughness = 1.0
		_m[h] = t
		return t
	var m := ShaderMaterial.new()
	m.shader = golge(HARF[h][1])
	m.set_shader_parameter("renk", doku(HARF[h][0] + "_renk.webp"))
	m.set_shader_parameter("nrk", doku(HARF[h][0] + "_nrk.webp"))
	m.set_shader_parameter("leke", doku("p12_leke.webp"))
	if HARF[h][1] == "p12_uzak":
		m.set_shader_parameter("ince_doku", doku("p12_a_renk.webp"))
	_m[h] = m
	return m


static func isik(kip: String, we: WorldEnvironment, gunes: DirectionalLight3D) -> void:
	var g: Dictionary = GUN.GUN[kip]
	for m: Material in _m.values():
		if m is ShaderMaterial:
			for q: Array in [["gok", g["gok_ust"]], ["ufuk", g["gok_ufuk"]], ["zemin", g["yer_sekme"]], ["poz", we.environment.tonemap_exposure], ["son", 1.0], ["golgeli", 1.0], ["golge_m", float(g["golge_m"])],
				["gun_yon", gunes.global_basis.z], ["kandil", {"gece": 1.0, "aksam": 0.4}.get(kip, 0.0)], ["gunes_carpan", GUN.gunes_carpan(kip)]]:
				(m as ShaderMaterial).set_shader_parameter(q[0], q[1])


static func parca(ad: String) -> Node3D:
	if not _p.has(ad):
		_p[ad] = null
		for p: String in ["p14", "p12"]:
			var y := cikti(p) + "/" + ad + ".glb"
			if FileAccess.file_exists(y):
				var g := GLTFDocument.new()
				var s := GLTFState.new()
				if g.append_from_file(y, s) == OK:
					_p[ad] = g.generate_scene(s)
				break
	return _p[ad]


## Üç kademe görünürlük aralığıyla (0–60, 60–250, 250+); kademesiz düğümler yakında
static func dugum(ad: String) -> Node3D:
	var k := parca(ad)
	if k == null:
		sayac.eksik += 1
		print("DENEME EKSIK ", ad)
		return null
	var n := Node3D.new()
	n.name = "s2_" + ad
	for c: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
		var e := MeshInstance3D.new()
		e.mesh = c.mesh
		e.transform = c.transform
		for i in e.mesh.get_surface_count():
			var a := e.mesh.surface_get_material(i)
			e.set_surface_override_material(i, malzeme((a.resource_name if a else "p12_a").right(1)))
		var q := String(c.name)
		if q.ends_with("_k1"):
			e.visibility_range_begin = 60.0
			e.visibility_range_end = 250.0
		elif q.ends_with("_k2"):
			e.visibility_range_begin = 250.0
		else:
			e.visibility_range_end = 60.0
		n.add_child(e)
	return n


static func koy(ebeveyn: Node3D, ad: String, t: Transform3D) -> Node3D:
	var n := dugum(ad)
	if n != null:
		n.transform = t
		ebeveyn.add_child(n)
		konan.append(n)
		sayac.konan += 1
	return n


static func gizle(n: Node) -> void:
	for c in [n] + n.find_children("*", "VisualInstance3D", true, false):
		if c is VisualInstance3D and not c is Light3D:
			(c as VisualInstance3D).layers = 0
			sayac.gizli += 1


# ---- v2: kimliği aynı olan eser yerinde değişir ----
static func kur(kok: Node3D, grup: String) -> void:
	for ad in HARF:
		malzeme(ad)
	if grup == "v2":
		_v2(kok, false)
	elif ResourceLoader.exists("res://docs/_kanit_semt/s2/arac/deneme_%s.gd" % grup):
		load("res://docs/_kanit_semt/s2/arac/deneme_%s.gd" % grup).kur(kok, load("res://docs/_kanit_semt/s2/arac/deneme.gd"))
	print("DENEME KUR ", sayac)


## Akış yeni kademe getirdikçe eski çizimi yine gizle (her kareden önce)
static func son(kok: Node3D, grup: String) -> void:
	if grup == "v2":
		_v2(kok, true)


const ESLEME := {"ayairini": "aya_irini"}
static var _oldu := {}


static func _v2(kok: Node3D, yalniz_gizle: bool) -> void:
	for it: Dictionary in IstSehir.active.items:
		var id := String(it["id"])
		var ad := id
		if id == "ceneviz_evi" or id.begins_with("ceneviz_evi"):
			ad = "ceneviz_evi_" + "abcd"[absi(hash(id)) % 4]
		if not (FileAccess.file_exists(cikti("p14") + "/" + ad + ".glb") or FileAccess.file_exists(cikti("p12") + "/" + ad + ".glb")):
			continue
		if not _oldu.has(id) and not yalniz_gizle:
			_oldu[id] = true
			koy(kok, ad, Transform3D(Basis(Vector3.UP, float(it["yaw"])), it["pos"]))
		for l in 3:
			if it["have"][l] != null and _oldu.has(id):
				gizle(it["have"][l])
