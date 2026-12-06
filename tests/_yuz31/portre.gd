extends "res://tests/_yuz31/konusma.gd"
## G31 portre kartı karesi (DÜZELTME 9): 1280×720 pencerede konuşanın kartı (ikiz GDeri giyer; ağız, ifade, kırpma).
## Kart bölgesi her karede ayrıca kırpılıp kaydedilir. Kullanım: xvfb-run godot --path . --resolution 1280x720
## res://tests/_yuz31/portre.tscn -- --cikti=/mutlak/yol


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cikti="):
			cikti = a.substr(8)
	DirAccess.make_dir_recursive_absolute(cikti)
	get_viewport().size = Vector2i(1280, 720)
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.32, 0.36, 0.42)
	env.environment = e
	add_child(env)
	add_child(DirectionalLight3D.new())
	kam = Camera3D.new()
	add_child(kam)
	kam.current = true
	hud = Hud.new()
	add_child(hud)
	hud.fez.visible = true
	await get_tree().process_frame
	hud._fade.color = Color(0, 0, 0, 0)
	await get_tree().create_timer(0.5).timeout
	for s in [["SPK_GIUST", "D26_G_WAVE1", "giustiniani"], ["SPK_EMPEROR", "D25_K_2", "imparator"]]:
		var n := Person.new({"coat": Color("5a4a3a"), "pants": Color("2a2a2a")})
		n.set_meta("spk", s[0])
		add_child(n)
		n.position = Vector3(0, 0, -6)       # sahnede, kamera ona bakmıyor: yüz kartta
		kam.global_position = Vector3(0, 1.6, 4)
		await get_tree().create_timer(1.0).timeout
		hud.say(s[0], s[1])
		await get_tree().create_timer(0.7).timeout
		var kareler: Array = []
		for i in 4:
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			kareler.append(im)
			await get_tree().create_timer(0.2).timeout
		var w: int = kareler[0].get_width()
		var h: int = kareler[0].get_height()
		var sayfa := Image.create(w * 2, h * 2, false, Image.FORMAT_RGB8)
		for i in 4:
			sayfa.blit_rect(kareler[i], Rect2i(0, 0, w, h), Vector2i(w * (i % 2), h * (i / 2)))
		sayfa.save_png(cikti.path_join("portre_%s.png" % s[2]))
		print("YUZPORTRE kisi=%s anahtar=%s" % [s[0], s[1]])
		while hud.line_open:
			Input.action_press("advance")
			await get_tree().process_frame
			Input.action_release("advance")
			await get_tree().process_frame
		n.queue_free()
		await get_tree().create_timer(0.3).timeout
	get_tree().quit()
