extends Node
## Savaş ekibi: 20o üçüncü doldurma (yamaklar barutu ve tapayı koyar), akşam fotoğrafı, gece mazgal hedefleri; gerçek hızda.
## kapak.sh 20o --kod='load("res://tests/_cevre/savas_20o_b.gd").new().kos(ch, pl)' --kodbekle=9999
var kl: Array = []
var ch: Node
var pl: Player

func kos(p_ch: Node, p_pl: Player) -> void:
	ch = p_ch
	pl = p_pl
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var t := 0.0
	var son := -9.0
	var atis := 0
	var dolu := false
	var foto := 0.0
	var gece := 0.0
	while t < 420.0 and gece < 12.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var gc: CannonCrew = ch.gun_crew
		var ara := 6.0
		if ch.phase == "drill" and gc.state == "powder" and not dolu:
			dolu = true
			atis += 1
			if atis < 3:
				gc._auto()
		elif ch.phase == "drill" and atis == 3 and dolu and not gc.helped and gc.state == "ball":
			dolu = false
			await _al("t=%.1f ucuncu: gulle oyuncuda, isaret=%s" % [t, gc._spot()])
			gc._take("ball")
			gc._load()
			gc._take("rammer")
			for i in gc.ram_needed:
				gc.ram_phase = 0.5
				gc._ram_stroke()
			gc._start_aim()
			gc._solve_aim()
			gc._apply_aim()
			await get_tree().create_timer(1.2).timeout
			await _al("t=%.1f ucuncu nisan" % t)
			gc._fire()
			atis = 4
		elif ch.phase == "cool":
			dolu = false
			pl.global_position = ch.gun.global_position + Vector3(2.8, 0.05, 2.2)
			pl.face(ch.gun.global_position + Vector3(0, 1.4, -5.0))
			Input.action_press("interact")
			if atis == 2:
				ara = 1.2
		else:
			Input.action_release("interact")
		if atis == 3:
			ara = 0.5
		if ch.phase == "evening":
			ara = 2.0
			if ch.cam != null and not ch.cam.done:
				foto += dt
				if foto > 4.0:
					ch.cam.done = true
		if ch.phase == "assault":
			ara = 3.0
			if ch.get_children().any(func(c: Node) -> bool: return c is Handgun):
				gece += dt
		if t - son > ara:
			son = t
			await _al("t=%.1f faz=%s atis=%d st=%s yard=%s" % [t, ch.phase, atis, gc.state, gc.helped])
	var s := 4
	var yap := Image.create(640 * s, 360 * ceili(float(kl.size()) / s), false, Image.FORMAT_RGB8)
	for i in kl.size():
		yap.blit_rect(kl[i], Rect2i(0, 0, 640, 360), Vector2i((i % s) * 640, (i / s) * 360))
	yap.save_jpg("C:/oyun/kare/kapak/izle_20o_b.jpg", 0.85)
	print("KAPAK izle_20o_b n=%d" % kl.size())
	get_tree().quit()


func _al(ne: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	kl.append(im)
	print("S20B kare=%d %s" % [kl.size(), ne])
