extends Node3D
## Mum, kandil, uzak ateş, fitil koru ve düşman tüfeğinin fitili: yakından tek pano. C:/oyun/kare/ajan/alev/mum.jpg
const Alev := preload("res://scripts/level/namlu_alevi.gd")
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("C:/oyun/kare/ajan/alev")
	var c := Camera3D.new(); add_child(c); c.fov = 45; c.position = Vector3(0, 1.35, 1.5); c.look_at(Vector3(0, 1.15, 0)); c.make_current()
	var ev := Environment.new(); ev.background_mode = Environment.BG_COLOR; ev.background_color = Color("141722"); ev.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	ev.ambient_light_color = Color("5a5f78"); ev.ambient_light_energy = 0.7; ev.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new(); we.environment = ev; add_child(we)
	var l := OmniLight3D.new(); l.position = Vector3(0, 1.8, 0.8); l.light_color = Color("ffc890"); l.omni_range = 4; add_child(l)
	Props.cyl(self, 0.012, 0.2, Vector3(-0.6, 1.1, 0), Color("f4ecd0"), Vector3.ZERO, 8); Flame.mum(self, Vector3(-0.6, 1.198, 0), 0.055)
	Props.cyl(self, 0.035, 0.22, Vector3(-0.4, 1.1, 0), Color("f4eed8"), Vector3.ZERO, 12); Flame.mum(self, Vector3(-0.4, 1.205, 0), 0.11)
	Props.cyl(self, 0.05, 0.1, Vector3(-0.2, 1.1, 0), Color(0.9, 0.95, 1.0, 0.5), Vector3.ZERO, 8, 0.07)
	Flame.scatter_flames(self, [Transform3D(Basis.IDENTITY.scaled(Vector3(0.045, 0.1, 0.045)), Vector3(-0.2, 1.13, 0))])
	Props.cyl(self, 0.007, 0.09, Vector3(0.0, 1.13, 0), Color("b8a478"), Vector3(0, 0, 6), 6)
	Alev.kor_guc(Alev.kor(self, Vector3(-0.005, 1.18, 0), 0.008), 2.0)
	var g := Node3D.new(); add_child(g); g.position = Vector3(0.28, 1.15, 0); g.rotation.y = PI * 0.42; Blades.tufek(g, -0.115)
	var kf := g.get_node_or_null("Fitil") as Node3D
	var k := Alev.kor(self, kf.global_position, 0.007); Alev.kor_guc(k, 5.0)
	for i in 40: await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/ajan/alev/mum.jpg", 0.93)
	c.position = kf.global_position + Vector3(0.1, 0.12, 0.45); c.look_at(kf.global_position)
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/ajan/alev/fitil.jpg", 0.93)
	print("MUM bitti"); get_tree().quit()
