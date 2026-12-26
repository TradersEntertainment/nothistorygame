extends Node
## Savaş ekibi: 22o şafak → kuleye kendi yürüyüp E ile tırmanma → tepeden atış; sonra yangın gecesi ve kulenin devrilişi.
## kapak.sh 22o --kod='load("res://tests/_cevre/savas_22o.gd").new().kos(ch, pl)' --kodbekle=9999
var kl: Array = []

func kos(ch: Node, pl: Player) -> void:
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().create_timer(6.0).timeout
	ch._show_levels(4)
	for i in 3:
		ch._hides[i].visible = true
	ch.baskets = 3
	ch.hides = 3
	ch.wet = true
	ch.phase = "dawn"      # bölümün kendi akışı sürer: şafak, kule, yangın gecesi
	var t := 0.0
	var son := 0.0
	var bitti := false
	var tir := 0.0
	while t < 300.0 and ch._outcome == "":
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		if ch.cam != null and not ch.cam.done and t > 14.0:
			ch.cam.done = true
		if ch.phase == "tirman":
			tir += dt
			var h: Vector3 = ch.TOWER + Vector3(0.0, 0, 4.4)
			var y := h - pl.global_position
			y.y = 0.0
			if y.length() > 0.5:
				pl.face(h + Vector3(0, 1.4, 0))
				Input.action_press("move_forward")
			else:
				Input.action_release("move_forward")
				pl.face(ch.TOWER + Vector3(0, 1.4, 2.6))
				if fmod(t, 0.6) < dt:
					var e := InputEventAction.new()
					e.action = "interact"
					e.pressed = true
					Input.parse_input_event(e)
					print("S22O odak=%s yer=%s" % [pl.focus_id, pl.global_position])
			if tir > 25.0:
				print("S22O TAKILDI")
				break
		elif tir > 0.0:
			Input.action_release("move_forward")
		if t - son > (1.5 if ch.phase == "tirman" else 5.0):
			son = t
			await _al("t=%.1f faz=%s donuk=%s y=%.1f" % [t, ch.phase, pl.frozen, pl.global_position.y])
	var s := 5
	var yap := Image.create(640 * s, 360 * ceili(float(kl.size()) / s), false, Image.FORMAT_RGB8)
	for i in kl.size():
		yap.blit_rect(kl[i], Rect2i(0, 0, 640, 360), Vector2i((i % s) * 640, (i / s) * 360))
	yap.save_jpg("C:/oyun/kare/kapak/izle_22o_kule.jpg", 0.85)
	print("KAPAK izle_22o_kule n=%d" % kl.size())
	get_tree().quit()

func _al(ne: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	kl.append(im)
	print("S22O kare=%d %s" % [kl.size(), ne])
