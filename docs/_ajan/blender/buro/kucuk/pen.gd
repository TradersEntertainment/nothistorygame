extends Node3D
func _ready() -> void:
	var q := QuadMesh.new(); q.size = Vector2(2.6, 1.6)
	var m := MeshInstance3D.new(); m.mesh = q
	var sm := ShaderMaterial.new(); sm.shader = load("res://assets/shaders/time_window_ofis.gdshader")
	sm.set_shader_parameter("quad_size", Vector2(2.6, 1.6)); sm.set_shader_parameter("view_ref", 1.6); sm.set_shader_parameter("cag", load("res://assets/models/g/mekan_b1/buro/pencere_cag.jpg")); sm.set_shader_parameter("cag_m", load("res://assets/models/g/mekan_b1/buro/pencere_cag_m.png")); m.material_override = sm; add_child(m)
	var we := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color.BLACK; e.tonemap_mode = Environment.TONE_MAPPER_FILMIC; we.environment = e; add_child(we)
	var c := Camera3D.new(); add_child(c); c.make_current(); c.fov = 38.0
	for k: Array in [["a", Vector3(-0.2, -0.1, 2.5)], ["b", Vector3(-1.6, 0.0, 3.0)]]:
		c.position = k[1]; c.look_at(Vector3(0, 0, 0))
		for i in 3: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("/tmp/claude-0/s/540264792587/scratchpad/pen_%s.png" % k[0])
	get_tree().quit()
