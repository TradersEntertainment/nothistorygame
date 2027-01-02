extends Node3D
## OYUNCUNUN ELİNDE GÖSTERİLEN EŞYA: show_prop(tür) kareleri, oyuncunun gözünden ve elin yakınından. --tur=handset,tea,... --kare=klasör
var tur := ["handset"]
var kare := "C:/oyun/kare/tur3/ortak_el/sol_el"

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tur="): tur = Array(a.trim_prefix("--tur=").split(","))
		elif a.begins_with("--kare="): kare = a.trim_prefix("--kare=")
	DirAccess.make_dir_recursive_absolute(kare)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("8a9098")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8ccd4")
	e.ambient_light_energy = 0.7
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-50, 30, 0)
	add_child(g)
	Props.solid(self, Vector3(20, 0.2, 20), Vector3(0, -0.1, 0), Color("6a6258"))
	var p := Player.new()
	add_child(p)
	p.global_position = Vector3(0, 0.05, 0)
	await get_tree().create_timer(2.0).timeout
	p.camera.current = true
	for t: String in tur:
		p.show_prop(t, 6.0)
		await get_tree().create_timer(1.6).timeout
		await _cek("%s_goz" % t)
		if p.camera != null and is_instance_valid(p._prop_item):
			var c := Camera3D.new()
			c.near = 0.01
			c.fov = 50.0
			p.camera.add_child(c)
			var o: Vector3 = p._prop_item.position
			for k: Array in [["on", Vector3(0.0, 0.03, 0.22)], ["sag", Vector3(0.24, 0.02, 0.05)], ["arka", Vector3(0.08, 0.02, -0.24)]]:
				c.transform = Transform3D(Basis.looking_at(-(k[1] as Vector3)), o + (k[1] as Vector3))
				c.current = true
				await _cek("%s_%s" % [t, k[0]])
			p.camera.current = true
			c.queue_free()
		await get_tree().create_timer(6.0).timeout
	print("SOLEL tamam")
	get_tree().quit()

func _cek(ad: String) -> void:
	for i in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [kare, ad], 0.9)
	print("SOLEL ", ad)
