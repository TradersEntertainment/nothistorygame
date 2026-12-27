extends Node3D
## İkinci göz (C): 26o kova bırakma yolu (_leave_bucket) ve 21o direk tutuşu (_on_interact "supports"), bölüm kurulmadan (betik ağaçtaki
## düğüme takılır, _ready çalışmaz)

func _oyuncu(b: Node3D) -> Player:
	var pl := Player.new()
	b.add_child(pl)
	pl.global_position = Vector3(3, 0.05, -40)
	pl.rotation.y = 1.0
	pl.frozen = true
	b.set("player", pl)
	return pl


func _ready() -> void:
	var zemin := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = WorldBoundaryShape3D.new()
	zemin.add_child(c)
	add_child(zemin)
	var b := Node3D.new()
	add_child(b)
	b.set_script(load("res://scripts/chapter26o.gd"))
	var pl := _oyuncu(b)
	for i in 5:
		await get_tree().process_frame
	pl.camera.rotation.x = deg_to_rad(-25.0)
	var k := Node3D.new()
	k.position = Vector3(-0.3, -0.62, -0.8)
	pl.camera.add_child(k)
	pl.free_hold = Vector3(-0.3, -0.32, -0.8)
	EsyaModel.kova_as(pl, k, "kova")
	Carry.attach(pl, k, {"weight": 0.6, "balance": true})
	b.set("_carry", k)
	b.set("carrying", "water")
	for i in 40:
		pl.rotation.y += 0.02
		await get_tree().process_frame
	var hasan := Node3D.new()
	b.add_child(hasan)
	hasan.global_position = pl.global_position + Vector3(-1.5, 0, -1.2)
	var once := k.global_position
	var once_r := k.global_rotation_degrees
	b.call("_leave_bucket", hasan)
	print("KOVA elde %s donus %s | birakinca %s (fark %.3f m), el bos=%s hiz=%.2f" % [once.snapped(Vector3.ONE * 0.01), once_r.snapped(Vector3.ONE * 0.1), k.global_position.snapped(Vector3.ONE * 0.01),
		k.global_position.distance_to(once), str(pl.free_hold == Vector3.INF), pl.speed_mult])
	var son := k.global_position
	var en := 0.0
	var don := 0.0
	var son_q := k.global_basis.get_rotation_quaternion()
	for i in 60:
		await get_tree().process_frame
		en = maxf(en, k.global_position.distance_to(son))
		don = maxf(don, rad_to_deg(son_q.angle_to(k.global_basis.get_rotation_quaternion())))
		son = k.global_position
		son_q = k.global_basis.get_rotation_quaternion()
	var to: Vector3 = pl.global_position.lerp(hasan.global_position, 0.7)
	print("KOVA son %s hedef xz %s donus %s karede en cok %.3f m, %.1f derece; ust=%s tasima dugumu kalan=%d" % [k.global_position.snapped(Vector3.ONE * 0.001), Vector2(to.x, to.z).snapped(Vector2.ONE * 0.01), k.global_rotation_degrees.snapped(Vector3.ONE * 0.1), en, don,
		str(k.get_parent() == b), pl.find_children("Carry*", "", true, false).size()])
	# 21o
	var d := Node3D.new()
	add_child(d)
	d.set_script(load("res://scripts/chapter21o.gd"))
	var p2 := _oyuncu(d)
	p2.global_position = Vector3(-3, 0.05, 40)
	var hud := Hud.new()
	d.add_child(hud)
	d.set("hud", hud)
	var yuz := StaticBody3D.new()
	d.add_child(yuz)
	yuz.global_position = Vector3(-3, 1, 30)
	d.set("face", yuz)
	for i in 5:
		await get_tree().process_frame
	d.set("phase", "dig")
	d.set("need_support", true)
	d.set("dug", 2)
	d.call("_give_pick")
	print("DIREK kazma elde: eksen=%s" % str(p2.free_eksen))
	d.call("_on_interact", "supports")
	for i in 20:
		await get_tree().process_frame
	print("DIREK direk elde: eksen=%s tutus=%s kazma gorunur=%s" % [str(p2.free_eksen), str(p2.free_hold.snapped(Vector3.ONE * 0.01)), str(d.get("_pick").visible)])
	(d.get("_beam") as Node).queue_free()
	d.set("_beam", null)
	p2.free_hold = Vector3.INF
	d.get("_pick").visible = true
	d.call("_pick_tut")
	for i in 5:
		await get_tree().process_frame
	print("DIREK kazmaya donus: eksen=%s" % str(p2.free_eksen))
	# 33o kıyısı: ilk mızrak (doku o karede üretilir) ve ikincisi
	for i in 3:
		var s := Soldier.new(Color("b3262d"), "stand", "bork")
		add_child(s)
		await get_tree().process_frame
		var t0 := Time.get_ticks_usec()
		if i == 0 and "--isit" in OS.get_cmdline_user_args():
			Blades._mizrak_mat(false)
			print("MIZRAK isitma %.1f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
			t0 = Time.get_ticks_usec()
		s.equip("spear")
		print("MIZRAK %d. equip %.1f ms" % [i + 1, (Time.get_ticks_usec() - t0) / 1000.0])
	get_tree().quit()
