extends Node
## 10z'yi gerçek oyuncu gibi oynatan sürücü (kapak.sh --kod ile): satırları E ile geçer, seçer, ateşi durdurur, tabağı taşır.
## sen: "yangin" (1. ve 3. kazan yanar) | "ziyafet" (1. kazan taşar, termos kurtarır; pilav, helva)
var ch: Node
var sen := ""
var _t := 0.0
var _bas := 0.0
var _secim := 0
var _kare_adi := {}


static func basla(c: Node, s: String) -> void:
	var n: Node = (load("res://tests/_cevre/z10_sur.gd") as GDScript).new()
	n.ch = c
	n.sen = s
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	c.get_tree().root.add_child(n)


## Bölümün kendisi yerine girişi atlanmış alt sınıfı kurar ve sürer
static func tur(eski: Node, s: String) -> void:
	var a := eski.get_tree()
	(load("res://tests/_cevre/z10_tur.gd") as GDScript).set("sen", s)
	eski.queue_free()
	await a.process_frame
	await a.process_frame
	var c: Node = (load("res://tests/_cevre/z10_tur.tscn") as PackedScene).instantiate()
	a.root.add_child(c)
	basla(c, s)


func _ready() -> void:
	get_tree().current_scene = ch
	if sen == "ziyafet":
		GameState.flags["given"] = {"thermos": "kadri"}
		ch._tezgah_cevresi()
	GameState.bag.erase("chickpeas")
	ch.hud.line_shown.connect(_satir)


static func yaz(m: String) -> void:
	print(m)
	var y := "C:/oyun/log/z10_%s.txt" % ("bassiz" if DisplayServer.get_name() == "headless" else "kare")
	var f := FileAccess.open(y, FileAccess.READ_WRITE if FileAccess.file_exists(y) else FileAccess.WRITE)
	f.seek_end()
	f.store_line("%.1f %s" % [Time.get_ticks_msec() / 1000.0, m])
	f.close()


func _yaz(ad: String) -> void:
	var p: Vector3 = ch.player.global_position
	var k: Vector3 = ch.kadri.global_position
	yaz("Z10 %s t=%.1f tolga=(%.2f, %.2f) kadri=(%.2f, %.2f) fatih=%s" % [ad, Time.get_ticks_msec() / 1000.0, p.x, p.z, k.x, k.z, str(ch.fatih.global_position.snapped(Vector3.ONE * 0.01)) if ch.fatih.visible else "-"])


func _kare(ad: String) -> void:
	_yaz(ad)
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/z10_%s_%s.jpg" % [sen, ad], 0.86)


func _satir(k: String) -> void:
	_bas = -0.75      # satır en az bu kadar durur: kare alınır
	await get_tree().create_timer(0.55).timeout
	if k.begins_with("D10Z_K_TASTE") or k.begins_with("D10Z_K_CRIT") or "FIRE" in k or k in ["D10Z_K_STOVE", "D10Z_K_STOVE_KTHERMOS", "D10Z_K_THERMOS_SAVE", "D10Z_K_WAIT", "D10Z_T_ENTER", "D10Z_F_WHO"] or k.begins_with("D10Z_F_TASTE"):
		_kare(k.trim_prefix("D10Z_"))
	else:
		_yaz(k)
	if k == "D10Z_T_ENTER":
		_bas = -0.4
	if k in ["D10Z_H_FIRE", "D9_T_RADIO_DEAD", "D10Z_H_RADIO", "D10Z_T_RADIO"]:
		await get_tree().create_timer(0.4).timeout
		yaz("Z10 SON good=%d burnt=%d taste=%s" % [ch._good, ch._burnt, ch._taste_key()])
		if sen == "yangin":
			if OS.has_environment("Z10_ON_BIR"):
				_on_bir()
			else:
				tur(ch, "ziyafet")
				queue_free()
		else:
			get_tree().quit()


func _e() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	await get_tree().process_frame
	ev = InputEventAction.new()
	ev.action = "interact"
	ev.pressed = false
	Input.parse_input_event(ev)


var _olcer: Node
var _kazan := -1
var _son := 0.0
var _patladi := false
var _tasi := false

func _process(dt: float) -> void:
	_t += dt
	_bas += dt
	if ch.hud._choice_box.visible and _bas > 0.3:
		_bas = 0.0
		var n: int = 1
		if ch._menu.size() >= 3:
			n = 0
		elif sen == "ziyafet" and ch._menu.size() > 0:
			n = 2
		ch.hud._choice_made.emit(n)
		return
	if ch.hud.line_open:
		if _bas > 0.5:
			_bas = 0.2
			_e()
		return
	if _olcer == null:
		for c in ch.hud.get_children():
			if c is KickMeter:
				_olcer = c
				_kazan = 0
				_t = 0.0
				_olcer.visibility_changed.connect(func() -> void:
					if is_instance_valid(_olcer) and _olcer.visible:
						_kazan += 1
						_t = 0.0
						_kare("ocak%d" % _kazan))
	if is_instance_valid(_olcer) and _olcer.visible and _t > 1.0:
		var h := 0.72
		if (sen == "yangin" and _kazan != 1) or (sen == "ziyafet" and _kazan == 0):
			h = 0.95
		var ileri: float = _olcer.value + (_olcer.value - _son)      # bir kare sonra nerede olacak
		_son = _olcer.value
		var iyi := ileri > 0.6 and ileri < 0.8 if h < 0.8 else ileri > 0.9 and ileri < 1.1
		if iyi and _bas > 0.3:
			_bas = 0.0
			_e()
	if sen == "yangin" and not _patladi and ch.get_children().any(func(n: Node) -> bool: return n is Sprite3D):
		_patladi = true
		_patlama()
	if ch.phase == "tabak" and not _tasi:
		_tasi = true
		_tabak()


func _patlama() -> void:
	for k in 5:
		_kare("patlama%d" % k)
		await get_tree().create_timer(0.22).timeout


func _yuru(p: Vector3, dur: float) -> void:
	var t := 0.0
	while t < 9.0:
		var d := Vector2(ch.player.global_position.x - p.x, ch.player.global_position.z - p.z).length()
		if d < dur or ch.player.frozen:
			break
		ch.player.face(p + Vector3(0, 0.7, 0))
		Input.action_press("move_forward")
		await get_tree().process_frame
		t += get_process_delta_time()
	Input.action_release("move_forward")
	_yaz("yuru_bitti_%.1f" % t)


func _tabak() -> void:
	await get_tree().create_timer(0.8).timeout
	await _kare("tabak_tezgah")
	yaz("Z10 odak=%s istem=%s" % [ch.player.focus_id, ch.hud.prompt_text()])
	await _e()
	await get_tree().create_timer(0.9).timeout
	await _kare("tabak_elde")
	await _yuru(Vector3(-9.3, 0, -5.2), 0.4)
	await _kare("sofra_uzak")
	await _yuru(ch.SOFRA, 1.9)
	await get_tree().create_timer(0.3).timeout
	yaz("Z10 odak=%s istem=%s" % [ch.player.focus_id, ch.hud.prompt_text()])
	await _kare("sofra_yakin")
	await _e()
	await get_tree().create_timer(0.9).timeout
	await _kare("sofra_kondu")
	yaz("Z10 evre=%s" % ch.phase)
	await _yuru(Vector3(-9.3, 0, -5.2), 0.4)
	await _yuru(Vector3(-12.6, 0, -5.4), 0.6)
	yaz("Z10 evre=%s" % ch.phase)
	var i := 0
	while i < 14:      # Sultan'ın gelişi
		await get_tree().create_timer(0.6).timeout
		if ch.fatih.activity == "" and ch.fatih.visible:
			i += 1
			if i in [4, 6, 8, 10]:
				_kare("gelis%d" % i)


## 10Z.2'den sonra Bölüm 11: mutfak hâlâ tütüyor mu (Nihat'ın yolundan ve Tolga'nın yanından)
func _on_bir() -> void:
	set_process(false)
	GameState.chapter_outcomes[10] = "10Z.2"
	ch.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	var c: Node = (load("res://scenes/chapter11.tscn") as PackedScene).instantiate()
	get_tree().root.add_child(c)
	get_tree().current_scene = c
	await get_tree().create_timer(9.0).timeout
	c.hud.set_fade(0.0)
	c.player.frozen = true
	for q: Array in [["uzak", Vector3(-3.0, 0.1, 5.5)], ["yakin", Vector3(-9.6, 0.1, -1.8)]]:
		c.player.global_position = q[1]
		for i in 25:
			c.player.face(Vector3(-13.0, 1.6, -9.0))
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/z10_onbir_%s.jpg" % q[0], 0.86)
		yaz("Z10 onbir %s tolga=%s" % [q[0], str(c._tolga_at)])
	get_tree().quit()
