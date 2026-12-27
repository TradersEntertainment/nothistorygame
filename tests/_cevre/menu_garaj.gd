extends Node3D
## Ana menü resmi: yeni garajda Tolga sandalyede çayıyla, tavuk ona bakar. Renk + derinlik kaydeder.
func _ready() -> void:
	var a := {}
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			a[s.substr(2, i - 2)] = s.substr(i + 1)
	var o: String = a.get("out", "C:/oyun/kare/menu4")
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	seed(1453)
	var g := Garage.new()
	g.outside = true
	add_child(g)
	var t := Person.new({"face": "tolga", "coat": Color("23262d"), "pants": Color("23262d"), "hat": "fez", "skin": Color("e6ad88")})
	t.set_meta("spk", "SPK_TOLGA")
	t.activity = a.get("is", "")
	var tp := (a.get("yer", "-0.95,0.75") as String).split(",")
	t.position = Vector3(float(tp[0]), 0.0, float(tp[1]))
	t.rotation.y = deg_to_rad(float(a.get("don", "160")))
	add_child(t)
	var h := Chicken.new()
	h.position = Vector3(-1.0, 0.0, 0.35)
	add_child(h)
	get_viewport().msaa_3d = Viewport.MSAA_4X
	var c := Camera3D.new()
	add_child(c)
	c.current = true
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
	ALBEDO = vec3(clamp(1.2 / u, 0.0, 1.0));
	ALPHA = 1.0;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = 127
	q.material_override = m
	c.add_child(q)
	q.visible = false
	await get_tree().create_timer(2.0).timeout
	for e in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(e as CanvasLayer).visible = false
	for s: String in (a["nokta"] as String).split(";"):
		var p := s.split(",")
		c.position = Vector3(float(p[1]), float(p[2]), float(p[3]))
		c.look_at(Vector3(float(p[4]), float(p[5]), float(p[6])))
		c.fov = float(p[7])
		h.global_position = Vector3(float(p[8]) if p.size() > 8 else -1.0, 0.0, float(p[9]) if p.size() > 9 else 0.35)
		h.look_at(Vector3(0, 0, -1.6))
		if a.has("tavukdon"):
			h.rotation.y += deg_to_rad(float(a["tavukdon"]))
		if a.get("ic", "0") == "1":
			t.emote("sip")
		await get_tree().create_timer(float(a.get("an", "0.8"))).timeout
		get_tree().paused = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(o.path_join(p[0] + ".png"))
		var envs: Array = []
		for w in get_tree().root.find_children("*", "WorldEnvironment", true, false):
			envs.append([w, (w as WorldEnvironment).environment])
			(w as WorldEnvironment).environment = Environment.new()
		q.visible = true
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(o.path_join(p[0] + "_d.png"))
		q.visible = false
		for w: Array in envs:
			w[0].environment = w[1]
		get_tree().paused = false
		await get_tree().create_timer(2.6).timeout
		print("MENUGARAJ ", p[0])
	get_tree().quit()


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
