extends RefCounted
## Dizim denemesi (YALNIZ kanıt karesi, kanca değildir): hazır parçaları parça deposundan çalışma anında yükler, yer_s2a/yer_s2b kayıtlarını dizer.
##   PARCA = parça ağaçlarının kökü (içinde p4 … p17/devir/ist3d/pN) · KIT = tools/ist3d çıktısının kökü (assets/ist3d/doku, gd/ist3d.gdshader)
## Üç aile: p12 ailesi (P12, P14, P17: çok yüzeyli glb) · kit (P4, P5, P16: .i3d) · kendi betiğiyle yüklenen (P9 ağaç, P11 kayık ve eşya).
## Oyunun güneşi KISI değerindedir; ist3d kitindeki gibi gunes_carpan ile kitin güneşine çıkarılır.
const GUN := preload("res://scripts/world/ist/ist3d_gun.gd")
const YUK := preload("res://docs/_kanit_semt/s2/arac/yuk.gd")
const HARF := {"a": ["p12_a", "p12"], "b": ["p12_b", "p12"], "c": ["p12_c", "p12"], "d": ["p12_d", "p12"], "e": ["p12_d", "p12_kesik"], "f": ["p12_f", "p12_uzak"], "g": ["p12_g", "p12_uzak"],
	"h": ["p14_h", "p12"], "v": ["p14_u", "p12"], "u": ["p14_u", "p12_uzak"], "k": ["p14_u", "p14_delik"]}
const PAKET := ["p17", "p16", "p14", "p12", "p5", "p4"]
const KADEME := {"p12": [60.0, 250.0], "kit": [25.0, 110.0], "p11": [45.0, 230.0], "p9": [25.0, 90.0]}
static var _m := {}
static var _s := {}
static var _p := {}
static var _nerede := {}
static var _kit_mal: ShaderMaterial
static var konan: Array = []
static var sayac := {"konan": 0, "eksik": 0, "gizli": 0}
static var kip_ := "gunduz_duman"


static func cikti(p: String) -> String: return "%s/%s/devir/ist3d/%s/cikti" % [OS.get_environment("PARCA"), p, p]


static func golge(ad: String) -> Shader:
	if not _s.has(ad):
		var y := "%s/p14/devir/ist3d/p14/arac/godot/" % OS.get_environment("PARCA")
		var ic := FileAccess.get_file_as_string(y + "p12.gdshaderinc")
		ic = ic.replace("ALBEDO = cik(a);", "ALBEDO = cik(a * gunes_carpan);").replace("uniform float poz = 1.0;", "uniform float poz = 1.0;\nuniform vec3 gunes_carpan = vec3(1.0);")
		var s := Shader.new()
		s.code = FileAccess.get_file_as_string(y + ad + ".gdshader").replace("#include \"res://p12.gdshaderinc\"", ic)
		_s[ad] = s
	return _s[ad]


static func malzeme(ad: String) -> Material:
	var h := ad.right(1)
	if ad.begins_with("p10") or not HARF.has(h) or not (ad.begins_with("p12_") or ad.begins_with("p14_")):
		h = "?"
	if _m.has(h):
		return _m[h]
	if h == "?":
		var t := StandardMaterial3D.new()
		t.vertex_color_use_as_albedo = true
		t.roughness = 1.0
		_m[h] = t
		return t
	var m := ShaderMaterial.new()
	m.shader = golge(HARF[h][1])
	var d: String = HARF[h][0]
	var k := cikti("p12" if d.begins_with("p12_") else "p14") + "/" + d
	m.set_shader_parameter("renk", YUK.yuk(k + "_renk.webp"))
	m.set_shader_parameter("nrk", YUK.yuk(k + "_nrk.webp"))
	m.set_shader_parameter("leke", YUK.yuk(cikti("p12") + "/p12_leke.webp"))
	if HARF[h][1] == "p12_uzak":
		m.set_shader_parameter("ince_doku", YUK.yuk(cikti("p12") + "/p12_a_renk.webp"))
	_m[h] = m
	return m


static func kit_malzeme() -> ShaderMaterial:
	if _kit_mal == null:
		var k := OS.get_environment("KIT")
		var d := k + "/assets/ist3d/doku/"
		_kit_mal = ShaderMaterial.new()
		_kit_mal.shader = YUK.yuk(k + "/gd/ist3d.gdshader")
		for q: Array in [["ist_renk", 4, 6, true], ["ist_nrk", 4, 6, false], ["ist_isci", 2, 2, false]]:
			_kit_mal.set_shader_parameter(q[0], YUK.dizi(d + q[0] + ".png", q[1], q[2], q[3]))
		for ad in ["ist_ince", "ist_makro", "ist_palet", "uzak_renk", "uzak_nrk"]:
			_kit_mal.set_shader_parameter(ad, YUK.yuk(d + ad + ".png"))
	return _kit_mal


static func isik(kip: String, we: WorldEnvironment, gunes: DirectionalLight3D) -> void:
	kip_ = kip
	var g: Dictionary = GUN.GUN[kip]
	for m: Material in _m.values():
		if m is ShaderMaterial:
			for q: Array in [["gok", g["gok_ust"]], ["ufuk", g["gok_ufuk"]], ["zemin", g["yer_sekme"]], ["poz", we.environment.tonemap_exposure], ["son", 1.0], ["golgeli", 1.0], ["golge_m", float(g["golge_m"])],
				["gun_yon", gunes.global_basis.z], ["kandil", {"gece": 1.0, "aksam": 0.4}.get(kip, 0.0)], ["gunes_carpan", GUN.gunes_carpan(kip)]]:
				(m as ShaderMaterial).set_shader_parameter(q[0], q[1])
	if _kit_mal != null:
		GUN.malzemeye(_kit_mal, kip, we.environment)
	var gj: Dictionary = {}
	for k: String in ["gok_ust", "gok_ufuk", "yer_sekme", "yangin"]:
		var v: Vector3 = g[k]
		gj[k] = [v.x, v.y, v.z]
	gj.merge({"poz": g["poz"], "son": 1.0, "islak": 0.0, "golge_m": g["golge_m"], "gunes_enerji": g["gunes_enerji"], "gunes_renk": (g["gunes_renk"] as Color).to_html(false)})
	for y in [cikti("p9") + "/bitki3d.gd", cikti("p11") + "/ordugah3d.gd"]:
		if YUK._b.has(y):
			if y.contains("p9"):
				YUK._b[y].isik(gj)
			else:
				YUK._b[y].isik(gj, gunes)


static func bul(ad: String) -> String:
	if not _nerede.has(ad):
		_nerede[ad] = ""
		for p: String in PAKET:
			if FileAccess.file_exists("%s/%s.glb" % [cikti(p), ad]) or FileAccess.file_exists("%s/%s_k0.i3d" % [cikti(p), ad]):
				_nerede[ad] = p
				break
	return _nerede[ad]


static func _parca(ad: String, p: String) -> Array:
	if _p.has(ad):
		return _p[ad]
	var L: Array = []          # [ağ, dönüşüm, kademe, [malzeme…]]
	if FileAccess.file_exists("%s/%s.glb" % [cikti(p), ad]):
		var k: Node = YUK.yuk("%s/%s.glb" % [cikti(p), ad]).instantiate()
		for c: MeshInstance3D in k.find_children("*", "MeshInstance3D", true, false):
			var q := String(c.name)
			var M: Array = []
			for i in c.mesh.get_surface_count():
				var a := c.mesh.surface_get_material(i)
				M.append(malzeme(a.resource_name if a else "p12_a"))
			L.append([c.mesh, c.transform, 1 if q.ends_with("_k1") else (2 if q.ends_with("_k2") else 0), M])
		k.free()
	else:
		var C: GDScript = load("res://tools/ist3d/cevir.gd")
		for k in 3:
			var y := "%s/%s_k%d.i3d" % [cikti(p), ad, k]
			if FileAccess.file_exists(y):
				L.append([C.oku(y), Transform3D.IDENTITY, k, [kit_malzeme()]])
	_p[ad] = L
	return L


## Üç kademe görünürlük aralığıyla; kademesi eksik parçanın son kademesi sonuna dek görünür
static func dugum(ad: String) -> Node3D:
	if ad.begins_with("agac:"):
		return _agac(ad)
	if ad.begins_with("p11:"):
		return _p11(ad)
	var p := bul(ad)
	if p == "":
		sayac.eksik += 1
		print("DENEME EKSIK ", ad)
		return null
	var L := _parca(ad, p)
	return _kur(ad, L, KADEME["kit" if p in ["p4", "p5", "p16"] else "p12"])


static func _kur(ad: String, L: Array, K: Array) -> Node3D:
	var n := Node3D.new()
	n.name = "s2_" + ad.replace(":", "_")
	var son := 0
	for q: Array in L:
		son = maxi(son, q[2])
	for q: Array in L:
		var e := MeshInstance3D.new()
		e.mesh = q[0]
		e.transform = q[1]
		for i in mini(q[3].size(), e.mesh.get_surface_count()):
			e.set_surface_override_material(i, q[3][i])
		if q[2] > 0:
			e.visibility_range_begin = K[q[2] - 1]
		if q[2] < son:
			e.visibility_range_end = K[q[2]]
		n.add_child(e)
	return n


## "agac:servi:9.5:1" → tür, boy, çeşit (P9)
static func _agac(ad: String) -> Node3D:
	if not _p.has(ad):
		var B: GDScript = YUK.betik(cikti("p9") + "/bitki3d.gd")
		var q := ad.split(":")
		var L: Array = []
		for k in 3:
			L.append([B.agac_boy(q[1], k, float(q[2]), int(q[3]) if q.size() > 3 else 0), Transform3D.IDENTITY, k, []])
		_p[ad] = L
	return _kur(ad, _p[ad], KADEME.p9)


## "p11:gemi:kayik_0" ya da "p11:esya:SuFicisi_0"
static func _p11(ad: String) -> Node3D:
	if not _p.has(ad):
		var B: GDScript = YUK.betik(cikti("p11") + "/ordugah3d.gd")
		var q := ad.split(":")
		var L: Array = []
		for k in 3:
			var a: Mesh = B.gemi(q[2], k) if q[1] == "gemi" else B.esya(q[2], k)
			if a != null:
				L.append([a, Transform3D.IDENTITY, k, []])
		_p[ad] = L
	return _kur(ad, _p[ad], KADEME.p11)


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
		if c is VisualInstance3D and not c is Light3D and (c as VisualInstance3D).layers != 0:
			(c as VisualInstance3D).layers = 0
			sayac.gizli += 1


# ---- yer kayıtları ----
static func kayitlar() -> Array:
	var L: Array = []
	for y in ["yer_s2a", "yer_s2b"]:
		L.append_array(load("res://scripts/world/ist/semt/%s.gd" % y).YER)
	return L


static func kur(kok: Node3D, grup: String) -> void:
	for ad in HARF:
		malzeme("p12_" + ad)
	for y: Dictionary in kayitlar():
		if grup == "v2" and not bool(y["eski"]) and (y["bolum"] as Array).is_empty():
			var w := IstGeo.w2(y["e"], y["n"])
			koy(kok, y["parca"], Transform3D(Basis(Vector3.UP, deg_to_rad(float(y["donus_y"]))), Vector3(w.x, maxf(IstGeo.h(w.x, w.y), 0.0) + float(y.get("dy", 0.0)), w.y)))
			for id: String in y.get("gizle", []):
				_gizli[id] = true
		elif bool(y["eski"]) and grup in y["bolum"]:
			var q: Array = y["yerel"]
			koy(kok, y["parca"], Transform3D(Basis(Vector3.UP, deg_to_rad(float(q[3]))), Vector3(q[0], q[1], q[2])))
	var o := "res://docs/_kanit_semt/s2/arac/deneme_%s.gd" % grup
	if FileAccess.file_exists(o):
		load(o).kur(kok, load("res://docs/_kanit_semt/s2/arac/deneme.gd"))
	son(kok, grup)
	print("DENEME KUR ", sayac)


## Akış yeni kademe getirdikçe eski çizimi yine gizle (her kareden önce)
static var _gizli := {}
static func son(_kok: Node3D, grup: String) -> void:
	if grup == "v2":
		for it: Dictionary in IstSehir.active.items:
			if _gizli.has(String(it["id"])):
				for l in 3:
					if it["have"][l] != null:
						gizle(it["have"][l])
