extends Node3D
## buro_kare.tscn -- out=<dizin> : Zaman Bürosu, Nihat'ın odası; oyuncunun durduğu yerlerden. YALNIZ=ad,ad ; KISISIZ=1
func _ready() -> void:
	var out := "/root/is/w20/cevre/b"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	var t0 := Time.get_ticks_msec()
	var b := Bureau.new()
	add_child(b)
	print("KURULUM ms=", Time.get_ticks_msec() - t0)
	var n: Person = null
	if OS.get_environment("KISISIZ") != "1":
		n = Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true, "hair": Color("3a2a1e"), "skin": Color("ecb892")})
		n.position = Bureau.NIHAT_OFFICE_POS
		add_child(n)
		n.face_toward(Bureau.SPAWN_POS)
	var c := Camera3D.new()
	add_child(c)
	c.make_current()
	for i in 40:
		await get_tree().process_frame
	var A := {
		"oyuncu": [Vector3(0.0, 1.62, 1.2), Vector3(0.1, 1.15, 4.6), 75.0],
		"giris": [Vector3(-0.35, 1.62, 0.25), Vector3(0.5, 1.05, 4.8), 75.0],
		"pencere": [Vector3(-1.6, 1.62, 1.7), Vector3(3.0, 1.35, 3.1), 75.0],
		"dolap": [Vector3(1.3, 1.62, 1.6), Vector3(-2.9, 1.1, 3.4), 75.0],
		"masa": [Vector3(-0.35, 1.62, 3.0), Vector3(0.15, 0.8, 4.35), 62.0],
		"geri": [Vector3(-1.9, 1.62, 5.4), Vector3(0.9, 1.0, 0.0), 75.0],
	}
	var yalniz := OS.get_environment("YALNIZ")
	for k: String in A:
		if yalniz != "" and not k in yalniz.split(","):
			continue
		c.fov = A[k][2]
		c.global_position = A[k][0]
		c.look_at(A[k][1])
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.92)
		print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
