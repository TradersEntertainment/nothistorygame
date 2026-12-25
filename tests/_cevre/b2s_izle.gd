extends Node
## Bölüm 2 yüzme kareleri (kapak.sh --kod ile takılır): hızlı seçimden sonraki bakış, durup kayığı bekleyen yüzücü
const D := "D:/oyun_gecici/denetim2b/"
var ch: Node
var pl: Node3D
var satir_t := -1.0
var t := 0.0

func _process(d: float) -> void:
	t += d

func _yaz(a: String) -> void:
	print("IZLE %.1f %s" % [t, a])

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ch.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	GameState.settings["timed_choices"] = false
	ch = Node3D.new()
	ch.set_script(load("res://tests/_cevre/b2s_bolum.gd"))
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	pl = ch.player
	pl.set("frozen", true)
	ch.hud.line_shown.connect(func(k: String):
		_yaz("SATIR " + k)
		if k.begins_with("D2_H_09"): satir_t = t)
	await get_tree().create_timer(3.0).timeout
	ch.hud.set_fade(0.0)
	await _sec("kiyi", 1, 2.2)
	pl.global_position = ch._water(ch._shore_water(ch._shore_landing()))
	while not pl.get("frozen"):
		await get_tree().process_frame
	await get_tree().create_timer(3.0).timeout
	await _sec("zincir", 2, 2.0)
	Input.action_press("move_forward")
	var b: Node3D = ch.level.boat
	while b.get_node_or_null("PatrolTag") == null:
		await get_tree().process_frame
	var gt := t
	await get_tree().create_timer(0.8).timeout
	Input.action_release("move_forward")
	var k := 0
	var enaz := 99.0
	while t - gt < 9.5:
		var f := Vector2(b.global_position.x - pl.global_position.x, b.global_position.z - pl.global_position.z).length()
		enaz = minf(enaz, f)
		if t - gt > 1.0 + k * 1.1 and k < 8:
			_yaz("GECIS %.1f sn uzaklik=%.1f istem='%s'" % [t - gt, f, ch.hud._prompt_text() if ch.hud.has_method("_prompt_text") else ""])
			await _kare("gecis%d" % k)
			k += 1
		await get_tree().process_frame
	_yaz("GECIS bitti enaz=%.1f" % enaz)
	print("IZLE BITTI")
	get_tree().quit()

func _sec(ad: String, secim: int, sn: float) -> void:
	satir_t = -1.0
	pl.set("frozen", true)
	ch._swim()
	while satir_t < 0.0:
		await _dokun("advance")
	while not ch.hud._choice_box.visible:
		await _dokun("advance")
	while t - satir_t < sn:
		await get_tree().process_frame
	await _kare(ad + "_secim")
	await _dokun("choice_%d" % secim)
	while pl.get("frozen"):
		await get_tree().process_frame
	var g: Vector3 = ch._water(ch._shore_water(ch._shore_landing())) if secim == 1 else ch._water(ch.level.chain_point() + Vector3(1.5, 0, 1.5))
	var to := g - pl.global_position
	_yaz("%s sapma=%.0f derece" % [ad, rad_to_deg(wrapf(atan2(-to.x, -to.z) - pl.rotation.y, -PI, PI))])
	await _kare(ad + "_basla")
	if secim == 1:
		await get_tree().create_timer(1.3).timeout
		_yaz("%s 1,3 sn sonra sapma=%.0f" % [ad, rad_to_deg(wrapf(atan2(-to.x, -to.z) - pl.rotation.y, -PI, PI))])

func _dokun(a: String) -> void:
	Input.action_press(a)
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release(a)
	await get_tree().process_frame

func _kare(k: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(D + "izle_" + k + ".jpg", 0.9)
