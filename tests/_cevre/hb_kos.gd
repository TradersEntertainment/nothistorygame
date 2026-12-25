extends Node
## Geçici deneme (hikaye_bayrak): 9'da küpün geri verilişi, Eşyaların Akıbeti kâğıdı, sonra 20o =hot_bang botu
var ch: Node
var pl: Player
var n := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kos()


func _kare(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/hb_%s.jpg" % ad, 0.92)


func _bek(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _kos() -> void:
	Engine.time_scale = 6.0
	var t := 0.0
	while ch.get("phase") != "free" and t < 90.0:
		await _bek(0.5)
		t += 0.5
	Engine.time_scale = 1.0
	print("HB serbest ", t)
	if not "cube" in GameState.bag:
		GameState.bag.append("cube")
	GameState.flags["cube_one_face"] = false
	GameState.give("cube", "guards", "cube_huseyin_4a")
	pl.frozen = true
	pl.global_position = ch.GATE_POS + Vector3(0.75, ch._ground_y(ch.GATE_POS.z) + 0.05, 1.5)
	pl.face(ch.huseyin.global_position + Vector3(0, 1.3, 0))
	await _bek(0.6)
	ch._cube_back()
	for i in 22:
		await _bek(0.9)
		await _kare("kup%02d" % i)
	pl.show_prop("cube", 2.4)
	await _bek(1.1)
	await _kare("elde")
	await _bek(2.0)
	print("HB one_face=", GameState.flags.get("cube_one_face"), " bag=", GameState.bag)
	# Kâğıt: dönen Tolga (H1) ve 1453'te kalan ikisi (T2, H3)
	GameState.bag.assign(["phone", "tape", "chickpeas", "cube", "cologne", "lighter", "thermos", "powerbank", "selfie"])
	GameState.spend("tape", "cannon_10b")
	GameState.spend("cologne", "lutfi_cologne_6a")
	var c15: GDScript = load("res://scripts/chapter15.gd")
	for d: Array in [["dondu", true, true], ["kaldi", false, false], ["hikmetsiz", true, false]]:
		for id: String in ItemFates.items():
			print("HB %s %s iz=%s" % [d[0], id, ItemFates.trace(id, d[1], d[2])])
		var k: PanelContainer = c15.paper_panel(ItemFates.rows(d[1], d[2]), 820.0)
		ch.hud.add_child(k)
		await get_tree().process_frame
		k.size = k.get_combined_minimum_size()
		var vs := get_viewport().get_visible_rect().size
		k.scale = Vector2.ONE * minf(1.0, (vs.y - 40.0) / k.size.y)
		k.position = (vs - k.size * k.scale) * 0.5
		await _bek(0.4)
		await _kare("kagit_" + str(d[0]))
		k.queue_free()
	# 20o: bantlı top 10B.3'te patladı
	GameState.autotest = true
	GameState.autotest_variant = "hot_bang"
	GameState.start_chapter = 20
	GameState.start_scene = "res://scenes/chapter20o.tscn"
	GameState.bag.assign(["phone", "tape"])
	GameState.flags.erase("charges")
	print("HB 20o basliyor ", Time.get_ticks_msec() / 1000)
	get_tree().root.scaling_3d_scale = 0.4
	ch.queue_free()
	get_tree().change_scene_to_file("res://scenes/main.tscn")
	for i in 90:
		await _bek(12.0)
		var s := get_tree().current_scene
		print("HB %d sn sahne=%s evre=%s bant=%s" % [Time.get_ticks_msec() / 1000, s.name if s else "-", s.get("phase") if s else "-", s.get("_taped_now") if s else "-"])
		await _kare("bang%02d" % i)
