extends Node
## 38o surun üstü: haritayı ya da foto kipini kapatan B boruyu çalmamalı; düz B çalmalı. Uçuş işaretlerinin adı haritadaki ad mı.
var n_ok := 0
var n_kal := 0
var bitti := false
var _h: Node = null
var ham := 0          # B'nin "yeni basıldı" göründüğü çizim karesi sayısı (bölüm döngüleri de o karede okur)
var sayilan := 0      # bunlardan hud._pressed'in kabul ettikleri


func _process(_d: float) -> void:
	if _h != null and Input.is_action_just_pressed("red_button"):
		ham += 1
		if _h._pressed("red_button"):
			sayilan += 1


func esit(ad: String, a: Variant, b: Variant) -> void:
	if a == b:
		n_ok += 1
	else:
		n_kal += 1
	print("MSINA %s %s -> %s%s" % ["TAMAM" if a == b else "KALDI", ad, a, "" if a == b else "   beklenen: %s" % b])


func bekle(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Gerçek girdi kare başında gelir: basış fizik adımında verilir, aynı karenin process_frame'i onu "yeni basıldı" görür
func bas(dugme: int) -> void:
	await get_tree().physics_frame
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
			await bas(JOY_BUTTON_A)
			await get_tree().process_frame
			birak(JOY_BUTTON_A)
		await bekle(0.1)
		t += 0.1
	await bekle(1.5)
	var w := 0.0
	while not ch.hud.map_ready() and w < 15.0:      # ayak üstü söz ekrandayken harita açılmaz
		await bekle(0.25)
		w += 0.25
	print("MSINA harita hazir %.1f sn sonra (konusma=%s karart=%s doku=%s alan=%s)" % [w, ch.hud.is_talking(), ch.hud.is_faded(), MapView.texture() != null, MapView.field(get_tree()) != null])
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
	_h = hud
	hud.set_fade(0.0)
	print("MSINA kuruldu %d ms" % Time.get_ticks_msec())
	await bas(JOY_BUTTON_LEFT_STICK)
	birak(JOY_BUTTON_LEFT_STICK)
	await gez_bekle(ch)
	esit("kol algilandi", GameState.pad, true)
	# 1. harita: aşağı ile açılır, B ile kapanır
	esit("harita acilabilir", hud.map_ready(), true)
	await bas(JOY_BUTTON_DPAD_DOWN)
	birak(JOY_BUTTON_DPAD_DOWN)
	await bekle(0.3)
	esit("harita acik", hud._world_map != null and get_tree().paused, true)
	await bas(JOY_BUTTON_B)
	esit("harita B ile kapandi", hud._world_map == null and not get_tree().paused, true)
	birak(JOY_BUTTON_B)
	await bekle(0.6)
	esit("harita: basis bolum karesinde goruluyor, sayilmiyor", [ham, sayilan], [1, 0])
	esit("harita kapaninca gezinti suruyor", bitti or ch.hud._hedef_ham == "", false)
	# 2. foto kipi
	hud.open_photo_mode()
	await bekle(0.3)
	esit("foto kipi acik", hud._photo != null and get_tree().paused, true)
	await bas(JOY_BUTTON_B)
	esit("foto B ile kapandi", hud._photo == null and not get_tree().paused, true)
	birak(JOY_BUTTON_B)
	await bekle(0.6)
	esit("foto: basis bolum karesinde goruluyor, sayilmiyor", [ham, sayilan], [2, 0])
	esit("foto kapaninca gezinti suruyor", bitti or ch.hud._hedef_ham == "", false)
	# 3. düz B boruyu çalar
	await bas(JOY_BUTTON_B)
	await get_tree().process_frame
	await get_tree().process_frame
	birak(JOY_BUTTON_B)
	await bekle(0.3)
	esit("duz B sayiliyor", [ham, sayilan], [3, 1])
	esit("duz B boruyu caliyor", ch.hud._hedef_ham, "")
	var t := 0.0
	while not bitti and t < 12.0:
		if hud.line_open:
			await bas(JOY_BUTTON_A)
			await get_tree().process_frame
			birak(JOY_BUTTON_A)
		await bekle(0.1)
		t += 0.1
	esit("gezinti bitti", bitti, true)
	# 4. karşı deney: düzeltme yokmuş gibi (işaret silinir), haritayı kapatan B geziyi bitirmeli
	ch.player.frozen = false
	await gez_bekle(ch)
	await bas(JOY_BUTTON_DPAD_DOWN)
	birak(JOY_BUTTON_DPAD_DOWN)
	await bekle(0.3)
	await bas(JOY_BUTTON_B)
	hud._unpaused_frame = -1
	await get_tree().process_frame
	birak(JOY_BUTTON_B)
	await bekle(0.3)
	esit("karsi deney: duzeltmesiz B boruyu caliyordu", ch.hud._hedef_ham, "")
	# 5. uçuş işaretlerinin adları (kimlikler sehir.gd'deki gibi büyük harf)
	var pw := NihatPowers.new()
	for k in ["khora", "pammakaristos"]:
		esit("isaret " + k, pw._lm_ad(String(k).to_upper()), tr("LM_%s_NAME" % String(k).to_upper()))
	esit("isaret GALATA degismedi", pw._lm_ad("GALATA"), tr("LM_GALATA"))
	pw.free()
	print("MSINA BITTI gecen=%d kalan=%d" % [n_ok, n_kal])
	get_tree().quit()
