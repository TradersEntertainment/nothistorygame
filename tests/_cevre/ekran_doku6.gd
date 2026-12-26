extends Node3D
## Yükleme sırasında 3B çizim kapalıyken gelen kamera: sonradan açılan görünmezlik perdesi kara mı? (27 Aralık)
var ov: ColorRect
func _ready() -> void:
	for a in OS.get_cmdline_user_args():          # eski hâlini dene: -- C:/…/eski.gd ya da -- yok
		for n in Fx.get_children():
			if n.get_script() == load("res://scripts/ui/ekran_kopya.gd"): n.free()
		if a != "yok":
			var g2 := GDScript.new(); g2.source_code = FileAccess.get_file_as_string(a); g2.reload(); Fx.add_child(g2.new())
	get_tree().root.disable_3d = true
	var c := Camera3D.new(); add_child(c); c.position = Vector3(0, 0, 4); c.make_current()
	var mi := MeshInstance3D.new(); mi.mesh = SphereMesh.new(); add_child(mi)
	var ev := Environment.new(); ev.background_mode = Environment.BG_COLOR; ev.background_color = Color(0.2, 0.5, 0.8)
	var we := WorldEnvironment.new(); we.environment = ev; add_child(we)
	var cl := CanvasLayer.new(); cl.layer = -1; add_child(cl)
	ov = ColorRect.new(); ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cl.add_child(ov); ov.visible = false
	var g: Node = load("res://scripts/player/nihat_powers.gd").new()
	ov.material = g.call("_veil_material"); g.free()
	for i in 20: await get_tree().process_frame
	get_tree().root.disable_3d = false
	for i in 10: await get_tree().process_frame
	var a := await olc("perdesiz"); ov.visible = true; var b := await olc("perde acik")
	(ov.material as ShaderMaterial).set_shader_parameter("k", 1.0); var d := await olc("perde tam")
	print("PERDE ", "PASS" if b.get_luminance() > a.get_luminance() * 0.7 and d.get_luminance() > a.get_luminance() * 0.5 else "FAIL")
	get_tree().quit()
func olc(ad: String) -> Color:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	var r := im.get_pixel(im.get_width() / 5, im.get_height() / 2)
	print("EKRAN ", ad, " ", r)
	return r
