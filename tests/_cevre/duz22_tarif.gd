extends Node
## Bölüm 22 gece: tarif sürerken fıçı alınıp oluğa gidilir, E'ye basılır; söz kesilmemeli, hedef "dinle" olmalı.
## kapak.sh 22 --kod="ch.add_child(load('res://tests/_cevre/duz22_tarif.gd').new())" --kodbekle=400
var ch: Node
var pl: Player
var hud: Hud
var iz: Array = []
var _son := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	ch = get_parent()
	pl = ch.player
	hud = ch.hud
	_akis()


func _process(_d: float) -> void:
	var a := str(hud.simdiki.get("anahtar", ""))
	if a != _son:
		_son = a
		iz.append([a, Time.get_ticks_msec()])
		print("T22 soz ", a, " t=", Time.get_ticks_msec())


func _bas(kod: Key) -> void:
	for b in [true, false]:
		var e := InputEventKey.new()
		e.keycode = kod
		e.physical_keycode = kod
		e.pressed = b
		Input.parse_input_event(e)
		await get_tree().create_timer(0.08).timeout


func _bekle(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _yaz(ad: String) -> void:
	var m := hud.marker
	print("T22 ", ad, " odak=", pl.focus_id, " elde=", ch.carrying, " anlatim=", ch._anlatim, " istem='", hud.prompt_text(), "' hedef='", hud._hedef_ham,
		"' e=", hud.tus.e, " is=", hud.konusurken_is, " soz=", _son, " zincir=", hud.chain_busy(), " fitil=", ch._fuse, " konum=", pl.global_position)


func _kare(ad: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/t22_%s.jpg" % ad, 0.9)


func _akis() -> void:
	var t0 := Time.get_ticks_msec()
	while ch.phase != "barrels" and Time.get_ticks_msec() - t0 < 120000:
		await _bas(KEY_ENTER)
		await _bekle(0.3)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _bekle(1.0)
	_yaz("gece")
	pl.global_position = Vector3(ch.BARRELS.x + 0.7, ch.WALK_Y + 0.05, ch.YOL_Z - 0.7 if false else ch.YOL_Z)
	pl.global_position.x -= 1.9
	pl.face(ch.BARRELS + Vector3(0.0, 0.5, -0.3))
	await _bekle(0.4)
	_yaz("fici_basi")
	await _bas(KEY_E)
	await _bekle(0.5)
	_yaz("alindi")
	pl.face(ch.giust.global_position + Vector3(0, 1.3, 0))
	await _bekle(0.3)
	_yaz("komutana_bakis")
	await _kare("1_alindi")
	pl.global_position = Vector3(ch.CHUTE.x - 0.5, ch.WALK_Y + 0.05, ch.YOL_Z - 0.35)
	pl.face(ch.CHUTE + Vector3(0, 0.4, -0.3))
	await _bekle(0.4)
	_yaz("oluk_basi")
	await _kare("2_oluk_tarif")
	for i in 5:
		var once := _son
		await _bas(KEY_E)
		await _bekle(0.5)
		print("T22 E", i, " once=", once, " sonra=", _son, " fitil=", ch._fuse)
	_yaz("e_sonrasi")
	t0 = Time.get_ticks_msec()
	while ch._anlatim and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
	await _bekle(0.3)
	_yaz("tarif_bitti")
	await _kare("3_oluk_istem")
	await _bas(KEY_E)
	await _bekle(0.2)
	_yaz("yakildi")
	while ch._fuse >= 0.0 and ch._fuse < 0.54:
		await get_tree().process_frame
	await _bas(KEY_E)
	await _bekle(0.3)
	print("T22 birakildi isabet=", ch.hits, " kalan=", ch.barrels_left, " hedef='", hud._hedef_ham, "'")
	t0 = Time.get_ticks_msec()
	while ch.hits == 0 and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
	await _bekle(1.0)
	_yaz("ilk_fici_bitti")
	print("T22 SON isabet=", ch.hits)
	get_tree().quit()
