extends Node3D
var ov: ColorRect
var cl: CanvasLayer
func sh2(k: String) -> ShaderMaterial:
	var sh := Shader.new(); sh.code = k
	var m := ShaderMaterial.new(); m.shader = sh; return m
func _ready() -> void:
	var kok := Node3D.new(); add_child(kok)
	var c := Camera3D.new(); kok.add_child(c); c.position = Vector3(0, 0, 4)
	var mi := MeshInstance3D.new(); mi.mesh = SphereMesh.new(); kok.add_child(mi)
	var l := DirectionalLight3D.new(); kok.add_child(l)
	var ev := Environment.new(); ev.background_mode = Environment.BG_COLOR; ev.background_color = Color(0.2, 0.5, 0.8)
	var we := WorldEnvironment.new(); we.environment = ev; kok.add_child(we)
	await olc("duz sahne")
	cl = CanvasLayer.new(); cl.layer = 4; add_child(cl)
	ov = ColorRect.new(); ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); cl.add_child(ov)
	for f in ["filter_linear", "filter_nearest", "filter_linear_mipmap", "filter_nearest_mipmap", "repeat_disable"]:
		ov.material = sh2("shader_type canvas_item; uniform sampler2D s : hint_screen_texture, %s; void fragment(){ COLOR = vec4(texture(s, SCREEN_UV).rgb, 1.0); }" % f)
		await olc("2b " + f)
	for lod in [0.0, 1.0, 3.0, 6.0]:
		ov.material = sh2("shader_type canvas_item; uniform sampler2D s : hint_screen_texture, filter_linear_mipmap; void fragment(){ COLOR = vec4(textureLod(s, SCREEN_UV, %.1f).rgb, 1.0); }" % lod)
		await olc("2b lod%.0f" % lod)
	ov.material = sh2("shader_type canvas_item; uniform sampler2D s : hint_screen_texture, filter_linear; void fragment(){ COLOR = vec4(texelFetch(s, ivec2(FRAGCOORD.xy), 0).rgb, 1.0); }")
	await olc("2b texelFetch")
	ov.material = sh2("shader_type canvas_item; uniform sampler2D s : hint_screen_texture, filter_linear; void fragment(){ vec2 t = vec2(textureSize(s, 0)); COLOR = vec4(t / 2000.0, texture(s, SCREEN_UV).a, 1.0); }")
	await olc("2b boy,a")
	# gorunum dokusu dogrudan
	ov.material = sh2("shader_type canvas_item; uniform sampler2D s : source_color, filter_linear; void fragment(){ COLOR = vec4(texture(s, SCREEN_UV).rgb, 1.0); }")
	(ov.material as ShaderMaterial).set_shader_parameter("s", get_viewport().get_texture())
	await olc("2b gorunum dokusu")
	ov.visible = false
	# 3B ekran dokusu: kameraya bagli tam ekran dortgen
	var q := MeshInstance3D.new(); var qm := QuadMesh.new(); qm.size = Vector2(2, 2); q.mesh = qm; c.add_child(q); q.position.z = -1.0; q.extra_cull_margin = 1e4
	q.material_override = sh2("shader_type spatial; render_mode unshaded, depth_test_disabled, depth_draw_never, fog_disabled; uniform sampler2D s : hint_screen_texture, filter_linear_mipmap; void vertex(){ POSITION = vec4(VERTEX.xy, 1.0, 1.0); } void fragment(){ ALBEDO = texture(s, SCREEN_UV).rgb; }")
	await olc("3b ekran dokusu")
	q.material_override = sh2("shader_type spatial; render_mode unshaded, depth_test_disabled, depth_draw_never, fog_disabled; uniform sampler2D s : hint_screen_texture, filter_linear_mipmap; void vertex(){ POSITION = vec4(VERTEX.xy, 1.0, 1.0); } void fragment(){ ALBEDO = textureLod(s, SCREEN_UV, 5.0).rgb; }")
	await olc("3b ekran dokusu lod5")
	q.visible = false
	# bir 2B öge once cizilsin mi
	ov.visible = true
	ov.material = sh2("shader_type canvas_item; uniform sampler2D s : hint_screen_texture, filter_linear; void fragment(){ COLOR = vec4(texture(s, SCREEN_UV).rgb, 1.0); }")
	var on := ColorRect.new(); on.color = Color(0, 1, 0, 1); on.size = Vector2(1280, 300); cl.add_child(on); cl.move_child(on, 0)
	await olc("2b once yesil serit")
	get_viewport().use_hdr_2d = true
	await olc("2b hdr2d")
	get_tree().quit()
func olc(ad: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.convert(Image.FORMAT_RGBA8); im.resize(1, 1, Image.INTERPOLATE_BILINEAR)
	print("EKRAN ", ad, " ", im.get_pixel(0, 0))
