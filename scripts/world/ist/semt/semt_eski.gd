extends RefCounted
## SEMT yer dizicisi, ESKİ DÜNYA (World1453; ordugâh, Galata, Haliç, Ayasofya bölümleri) (kanca-1a, yazan S1).
##   const SemtEski := preload("res://scripts/world/ist/semt/semt_eski.gd")
##   SemtEski.kur(f, bolge, bolum)     World1453.build çağırır (IstSehir.attach'tan sonra)
## Yalnız "eski": true ya da "bolge" yazılı kayıtlar. Yer CityGeo.real_to_world bükmesiyle ("bolge" + "yerel" yazılıysa bölümün
## kendi yerelinden); yön, bükmenin o noktadaki 5 m ileri türevinden: parça ölçeklenmez, aynalanmaz, yalnız döner.
## Yer su ise ya da iki ayak izi kesişiyorsa kayıt atlanır: SEMTESKI SU <id> · SEMTESKI IC <id> <öbürü>. Eski çizim
## layers = 0 ile kapatılır (visible = false YASAK: ESYATEST gizli gövdeyi hayalet sayıyor); çarpışması kalır.

const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")

static var ozet := ""


## Kaydın eski dünyadaki yeri: Transform3D; bilinmeyen bölge null
static func donusum(r: Dictionary) -> Variant:
	var ol := float(r.get("olcek", 1.0))
	var don := deg_to_rad(float(r.get("donus_y", 0.0)))
	var h := func(x: float, z: float) -> float: return World1453.surface_h(x, z)
	var bolge := String(r.get("bolge", ""))
	if bolge != "":
		if not World1453.REGIONS.has(bolge):           # region() bilinmeyen adda sessizce birim dönüşüm döner
			push_error("SEMTESKI BOLGE YOK %s %s" % [r["id"], bolge])
			return null
		var y: Array = r["yerel"]
		var t: Transform3D = World1453.region(bolge) * Transform3D(Basis(Vector3.UP, deg_to_rad(float(y[3]) if y.size() > 3 else 0.0)), Vector3(y[0], y[1], y[2]))
		return Transform3D(t.basis.scaled(Vector3.ONE * ol), t.origin)
	var g := Vector2(float(r["e"]), float(r["n"]))
	var w := CityGeo.real_to_world(g)
	var ileri := Vector2(-sin(don), cos(don))           # v2'de parçanın −z yüzü (kuzey = −z): gerçek (doğu, kuzey)
	var dw := CityGeo.real_to_world(g + ileri * 5.0) - w
	var bas := Basis(Vector3.UP, atan2(-dw.x, -dw.y))
	var y0 := Kur.zemin(r, bas, w, h)
	return Transform3D(bas.scaled(Vector3.ONE * ol), Vector3(w.x, y0 + float(r.get("dy", 0.0)), w.y))


static func _suda(r: Dictionary, xf: Transform3D) -> bool:
	if bool(r.get("su", false)):                        # iskele, mendirek, gemi: suda durması istenen parça
		return false
	if World1453.is_water(xf.origin.x, xf.origin.z):
		return true
	for q: Vector2 in Kur.ayak(String(r["parca"])):
		var p := xf * Vector3(q.x, 0.0, q.y)
		if World1453.is_water(p.x, p.z):
			return true
	return false


static func _izi(r: Dictionary, xf: Transform3D) -> PackedVector2Array:
	var o := PackedVector2Array()
	for q: Vector2 in Kur.ayak(String(r["parca"])):
		var p := xf * Vector3(q.x, 0.0, q.y)
		o.append(Vector2(p.x, p.z))
	return o


static func _kesisir(a: PackedVector2Array, b: PackedVector2Array) -> bool:
	if a.is_empty() or b.is_empty():
		return false
	for k: PackedVector2Array in Geometry2D.intersect_polygons(a, b):
		var s := 0.0
		for i in k.size():
			s += k[i].cross(k[(i + 1) % k.size()])
		if absf(s) * 0.5 > 0.5:                         # yarım metrekareden küçük değme (bitişik duvar) kesişme sayılmaz
			return true
	return false


static func kur(f: Node3D, _bolge := "", bolum := "") -> void:
	ozet = ""
	if not Bayrak.var_mi():
		return
	var kok := Node3D.new()
	kok.name = "SemtEski"
	var sec := Kur.secilen(bolum, true)
	var dizim: Array = []
	var iz: Array = []
	var su := 0
	var ic := 0
	var gizle: Array = []
	for semt: String in sec:
		for r: Dictionary in sec[semt]:
			var xf = donusum(r)
			if xf == null:
				continue
			if String(r.get("bolge", "")) == "" and _alanda(f, xf):
				continue
			if _suda(r, xf):
				print("SEMTESKI SU ", r["id"])
				su += 1
				continue
			var p := _izi(r, xf)
			var obur := ""
			if not bool(r.get("ic_ice", false)):        # kemer altı, avlu içi gibi bilerek iç içe konan parça
				for e: Array in iz:
					if _kesisir(p, e[1]):
						obur = e[0]
						break
			if obur != "":
				print("SEMTESKI IC %s %s" % [r["id"], obur])
				ic += 1
				continue
			if not bool(r.get("ic_ice", false)):
				iz.append([r["id"], p])
			dizim.append([r, xf])
			gizle.append_array(r.get("gizle", []))
	f.add_child(kok)
	Kur.diz(kok, dizim)
	var oz := 0
	for o: Dictionary in Kur.ozeller():
		if o["dunya"] != "eski" or not Bayrak.acik(o["semt"]) or not Kur.bolum_uygun(o["bolum"], bolum) or (o["arsa"] and not Bayrak.arsa_acik()):
			continue
		if not Kur._kuru_var(o["betik"]):
			push_error("SEMT OZEL kur() yok " + String(o["ad"]))
			continue
		if Kit.eksik(o["semt"], o["parca"]) != "":
			continue
		var k := Node3D.new()
		k.name = String(o["ad"])
		kok.add_child(k)
		o["betik"].kur(k, bolum)
		gizle.append_array(o["gizle"])
		oz += 1
	for g: String in gizle:
		_gizle(f, g)
	kok.add_child(Kur.Isik.new())
	ozet = "SEMTESKI OZET kayit=%d ozel=%d su=%d ic=%d gizli=%d" % [dizim.size(), oz, su, ic, gizle.size()]
	print(ozet)


## Landmarks1453.build sorar: açık semtlerin eski dünya kayıtlarının "gizle" ettiği eser anahtarları (quay_venice, harbor_theodosius,
## cistern …). O eserler Dressing'in birleşik ağındadır, sonradan kapatılamaz: kurulurken sessiz geçilir, katı kutuları kalır.
static func anahtarlar(f: Node) -> Dictionary:
	var o := {}
	if not Bayrak.var_mi():
		return o
	var bolum := CityLife.chapter_of(f)
	var sec := Kur.secilen(bolum, true)
	for semt: String in sec:
		for r: Dictionary in sec[semt]:
			for g: String in r.get("gizle", []):
				o[g] = true
	for z: Dictionary in Kur.ozeller():
		if z["dunya"] == "eski" and Bayrak.acik(z["semt"]) and Kur.bolum_uygun(z["bolum"], bolum) and (not z["arsa"] or Bayrak.arsa_acik()) \
				and Kit.eksik(z["semt"], z["parca"]) == "":
			for g: String in z["gizle"]:
				o[g] = true
	return o


## Eski dünyanın uzak silueti (yedi tepe): S3'ün betiği varsa ve "Ufuk" semti açıksa o. Sözleşme:
##   static func tepe(k: MeshKit, no: int, dip: Vector3, r: float, H: float, free: Callable) -> void
## k: bütün siluetin birleşik ağı (tek çizim; k.box, k.gable, k.dome, k.cyl), no: tepe sırası (Landmarks1453.SK_HILLS), dip: tepenin
## dibi, r: yarıçap, H: yükseklik. free(x, z, pay) false dönen noktaya bir şey konmaz (bölümün kendi alanı).
const TEPE := "res://scripts/world/ist/semt/ufuk_tepe.gd"

static func tepe_betigi() -> GDScript:
	if not Bayrak.acik("Ufuk") or not ResourceLoader.exists(TEPE):
		return null
	return load(TEPE) as GDScript


## Bölümün kendi oynanış alanına (keep) kayıt konmaz; "bolge" yazılı kayıt bilerek oradadır
static func _alanda(f: Node3D, xf: Transform3D) -> bool:
	for k: Rect2 in (f.get("keep") if f.get("keep") != null else []):
		if k.has_point(Vector2(xf.origin.x, xf.origin.z)):
			return true
	return false


## Eski dünyada eser IstSehir öğesiyse onun kaydından, değilse düğüm adından kapatılır
static func _gizle(f: Node3D, id: String) -> void:
	Kur.gizli[id] = true
	if Landmarks1453.DATA.any(func(e: Array) -> bool: return String(e[0]) == id):
		return                                           # Landmarks1453.build zaten sessiz geçti (anahtarlar)
	if IstSehir.active != null and is_instance_valid(IstSehir.active) and f.is_ancestor_of(IstSehir.active):
		for it: Dictionary in IstSehir.active.items:
			if String(it["id"]) == id:
				Kur.gizle_uygula(it)
				return
	var n := f.find_child(id, true, false)
	if n == null:
		push_error("SEMTESKI GIZLE bulunamadı " + id)
		return
	Kur.cizimi_kapat(n)
