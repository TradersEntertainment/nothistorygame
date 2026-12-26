extends Node
## Savaş ekibi: 32o tek koşuda: hendek (yangında tek uyarı: kart ve sakin söz bekler), basamak (ibreli çubuk), iftar (su tası). Gerçek hız.
## kapak.sh 32o --kod='load("res://tests/_cevre/savas_32o_b.gd").new().kos(ch, pl)' --kodbekle=9999
var kl: Array = []

func kos(ch: Node, pl: Player) -> void:
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var t := 0.0
	var son := -9.0
	var is_ := 0.0
	var kart := false
	var aksam := -1.0
	var basamak_t := 0.0
	var yangin := 0.0
	while t < 330.0 and kl.size() < 48:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		is_ += dt
		var ara := 6.0
		var ates: bool = ch._fire_bekler or ch._fire_t >= 0.0
		match ch.phase:
			"herald":
				if not pl.frozen:
					pl.global_position = ch.azap.global_position + Vector3(0, 0.05, 2.4)
					pl.face(ch.azap.global_position + Vector3(0, 1.4, 0))
			"ditch":
				if ates:
					yangin += dt
					ara = 1.5
				if ch._fire_bekler and not kart:
					kart = true
					ch.hud.lore_page("32o_1")
				if pl.frozen:
					pass
				elif ch._vwarn >= 0.0:
					pl.global_position = (ch.COVERS[0] as Vector3) + Vector3(0, 0.05, 1.4)
					pl.face(Vector3(0, ch.O.y + 2.0, ch.EDGE_Z - 9.0))
				else:
					pl.global_position = Vector3(3.5, ch.O.y + 0.05, ch.EDGE_Z + 1.5)
					pl.face(Vector3(0, ch.O.y - 0.5, ch.EDGE_Z - 9.0))
					if is_ > (5.0 if ch._fire_t >= 0.0 else 2.5):      # yangında 5 sn'de bir iş: uyarı ve sayaç görülsün
						is_ = 0.0
						if ch.carrying == "":
							ch._on_interact("earth" if ch._toprak_lazim() else "pile")
						else:
							ch._on_interact("edge")
			"rungs":
				basamak_t += dt
				ara = 1.0 if basamak_t < 7.0 else 5.0
				if not pl.frozen:
					pl.global_position = ch.BENCH + Vector3(0.4, 0.05, 2.6)
					pl.face(ch.BENCH + Vector3(0.4, 1.0, 0.0))
					if is_ > 1.6 and (ch._rung_iyi or ch.bad_rungs == 0):      # ilki bilerek erken: kırmızı halka da görülsün
						is_ = 0.0
						ch._rung_press = true
			"fires":
				if aksam >= 0.0:
					aksam += dt
					ara = 0.7
			_:
				if basamak_t > 0.0 and aksam < 0.0:      # basamaklar bitti: akşama geç
					aksam = 0.0
					ch.hud.zincir_birak()
					pl.frozen = true
					ch._evening()
		if aksam > 13.0:
			break
		if t - son > ara:
			son = t
			await _al("t=%.1f faz=%s demet=%d bekler=%s ates=%.1f kart=%s satir=%s aksam=%.1f" % [t, ch.phase, ch.bundles, ch._fire_bekler, ch._fire_t,
				is_instance_valid(ch.hud._lore_panel), ch.hud.line_open, aksam])
	var s := 5
	var yap := Image.create(640 * s, 360 * ceili(float(kl.size()) / s), false, Image.FORMAT_RGB8)
	for i in kl.size():
		yap.blit_rect(kl[i], Rect2i(0, 0, 640, 360), Vector2i((i % s) * 640, (i / s) * 360))
	yap.save_jpg("C:/oyun/kare/kapak/izle_32o_b.jpg", 0.86)
	print("KAPAK izle_32o_b n=%d" % kl.size())
	get_tree().quit()


func _al(ne: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(640, 360, Image.INTERPOLATE_LANCZOS)
	kl.append(im)
	print("S32B kare=%d %s" % [kl.size(), ne])
