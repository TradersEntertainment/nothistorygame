extends Node
var ch: Node
var pl: Node3D
var satir_t := -1.0
var t := 0.0

func _yaz(a, b = "") -> void:
	var yol := "D:/oyun_gecici/denetim2b/gunluk.txt"
	var f := FileAccess.open(yol, FileAccess.READ_WRITE if FileAccess.file_exists(yol) else FileAccess.WRITE)
	f.seek_end()
	f.store_line("%6.1f %s%s" % [Time.get_ticks_msec() / 1000.0, a, b])
	f.close()

func _process(d: float) -> void:
	t += d

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_yaz("B2S acildi")
	GameState.settings["timed_choices"] = false
	ch = Node3D.new()
	ch.set_script(load("res://tests/_cevre/b2s_bolum.gd"))
	get_tree().root.add_child.call_deferred(ch)
	await ch.ready
	pl = ch.player
	pl.set("frozen", true)
	ch.hud.set_fade(0.0)
	ch.hud.line_shown.connect(func(k: String): if k.begins_with("D2_H_09"): satir_t = t)
	_yaz("B2S basla ", Time.get_ticks_msec())
	for i in 20:
		await get_tree().process_frame
	_zemin()
	Engine.time_scale = 2.0
	for sec: Array in [[1.7, 1], [2.0, 1], [2.2, 1], [2.5, 1], [2.8, 1], [1.7, 2], [2.5, 2], [2.8, 2]]:
		await _bakis(sec[0], sec[1])
	Engine.time_scale = 3.0
	for s: Array in [[8.0, "dur"], [16.0, "dur"], [22.0, "dur"], [30.0, "dur"], [60.0, "dur"], [100.0, "dur"], [22.0, "dal"], [35.0, "dal"], [100.0, "dal"], [22.0, "yuz"]]:
		await _kayik(s[0], s[1])
	_yaz("B2S BITTI ", Time.get_ticks_msec())
	get_tree().quit()

func _dokun(a: String) -> void:
	Input.action_press(a)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(a)
	await get_tree().process_frame

func _bakis(sn: float, secim: int) -> void:
	satir_t = -1.0
	pl.set("frozen", true)
	ch._swim()
	while satir_t < 0.0:
		await _dokun("advance")
	while not ch.hud._choice_box.visible:
		await _dokun("advance")
	var acik := t - satir_t
	while t - satir_t < sn:
		await get_tree().process_frame
	var yaw0 := rad_to_deg(pl.rotation.y)
	await _dokun("choice_%d" % secim)
	var bekle := 0
	while pl.get("frozen") and bekle < 2000:
		await get_tree().process_frame
		bekle += 1
	var g: Vector3 = ch._water(ch._shore_water(ch._shore_landing())) if secim == 1 else ch._water(ch.level.chain_point() + Vector3(1.5, 0, 1.5))
	var to := g - pl.global_position
	var sap := rad_to_deg(wrapf(atan2(-to.x, -to.z) - pl.rotation.y, -PI, PI))
	await get_tree().create_timer(1.6).timeout
	var son := rad_to_deg(pl.rotation.y)
	_yaz("B2S BAKIS secim=%d sn=%.1f (kutu %.1f sn'de) bas_yaw=%.0f sapma=%.0f derece, 1,6 sn sonra yaw=%.0f" % [secim, sn, acik, yaw0, sap, son])
	pl.global_position = g
	while not pl.get("frozen"):
		await get_tree().process_frame
	await get_tree().create_timer(3.0).timeout      # kalan dönüş ve bekleme bitsin

func _kayik(gezi: float, tur: String) -> void:
	pl.set("frozen", true)
	ch._boat_i = 0
	ch._boat_place()
	for i in int(gezi * 30.0):
		ch._boat_tick(1.0 / 30.0)
	pl.global_position = ch._water(ch.level.swim_start())
	var tag0: Node = ch.level.boat.get_node_or_null("PatrolTag")
	if tag0:
		tag0.free()
	var g: Vector3 = ch._water(ch.level.chain_point() + Vector3(1.5, 0, 1.5))
	var sonuc := []
	var bas := func() -> void: sonuc.append(await ch._swim_free(g, "chain"))
	bas.call()
	while pl.get("frozen"):
		await get_tree().process_frame
	Input.action_press("move_forward")
	var b: Node3D = ch.level.boat
	var t0 := t
	while b.get_node_or_null("PatrolTag") == null and t - t0 < 40.0:
		await get_tree().process_frame
	var gt := t
	var ilk := b.global_position.distance_to(pl.global_position)
	if tur == "dur":
		Input.action_release("move_forward")
	var enaz := 99.0
	var an := 0.0
	var dal := -1.0
	var kara := -9.0
	var izle := ""
	var sonraki := 0.0
	while t - gt < 9.0 and sonuc.is_empty():
		var f := Vector2(b.global_position.x - pl.global_position.x, b.global_position.z - pl.global_position.z).length()
		if f < enaz and not (tur == "dal" and dal > 0.0 and t - dal < 1.6):
			enaz = f
			an = t - gt
		if tur == "dal" and dal < 0.0 and f < 6.0:
			dal = t
			_dokun("dive")
		kara = maxf(kara, ch.level.surface_h(b.global_position.x, b.global_position.z) - ch.level.water_y)
		if t - gt >= sonraki:
			sonraki += 1.5
			izle += " (%.0f,%.0f)" % [b.global_position.x - ch.level.end_point().x, b.global_position.z - ch.level.end_point().z]
		await get_tree().process_frame
	Input.action_release("move_forward")
	pl.global_position = g
	while sonuc.is_empty():
		await get_tree().process_frame
	_yaz("B2S KAYIK %s gezi=%.0f ilk=%.1f enaz=%.1f m (%.1f sn) carpma=%s kara=%.1f yol=%s" % [tur, gezi, ilk, enaz, an, not sonuc[0], kara, izle])

func _zemin() -> void:
	var e: Vector3 = ch.level.end_point()
	for z in [-7, -9, -11, -13, -16, -20, -30]:
		var s := "B2S ZEMIN z=%d:" % z
		for x in range(-90, 61, 10):
			s += " %.1f" % (maxf(ch._ground_y_path(e.x + x, e.z + z), ch.level.surface_h(e.x + x, e.z + z)) - ch.level.water_y)
		_yaz(s)
