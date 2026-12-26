extends Node
## Savaş ekibi: 22o kulesinde tüfekle boş durulur: 8 sn'de dost seslenir, 14 sn'de surdan gelen ok yanındaki dostu düşürür (WallCrowd._dosta).
## kapak.sh 22o --kod='load("res://tests/_cevre/savas_22o_d.gd").new().kos(ch, pl)' --kodbekle=9999   (başsızda yalnız yazar)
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
	ch.phase = "dawn"      # bölümün kendi akışı sürer: şafak, kule
	var t := 0.0
	var son := 0.0
	var tufek := -1.0
	var wc: Node = null
	var once := 0
	var dusen: Node3D = null
	var okcu: Node3D = null
	var gor := 0.0
	while t < 150.0 and kl.size() < 21:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		if tufek < 0.0:
			if ch.cam != null and not ch.cam.done and t > 14.0:
				ch.cam.done = true
			if ch.phase == "tirman" and not ch._tirman:
				ch._tirman = true
			if ch.get_children().any(func(c: Node) -> bool: return c is Handgun):
				tufek = t
				wc = ch.find_children("*", "WallCrowd", true, false).front() if not ch.find_children("*", "WallCrowd", true, false).is_empty() else null
				for c in ch.get_children():
					if c is WallCrowd:
						wc = c
				for n: Node in get_tree().get_nodes_in_group("dost_tepki"):
					var k := n.get("kisi") as Node3D
					if is_instance_valid(k) and k.global_position.distance_to(pl.global_position) < 4.0:
						okcu = k
					if is_instance_valid(k):
						print("S22D dost uzak=%.1f vurulabilir=%s isli=%s saglam=%s yer=%s" % [k.global_position.distance_to(pl.global_position), n.get("vurulabilir"), n.get("isli"), n.call("saglam"), k.global_position])
			continue
		if wc != null and int(wc.get("dusen_dost")) > once:
			once = int(wc.get("dusen_dost"))
			print("S22D ok atildi t=%.1f" % (t - tufek))
		if is_instance_valid(okcu) and dusen == null and okcu.has_meta("yigilma"):
			dusen = okcu
			son = t - 9.0
			print("S22D DUSTU yer=%s t=%.1f" % [dusen.global_position, t - tufek])
		if dusen != null:
			gor += dt
			if gor > 3.0:      # önce oyuncunun kendi bakışı (sura), sonra yatan adama dönülür
				pl.face((dusen.get("rig") as Rig).body.global_position)
		if t - son > ((0.35 if gor < 2.0 else 1.5) if dusen != null else (4.0 if once == 0 else 0.6)):
			son = t
			await _al("t=%.1f dusen=%s govde=%s is=%s" % [t - tufek, dusen != null, (okcu.get("rig") as Rig).body.global_position if is_instance_valid(okcu) else null,
				(okcu.get("rig") as Rig).activity if is_instance_valid(okcu) else ""])
		if gor > 8.0:
			break
		if t - tufek > 40.0:
			break
	if not kl.is_empty() and kl[0] != null:
		var yap := Image.create(960 * 3, 540 * ceili(kl.size() / 3.0), false, Image.FORMAT_RGB8)
		for i in kl.size():
			yap.blit_rect(kl[i], Rect2i(0, 0, 960, 540), Vector2i((i % 3) * 960, (i / 3) * 540))
		yap.save_jpg("C:/oyun/kare/kapak/izle_22o_dost.jpg", 0.85)
	print("KAPAK izle_22o_dost n=%d" % kl.size())
	get_tree().quit()


func _al(ne: String) -> void:
	print("S22D kare=%d %s" % [kl.size() + 1, ne])
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	kl.append(im)
