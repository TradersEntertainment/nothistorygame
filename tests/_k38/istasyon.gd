extends Node3D
## İş başındaki kişi oyuncunun gözünden: Stage.station işyeri + seçilen kadro modeli. is=<model>+<istasyon>,... an=<kaç an> uzak=2.4
## Her satır bir kişi; sütunlar iki yön x an. göz 1,62 m, görüş 72 derece. bak=<m> bakılan yükseklik, gor=<derece> görüş. cik=<jpg>
const ALET := {"stir_pot": ["ladle", "stir"], "chop_log": ["axe", "chop"], "hammer_log": ["hammer", "hammer"], "saw_log": ["saw", "saw"], "dig": ["shovel", "dig"], "sweep": ["broom", "sweep"]}

func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v


func _ready() -> void:
	GameState.autotest = false
	var stu: Node3D = load("res://tests/_k38/studyo43.gd").new()
	var we := WorldEnvironment.new()
	var en := Environment.new()
	en.background_mode = Environment.BG_SKY
	en.sky = Sky.new()
	en.sky.sky_material = ProceduralSkyMaterial.new()
	en.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	en.ambient_light_energy = 0.7
	we.environment = en
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-48, 35, 0)
	g.shadow_enabled = true
	add_child(g)
	var yer := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(60, 0.2, 60)
	cs.shape = bs
	yer.add_child(cs)
	yer.position.y = -0.1
	add_child(yer)
	Props.box(self, Vector3(60, 0.2, 60), Vector3(0, -0.1, 0), Color("8a7a5c"))
	var kam := Camera3D.new()
	kam.fov = float(_arg("gor", "72"))
	kam.near = 0.05
	add_child(kam)
	kam.current = true
	kam.position = Vector3(0, 1.62, 3)
	var K := int(_arg("kare", "640"))
	get_window().size = Vector2i(K, K)
	var isler := _arg("is").split(",", false)
	var an := int(_arg("an", "2"))
	var yon := _arg("yon", "0.5,-0.75").split_floats(",")
	var atl := Image.create(K * an * yon.size(), K * isler.size(), false, Image.FORMAT_RGB8)
	for i in isler.size():
		var b := isler[i].split("+")
		var p := Person.new({"coat": Color("6a5a4a"), "hat": "turban", "beard": true})
		p.set_meta("gderi_model", b[0])
		p.set_meta("no_talk", true)
		var kok: Node3D = null
		if ALET.has(b[1]):
			kok = Stage.station(self, b[1], Vector3.ZERO, Vector3.BACK, {"live": true, "person": true, "fire": false})
			for w in kok.get_meta("who"):
				(w as Node).free()
			add_child(p)
			await get_tree().process_frame
			p.set_activity(ALET[b[1]][1])
			var o := {"activity": ALET[b[1]][1]}
			if b[1] == "stir_pot":
				o["aim"] = Vector3(0, 0.66, 0.8)
				o["aim_world"] = true
			p.give_tool(ALET[b[1]][0], o)
		else:
			add_child(p)
			for q in 4:
				await get_tree().process_frame
			stu.call("_kur", p, b[1])
		for q in int(_arg("bekle", "150")):
			await get_tree().process_frame
		for a in an:
			for q in int(_arg("ara", "23")):
				await get_tree().process_frame
			get_tree().paused = true
			for y in yon.size():
				kam.position = Vector3.BACK.rotated(Vector3.UP, yon[y]) * float(_arg("uzak", "2.4")) + Vector3.UP * 1.62
				kam.look_at(Vector3(0, float(_arg("bak", "1.05")), 0.2))
				for q in 3:
					await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				im.resize(K, K)
				atl.blit_rect(im, Rect2i(0, 0, K, K), Vector2i(K * (a * yon.size() + y), K * i))
			get_tree().paused = false
		p.free()
		if kok:
			kok.free()
		atl.save_jpg(_arg("cik", "/tmp/ist.jpg"), 0.9)
	stu.free()
	get_tree().quit()
