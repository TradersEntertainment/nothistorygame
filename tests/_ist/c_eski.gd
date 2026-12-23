extends Node3D
## Çalışma sondası (teslim edilmez): eski dünyanın Ayasofya bölümü (ByzCity "aya"), üç kare
func _ready() -> void:
	ProjectSettings.set_setting("rendering/limits/time/time_rollover_secs", 0.000001)
	var arg := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() == 2 else "1"
	var c := ByzCity.new()
	c.part = "aya"
	add_child(c)
	var cam := Camera3D.new()
	cam.far = 6000.0
	add_child(cam)
	cam.current = true
	cam.fov = 70.0
	for n in find_children("*", "", true, false):          # yürüyen ve eklemli kişi durur
		if String(n.name).begins_with("CityLife") or (n.get_script() != null and "kisi_eklem" in String((n.get_script() as Script).resource_path)):
			n.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 6:
		await get_tree().process_frame
	if not arg.has("out"):
		print("CESKI ", load("res://scripts/world/ist/semt/semt_eski.gd").ozet)
		get_tree().quit()
		return
	DirAccess.make_dir_recursive_absolute(String(arg["out"]))
	for k: Array in [["on", Vector3(-8, 1.7, -44), Vector3(-14, 6, -70)], ["yan", Vector3(-34, 1.7, -50), Vector3(0, 1.0, -58)], ["ust", Vector3(-10, 26, -28), Vector3(-14, 0, -58)]]:
		cam.global_position = k[1]
		cam.look_at(k[2])
		for i in 5:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(String(arg["out"]).path_join("aya_eski_%s.jpg" % k[0]), 0.88)
		print("CESKI ", k[0], " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
