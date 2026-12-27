extends Node3D
var ov: ColorRect
var cl: CanvasLayer
var c: Camera3D
func sh2(k: String) -> ShaderMaterial:
	var sh := Shader.new(); sh.code = k
	var m := ShaderMaterial.new(); m.shader = sh; return m
func ortu(once: Color, mip := false) -> void:
	if cl: cl.free()
	cl = CanvasLayer.new(); cl.layer = 4; add_child(cl)
	if once.a > 0.0:
		var on := ColorRect.new(); on.color = once; on.size = Vector2(1280, 300); cl.add_child(on)
	ov = ColorRect.new(); ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cl.add_child(ov)
	ov.material = sh2("shader_type canvas_item; uniform sampler2D s : hint_screen_texture, %s; void fragment(){ COLOR = vec4(textureLod(s, SCREEN_UV, %s).rgb, 1.0); }" % ["filter_linear_mipmap" if mip else "filter_linear", "5.0" if mip else "0.0"])
func _ready() -> void:
	c = Camera3D.new(); add_child(c); c.position = Vector3(0, 0, 4)
	var mi := MeshInstance3D.new(); mi.mesh = SphereMesh.new(); add_child(mi)
	var l := DirectionalLight3D.new(); add_child(l)
	var ev := Environment.new(); ev.background_mode = Environment.BG_COLOR; ev.background_color = Color(0.2, 0.5, 0.8)
	var we := WorldEnvironment.new(); we.environment = ev; add_child(we)
	ortu(Color(0, 0, 0, 0)); await olc("A bos")
	ortu(Color(0, 1, 0, 1)); await olc("B once yesil")
	ortu(Color(0, 1, 0, 1), true); await olc("B2 once yesil mip")
	ortu(Color(0, 0, 0, 0)); await olc("C yine bos")
	for mod in ["texture(s, SCREEN_UV).rgb", "vec3(1.0,0.0,0.0)"]:
		var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(0.02, 0.02); q.mesh = qm; c.add_child(q); q.position = Vector3(0, 0, -1.0)
		q.material_override = sh2("shader_type spatial; render_mode unshaded; uniform sampler2D s : hint_screen_texture, filter_linear_mipmap; void fragment(){ ALBEDO = %s; ALPHA = 0.5; }" % mod)
		await olc("D 3b dortgen %s" % mod)
		ortu(Color(0, 0, 0, 0), true); await olc("D2 mip")
		q.free()
		ortu(Color(0, 0, 0, 0)); await olc("E dortgen gitti")
		await olc("E2")
		get_viewport().size = get_viewport().size + Vector2i(2, 0)
		await olc("F boy degisti")
	get_tree().quit()
func olc(ad: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(1, 1, Image.INTERPOLATE_BILINEAR)
	print("EKRAN ", ad, " ", im.get_pixel(0, 0))
