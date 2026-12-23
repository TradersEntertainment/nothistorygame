extends Node3D
## G38 B: elde gösterilen eşyalar oyuncunun kendi kamerasından (gerçek Player.show_prop). tur=card,book... cik=<jpg>
## Kareler tek sayfada (oyunun 16:9 karesi, küçültülmüş); GDERI_ESYA380=1: önce
func _arg(ad: String, v := "") -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with(ad + "="):
			return a.substr(ad.length() + 1)
	return v

func _ready() -> void:
	GameState.autotest = true
	GameState.bag.assign(["phone", "chickpeas", "lighter", "selfie"])
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("9fc2e0")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d8e2ee")
	e.ambient_light_energy = 0.45
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -30, 0)
	add_child(sun)
	var yer := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(40, 0.2, 40)
	cs.shape = bs
	yer.add_child(cs)
	yer.position = Vector3(0, -0.1, 0)
	add_child(yer)
	Props.box(self, Vector3(40, 0.2, 40), Vector3(0, -0.1, 0), Color("6f7a5a"))
	Props.box(self, Vector3(40, 3, 0.3), Vector3(0, 1.5, -10), Color("7a6a58"))
	var hud := Hud.new()
	add_child(hud)
	hud.fade_to(0.0, 0.01)
	var p := Player.new()
	var kol := _arg("kol")            # hikmet, nihat, kaftan, pijama (boş: ceketli Tolga)
	if kol in ["hikmet", "nihat"]:
		p.hand_style = kol
	elif kol == "kaftan":
		GameState.flags.merge({"has_kaftan": true, "fez": false}, true)
	add_child(p)
	if kol == "pijama":
		p.set_pyjama(true)
	p.global_position = Vector3(0, 0.1, 0)
	get_viewport().disable_3d = true
	await get_tree().create_timer(0.6).timeout
	var turler := _arg("tur").split(",")
	var sut := int(_arg("sut", "4"))
	var gen := int(_arg("gen", "480"))
	var yuk := gen * 9 / 16
	var atl := Image.create(gen * sut, yuk * ((turler.size() + sut - 1) / sut), false, Image.FORMAT_RGB8)
	for i in turler.size():
		get_viewport().disable_3d = true
		var t := str(turler[i])
		var gecici: Node3D = null
		if t.begins_with("part:"):      # 5: Zamanatör'ün sökülen parçası (chapter5._show_carried)
			var c5 = load("res://scripts/chapter5.gd").new()
			c5.set("player", p)
			c5.call("_show_carried", t)
			gecici = c5.get("_held")
			c5.free()
		elif t == "sise":               # 33o: Cenevizlinin şarabı sol elde
			gecici = Node3D.new()
			EsyaModel.k38_el(gecici, "sarap_sisesi")
			p.camera.add_child(gecici)
			gecici.position = Vector3(-0.25, -0.24, -0.55)
			gecici.rotation = Vector3(0.12, 0, -0.14)
			p.sol_tut(gecici.position, gecici.basis.y)
		elif t.begins_with("mer"):      # mer1.40: merdivende o yükseklikte (oyuncunun gerçek tutuşu)
			gecici = Ladder.new(6.0, 14.0)
			add_child(gecici)
			gecici.global_position = p.global_position + Vector3(0, 0, -0.55)
			gecici.rotation.y = 0.0
			p.frozen = false
			p.gravity_on = false
			p.ladder = gecici
			p._ladder_t = float(t.substr(3))
			p.show_remote(true)
			p.global_position = gecici.call("point_at", p._ladder_t) + (gecici.call("front_dir") as Vector3) * 0.5
			p.set_physics_process(true)
			p.camera.rotation.x = float(_arg("bak", "-0.3"))
		else:
			p.show_prop(t, 3.0)
		await get_tree().create_timer(1.1).timeout
		get_viewport().disable_3d = false
		for k in 2:
			await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(gen, yuk, Image.INTERPOLATE_LANCZOS)
		atl.blit_rect(im, Rect2i(0, 0, gen, yuk), Vector2i((i % sut) * gen, (i / sut) * yuk))
		get_viewport().disable_3d = true
		atl.save_jpg(_arg("cik", "/tmp/oyuncu.jpg"), 0.9)
		if gecici != null:
			p.free_hold = Vector3.INF
			if t.begins_with("mer"):
				p.ladder = null
				p._ladder_hands_off()
			gecici.queue_free()
		else:
			p.drop_prop()
		await get_tree().create_timer(0.6).timeout
	atl.save_jpg(_arg("cik", "/tmp/oyuncu.jpg"), 0.9)
	get_tree().quit()
