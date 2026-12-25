extends Node
## Yer kuralı oyuncunun gözünden, ekranıyla birlikte (kapak.sh --kod ile köke eklenir, karelerini çeker, kendisi çıkar):
## saman yüklü kağnı (dört yandan, içinden), sıra, "Dur!", eşlik, kovalama, yakalanma kartı, çadırın önü.
## bash arac/kapak.sh 9 --kod='var n = load("res://tests/_cevre/acik_kural_cekim.gd").new()|n.ch = ch|n.pl = pl|ch.get_tree().root.add_child(n)' --kodbekle=600
const YK := preload("res://scripts/acikdunya/yer_kurali.gd")
const Yer := preload("res://scripts/acikdunya/yer_bolgeleri.gd")
var yer := "C:/oyun/kare/ajan/kural/"
var ch: Node
var pl: Player
var hud: Hud
var m := Vector3(0, 0, -36)
var _yk: Node
var a: Dictionary
var b: Dictionary
var c: Node3D
var on: Vector3
var _t0 := 0


func kare(k: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_LANCZOS)
	im.save_jpg(yer + k + ".jpg", 0.9)
	say("kare " + k)


func bekle(t: float) -> void:
	await get_tree().create_timer(t).timeout


func say(s: String) -> void:
	print("KURCEK %5.1f %s" % [(Time.get_ticks_msec() - _t0) / 1000.0, s])


func yere(p: Vector3) -> Vector3:
	var y := Unclip.floor_y(pl, Vector3(p.x, 6.0, p.z), 6.0, 20.0)
	return Vector3(p.x, CampDay.height(p.x, p.z) if is_nan(y) else y, p.z)


func koy(p: Vector3, bak: Vector3) -> void:
	pl.velocity = Vector3.ZERO
	pl.global_position = yere(p) + Vector3(0, 0.05, 0)
	pl.face(bak)
	pl.frozen = false


func yuru(sn: float, bitince := Callable(), kos := false) -> void:
	var t := Time.get_ticks_msec()
	Input.action_press("move_forward")
	if kos:
		Input.action_press("sprint")
	while Time.get_ticks_msec() - t < sn * 1000.0 and not (bitince.is_valid() and bitince.call()):
		await get_tree().process_frame
	Input.action_release("move_forward")
	Input.action_release("sprint")


func tus(k: Key) -> void:
	for b: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = b
		Input.parse_input_event(e)
		await get_tree().process_frame


## Bölümün kendi sözleri ve kartları denemeyi durdurmasın
func _process(_d: float) -> void:
	if hud == null or Engine.get_process_frames() % 20 != 0:
		return
	if hud.is_choosing():
		tus(KEY_2)
	elif hud.line_open and pl != null and pl.zone_focus == "":
		tus(KEY_E)


func _kur(kural: Dictionary, ops := {}) -> void:
	if is_instance_valid(_yk):
		_yk.queue_free()
		await get_tree().process_frame
	ops["bolgeler"] = [Yer.yap("deneme", "ordugah", func(p: Vector3) -> bool: return p.z < m.z + 5.0 and absf(p.x) < 60.0, 10, {"kural": kural})]
	ops["taraf"] = "B"
	ops["donem"] = "kusatma"
	_yk = YK.kur(ch, pl, hud, ops)
	_yk.kademe_degisti.connect(func(a: int, b: int, _bo: String) -> void: say("kademe %d>%d" % [a, b]))
	_yk.yakalandi.connect(func(_bo: String) -> void: say("yakalandi"))
	_yk.serbest.connect(func(_bo: String, y: Vector3, c: bool) -> void: say("serbest %s çadırdan %s" % [y.snappedf(0.1), c]))


## Görünen en yakın nöbetçimize döner
func _nobetciye_bak() -> bool:
	var en := INF
	var h := Vector3.INF
	for l: Array in _yk._kadro.values():
		for k: Dictionary in l:
			if String(k["gorev"]) != "yok" and (k["n"] as Node3D).global_position.distance_to(pl.global_position) < en:
				en = (k["n"] as Node3D).global_position.distance_to(pl.global_position)
				h = (k["n"] as Node3D).global_position
	if h != Vector3.INF:
		pl.face(h + Vector3(0, 1.45, 0))
	return h != Vector3.INF


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(yer)
	get_tree().create_timer(330.0).timeout.connect(get_tree().quit)
	get_tree().current_scene = ch
	GameState.shots_dir = ""
	GameState.autotest = false
	hud = ch.get("hud")
	_t0 = Time.get_ticks_msec()
	while hud.is_faded() and Time.get_ticks_msec() - _t0 < 40000:
		await get_tree().process_frame
	GameState.flags["fez"] = false
	GameState.flags["pocket"] = []
	hud.set_fez(false)
	var goz3 := [Yer.GOZ, Yer.GOZ]
	await _kur({"sahip": "O", "B": goz3, "kagit": [], "kilik": false})
	a = _yk.saman_arabasi(yere(m + Vector3(2.5, 0, 0)), 0.0)
	b = _yk.bank(yere(m + Vector3(-3.4, 0, 0)), 90.0)
	c = _yk.nobetci_cadiri("O", yere(m + Vector3(-1.0, 0, -14.0)), 0.0)
	on = _yk._ops["cadir"]["O"]
	await _nobet()      # önce hareketli kısım: makine dolunca koşu yarıda kalabiliyor
	await _kur({"sahip": "O", "B": goz3, "kagit": [], "kilik": false})
	_yk.gizle_ekle(a)
	_yk.gizle_ekle(b)
	await _yerler()
	print("KURCEK bitti")
	get_tree().quit()


func _yerler() -> void:
	# Kağnı: dışarıdan dört yan
	koy(m + Vector3(0, 0, 12), m)
	var cam := Camera3D.new()
	cam.cull_mask = pl.camera.cull_mask
	cam.attributes = pl.camera.attributes
	cam.fov = 55.0
	get_tree().root.add_child(cam)
	cam.current = true
	hud.visible = false
	var o: Vector3 = (a["dugum"] as Node3D).global_position
	for x: Array in [["1_saman_sag", Vector3(3.0, 1.62, 2.2)], ["2_saman_sol", Vector3(-3.0, 1.62, -1.6)], ["3_saman_on", Vector3(0.6, 1.62, 5.0)], ["4_saman_alt", Vector3(2.4, 0.75, -2.0)]]:
		cam.global_position = o + (x[1] as Vector3)
		cam.look_at(o + Vector3(0, 0.85, 0.2))
		await bekle(0.4)
		await kare(x[0])
	# Bizans ve Ceneviz nöbetçisi yakından
	for x: Array in [["B", "4b_bizans"], ["G", "4c_ceneviz"]]:
		var kk: Array = []
		for i in 2:
			var n: Dictionary = _yk._nobetci_yap(x[0])
			n["gorev"] = "poz"
			var g: Person = n["n"]
			g.global_position = yere(m + Vector3(-0.8 + i * 1.6, 0, 6.0 - i * 0.5))
			g.rotation_degrees.y = 12.0 - i * 24.0
			g.visible = true
			kk.append(g)
		cam.global_position = yere(m + Vector3(0, 0, 9.0)) + Vector3(0, 1.62, 0)
		cam.look_at(yere(m + Vector3(0, 0, 6.0)) + Vector3(0, 1.15, 0))
		await bekle(1.2)
		await kare(x[1])
		for g: Person in kk:
			g.visible = false
	cam.queue_free()
	pl.camera.make_current()
	hud.visible = true
	# Kağnıya yaklaşır, istem, içi, çıkış
	koy((a["giris"] as Vector3) + Vector3(2.6, 0, 0.3), o + Vector3(0, 0.9, 0))
	await bekle(0.8)
	await yuru(4.0, func() -> bool: return pl.zone_focus != "")
	await bekle(0.6)
	say("istem '%s' odak '%s'" % [hud.prompt_text(), pl.focus_id])
	await kare("5_istem_saman")
	await tus(KEY_E)
	await bekle(0.8)
	say("samanda %s istem '%s' göz %.2f" % [_yk.gizli(), hud.prompt_text(), pl.camera.global_position.y - o.y])
	await kare("6_samanda")
	pl.camera.rotation.x = -0.45
	await bekle(0.3)
	await kare("7_samanda_asagi")
	pl.rotation.y += 2.4
	pl.camera.rotation.x = -0.1
	await bekle(0.3)
	await kare("8_samanda_arka")
	await tus(KEY_E)
	await bekle(0.6)
	say("çıktı %s yer %s" % [not _yk.gizli(), (pl.global_position - o).snappedf(0.1)])
	# Sıra
	koy((b["giris"] as Vector3) + Vector3(1.6, 0, 0.5), (b["dugum"] as Node3D).global_position + Vector3(0, 0.4, 0))
	await bekle(0.6)
	await yuru(4.0, func() -> bool: return pl.zone_focus != "")
	await bekle(0.6)
	say("istem '%s'" % hud.prompt_text())
	await kare("9_istem_sira")
	await tus(KEY_E)
	await bekle(1.0)
	await kare("10_sirada")
	await tus(KEY_E)
	await bekle(0.6)


func _nobet() -> void:
	# Kâğıtsız: dur, eşlik. Bölümün telsiz sözü bitsin (konuşanın üstüne gelinmez)
	var sus := Time.get_ticks_msec()
	var bas := sus
	while Time.get_ticks_msec() - sus < 4000 and Time.get_ticks_msec() - bas < 60000:
		if hud.line_open or hud.is_choosing() or hud.chain_busy():
			sus = Time.get_ticks_msec()
		await get_tree().process_frame
	var iz3 := [Yer.IZIN, Yer.IZIN]
	await _kur({"sahip": "O", "B": iz3, "kagit": ["tezkire"], "kilik": false})
	koy(m + Vector3(0, 0, 8.0), m)
	await bekle(0.6)
	await yuru(4.5, func() -> bool: return _yk.kademe >= 2)
	var t := Time.get_ticks_msec()
	while _yk.kademe < 2 and Time.get_ticks_msec() - t < 40000:
		await get_tree().process_frame
	_nobetciye_bak()
	await bekle(0.5)
	await kare("11_dur")
	t = Time.get_ticks_msec()
	while _yk.kademe == 2 and Time.get_ticks_msec() - t < 40000:
		await get_tree().process_frame
	_nobetciye_bak()
	await bekle(0.8)
	await kare("12_eslik")
	t = Time.get_ticks_msec()
	var n := 0
	while _yk.kademe == 3 and Time.get_ticks_msec() - t < 40000:
		_nobetciye_bak()
		await yuru(0.5)
		n += 1
		if n == 4:
			await kare("13_eslik_yolda")
	await bekle(0.5)
	await kare("14_eslik_bitti")
	# Düşman yeri: kovalama, yakalanma, çadır
	var y3 := [Yer.YASAK, Yer.YASAK]
	await _kur({"sahip": "O", "B": y3, "kagit": [], "kilik": false}, {"cadir": {"O": on}})
	koy(m + Vector3(0, 0, 8.0), m)
	await bekle(0.6)
	await yuru(4.5, func() -> bool: return _yk.kademe >= 2)
	t = Time.get_ticks_msec()
	while _yk.kademe < 4 and Time.get_ticks_msec() - t < 40000:
		await get_tree().process_frame
	_nobetciye_bak()
	await bekle(0.35)
	await kare("15_kova")
	pl.face(m + Vector3(20, 1.5, -3))
	await yuru(2.2, func() -> bool: return _yk._busy, true)
	await kare("16_kacis")
	_nobetciye_bak()
	await bekle(0.7)
	await kare("17_kova_yakin")
	t = Time.get_ticks_msec()
	while not _yk._busy and Time.get_ticks_msec() - t < 40000:
		await get_tree().process_frame
	await bekle(1.5)
	await kare("18_kart")
	while _yk._busy and Time.get_ticks_msec() - t < 60000:
		await get_tree().process_frame
	await bekle(0.8)
	say("çadırın önünde: %.1f m" % pl.global_position.distance_to(on))
	await kare("19_salindi")
	pl.face(c.global_position + Vector3(0, 1.2, 0))
	await bekle(0.4)
	await kare("20_cadira_bakis")
	await bekle(4.0)
	_nobetciye_bak()
	await bekle(0.6)
	say("çadırdan sonra kademe %d" % _yk.kademe)
	await kare("21_cadirdan_eslik")
