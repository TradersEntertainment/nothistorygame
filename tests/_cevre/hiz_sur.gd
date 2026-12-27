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
		d["lod"] = 1      # tam ayrıntılılar (lod 0) kaydedilmez, yüklemede örülür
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
		print("OLC %s · hazır model var: kaydedilmez, her seferinde örülür" % ad)
		return
	var ayni := not ka.is_empty() and var_to_bytes(ka) == var_to_bytes(kb)
	if not ayni:
		_hata += 1
	var z := var_to_bytes(ka).compress(FileAccess.COMPRESSION_ZSTD).size() / 1024
	print("OLC %s · dugum=%d kaynak=%d %d KB · ayni=%s %s" % [ad, ka.get("d", []).size(), ka.get("k", []).size(), z, ayni, "" if ayni else na + Kayit.neden])
