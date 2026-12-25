extends Node3D
var ov: ColorRect
func _ready() -> void:
	var c := Camera3D.new(); add_child(c); c.position = Vector3(0, 0, 4)
	var mi := MeshInstance3D.new(); mi.mesh = SphereMesh.new(); add_child(mi)
	var l := DirectionalLight3D.new(); add_child(l)
	var ev := Environment.new(); ev.background_mode = Environment.BG_COLOR; ev.background_color = Color(0.2, 0.5, 0.8); ev.glow_enabled = true; ev.adjustment_enabled = true; ev.adjustment_saturation = 1.2
	var we := WorldEnvironment.new(); we.environment = ev; add_child(we)
	var cl := CanvasLayer.new(); cl.layer = 4; add_child(cl)
	ov = ColorRect.new(); ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cl.add_child(ov)
	var sh := Shader.new(); sh.code = "shader_type canvas_item; uniform sampler2D s : hint_screen_texture, filter_linear; void fragment(){ COLOR = vec4(texture(s, SCREEN_UV).rgb, 1.0); }"
	var m := ShaderMaterial.new(); m.shader = sh; ov.material = m
	add_child(load("res://scripts/ui/ekran_kopya.gd").new())
	for r in [Color(0.2, 0.5, 0.8), Color(0.8, 0.3, 0.1), Color(0.1, 0.7, 0.2)]:
		ev.background_color = r
		await olc("ortulu"); ov.visible = false; await olc("ortusuz"); ov.visible = true
	get_window().size = Vector2i(1600, 900); await olc("boy 1600"); ov.visible = false; await olc("  ortusuz"); ov.visible = true
	get_viewport().msaa_3d = Viewport.MSAA_2X; await olc("msaa2"); ev.background_color = Color(0.5, 0.5, 0.1); await olc("renk"); ov.visible = false; await olc("  ortusuz")
	get_tree().quit()
func olc(ad: String) -> void:
	for i in 8: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(1, 1, Image.INTERPOLATE_BILINEAR)
	print("EKRAN ", ad, " ", im.get_pixel(0, 0))
