extends Node
## Geçici: 33o, 34o, 32o top sahnelerinin oyuncu gözünden kareleri (bölümün kendi akışıyla)
const Y := "C:/oyun/kare/ajan/sis_top/"
var ch: Node
var son := {}


static func basla(eski: Node, l: Array) -> void:
	var t := (load("res://tests/_cevre/zz_top_cek.gd") as GDScript).new() as Node
	eski.get_tree().root.add_child(t)
	eski.queue_free()
	t._kos(l)


func _b(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(Y + ad + ".jpg", 0.92)
	print("CEK ", ad, " perde=", ch.hud._fade.color.a)


func _ac(b: String) -> void:
	if is_instance_valid(ch):
		ch.queue_free()
		await _b(1.0)
	var s := GDScript.new()
	s.source_code = "extends \"res://scripts/chapter%s.gd\"\nfunc _run() -> void:\n\tpass\n" % b
	print("ALT ", b, " ", s.reload())
	ch = (load("res://scenes/chapter%s.tscn" % b) as PackedScene).instantiate()
	ch.set_script(s)
	get_tree().root.add_child(ch)
	await _b(6.0)


## Dolumu atla, verilen noktaya at
func _at(nisan: Callable) -> void:
	var c = ch.crew
	c.state = "aim"
	c._start_aim()
	var esk: Callable = c.target
	c.target = nisan
	for i in 2:
		c._solve_aim()
		c._apply_aim()
	c.target = esk
	await _b(0.4)
	c._fire()
	while c.state == "fly":
		await get_tree().process_frame
	print("ATIS counted=%s yazi='%s' yon=%s" % [c.counted, c.feedback, c.miss_dir])


func _dolum() -> void:
	while not ch.drill.active:
		await get_tree().process_frame


func _kos(l: Array) -> void:
	DirAccess.make_dir_recursive_absolute(Y)
	await _b(1.0)
	if "33" in l:
		await _ac("33o")
		ch._warn_shot()
		while not (is_instance_valid(ch.rizzo) and ch._ship_moving):
			await get_tree().process_frame
		await _b(1.0)
		await _cek("33o_uyari_perde")
		await _dolum()
		await _at(func() -> Vector3: return ch._ring_pos() + Vector3(1.8 * 2.7 - 6.0, 0, 3.0))
		await _b(1.0)
		await _cek("33o_uyari_atis")
		while ch._ring.visible:
			await get_tree().process_frame
		await _b(3.0)
		ch._big_gun()
		await _b(0.6)
		await _cek("33o_buyuk_basi")
		await _dolum()
		await _at(func() -> Vector3: return ch.rizzo.global_position + Vector3(1.8 * 4.8 - 7.0, 0, 3.0))
		await _b(1.0)
		await _cek("33o_buyuk_atis")
		print("BUYUK big=", ch.big, " warn=", ch.warn)
	if "34" in l:
		await _ac("34o")
		for i in ch.level.clay.size():
			ch.level.break_clay(i)
		await ch._onto_sled()
		ch._test_shot()
		while ch.phase != "shot" or not is_instance_valid(ch.fatih):
			await get_tree().process_frame
		await _b(0.7)
		await _cek("34o_perde")
		await _dolum()
		ch.crew.before_fire = Callable()
		var p: Vector3 = ch.level.post.global_position
		await _at(func() -> Vector3: return ch._gy(p + Vector3(0, 0, -20.0)))
		await _b(0.6)
		await _cek("34o_yakin_atis")
		await _b(2.8)
		await _cek("34o_yakin_soz")
		print("DIREK hit=", ch.hit)
	if "32" in l:
		GameState.flags["siege_gun_hit"] = true
		await _ac("32o")
		ch._guns()
		while ch._yamaklar.is_empty():
			await get_tree().process_frame
		await _b(0.35)
		await _cek("32o_perde")
		await _b(0.8)
		await _cek("32o_acik")
	print("CEK SON")
	get_tree().quit()
