extends "res://scripts/chapter15.gd"
## Bölüm 15'in 1453 atölyesi iki kez kurulur (bütün dünya, yalnız kareye giren) ve oyuncunun kamerasından aynı anlarda kare alınır.
##   sira.sh ile pencereli: --fixed-fps 30 res://tests/_cevre/yakin_kare.tscn -- --out=<klasör>      ekransızda yalnız süreleri yazar
var _out := ""


class Bos extends Monday:
	func _ready() -> void:
		pass


func _run() -> void:
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--out="):
			_out = s.trim_prefix("--out=")
	hud.menu_kapali = true      # ekran dışındaki pencere odağını yitirince oyun duraklıyor, kare hiç gelmiyordu
	if "--odak" in OS.get_cmdline_user_args():      # ekransız sınaması: odak kaybını taklit eder
		hud.focus_test_unfocused = true
		hud._focus_lost()
		await get_tree().create_timer(1.0, true, false, true).timeout
		print("YAKINKARE odak kaybi: duraklama=%s" % get_tree().paused)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	final_id = "two_neighbours"
	scene_file_path = "res://scenes/chapter15.tscn"      # yaşayan şehir de oyundaki gibi eklensin
	for kip: String in ["yakin", "tam"] if not "--kip=yakin" in OS.get_cmdline_user_args() else ["yakin"]:
		Kadraj.kapali = kip == "tam"
		seed(1453)
		_kareler(kip)
		await _dene()
		for c in get_children():
			if c is CampDay or c is Person:
				remove_child(c)
				c.queue_free()
		hud.set_fade(1.0)
		for i in 10:
			await get_tree().process_frame
	get_tree().quit()


func _dene() -> void:
	monday = Bos.new(W, fixed)
	add_child(monday)
	await _atolye_1453()


func _kareler(kip: String) -> void:
	var gun: CampDay = null
	var t0 := Time.get_ticks_msec()
	while gun == null:
		await get_tree().process_frame
		for c in get_children():
			if c is CampDay:
				gun = c
	print("YAKINKARE %s sahnede %d ms" % [kip, Time.get_ticks_msec() - t0])
	while (hud._fade as ColorRect).color.a > 0.02:
		await get_tree().process_frame
	print("YAKINKARE %s perde acildi %d ms dugum=%d" % [kip, Time.get_ticks_msec() - t0, get_tree().get_node_count()])
	for k: Array in [[15, 0.0, "orta1"], [40, 0.0, "orta2"], [30, 1.0, "sol"], [6, -2.0, "sag"], [6, deg_to_rad(20.0), "orta3"]]:
		player._yaw(float(k[1]))      # sınır 20 derecede tutar
		for i in int(k[0]):
			if not is_instance_valid(gun) or not gun.is_inside_tree():
				print("YAKINKARE sahne bitti")
				return
			await get_tree().process_frame
		print("YAKINKARE %s_%s yon=%.1f" % [kip, k[2], rad_to_deg(player.rotation.y)])
		if _out != "" and DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [_out, kip, k[2]])
