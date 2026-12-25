extends "res://scripts/chapter15.gd"
## Geçici deneme: garaj rafı, masadaki hatıra ve Eşyaların Akıbeti seçimle birlikte (kapak.sh 15 --kod ile açılır).
const YER := "D:/oyun_gecici/iz2/"


func _kare(ad: String, sn := 1.0) -> void:
	await get_tree().create_timer(sn).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(YER + ad + ".jpg", 0.93)
	print("KAPAK ", ad)


func _canta(l: Array) -> void:
	GameState.bag.assign(l)
	_hatira_ad = ""
	_hatira_soruldu = false


func _run() -> void:
	GameState.flags["start_bag"] = ["phone", "thermos", "cube", "cologne", "lighter"]
	GameState.flags["item_log"] = []
	T = "T1"
	H = "H1"
	hud.set_fade(0.0)
	_canta(["phone", "thermos", "cologne", "lighter"])
	garage = Garage.new()
	add_child(garage)
	garage.spin = 0.0
	garage.gidenler_rafta_yok()
	var gor: Array = []
	for id: String in garage.items:
		if (garage.items[id]["node"] as Node3D).visible:
			gor.append(id)
	print("IZ2 rafta: ", gor)
	_cam(Vector3(1.4, 0.0, 0.0), Vector3(3.7, 1.0, 0.0))
	await _kare("raf", 2.0)
	garage.queue_free()
	monday = Monday.new()
	add_child(monday)
	await get_tree().create_timer(2.0).timeout
	GameState.autotest = true
	GameState.pace = true
	for l: Array in [["cube", "thermos", "lighter"], ["thermos", "cube", "lighter"]]:
		_canta(l)
		_hatira()
		while _hatira_ad == "":
			await get_tree().process_frame
		await _kare("masa_" + _hatira_ad, 1.2)
		await get_tree().create_timer(2.5).timeout
	for r: Array in ItemFates.rows(true, true, "cube"):
		print("IZ2 [cube] %s" % r[0])
	for k: String in ["thermos", ""]:
		_canta(["thermos", "cube", "lighter", "cologne"])
		_hatira_ad = k
		_hatira_soruldu = true
		for r: Array in ItemFates.rows(true, true, k):
			print("IZ2 [%s] %s" % [k, r[0]])
		_item_fates()
		await _kare("kagit_" + (k if k != "" else "hicbiri"), 1.5)
		await get_tree().create_timer(10.0).timeout
	print("IZ2 KAGIT BITTI")
	monday.queue_free()
	await _edirne()
	print("IZ2 BITTI")
	get_tree().quit()


func _edirne() -> void:
	GameState.autotest = false
	GameState.pace = false
	GameState.flags["cube_one_face"] = true
	var b := Bureau.new()
	add_child(b)
	var e: Node3D = load("res://scripts/interlude_edirne.gd").new()
	e.host = self
	e.hud = hud
	e.player = player
	e.bureau = b
	add_child(e)
	e._enter_palace()
	e._archery = false
	hud.set_fade(0.0)
	var m: Person = e.mehmed
	m.set_activity("")
	m.release_item()
	m.position = EdirnePalace.MEHMED_LIB
	player.global_position = e._p(EdirnePalace.TOLGA_LIB + Vector3(0, 0.05, 0))
	m.look_target = player
	m.face_toward(player.global_position)
	player.face(m.global_position + Vector3(0, 0.95, 0))
	await get_tree().create_timer(2.5).timeout
	player.show_prop("cube", 2.0)
	await _kare("edirne_1_gosterir", 0.8)
	var c: Node3D = e._cube(false)
	await Handover.pass_to(e.palace, player, m, c)
	var cam := get_viewport().get_camera_3d()
	var f0 := cam.fov
	cam.fov = 34.0
	await _kare("edirne_2_verdi", 1.5)
	m.release_item()
	c.queue_free()
	m.hold_item(e._cube(true))
	await _kare("edirne_3_cozdu", 0.6)
	cam.fov = f0
