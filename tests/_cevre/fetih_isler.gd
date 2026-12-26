extends Node
## Bölüm sonu eli işleri, gerçek tuşla (başsız): D30=30 meşale al ve yak · D30=44b çürük ipi çöz, Yakovos'a ver.
## İstem çıkıyor mu, hedef iş bitince siliniyor mu, iş tamamlanıyor mu

func _ready() -> void:
	_dene.call_deferred()


func _bas(ad: String) -> void:
	await get_tree().process_frame
	Input.action_press(ad)
	var e := InputEventAction.new()
	e.action = ad
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(0.12, false).timeout
	Input.action_release(ad)
	var e2 := InputEventAction.new()
	e2.action = ad
	Input.parse_input_event(e2)
	await get_tree().process_frame


func _istem(ch, s := 6.0) -> String:
	var t := 0.0
	while ch.hud.prompt_text() == "" and t < s:
		await get_tree().process_frame
		t += get_process_delta_time()
	return ch.hud.prompt_text()


func _dene() -> void:
	var b := OS.get_environment("D30")
	var ch = load("res://scenes/chapter%s.tscn" % b).instantiate()
	get_tree().root.add_child(ch)
	Engine.time_scale = 2.0
	var t := 0.0
	while (not is_instance_valid(ch.player) or ch.player.frozen) and t < 90.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	var pl = ch.player
	print("D30 acilis %.0f evre=%s yer=%s" % [t, ch.phase, pl.global_position])
	ch.hud.zincir_birak()
	if b == "30":
		ch._imparator_hazir()
		var m: Soldier = ch._muhafiz[1]
		m.global_position = Vector3(-3.0, ch.WALK, 2.0)
		pl.global_position = Vector3(-6.5, ch.WALK + 0.1, 2.0)
		for i in 20:
			await get_tree().physics_frame
		ch._nobet()
		for i in 10:
			await get_tree().process_frame
		print("D30 uzakta istem='%s' hedef='%s'" % [ch.hud.prompt_text(), ch.hud.get("_hedef_ham")])
		pl.global_position = Vector3(-4.2, ch.WALK + 0.1, 2.0)
		print("D30 yaninda istem='%s'" % await _istem(ch))
		await _bas("interact")
		await get_tree().create_timer(1.2, false).timeout
		var el = pl._prop_item
		print("D30 elde=%s hedef='%s' soz=%s isaret_uzak=%.1f" % [el, ch.hud.get("_hedef_ham"), ch.hud.simdiki.get("anahtar", ""), pl.global_position.distance_to(ch._sonuk.global_position)])
		pl.global_position = Vector3(-0.1, ch.WALK + 0.1, ch._sonuk.global_position.z - 1.2)
		print("D30 mazgalda istem='%s'" % await _istem(ch))
		await _bas("interact")
		await get_tree().create_timer(1.5, false).timeout
		print("D30 yakti=%s hedef='%s' istem='%s'" % [ch.nobet_yakti, ch.hud.get("_hedef_ham"), ch.hud.prompt_text()])
	else:
		ch.yakovos = ch._make_yakovos()
		ch.yakovos.position = ch.YARD + Vector3(-2.95, 0, 1.55)
		ch.add_child(ch.yakovos)
		pl.global_position = ch.WELL + Vector3(-0.9, 0.1, 3.4)
		for i in 20:
			await get_tree().physics_frame
		ch._ipi_coz_isi()
		for i in 10:
			await get_tree().process_frame
		print("D30 uzakta istem='%s' hedef='%s'" % [ch.hud.prompt_text(), ch.hud.get("_hedef_ham")])
		pl.global_position = ch.WELL + Vector3(-1.3, 0.1, 1.0)
		pl.face(ch.WELL + Vector3(-0.68, 1.12, 0.08))
		print("D30 kuyuda istem='%s'" % await _istem(ch))
		await _bas("interact")
		await get_tree().create_timer(1.6, false).timeout
		print("D30 elde=%s hedef='%s' istem='%s' ip_gorunur=%s" % [pl._prop_item, ch.hud.get("_hedef_ham"), ch.hud.prompt_text(), ch._kuyu_ip.visible if is_instance_valid(ch._kuyu_ip) else "-"])
		pl.global_position = ch.yakovos.global_position + Vector3(1.3, 0.1, 0.4)
		pl.face(ch.yakovos.global_position + Vector3(0, 1.4, 0))
		print("D30 yakovosta istem='%s'" % await _istem(ch))
		await _bas("interact")
		await get_tree().create_timer(2.5, false).timeout
		print("D30 verildi=%s hedef='%s' istem='%s' yk_elinde=%s" % [ch._ip_verildi, ch.hud.get("_hedef_ham"), ch.hud.prompt_text(), ch.yakovos.get("held")])
	get_tree().quit()
