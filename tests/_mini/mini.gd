extends Node
## Mini oyunu bölümün içinde açar, kendi kendine oynar, kare alır: --bolum=9 --mini=cauldron --tarif=1 --hata=0.12 --kare="pick@1.5,play@6,…" (durum@sn) --out=
func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			a[s.substr(2, i - 2)] = s.substr(i + 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	seed(1453)
	var ch: Node = (load("res://scenes/chapter%s.tscn" % a.get("bolum", "9")) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(float(a.get("bekle", "4"))).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var sakin := 0
	for w in 900:      # açılış konuşması ve çağrı bitsin: üç saniye boyunca söz yok, oyuncu serbest
		var h = ch.get("hud")
		var p0: Player = ch.get("player")
		var mesgul: bool = h.line_open or p0.frozen or h._choice_box.visible or get_tree().paused
		sakin = 0 if mesgul else sakin + 1
		if w % 50 == 0:
			print("MINI BEKLE ", w, " soz=", h.line_open, " don=", p0.frozen, " secim=", h._choice_box.visible, " durak=", get_tree().paused)
		if sakin > 30:
			break
		var tus := "advance" if a.has("cevap") else ("choice_2" if h._choice_box.visible else "advance")
		if h._choice_box.visible and w % 10 == 0 and not a.has("cevap"):
			h._choice_box.visible = false
			p0.frozen = false
		if mesgul:
			Input.action_press(tus)
		await get_tree().create_timer(0.05).timeout
		Input.action_release(tus)
		await get_tree().create_timer(0.05).timeout
	var pl: Player = ch.get("player")
	pl.global_position = Vector3(-15.2, 0.05, -7.2)
	pl.face(Vector3(-16.6, 1.0, -9.2))
	pl.frozen = false
	pl._item_busy = false
	pl._start_minigame(a.get("mini", "cauldron"))
	await get_tree().process_frame
	var mg: Node = null
	for c in ch.get("hud").get_children():
		if c is MiniGame:
			mg = c
	if mg == null:
		print("MINI YOK")
		get_tree().quit()
		return
	var kareler: Array = Array((a.get("kare", "pick@1.6,play@5,play@12") as String).split(","))
	var hata := float(a.get("hata", "0.1"))
	var t := 0.0
	var ts := 0.0
	var durum := ""
	var k := 0
	var bitti := [false]
	mg.finished.connect(func(p, w):
		bitti[0] = true
		print("MINI SONUC ", p, " ", w))
	var basildi := {}
	var kt := 0.0
	while not bitti[0] and t < 150.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		if not is_instance_valid(mg):
			break
		if mg._state != durum:
			durum = mg._state
			ts = 0.0
			print("MINI DURUM ", durum, " ", snappedf(t, 0.1))
		ts += dt
		if durum == "pick" and ts > float(a.get("sec", "2.2")):
			mg._start(int(a.get("tarif", "1")))
		for ac: String in ["choice_1", "choice_2", "choice_3", "choice_4"]:
			if Input.is_action_pressed(ac):
				Input.action_release(ac)
		if durum in ["play", "count"]:
			var kar := false
			for i in mg._notes.size():
				var n: Dictionary = mg._notes[i]
				if int(n["lane"]) == 4:
					if mg._now > n["t"] - 0.01 and mg._now < n["t"] + n["sure"] + 0.02:
						kar = true
					continue
				if n["hit"] or basildi.has(i) or mg._now < n["t"] - 0.012:
					continue
				basildi[i] = true
				if (i * 7919 % 100) / 100.0 >= hata:
					Input.action_press("choice_%d" % (int(n["lane"]) + 1))
			if kar and not Input.is_action_pressed("jump"):
				Input.action_press("jump")
			elif not kar and Input.is_action_pressed("jump"):
				Input.action_release("jump")
		if durum == "result" and ts > float(a.get("son", "3")):
			Input.action_press("advance")
		while k < kareler.size() and (kareler[k] as String).get_slice("@", 0) == durum and ts >= float((kareler[k] as String).get_slice("@", 1)):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg((a["out"] as String).path_join("%s_%d.jpg" % [a.get("ad", "m"), k]), 0.92)
			print("MINI KARE ", k, " ", kareler[k], " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " fps=", Engine.get_frames_per_second())
			k += 1
	await get_tree().create_timer(0.8).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg((a["out"] as String).path_join("%s_donus.jpg" % a.get("ad", "m")), 0.92)
	print("MINI BITTI frozen=", pl.frozen, " cam=", get_viewport().get_camera_3d() == pl.camera, " t=", snappedf(t, 0.1))
	get_tree().quit()
