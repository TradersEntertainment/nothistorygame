extends "res://tests/_cevre/t30o_eski.gd"
## 30o takviye ve kaçış denemesi: oyuncu gerçek tuşlarla yürür (kapak.sh --kod ile açılır, işi bitince yeniyi açar)
const AD := "t30o_eski"
const SENLER := ["don", "kule"]
var _sen := ""
var _yol: Array = []           # [x, z] uğranacak yerler
var _izle := false
var _en_az := 99.0
var _icinde := 0
var _adim := 0
var _t0 := 0


func _run() -> void:
	GameState.pace = true
	hud.set_fade(0.0)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for c in carriers:
		c.visible = false
	ladder.visible = true
	climbed = true
	_duel_won = true
	tower_won = true
	phase = "tower"
	emperor.visible = true
	if has_method("_kuleden_in"):
		player.global_position = tower_ladder.top_exit()
		await call("_kuleden_in")
	print("NOBET ", guards.map(func(g: WallGuard) -> Vector3: return g.global_position.snapped(Vector3.ONE * 0.1)))
	for i in SENLER.size():
		_sen = SENLER[i]
		await _oyna(i == SENLER.size() - 1)
	Input.action_release("move_back")
	Input.action_release("sprint")
	var n: Node = load("res://tests/_cevre/t30o_s_yeni.gd").new()
	get_tree().root.add_child(n)
	queue_free()


func _oyna(kacis: bool) -> void:
	for s in reinforcements:
		s.queue_free()
	reinforcements.clear()
	if get("_boluk") != null:
		(get("_boluk") as Array).clear()
	_takviye_hal = 3
	await get_tree().process_frame
	await get_tree().process_frame
	_takviye_hal = 0
	_en_az = 99.0
	_icinde = 0
	_adim = 0
	player.global_position = Vector3(13.32, Blachernae.WALK_Y + 0.05, 3.3)
	player.face(player.global_position + Vector3(-10, 1.6, -1))
	_t0 = Time.get_ticks_msec()
	player.frozen = false
	_izle = true
	if _sen == "don":
		_yol = [[8.0, 2.3]]
		await _bitene_dek(8.0)
	elif _sen == "bati":
		_yol = [[4.0, 1.6], [-3.0, 1.0], [-6.0, 1.6]]
		await _bitene_dek(12.0)
	elif _sen == "dur":
		await get_tree().create_timer(0.3).timeout
		await _kare("dur_basi")
	player.frozen = true
	for g in guards:
		g.active = false
	_yaz("takviye")
	_takviye()
	player.frozen = false
	match _sen:
		"kule": _yol = [[13.6, 3.3], [17.5, 3.3]]
		"don": _yol = [[13.0, 2.3], [14.2, 2.9]]
		"kapi": _yol = [[15.2, 1.6], [18.5, 1.4]]
		"bati": _yol = [[-9.0, 1.4], [-12.5, 2.2]]
	_kare_sonra(3.2, "a")
	await get_tree().create_timer(8.7).timeout
	phase = "flee"
	if kacis:
		_kacis()
	await _reinforce(false)
	_say("saniye 9")
	await _kare(_sen + "_b")
	await get_tree().create_timer(3.0).timeout
	_yol = []
	Input.action_release("move_forward")
	player.frozen = true
	var dus := 0.0
	while not player.is_on_floor() and dus < 2.5:
		await get_tree().process_frame
		dus += get_process_delta_time()
	_say("kacis oncesi")
	player.face(Vector3(20.0, 13.3, 2.3) if player.global_position.x > 0.0 else Vector3(-20.0, 13.3, 2.3))
	await _kare(_sen + "_c")
	if player.global_position.x > 0.0:
		await _dis(_sen + "_dis", Vector3(8.8, 14.2, 3.7), Vector3(14.6, 12.4, 1.9))
	else:
		await _dis(_sen + "_dis", Vector3(-1.0, 14.2, 3.7), Vector3(-9.0, 12.6, 2.0))
	_izle = false
	if not kacis:
		return
	if player.global_position.y > Blachernae.WALK_Y - 2.0:
		await _flee_down()
	else:
		_yaz("asagida: kararma yolu")
	_yaz("SONUC shoved=%s rode=%s made=%s pushed=%s" % [shoved, rode, made_it, pushed])


## Kaçış başlayınca (denetim açılınca) merdivene koşar, S + Shift ile iner
func _kacis() -> void:
	while _chasers_cache.is_empty():
		await get_tree().process_frame
	_say("kovalayanlar=%d" % _chasers_cache.size())
	for c: Array in _chasers_cache:
		print("   kovalayan ", (c[0] as Node3D).global_position.snapped(Vector3.ONE * 0.01))
	while player.frozen:
		await get_tree().process_frame
	_yaz("denetim acildi")
	var te := ladder.top_exit()
	_yol = [[te.x, te.z]]
	_kare_sonra(0.6, "kacis")
	while player.ladder != ladder and not _flee_done and not shoved:
		await get_tree().process_frame
	_yaz("tutundu" if player.ladder == ladder else "tutunamadi")
	_yol = []
	Input.action_release("move_forward")
	Input.action_press("move_back")
	Input.action_press("sprint")


func _bitene_dek(sn: float) -> void:
	var b := Time.get_ticks_msec()
	while not _yol.is_empty() and Time.get_ticks_msec() - b < int(sn * 1000.0):
		await get_tree().process_frame
	Input.action_release("move_forward")


func _kare_sonra(sn: float, ad: String) -> void:
	var sen := _sen
	await get_tree().create_timer(sn).timeout
	await _kare(sen + "_" + ad)


func _kare(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/%s_%s.jpg" % [AD, ad], 0.9)


func _dis(ad: String, c: Vector3, b: Vector3) -> void:
	var k := Camera3D.new()
	add_child(k)
	k.global_position = c
	k.look_at(b)
	k.fov = 60.0
	k.current = true
	await get_tree().create_timer(0.3).timeout
	await _kare(ad)
	k.queue_free()
	player.camera.current = true


func _yaz(s: String) -> void:
	print("T30O %s/%s t=%.1f %s oyuncu=%s merdiven=%s hal=%d fps=%d" % [AD, _sen, (Time.get_ticks_msec() - _t0) / 1000.0, s,
		player.global_position.snapped(Vector3.ONE * 0.01), player.ladder != null, _takviye_hal, Engine.get_frames_per_second()])


func _say(s: String) -> void:
	var ara := 0
	var dogu := 0
	var gor := 0
	var px := player.global_position.x
	for a in reinforcements:
		if not a.visible:
			continue
		gor += 1
		if a.global_position.x > px + 0.4:
			dogu += 1
		elif a.global_position.x > CLIMB_X:
			ara += 1
	_yaz("%s | gorunen=%d/%d merdivenle_arada=%d dogusunda=%d en_yakin=%.2f icinde=%d/%d" % [s, gor, reinforcements.size(), ara, dogu,
		_en_az, _icinde, _adim])


func _physics_process(_d: float) -> void:
	if player == null:
		return
	if not _yol.is_empty() and not player.frozen:
		var h: Array = _yol[0]
		var to := Vector2(float(h[0]) - player.global_position.x, float(h[1]) - player.global_position.z)
		if player.ladder == null:
			player.rotation.y = atan2(-to.x, -to.y)
		if to.length() < 0.25:
			_yol.pop_front()
			if _yol.is_empty():
				Input.action_release("move_forward")
		else:
			Input.action_press("move_forward")
	if _izle and _takviye_hal > 0:
		_adim += 1
		var ic := false
		for a in reinforcements:
			var q := a.global_position - player.global_position
			if a.visible and absf(q.y) < 1.2:
				var u := Vector2(q.x, q.z).length()
				_en_az = minf(_en_az, u)
				ic = ic or u < 0.5
		if ic:
			_icinde += 1
