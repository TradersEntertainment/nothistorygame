extends Node
## Savaş ekibi: 22o kulesinde tüfekle boş durulur: 8 sn'de dost seslenir, 14 sn'de surdan gelen ok yanındaki dostu düşürür (WallCrowd._dosta).
## kapak.sh 22o --kod='load("res://tests/_cevre/savas_22o_d.gd").new().kos(ch, pl)' --kodbekle=9999   (başsızda yalnız yazar)
var kl: Array = []

func kos(ch: Node, pl: Player) -> void:
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().create_timer(6.0).timeout
	ch._show_levels(4)
	ch.walls.make_dawn(0.1)
	ch.phase = "dawn"
	ch._tower_gun()
	var t := 0.0
	var son := 0.0
	var tufek := -1.0
	var wc: Node = null
	var once := 0
	var dusen: Node3D = null
	var ayakta: Array = []
	while t < 90.0 and kl.size() < 16:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		if tufek < 0.0:
			if ch.get_children().any(func(c: Node) -> bool: return c is Handgun):
				tufek = t
				wc = ch.find_children("*", "WallCrowd", true, false).front() if not ch.find_children("*", "WallCrowd", true, false).is_empty() else null
				for c in ch.get_children():
					if c is WallCrowd:
						wc = c
				for n: Node in get_tree().get_nodes_in_group("dost_tepki"):
					var k := n.get("kisi") as Node3D
					if is_instance_valid(k):
						print("S22D dost uzak=%.1f vurulabilir=%s isli=%s saglam=%s yer=%s" % [k.global_position.distance_to(pl.global_position), n.get("vurulabilir"), n.get("isli"), n.call("saglam"), k.global_position])
			continue
		ayakta = get_tree().get_nodes_in_group("dost_tepki").filter(func(n: Node) -> bool: return bool(n.call("saglam")))
		if wc != null and int(wc.get("dusen_dost")) > once:
			once = int(wc.get("dusen_dost"))
			var bek := 0.0
			while dusen == null and bek < 4.0:
				await get_tree().process_frame
				bek += get_process_delta_time()
				for n: Node in ayakta:
					if is_instance_valid(n) and not bool(n.call("saglam")):
						dusen = n.get("kisi")
			print("S22D DUSTU kisi=%s yer=%s t=%.1f" % [dusen, dusen.global_position if dusen else Vector3.ZERO, t - tufek])
		if dusen != null:
			pl.face(dusen.global_position + Vector3(0, 0.6, 0))
		if t - son > (0.7 if dusen != null else 3.0):
			son = t
			await _al("t=%.1f dusen=%s" % [t - tufek, dusen != null])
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
