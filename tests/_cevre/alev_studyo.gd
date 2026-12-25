extends Node3D
## Alev stüdyosu: kamp ateşi, yer ocağı, mangal, meşale, kütük yığını yangını ve mum; gece ve gündüz yakından
const Mutfak := preload("res://scripts/level/mutfak.gd")

func _ready() -> void:
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("141a2c")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("5a6488")
	e.ambient_light_energy = 0.45
	we.environment = e
	add_child(we)
	var g := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	g.mesh = pm
	g.material_override = Props.mat(Color("5c4c38"), 0.0, false, "", false)
	add_child(g)
	Night.campfire(self, Vector3(0, 0, 0))
	var o := Node3D.new()
	add_child(o)
	o.position = Vector3(2.6, 0, 0)
	Mutfak.yer_ocagi(o, 0.5, 3)
	Mutfak.demir_mangal(self, Vector3(4.6, 0, 0))
	Night.torch(self, Vector3(6.2, 0, 0), 1.7)
	var y := Node3D.new()
	add_child(y)
	y.position = Vector3(-5.0, 0, -2.0)
	Mutfak.ates_kume(y, 0.0, 1.3, 3.6)
	for i in 3:
		Props.cyl(self, 0.02, 0.2, Vector3(8.0 + i * 0.15, 1.0, 0), Color("efe3c4"))
		Flame.tongue(self, Vector3(8.0 + i * 0.15, 1.095, 0), 0.05, 0.1)
	var c := Camera3D.new()
	add_child(c)
	c.current = true
	await get_tree().create_timer(1.5).timeout
	for k: Array in [["kamp", Vector3(0.7, 1.5, 1.3), Vector3(0, 0.42, 0), 50.0], ["ocak", Vector3(2.6, 0.9, 1.6), Vector3(2.6, 0.35, 0), 50.0], ["mangal", Vector3(4.6, 1.1, 1.2), Vector3(4.6, 0.62, 0), 45.0],
			["mesale", Vector3(6.2, 1.7, 1.5), Vector3(6.2, 1.8, 0), 50.0], ["yangin", Vector3(-5, 1.6, 4.5), Vector3(-5, 1.8, -2), 50.0], ["mum", Vector3(8.15, 1.15, 0.6), Vector3(8.15, 1.1, 0), 45.0],
			["kamp2", Vector3(1.2, 1.7, 3.2), Vector3(0.4, 0.5, 0), 60.0], ["kamp3", Vector3(0, 1.0, 1.9), Vector3(0, 0.5, 0), 50.0]]:
		c.global_position = k[1]
		c.look_at(k[2])
		c.fov = k[3]
		await get_tree().create_timer(0.45).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/ajan/ordugah/alev_%s.jpg" % k[0], 0.92)
	print("ALEV bitti")
	get_tree().quit()
