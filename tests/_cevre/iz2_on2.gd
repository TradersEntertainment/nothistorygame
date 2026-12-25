extends "res://scripts/chapter12.gd"
## Geçici deneme: Sultan küpü çözer, iç oğlanı geri getirir; sonra Edirne'de şehzadenin elindeki küp (kapak.sh 12 --kod ile).
const YER := "D:/oyun_gecici/iz2/"


func _kare(ad: String, sn := 1.0) -> void:
	await get_tree().create_timer(sn).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(YER + ad + ".jpg", 0.93)
	print("KAPAK ", ad)


func _run() -> void:
	hud.set_fade(0.0)
	player.global_position = OtagHall.TOLGA_SPOT + Vector3(0, 0.05, 0)
	player.face(hall.fatih.global_position + Vector3(0, 1.4, 0))
	hall.fatih.look_target = player
	GameState.bag.assign(["phone", "cube"])
	GameState.flags["cube_one_face"] = false
	GameState.flags.erase("cube_solved_now")
	hud.update_bag(GameState.bag)
	await get_tree().create_timer(1.5).timeout
	GameState.autotest = true
	GameState.pace = true
	GameState.autotest_variant = "hikmet"
	_izle()
	await _items(false)
	print("IZ2 bayrak one_face=", GameState.flags.get("cube_one_face"), " now=", GameState.flags.has("cube_solved_now"))
	await _edirne()
	print("IZ2 BITTI")
	get_tree().quit()


func _izle() -> void:
	var cam := get_viewport().get_camera_3d()
	var f0 := cam.fov
	while not _shown.has("cube"):
		await get_tree().process_frame
	while hall.fatih.rig._held == null:
		await get_tree().process_frame
	cam.fov = 26.0
	await _kare("sultan_1_aldi", 1.2)
	while not GameState.flags.has("cube_solved_now"):
		await get_tree().process_frame
	await _kare("sultan_2_cozdu", 0.8)
	cam.fov = f0
	var k := 0
	while GameState.flags.has("cube_solved_now") and k < 9:
		await _kare("sultan_3_donus_%d" % k, 1.0)
		k += 1


func _edirne() -> void:
	GameState.autotest = false
	GameState.pace = false
	GameState.flags["cube_one_face"] = true
	var b := Bureau.new()
	add_child(b)
	var e: Node = load("res://scripts/interlude_edirne.gd").new()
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
