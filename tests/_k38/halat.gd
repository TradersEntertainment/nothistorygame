extends Node3D
## G38: halat çeken erler (Soldier "haul"), iki eli gerçek halatta mı. Kare + ölçü (HALATEL).
## xvfb-run godot --path . --rendering-driver opengl3 --resolution 480x480 res://tests/_k38/halat.tscn -- cik=/yol.jpg [yan= y= y2= don= (varsayılan: Soldier.HALAT_*) heave=0]

func _arg(k: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(k + "="):
			return a.substr(k.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = true
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("5f7484")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.8, 0.8, 0.85)
	add_child(we)
	var gun := DirectionalLight3D.new()
	gun.rotation_degrees = Vector3(-45, 35, 0)
	add_child(gun)
	Props.box(self, Vector3(30, 0.1, 30), Vector3(0, -0.05, 0), Color("8a8a78"))
	var kam := Camera3D.new()
	kam.fov = 45
	add_child(kam)
	kam.current = true
	var erler: Array = []
	var yan := float(_arg("yan", str(Soldier.HALAT_YAN)))
	var y1 := float(_arg("y", str(Soldier.HALAT_Y)))
	var y2 := float(_arg("y2", str(Soldier.HALAT_Y + 0.02)))
	for i in 6:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := -7.5 + i * 3.0
		var s := Soldier.new(Color("b3262d"), "haul", ["bork", "turban", "azap"][i / 2])
		s.set_meta("no_talk", true)
		s.set_meta("climber", true)
		s.position = Vector3(x, 0, 0)
		s.rotation.y = -side * float(_arg("don", str(Soldier.HALAT_DON)))      # yük +z'de
		add_child(s)
		var a := Vector3(x - side * yan, y1, 5.0)
		var b := Vector3(x - side * yan, y2, -4.0)
		s.rope = [a, b]
		s.set_meta("ip", Stage.rope(self, a, b, 0.0, 0.036))
		erler.append(s)
	if _arg("tara") != "":      # tara=yan:y:don,...: yalnız ölçü (başsız)
		for t in _arg("tara").split(","):
			var q := t.split(":")
			var satir := ""
			for i in 6:
				var side := -1.0 if i % 2 == 0 else 1.0
				var s: Soldier = erler[i]
				var xx := s.position.x - side * float(q[0])
				s.rope = [Vector3(xx, float(q[1]), 5.0), Vector3(xx, float(q[1]) + 0.04, -4.0)]
				s.rotation.y = -side * float(q[2])
			for h: float in [0.0, 0.5, 1.0]:
				var tut := 0
				for i in 25:
					for s: Soldier in erler:
						s.heave = h
					await get_tree().process_frame
				for s: Soldier in erler:
					var gd = s.get_node("GDeri")
					for z: Dictionary in gd._zincir:
						if z["tur"] == "kol" and int(z.get("kv_t", -99)) >= Engine.get_process_frames() - 3:
							tut += 1
				satir += " heave=%.1f tutan=%d/12" % [h, tut]
			print("HALATTARA %s%s" % [t, satir])
		get_tree().quit()
		return
	if _arg("k3") != "":      # k3=dışa:aşağı:geri  on=, arka=, ara=: çekiş tutuşunun denemesi
		var q3 := _arg("k3").split(":")
		var g0 = erler[0].get_node("GDeri")
		g0.HALAT_KUTUP3[1] = Vector3(float(q3[0]), float(q3[1]), float(q3[2]))
		g0.HALAT_ON2 = float(_arg("on", str(g0.HALAT_ON2)))
		g0.HALAT_ARKA2 = float(_arg("arka", str(g0.HALAT_ARKA2)))
		g0.HALAT_ARA2 = float(_arg("ara", str(g0.HALAT_ARA2)))
	for q in _arg("cek").split(",", false):      # cek=YAS:0.27,IN:0.1,...: çekiş gövdesinin denemesi (Soldier.CEK_*, GDeri.HALAT_*)
		var kv := q.split(":")
		if kv[0] in ["DUZ", "KALCA", "CAPRAZ"]:
			erler[0].get_node("GDeri").set("HALAT_" + kv[0], float(kv[1]))
		elif kv[0].begins_with("K4"):      # K4x, K4y, K4z: arkadaki dirseğin yönü (dışa, aşağı, geri)
			var k4: Vector3 = erler[0].get_node("GDeri").HALAT_KUTUP4[1]
			k4["xyz".find(kv[0][2])] = float(kv[1])
			erler[0].get_node("GDeri").HALAT_KUTUP4[1] = k4
		else:
			(erler[0] as Soldier).set("CEK_" + kv[0], float(kv[1]))
	if _arg("kutup") != "":      # kutup=1: dirsek kutbu taraması: halatın üst kola ve ön kola (son 12 cm dışında) en yakın uzaklığı
		for ar: float in [0.05, 0.2, 0.35]:
			var on := false
			erler[0].get_node("GDeri").HALAT_ARKA = ar
			for k: Vector2 in [Vector2(1, 0.3), Vector2(1, -0.3), Vector2(1, -0.7), Vector2(1, -1.4)]:
				var gd0 = erler[0].get_node("GDeri")
				gd0.HALAT_KUTUP[0 if on else 1] = k
				for i in 12:
					await get_tree().process_frame
				var mt := ""
				for s: Soldier in erler:
					var gd = s.get_node("GDeri")
					var a: Vector3 = s.rope[0]
					var u: Vector3 = ((s.rope[1] as Vector3) - a).normalized()
					for z: Dictionary in gd._zincir:
						if z["tur"] != "kol":
							continue
						var g: Transform3D = gd.skel.global_transform
						var p: Array = []
						for q in 3:
							p.append(g * gd.skel.get_bone_global_pose(z["kem"][q]).origin)
						var yakin_kol: bool = (z["yan"] == "r") == (s.position.x < (s.rope[0] as Vector3).x)
						if yakin_kol == on:
							continue
						var en := INF
						for t in 21:
							for sg in 2:
								var c: Vector3 = (p[sg] as Vector3).lerp(p[sg + 1], t / 20.0)
								if c.distance_to(p[2]) < 0.12:
									continue
								en = minf(en, (c - a - u * (c - a).dot(u)).length())
						mt += " %.0f(%.2f)" % [en * 100.0, (p[1] as Vector3).y]
				print("HALATKUTUP arka=%.2f %s cm(dirsek_y):%s" % [ar, str(k), mt])
			erler[0].get_node("GDeri").HALAT_KUTUP[0 if on else 1] = Vector2(0.45, 1)
		get_tree().quit()
		return
	for i in 60:
		for s: Soldier in erler:
			s.heave = float(_arg("heave", "0"))
		await get_tree().process_frame
	for s: Soldier in erler:
		var gd = s.get_node("GDeri")
		for z: Dictionary in gd._zincir:
			if z["tur"] == "kol":
				var o: Array = gd.kavrama_olc(z, z.get("kv_gx", gd.skel.global_transform)) if z.has("kv_P") else [-1.0, -1.0]
				var gx: Transform3D = gd.skel.global_transform
				var el: Vector3 = gx * gd.skel.get_bone_global_pose(z["kem"][2]).origin
				var om: Vector3 = gx * (z["s"] as Vector3)
				var a0: Vector3 = s.rope[0]
				var iu: Vector3 = ((s.rope[1] as Vector3) - a0).normalized()
				var di: Vector3 = gx * gd.skel.get_bone_global_pose(z["kem"][1]).origin
				var yk := [9.0, 9.0]      # halat ekseninin üst kola ve ön kola (son 12 cm dışında) uzaklığı
				for sg in 2:
					for t in 21:
						var c0: Vector3 = (om if sg == 0 else di).lerp(di if sg == 0 else el, t / 20.0)
						if c0.distance_to(el) > 0.12:
							yk[sg] = minf(yk[sg], (c0 - a0 - iu * (c0 - a0).dot(iu)).length())
				print("HALATYAKIN %s %s ust=%.3f on=%.3f dirsek=%s" % [gd.ad, z["yan"], yk[0], yk[1], str((di - s.position).snappedf(0.01))])
				print("HALATEL %s %s avuc=%.3f uc=%.3f uzat=%.2f kol=%.2f omuz=%s el=%s" % [gd.ad, z["yan"], o[0], o[1], float(z.get("uzat", 1.0)),
					(z["a"] + z["b"]) * gx.basis.get_scale().x, str((om - s.position).snappedf(0.01)), str((el - s.position).snappedf(0.01))])
	print("HALATEL gobek ", erler[0].get_node("GDeri").get("_gobek"))
	if _arg("cik") != "":
		var KARE := 480
		var im2 := Image.create(KARE * 6, KARE * 2, false, Image.FORMAT_RGB8)
		get_tree().paused = true
		for i in 6:
			for k in 2:
				if _arg("tam") != "":
					for s: Soldier in erler:
						s.visible = s == erler[i]
						(s.get_meta("ip") as Node3D).visible = s.visible
				var side := -1.0 if i % 2 == 0 else 1.0
				var p: Vector3 = erler[i].position + Vector3(0, 1.05, 0)
				kam.global_position = p + Vector3(-side * (1.5 if k == 0 else -0.9), 0.35, 1.5 if k == 0 else 1.9)
				if _arg("tam") != "":      # tam=1: bütün gövde; üstte halata dik (göğsün yanı), altta yükten 3/4
					p.y = 0.95
					kam.global_position = p + (Vector3(-side * 2.9, 0.25, 0.0) if k == 0 else Vector3(-side * 1.6, 0.35, 2.4))
				kam.look_at(p)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				im2.blit_rect(im, Rect2i(0, 0, KARE, KARE), Vector2i(i, k) * KARE)
		im2.save_jpg(_arg("cik"), 0.88)
	get_tree().quit()
