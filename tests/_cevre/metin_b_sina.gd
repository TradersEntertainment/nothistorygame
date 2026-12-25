extends Node
## 38o surun üstü: haritayı ya da foto kipini kapatan B boruyu çalmamalı; düz B çalmalı. Uçuş işaretlerinin adı haritadaki ad mı.
var n_ok := 0
var n_kal := 0
var bitti := false


func esit(ad: String, a: Variant, b: Variant) -> void:
	if a == b:
		n_ok += 1
	else:
		n_kal += 1
	print("MSINA %s %s -> %s%s" % ["TAMAM" if a == b else "KALDI", ad, a, "" if a == b else "   beklenen: %s" % b])


func bekle(s: float) -> void:
	await get_tree().create_timer(s).timeout


func bas(dugme: int) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = dugme
	e.pressed = true
	e.pressure = 1.0
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func birak(dugme: int) -> void:
	var e := InputEventJoypadButton.new()
	e.button_index = dugme
	e.pressed = false
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func gez(ch: Node) -> void:
	bitti = false
	await ch._explore()
	bitti = true


func gez_bekle(ch: Node) -> void:
	gez(ch)
	var t := 0.0
	while ch.hud._hedef_ham == "" and t < 20.0:
		if ch.hud.line_open:
			bas(JOY_BUTTON_A)
			await get_tree().process_frame
			birak(JOY_BUTTON_A)
		await bekle(0.1)
		t += 0.1
	await bekle(1.5)
	print("MSINA gezinti basladi %.1f sn, hedef: %s | duyulan: %s" % [t, ch.hud._hedef_ham, bitti])


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TranslationServer.set_locale("tr")
	await get_tree().process_frame
	var ch: Node3D = Node3D.new()
	ch.set_script(load("res://tests/_cevre/metin_b_38o.gd"))
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	var hud = ch.hud
	hud.set_fade(0.0)
	ch.galley.position = ch.ROW_TO
	var foot: Vector3 = ch.galley.to_global(Vector3(0, ch.DECK, -9.4))
	var top := Vector3(foot.x, ch.WALK_Y + 0.4, ch.WALL_Z - 2.3)
	ch.ladder = ch._merdiven((top - foot).length(), rad_to_deg(atan2((top - foot).z, (top - foot).y)), foot)
	ch.ladder.position = foot
	ch.ladder.rotation.y = PI
	ch.add_child(ch.ladder)
	ch.player.global_position = ch.ladder.top_exit() + Vector3(0, 0.05, 0)
	print("MSINA kuruldu %d ms" % Time.get_ticks_msec())
	bas(JOY_BUTTON_LEFT_STICK)
	birak(JOY_BUTTON_LEFT_STICK)
	await gez_bekle(ch)
	esit("kol algilandi", GameState.pad, true)
	# 1. harita: aşağı ile açılır, B ile kapanır
	esit("harita acilabilir", hud.map_ready(), true)
	bas(JOY_BUTTON_DPAD_DOWN)
	birak(JOY_BUTTON_DPAD_DOWN)
	await bekle(0.3)
	esit("harita acik", hud._world_map != null and get_tree().paused, true)
	bas(JOY_BUTTON_B)
	esit("harita B ile kapandi", hud._world_map == null and not get_tree().paused, true)
	esit("ham basis bolume sizabilir (eski hatanin nedeni)", Input.is_action_just_pressed("red_button"), true)
	esit("ayni basis bolumde sayilmiyor", hud._pressed("red_button"), false)
	birak(JOY_BUTTON_B)
	await bekle(0.6)
	esit("harita kapaninca gezinti suruyor", bitti, false)
	# 2. foto kipi
	hud.open_photo_mode()
	await bekle(0.3)
	esit("foto kipi acik", hud._photo != null and get_tree().paused, true)
	bas(JOY_BUTTON_B)
	esit("foto B ile kapandi", hud._photo == null and not get_tree().paused, true)
	esit("foto basisi bolumde sayilmiyor", Input.is_action_just_pressed("red_button") and not hud._pressed("red_button"), true)
	birak(JOY_BUTTON_B)
	await bekle(0.6)
	esit("foto kapaninca gezinti suruyor", bitti or ch.hud._hedef_ham == "", false)
	# 3. düz B boruyu çalar
	bas(JOY_BUTTON_B)
	await get_tree().process_frame
	await get_tree().process_frame
	birak(JOY_BUTTON_B)
	await bekle(0.3)
	esit("duz B boruyu caliyor", ch.hud._hedef_ham, "")
	var t := 0.0
	while not bitti and t < 12.0:
		if hud.line_open:
			bas(JOY_BUTTON_A)
			await get_tree().process_frame
			birak(JOY_BUTTON_A)
		await bekle(0.1)
		t += 0.1
	esit("gezinti bitti", bitti, true)
	# 4. karşı deney: düzeltme yokmuş gibi (işaret silinir), haritayı kapatan B geziyi bitirmeli
	ch.player.frozen = false
	await gez_bekle(ch)
	bas(JOY_BUTTON_DPAD_DOWN)
	birak(JOY_BUTTON_DPAD_DOWN)
	await bekle(0.3)
	bas(JOY_BUTTON_B)
	hud._unpaused_frame = -1
	await get_tree().process_frame
	birak(JOY_BUTTON_B)
	await bekle(0.3)
	esit("karsi deney: duzeltmesiz B boruyu caliyordu", ch.hud._hedef_ham, "")
	# 5. uçuş işaretlerinin adları
	var pw := NihatPowers.new()
	var harita := {}
	for m: Dictionary in Landmarks1453.all():
		harita[String(m["key"])] = tr(m["name_key"])
	print("MSINA sehir etkin=%s" % [IstSehir.active != null])
	var gelen: Array = IstSehir.flight_data_v2()["landmarks"]
	for l: Array in gelen:
		var k := String(l[0]).to_lower()
		if k in ["khora", "pammakaristos"]:
			esit("isaret %s" % l[0], pw._lm_ad(String(l[0])), harita[k])
		elif tr("LM_" + String(l[0])) != "LM_" + String(l[0]):
			print("MSINA   %s = %s" % [l[0], pw._lm_ad(String(l[0]))])
	pw.free()
	print("MSINA BITTI gecen=%d kalan=%d" % [n_ok, n_kal])
	get_tree().quit()
