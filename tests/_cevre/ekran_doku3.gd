extends Node3D
var ov: ColorRect
var cl: CanvasLayer
func sh2(k: String) -> ShaderMaterial:
	var sh := Shader.new(); sh.code = k
	var m := ShaderMaterial.new(); m.shader = sh; return m
func _ready() -> void:
	var c := Camera3D.new(); add_child(c); c.position = Vector3(0, 0, 4)
	var mi := MeshInstance3D.new(); mi.mesh = SphereMesh.new(); add_child(mi)
	var l := DirectionalLight3D.new(); add_child(l)
	var ev := Environment.new(); ev.background_mode = Environment.BG_COLOR; ev.background_color = Color(0.2, 0.5, 0.8)
	var we := WorldEnvironment.new(); we.environment = ev; add_child(we)
	for t in [["yok", Vector2.ZERO, 0.0], ["1px a.02", Vector2(1, 1), 0.02], ["2px a.004", Vector2(2, 2), 0.004], ["2px a0", Vector2(2, 2), 0.0], ["tam a.01", Vector2(1280, 720), 0.01]]:
		for mip in ["filter_linear", "filter_linear_mipmap"]:
			cl = CanvasLayer.new(); cl.layer = 4; add_child(cl)
			if t[1] != Vector2.ZERO:
				var on := ColorRect.new(); on.color = Color(0, 0, 0, t[2]); on.size = t[1]; cl.add_child(on)
			ov = ColorRect.new(); ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cl.add_child(ov)
			ov.material = sh2("shader_type canvas_item; uniform sampler2D s : hint_screen_texture, %s; void fragment(){ COLOR = vec4(textureLod(s, SCREEN_UV, %s).rgb, 1.0); }" % [mip, "5.0" if mip.ends_with("mipmap") else "0.0"])
			await olc("%s %s" % [t[0], mip])
			cl.queue_free()
	# alt katmanda baska oge varken
	var alt := CanvasLayer.new(); alt.layer = 2; add_child(alt); var ar := ColorRect.new(); ar.size = Vector2(4, 4); ar.color = Color(0, 0, 0, 0.02); alt.add_child(ar)
	cl = CanvasLayer.new(); cl.layer = 4; add_child(cl)
	ov = ColorRect.new(); ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cl.add_child(ov)
	ov.material = sh2("shader_type canvas_item; uniform sampler2D s : hint_screen_texture, filter_linear; void fragment(){ COLOR = vec4(texture(s, SCREEN_UV).rgb, 1.0); }")
	await olc("alt katmanda oge")
	get_tree().quit()
func olc(ad: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(1, 1, Image.INTERPOLATE_BILINEAR)
	print("EKRAN ", ad, " ", im.get_pixel(0, 0))
