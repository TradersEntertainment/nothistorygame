extends Node3D
## Kalabalık duruşları vitrini: her sütun bir duruş; satırlar: yeniçeri, sarıklı asker, işçi, esnaf. --poz=a,b,… --out=…
func _ready() -> void:
	var pz: PackedStringArray = []
	var o := ""
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--poz="):
			pz = s.trim_prefix("--poz=").split(",")
		elif s.begins_with("--out="):
			o = s.trim_prefix("--out=")
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("5a6068")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c4c8cc")
	e.ambient_light_energy = 0.6
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-45, 35, 0)
	add_child(g)
	var tur := [{"side": "O", "coat": Color("b3262d"), "hat": "bork", "arm": ""}, {"side": "O", "coat": Color("2f5fa8"), "hat": "turban", "arm": ""},
		{"side": "C", "coat": Color("7a5a3a"), "hat": "turban", "tip": "osm_isci"}, {"side": "C", "coat": Color("3a6b3a"), "hat": "turban", "tip": "osm_esnaf"}]
	var it: Array = []
	for r in tur.size():
		for c in pz.size():
			var sp: Dictionary = tur[r].duplicate()
			sp["pose"] = pz[c]
			it.append([Transform3D(Basis(Vector3.UP, 0.5), Vector3(c * 1.25, -r * 2.2, 0)), sp])
	Crowd.place(self, it, false)
	for c in pz.size():
		var l := Label3D.new()
		l.text = pz[c]
		l.pixel_size = 0.004
		l.position = Vector3(c * 1.25, 2.15, 0.5)
		add_child(l)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = tur.size() * 2.2 + 0.4
	cam.position = Vector3((pz.size() - 1) * 0.625, 2.3 - cam.size * 0.5, 12)
	add_child(cam)
	cam.make_current()
	get_window().size = Vector2i(int(1300.0 * (pz.size() * 1.25 + 0.3) / cam.size), 1300)
	for i in 30:
		await get_tree().process_frame
		we.environment = e
		e.glow_enabled = false
		e.fog_enabled = false
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(o, 0.9)
	get_tree().quit()
