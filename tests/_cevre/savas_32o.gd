extends Node
## Savaş ekibi: 32o, sabah dolgusu ve akşam (iftar, ateşler, Sultan, Sükût, Hasan) gerçek hızda, oyuncu gözünden.
## kapak.sh 32o --kod='load("res://tests/_cevre/savas_32o.gd").new().kos(ch, pl)' --kodbekle=9999
var kl: Array = []
var ch: Node
var pl: Player

## kisa: yalnız akşam (hendek ve Hasan'la oturma yok)
func kos(p_ch: Node, p_pl: Player, kisa := false) -> void:
	ch = p_ch
	pl = p_pl
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().create_timer(6.0).timeout
	# 1. hendek: altı demet görünür biçimde dolduruyor mu
	ch.phase = "deneme"
	pl.frozen = true
	pl.global_position = Vector3(3.5, ch.O.y + 0.05, ch.EDGE_Z + 1.6)
	pl.face(Vector3(0, ch.O.y - 2.0, ch.EDGE_Z - 9.0))
	await _al("hendek bos")
	for i in (0 if kisa else 6):
		ch.bundles = i + 1
		ch._throw_in("bundle", -3.0 + i * 1.2)
		await get_tree().create_timer(1.6).timeout
		if i in [2, 5]:
			await get_tree().create_timer(5.0).timeout
			await _al("hendek %d/6 adim=%d" % [i + 1, ch._dolgu_adim])
	# 2. akşam
	ch.sozler._biten = 999
	ch.hud.zincir_birak()
	pl.frozen = true
	_akis()
	var t := 0.0
	var son := -9.0
	var is_ := 0.0
	while t < 260.0 and ch._outcome == "" and not (kisa and ch.phase == "hasan"):
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		is_ += dt
		match ch.phase:
			"fires":
				if not pl.frozen and is_ > 4.0:
					is_ = 0.0
					if not ch.torch_lit:
						pl.global_position = ch.KADRI_POT + Vector3(0.2, 0.05, -1.9)
						pl.face(ch.kadri.global_position + Vector3(0, 1.4, 0))
						ch._on_interact("kadri")
					else:
						var n: Node3D = ch._next_fire()
						if n:
							pl.global_position = n.global_position + Vector3(-0.6, 0.05, -2.2)
							pl.face(n.global_position + Vector3(2.0, 1.6, 8.0))
							ch._on_interact("fire_%d" % ch._fire_spots.find(n))
			"sultan":
				if is_instance_valid(ch.horse):
					if is_ > 0.0:
						is_ = -999.0
						pl.global_position = Vector3(4.0, ch.O.y + 0.05, ch.FIRE_Z - 9.0)
					pl.face(ch.horse.global_position + Vector3(1.5, 1.4, 1.5))
					if ch.cam and not ch.cam.done and t > 14.0 and ch.horse.global_position.x > 14.0:
						ch.cam.done = true
			"hasan":
				var h: Vector3 = ch.hasan.global_position
				if not pl.frozen and pl.global_position.distance_to(h) > 2.5:
					pl.face(h + Vector3(0, 1.0, 0))
					Input.action_press("move_forward")
				else:
					Input.action_release("move_forward")
		if ch.hud.has_method("_input") and ch.hasan_choice == "" and ch.phase == "hasan" and pl.frozen and fmod(t, 3.0) < dt:
			ch.hud._choice_made.emit(0)
		if t - son > (0.6 if t < 11.0 else 3.0):
			son = t
			await _al("t=%.1f faz=%s donuk=%s" % [t, ch.phase, pl.frozen])
	var s := 5
	var yap := Image.create(640 * s, 360 * ceili(float(kl.size()) / s), false, Image.FORMAT_RGB8)
	for i in kl.size():
		yap.blit_rect(kl[i], Rect2i(0, 0, 640, 360), Vector2i((i % s) * 640, (i / s) * 360))
	yap.save_jpg("C:/oyun/kare/kapak/izle_32o_aksam.jpg", 0.85)
	print("KAPAK izle_32o_aksam n=%d" % kl.size())
	get_tree().quit()


func _akis() -> void:
	await ch._evening()
	await ch._silence()


func _al(ne: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	kl.append(im)
	print("S32O kare=%d %s" % [kl.size(), ne])
