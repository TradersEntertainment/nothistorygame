extends Node
## Kara suru dilimleri: diskteki kayıttan serilen dilim (level/kurulu_kayit.gd) örülenin bit bit aynısı mı; bir karede en çok kaç ms.
## Koşu: bash arac/bassiz.sh res://tests/_cevre/hiz_sur.tscn
const ES := preload("res://scripts/world/ist/eski_sur.gd")
const Kayit := preload("res://scripts/level/kurulu_kayit.gd")

var _hata := 0


func _ready() -> void:
	SiegeField.world_on = true
	for f in DirAccess.get_files_at(Kayit.DIR):
		if f.begins_with(ES.KAYIT_AD) or f.begins_with(ES.PENCERE_AD):
			DirAccess.remove_absolute(Kayit.DIR + f)
	var kok := Node3D.new()
	add_child(kok)
	ES.EskiKapi.hazirla("blachernae")
	var dl: Array = ES.dilimler(true)
	for i in dl.size():
		var d: Dictionary = (dl[i] as Dictionary).duplicate()
		d["i"] = i
		d["lod"] = 1
		_dene(kok, d)
	for i in [4, 5, 10]:      # tam ayrıntılı dilim (oynanış alanının dibi; yüklemede kurulur)
		var d: Dictionary = (dl[i] as Dictionary).duplicate()
		d["i"] = i
		d["lod"] = 0
		_dene(kok, d)
	for p in 13:
		_pencere(kok, dl[2], Vector2(-1e9 if p == 0 else -42.0 + 7.0 * p, 1e9 if p == 12 else -42.0 + 7.0 * (p + 1)))
	print("AUTOTEST %s hata=%d" % ["PASS" if _hata == 0 else "FAIL", _hata])
	get_tree().quit(_hata)


func _dene(kok: Node3D, d: Dictionary) -> void:
	var ad := "dilim %d lod%d %s L=%.0f" % [d["i"], d["lod"], d["id"], float(d["L"])]
	var d2 := d.duplicate()
	var t := Time.get_ticks_usec()
	ES.dilim_kur(kok, d)
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	ES.SOKAK.onbellek_bekle()
	if not ES._kayit_oku(kok, d2):
		_hata += 1
		print("OLC %s kur=%.1f ms · KAYIT OLMADI: %s" % [ad, ms, Kayit.neden])
	else:
		t = Time.get_ticks_usec()
		var s: Kayit.Serim = ES._serim_ac(kok, d2)
		var bek := (Time.get_ticks_usec() - t) / 1000.0
		var en := _ser(s)
		t = Time.get_ticks_usec()
		ES._serim_bitti(d2, s.kok)
		_kiyas("%s kur=%.1f ms · oku=%.1f %s son=%.1f" % [ad, ms, bek, en, (Time.get_ticks_usec() - t) / 1000.0], d["host"], d2["host"])
		(d2["host"] as Node).free()
	(d["host"] as Node).free()


func _ser(s: Kayit.Serim) -> String:
	var adim := 0
	var en := 0
	var top := 0
	while true:
		var ta := Time.get_ticks_usec()
		var son := s.adim(ES.SERIM_US)
		var u := Time.get_ticks_usec() - ta
		en = maxi(en, u)
		top += u
		adim += 1
		if son:
			break
	return "ser=%.1f adim=%d en=%.1f" % [top / 1000.0, adim, en / 1000.0]


func _pencere(kok: Node3D, d0: Dictionary, pen: Vector2) -> void:
	var d := d0.duplicate()
	d["lod"] = 1
	var h: Array[Node3D] = []
	var ms: Array = []
	for k in 2:
		var n := Node3D.new()
		n.position = Vector3(float(d["xc"]), 0.0, ES.ZC)
		kok.add_child(n)
		h.append(n)
		var p := ES.Pencere.new(n, d, pen)
		var en := 0
		while true:
			var t := Time.get_ticks_usec()
			var son := p.adim()
			en = maxi(en, Time.get_ticks_usec() - t)
			if son:
				break
			OS.delay_msec(1)
		ms.append(en / 1000.0)
		ES.SOKAK.onbellek_bekle()
	_kiyas("pencere %s ornek_en=%.1f ms kayittan_en=%.1f ms" % [pen, ms[0], ms[1]], h[0], h[1])
	for n in h:
		n.free()


## İki ağaç düğüm düğüm: sınıf, yer, görünürlük, ağın yüzey dizileri, malzemenin değerleri, işaretler. "" = aynı
func _derin(a: Node, b: Node) -> String:
	var yol := String(a.name)
	if a.get_class() != b.get_class() or a.get_script() != b.get_script():
		return yol + " sınıf"
	if a.get_child_count() != b.get_child_count():
		return "%s çocuk %d/%d" % [yol, a.get_child_count(), b.get_child_count()]
	var ma := a.get_meta_list()
	var mb := b.get_meta_list()
	ma.sort()
	mb.sort()
	if ma != mb:
		return "%s işaret %s/%s" % [yol, ma, mb]
	if a is Node3D and ((a as Node3D).transform != (b as Node3D).transform or (a as Node3D).visible != (b as Node3D).visible):
		return "%s yer %s/%s" % [yol, (a as Node3D).transform, (b as Node3D).transform]
	if a is GeometryInstance3D:
		for q in ["cast_shadow", "visibility_range_begin", "visibility_range_end", "layers"]:
			if a.get(q) != b.get(q):
				return "%s %s" % [yol, q]
		if _mal(a.material_override) != _mal(b.material_override):
			return yol + " malzeme"
	if a is MeshInstance3D and (a as MeshInstance3D).mesh != (b as MeshInstance3D).mesh:
		var x := (a as MeshInstance3D).mesh
		var y := (b as MeshInstance3D).mesh
		if x == null or y == null or x.get_surface_count() != y.get_surface_count():
			return yol + " ağ"
		for i in x.get_surface_count():
			if var_to_bytes(x.surface_get_arrays(i)) != var_to_bytes(y.surface_get_arrays(i)) or _mal(x.surface_get_material(i)) != _mal(y.surface_get_material(i)):
				return "%s ağ yüzeyi %d" % [yol, i]
	for i in a.get_child_count():
		var r := _derin(a.get_child(i), b.get_child(i))
		if r != "":
			return yol + "/" + r
	return ""


func _mal(m: Material) -> String:
	if m == null:
		return ""
	var l := [m.get_class()]
	for q: Dictionary in m.get_property_list():
		if int(q["usage"]) & PROPERTY_USAGE_STORAGE and not String(q["name"]).begins_with("resource_"):
			l.append(m.get(q["name"]))
	return str(l)


func _kiyas(ad: String, a: Node3D, b: Node3D) -> void:
	for h in [a, b]:
		for c in h.find_children("SurGeceIzle", "", true, false):
			c.free()
	var adlar := ES._adlar()
	for k: String in ES.SurDoku._mats:
		adlar["sur " + k] = func() -> Material: return ES.SurDoku._mats[k]
	var ka := Kayit.al(a.get_child(0), adlar)
	var na := Kayit.neden
	var kb := Kayit.al(b.get_child(0), adlar)
	if ka.is_empty() and kb.is_empty() and na.begins_with("betikli ya da hazır sahne"):
		print("OLC %s · %s: kaydedilmez, her seferinde örülür" % [ad, na])
		return
	var ayni := not ka.is_empty() and var_to_bytes(ka) == var_to_bytes(kb)
	var tarif := 0
	for e: Array in ka.get("d", []):
		tarif += int(e[1] == "")
	if ayni and tarif > 0:      # kurucusuyla yazılan parçalar düğüm düğüm karşılaştırılır
		Kayit.neden = _derin(a.get_child(0), b.get_child(0))
		ayni = Kayit.neden == ""
		ad += " · tarifli parça=%d" % tarif
	if not ayni:
		_hata += 1
	var z := var_to_bytes(ka).compress(FileAccess.COMPRESSION_ZSTD).size() / 1024
	print("OLC %s · dugum=%d kaynak=%d %d KB · ayni=%s %s" % [ad, ka.get("d", []).size(), ka.get("k", []).size(), z, ayni, "" if ayni else na + Kayit.neden])
