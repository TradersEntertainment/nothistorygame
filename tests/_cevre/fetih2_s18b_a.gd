extends RefCounted
var o
var ch
var pl
var gc

func hedef() -> String:
	return str(ch.hud.get("_hedef_ham"))

func yuru(p: Vector3, yakin := 0.9) -> void:
	await o.git(p, 14.0, false, yakin)

func karsiya(x: float) -> void:      # top gerideyken içinden geçilmez: namlunun önünden dolanılır
	if (pl.global_position.x < 0.0) != (x < 0.0):
		await yuru(Vector3(-1.5 if pl.global_position.x < 0.0 else 1.6, 9.6, 60.3), 0.45)
		await yuru(Vector3(-1.5 if x < 0.0 else 1.6, 9.6, 60.3), 0.45)

func agza() -> void:      # namlunun yan önü
	await karsiya(-1.5)
	await yuru(Vector3(-1.5, 9.6, 61.3), 0.5)
	await o.bak(gc.muzzle.global_position, 0.3)

func al(ad: String) -> void:
	var p: Vector3 = gc.supplies[ad]
	await karsiya(p.x)
	await yuru(p, 1.3)
	await o.bak(p + Vector3(0, 0.4, 0), 0.25)
	await o.kadar(func(): return ch.hud.prompt_text() != "", 6.0)
	await o.kare("al_" + ad)
	await e()
	await o.bekle(0.3)

func nisanla(kare_al: bool) -> void:
	await yuru(gc.aim_spot, 1.0)
	await e()
	for i in 4:
		if kare_al:
			await o.kare("sur%d" % i)
		await o.bekle(0.35)
	await o.bekle(0.4)
	var y1: float = gc.yaw
	var e1: float = gc.elev
	await o.kare("nisan_ilk")
	gc._solve_aim()
	var y2: float = gc.yaw
	var e2: float = gc.elev
	gc.yaw = y1
	gc.elev = e1
	var u := 0.0
	while u < 9.0 and (absf(gc.yaw - y2) > 0.7 or absf(gc.elev - e2) > 0.5):
		for a in ["move_left", "move_right", "move_forward", "move_back"]:
			Input.action_release(a)
		if absf(gc.yaw - y2) > 0.6:
			Input.action_press("move_left" if y2 > gc.yaw else "move_right")
		if absf(gc.elev - e2) > 0.4:
			Input.action_press("move_forward" if e2 > gc.elev else "move_back")
		await o.ch.get_tree().process_frame
		u += o.get_process_delta_time()
	for a in ["move_left", "move_right", "move_forward", "move_back"]:
		Input.action_release(a)
	await o.kare("nisan_son")

func tokmakla() -> void:
	await al("rammer")
	await agza()
	await o.kare("tokmak")
	var u := 0.0
	while gc.state == "ram" and u < 14.0:
		if gc.ram_phase > 0.45 and gc.ram_phase < 0.55:
			await e()
			await o.bekle(0.3)
		await o.ch.get_tree().process_frame
		u += o.get_process_delta_time()

func e(ad := "interact") -> void:      # gerçek tuş gibi: karenin başında işlenir
	var ev := InputEventAction.new()
	ev.action = ad
	ev.pressed = true
	Input.parse_input_event(ev)
	for i in 4:
		await o.get_tree().process_frame
	ev = InputEventAction.new()
	ev.action = ad
	ev.pressed = false
	Input.parse_input_event(ev)
	await o.get_tree().process_frame

func k(oo, c, p):
	o = oo
	ch = c
	pl = p
	gc = ch.gun_crew
	o.gec = false
	if DisplayServer.get_name() == "headless":
		Engine.time_scale = 2.0
	o.ek = func() -> String: return "st=%s yaw=%.1f isabet=%d catlak=%d yaris=%.0f" % [gc.state, gc.yaw, ch.hits, ch.cracks, ch._yaris]
	await o.evre("acilis", 40.0)
	await o.bekle(0.6)
	await o.kare("bas")
	await o.git(func(): return ch.gunner.global_position, 25.0, false, 3.6)
	await o.kare("ustada")
	await yuru(Vector3(-1.6, 9.6, 61.0), 0.5)
	await o.bak(ch.bridge_gun.global_position + Vector3(0, 1.0, 0), 0.6)
	await o.kare("mazgal")
	await o.kadar(func(): return ch._uzatti, 25.0)
	await o.bak(ch.gunner.global_position + Vector3(0, 1.4, 0), 0.5)
	await o.bekle(0.6)
	await o.kare("uzatti")
	await yuru(ch.gunner.global_position, 1.9)
	await o.bak(ch.gunner.global_position + Vector3(0, 1.3, 0), 0.3)
	await o.kare("tokmak_istem")
	await e()
	await o.bekle(0.5)
	await o.kare("tokmak_elde")
	await yuru(gc.supplies["rammer"], 1.2)
	await o.kare("sehpa")
	await e()
	await o.bekle(0.3)
	if hedef() == ch.tr("UI_OBJ18B_BAK"):
		await yuru(Vector3(-1.6, 9.6, 61.0), 0.5)
		await o.bak(ch.bridge_gun.global_position + Vector3(0, 1.0, 0), 0.5)
	for shot in 3:
		if not await o.kadar(func(): return hedef() == ch.tr("UI_OBJ18B_BARUT"), 45.0):
			await o.kare("takildi")
			return
		await yuru(gc.supplies["powder"], 1.6)
		await o.bak(gc.supplies["powder"] + Vector3(-0.3, 0.4, 0.2), 0.3)
		await o.kare("fici")
		await e()
		await o.kadar(func(): return ch.hud.is_choosing(), 5.0)
		await o.bekle(0.3)
		await o.kare("secim")
		await e("choice_1" if shot == 2 else "choice_2")      # madde 16: çatlak varken az barut
		await o.kadar(func(): return ch.phase == "drill", 10.0)
		await o.bekle(0.4)
		if shot == 0:
			await o.kare("torba_elde")
			await agza()
			o.gec = true
			o.gec_sn = 1.0
			await o.kadar(func(): return not ch.hud.chain_busy() and not ch.hud.is_talking(), 8.0)
			o.gec = false
			await o.kare("agza")
			await o.bak(Vector3(-3.0, 10.0, 62.0), 0.4)
			await o.kare("kese_elde")
			await o.bak(gc.muzzle.global_position, 0.3)
			await e()
			await o.bekle(0.4)
			await al("wad")
			await agza()
			await o.kare("tapa")
			await e()
			await o.bekle(0.4)
		else:
			await o.bak(ch.gunner.global_position + Vector3(0, 1.1, 0), 0.3)
			for i in 3:
				await o.kare("usta_barut%d" % i)
				await o.bekle(0.7)
		await al("ball")
		await agza()
		await o.kare("gulle")
		await e()
		await o.bekle(0.4)
		await tokmakla()
		await o.bekle(0.5)
		if shot == 2:
			ch._yaris = 3.5
		await nisanla(shot == 0)
		if shot == 2:
			await o.seri("yaris", 5, 0.4)
			await nisanla2()
		await e()
		await o.bekle(0.35)
		await o.kare("fitil")
		await o.bekle(0.5)
		await o.seri("atis", 14, 0.5)
		if shot < 2:
			if shot == 1:
				await o.kadar(func(): return ch.hud.prompt_text() != "", 12.0)
				await o.kare("cok_istem")
				await e()
			await o.seri("karsi", 11, 0.5)
		else:
			print("FO MADDE16 catlak=%d isabet=%d soz=%s" % [ch.cracks, ch.hits, str(ch._dedi.keys())])
	await o.evre("foto", 40.0)
	await o.kadar(func(): return hedef() == ch.tr("UI_OBJ18B_PHOTO"), 14.0)
	await o.bak(ch.bridge_gun.global_position + Vector3(0, 1.0, 0), 0.6)
	await o.bekle(0.6)
	await o.kare("foto")
	await e()
	await o.seri("son", 4, 1.2)
	await load("C:/oyun/log/ekip/fetih2/zincir.gd").git(o, "31o", "C:/oyun/log/ekip/fetih2/s31o_e.gd")      # aynı açılışta 31o'nun kısa filmi

func nisanla2() -> void:
	gc._solve_aim()
	var y2: float = gc.yaw
	var e2: float = gc.elev
	gc._apply_aim()
	await o.bekle(0.4)
	await o.kare("nisan_yeniden")
