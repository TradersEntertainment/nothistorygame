extends RefCounted
## SEMT kit yükleyicisi (kanca-1a, yazan S1): ortak_al'ın assets/ist3d/ortak/<paket>/ altına aldığı parçalar.
##   const SemtKit := preload("res://scripts/world/ist/semt/semt_kit.gd")
##   SemtKit.var_mi("konstantin_sutunu")          surum.json'da kayıtlı ve dosyası yerinde mi
##   SemtKit.ag("sarnic_duvar_a", 1) -> Mesh      malzemesi takılı; MultiMesh'e hazır (use_colors ve use_custom_data açık, renk BEYAZ)
##   SemtKit.dugum("konstantin_sutunu", 0)        çok düğümlü parça (P12, P14, P17): kademe düğümü + ek düğümler (konstantin_hac …)
##   SemtKit.ek("bukoleon") -> Dictionary         alev, bayrak, su_y, konma, carp, ayak_izi, alt, ust, tepe, ek_dugum
##   SemtKit.isik("gunduz"|"aksam"|"gece"…, ortam, güneş)       bütün kit malzemelerine GÜN satırı (P5'in kilitli gun.json'ı: ist3d_gun.gd)
## Ad: parçanın kendi adı, kademesiz. Aynı ad iki pakette varsa "p14/<ad>" biçimiyle ayrılır. İstenen kademe yoksa en yakını döner.

const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
const Ist3d := preload("res://scripts/world/ist/ist3d.gd")
const KOK := "res://assets/ist3d/ortak/"

static var _surum: Variant = null
static var _dizin := {}                 # ad → [paket, kayıt]
static var _ag := {}                    # "ad|k" → Mesh
static var _sahne := {}                 # "paket/dosya" → PackedScene
static var _mal := {}                   # "aile|yüzey" → Material
static var _kip := ""
static var _bagirildi := {}


static func surum() -> Dictionary:
	if _surum == null:
		_surum = {}
		if FileAccess.file_exists(KOK + "surum.json"):
			var j = JSON.parse_string(FileAccess.get_file_as_string(KOK + "surum.json"))
			if j is Dictionary:
				_surum = j
		for p: String in (_surum as Dictionary).get("paket", {}):
			var pk: Dictionary = _surum["paket"][p]
			for ad: String in pk["parca"]:
				_dizin[p + "/" + ad] = [p, pk["parca"][ad]]
				if not _dizin.has(ad):
					_dizin[ad] = [p, pk["parca"][ad]]
	return _surum


static func _kayit(ad: String) -> Array:
	surum()
	return _dizin.get(ad, [])


static func var_mi(ad: String) -> bool:
	var k := _kayit(ad)
	if k.is_empty():
		return false
	for f: String in (k[1]["dosya"] as Dictionary).values():
		if not ResourceLoader.exists(KOK + k[0] + "/" + f):
			return false
	return true


## Eksik parçaların ilki, "" ise tam. Bağırır (semt/parça başına bir kez): o semtin TAMAMI eski hâliyle kalır.
static func eksik(semt: String, parcalar: Array) -> String:
	for ad: String in parcalar:
		if not var_mi(ad):
			var s := "SEMT EKSIK %s/%s" % [semt, ad]
			if not _bagirildi.has(s):
				_bagirildi[s] = true
				push_error(s)
			return ad
	return ""


static func _kademe(k: Dictionary, istenen: int) -> int:
	var en := -1
	for a: String in k["ucgen"]:
		if a.begins_with("k"):
			var n := int(a.substr(1))
			if en < 0 or absi(n - istenen) < absi(en - istenen) or (absi(n - istenen) == absi(en - istenen) and n > en):
				en = n
	return en


static func aile(ad: String) -> String:
	var k := _kayit(ad)
	return "" if k.is_empty() else String(k[1]["aile"])


static func kademeler(ad: String) -> Array:
	var o: Array = []
	var k := _kayit(ad)
	if not k.is_empty():
		for a: String in k[1]["ucgen"]:
			if a.begins_with("k"):
				o.append(int(a.substr(1)))
	o.sort()
	return o


## Kademe sınırları (m, en yakın yüzden): anıt sınıfı 60 / 250 / sonsuz, ortak kit 25 / 110 / 430
static func uzakliklar(ad: String) -> Array:
	var k := _kayit(ad)
	if k.is_empty():
		return [25.0, 110.0, 430.0]
	return k[1].get("kademe_m", [25.0, 110.0, 430.0])


static func ag(ad: String, k: int) -> Mesh:
	var r := _kayit(ad)
	if r.is_empty():
		push_error("SEMT EKSIK -/" + ad)
		return null
	var n := _kademe(r[1], k)
	var a := "%s/%s|%d" % [r[0], ad.get_slice("/", ad.get_slice_count("/") - 1), n]
	if not _ag.has(a):
		var m: Mesh
		var d: Dictionary = r[1]["dosya"]
		if d.has("k%d" % n):
			m = load(KOK + r[0] + "/" + d["k%d" % n]) as Mesh
			for i in m.get_surface_count():
				m.surface_set_material(i, malzeme(r[1]["aile"], String(r[1].get("malzeme", "kit"))))
		else:
			var kok := _kademe_dugumu(r, n)
			if kok != null:
				m = kok.mesh
				_malzemele(m, r[1]["aile"])
				kok.get_meta("sahne_koku").free()
		_ag[a] = m
	return _ag[a]


## Gölge gövdesi (yalnız .i3d ailesi; yoksa null)
static func golge(ad: String) -> Mesh:
	var r := _kayit(ad)
	if r.is_empty() or not (r[1]["dosya"] as Dictionary).has("g"):
		return null
	return load(KOK + r[0] + "/" + r[1]["dosya"]["g"]) as Mesh


static func _sahne_al(r: Array) -> Node3D:
	var y: String = KOK + r[0] + "/" + r[1]["dosya"]["sahne"]
	if not _sahne.has(y):
		_sahne[y] = load(y)
	return (_sahne[y] as PackedScene).instantiate() as Node3D


static func _kademe_dugumu(r: Array, n: int) -> MeshInstance3D:
	var s := _sahne_al(r)
	var c := s.find_child("%s_k%d" % [r[1]["ad"], n], true, false) as MeshInstance3D
	if c == null:
		push_error("SEMT KADEME YOK %s_k%d" % [r[1]["ad"], n])
		s.free()
		return null
	c.set_meta("sahne_koku", s)
	return c


## Çok düğümlü parça: istenen kademenin düğümü ve kademesiz ek düğümler. Kademesi olmayan kardeşler (perde, haç, bayrak) kalır.
static func dugum(ad: String, k: int) -> Node3D:
	var r := _kayit(ad)
	if r.is_empty():
		push_error("SEMT EKSIK -/" + ad)
		return null
	if not (r[1]["dosya"] as Dictionary).has("sahne"):
		var mi := MeshInstance3D.new()
		mi.name = ad.validate_node_name()
		mi.mesh = ag(ad, k)
		return mi
	var s := _sahne_al(r)
	var n := _kademe(r[1], k)
	for c: Node in s.find_children("*", "MeshInstance3D", true, false):
		var adi := String(c.name)
		var son := adi.right(3)
		if son.begins_with("_k") and son.right(1).is_valid_int() and int(son.right(1)) != n:
			c.get_parent().remove_child(c)
			c.free()
		else:
			_malzemele((c as MeshInstance3D).mesh, r[1]["aile"])
	return s


static func ek(ad: String) -> Dictionary:
	var r := _kayit(ad)
	return {} if r.is_empty() else (r[1].get("ek", {}) as Dictionary)


static func _malzemele(m: Mesh, aile: String) -> void:
	if m == null or m.has_meta("semt_mal"):
		return
	m.set_meta("semt_mal", true)
	for i in m.get_surface_count():
		var e := m.surface_get_material(i)
		m.surface_set_material(i, malzeme(aile, e.resource_name if e != null and e.resource_name != "" else "p12_a"))


## aile: "ist3d" (.i3d; SARTNAME §9.2) · "p12" (P12, P14, P17: yüzey adı = malzeme adı) · "bitki" (P9)
static func malzeme(aile: String, yuzey: String) -> Material:
	var a := aile + "|" + yuzey
	if _mal.has(a):
		return _mal[a]
	var m: Material
	match aile:
		"ist3d":
			m = Ist3d.malzeme(yuzey).duplicate()          # 31o caddesinin kapanma haritası şehre taşınmasın: ayrı kopya
		_:
			var t: Dictionary = (surum().get("malzeme", {}) as Dictionary).get(yuzey, {})
			var y: String = KOK + String(t.get("golgelendirici", ""))
			if t.is_empty() or not ResourceLoader.exists(y):
				if not _bagirildi.has(a):
					_bagirildi[a] = true
					push_error("SEMT MALZEME YOK " + a)
				var s := StandardMaterial3D.new()
				s.vertex_color_use_as_albedo = true
				m = s
			else:
				var sm := ShaderMaterial.new()
				sm.shader = load(y)
				for u: String in t["doku"]:
					sm.set_shader_parameter(u, load(KOK + String(t["doku"][u])))
				for u: String in t.get("sayi", {}):
					sm.set_shader_parameter(u, t["sayi"][u])
				m = sm
	_mal[a] = m
	if _kip != "":
		_isikla(m, aile)
	return m


## Bütün kit malzemelerine ışık satırı. Sonradan yüklenen malzeme de son kipi alır. gunes: sahnenin güneşi (gece ay); kitin güneşi
## P5'in tablosudur ve sahneninkinin katı olarak yazılır (kişiler sahnenin güneşinde kalır). Verilmezse ist3d_gun.gd KISI satırı.
static func isik(kip: String, ortam: Environment = null, gunes: DirectionalLight3D = null) -> void:
	_kip = kip
	_ortam = ortam
	_gunes = gunes
	for a: String in _mal:
		_isikla(_mal[a], a.get_slice("|", 0))
	for a: String in _dis:
		_isikla(_dis[a], a.get_slice("|", 0))


## Kitin dışında duran ama aynı ışığı alan malzeme (semt_zemin.gd)
static var _dis := {}
static func isik_kat(ad: String, m: Material) -> void:
	_dis[ad] = m
	_isikla(m, ad.get_slice("|", 0))


static var _ortam: Environment = null
static var _gunes: DirectionalLight3D = null

static func _carpan() -> Vector3:
	if _gunes == null or not is_instance_valid(_gunes) or _gunes.light_energy <= 0.0:
		return Gun.gunes_carpan(_kip)
	var g: Dictionary = Gun.GUN[_kip]
	var a: Color = (g["gunes_renk"] as Color).srgb_to_linear()
	var b := _gunes.light_color.srgb_to_linear()
	return Vector3(a.r, a.g, a.b) * float(g["gunes_enerji"]) / (Vector3(b.r, b.g, b.b) * _gunes.light_energy).max(Vector3.ONE * 1e-4)


static func _isikla(m: Material, aile: String) -> void:
	if not m is ShaderMaterial or not Gun.GUN.has(_kip):
		return
	var sm := m as ShaderMaterial
	var gunes_var := _gunes != null and is_instance_valid(_gunes)
	if aile != "p12" and aile != "zemin":
		Gun.malzemeye(sm, _kip, _ortam)
		sm.set_shader_parameter("gunes_carpan", _carpan())
		if aile == "p11":                            # fener camı ve çadırın kandili
			for u: String in ["fener", "kandil_k"]:
				sm.set_shader_parameter(u, {"aksam": 0.4, "gece": 1.0}.get(_kip, 0.0))
		if aile == "bitki":                          # az ışıkta yaprak rengi solar (P9 bitki3d.gd isik())
			var u: Vector3 = Gun.GUN[_kip]["gok_ust"]
			sm.set_shader_parameter("doy", clampf(0.52 + 1.6 * u.dot(Vector3(0.3, 0.59, 0.11)), 0.0, 1.0))
		return
	var g: Dictionary = Gun.GUN[_kip]
	var d: Vector2 = g["gunes_donus"]
	var yon := Basis.from_euler(Vector3(deg_to_rad(d.x), deg_to_rad(d.y), 0.0)).z
	if gunes_var and _gunes.is_inside_tree():
		yon = _gunes.global_basis.z.normalized()
	sm.set_shader_parameter("gunes_carpan", _carpan())
	sm.set_shader_parameter("gok", g["gok_ust"])
	sm.set_shader_parameter("ufuk", g["gok_ufuk"])
	sm.set_shader_parameter("zemin", g["yer_sekme"])
	sm.set_shader_parameter("golge_m", float(g["golge_m"]))
	sm.set_shader_parameter("poz", _ortam.tonemap_exposure if _ortam != null else float(g["poz"]))
	sm.set_shader_parameter("son", 1.0 if _ortam == null or _ortam.glow_enabled or _ortam.adjustment_enabled else 0.0)
	if aile == "zemin":
		sm.set_shader_parameter("gunes", yon)
		sm.set_shader_parameter("isik_var", 1.0)
		return
	sm.set_shader_parameter("gun_yon", yon)
	sm.set_shader_parameter("kandil", {"aksam": 0.4, "gece": 1.0}.get(_kip, 0.0))
