extends Node
## Savaş ekibi: 20o akşam fotoğrafı ve gece mazgal hedefleri (gündüz atlanır), gerçek hızda, büyük kare.
## kapak.sh 20o --kod='load("res://tests/_cevre/savas_20o_c.gd").new().kos(ch, pl)' --kodbekle=9999
var kl: Array = []

func kos(ch: Node, pl: Player) -> void:
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().create_timer(6.0).timeout
	ch.hits = 3
	ch.walls.set_repair(0)
	var bitti := [false]
	(func() -> void:
		await ch._evening()
		bitti[0] = true
		ch._assault()).call()
	var t := 0.0
	var son := 0.0
	var tufek := -1.0
	var cekildi := false
	while t < 150.0 and kl.size() < 12:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		if ch.cam != null and is_instance_valid(ch.cam) and ch.cam.active and not cekildi and t > 6.0:
			cekildi = true
			await _al("makine inik")
			await get_tree().create_timer(1.6).timeout
			await _al("vizor")
			ch.cam._shoot()
			await get_tree().create_timer(3.4).timeout
			await _al("baski")
		if bitti[0] and tufek < 0.0 and ch.get_children().any(func(c: Node) -> bool: return c is Handgun):
			tufek = t
			son = t - 9.0
		if tufek >= 0.0 and t - son > 1.6:
			son = t
			await _al("tufek t=%.1f" % (t - tufek))
	var yap := Image.create(960 * 2, 540 * ceili(kl.size() / 2.0), false, Image.FORMAT_RGB8)
	for i in kl.size():
		yap.blit_rect(kl[i], Rect2i(0, 0, 960, 540), Vector2i((i % 2) * 960, (i / 2) * 540))
	yap.save_jpg("C:/oyun/kare/kapak/izle_20o_c.jpg", 0.88)
	print("KAPAK izle_20o_c n=%d" % kl.size())
	get_tree().quit()


func _al(ne: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	kl.append(im)
	print("S20C kare=%d %s" % [kl.size(), ne])
