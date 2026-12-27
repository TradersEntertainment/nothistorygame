extends Node
## Otağın içinden kapıya bakan kareler, bölümün kendisi açılarak: --bolum=12 --out=<klasör> ; oyuncunun göz boyu ve görüş açısı
func _ready() -> void:
	var b := "12"
	var o := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bolum="):
			b = a.trim_prefix("--bolum=")
		elif a.begins_with("--out="):
			o = a.trim_prefix("--out=")
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	seed(1453)
	var s: Node = (load("res://scenes/chapter%s.tscn" % b) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(s)
	for i in 60:
		await get_tree().process_frame
	var hall: Node3D = null
	for n in s.find_children("*", "Node3D", true, false):
		if n is OtagHall:
			hall = n
	if hall == null:
		hall = OtagHall.new()
		s.add_child(hall)
		for i in 60:
			await get_tree().process_frame
	for c in s.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	var cam := Camera3D.new()
	cam.fov = 75.0
	hall.add_child(cam)
	cam.make_current()
	for k: Array in [["orta", Vector3(0, 1.62, -0.6), Vector3(0, 1.7, 9)], ["taht", Vector3(0, 1.62, -4.0), Vector3(0, 1.8, 9)],
			["yan", Vector3(4.5, 1.62, 1.0), Vector3(0, 1.7, 9)], ["esik", Vector3(0.3, 1.62, 6.8), Vector3(-1.0, 1.7, 14)],
			["ic", Vector3(0, 1.62, 6.5), Vector3(0, 1.8, -6)]]:
		if OS.has_environment("YALNIZ") and k[0] != OS.get_environment("YALNIZ"):
			continue
		cam.look_at_from_position(hall.global_transform * (k[1] as Vector3), hall.global_transform * (k[2] as Vector3))
		for i in 12:
			await get_tree().process_frame
			cam.make_current()
		get_viewport().get_texture().get_image().save_jpg(o.path_join("%s_%s.jpg" % [b, k[0]]), 0.92)
		print("OTAGKARE %s %s ucgen=%d cizim=%d" % [b, k[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_tree().quit()
