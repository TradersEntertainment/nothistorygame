extends Node3D
## Model vitrini: --m=ad1,ad2,… --out=dosya.jpg ; her model kendi boyuyla 5'li ızgarada, gündüz ışığı
func _ready() -> void:
	var ms: PackedStringArray = []
	var o := ""
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--m="):
			ms = s.trim_prefix("--m=").split(",")
		elif s.begins_with("--out="):
			o = s.trim_prefix("--out=")
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("8a94a0")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c4c8cc")
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-45, 35, 0)
	g.light_energy = 1.1
	g.shadow_enabled = true
	add_child(g)
	var n := 5
	var cell := 3.0
	var rows := int(ceil(float(ms.size()) / n))
	for i in ms.size():
		var c := Vector3((i % n - (n - 1) * 0.5) * cell, -int(i / n) * cell, 0)
		var h := Node3D.new()
		h.position = c
		add_child(h)
		if ms[i].begins_with("e:"):
			var en := EsyaModel.kur(ms[i].substr(2), AABB(Vector3(-1, -1, -1), Vector3(2, 2, 2)), {})
			if en:
				h.add_child(en)
			var el := Label3D.new()
			el.text = ms[i] if en else ms[i] + " YOK"
			el.font_size = 48
			el.pixel_size = 0.004
			el.position = Vector3(0, -1.25, 1.2)
			el.modulate = Color.BLACK
			h.add_child(el)
			h.rotation_degrees.x = 18.0
			continue
		var bb := GModel.kutu(ms[i])
		var k := 2.0 / maxf(0.01, maxf(bb.size.x, maxf(bb.size.y, bb.size.z)))
		var m := GModel.koy(h, ms[i], Vector3(0, -1.0, 0), 25.0, {"uyum": "olcek", "olcek": k, "gomme": 0.0})
		var l := Label3D.new()
		l.text = "%s\n%.2f x %.2f x %.2f" % [ms[i], bb.size.x, bb.size.y, bb.size.z] if m else ms[i] + " YOK"
		l.font_size = 40
		l.pixel_size = 0.004
		l.position = Vector3(0, -1.25, 1.2)
		l.modulate = Color.BLACK
		l.outline_size = 0
		h.add_child(l)
		h.rotation_degrees.x = 18.0
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows * cell + 0.2
	cam.position = Vector3(0, -(rows - 1) * cell * 0.5, 20)
	add_child(cam)
	cam.make_current()
	get_window().size = Vector2i(1700, int(1700.0 * (rows * cell + 0.2) / (n * cell + 0.2)))
	for i in 40:
		await get_tree().process_frame
		cam.environment = null
		we.environment = e
		e.background_mode = Environment.BG_COLOR
		e.background_color = Color("5a6068")
		e.glow_enabled = false
		e.fog_enabled = false
		e.adjustment_enabled = false
		e.tonemap_exposure = 0.8
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(o, 0.9)
	get_tree().quit()
