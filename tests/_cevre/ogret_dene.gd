extends Node
## hud.ogret denemesi (oyuncunun ekranı): yazı 14 sn sonra da duruyor mu, istem gelince çekiliyor mu, H'ye basınca sönüyor mu.
##   SURE=300 bash C:/oyun/arac/kapak.sh 8 --bekle=14 --kodbekle=40 --adet=0 --kod='var n = load("res://tests/_cevre/ogret_dene.gd").new()|ch.get_tree().root.add_child(n)|n.basla(ch)'
var _oldu := false


func basla(ch: Node) -> void:
	var hud: Hud = ch.get("hud")
	var pl: Player = ch.get("player")
	pl.frozen = false
	hud.ogret(GameState.tr_pad("UI_FEZ_HINT"), func() -> bool: return _oldu)
	await _bekle(14.0)
	await _kare("1_14sn", hud)
	hud.set_prompt("[E] ...")
	await _bekle(1.0)
	await _kare("2_istem", hud)
	hud.set_prompt("")
	await _bekle(1.0)
	await _kare("3_geri", hud)
	var e := InputEventKey.new()
	e.keycode = KEY_H
	e.physical_keycode = KEY_H
	e.pressed = true
	Input.parse_input_event(e)
	for i in 4:
		await get_tree().process_frame
		_oldu = _oldu or Input.is_action_pressed("fez")
	e = e.duplicate()
	e.pressed = false
	Input.parse_input_event(e)
	await _bekle(1.2)
	await _kare("4_basildi", hud)


func _bekle(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _kare(ad: String, hud: Hud) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	im.save_jpg("C:/oyun/kare/kapak/ogret_%s.jpg" % ad, 0.9)
	print("OGRET %s istem=\"%s\" ham=\"%s\" oldu=%s" % [ad, hud.prompt_text(), hud._istem_ham, _oldu])
