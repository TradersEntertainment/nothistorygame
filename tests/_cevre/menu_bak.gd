extends Node
## Başlık ve ana menü, HUD ile: oyunun kendi açılışından kareler.
func _ready() -> void:
	var o := "C:/oyun/kare/menu3/"
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var t0 := Time.get_ticks_msec()
	var ch: Node = (load("res://scenes/chapter1.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().process_frame
	print("MENUBAK acilis_ms=", Time.get_ticks_msec() - t0)
	for k in [["baslik", 8.0], ["baslik2", 3.0]]:
		await get_tree().create_timer(k[1]).timeout
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(o + k[0] + ".jpg", 0.93)
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.physical_keycode = KEY_SPACE
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().create_timer(0.3).timeout
	var e2 := ev.duplicate()
	e2.pressed = false
	Input.parse_input_event(e2)
	for k in [["menu", 2.5], ["menu2", 6.0]]:
		await get_tree().create_timer(k[1]).timeout
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(o + k[0] + ".jpg", 0.93)
	get_tree().quit()
