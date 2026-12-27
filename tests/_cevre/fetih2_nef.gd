extends "res://scripts/chapter31o.gd"
## 31o'nun iskele ve nef evreleri tek başına (yıkık cadde ve Eyüp kurulmaz): düzeni hızlı sınamak için. Başsız:
##   bassiz.sh res://tests/_cevre/fetih2_nef.tscn --senaryo=<senaryo.gd> [--yalniz=nef]
## Senaryo fetih_oyna.gd'nin arayüzünü kullanır (func k(o, ch, pl)).

func _sur_kur() -> void:
	pass


func _arg(ad: String) -> String:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--%s=" % ad):
			return x.trim_prefix("--%s=" % ad)
	return ""


var evre := "nef"      # "eyup": Eyüp evresi; "nef": şerefe ve nef; "hasir": yalnız nef


func _enter_tree() -> void:
	scene_file_path = "res://scenes/chapter31o.tscn"      # bölüm adına bakan kod (camiye çevrilmiş Ayasofya) gerçek 31o'daki gibi kursun


func _run() -> void:
	await get_tree().process_frame
	if _arg("evre") != "":
		evre = _arg("evre")
	house_ok = true
	sun_ok = evre != "eyup"
	if _arg("senaryo") != "":
		var kos := "fetih2_kuru" if DisplayServer.get_name() == "headless" else "fetih_oyna"
		load("res://tests/_cevre/%s.gd" % kos).new().basla(self, player, _arg("senaryo"), "user://f2")
	if evre == "eyup":
		await _eyup_phase()
		phase = "eyup_bitti"
		print("M SONUC eyup gunes=%s" % sun_ok)
		return
	if evre == "hasir":      # dış cephe kurulmadan yalnız iç mekân
		_stage = Node3D.new()
		add_child(_stage)
	else:
		await _scaffold_phase()
	await _mats_phase()
	print("M SONUC %s sayfa=%s" % [_outcome, not _photo.is_empty()])


## fetih_oyna senaryosu içinden: açılan 31o'yu bırakır, yalnız istenen evreyi kurar (yıkık caddenin kurulması koşunun yarısını yiyordu)
static func gec(o: Node, p_evre: String) -> Node:
	var eski: Node = o.ch
	if eski.get("evre") == p_evre:      # sahne zaten tek başına açılmış
		return eski
	var agac := o.get_tree()
	eski.queue_free()
	for i in 3:
		await agac.process_frame
	var n: Node = load("res://tests/_cevre/fetih2_nef.tscn").instantiate()
	n.evre = p_evre
	agac.root.add_child(n)
	o.ch = n
	o.pl = n.player
	return n
