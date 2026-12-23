extends SceneTree
## tek parçaya yakından bakış: godot --path . --rendering-driver opengl3 -s docs/_ajan/blender/lagim/bak.gd -- <çıktı.png> <parça> <kamera x,y,z> <hedef x,y,z> [ışık x,y,z] [parça2@x,y,z …]
const Lagim := preload("res://scripts/level/lagim_kit.gd")
func _v(s: String) -> Vector3:
	var a := s.split_floats(",")
	return Vector3(a[0], a[1], a[2])
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	get_root().size = Vector2i(1200, 800)
	var k := Node3D.new()
	get_root().add_child(k)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("101010")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("8a8078")
	e.ambient_light_energy = 0.7
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	we.environment = e
	k.add_child(we)
	Lagim.koy(k, a[1])
	var c := Camera3D.new()
	c.fov = 40
	c.near = 0.02
	k.add_child(c)
	c.position = _v(a[2])
	c.look_at_from_position(_v(a[2]), _v(a[3]), Vector3.UP if absf((_v(a[3]) - _v(a[2])).normalized().y) < 0.99 else Vector3.FORWARD)
	var l := OmniLight3D.new()
	l.light_color = Color("ffe0b8")
	l.omni_range = 6.0
	l.shadow_enabled = true
	l.light_energy = 1.4
	l.position = _v(a[4]) if a.size() > 4 else _v(a[2]) + Vector3(-0.6, 0.6, 0)
	k.add_child(l)
	for i in range(5, a.size()):
		var q := a[i].split("@")
		Lagim.koy(k, q[0], _v(q[1]) if q.size() > 1 else Vector3.ZERO)
	for i in 14:
		await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(a[0])
	quit()
