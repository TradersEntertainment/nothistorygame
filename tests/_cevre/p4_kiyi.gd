extends "res://scripts/chapter2.gd"
## Bölüm 2 kıyı kaçışı ve duraklar denemesi (görüntüsüz): kumsalın yürünür yerlerini ve durakların çevresindeki engelleri basar, sonra
## kaçışı sahte tuşlarla birkaç yoldan oynar: duz (askerin üstüne), kacin (5 m kala yana), erken (9 m kala yana), yuru, dur, teslim.
## Sonunda saklanma sahnesi (_fici_ardi) baştan sona oynar. --kare=klasör (pencereli): saniyede bir oyuncunun gözünden jpg yazar.

var _yol_adi := ""
var _kosuyor := false
var _kare := ""


func _kareler() -> void:
	var n := 0
	while _kare != "":
		await get_tree().create_timer(0.8, true, false, true).timeout
		if phase == "deneme2":
			var g := get_viewport().get_texture().get_image()
			g.resize(960, 540)
			g.save_jpg("%s/%s_%02d.jpg" % [_kare, _yol_adi, n], 0.85)
			n += 1


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--kare="):
			_kare = a.substr(7)
	hud.set_fade(1.0)
	for i in 3:
		await get_tree().physics_frame
	_place_watchers()
	phase = "deneme"
	hits = 1
	_gorundu = true
	var l := _shore_landing()
	var e := level.end_point()
	print("KIYI landing=%s saklan=%s" % [(l - e).snapped(Vector3.ONE * 0.1), (_saklan_yeri() - e).snapped(Vector3.ONE * 0.1)])
	print("ARCHER %s" % [_archers.map(func(a: Dictionary) -> Vector3: return ((a["sol"] as Node3D).global_position - e).snapped(Vector3.ONE * 0.1))])
	print("WATCH %s ates=%s" % [_watchers().map(func(g: Node3D) -> Vector3: return (g.global_position - e).snapped(Vector3.ONE * 0.1)), (_watch_fire.global_position - e).snapped(Vector3.ONE * 0.1)])
	for d: float in DURAKLAR:
		var yakin: Array = []
		for o in level.obstacles:
			if o["s"] > d - 4.0 and o["s"] < d + 14.0:
				yakin.append("%s@%.1f%s" % [o["kind"], o["s"], str(o.get("x", ""))])
		print("DURAK %.1f yag=%s engel=%s" % [d, str(level.yagda.call(level.s_to_world(d, 0.0, 0.0)) if level.yagda is Callable else level.yagda(level.s_to_world(d, 0.0, 0.0))), yakin])
	hud.set_fade(0.0)
	player.floating = false
	player.global_position = l
	Engine.time_scale = 2.0 if _kare == "" else 1.0
	level.set_ship_s(121.0)
	_kareler()
	_muhafiz_kos()
	await get_tree().create_timer(12.0).timeout
	var ev: Array = _guards.map(func(g: Node3D) -> Vector3: return g.global_position)
	print("BEKLE guards=%s" % [ev.map(func(p: Vector3) -> Vector3: return (p - e).snapped(Vector3.ONE * 0.1))])
	for yol: String in ["duz", "erken", "kiyidan", "yuru", "dur", "teslim", "kacin"] if _kare == "" else ["duz", "kacin"]:
		_yol_adi = yol
		_birak()
		player.free_hold = Vector3.INF
		player.global_position = l
		player.velocity = Vector3.ZERO
		player.face(Vector3(e.x, l.y + 1.4, l.z))
		for i in 2:
			_guards[i].global_position = ev[i]
		await get_tree().process_frame
		phase = "deneme2"
		_kosuyor = true
		_surucu()
		var t0 := GameState.play_time
		var tutan: Node3D = await _kovalamaca()
		_kosuyor = false
		_birak()
		print("KACIS2 yol=%s sonuc=%s sure=%.1f yer=%s guards=%s" % [yol, "SAKLANDI" if tutan == null else ("TESLIM" if _teslim else "TUTULDU%d" % _guards.find(tutan)), GameState.play_time - t0,
			(player.global_position - e).snapped(Vector3.ONE * 0.1), _guards.map(func(g: Node3D) -> Vector3: return (g.global_position - e).snapped(Vector3.ONE * 0.1))])
		await get_tree().process_frame
	_yol_adi = "sakla"
	await _fici_ardi()
	_kare = ""
	print("SONUC outcome=%s guards=%s" % [_outcome, _guards.map(func(g: Node3D) -> Vector3: return (g.global_position - e).snapped(Vector3.ONE * 0.1))])
	get_tree().quit()


func _birak() -> void:
	for a in ["move_forward", "sprint", "interact"]:
		Input.action_release(a)


func _surucu() -> void:
	var yer := _saklan_yeri()
	var e := level.end_point()
	var t := 0.0
	while _kosuyor:
		await get_tree().process_frame
		if not _kosuyor:
			return
		t += get_process_delta_time()
		var q := player.global_position
		if t < 0.35 or _yol_adi == "dur":
			continue
		if _yol_adi == "teslim":
			if t > 2.0:
				Input.action_press("interact")
			continue
		var hedef := yer
		if q.distance_to(yer) > 5.0:
			for dz: float in {"erken": [6.0, 5.0, 4.0], "kiyidan": [-1.0, -0.4, 0.4, 1.2]}.get(_yol_adi, [2.6, 1.9, 1.0, 3.4, 5.6, 0.2, -0.6, -1.4]):
				hedef = Vector3(q.x - 3.0, q.y, e.z + dz)
				if _hat_bos(q, hedef):
					break
		var v := _guards[1].global_position - q
		if _yol_adi == "kacin" and v.x < 0.5 and v.x > -5.0:
			var yan := 1.0 if v.z < 0.0 else -1.0
			hedef = Vector3(q.x - 1.8, q.y, _guards[1].global_position.z + yan * 3.2)
		player.face(Vector3(hedef.x, player.camera.global_position.y, hedef.z))
		Input.action_press("move_forward")
		if _yol_adi != "yuru":
			Input.action_press("sprint")
		if q.distance_to(yer) < SAKLAN_M:
			Input.action_release("move_forward")
			if fmod(t, 0.4) < 0.1:
				Input.action_press("interact")
			else:
				Input.action_release("interact")
