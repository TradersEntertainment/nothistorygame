extends Node3D
## yatak_kare.tscn -- out=<dizin> : Bölüm 1'in yatak odası, oyunun kamera yerlerinden
func _ready() -> void:
	var out := "/root/is/w20/cevre/y"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	var t0 := Time.get_ticks_msec()
	var g := Garage.new()
	g.outside = OS.get_environment("DISARI") == "1"
	add_child(g)
	g.visible = false
	var t1 := Time.get_ticks_msec()
	var b := Bedroom.new()
	add_child(b)
	print("KURULUM garaj_ms=", t1 - t0, " yatak_ms=", Time.get_ticks_msec() - t1)
	var c := Camera3D.new()
	add_child(c)
	c.make_current()
	for i in 4:
		await get_tree().process_frame
	var eye := b.world(Bedroom.PILLOW + Vector3(0.05, 0.1, 0.1))
	var st := b.world(Bedroom.STAND) + Vector3(0, 1.62, 0)
	var A := {
		"1_yatis": [eye, b.world(Bedroom.LIE_LOOK), 62.0, 0],
		"2_telefon": [eye, b.world(Bedroom.PHONE), 62.0, 1],
		"3_pencere": [eye, b.world(Bedroom.WINDOW), 62.0, 0],
		"4_ayakta": [st, b.world(Bedroom.SLIPPER_REST), 75.0, 0],
		"5_kapi": [st, b.world(Bedroom.DOOR) + Vector3(0, 1.2, -0.2), 75.0, 0],
		"6_masa": [b.world(Vector3(0.2, 1.62, 0.1)), b.world(Vector3(1.7, 0.9, -0.5)), 75.0, 0],
		"7_yatak": [b.world(Vector3(0.3, 1.62, 1.52)), b.world(Vector3(-1.2, 0.6, -0.9)), 75.0, 0],      # sandalyenin önünden: ceket kadrajı kapatmasın
		"8_disari": [b.world(Vector3(0.3, 1.6, -1.15)), b.world(Vector3(0.0, -0.3, -9.0)), 75.0, 0],
		"9_cam": [b.world(Vector3(0.75, 1.62, -0.6)), b.world(Vector3(-0.5, 1.1, -6.0)), 75.0, 0],
	}
	var yalniz := OS.get_environment("YALNIZ")
	for k: String in A:
		if yalniz != "" and not k.substr(0, 1) in yalniz.split(","):
			continue
		c.fov = A[k][2]
		c.global_position = A[k][0]
		c.look_at(A[k][1])
		b.set_ringing(A[k][3] == 1)
		for i in 3:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.92)
		print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
