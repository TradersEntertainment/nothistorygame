extends Node3D
## G38: glb katalog sayfası. ad=a,b,c dizin=res://assets/models/g/esya cik=/yol.png
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _ready() -> void:
	var diz := _arg("dizin", "res://assets/models/g/esya")
	var adlar := _arg("ad").split(",", false)
	var sut := int(_arg("sut", "6"))
	var sv := SubViewport.new()
	sv.own_world_3d = true
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.msaa_3d = Viewport.MSAA_4X
	add_child(sv)
	var we := {"environment": Environment.new()}
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.6, 0.66)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(1, 1, 1)
	we.environment.ambient_light_energy = 0.6
	var li := DirectionalLight3D.new()
	li.rotation_degrees = Vector3(-45, 35, 0)
	sv.add_child(li)
	var sat := (adlar.size() + sut - 1) / sut
	var kam := Camera3D.new()
	kam.projection = Camera3D.PROJECTION_ORTHOGONAL
	sv.add_child(kam)
	kam.environment = we.environment
	kam.current = true
	var W := sut * 1.25
	var H := sat * 1.4
	kam.size = H
	sv.size = Vector2i(int(1500), int(1500 * H / W))
	kam.position = Vector3(W * 0.5 - 0.625, -H * 0.5 + 0.7, 5)
	for i in adlar.size():
		var a := adlar[i]
		var kok := Node3D.new()
		sv.add_child(kok)
		kok.position = Vector3((i % sut) * 1.25, -(i / sut) * 1.4, 0)
		var ps = load(a if a.begins_with("res:") else diz + "/" + a + ".glb")
		if ps == null:
			continue
		var n := ps.instantiate() as Node3D
		var d := Node3D.new()
		kok.add_child(d)
		d.add_child(n)
		d.rotation_degrees = Vector3(float(_arg("rx", "25")), float(_arg("ry", "-30")), 0)
		var ab := AABB(); var ilk := true
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var b := kok.global_transform.affine_inverse() * m.global_transform * m.get_aabb()
			ab = b if ilk else ab.merge(b)
			ilk = false
		var s := 1.05 / maxf(ab.size.x, maxf(ab.size.y, 0.001))
		d.scale *= s
		d.position = -ab.get_center() * s
		var l := Label3D.new()
		l.text = a.get_file().replace(".glb", "")
		l.font_size = 40
		l.pixel_size = 0.0022
		l.position = Vector3(0, -0.62, 1)
		l.modulate = Color.BLACK
		l.outline_modulate = Color.WHITE
		kok.add_child(l)
	for i in 6:
		await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_jpg(_arg("cik", "/tmp/kat.jpg"), 0.9)
	get_tree().quit()
