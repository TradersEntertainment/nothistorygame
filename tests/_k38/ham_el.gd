extends Node3D
## G38: ham GLB'lerin elleri yan yana (oyuna kurmadan). glb=<yol,yol> cik=<jpg>; sütun: L sırt, L avuç, R sırt, R avuç
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _ready() -> void:
	KumOva.kur(self)
	var kam := Camera3D.new()
	kam.fov = 20.0
	add_child(kam)
	kam.current = true
	var yol := _arg("glb").split(",")
	var ks: Array = []
	for i in yol.size():
		var d := GLTFDocument.new()
		var st := GLTFState.new()
		d.append_from_file(yol[i], st)
		var n: Node3D = d.generate_scene(st)
		add_child(n)
		n.position = Vector3(0, 0, -3.0 * i)
		for ap in n.find_children("*", "AnimationPlayer", true, false):
			(ap as AnimationPlayer).stop()
		ks.append(n.find_children("*", "Skeleton3D", true, false)[0])
	for i in 10:
		await get_tree().process_frame
	var g := 380
	var atl := Image.create(g * 4, g * ks.size(), false, Image.FORMAT_RGB8)
	get_window().size = Vector2i(g, g)
	for i in ks.size():
		var sk: Skeleton3D = ks[i]
		var j := 0
		for y in ["L_", "R_"]:
			var e: Vector3 = sk.global_transform * sk.get_bone_global_rest(sk.find_bone(y + "Middle1")).origin
			for yon in [Vector3(0.05, 1, 0.35), Vector3(0.05, -1, 0.35)]:
				kam.position = e + (yon as Vector3).normalized() * 0.62
				kam.look_at(e)
				for k in 3:
					await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				im.resize(g, g, Image.INTERPOLATE_LANCZOS)
				atl.blit_rect(im, Rect2i(0, 0, g, g), Vector2i(j * g, i * g))
				j += 1
	atl.save_jpg(_arg("cik", "/tmp/ham.jpg"), 0.9)
	get_tree().quit()
