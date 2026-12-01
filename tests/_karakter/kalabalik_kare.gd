extends Node3D
## G25b kalabalık kareleri: Crowd'un donmuş kopyaları (modelli pişirme) yan yana; her sıranın başında aynı spec'le kurulmuş
## canlı kişi (yakın katmanla eşleşme). Önce/sonra: --gderi=0 / --gderi=1.
## xvfb-run -a godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_karakter/kalabalik_kare.tscn --
##   kareler=docs/_kanit_karakter25b/kare/kalabalik [--gderi=1] [sahne=dizi|poz]

const GDeri := preload("res://scripts/npc/g_deri.gd")

var _kam: Camera3D


func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	KumOva.kur(self)
	var dir := _arg("kareler", "docs/_kanit_karakter25b/kare/kalabalik")
	DirAccess.make_dir_recursive_absolute(dir)
	var on := "sonra" if GDeri.acik() else "once"
	_kam = Camera3D.new()
	_kam.fov = 45.0
	add_child(_kam)
	var sahne := _arg("sahne", "dizi")
	var t0 := Time.get_ticks_msec()
	if sahne == "dizi":
		var specs := [
			{"side": "O", "coat": Crowd.OTT_COATS[0], "hat": "bork", "arm": "spear"},
			{"side": "O", "coat": Crowd.OTT_COATS[1], "hat": "turban", "arm": "bow"},
			{"side": "O", "coat": Crowd.OTT_COATS[3], "hat": "helmet", "arm": "sword_shield"},
			{"side": "B", "coat": Crowd.BYZ_COATS[0], "arm": "spear"},
			{"side": "B", "coat": Crowd.BYZ_COATS[1], "arm": "bow"},
			{"side": "B", "coat": Crowd.BYZ_COATS[2], "arm": "spear_shield"},
			{"side": "C", "coat": Color("8a6a4a"), "hat": "turban"},
		]
		var items: Array = []
		for k in specs.size():
			for j in 3:
				var sp: Dictionary = (specs[k] as Dictionary).duplicate()
				if j > 0:
					sp["coat"] = (Crowd.OTT_COATS if sp["side"] != "B" else Crowd.BYZ_COATS)[(k + j * 2) % 6]
				items.append([Transform3D(Basis(Vector3.UP, PI), Vector3(-6.0 + k * 2.0, 0, -j * 1.6)), sp])
		Crowd.place(self, items)
		print("KALABALIK kurulum_ms=%d" % (Time.get_ticks_msec() - t0))
		for i in 10:
			await get_tree().process_frame
		await _cek(dir, "dizi_goz_%s" % on, Vector3(0, 1.6, -9.0), Vector3(0, 1.0, 0))
		await _cek(dir, "dizi_yakin_O_%s" % on, Vector3(-4, 1.5, -5.6), Vector3(-4, 1.0, -1.6))
		await _cek(dir, "dizi_yakin_B_%s" % on, Vector3(2, 1.5, -5.6), Vector3(2, 1.0, -1.6))
	elif sahne == "poz":
		var pozlar := ["", "sit_ground", "crouch", "kneel", "aim", "run_a", "run_m", "run_b", "doze", "dead"]
		var items: Array = []
		for k in pozlar.size():
			# G27: "dead" oyunda yere yatırılır (battle_extras._lay: kök X'te -90°, 0,13 yukarı); dik dikilince kollar iki
			# yana açık T-poz gibi görünüyordu (G25b denetimi 6)
			if pozlar[k] == "dead":
				var yat := Transform3D(Basis(Vector3.UP, PI) * Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO)
				items.append([Transform3D(yat.basis, Vector3(-9.0 + k * 2.0, 0.13, 0)),
					{"side": "O", "coat": Crowd.OTT_COATS[k % 6], "hat": "bork", "arm": "spear", "pose": pozlar[k]}])
				items.append([Transform3D(yat.basis, Vector3(-9.0 + k * 2.0, 0.13, 4.0)),
					{"side": "B", "coat": Crowd.BYZ_COATS[k % 6], "arm": "bow", "pose": pozlar[k]}])
				continue
			items.append([Transform3D(Basis(Vector3.UP, PI), Vector3(-9.0 + k * 2.0, 0, 0)),
				{"side": "O", "coat": Crowd.OTT_COATS[k % 6], "hat": "bork", "arm": "spear", "pose": pozlar[k]}])
			items.append([Transform3D(Basis(Vector3.UP, PI), Vector3(-9.0 + k * 2.0, 0, 4.0)),
				{"side": "B", "coat": Crowd.BYZ_COATS[k % 6], "arm": "spear_shield" if k % 2 == 0 else "bow", "pose": pozlar[k]}])
		Crowd.place(self, items)
		print("KALABALIK kurulum_ms=%d" % (Time.get_ticks_msec() - t0))
		for i in 10:
			await get_tree().process_frame
		await _cek(dir, "poz_goz_%s" % on, Vector3(0, 2.0, -10.0), Vector3(0, 0.6, -1))
		await _cek(dir, "poz_sol_%s" % on, Vector3(-6, 1.5, -5.0), Vector3(-6, 0.6, -1))
		await _cek(dir, "poz_sag_%s" % on, Vector3(4, 1.5, -5.0), Vector3(4, 0.6, -1))
		if _arg("yakin", "") == "1":
			for k in pozlar.size():
				var x := -9.0 + k * 2.0
				await _cek(dir, "pozO_%s_%s" % [pozlar[k] if pozlar[k] != "" else "ayakta", on], Vector3(x + 1.3, 1.0, -2.9), Vector3(x, 0.6, 0))
				await _cek(dir, "pozB_%s_%s" % [pozlar[k] if pozlar[k] != "" else "ayakta", on], Vector3(x + 1.3, 1.0, 1.1), Vector3(x, 0.6, 4.0))
	get_tree().quit()


func _cek(dir: String, ad: String, goz: Vector3, hedef: Vector3) -> void:
	_kam.global_position = goz
	_kam.look_at(hedef)
	_kam.current = true
	for i in 3:
		await get_tree().process_frame
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir.path_join(ad + ".png"))
