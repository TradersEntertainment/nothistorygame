extends RefCounted
func denge(o, ch, pl) -> void:
	Input.action_press("move_forward")
	while ch.phase == "balance":
		if ch._tilt > 0.12:
			Input.action_press("move_left"); Input.action_release("move_right")
		elif ch._tilt < -0.12:
			Input.action_press("move_right"); Input.action_release("move_left")
		else:
			Input.action_release("move_left"); Input.action_release("move_right")
		await o.get_tree().process_frame
	Input.action_release("move_left"); Input.action_release("move_right"); Input.action_release("move_forward")
func darbesiz(o, ch) -> void:
	while ch.phase in ["quay", "balance", "walked"]:
		ch.hits = 0
		await o.get_tree().process_frame
func k(o, ch, pl):
	GameState.bag = ["phone", "thermos", "cube", "chickpeas", "cologne"]
	GameState.chapter_outcomes[2] = "2.3"
	await o.ac("4")
	ch = o.ch
	pl = o.pl
	await o.kadar(func(): return ch.phase == "balance", 60.0)
	o.gec = false
	denge(o, ch, pl)
	await o.bekle(4.0)
	await o.kare("zincir0")
	await o.kadar(func(): return ch._zincir_tavuk or ch.phase != "balance", 70.0)
	print("DO tavuk s=", ch._chain_s, " tilt=", ch._tilt)
	await o.bekle(0.7)
	await o.seri("tavuk", 12, 0.12)
	await o.kadar(func(): return ch.phase == "quay" or ch._outcome != "", 60.0)
	print("DO rihtim out=", ch._outcome)
	darbesiz(o, ch)
	await o.kare("rihtim")
	await o.git(Vector3(3.4, 0, -1.9), 6.0, false, 0.4)
	await o.kare("rihtim2")
	await o.git(Vector3(5.6, 0, -2.3), 6.0, false, 0.4)
	await o.kare("rihtim3")
	await o.git(Vector3(8.2, 0, -0.95), 6.0, false, 0.4)
	await o.kare("rihtim4")
	await o.git(Vector3(12.4, 0, -0.95), 6.0, false, 0.4)
	print("DO atis=", ch._throws, " darbe=", ch.hits, " tavuk=", ch._chickens)
	await o.git(Vector3(SeaWalls.GATE_X - 0.8, 0, -1.4), 12.0, false, 0.5)
	await o.kare("kapida")
	await o.bekle(2.0)
	await o.kare("kapida2")
	o.gec = true
	await o.kadar(func(): return ch._tutulma, 60.0)
	o.gec = false
	await o.bekle(1.2)
	await o.kare("ay1")
	await o.bekle(3.0)
	await o.don(ch.walls.niko.global_position + Vector3(0, 1.4, 0), 0.4)
	await o.kare("karanlik")
	o.gec = true
	await o.kadar(func(): return ch.hud._hedef_ham.contains("ışık"), 40.0)
	await o.bas("interact")
	o.gec = false
	await o.bekle(1.6)
	await o.kare("isik")
	o.gec = true
	await o.kadar(func(): return not ch._tutulma, 60.0)
	await o.kadar(func(): return ch.sinerji != null and ch.sinerji.follow == null, 20.0)
	o.gec = false
	await o.kadar(func(): return is_instance_valid(ch._tunek) and is_instance_valid(ch._tunek.hayvan), 12.0)
	print("DO TUNEK kol=", ch._tunek.ustu() if is_instance_valid(ch._tunek) else null, " tavuk=", ch.sinerji.global_position, " ayak=", ch._tunek._alt if is_instance_valid(ch._tunek) else null)
	await o.seri("sinerji", 4, 0.8)
	o.gec = true
	await o.kadar(func(): return ch.hud._choice_box.visible, 40.0)
	await o.bas("choice_4")
	await o.bekle(2.0)
	await o.kadar(func(): return ch.hud._choice_box.visible, 40.0)
	await o.bas("choice_2")
	await o.kadar(func(): return ch._iceri, 40.0)
	o.gec = false
	await o.bekle(0.6)
	await o.kare("kapi_acik")
	await o.git(Vector3(SeaWalls.GATE_X, 0, -4.6), 8.0, false, 0.4)
	await o.kare("gecit")
	await o.git(Vector3(SeaWalls.GATE_X + 0.2, 0, -8.6), 8.0, false, 0.4)
	await o.kare("sokak1")
	await o.git(Vector3(SeaWalls.GATE_X + 0.3, 0, -13.0), 8.0, false, 0.4)
	await o.kare("sokak2")
	# bilerek geri: kapı kapanırken rıhtıma döner
	await o.git(Vector3(SeaWalls.GATE_X + 0.6, 0, -8.0), 8.0, true, 0.5)
	await o.git(Vector3(SeaWalls.GATE_X + 0.6, 0, -1.5), 8.0, true, 0.5)
	await o.don(Vector3(SeaWalls.GATE_X, 1.8, -4.0), 0.3)
	print("DO GERI kapandi=", ch._kapi_kapandi, " yer=", pl.global_position)
	await o.kare("geri_rihtim")
	await o.bekle(6.0)
	await o.kare("geri_rihtim2")
	print("DO GERI2 kapandi=", ch._kapi_kapandi, " zincir=", ch.hud.chain_busy())
	await o.git(Vector3(SeaWalls.GATE_X + 0.6, 0, -8.0), 8.0, false, 0.4)
	await o.git(Vector3(SeaWalls.GATE_X + 0.3, 0, -13.0), 8.0, false, 0.4)
	print("DO GIRDI yer=", pl.global_position)
	await o.don(Vector3(SeaWalls.GATE_X, 1.8, -3.0), 0.5)
	await o.bekle(1.5)
	await o.kare("surgu")
	await o.git(Vector3(SeaWalls.GATE_X, 0, -20.6), 12.0, false, 0.5)
	await o.bekle(1.0)
	await o.kare("sehir")
	await o.don(Vector3(-60, 26, -190), 0.6)
	await o.kare("sehir2")
	await o.dis("ust", Vector3(17, 14, 4), Vector3(17, 1, -16), 70.0)
	await o.dis("donanma", Vector3(12, 3.0, -0.6), Vector3(110, 4, 135), 50.0)
	await o.dis("sokak_dis", Vector3(17.5, 3.0, -24.5), Vector3(17, 1.6, -7), 70.0)
	o.gec = true
	await o.kadar(func(): return ch.phase == "vista", 90.0)
	print("DO SONUC ", ch._outcome)
