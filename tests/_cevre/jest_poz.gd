extends Node3D
## JEST POZLARI: kişiler yan yana; her poz (Rig.JEST_MODEL sırası) sırayla zorlanır, karşıdan ve yandan kare. Sonda söz biter: dinlenme kareleri
## godot res://tests/_cevre/jest_poz.tscn -- --out=<dizin> [--poz=11,12,13] [--tablo=<json: {"11": [on sayı]}>] [--kim=fatih,nihat2,asker_yeniceri:spear]
var out := ""
var poz: Array = [11, 12, 13, 14, 15, 16]
var kim: Array = ["fatih", "nihat2", "asker_yeniceri", "hikmet", "asker_yeniceri:spear"]
var ks: Array = []
var dene: Array = []
var cam: Camera3D


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		elif a.begins_with("--poz="): poz = Array(a.substr(6).split(",")).map(func(x): return int(x))
		elif a.begins_with("--kim="): kim = Array(a.substr(6).split(","))
		elif a.begins_with("--dene="): dene = JSON.parse_string(FileAccess.get_file_as_string(a.substr(7)))
		elif a.begins_with("--tablo="):
			var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a.substr(8)))
			for k: String in d:
				Rig.JEST_MODEL[int(k)] = d[k]
	DirAccess.make_dir_recursive_absolute(out)
	GameState.autotest = true
	KumOva.kur(self)
	cam = Camera3D.new()
	add_child(cam)
	cam.current = true
	cam.fov = 24.0
	for i in kim.size():
		var b: PackedStringArray = String(kim[i]).split(":")
		var p := Person.new({"coat": Color("7a5a3a"), "hat": "none", "seed": i * 7 + 3})
		p.set_meta("gderi_model", b[0])
		p.set_meta("no_chat", true)
		p.name = "k%d" % i
		p.position = Vector3((i - (kim.size() - 1) * 0.5) * 1.25, 0, 0)
		add_child(p)
		if b.size() > 1 and b[1] == "form":
			p.hold_item(Handover.form_model(), false, false)
		elif b.size() > 1:
			p.equip(b[1])
		ks.append(p)
	await _bekle(90)
	_yaz()
	if "--say" in OS.get_cmdline_user_args():      # ekransız: yalnız durum dökümü
		for i in 4:
			await _bekle(90)
			_yaz()
		OS.kill(OS.get_process_id())
		return
	await _cek("bos_a")
	for p in ks:
		p.talking = true
	for g: int in poz:
		Rig.KonusGovde.JEST_ZORLA = g
		await _bekle(50)
		await _cek("p%02d" % g)
	for d: Array in dene:      # [ad, poz sırası, on sayı]: aynı koşuda birkaç değer denemek için
		Rig.JEST_MODEL[int(d[1])] = d[2]
		Rig.KonusGovde.JEST_ZORLA = int(d[1])
		await _bekle(50)
		await _cek("d_" + str(d[0]))
	Rig.KonusGovde.JEST_ZORLA = -1
	for p in ks:
		p.talking = false
	await _bekle(12)
	await _cek("son_04")
	await _bekle(15)
	await _cek("son_09", true)
	await _bekle(75)
	await _cek("son_34")
	print("JESTPOZ BITTI")
	OS.kill(OS.get_process_id())


func _bekle(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _cek(ad: String, tek := false) -> void:
	for y in (1 if tek else 2):
		var a := 0.0 if y == 0 else 0.75
		cam.look_at_from_position(Vector3(sin(a) * 7.4, 1.5, cos(a) * 7.4), Vector3(0, 1.0, 0))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s_%s.jpg" % [out, ad, "on" if y == 0 else "yan"], 0.9)


func _yaz() -> void:
	for i in ks.size():
		var g = ks[i].get_node_or_null("GDeri")
		if g == null: continue
		var kol := ""
		for z: Dictionary in g._zincir:
			if z["tur"] == "kol":
				kol += " %s ik=%s tutun=%s" % [z["yan"], z.get("ik_bu", false), z.get("tutun", false)]
		print("DURUM %s yan_w=%.2f acik=%.2f ow=%.2f tur=%d tek=%s durum=%d hold=%s held=%s lock=%d hazir=%d fid=%.1f w2=%.2f an=%s armed=%s kalkan=%s pel=%s%s" % [kim[i], g._yan_w, g._yan_acik, g._fxd_ow, g._el_tur, g._tek,
			g._fxd_onde_durum, g.rig._holding, g.rig._held, g.rig.lock, g.rig.emote_hazir, g.rig._fid_left, g._w2, g._anim, ks[i].has_meta("armed"), g.rig.arm_shield, g._el_pelerinli(), kol])
