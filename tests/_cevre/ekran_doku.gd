extends Node3D
# hint_screen_texture hangi koşulda siyah? her durum için ekranın ortalama rengi
var ov: ColorRect
var ev: Environment
func _ready() -> void:
	var c := Camera3D.new(); add_child(c); c.position = Vector3(0, 0, 4)
	var mi := MeshInstance3D.new(); mi.mesh = SphereMesh.new(); add_child(mi)
	var l := DirectionalLight3D.new(); add_child(l)
	ev = Environment.new(); ev.background_mode = Environment.BG_COLOR; ev.background_color = Color(0.2, 0.5, 0.8)
	var we := WorldEnvironment.new(); we.environment = ev; add_child(we)
	var cl := CanvasLayer.new(); cl.layer = 4; add_child(cl)
	ov = ColorRect.new(); ov.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform sampler2D s : hint_screen_texture, filter_linear; void fragment(){ COLOR = vec4(texture(s, SCREEN_UV).rgb + vec3(0.1,0.0,0.0), 1.0); }"
	var m := ShaderMaterial.new(); m.shader = sh; ov.material = m; cl.add_child(ov)
	await olc("yalin")
	get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	await olc("msaasiz")
	get_viewport().msaa_3d = Viewport.MSAA_4X
	ev.glow_enabled = true
	await olc("glow")
	ev.adjustment_enabled = true
	await olc("glow+adj")
	ev.glow_enabled = false
	await olc("adj")
	ev.adjustment_enabled = false
	ov.visible = false
	await olc("ortusuz")
	ov.visible = true
	var sv := SubViewport.new(); sv.size = Vector2i(128, 128); sv.own_world_3d = true; sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(sv); sv.add_child(Camera3D.new())
	await olc("altgorunum")
	get_tree().quit()
func olc(ad: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image(); im.resize(1, 1, Image.INTERPOLATE_BILINEAR)
	print("EKRAN ", ad, " ", im.get_pixel(0, 0))
