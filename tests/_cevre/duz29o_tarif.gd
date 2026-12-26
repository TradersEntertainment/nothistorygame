extends Node
## Bölüm 29o'yu hatalı davranan gerçek oyuncu gibi oynar (kürekte Boşluk, bordaya ve havaya kanca, süre dolarken son kanca,
## pruvadan ipe, E'siz tırmanış), ölçer ve oyuncunun gözünden kare alır. kapak.sh 29o --kod='ch.add_child(load("res://tests/_cevre/duz29o_tarif.gd").new())'
const O := "C:/oyun/kare/ajan/duz29o/"
var ch: Node
var pl: Player
var bassiz := DisplayServer.get_name() == "headless"
var _y0 := INF
var _p0 := Vector3.INF
var don_max := 0.0
var kay_max := 0.0
var izle := ""
var atla := false
var _at := 0.0
var kanca_t := 0.0


func _ready() -> void:
	process_priority = 100
	ch = get_parent()
	pl = ch.player
	DirAccess.make_dir_recursive_absolute(O)
	get_tree().current_scene = ch      # konuşana dönen kamera (Hud._focus_speaker) bölümü current_scene'de arar
	if OS.get_environment("DUZ29O") == "2":
		_kisa()
	else:
		_oyna()


## Kısa tur: yanaşınca bakış, bordaya ve yukarı atılan kancanın uçuşu, Baltaoğlu'nun kancası (oyuncu yerinde)
func _kisa() -> void:
	var c: Node3D = ch.carrack
	await _bekle(func(): return ch.phase == "row", 60.0)
	await _sn(0.5)
	ch._d = 82.0
	await _bekle(func(): return not ch.meter.enabled, 20.0)
	await _sn(1.3)
	await _kare("t01_yanasti")
	atla = true
	await _bekle(func(): return ch.phase == "hooks", 60.0)
	atla = false
	await _sn(1.0)
	for a: Array in [["t02_borda", Vector3(-3.6, 3.4, -1.0)], ["t03_yukari", Vector3(-3.6, 9.0, -1.0)]]:
		pl.face(c.to_global(a[1]))
		ch.hud.visible = false
		_bas(KEY_E)
		await _bekle(func(): return ch._ucan > 0, 5.0)
		for k in 5:
			await _sn(0.13)
			await _kare("%s_%d" % [a[0], k])
		ch.hud.visible = true
		await _sn(1.4)
	print("DUZ atilan ", ch.hooks_thrown, " tutan ", ch.hooks_caught)
	Engine.time_scale = 12.0
	await _bekle(func(): return pl.frozen, 30.0)
	Engine.time_scale = 1.0
	atla = true
	await _bekle(func(): return ch.phase == "climb", 20.0)
	atla = false
	await _sn(0.2)
	await _kare("t04_balta_kanca1")
	await _sn(0.15)
	await _kare("t04_balta_kanca2")
	await _sn(0.3)
	await _kare("t05_ip_tuttu")
	await _bekle(func(): return ch.hud.line_open, 10.0)
	await _sn(1.0)
	await _kare("t06_konusana_dondu")
	get_tree().quit()


func _tus(k: Key, bas: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = bas
	Input.parse_input_event(e)


func _bas(k: Key) -> void:
	_tus(k, true)
	await get_tree().process_frame
	await get_tree().process_frame
	_tus(k, false)


func _process(dt: float) -> void:
	var g: Node3D = ch.galley
	if ch.phase == "hooks" and not pl.frozen:
		kanca_t += dt
	if izle != "":
		var y := g.global_rotation.y
		if _y0 != INF:
			don_max = maxf(don_max, absf(rad_to_deg(wrapf(y - _y0, -PI, PI))) / maxf(dt, 0.001))
		_y0 = y
		if _p0 != Vector3.INF:
			var h := pl.global_position.distance_to(_p0) / maxf(dt, 0.001)
			if h > kay_max:
				kay_max = h
		_p0 = pl.global_position
	if atla:
		_at -= dt / Engine.time_scale
		if _at <= 0.0 and ch.hud.line_open:
			_at = 0.12
			_gec_tusu(true)
			await get_tree().process_frame
			_gec_tusu(false)


func _olc(ad: String) -> void:
	if izle != "":
		print("DUZ %s: en cok donus %.0f derece/sn, oyuncu en cok %.1f m/sn" % [izle, don_max, kay_max])
	izle = ad
	don_max = 0.0
	kay_max = 0.0
	_y0 = INF
	_p0 = Vector3.INF


func _bekle(f: Callable, sn := 60.0) -> void:
	var t0 := Time.get_ticks_msec()
	while not f.call() and Time.get_ticks_msec() - t0 < sn * 1000.0:
		await get_tree().process_frame
	if not f.call():
		print("DUZ SURE DOLDU ", ch.phase)


func _sn(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _kare(ad: String) -> void:
	if bassiz:
		return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	im.save_jpg(O + ad + ".jpg", 0.9)


func _oyna() -> void:
	var c: Node3D = ch.carrack
	var hud: Hud = ch.hud
	# Yol: derinlik ve gemilere uzaklik
	var sig := -99.0
	for i in 90:
		var p: Vector3 = ch._yer(float(i))
		var q: Vector3 = ch._yer(i + 12.0) - p
		for e: Vector3 in [p, p + q.normalized() * 12.0, p - q.normalized() * 10.0]:
			sig = maxf(sig, SeaBattle.shore_y(e.x, e.z))
	print("DUZ yol boyu %.1f, bas %s, en sig dip %.2f" % [ch._total, (ch._path[0] as Vector3).snapped(Vector3.ONE * 0.1), sig])
	await _bekle(func(): return ch.phase == "row", 60.0)
	await _kus("k0_bas_ust", Vector3(72, 90, 150.2), Vector3(72, 0, 150))
	_olc("kurek")
	await _sn(0.6)
	await _kare("s01_kurek_bas")
	if bassiz:             # basliksiz denemede sure dar: yayin basindan
		ch._d = 34.0
		atla = true
	var basis_n := 0
	var kesik := 0
	var orta := [false, false]
	var sure := 0.0
	var satir := ""
	var bitti := -1.0
	while ch.phase == "row":
		await get_tree().process_frame
		sure += get_process_delta_time()
		var m: RowMeter = ch.meter
		if m.enabled and m.phase > 0.74 and m.phase < 0.88 and not m._pressed_this:
			basis_n += 1
			var acik: bool = hud.line_open
			_bas(KEY_SPACE)
			await get_tree().process_frame
			await get_tree().process_frame
			await get_tree().process_frame
			if acik and not hud.line_open:
				kesik += 1
		if ch._d > 48.0 and not orta[0]:
			orta[0] = true
			await _kare("s02_yay")
		if not m.enabled and bitti < 0.0:
			bitti = sure
			print("DUZ yanasti %.1f sn, hedef='%s', soz suruyor=%s" % [sure, hud._hedef_ham, hud.chain_busy()])
			await _kare("s03_yanasti")
			atla = true
	print("DUZ kurek %d basis, sozu kesen %d, toplam %.1f sn, seri %d" % [basis_n, kesik, sure, ch.meter.streak])
	_olc("yanasma")
	await _bekle(func(): return ch.phase == "hooks")
	atla = false
	_olc("")
	await _sn(1.5)
	# Bordaya nisan: govdeye carpip suya duser
	pl.face(c.to_global(Vector3(-3.6, 2.6, -3.5)))
	_bas(KEY_E)
	await _sn(0.42)
	await _kare("s04_iska_borda")
	await _sn(1.2)
	pl.face(c.to_global(Vector3(-3.6, 12.0, 1.0)))
	_bas(KEY_E)
	await _sn(0.42)
	await _kare("s05_iska_yukari")
	print("DUZ iska borda ", ch._iska(pl.camera.global_position, (c.to_global(Vector3(-3.6, 2.6, -3.5)) - pl.camera.global_position).normalized(), {}).map(func(v): return [c.to_local(v).snapped(Vector3.ONE * 0.1), ch.galley.to_local(v).snapped(Vector3.ONE * 0.1)]))
	print("DUZ iska acik ", ch._iska(pl.camera.global_position, -ch.galley.global_transform.basis.x + Vector3(0, 0.1, 0), {}).map(func(v): return ch.galley.to_local(v).snapped(Vector3.ONE * 0.1)))
	await _sn(1.2)
	# Pruvaya gider; sure dolarken son kanca
	pl.global_position = ch.galley.to_global(Vector3(0.7, SeaBattle.GALLEY_DECK + 0.05, -6.8))
	var hedef: Vector3 = c.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.CARRACK_DECK + 0.9, -5.6))
	pl.face(hedef)
	print("DUZ hedef once: ", hud._hedef_ham)
	Engine.time_scale = 6.0 if not bassiz else 12.0
	await _bekle(func(): return kanca_t > 38.5, 20.0)
	Engine.time_scale = 1.0
	# Sure bitmeden az once atar
	pl.face(hedef)
	await _bekle(func(): return kanca_t > 39.75, 5.0)
	_bas(KEY_E)
	await _bekle(func(): return pl.frozen, 5.0)
	print("DUZ sure doldu: ucan=%d tutan=%d hedef='%s'" % [ch._ucan, ch.hooks_caught, hud._hedef_ham])
	await _bekle(func(): return hud.line_open, 10.0)
	print("DUZ soz %s, ucan=%d tutan=%d hedef='%s'" % [hud.simdiki.get("anahtar", "?"), ch._ucan, ch.hooks_caught, hud._hedef_ham])
	# Az kanca yolu
	ch.hooks_caught = 1
	atla = true
	await _bekle(func(): return ch.phase == "climb", 20.0)
	atla = false
	await _sn(0.25)
	await _kare("s06_balta_kanca")
	await _sn(0.45)
	await _kare("s07_ip_tuttu")
	await _bekle(func(): return hud.line_open, 10.0)
	await _sn(0.9)
	await _kare("s08_bir_ip_kaldi")
	_olc("tirmanma")
	atla = true
	await _bekle(func(): return hud._istem_ham != "", 25.0)
	atla = false
	var t0 := Time.get_ticks_msec()
	await _sn(0.5)
	await _kare("s09_tirman_istem")
	await _sn(0.9)
	_bas(KEY_E)
	await _sn(0.7)
	_bas(KEY_E)
	await _sn(0.35)
	await _kare("s10_tirman")
	await _bekle(func(): return hud._istem_ham == "", 8.0)
	print("DUZ tirmanis %.1f sn" % ((Time.get_ticks_msec() - t0) / 1000.0))
	await _bekle(func(): return hud.line_open, 8.0)
	await _sn(0.1)
	await _kare("s11_dustu")
	_olc("")
	atla = true
	await _bekle(func(): return ch.phase == "sultan", 20.0)
	await _bekle(func(): return SeaBattle.denizde(ch.horse), 20.0)
	atla = false
	await _sn(0.3)
	pl.face(ch.sultan.global_position + Vector3(0, 1.4, 0))
	await _kare("s12_sultan")
	await _sn(4.0 if not bassiz else 1.0)
	pl.face(ch.sultan.global_position + Vector3(0, 1.4, 0))
	await _kare("s13_sultan_suda")
	print("DUZ at y=%.2f z=%.1f kamera acik=%s" % [ch.horse.position.y, ch.horse.position.z, ch.cam != null])
	ch.cam.done = true
	atla = true
	await _bekle(func(): return ch.phase == "gun", 20.0)
	Engine.time_scale = 5.0
	await _bekle(func(): return ch.phase == "wind", 100.0)
	Engine.time_scale = 1.0
	atla = false
	await _sn(1.2)
	await _kare("s14_yelken")
	atla = true
	await _bekle(func(): return ch._giris >= 0.0, 20.0)
	atla = false
	_olc("giris")
	await _sn(1.0)
	await _kare("s15_giris1")
	print("DUZ zincir ", ch._zincir, " gemi ", ch.ships.size())
	await _sn(2.6)
	await _kare("s16_giris2")
	atla = true          # sozleri gecen oyuncu
	await _sn(1.5)
	await _kare("s17_giris3")
	var son := 0
	await _bekle(func(): return ch._outcome != "", 20.0)
	print("DUZ bitti giris=%.1f sonuc=%s baslar %s" % [ch._giris, ch._outcome, (ch.carrack as Node3D).global_position.snapped(Vector3.ONE * 0.1)])
	_olc("")
	await _sn(1.0)
	await _kus("k1_final_ust", Vector3(95, 95, 150.2), Vector3(95, 0, 150))
	await _kus("k2_final_kiyi", Vector3(60, 16, 185), Vector3(110, 3, 150))
	get_tree().quit()


func _kus(ad: String, nereden: Vector3, nereye: Vector3) -> void:
	if bassiz:
		return
	var kam := Camera3D.new()
	ch.add_child(kam)
	kam.fov = 62.0
	kam.far = 2000.0
	kam.global_position = nereden
	kam.look_at(nereye, Vector3.UP if absf(nereden.x - nereye.x) > 1.0 else Vector3(0, 0, -1))
	kam.current = true
	ch.hud.visible = false
	await _sn(0.3)
	await _kare(ad)
	ch.hud.visible = true
	pl.camera.current = true
	kam.queue_free()


## Konuşmayı geçen tuş olayla basılır: _process içinde action_press, bekleyen arayüze o karede "yeni basıldı" görünmüyordu
func _gec_tusu(basili: bool) -> void:
	var e := InputEventAction.new()
	e.action = "advance"
	e.pressed = basili
	Input.parse_input_event(e)
