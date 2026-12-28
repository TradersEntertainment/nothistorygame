extends RefCounted
## KURULU KAYIT: kurulması pahalı, sonucu hep aynı olan DURAĞAN alt ağacın (sur dilimi, uzak yapı) düz veri kaydı. Bir kez kurulur, diske
## yazılır; sonraki açılışlarda dosya iş parçacığında okunur, ağlar orada hazırlanır, ana iş parçacığı düğümleri kareye bölerek ekler.
##   var k := Kayit.al(kok, adlar)                       # {} = kayda sığmayan bir şey var (nedeni `neden`): çağıran eski yolla kurmayı sürdürür
##   Kayit.yaz("sur", imza, k)                           # arkada; dosya user://ist_onbellek/kur/ altında (paketle gelen: HAZIR klasörü)
##   var o := Kayit.Okuma.new("sur", imza);  o.hazir()   # iş parçacığında okur;  o.kayit() (yoksa {})
##   var s := Kayit.Serim.new(o.kayit(), ust, adlar);  s.adim(2000)  # en çok ~2 ms çalışır, bitince true; s.kok = kurulan ağaç
## adlar: {"etek": Callable() -> Resource}: kodla üretilen ORTAK malzemeler ve dokular; kayda yalnız adı yazılır. Props.mat malzemeleri,
## Props.bake_static'in birleştirdikleri ve düz StandardMaterial3D'ler kendiliğinden tanınır; adı verilmemiş gölgelendirici malzemesi kayda
## sığmaz (ortak değerleri sonradan değişebilir). Ağlar motorun kendi yüzey verisiyle saklanır (bit bit aynı).
## Betikli ya da hazır modelli parça (merdiven, kazan): Kayit.tarifli(ust, "res://…gd", "kazan", [yer, …]) ile kurulursa kayda ağı değil
## kurucusu yazılır; serimde aynı durağan işlev(ust, …) yeniden çağrılır.

const Ben := preload("res://scripts/level/kurulu_kayit.gd")      # iç sınıflar dış işlevleri buradan çağırır
const DIR := "user://ist_onbellek/kur/"
const HAZIR := "res://assets/onbellek/kur/"      # paketle gelen kayıtlar (varsa önce buraya bakılır)
const SAKLA := 400                               # klasörde en çok bu kadar dosya; eskiyen silinir
const SURUM := 1
const ATLA := ["script", "owner", "name", "multiplayer", "unique_name_in_owner", "scene_file_path", "position", "rotation", "rotation_degrees", "quaternion", "basis",
	"scale", "rotation_edit_mode", "rotation_order", "global_transform", "global_position", "global_basis", "global_rotation", "global_rotation_degrees",
	"resource_local_to_scene", "resource_path", "resource_name", "resource_scene_unique_id"]

const TARIF := "kur_tarif"
const TARIF_NO := "kur_tarif_no"

static var neden := ""


## islev(ust, …deger) -> Node: ust'e eklediği düğümü döndürür; sonucu yalnız düz değerlere bağlı olmalı
static func tarifli(ust: Node, betik: String, islev: String, deger: Array) -> Node:
	var n: Node = (load(betik) as GDScript).callv(islev, [ust] + deger)
	if n != null:
		n.set_meta(TARIF, [betik, islev, deger])
		var l := n.find_children("*", "", true, false)
		for i in l.size():
			l[i].set_meta(TARIF_NO, i)      # sonradan başka ağa katılıp silinen parça serimde de silinsin
	return n


# ---------------------------------------------------------------- kayıt

static func al(kok: Node, adlar := {}) -> Dictionary:
	neden = ""
	var sira: Array = [kok]
	while not sira.is_empty():      # ağları okumadan önce: ucuz eleme
		var n: Node = sira.pop_back()
		if n.has_meta(TARIF):
			continue
		if n.get_script() != null or n.scene_file_path != "":
			neden = "betikli ya da hazır sahne: %s" % n.name
			return {}
		sira.append_array(n.get_children())
	var b := {"d": [], "k": [], "_i": {}, "_ad": {}, "_pr": {}, "_dk": {}}
	for a: String in adlar:
		b["_ad"][(adlar[a] as Callable).call()] = a
	for key: String in Props._materials:
		var m: StandardMaterial3D = Props._materials[key]
		if key.count("|") == 4:      # Props.mat'ın kendi anahtarı; ötekiler (emaye, cam…) düz malzeme gibi yazılır
			b["_pr"][m] = key
		if m.albedo_texture != null and m.has_meta("desen"):
			b["_dk"][m.albedo_texture] = String(m.get_meta("desen"))
	if not _dugum(kok, -1, b):
		return {}
	return {"surum": SURUM, "d": b["d"], "k": b["k"]}


static func _dugum(n: Node, ust: int, b: Dictionary) -> bool:
	if n.is_queued_for_deletion():
		return true
	if n.has_meta(TARIF):
		return _tarif(n, ust, b)
	var oz := {}
	for q: Dictionary in n.get_property_list():
		if not (int(q["usage"]) & PROPERTY_USAGE_STORAGE) or q["name"] in ATLA:
			continue
		var v: Variant = n.get(q["name"])
		if v == ClassDB.class_get_property_default_value(n.get_class(), q["name"]):
			continue
		if q["name"] == "transform" and v == Transform3D.IDENTITY:
			continue
		var y: Variant = _deger(v, b)
		if y == null:
			neden = "%s.%s: %s" % [n.name, q["name"], neden]
			return false
		oz[q["name"]] = y
	for g: StringName in n.get_groups():
		if not String(g).begins_with("_"):
			oz["@grup"] = (oz.get("@grup", []) as Array) + [String(g)]
	var ad := String(n.name)
	var no: int = b["d"].size()
	b["d"].append([ust, n.get_class(), "" if ad.begins_with("@") else ad, oz])
	for c in n.get_children():
		if not _dugum(c, no, b):
			return false
	return true


static func _tarif(n: Node, ust: int, b: Dictionary) -> bool:
	var t: Array = n.get_meta(TARIF)
	var kalan := PackedInt32Array()
	for c in n.find_children("*", "", true, false):
		if c.has_meta(TARIF_NO):
			kalan.append(int(c.get_meta(TARIF_NO)))
	kalan.sort()
	var im := {}
	for a in n.get_meta_list():
		if String(a) != TARIF:
			im[String(a)] = n.get_meta(a)
	if _nesneli(t[2]) or _nesneli(im):
		neden = "tarifte nesne: %s" % n.name
		return false
	var ad := String(n.name)
	b["d"].append([ust, "", "" if ad.begins_with("@") else ad, {"tarif": t, "kalan": kalan, "im": im}])
	return true


## Düz değer → [değer]; kaynak → ["#", sıra]; tanınmayan → null
static func _deger(v: Variant, b: Dictionary) -> Variant:
	if v == null:
		return [null]
	if v is Object:
		if not v is Resource:
			neden = "nesne " + (v as Object).get_class()
			return null
		var i := _kaynak(v, b)
		return null if i < 0 else ["#", i]
	if v is Array or v is Dictionary:
		if _nesneli(v):
			neden = "içinde nesne olan dizi"
			return null
	return [v]


static func _nesneli(v: Variant) -> bool:
	if v is Array:
		return (v as Array).any(_nesneli)
	if v is Dictionary:
		return (v as Dictionary).values().any(_nesneli)
	return v is Object


## Kaynak kaydının sırası (paylaşılan kaynak bir kez): malzeme reçetesi, ağın yüzey verisi, dosya yolu ya da özellik özellik
static func _kaynak(r: Resource, b: Dictionary) -> int:
	if b["_i"].has(r):
		return b["_i"][r]
	var e: Array = []
	if r is Material:
		e = _recete(r, b)
		if e.is_empty() and not r is StandardMaterial3D:
			return -1
	if not e.is_empty():
		pass
	elif b["_ad"].has(r):
		e = ["ad", b["_ad"][r]]
	elif b["_dk"].has(r):
		e = ["desen", b["_dk"][r]]
	elif r.has_meta(TARIF):      # kodla üretilen ortak doku: üreten işlev kendi tarifini üstüne yazmış (GModel._soluk_doku)
		e = ["tarif", r.get_meta(TARIF)]
	elif r.resource_path != "" and not r.resource_path.contains("::") and not r.resource_path.begins_with("local"):
		e = ["yol", r.resource_path]
	elif r is Texture or r is Shader or r.get_script() != null:
		neden = "kayda sığmayan kaynak %s %s" % [r.get_class(), r.get_size() if r is Texture2D else ""]
	else:
		var oz := {}
		for q: Dictionary in r.get_property_list():
			var ad: String = q["name"]
			if not (int(q["usage"]) & PROPERTY_USAGE_STORAGE) or ad in ATLA:
				continue
			var v: Variant = r.get(ad)
			if ad == "_surfaces":
				var l: Array = []
				for y: Dictionary in v:
					var y2 := y.duplicate()
					if y2.get("material") != null:
						var mi := _kaynak(y2["material"], b)
						if mi < 0:
							return -1
						y2["material"] = mi
					l.append(y2)
				oz[ad] = l
				continue
			if v == ClassDB.class_get_property_default_value(r.get_class(), ad):
				continue
			var d: Variant = _deger(v, b)
			if d == null:
				return -1
			oz[ad] = d
		e = ["oz", r.get_class(), oz]
	if e.is_empty():
		return -1
	b["k"].append(e)
	b["_i"][r] = b["k"].size() - 1
	return b["k"].size() - 1


static func _recete(m: Material, b: Dictionary) -> Array:
	if b["_ad"].has(m):
		return ["ad", b["_ad"][m]]
	if b["_pr"].has(m):
		var a := String(b["_pr"][m]).split("|")
		var s := m as StandardMaterial3D
		return ["props", Color.html(a[0]) if a[3] == "wood" else s.albedo_color, float(a[1]), a[2] == "true", a[3], a[4] == "true"]
	if m is StandardMaterial3D:
		var desen := String(m.get_meta("desen", ""))
		if _ayni(m, _pismis(desen)):
			return ["pismis", desen]
	if m.resource_path != "" and not m.resource_path.contains("::"):
		return ["yol", m.resource_path]
	neden = "tanınmayan malzeme %s %s" % [m.get_class(), (m as ShaderMaterial).shader.resource_path if m is ShaderMaterial and (m as ShaderMaterial).shader else ""]
	return []


## Props.bake_static'in o desen için ürettiği malzemenin aynısı
static func _pismis(desen: String) -> StandardMaterial3D:
	var a := Props.mat(Color.WHITE, 0.0, false, desen)
	var m := a.duplicate() as StandardMaterial3D
	m.albedo_color = Color.WHITE
	if a.albedo_texture != null and not a.uv1_triplanar:
		m.vertex_color_is_srgb = true
	m.vertex_color_use_as_albedo = true
	return m


static func _ayni(x: Material, y: Material) -> bool:
	for q: Dictionary in x.get_property_list():
		if int(q["usage"]) & PROPERTY_USAGE_STORAGE and not q["name"] in ATLA and x.get(q["name"]) != y.get(q["name"]):
			return false
	return x.get_meta_list() == y.get_meta_list()


# ---------------------------------------------------------------- dosya

static func _yol(ad: String, imza: String) -> String:
	return "%s_%s.bin" % [ad, imza]


static func var_mi(ad: String, imza: String) -> bool:
	return FileAccess.file_exists(HAZIR + _yol(ad, imza)) or FileAccess.file_exists(DIR + _yol(ad, imza))


## Arkada yazar: geçici ada, bitince yerine (yarım dosya okunmaz). veri: al()'ın döndürdüğü, bir daha değiştirilmez
static func yaz(ad: String, imza: String, veri: Dictionary) -> void:
	if veri.is_empty():
		return
	DirAccess.make_dir_recursive_absolute(DIR)
	load("res://scripts/world/ist/sokak.gd").arka_yaz(DIR + _yol(ad, imza), veri)
	_buda()


static func _buda() -> void:
	var l: Array = []
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".bin"):
			l.append([FileAccess.get_modified_time(DIR + f), f])
	l.sort()
	for i in maxi(0, l.size() - SAKLA):
		DirAccess.remove_absolute(DIR + String(l[i][1]))


## Dosya okuma ve ağ hazırlama, iş parçacığında
class Okuma extends RefCounted:
	var _is := -1
	var _kutu := [{}]

	## acele: yüklemede hemen beklenecek kayıt; iş parçacığı sırasında öne geçer
	func _init(ad: String, imza: String, acele := false) -> void:
		var y := HAZIR + Ben._yol(ad, imza)
		if not FileAccess.file_exists(y):
			y = DIR + Ben._yol(ad, imza)
		var k := _kutu
		_is = WorkerThreadPool.add_task(func() -> void:
			var f := FileAccess.open_compressed(y, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
			var v: Variant = f.get_var(false) if f else null
			if v is Dictionary and int((v as Dictionary).get("surum", 0)) == SURUM:
				Ben._aglar(v)
				k[0] = v, acele, "kurulu_kayit")

	func hazir() -> bool:
		return _is < 0 or WorkerThreadPool.is_task_completed(_is)

	## Beklemeden alınabilsin diye önce hazir() sorulur; sorulmadıysa bitene dek bekler
	func kayit() -> Dictionary:
		while not hazir():
			LoadingScreen.nabiz("kurulu_kayit")
			OS.delay_usec(200)
		if _is >= 0:
			WorkerThreadPool.wait_for_task_completion(_is)
			_is = -1
		return _kutu[0]

	func _notification(ne: int) -> void:
		if ne == NOTIFICATION_PREDELETE and _is >= 0:
			WorkerThreadPool.wait_for_task_completion(_is)


## Malzemesiz ağlar (iş parçacığında): yüzey verisi olduğu gibi yüklenir
static func _aglar(v: Dictionary) -> void:
	for e: Array in v["k"]:
		if e[0] == "oz" and e[1] == "ArrayMesh":
			e.append(_ag(e[2]))


static func _ag(oz: Dictionary) -> ArrayMesh:
	var m := ArrayMesh.new()
	var l: Array = []
	for y: Dictionary in oz.get("_surfaces", []):
		var y2 := y.duplicate()
		y2.erase("material")
		l.append(y2)
	m.set("_surfaces", l)
	return m


# ---------------------------------------------------------------- serim

class Serim extends RefCounted:
	var kok: Node
	var _d: Array
	var _k: Array
	var _hz: Array = []      # kaynak sırası → kurulan kaynak
	var _n: Array = []       # düğüm sırası → düğüm
	var _ust: Node
	var _adlar: Dictionary

	func _init(kayit: Dictionary, ust: Node, adlar := {}) -> void:
		_d = kayit["d"]
		_k = kayit["k"]
		_hz.resize(_k.size())
		_ust = ust
		_adlar = adlar

	## En çok `us` mikrosaniye (en az bir düğüm); hepsi bitince true. us <= 0: hepsini bitirir
	func adim(us := 0) -> bool:
		var t := Time.get_ticks_usec()
		while _n.size() < _d.size():
			_dugum(_d[_n.size()])
			if us > 0 and Time.get_ticks_usec() - t > us:
				break
			if us <= 0:
				LoadingScreen.nabiz("kurulu_kayit")
		return _n.size() >= _d.size()

	func _tarif(e: Array) -> void:
		var o: Dictionary = e[3]
		var t: Array = o["tarif"]
		var n := Ben.tarifli(_ust if int(e[0]) < 0 else _n[int(e[0])], t[0], t[1], t[2])
		if n != null:
			for c in n.find_children("*", "", true, false):
				if is_instance_valid(c) and not (o["kalan"] as PackedInt32Array).has(int(c.get_meta(TARIF_NO, -1))):
					c.free()
			for a: String in o["im"]:
				n.set_meta(a, o["im"][a])
			if e[2] != "":
				n.name = e[2]
		_n.append(n)
		if int(e[0]) < 0:
			kok = n

	func _dugum(e: Array) -> void:
		if e[1] == "":
			_tarif(e)
			return
		var n := ClassDB.instantiate(e[1]) as Node
		if e[2] != "":
			n.name = e[2]
		var oz: Dictionary = e[3]
		for a: String in oz:
			if a == "@grup":
				for g: String in oz[a]:
					n.add_to_group(g)
			else:
				n.set(a, _al(oz[a]))
		_n.append(n)
		if int(e[0]) < 0:
			kok = n
			_ust.add_child(n)
		else:
			(_n[int(e[0])] as Node).add_child(n)

	func _al(v: Array) -> Variant:
		return _kaynak(int(v[1])) if v.size() == 2 else v[0]

	func _kaynak(i: int) -> Resource:
		if _hz[i] != null:
			return _hz[i]
		var e: Array = _k[i]
		var r: Resource
		match String(e[0]):
			"ad":
				r = (_adlar[e[1]] as Callable).call()
			"props":
				r = Props.mat(e[1], e[2], e[3], e[4], e[5])
			"pismis":
				r = Ben._pismis(e[1])
			"desen":
				r = Props.mat(Color.WHITE, 0.0, false, e[1]).albedo_texture
			"yol":
				r = load(e[1])
			"tarif":
				r = (load(e[1][0]) as GDScript).callv(e[1][1], e[1][2])
			_:
				var oz: Dictionary = e[2]
				if e[1] == "ArrayMesh":
					r = e[3] if e.size() > 3 else Ben._ag(oz)
					var l: Array = oz.get("_surfaces", [])
					for s in l.size():
						if (l[s] as Dictionary).get("material") != null:
							(r as ArrayMesh).surface_set_material(s, _kaynak(int(l[s]["material"])))
				else:
					r = ClassDB.instantiate(e[1]) as Resource
				for a: String in oz:
					if a != "_surfaces":
						r.set(a, _al(oz[a]))
		_hz[i] = r
		return r
