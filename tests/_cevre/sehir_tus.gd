extends Node
## Bölüm 1'in ilk sözleri E ve Boşluk'la geçiliyor mu (gerçek tuş olayı); geçilen sözün süresi, sesin süresiyle
var ch: Node

func _ready() -> void:
	GameState.skip_title = true
	ch = (load("res://scenes/chapter1.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().process_frame
	get_tree().current_scene = ch
	var hud = null
	while hud == null:
		await get_tree().process_frame
		hud = ch.get("hud")
	print("TUS bolum acildi")
	while hud.prompt_text() == "":
		await get_tree().process_frame
	await get_tree().create_timer(0.3).timeout
	print("TUS istem=", hud.prompt_text())
	await tus(KEY_E)
	for x in [["D1P_T_01", KEY_E], ["D1P_H_02", KEY_SPACE], ["D1P_T_03", KEY_E]]:
		var u := 0.0
		while not (hud.line_open and hud.simdiki.get("anahtar", "") == x[0]) and u < 20.0:
			await get_tree().process_frame
			u += get_process_delta_time()
		if u >= 20.0:
			print("TUS %s baslamadi, acik=%s" % [x[0], hud.simdiki.get("anahtar", "")])
			continue
		var t0 := Time.get_ticks_msec()
		var ses := float(hud.simdiki.get("sure", 0.0))
		await get_tree().create_timer(0.5).timeout
		var basis := 0
		while hud.line_open and hud.simdiki.get("anahtar", "") == x[0] and Time.get_ticks_msec() - t0 < 12000:
			basis += 1
			await tus(x[1])
			await get_tree().create_timer(0.3).timeout
		print("TUS %s tus=%s basis=%d gecen=%.1f sn ses=%.1f sn ipucu='%s' donuk=%s" % [x[0], OS.get_keycode_string(x[1]), basis, (Time.get_ticks_msec() - t0) / 1000.0, ses, hud._sub_hint.text, ch.player.frozen])
	get_tree().quit()


func tus(k: int) -> void:
	for basili in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k as Key
		e.physical_keycode = k as Key
		e.pressed = basili
		Input.parse_input_event(e)
		await get_tree().create_timer(0.1).timeout
