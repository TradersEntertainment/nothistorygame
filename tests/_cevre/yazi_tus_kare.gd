extends Node
## Atanmış tuş adları oyuncunun gözünden (Bölüm 5: telsiz paneli, eldeki eşya; tekme göstergesi; foto modu yardımı):
##   ET=yazi_tus SURE=400 bash C:/oyun/arac/kapak.sh 5 --bekle=8 --adet=0 --kodbekle=390 --kod='var n = load("res://tests/_cevre/yazi_tus_kare.gd").new()|n.ch = ch|ch.get_tree().root.add_child(n)'
const DIZIN := "C:/oyun/kare/ajan/yazi_tus/"
var ch: Node


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute(DIZIN)
	var hud: Hud = ch.hud
	var t0 := Time.get_ticks_msec()
	while (ch.phase != "protect" or ch._busy or hud.is_talking() or hud.chain_busy()) and Time.get_ticks_msec() - t0 < 120000:
		await _gec()
	print("TUSKARE bölüm açıldı: ", ch.phase, " ", ch._busy)
	GameState.settings["keys"] = {}
	GameState.apply_settings()
	ch._start_tuning()
	t0 = Time.get_ticks_msec()
	while ch._tuner == null and Time.get_ticks_msec() - t0 < 60000:
		await _gec()
	var t: RadioTuner = ch._tuner
	if t == null:
		print("TUSKARE panel açılmadı")
		get_tree().quit()
		return
	t.set_meta("left", 25.0)
	t.freq = t.target + 0.6
	hud.set_held(1, "")
	hud._controls.visible = true
	await _cek("1_varsayilan")
	for e: Array in [["interact", KEY_T], ["move_left", KEY_J], ["move_right", KEY_L], ["kick", KEY_K], ["use_item", KEY_Y]]:
		GameState.rebind(e[0], e[1])
	await _cek("2_atanmis")
	t.visible = false
	var m := KickMeter.new()
	m.label_text = GameState.tr_pad("UI_KICK_HINT")
	m.value = 0.62
	hud.add_child(m)
	m.position = Vector2((get_viewport().get_visible_rect().size.x - m.size.x) / 2.0, get_viewport().get_visible_rect().size.y * 0.24)
	await _cek("3_tekme")
	m.queue_free()
	hud.open_photo_mode()
	await _cek("4_foto")
	GameState.reset_keys()
	print("TUSKARE bitti")
	get_tree().quit()


func _gec() -> void:
	for b: bool in [true, false]:
		var e := InputEventAction.new()
		e.action = "advance"
		e.pressed = b
		Input.parse_input_event(e)
		await get_tree().process_frame
	await get_tree().create_timer(0.15).timeout


func _cek(ad: String) -> void:
	await get_tree().create_timer(0.8, true).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(DIZIN + ad + ".jpg", 0.93)
	print("TUSKARE ", ad)
