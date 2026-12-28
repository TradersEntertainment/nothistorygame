extends Node3D
## ISITMA TURU (arac/isit.sh): oyunun diske bir kez yazdığı kişi verilerini (giysi ağı, gövde profili, model ölçüleri, pişmiş kalabalık figürü)
## oyuncu görmeden doldurur. Doldurma yöntemi oyunun kendi yoludur: kişi gerçekten giyer, birkaç kare durur ve yürür; ayrı hesap yok.
##   --kadro=<i>/<n>          kadro modellerinin i. dilimi: her model, figüran boylarının hepsinde (--model=a,b: yalnız onlar)
##   --figur=<liste.json>     daha önce toplanmış kalabalık anahtarları (Crowd._meshes) yeniden pişer
##   --bolum-topla=<liste.json> --chapter=<b>   bölümü açar, istediği figürlerin anahtarlarını listeye ekler
const Cesit := preload("res://scripts/npc/g_deri_cesit.gd")
const Esleme := preload("res://scripts/npc/g_deri_esleme.gd")
const GDeri := preload("res://scripts/npc/g_deri.gd")
const ModelBellek := preload("res://scripts/npc/model_bellek.gd")

var _t0 := Time.get_ticks_msec()


func _arg(ad: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--%s=" % ad):
			return a.get_slice("=", 1)
	return ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _arg("bolum-topla") != "":
		_bolum.call_deferred()
		return
	var c := Camera3D.new()
	c.position = Vector3(0, 1.6, 7)
	add_child(c)
	c.current = true
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-45, 30, 0)
	add_child(l)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	for i in 30:
		await get_tree().process_frame
	if _arg("kadro") != "":
		await _kadro(int(_arg("kadro").get_slice("/", 0)), int(_arg("kadro").get_slice("/", 1)))
	if _arg("figur") != "":
		await _figur(_arg("figur"))
	for i in 10:
		await get_tree().process_frame
	print("ISIT bitti %.1f sn" % ((Time.get_ticks_msec() - _t0) / 1000.0))
	get_tree().quit()


## Model başına 5 kişi (BOYLAR), aralarında komşu cezası olmasın diye uzak; boy, kişinin ölçeğiyle verilir (dünya ölçeği aynı çıkar)
func _kadro(dilim: int, say: int) -> void:
	var adlar := Esleme.katalog().keys()
	adlar.sort()
	var yalniz := _arg("model").split(",", false)
	var n := 0
	var yok := PackedStringArray()
	for no in adlar.size():
		var ad: String = adlar[no]
		if no % say != dilim or not Esleme.var_mi(ad) or (not yalniz.is_empty() and not ad in yalniz):
			continue
		var t := Time.get_ticks_msec()
		var kisiler: Array[Node3D] = []
		for b in Cesit.BOYLAR.size():
			var p := Person.new({"coat": Color("6a4a3a"), "hat": "", "n": 40 + b, "child": ad in Esleme.COCUK_MODEL})
			p.set_meta("no_talk", true)
			p.set_meta("gderi_model", ad)
			p.set_meta("gderi_sabit", true)
			p.position = Vector3(b * 40.0, 0, 0)
			add_child(p)
			GDeri.hemen(p)
			var g = p.get_node_or_null("GDeri")
			if g == null or g.model == null:
				yok.append(ad)
				p.queue_free()
				break
			p.scale = Vector3.ONE * float(Cesit.BOYLAR[b]) / (float(Cesit.BOYLAR[int(Cesit._kayit[-1][4])]) if Cesit.ACIK and not Cesit._kayit.is_empty() else 1.0)
			p.position = Vector3(b * 1.1 - 2.2, 0, 0)
			kisiler.append(p)
		if kisiler.size() == Cesit.BOYLAR.size():
			for i in 6:
				await get_tree().process_frame
			kisiler[1].equip("spear")      # el ve parmak ölçüsü ilk tutuşta yapılır
			for i in 14:
				kisiler[2].position.z -= 0.02      # yürüyen kişi
				await get_tree().process_frame
			for p in kisiler:      # gövde profili (dünya ölçeği başına) ilk gerektiğinde çıkar
				p.get_node("GDeri")._sark_profil()
			ModelBellek._topla(ad)
		for p in kisiler:
			p.queue_free()
		GDeri._sahne.erase(ad)      # bütün kadro birden bellekte kalmasın
		n += 1
		await get_tree().process_frame
		if n % 10 == 0:
			print("ISIT kadro %d (%s) %d ms" % [n, ad, Time.get_ticks_msec() - t])
	print("ISIT kadro dilim %d/%d: %d model, giyilemeyen %d %s" % [dilim, say, n, yok.size(), " ".join(yok)])


## Anahtar, çağrının kendisidir: "O|renk|başlık|silah|duruş[|model][|alet özeti]", "B|renk|silah|duruş", "C|renk|başlık|duruş[|tip]"
func _figur(yol: String) -> void:
	var liste = JSON.parse_string(FileAccess.get_file_as_string(yol)) if FileAccess.file_exists(yol) else null
	if not liste is Array:
		print("ISIT figür listesi yok: ", yol)
		return
	var isler: Array = []
	for k: String in liste:
		var a := k.split("|")
		var r := Color(a[1]) if a.size() > 1 and Color.html_is_valid(a[1]) else Color.WHITE
		match a[0]:
			"O" when a.size() >= 5:
				if a[3].begins_with("tool:"):
					a.remove_at(a.size() - 1)
				isler.append(func() -> void: Crowd.ottoman(r, a[2], a[3], a[4], a[5] if a.size() > 5 else ""))
			"B" when a.size() >= 4:
				isler.append(func() -> void: Crowd.byzantine(r, a[2], a[3]))
			"C" when a.size() >= 4:
				isler.append(func() -> void: Crowd.civilian(r, a[2], a[3], a[4] if a.size() > 4 else ""))
	var t := Time.get_ticks_msec()
	for i in range(0, isler.size(), 40):
		Crowd.toplu(isler.slice(i, i + 40))
		Crowd._meshes.clear()
		await get_tree().process_frame
	print("ISIT figür %d (%d anahtar) %.1f sn" % [isler.size(), (liste as Array).size(), (Time.get_ticks_msec() - t) / 1000.0])


## Asıl açılışla bölüme girer (yukle_olc.gd gibi), perde kalkınca figür anahtarlarını listeye katar
func _bolum() -> void:
	var kok := get_tree().root
	get_parent().remove_child(self)
	kok.add_child(self)
	get_tree().current_scene = null
	var b := (load("res://scenes/main.tscn") as PackedScene).instantiate()
	kok.add_child(b)
	get_tree().current_scene = b
	var son := Time.get_ticks_msec() + 240000
	while Time.get_ticks_msec() < son:
		await get_tree().process_frame
		var s := get_tree().current_scene
		if s != null and s.scene_file_path.contains("chapter"):
			break
	await get_tree().create_timer(float(_arg("sn")) if _arg("sn") != "" else 20.0, true, false, true).timeout      # model ölçüleri 2 ve 15. saniyede yazılır
	var yol := _arg("bolum-topla")
	var eski = JSON.parse_string(FileAccess.get_file_as_string(yol)) if FileAccess.file_exists(yol) else null
	var hep := {}
	for k: String in (eski if eski is Array else []):
		hep[k] = true
	var n0 := hep.size()
	for k: String in Crowd._meshes:
		if k.get_slice("|", 0) in ["O", "B", "C"]:
			hep[k] = true
	var l := hep.keys()
	l.sort()
	var f := FileAccess.open(yol + ".%d" % OS.get_process_id(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(l, "\n"))
		f.close()
		DirAccess.rename_absolute(yol + ".%d" % OS.get_process_id(), yol)
	print("ISIT bölüm %s: %d figür anahtarı, %d yeni, %.1f sn" % [_arg("chapter"), Crowd._meshes.size(), hep.size() - n0, (Time.get_ticks_msec() - _t0) / 1000.0])
	get_tree().quit()
