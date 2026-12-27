extends Node
## Yüzme kareleri (sıralı): kapak.sh 2 --bekle=5 --kodbekle=60 --kod='var n = load("res://tests/_cevre/yuzme_cek.gd").new()|n.ch = ch|n.plan = "dur,kulac,hizli,dalis,arka"|ch.add_child(n)'
## Her durum için 8 kare tek levhada: kare/kapak/yz_<ek><durum>.jpg
var ch: Node
var plan := "dur,kulac,hizli,dalis,arka"
var ek := ""
var hud_gor := false
var hedef := "shore"
var bakis := -0.06
var _p: Player


func _ready() -> void:
	_kos.call_deferred()


func _kos() -> void:
	_p = ch.get("player")
	var lv: Node = ch.get("level")
	var hud: Hud = ch.get("hud")
	hud.set_fade(0.0)
	hud.clear_card()
	hud.visible = hud_gor
	lv.call("yol_kapat", false)
	_p.gravity_on = false
	_p.move_mode = "walk"
	_p.show_remote(true)
	_p.stow_hands(true)
	_p.global_position = ch.call("_water", lv.call("swim_start"))
	_p.look_lock = false
	_p.floating = true
	ch.set("phase", "swim")
	if plan.contains("okcu"):
		ch.call("_place_watchers")
	var g: Vector3 = ch.call("_shore_landing") if hedef == "shore" else lv.call("chain_point")
	var goal: Vector3 = ch.call("_water", Vector3(_p.global_position.x - 30.0, 0, _p.global_position.z - 36.0))
	ch.call("_swim_free", goal, "chain" if hedef != "shore" else "x")
	await _bek(1.6)
	for d: String in plan.split(","):
		_p.camera.rotation.x = bakis
		match d:
			"dur":
				_tus([])
				await _bek(1.2)
				await _dizi(d, 0.3)
			"kulac":
				_tus(["move_forward"])
				await _bek(1.6)
				await _dizi(d, 0.19)
			"hizli":
				_tus(["move_forward", "sprint"])
				await _bek(1.4)
				await _dizi(d, 0.13)
			"yorgun":
				_tus(["move_forward", "sprint"])
				await _bek(4.2)
				await _dizi(d, 0.16)
			"dalis":
				_tus(["move_forward"])
				await _bek(1.0)
				ch.set("_breath", 1.0)
				ch.set("_dive_t", 1.6)
				await _dizi(d, 0.28)
			"arka":
				_tus(["move_forward", "sprint"])
				await _bek(1.5)
				var y0 := _p.rotation.y
				_p.camera.rotation.x = -0.35
				_tus(["move_back", "sprint"])
				_p.rotation.y = y0 + PI
				await _bek(1.2)
				await _dizi(d, 0.2)
				_p.rotation.y = y0
				_p.camera.rotation.x = 0.0
			"harita":
				(ch.get("hud") as Hud).visible = true
				ch.call("_budget")
				await _bek(3.9)
				await _tek(d)
			"harita7":
				(ch.get("hud") as Hud).visible = true
				(ch.get("hud") as Hud).budget_map(tr("UI_CH7_MAP"), tr("UI_CH7_MAP_FROM"), tr("UI_CH7_MAP_TO"), 3.0)
				await _bek(2.6)
				await _tek(d)
			"halka":
				_tus([])
				(load("res://scripts/combat/ok_ucusu.gd") as GDScript).call("halka", lv, _p.global_position - _p.global_transform.basis.z * 0.4, 1.1, {"su": lv.get("water_y")})
				await _bek(0.12)
				await _tek(d)
			"batik", "iskele":
				_tus([])
				var by: Vector3 = lv.get("wreck_spot") if d == "batik" else (lv.call("end_point") as Vector3) + Vector3(22.0, 0, -5.6)
				var ny := Vector3(5.0, 0, 6.5) if d == "batik" else Vector3(-1.9, 0, 0)
				_p.global_position = Vector3(by.x + ny.x, _p.global_position.y, by.z + ny.z)
				if d == "iskele":
					_p.global_position.y -= 0.17
				await _bek(0.3)
				_p.face(Vector3(by.x, float(lv.get("water_y")) + 0.4, by.z))
				await _bek(0.4)
				await _tek(d)
			"fes", "kutuk", "ficilar", "okcu":
				_tus([])
				(ch.get("_swim_found") as Dictionary)["fez"] = true
				var ff: Node3D = lv.get("fez_float")
				var hd: Node3D = ff
				var uz := 1.7
				if d == "kutuk":
					hd = lv.get("swim_debris")[2]
					uz = 3.2
				elif d == "ficilar":
					hd = lv.get("swim_debris")[1]
					uz = 2.4
				elif d == "okcu":
					hd = (ch.get("_archers")[0]["sol"]) if not (ch.get("_archers") as Array).is_empty() else ff
					uz = 14.0
				var yn := (_p.global_position - hd.global_position) * Vector3(1, 0, 1)
				if d == "okcu":
					yn = Vector3(0.3, 0, -1)
				var yr: Vector3 = hd.global_position + yn.normalized() * uz
				_p.global_position = Vector3(yr.x, _p.global_position.y, yr.z)
				await _bek(0.3)
				_p.face(hd.global_position + Vector3(0, 0.1, 0))
				await _bek(0.4)
				await _tek(d)
			"yan":
				_tus(["move_forward"])
				await _bek(1.0)
				_p.camera.rotation.x = -0.45
				await _bek(0.8)
				await _dizi(d, 0.2)
				_p.camera.rotation.x = 0.0
	_tus([])
	print("YUZMECEK bitti")
	get_tree().quit()


func _tek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg("C:/oyun/kare/kapak/yz_%s%s_2.jpg" % [ek, ad], 0.92)
	print("KAPAK yuzme %s" % ad)


func _tus(l: Array) -> void:
	for a: String in ["move_forward", "move_back", "move_left", "move_right", "sprint"]:
		if a in l:
			Input.action_press(a)
		else:
			Input.action_release(a)


func _bek(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func _dizi(ad: String, ara: float) -> void:
	var lv := Image.create_empty(1920, 1080, false, Image.FORMAT_RGB8)
	Engine.time_scale = 0.35      # okuma süresi kareleri atlatmasın
	for i in 8:
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if i == 2 or i == 5:
			im.save_jpg("C:/oyun/kare/kapak/yz_%s%s_%d.jpg" % [ek, ad, i], 0.92)
		im.resize(480, 270, Image.INTERPOLATE_BILINEAR)
		var b := Image.create_empty(480, 270, false, Image.FORMAT_RGB8)
		b.copy_from(im)
		lv.blit_rect(b, Rect2i(0, 0, 480, 270), Vector2i((i % 4) * 480, (i / 4) * 270))
		await _bek(ara)
	Engine.time_scale = 1.0
	lv = lv.get_region(Rect2i(0, 0, 1920, 540))
	lv.save_jpg("C:/oyun/kare/kapak/yz_%s%s.jpg" % [ek, ad], 0.92)
	var ym: Node = _p.yuzme
	print("KAPAK yuzme %s hiz=%.2f goz=%.2f fps=%d" % [ad, ym.get("_hiz") if ym else -1.0, _p.camera.global_position.y - (ym.get("su_y") if ym else 0.0), Engine.get_frames_per_second()])
