extends RefCounted
func ruzgar(o, ch) -> void:
	var tut := ""
	while is_instance_valid(ch) and ch.phase in ["out", "field"]:
		var ist := ""
		if not ch.player.frozen:
			ist = "move_right" if ch._yatik < -0.2 else ("move_left" if ch._yatik > 0.2 else "")
		if ist != tut:
			if tut != "": Input.action_release(tut)
			if ist != "": Input.action_press(ist)
			tut = ist
		await o.get_tree().process_frame
	if tut != "": Input.action_release(tut)
func salla(o, ch) -> void:
	for i in 14:
		var a: String = ["move_left", "move_right"][i % 2]
		Input.action_press(a)
		await o.bekle(0.42)
		Input.action_release(a)
func k(o, ch, pl):
	GameState.chapter_outcomes[6] = "6b.1"
	GameState.chapter_outcomes[8] = "8.1"
	GameState.bag = ["phone", "thermos", "chickpeas"]
	await o.ac("8y")
	ch = o.ch
	pl = o.pl
	o.gec = true
	await o.kadar(func(): return ch.phase == "peri" and not pl.frozen, 90.0)
	await o.kare("peri")
	for i in 14:
		if ch.phase != "peri":
			break
		var nk: Vector3 = ch.niko.global_position
		await o.git(nk if nk.distance_to(pl.global_position) > 3.5 else Vector3(0, 0, 9.5), 3.0, false, 1.2)
	if ch.phase == "peri":
		print("DO ISINLA peri")
		pl.global_position = Vector3(0, ch._gy(0.0, 7.0) + 0.05, 7.0)
		await o.git(Vector3(0, 0, 10.5), 5.0, false, 0.4)
	await o.kadar(func(): return ch.phase == "gate", 10.0)
	o.gec = false
	await o.bekle(0.8)
	await o.kare("kapi")
	o.gec = true
	await o.kadar(func(): return ch._leaf_l.rotation.y != 0.0 and pl.free_look, 40.0)
	o.gec = false
	await o.bekle(2.5)
	await o.kare("kapi_acilir")
	await o.bekle(1.5)
	await o.kare("kapi_acilir2")
	o.gec = true
	await o.kadar(func(): return ch.phase == "out" and not pl.frozen, 90.0)
	o.gec = false
	ruzgar(o, ch)
	await o.kare("disari")
	await o.git(Vector3(0, 0, ch.GATE_Z + 3.8), 10.0, false, 0.3)
	# bilerek geri: kapı kapanırken içeri döner
	await o.git(Vector3(0, 0, ch.GATE_Z - 1.2), 8.0, false, 0.3)
	print("DO GERI kapandi=", ch._kapi_kapandi, " z=", pl.global_position.z - ch.GATE_Z)
	await o.don(Vector3(0, 1.6, 40.0), 0.3)
	await o.kare("geri_iceride")
	await o.bekle(5.0)
	await o.kare("geri_iceride2")
	print("DO GERI2 kapandi=", ch._kapi_kapandi)
	await o.git(Vector3(0, 0, ch.GATE_Z + 4.6), 10.0, false, 0.4)
	await o.don(Vector3(0, 1.6, 12.0), 0.4)
	await o.bekle(3.0)
	await o.kare("kapi_kapandi")
	pl.face(pl.global_position + Vector3(0, 1.4, 8.0))
	await o.git(Vector3(0, 0, 30.0), 20.0, false, 0.5)
	await o.kare("kopru")
	await o.kadar(func(): return not ch._busy, 60.0)
	o.gec = true
	await o.git(Vector3(0, 0, 40.0), 14.0, false, 0.5)
	o.gec = false
	await o.kare("ova")
	print("DO YATIK ", ch._yatik)
	await o.git(Vector3(-5.0, 0, 47.0), 14.0, false, 0.5)
	await o.kare("ruzgar")
	await o.git(Vector3(-11.0, 0, 53.0), 14.0, false, 0.5)
	await o.git(Vector3(-10.0, 0, 58.0), 14.0, false, 0.5)
	await o.kare("ova2")
	await o.kadar(func(): return ch._warn_cd <= 0.0, 10.0)
	Input.action_press("move_forward"); Input.action_press("sprint")
	await o.bekle(1.3)
	Input.action_release("sprint"); Input.action_release("move_forward")
	print("DO UYARI ", ch._warnings)
	await o.seri("ok", 5, 0.3)
	o.gec = true
	await o.git(Vector3(0.0, 0, 65.0), 20.0, false, 0.6)
	await o.git(Vector3(11.0, 0, 71.0), 20.0, false, 0.6)
	await o.git(Vector3(10.0, 0, 76.0), 20.0, false, 0.6)
	o.gec = false
	await o.kare("ova3")
	o.gec = true
	await o.git(Vector3(0.0, 0, 83.0), 20.0, false, 0.6)
	await o.git(Vector3(-11.0, 0, 88.5), 20.0, false, 0.6)
	o.gec = false
	Input.action_press("move_forward")
	await o.kadar(func(): return ch._busy or pl.global_position.z > 93.0, 15.0)
	Input.action_release("move_forward")
	await o.bekle(1.0)
	await o.kare("dur")
	await o.kadar(func(): return ch.hud._istem_ham != "", 25.0)
	salla(o, ch)
	await o.bekle(0.6)
	await o.kare("salla1")
	await o.bekle(0.5)
	await o.kare("salla2")
	await o.kadar(func(): return not ch._busy and not pl.frozen, 40.0)
	await o.kare("gel")
	await o.git(Vector3(0.0, 0, 99.0), 20.0, false, 0.5)
	await o.kare("siper_uzak")
	await o.git(Vector3(0.0, 0, 104.0), 12.0, false, 0.5)
	await o.kare("siper_gecit")
	Input.action_press("move_forward")
	await o.kadar(func(): return ch.phase == "trench", 20.0)
	await o.bekle(1.0)
	Input.action_release("move_forward")
	await o.kare("siper_onu")
	o.gec = true
	await o.kadar(func(): return ch.hud._choice_box.visible, 80.0)
	o.gec = false
	await o.kare("soru")
	await o.bas("choice_1")
	await o.bekle(1.6)
	await o.kare("muhur")
	o.gec = true
	await o.kadar(func(): return ch.phase == "lines" and not pl.frozen, 60.0)
	o.gec = false
	await o.kare("hatlar")
	await o.git(Vector3(0, 0, 118.0), 12.0, false, 0.5)
	await o.kare("yol1")
	Input.action_press("move_forward")
	await o.kadar(func(): return ch.hud._sub_text.text.contains(o.tr("D8Y_HASAN_MARKET").substr(0, 8)) or pl.frozen, 14.0)
	print("DO PAZAR SOZU z=", pl.global_position.z, " donuk=", pl.frozen, " hasan=", ch.hasan.global_position)
	Input.action_release("move_forward")
	await o.kare("pazar_soz")
	await o.git(Vector3(0, 0, 138.5), 20.0, false, 0.5)
	await o.bekle(1.0)
	await o.kare("final0")
	await o.seri("final", 6, 1.4)
	o.gec = true
	await o.kadar(func(): return ch._outcome != "", 60.0)
	print("DO SONUC ", ch._outcome)
