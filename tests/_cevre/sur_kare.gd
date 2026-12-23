extends Node
## sur_kare.tscn -- out=<dizin> : 18B'yi kurar, akışı durdurur, topun çevresinden kareler (arayüz gizli)
func _ready() -> void:
	var out := "/root/is/w21/top/kare"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	var b: Node3D = (load("res://scenes/chapter18b.tscn") as PackedScene).instantiate()
	add_child(b)
	var hizli := OS.get_environment("HIZLI") != ""      # deneme: bekleme kareleri çizilmez, kare başına 3
	get_viewport().disable_3d = hizli
	for i in 40:
		await get_tree().process_frame
	get_viewport().disable_3d = false
	var g: Vector3 = b.gun.global_position
	for c in b.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	if b.player != null:
		b.player.visible = false
		b.player.process_mode = Node.PROCESS_MODE_DISABLED
	b.gunner.visible = false
	var cam := Camera3D.new()
	cam.fov = 72.0
	add_child(cam)
	cam.make_current()
	var A := {"oyuncu": [Vector3(0, 1.62, 2.3), Vector3(0, 0.75, -2.0), 72.0], "tas": [Vector3(-1.9, 1.35, 1.5), Vector3(1.6, 0.55, -1.0), 60.0], "yan": [Vector3(3.2, 1.4, 1.2), Vector3(0, 0.55, -0.2), 55.0],
		"sehir": [Vector3(-2.2, 1.62, 1.2), Vector3(4.6, 1.0, 20.0), 72.0], "kopru": [Vector3(0.25, 1.5, -1.5), Vector3(0.25, -8.0, -29.6), 35.0],
		"boydan": [Vector3(-9.0, 1.62, 0.6), Vector3(6.0, 0.6, -0.7), 70.0], "namlu": [Vector3(0.9, 1.25, 1.0), Vector3(0, 0.7, 0.1), 50.0], "kayik": [Vector3(-13.75, -7.6, -26.6), Vector3(-1.75, -2.1, 1.4), 72.0], "disdan": [Vector3(5.0, -3.0, -16.0), Vector3(0, 0.2, 0), 50.0]}
	var okcu: Array = []
	var yalniz := OS.get_environment("YALNIZ")
	for k: String in A:
		if yalniz != "" and not k in yalniz.split(","):
			continue
		cam.fov = A[k][2]
		var yer: Vector3 = g + A[k][0]
		if k == "boydan":      # nöbetçilerin yeri her açılışta değişir: objektife yapışan olmasın diye en yakın boş durak seçilir
			yer = _bos_durak(b, g, A[k])
		cam.global_position = yer
		cam.look_at(g + A[k][1])
		cam.make_current()
		for i in (0 if hizli else 8):
			await get_tree().process_frame
		# havada uçan ok durağan karede asılı duran çubuk gibi okunur: objektife 30 m'den yakın uçuşta ok kalmayana dek beklenir (en çok 15 sn)
		if okcu.is_empty():
			okcu = b.find_children("*", "Node", true, false).filter(func(n: Node) -> bool: return is_instance_of(n, preload("res://scripts/npc/archer_loop.gd")))
		for i in 900:
			if not okcu.any(func(o: Node) -> bool: return (o.get("_arrows") as Array).any(func(a: Array) -> bool: return is_instance_valid(a[0]) and a[1] != Vector3.ZERO and (a[0] as Node3D).global_position.distance_to(cam.global_position) < 30.0)):
				break
			get_viewport().disable_3d = hizli
			await get_tree().process_frame
			get_viewport().disable_3d = false
		if k == "boydan":      # ok beklenirken nöbetçi yürümüş olabilir
			cam.global_position = _bos_durak(b, g, A[k])
			cam.look_at(g + A[k][1])
		if hizli:
			for i in 3:
				await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.92)
		print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


static func _bos_durak(b: Node3D, g: Vector3, a: Array) -> Vector3:
	var L: Array = b.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is Person or n is Soldier or n.has_meta("gderi_tip")).map(func(n: Node) -> Vector3: return (n as Node3D).global_position)
	for o: Vector3 in [Vector3(0, 0, 0), Vector3(0, 0, 0.9), Vector3(0, 0, 1.7), Vector3(0, 0, 2.2), Vector3(1.2, 0, 1.6), Vector3(-1.2, 0, 1.2), Vector3(2.4, 0, 1.2)]:
		var p: Vector3 = g + a[0] + o
		var yon: Vector3 = g + a[1] - p
		if L.all(func(q: Vector3) -> bool: return absf(q.y - p.y) > 3.0 or Vector2(q.x - p.x, q.z - p.z).length() > 2.6 or absf(Vector2(yon.x, yon.z).angle_to(Vector2(q.x - p.x, q.z - p.z))) > 1.12 + 0.9 / maxf(Vector2(q.x - p.x, q.z - p.z).length(), 0.6)):
			return p
	return g + a[0]
