extends "res://tests/_cevre/kapak_aday.gd"
## Bölümün ileri evreleri: --alt=<betik> (bölümün alt sınıfı; _run'ı değiştirir), --is=<dosya> satırları:
##   bekle 3 | kod ch._x() | nokta ad,cx,cy,cz,bx,by,bz,fov | sor ad,cx,..,fov px,py px,py | goz ad (oyuncunun kendi kamerası)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := {}
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			a[s.substr(2, i - 2)] = s.substr(i + 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	seed(1453)
	_b = a.get("bolum", "9")
	_o = a.get("out", "C:/oyun/kare/kapak")
	if a.has("bayrak"):
		for s: String in (a["bayrak"] as String).split(","):
			GameState.flags[s.get_slice(":", 0)] = s.get_slice(":", 1)
	var ch: Node = (load("res://scenes/chapter%s.tscn" % _b) as PackedScene).instantiate()
	if a.has("alt"):
		var g := GDScript.new()
		g.source_code = FileAccess.get_file_as_string(a["alt"])
		if g.reload() != OK:
			print("ALT HATASI")
			get_tree().quit()
			return
		ch.set_script(g)
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(0.5).timeout
	_pl = ch.get("player")
	_c = Camera3D.new()
	_c.far = 3000.0
	get_tree().root.add_child(_c)
	for s: String in FileAccess.get_file_as_string(a["is"]).split("\n", false):
		s = s.strip_edges()
		var ko := s.get_slice(" ", 0)
		var ar := s.substr(ko.length() + 1)
		_pl = ch.get("player")
		if _pl and _pl.camera:
			_c.cull_mask = _pl.camera.cull_mask
			_c.attributes = _pl.camera.attributes
		match ko:
			"bekle":
				if _pl and _pl.camera:
					_pl.camera.current = true
				await get_tree().create_timer(float(ar)).timeout
			"kod":
				_kos(ar, ch, _pl)
				await get_tree().process_frame
			"kadar":
				var e := Expression.new()
				e.parse(ar, ["ch", "pl"])
				var son := Time.get_ticks_msec() + 200000
				while e.execute([ch, ch.get("player")], null, false) != true and Time.get_ticks_msec() < son:
					await get_tree().process_frame
				print("KADAR ", Time.get_ticks_msec() < son)
			"nokta", "sor":
				var p := ar.get_slice(" ", 0).split(",")
				_sor = "|".join(ar.split(" ").slice(1)) if ko == "sor" else ""
				await _cek(p[0], Vector3(float(p[1]), float(p[2]), float(p[3])), Vector3(float(p[4]), float(p[5]), float(p[6])), float(p[7]), ch)
				_sor = ""
			"goz":
				_pl.camera.current = true
				await get_tree().create_timer(0.3).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(_o.path_join("%s_%s.jpg" % [_b, ar]), 0.94)
				print("KAPAK goz ", ar, " ", _pl.global_position)
	get_tree().quit()
