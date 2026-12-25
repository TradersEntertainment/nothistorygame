extends Node
## Ana menü resmi: bölümü açar, oyuncuyu gizler, kendi kamerasından renk + derinlik kaydeder.
## --bolum=26o --out=<klasör> --bekle=s --nokta="ad,x,y,z,bx,by,bz,fov;…"
func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			a[s.substr(2, i - 2)] = s.substr(i + 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	seed(1453)
	var b: String = a.get("bolum", "26o")
	var ch: Node = (load("res://scenes/chapter%s.tscn" % b) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	var t := 0.0
	while t < float(a.get("bekle", "9")):
		await get_tree().process_frame
		t += get_process_delta_time()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var pl: Node3D = ch.get("player")
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	pl.set("frozen", true)
	pl.visible = false
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var cam := Camera3D.new()
	cam.far = 3000.0
	ch.add_child(cam)
	if a.has("kod"):
		var g := GDScript.new()
		g.source_code = "extends RefCounted\nstatic func k(ch, pl):\n\t" + (a["kod"] as String).replace("|", "\n\t") + "\n"
		g.reload()
		g.k(ch, pl)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	q.mesh = qm
	q.extra_cull_margin = 16384.0
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, depth_test_disabled, cull_disabled, fog_disabled;
uniform sampler2D dt : hint_depth_texture, filter_nearest;
void vertex() { POSITION = vec4(VERTEX.xy, 0.0, 1.0); }
void fragment() {
	float d = texture(dt, SCREEN_UV).r;
	vec4 p = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
	float u = -p.z / p.w;
	ALBEDO = vec3(clamp(5.0 / u, 0.0, 1.0));
	ALPHA = 1.0;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = 127
	q.material_override = m
	cam.add_child(q)
	q.visible = false
	for s: String in (a["nokta"] as String).split(";"):
		var p := s.split(",")
		cam.position = Vector3(float(p[1]), float(p[2]), float(p[3]))
		cam.look_at(Vector3(float(p[4]), float(p[5]), float(p[6])))
		cam.fov = float(p[7])
		cam.current = true
		pl.global_position = Vector3(cam.position.x, pl.global_position.y, cam.position.z)
		get_tree().paused = false
		await get_tree().create_timer(1.2).timeout
		get_tree().paused = true
		process_mode = Node.PROCESS_MODE_ALWAYS
		cam.current = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png((a["out"] as String).path_join(p[0] + ".png"))
		var envs: Array = []
		for w in get_tree().root.find_children("*", "WorldEnvironment", true, false):
			var e: Environment = (w as WorldEnvironment).environment
			envs.append([w, e])
			var e2 := Environment.new()
			(w as WorldEnvironment).environment = e2
		q.visible = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png((a["out"] as String).path_join(p[0] + "_d.png"))
		q.visible = false
		for w: Array in envs:
			w[0].environment = w[1]
		print("MENUKARE ", p[0])
	get_tree().quit()
