extends Node3D
## G38 stüdyo: jest pozu seçimi. model=a,b gi=8,10 v="ad;i=d,i=d|ad2;..." (Rig.JEST_MODEL öğesine fark; yalnız JEST_MODEL
## static var yapılmış deneme kopyasında) kare=<dizin>. Üç kamera: on34, aynası, karşı (oyuncu). Her satır bir sürüm.
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

const KAM := [Vector3(0.8, 0.3, 1.7), Vector3(-0.8, 0.3, 1.7), Vector3(0.0, 0.35, 1.9)]

func _ready() -> void:
	GameState.autotest = true
	seed(7)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("6f7a86")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c8ccd4")
	e.ambient_light_energy = 0.45
	we.environment = e
	add_child(we)
	var l := DirectionalLight3D.new()
	l.rotation_degrees = Vector3(-42, 35, 0)
	l.light_energy = 0.75
	l.shadow_enabled = true
	add_child(l)
	var y := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(8, 8)
	y.mesh = pm
	add_child(y)
	var sb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	sb.add_child(cs)
	add_child(sb)
	var kam := Camera3D.new()
	add_child(kam)
	kam.current = true
	kam.fov = 30.0
	var dir := _arg("kare", "/tmp/el_secim")
	DirAccess.make_dir_recursive_absolute(dir)
	for m in _arg("model", "nihat2").split(","):
		await _bir(m, dir, kam)
	get_tree().quit()

func _bir(m: String, dir: String, kam: Camera3D) -> void:
	var s: Node3D
	if m == "hikmet":
		s = Hikmet.new()
	else:
		s = Person.new({"coat": Color("6a5a4a")})
		s.set_meta("gderi_model", m)
		s.set_meta("no_chat", true)
	add_child(s)
	kam.position = Vector3(0, 1.4, 4)
	get_viewport().disable_3d = true
	for i in 30:
		await get_tree().process_frame
	s.set("talking", true)
	var r = s.get("rig")
	var g = s.get_node_or_null("GDeri")
	var asil: Array = Rig.JEST_MODEL.duplicate(true)
	for gs in _arg("gi", "8,10").split(","):
		var gi := int(gs)
		var sat := Image.create_empty(480 * 3 * maxi(1, _arg("v", "0").split("|").size()), 480, false, Image.FORMAT_RGB8)
		var vi := 0
		for v in _arg("v", "0").split("|"):
			var yeni: Array = (asil[gi] as Array).duplicate()
			var p := v.split(";")
			if p.size() > 1:
				for d in p[1].split(","):
					yeni[int(d.split("=")[0])] += float(d.split("=")[1])
			Rig.JEST_MODEL[gi] = yeni
			for i in 40:
				var lt: float = r._t - r._jbas
				r._jplan = [[lt - 1.0, lt + 50.0, gi, 0.0]]
				r._jvur = []
				await get_tree().process_frame
			var sk: Skeleton3D = g.skel
			var gx := sk.global_transform
			for y in ["R_", "L_"]:
				var P := func(n: String) -> Vector3: return gx * sk.get_bone_global_pose(sk.find_bone(y + n)).origin
				var hw: Vector3 = P.call("Hand")
				var f: Vector3 = ((P.call("Middle3") as Vector3) - (P.call("Middle1") as Vector3)).normalized()
				var h: Vector3 = ((P.call("Middle1") as Vector3) - hw).normalized()
				var gor := ""
				for k: Vector3 in KAM:
					var c := (k + Vector3(0, 1.45, 0) - hw).normalized()
					gor += " %.2f/%.2f" % [sqrt(1.0 - pow(h.dot(c), 2)), sqrt(1.0 - pow(f.dot(c), 2))]
				print("SECIM %s gi=%d %s %s yer=(%.2f %.2f %.2f) el=(%.2f %.2f %.2f) parmak=(%.2f %.2f %.2f) gor%s" % [m, gi, p[0], y, hw.x, hw.y, hw.z,
					h.x, h.y, h.z, f.x, f.y, f.z, gor])
			if DisplayServer.get_name() != "headless" and _arg("cek", "1") == "1":
				get_viewport().disable_3d = false
				var odak := Vector3(0, 1.3, 0)
				for k in 3:
					kam.look_at_from_position(odak + KAM[k] * 1.0, odak, Vector3.UP)
					await get_tree().process_frame
					await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image()
					im.convert(Image.FORMAT_RGB8)
					im.resize(480, 480)
					sat.blit_rect(im, Rect2i(0, 0, 480, 480), Vector2i((vi * 3 + k) * 480, 0))
				get_viewport().disable_3d = true
			vi += 1
		sat.save_jpg("%s/%s_g%02d.jpg" % [dir, m, gi], 0.9)
		Rig.JEST_MODEL[gi] = asil[gi]
	s.queue_free()
	await get_tree().process_frame
