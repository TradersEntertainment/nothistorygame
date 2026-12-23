extends Node3D
## SEMT kancası (1a.4): v2 şehrinin BÜTÜN çarpışması, satır satır. Hücreler sırayla açılıp hemen boşaltılır (hepsi birden belleğe
## sığmaz). Satır = tür | şekil ve ölçü (mm) | yer (mm) | dönüş (mrad); semt adı satıra ve karmaya GİRMEZ (ad değişince karma
## değişmesin). Semt sayımı ayrı satırlarda.
##   godot --headless --path . res://tests/_ist/semt_carp.tscn [-- --once=<dosya> --yaz=<dosya> --semt=… --semt-arsa=1 --semt-yer=1]
## Çıktı: SEMTCARP <semt> carp=N · SEMTCARP OZET carp=… karma=…  (--once varsa: eklenen= silinen= degisen= ve ilk 12 fark)
## degisen: eski yerinin 1 m yakınında, aynı türden yeni bir satır duran satır. --yaz: satırları sıkıştırılmış yazar (karşılaştırma tabanı).

const DokuS := preload("res://scripts/world/ist/mahalle_doku.gd")

var satir := PackedStringArray()
var semt_say := {}
var tur_say := {}
var _arg := {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		_arg[kv[0]] = kv[1] if kv.size() == 2 else "1"
	_kos.call_deferred()


static func _mm(v: Vector3) -> String:
	return "%d,%d,%d" % [roundi(v.x * 1000.0), roundi(v.y * 1000.0), roundi(v.z * 1000.0)]


static func _sekil(sh: Shape3D) -> String:
	if sh is BoxShape3D:
		return "k:" + _mm((sh as BoxShape3D).size)
	if sh is ConvexPolygonShape3D:
		var p := (sh as ConvexPolygonShape3D).points
		var s := ""
		for q in p:
			s += _mm(q) + ";"
		return "d:%d:%s" % [p.size(), s.md5_text().left(8)]
	if sh is ConcavePolygonShape3D:
		var f := (sh as ConcavePolygonShape3D).get_faces()
		var s2 := ""
		for q in f:
			s2 += _mm(q) + ";"
		return "u:%d:%s" % [f.size() / 3, s2.md5_text().left(8)]
	if sh is CylinderShape3D:
		return "s:%d,%d" % [roundi((sh as CylinderShape3D).radius * 1000.0), roundi((sh as CylinderShape3D).height * 1000.0)]
	if sh is SphereShape3D:
		return "y:%d" % roundi((sh as SphereShape3D).radius * 1000.0)
	if sh is CapsuleShape3D:
		return "p:%d,%d" % [roundi((sh as CapsuleShape3D).radius * 1000.0), roundi((sh as CapsuleShape3D).height * 1000.0)]
	return sh.get_class()


func _satir(tur: String, sh: Shape3D, t: Transform3D) -> void:
	# Dönüş: Euler açısı ±180'de iki yazılışlıdır; tabanın iki ekseni yazılır (tek anlamlı, ölçeği de taşır)
	satir.append("%s|%s|%s|%s|%s" % [tur, _sekil(sh), _mm(t.origin), _mm(t.basis.x), _mm(t.basis.z)])
	tur_say[tur] = int(tur_say.get(tur, 0)) + 1
	var m := IstGeo.mahalle(t.origin.x, t.origin.z)
	var ad := String(m.get("ad", "")) if m is Dictionary else str(m)
	semt_say[ad] = int(semt_say.get(ad, 0)) + 1


func _dok(kok: Node, tur: String) -> void:
	var l := kok.find_children("*", "CollisionShape3D", true, false)
	for c: CollisionShape3D in l:
		if c.shape == null or c.shape is HeightMapShape3D:
			continue
		var t := c.transform
		var p := c.get_parent()
		while p is Node3D and p != _dunya:
			t = (p as Node3D).transform * t
			p = p.get_parent()
		_satir(tur, c.shape, t)

var _dunya: Node3D


func _kos() -> void:
	var t0 := Time.get_ticks_msec()
	_dunya = IstDunya.build(self)
	_dur(_dunya)
	var s := IstSehir.active
	print("SEMTCARP kurulum ms=%d bellek_mb=%d" % [Time.get_ticks_msec() - t0, OS.get_static_memory_usage() / 1048576])
	# eserler ve sur dilimleri: yakın katman kurulur, dökülür, silinir
	for it: Dictionary in s.items:
		if it["have"][0] == null:
			s._build(it, 0)
		var n: Node = it["have"][0]
		if n != null:
			_dok(n, "eser" if not it.has("hat") else "hat")
			it["have"][0] = null
			n.free()
	print("SEMTCARP eser=%d ms=%d bellek_mb=%d" % [satir.size(), Time.get_ticks_msec() - t0, OS.get_static_memory_usage() / 1048576])
	# açılışta ağaçta duran öbür gövdeler (çatı yolları, basamaklar, ordugâh, gemiler, semt yapıları)
	_dok(_dunya, "sabit")
	for c: Dictionary in s._cells0:
		if c["col"] != null:
			c["col"].free()
			c["col"] = null
		c["up"] = true
		s._cell_col(c)
		_dok(c["col"], "ev")
		c["col"].free()
		c["col"] = null
		c["up"] = false
	print("SEMTCARP ev sonu=%d ms=%d" % [satir.size(), Time.get_ticks_msec() - t0])
	var d := IstMahalleDoku.aktif as IstMahalleDoku
	if d != null:
		for ck: Vector2i in d._cells:
			var cd: Dictionary = d._cells[ck]
			d._is_yap([ck, 2])
			if cd["body"] != null:
				_dok(cd["body"], "oge")
				cd["body"].free()
				cd["body"] = null
			if cd["node"] != null:
				cd["node"].free()
				cd["node"] = null
			cd["durum"] = 0
		for ck: Vector2i in d._duvar_cells:
			for bx: Array in d._duvar_cells[ck]["boxes"]:
				var bs := BoxShape3D.new()
				bs.size = bx[1]
				_satir("duvar", bs, bx[0])
	var ar := IstSokak.arazi_ozeti(Rect2(-1100, -2600, 3600, 3200), 32)
	satir.append("arazi|%s" % str(ar).md5_text())
	satir.sort()
	var karma := "\n".join(satir).md5_text().left(12)
	var adlar := semt_say.keys()
	adlar.sort()
	for a: String in adlar:
		print("SEMTCARP %s carp=%d" % [a if a != "" else "(adsız)", semt_say[a]])
	print("SEMTCARP TUR ", tur_say)
	var son := "SEMTCARP OZET carp=%d karma=%s" % [satir.size(), karma]
	if _arg.has("yaz"):
		var f := FileAccess.open_compressed(_arg["yaz"], FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		f.store_string("\n".join(satir))
		f.close()
	if _arg.has("once"):
		var g := FileAccess.open_compressed(_arg["once"], FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
		if g == null:
			print("SEMTCARP HATA taban açılamadı ", _arg["once"])
		else:
			son += " " + _fark(g.get_as_text().split("\n", false))
	print("SEMTCARP ms=%d bellek_mb=%d" % [Time.get_ticks_msec() - t0, OS.get_static_memory_peak_usage() / 1048576])
	print(son)
	get_tree().quit()


## Akış ve yaşam dursun: sınama sırasında hiçbir hücre kendiliğinden kurulmasın
func _dur(n: Node) -> void:
	n.process_mode = Node.PROCESS_MODE_DISABLED


func _fark(eski: PackedStringArray) -> String:
	var a := {}
	for s: String in eski:
		a[s] = int(a.get(s, 0)) + 1
	var ek: Array = []
	for s: String in satir:
		if int(a.get(s, 0)) > 0:
			a[s] -= 1
		else:
			ek.append(s)
	var sil: Array = []
	for s: String in a:
		for i in int(a[s]):
			sil.append(s)
	# 1 m yakınında aynı türden eklenen satır varsa "değişen"
	var yer := {}
	for i in ek.size():
		var p := _yer(ek[i])
		var h := [ek[i].get_slice("|", 0), Vector3i(floori(p.x), floori(p.y), floori(p.z))]
		if not yer.has(h):
			yer[h] = []
		yer[h].append(i)
	var alindi := {}
	var deg := 0
	var ornek: Array = []
	for s: String in sil:
		var p := _yer(s)
		var b := -1
		for dx in [0, -1, 1]:
			for dy in [0, -1, 1]:
				for dz in [0, -1, 1]:
					if b >= 0:
						continue
					for i: int in yer.get([s.get_slice("|", 0), Vector3i(floori(p.x) + dx, floori(p.y) + dy, floori(p.z) + dz)], []):
						if not alindi.has(i) and _yer(ek[i]).distance_to(p) < 1.0:
							b = i
							break
		if b >= 0:
			alindi[b] = true
			deg += 1
			if ornek.size() < 12:
				ornek.append("~ %s → %s" % [s, ek[b]])
		elif ornek.size() < 12:
			ornek.append("- " + s)
	for i in ek.size():
		if not alindi.has(i) and ornek.size() < 12:
			ornek.append("+ " + ek[i])
	for o: String in ornek:
		print("SEMTCARP FARK ", o)
	return "eklenen=%d silinen=%d degisen=%d" % [ek.size() - deg, sil.size() - deg, deg]


static func _yer(s: String) -> Vector3:
	var p := s.get_slice("|", 2).split(",")
	return Vector3(float(p[0]), float(p[1]), float(p[2])) / 1000.0 if p.size() == 3 else Vector3.ZERO
