extends Node3D
const KB := preload("res://tests/_cevre/kod_bas.gd")
## garaj_kare.tscn -- out=<dizin> : garajı kurar, Hikmet'i koyar, oyuncu gözünden kareler
func _ready() -> void:
	var out := "/root/is/w20/cevre/g"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("out="):
			out = a.trim_prefix("out=")
	DirAccess.make_dir_recursive_absolute(out)
	var g := Garage.new()
	g.outside = OS.get_environment("DISARI") == "1"
	add_child(g)
	var h := Hikmet.new()
	h.position = Vector3(-0.55, 0, 0.35)
	h.rotation.y = 0.25
	add_child(h)
	var c := Camera3D.new()
	c.fov = 72.0
	add_child(c)
	c.make_current()
	for i in (int(OS.get_environment("ISIN")) if OS.has_environment("ISIN") else 50):
		await get_tree().process_frame
	if OS.get_environment("KODBAS") == "1":
		KB.tak(h, "hikmet")
		for i in 10:
			await get_tree().process_frame
	if OS.get_environment("KARMAT") != "":
		KB.uydur(h, int(OS.get_environment("KARMAT")))
	var A := {"oyuncu": [Vector3(0, 1.62, 2.3), Vector3(0, 1.3, -1.6)], "hikmet": [Vector3(0.45, 1.62, 1.75), Vector3(-0.6, 1.25, 0.2)], "sol": [Vector3(-0.6, 1.62, 1.6), Vector3(-3.4, 1.15, -0.8)],
		"sag": [Vector3(0.8, 1.62, 0.6), Vector3(3.4, 1.35, -1.2)], "panel": [Vector3(0.75, 1.6, 0.35), Vector3(1.6, 1.0, -1.1)], "yuz": [Vector3(-0.25, 1.56, 1.05), Vector3(-0.53, 1.5, 0.36)], "yuz34": [Vector3(0.25, 1.56, 0.75), Vector3(-0.53, 1.5, 0.36)], "ses_a": [Vector3(-0.32, 1.52, 0.95), Vector3(-0.53, 1.47, 0.36)], "ses_o": [Vector3(-0.32, 1.52, 0.95), Vector3(-0.53, 1.47, 0.36)], "ses_e": [Vector3(-0.32, 1.52, 0.95), Vector3(-0.53, 1.47, 0.36)], "ses_g": [Vector3(-0.32, 1.52, 0.95), Vector3(-0.53, 1.47, 0.36)], "kapi": [Vector3(-1.2, 1.62, -0.6), Vector3(0.4, 0.9, 3.6)], "sokak": [Vector3(0.2, 1.3, 1.6), Vector3(0.0, 0.8, 6.0)], "ac_a": [Vector3(-1.2, 1.6, 10.0), Vector3(0, 0.6, 3.0)], "ac_b": [Vector3(0.0, 0.55, 3.6), Vector3(-0.55, 1.3, 0.35)], "ac_ab": [Vector3(-0.6, 1.1, 6.8), Vector3(0, 0.6, 3.0)], "cadde": [Vector3(-9.0, 1.6, 9.5), Vector3(12.0, 1.4, 10.5)], "karsi": [Vector3(0.0, 1.6, 7.5), Vector3(5.0, 2.6, 17.0)], "cephe": [Vector3(3.5, 1.7, 13.0), Vector3(-1.0, 2.2, 3.2)], "arka": [Vector3(0.6, 1.62, -0.3), Vector3(-0.6, 1.3, 3.0)]}
	var yalniz := OS.get_environment("YALNIZ")
	for k in A:
		if yalniz != "" and not k in yalniz.split(","):
			continue
		h.visible = k in ["hikmet", "oyuncu", "yuz", "yuz34"] or k.begins_with("ses_")
		if k.begins_with("ses_"):
			KB.bicim(h, {"ses_a": {"agiz_ac": 0.8}, "ses_o": {"agiz_ac": 0.35, "agiz_o": 1.0}, "ses_e": {"agiz_ac": 0.3, "agiz_e": 1.0}, "ses_g": {"gulumse": 1.0, "goz_kirp": 1.0}}[k])
		c.global_position = A[k][0]
		c.look_at(A[k][1])
		for i in (int(OS.get_environment("BEKLE")) if OS.has_environment("BEKLE") else 14):
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, k], 0.92)
		print("KARE ", k, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	get_tree().quit()
