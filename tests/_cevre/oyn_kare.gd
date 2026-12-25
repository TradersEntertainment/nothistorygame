extends Node
## Oynanış karesi: bölümü açar, senaryo dosyasını oynatır, ARAYÜZLE birlikte kare alır (kapak_aday arayüzü gizler).
## --bolum=9 --senaryo=C:/…/x.gd --out=C:/oyun/kare/oyn --ad=etiket [--bekle=4] [--kalite=3] [--bayrak=ad:deger,…]
## Senaryo: extends RefCounted, func kos(t, ch, pl, hud): t.kare("ad"), t.bekle(sn), t.sakin(), t.bas("eylem", sn)
var a := {}
var _n := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			a[s.substr(2, i - 2)] = s.substr(i + 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = int(a.get("kalite", "3"))
	GameState.apply_settings()
	seed(1453)
	for s: String in (a.get("bayrak", "") as String).split(",", false):
		GameState.flags[s.get_slice(":", 0)] = s.get_slice(":", 1)
	var ch: Node = null
	if a.get("bolum", "") != "":
		ch = (load("res://scenes/chapter%s.tscn" % a["bolum"]) as PackedScene).instantiate()
		get_tree().root.add_child.call_deferred(ch)
		await get_tree().process_frame
		await get_tree().process_frame
		get_tree().current_scene = ch
	await bekle(float(a.get("bekle", "4")))
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string(a["senaryo"])
	if g.reload() != OK:
		print("OYN SENARYO HATASI")
		get_tree().quit(1)
		return
	await g.new().kos(self, ch, ch.get("player") if ch else null, ch.get("hud") if ch else null)
	print("OYN BITTI")
	get_tree().quit()


func bekle(sn: float) -> void:
	await get_tree().create_timer(sn, true, false, true).timeout


func kareler(n := 1) -> void:
	for i in n:
		await get_tree().process_frame


func kare(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg((a.get("out", "C:/oyun/kare/oyn") as String).path_join("%s_%s.jpg" % [a.get("ad", "m"), ad]), 0.92)
	print("OYN KARE %s fps=%d cizim=%d" % [ad, Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func bas(eylem: String, sn := 0.05) -> void:
	for b in [true, false]:
		var e := InputEventAction.new()
		e.action = eylem
		e.pressed = b
		Input.parse_input_event(e)      # kare başında işlenir: just_pressed bekleyen herkes görür
		await kareler(2)
		if b:
			await bekle(sn)


## Açılış konuşması bitsin, oyuncu serbest kalsın (seçenek çıkarsa ilkini seçer)
func sakin(en_cok := 90.0) -> void:
	var ch := get_tree().current_scene
	var h = ch.get("hud")
	var pl = ch.get("player")
	var t := 0.0
	var ok := 0
	while t < en_cok and ok < 20:
		var mesgul: bool = h.line_open or pl.frozen or h._choice_box.visible or get_tree().paused
		ok = 0 if mesgul else ok + 1
		if mesgul:
			await bas("choice_1" if h._choice_box.visible else "advance", 0.04)
		await bekle(0.05)
		t += 0.1
	print("OYN SAKIN t=%.1f don=%s" % [t, pl.frozen])


## İnsan gibi girdi: gerçek olay gönder (Input.action_press olay üretmez)
func olay(eylem: String) -> void:
	for b in [true, false]:
		var e := InputEventAction.new()
		e.action = eylem
		e.pressed = b
		Input.parse_input_event(e)
		await kareler(2)


func tus(k: Key) -> void:
	for b in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = b
		Input.parse_input_event(e)
		await kareler(2)
