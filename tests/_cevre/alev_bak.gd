extends Node3D
## Namlu alevine bakış: yandan, arkadan (oyuncu gibi), önden; gece ve gündüz zemini. Kareler C:/oyun/kare/ajan/alev/
const Alev := preload("res://scripts/level/namlu_alevi.gd")
func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("C:/oyun/kare/ajan/alev")
	var c := Camera3D.new(); add_child(c); c.fov = 70; c.make_current()
	var ev := Environment.new(); ev.background_mode = Environment.BG_COLOR; ev.glow_enabled = false
	var we := WorldEnvironment.new(); we.environment = ev; add_child(we)
	var boru := MeshInstance3D.new(); var cm := CylinderMesh.new(); cm.top_radius = 0.016; cm.bottom_radius = 0.02; cm.height = 1.0; boru.mesh = cm
	boru.rotation.x = -PI / 2; boru.position = Vector3(0, 0, 0.5); add_child(boru)
	var tut := Node3D.new(); add_child(tut); tut.position = Vector3(0, 0.03, 0.75)
	for i in 20: await get_tree().process_frame
	var n := 0
	for ze: Color in [Color("10142a"), Color("5a6672")]:
		ev.background_color = ze
		for g: Array in [[Vector3(1.5, 0.2, 0.1), Vector3(0, 0, -0.1)], [Vector3(-0.05, 0.14, 1.15), Vector3(0.02, 0, -1)], [Vector3(0.9, 0.3, -2.2), Vector3(0, 0, 0)]]:
			c.position = g[0]; c.look_at(g[1])
			for k in 2:
				Alev.namlu(self, Vector3(0, 0, -0.01), Vector3(0, 0, -1), 0.55, 1.0)
				Alev.tava(tut, Vector3.ZERO, 0.075, 1.0)
				await get_tree().create_timer(0.36 + 0.3 * k).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/ajan/alev/a%02d.jpg" % n, 0.9); n += 1
				await get_tree().create_timer(1.0).timeout
	print("ALEV bitti ", n)
	get_tree().quit()
