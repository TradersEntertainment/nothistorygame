extends Node
## Tek açılışta sırayla birkaç bölümün oyuncu filmi (kuyruk doluyken tek yer tutar):
##   LISTE=C:/oyun/gecici/p5_t1.json bash C:/oyun/gecici/p5_tur.sh
## Liste: [{"b": "26o", "evre": "", "oyun": 200, "sure": 500, "ara": 2, "film": "C:/oyun/kare/film_o/26o_p5"}, …] (evre: oraya kadar bölümün
## kendi botu hızla oynar, sonra gerçek tuşlarla oyuncu)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if name == "P5Tur":
		return
	var r: Node = load("res://tests/_cevre/p5_tur.gd").new()
	r.name = "P5Tur"
	get_tree().root.add_child.call_deferred(r)
	r.call_deferred("kos")


func kos() -> void:
	var yol := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--liste="):
			yol = a.trim_prefix("--liste=")
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	for s: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(yol)):
		if s.has("an"):
			await _an(s)
			continue
		var d: Node = load("res://tests/_cevre/p5_surucu.gd").new()
		d.surucu = true
		d.s = s
		add_child(d)
		d.kos()
		await d.tur_bitti
		print("P5TUR %s bitti" % s["b"])
		Engine.time_scale = 1.0
		GameState.autotest = false
		for a in ["move_forward", "move_back", "move_left", "move_right", "sprint", "interact", "jump", "dive"]:
			Input.action_release(a)
		await get_tree().process_frame
		d.queue_free()
		get_tree().paused = false
		await get_tree().process_frame
	get_tree().quit()


## Hedefli an: bölüm açılır (evre verildiyse oraya kadar kendi botu oynar), p5_kare.gd kareleri çeker
func _an(s: Dictionary) -> void:
	var t0 := Time.get_ticks_msec()
	var eski := get_tree().current_scene
	var yol := "res://scenes/chapter%s.tscn" % s["b"]
	var evre := str(s.get("evre", ""))
	GameState.autotest = evre != ""
	GameState.autotest_variant = str(s.get("tur", ""))
	GameState.ensure_defaults_for(maxi(1, str(s["b"]).to_int()))
	GameState.skip_title = true
	for k: String in (s.get("bayrak", {}) as Dictionary):
		GameState.flags[k] = s["bayrak"][k]
	GameState.change_scene(yol, false)
	while get_tree().current_scene == null or get_tree().current_scene == eski or get_tree().current_scene.scene_file_path != yol:
		await get_tree().process_frame
	var ch := get_tree().current_scene
	while not ch.get("player") is Player or (evre != "" and str(ch.get("phase")) != evre):
		await get_tree().process_frame
		if not is_instance_valid(ch) or Time.get_ticks_msec() - t0 > 420000:
			print("P5TUR %s evreye varilamadi" % s["an"])
			GameState.autotest = false
			return
	GameState.autotest = false
	Engine.time_scale = 1.0
	for a in ["move_forward", "move_back", "move_left", "move_right", "sprint", "interact", "jump", "dive"]:
		Input.action_release(a)
	print("P5TUR %s basladi %d sn" % [s["an"], (Time.get_ticks_msec() - t0) / 1000])
	var bitti := [false]
	var k: RefCounted = load("res://tests/_cevre/p5_kare.gd").new()
	var is_ := func() -> void:
		await k.call("kos", ch, ch.get("player"), s)
		bitti[0] = true
	is_.call()
	var t1 := Time.get_ticks_msec()
	while not bitti[0] and Time.get_ticks_msec() - t1 < int(s.get("sure", 240)) * 1000:
		await get_tree().process_frame
	print("P5TUR %s %s %d sn" % [s["an"], "bitti" if bitti[0] else "YARIDA", (Time.get_ticks_msec() - t0) / 1000])
	get_tree().paused = false
