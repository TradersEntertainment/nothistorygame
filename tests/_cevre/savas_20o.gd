extends Node
## Savaş ekibi: 20o gece hücumu gerçek yürüyüşle (karartmasız). Tüfek bölümü beklenir, sonra ileri tuşuna basılı tutularak
## dolgudan gediğe koşulur; her 2 sn'de bir kare. kapak.sh 20o --kod='load("res://tests/_cevre/savas_20o.gd").new().kos(ch, pl)' --kodbekle=9999
func kos(ch: Node, pl: Player, isabet := 3) -> void:
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	await get_tree().create_timer(6.0).timeout
	ch.hits = isabet
	ch.set("_outcome", "20O.1" if isabet >= 2 else "20O.2")
	ch.walls.set_repair(maxi(0, LandWalls.STAGES - isabet * 4))
	ch._assault()
	var kirp: Node = load("res://tests/_cevre/savas_kirp.gd").new()      # aynı koşuda: gözün önünde kaybolan/kukla görünen kişi
	kirp.bas(ch, pl, {"sure": 9999.0})
	var kl: Array = []
	var t := 0.0
	var son := -9.0
	var faz := ""
	var kos_t := 0.0
	while t < 150.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		if ch.phase != faz:
			faz = ch.phase
			print("S20O faz=%s t=%.1f yer=%s" % [faz, t, pl.global_position])
		if ch.phase == "rush":
			kos_t += dt
			var h: Vector3 = Vector3(0, 0, ch.sur.dis_sur_z1() + 3.4)
			var y := h - pl.global_position
			pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-y.x, -y.z), 0.2)
			Input.action_press("move_forward")
			Input.action_press("sprint")
			if kos_t > 45.0:
				print("S20O TAKILDI yer=%s" % pl.global_position)
				break
		else:
			Input.action_release("move_forward")
			Input.action_release("sprint")
			if kos_t == 0.0 and t > 12.0:
				pl.face(Vector3(0, ch.sur.dis_yol_y() + 1.2, 15.3))
			if kos_t > 0.0:
				kos_t += dt
				if kos_t > 40.0:
					break
		if t - son >= (2.0 if ch.phase == "rush" or kos_t > 0.0 else 6.0):
			son = t
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(800, 450, Image.INTERPOLATE_LANCZOS)
			kl.append(im)
			if kos_t > 0.0:
				_kim(ch, pl)
			print("S20O kare=%d t=%.1f faz=%s yer=%s can=%.0f donuk=%s" % [kl.size(), t, ch.phase, pl.global_position, pl.health if "health" in pl else -1.0, pl.frozen])
	var s := 4
	var yap := Image.create(800 * s, 450 * ceili(float(kl.size()) / s), false, Image.FORMAT_RGB8)
	for i in kl.size():
		yap.blit_rect(kl[i], Rect2i(0, 0, 800, 450), Vector2i((i % s) * 800, (i / s) * 450))
	yap.save_jpg("C:/oyun/kare/kapak/izle_20o_kos.jpg", 0.85)
	kirp.rapor()
	print("KAPAK izle_20o_kos n=%d" % kl.size())
	get_tree().quit()


## Gediğin çevresindeki kişiler: katının içinde mi, yatan mı, kimin çocuğu
var _yazildi := {}
func _kim(ch: Node, pl: Player) -> void:
	for p in ch.find_children("*", "Node3D", true, false):
		if not (p is Person or p is Soldier) or not p.is_visible_in_tree() or p.global_position.distance_to(pl.global_position) > 14.0:
			continue
		var g: Vector3 = p.global_position
		var d := Unclip.solid_depth(p, g, 0.2)
		var olu: bool = p.has_meta("corpse")
		if (d > 0.08 or olu) and not _yazildi.has(p):
			_yazildi[p] = true
			print("S20O KATI %s %s yer=%s derin=%.2f olu=%s ust=%s donus=%s" % [p.name, p.get_class(), g, d, olu, p.get_parent().get_path(), p.global_rotation_degrees])
