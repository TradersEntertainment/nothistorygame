extends "res://tests/_cevre/tasi_kare.gd"
## İki elin çubuğu sarması: ip, basamak, dikme; oyuncunun gözünden ve iki yandan yakın
##   bash C:/oyun/arac/sahne_kare.sh kavra kavra_kare.tscn --kare=C:/oyun/kare/kavra


func _kos() -> void:
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--kare="):
			yer = q.substr(7)
	DirAccess.make_dir_recursive_absolute(yer)
	ch = _bos_sahne()
	pl = ch.player
	await get_tree().create_timer(1.0).timeout
	pl.frozen = true
	var isik := DirectionalLight3D.new()
	add_child(isik)
	isik.rotation_degrees = Vector3(-42, 35, 0)
	cam = Camera3D.new()
	cam.fov = 34.0
	cam.near = 0.02
	add_child(cam)
	for c: Node in ch.find_children("*", "CanvasLayer", true, false) + get_tree().root.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	var o := WorldEnvironment.new()
	o.environment = Environment.new()
	o.environment.background_mode = Environment.BG_COLOR
	o.environment.background_color = Color("9fb0bd")
	o.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	o.environment.ambient_light_color = Color("c8ced6")
	o.environment.ambient_light_energy = 0.8
	add_child(o)
	var hal := [["ip", 0.017, Vector3.UP, Vector3(0, -0.24, -0.5), Vector3(0, -0.05, -0.5)], ["basamak", 0.027, Vector3.UP, Vector3(-0.13, -0.16, -0.62), Vector3(0.15, -0.16, -0.5)],
		["basamak_yatay", 0.027, Vector3.RIGHT, Vector3(-0.16, -0.16, -0.52), Vector3(0.16, -0.16, -0.52)], ["dikme", 0.041, Vector3.UP, Vector3(-0.2, -0.16, -0.52), Vector3(0.2, -0.16, -0.52)]]
	for don in 1:
		for h: Array in hal:
			var k := Node3D.new()
			pl.camera.add_child(k)
			for n in (1 if h[0] in ["ip", "basamak_yatay"] else 2):
				Props.cyl(k, h[1], 1.2, h[3 + n], Color("6a4d2c"), Vector3(0, 0, 90) if h[2] == Vector3.RIGHT else Vector3.ZERO, 14)
			if h[0] == "ip":
				pl.iki_tut(h[3], h[2], h[4], h[2], h[1])
			else:
				pl.hold_both(h[3], h[4], k, h[2], -h[2] if h[2] == Vector3.RIGHT else h[2], h[1])
			await get_tree().create_timer(1.2).timeout
			pl.camera.make_current()
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			var olc := Vector2(im.get_size()) / get_viewport().get_visible_rect().size
			var orta := (pl.camera.unproject_position(pl.camera.to_global(h[3])) + pl.camera.unproject_position(pl.camera.to_global(h[4]))) * 0.5 * olc
			var en := Vector2i(im.get_width() / 2, im.get_height() / 2)
			im.get_region(Rect2i(Vector2i(orta - Vector2(en) * 0.5).clamp(Vector2i.ZERO, im.get_size() - en), en)).save_png("%s/%s.png" % [yer, h[0]])
			k.queue_free()
	print("KAVRA bitti")
	get_tree().quit()
