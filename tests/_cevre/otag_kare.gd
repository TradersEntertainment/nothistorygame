extends Node3D
## otag_kare.tscn -- out=<dizin> : otağda Fatih ve Nihat; KODBAS=1 kodla çizilen başlar
const KB := preload("res://tests/_cevre/kod_bas.gd")

func _ready() -> void:
	var out := "/root/is/w20/cevre/o"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	var h := OtagHall.new()
	add_child(h)
	var n := Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true, "hair": Color("3a2a1e"), "skin": Color("ecb892")})
	n.position = Vector3(-0.9, 0, -2.6)
	n.rotation.y = 0.35
	add_child(n)
	var c := Camera3D.new()
	c.fov = 72.0
	add_child(c)
	c.make_current()
	c.global_position = Vector3(0.2, 1.62, -0.6)
	c.look_at(Vector3(0, 1.4, -6))
	for i in 60:
		await get_tree().process_frame
	if OS.get_environment("KODBAS") == "1":
		KB.tak(h.fatih, "fatih")
		if FileAccess.file_exists("/root/is/blender/hikmet/oyun/nihat_bas_d.glb"):
			KB.tak(n, "nihat")
		for i in 6:
			await get_tree().process_frame
	if OS.get_environment("KARMAT") != "":
		for q in find_children("*", "Person", true, false):
			KB.uydur(q, int(OS.get_environment("KARMAT")))
	var fb := h.fatih.global_position + Vector3(0, 1.62, 0)
	var nb := n.global_position + Vector3(0, 1.5, 0)
	var A := {"oyuncu": [Vector3(0.45, 1.62, -0.9), Vector3(-0.1, 1.65, -6.0)], "fatih": [fb + Vector3(0.35, 0.02, 1.25), fb + Vector3(0, -0.02, 0)], "fatih_yan": [fb + Vector3(1.05, 0.05, 0.55), fb + Vector3(0, 0.02, 0)],
		"nihat": [nb + Vector3(0.45, 0.1, 0.95), nb], "nihat_boy": [n.global_position + Vector3(0.9, 1.55, 2.0), n.global_position + Vector3(0, 1.0, 0)],
		"fatih_a": [fb + Vector3(0.35, 0.02, 1.25), fb + Vector3(0, -0.02, 0)], "nihat_a": [nb + Vector3(0.45, 0.1, 0.95), nb]}
	var yalniz := OS.get_environment("YALNIZ")
	for k: String in A:
		if yalniz != "" and not k in yalniz.split(","):
			continue
		var w := {"agiz_ac": 0.75} if k.ends_with("_a") else {}
		KB.bicim(h.fatih, w)
		KB.bicim(n, w)
		c.global_position = A[k][0]
		c.look_at(A[k][1])
		for i in 10:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.92)
		print("KARE ", k, " ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
