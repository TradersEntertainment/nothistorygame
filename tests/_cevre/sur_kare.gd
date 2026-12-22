extends Node
## sur_kare.tscn -- out=<dizin> : 18B'yi kurar, akışı durdurur, topun çevresinden kareler (arayüz gizli)
func _ready() -> void:
	var out := "/root/is/w21/top/kare"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	var b: Node3D = (load("res://scenes/chapter18b.tscn") as PackedScene).instantiate()
	add_child(b)
	for i in 40:
		await get_tree().process_frame
	var g: Vector3 = b.gun.global_position
	for c in b.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	if b.player != null:
		b.player.visible = false
		b.player.process_mode = Node.PROCESS_MODE_DISABLED
	b.gunner.visible = false
	var cam := Camera3D.new()
	cam.fov = 72.0
	add_child(cam)
	cam.make_current()
	var A := {"oyuncu": [Vector3(0, 1.62, 2.3), Vector3(0, 0.75, -2.0), 72.0], "tas": [Vector3(-1.9, 1.35, 1.5), Vector3(1.6, 0.55, -1.0), 60.0], "yan": [Vector3(3.2, 1.4, 1.2), Vector3(0, 0.55, -0.2), 55.0],
		"boydan": [Vector3(-9.0, 1.62, 0.6), Vector3(6.0, 0.6, -0.7), 70.0], "namlu": [Vector3(0.9, 1.25, 1.0), Vector3(0, 0.7, 0.1), 50.0], "kayik": [Vector3(-13.75, -7.6, -26.6), Vector3(-1.75, -2.1, 1.4), 72.0], "disdan": [Vector3(5.0, -3.0, -16.0), Vector3(0, 0.2, 0), 50.0]}
	var yalniz := OS.get_environment("YALNIZ")
	for k: String in A:
		if yalniz != "" and not k in yalniz.split(","):
			continue
		cam.fov = A[k][2]
		cam.global_position = g + A[k][0]
		cam.look_at(g + A[k][1])
		cam.make_current()
		for i in 8:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.92)
		print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()
