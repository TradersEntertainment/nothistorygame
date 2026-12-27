extends Node
## Savaş ekibi: 20o yeni akış (aşama aşama yıkılan sur, karşı ateş, sıcak namlu, akşam, gece, tepe, geri çekiliş), oyuncunun gözünden.
## kapak.sh 20o --kod='load("res://tests/_cevre/savas_20o_d.gd").new().kos(ch, pl)' --kodbekle=9999
var kl: Array = []
var ch: Node
var pl: Player

func kos(c: Node, p: Player) -> void:
	ch = c
	pl = p
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	await _s(7.0)
	pl.frozen = false
	var g: Vector3 = ch.gun.position
	# 1) sağlam sur, topun yanından ve yakından
	pl.global_position = g + Vector3(3.0, 0.05, -9.5)
	pl.face(ch.sur.gedik() + Vector3(0, 4, 0))
	await _s(0.8)
	await _al("saglam uzaktan")
	var kam := Camera3D.new()
	kam.fov = 58.0
	ch.add_child(kam)
	kam.global_position = Vector3(5.0, 6.5, 41.0)
	kam.look_at(Vector3(0, 4.0, 15.0))
	kam.make_current()
	await _s(0.4)
	await _al("saglam yakindan")
	for i in 3:
		ch.yikim.ilerle(Vector3(0.4, 4.0, 16.8))
		await _s(0.45)
		await _al("asama %d an" % (i + 1))
		await _s(4.0)
		await _al("asama %d son" % (i + 1))
	pl.camera.make_current()
	await _s(0.3)
	await _al("gedik uzaktan")
	await _sayfa("d1")
	# 2) karşı ateş ve sıcak namlu
	pl.global_position = g + Vector3(3.4, 0.05, -2.0)
	pl.face(g + Vector3(1.0, 1.2, -8.0))
	ch.karsi.ates()
	await _s(1.4)
	await _al("halka")
	pl.global_position = g + Vector3(3.0, 0.05, 2.0)
	pl.face(g + Vector3(2.4, 1.6, -6.0))
	await _s(1.25)
	await _al("inis")
	await _s(0.5)
	await _al("ucan")
	await _s(2.0)
	await _al("kalan")
	ch._cool_step(true)
	pl.global_position = g + Vector3(3.6, 0.05, 1.6)
	pl.face(g + Vector3(0.0, 1.7, -2.4))
	await _s(1.0)
	await _al("sicak ibre")
	Input.action_press("interact")
	await _s(2.2)
	await _al("yag")
	Input.action_release("interact")
	pl.global_position = g + Vector3(3.6, 0.05, 1.6)
	await _s(6.0)
	await _al("tirmanir")
	await _s(5.2)
	await _al("catlak")
	await _sayfa("d2")
	ch.hud.cut_voice()
	while ch.hud.line_open or ch.hud.is_choosing():
		Input.action_press("interact")
		await _s(0.1)
		Input.action_release("interact")
		await _s(0.3)
	# 3) akşam, gece, tepe, dönüş
	ch.hits = 3
	var bitti := [false]
	(func() -> void:
		await ch._evening()
		await ch._assault()
		bitti[0] = true).call()
	var t := 0.0
	var n := 0
	var son := -9.0
	var faz := ""
	while t < 170.0 and not bitti[0] and n < 24:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		if ch.cam != null and is_instance_valid(ch.cam) and ch.cam.active and t > 6.5 and faz == "":
			await _al("aksam baslangic")
			await _s(1.5)
			await _al("makine")
			ch.cam._shoot()
			await _s(1.0)
			faz = "cekildi"
		if ch.hud._hedef_ham != "" and ch.phase in ["evening", "assault", "rush", "geri"] and faz != "":
			_yuru(dt)
		if t - son > (2.6 if ch.phase == "assault" else 1.7) and faz != "" and not ch.hud.is_faded():
			son = t
			n += 1
			await _al("%s t=%.0f %s" % [ch.phase, t, pl.global_position.snapped(Vector3.ONE * 0.1)])
			if n == 12:
				await _sayfa("d3")
	print("S20D bitti=%s hp=%.0f hits=%d tasidi=%s" % [bitti[0], pl.hp, ch.gun_hits, ch.tasidi])
	await _sayfa("d4")
	get_tree().quit()


## Hedefe doğru gerçek yürüyüş (gövde fiziğiyle)
func _yuru(dt: float) -> void:
	var h: Vector3 = Vector3.INF
	match String(ch.phase):
		"evening":
			h = ch.urban.global_position
		"assault":
			if ch.gun_shots == 0 and not pl.frozen and not ch.get_children().any(func(c: Node) -> bool: return c is Handgun):
				h = ch.urban.global_position
		"rush":
			h = Vector3(0, 0, ch.sur.dis_sur_z0() + 1.5)
		"geri":
			h = Vector3(1.2 if pl.global_position.z < 30.0 else 2.0, 0, ch.sur.hendek_z1() + 11.0)
			if is_instance_valid(ch._yarali) and ch._yarali.visible and pl.global_position.distance_to(ch._yarali.global_position) < 2.4:
				ch._yarali_al()
	if h == Vector3.INF or pl.frozen:
		return
	var d := h - pl.global_position
	d.y = 0.0
	if d.length() < 1.6:
		return
	pl.rotation.y = lerp_angle(pl.rotation.y, atan2(-d.x, -d.z), minf(1.0, dt * 6.0))
	var u := pl.global_position + d.normalized() * 4.6 * dt
	u.y = ch.sur.dis_zemin_y(u.x, u.z) + 0.05
	pl.global_position = u


func _s(sn: float) -> void:
	await get_tree().create_timer(sn).timeout


func _al(ne: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.resize(800, 450, Image.INTERPOLATE_LANCZOS)
	kl.append(im)
	print("S20D kare=%d %s" % [kl.size(), ne])


func _sayfa(ad: String) -> void:
	if kl.is_empty():
		return
	var yap := Image.create(800 * 3, 450 * ceili(kl.size() / 3.0), false, Image.FORMAT_RGB8)
	for i in kl.size():
		yap.blit_rect(kl[i], Rect2i(0, 0, 800, 450), Vector2i((i % 3) * 800, (i / 3) * 450))
	yap.save_jpg("C:/oyun/kare/kapak/izle_20o_%s.jpg" % ad, 0.86)
	print("KAPAK izle_20o_%s n=%d" % [ad, kl.size()])
	kl.clear()
