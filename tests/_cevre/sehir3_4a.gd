extends RefCounted
func yuz(o, ch, pl, sec: int, ad: String) -> void:
	pl.global_position = Vector3(0.3, 0.05, Camp.GATE_Z - 4.0)
	pl.face(Vector3(0, 1.4, Camp.GATE_Z))
	await o.kadar(func(): return ch._busy, 12.0)
	o.gec = true
	await o.kadar(func(): return ch.hud._choice_box.visible, 40.0)
	o.gec = false
	await o.kare(ad + "_menu")
	await o.bas("choice_%d" % sec)
	await o.bekle(0.6)
	await o.seri(ad, 16 if ad == "leblebi" else 8, 0.42 if ad == "leblebi" else 0.85)
	o.gec = true
	await o.kadar(func(): return not ch._busy or ch._outcome != "", 60.0)
	o.gec = false
func k(o, ch, pl):
	GameState.bag = ["phone", "thermos", "cube", "chickpeas", "cologne"]
	GameState.chapter_outcomes[2] = "2.4"
	await o.ac("4")
	ch = o.ch
	pl = o.pl
	await o.kadar(func(): return ch.phase == "sneak" and not pl.frozen, 90.0)
	o.gec = false
	await o.git(Vector3(1.5, 0, Camp.GATE_Z - 11.5), 8.0, false, 0.5)
	await o.don(Vector3(0, 1.4, Camp.GATE_Z), 0.3)
	o.gec = true
	await o.kadar(func(): return ch._sessiz, 40.0)
	o.gec = false
	await o.bekle(1.0)
	await o.kare("sessiz_tartisma")
	await o.bekle(1.5)
	await o.kare("sessiz_tartisma2")
	await o.kadar(func(): return not ch._sessiz and ch._arguing, 20.0)
	await o.bekle(0.8)
	await o.kare("sesli_tartisma")
	await yuz(o, ch, pl, 4, "leblebi")
	await yuz(o, ch, pl, 5, "kolonya")
	if "kup" in OS.get_cmdline_user_args():
		return
	# blöf iki kez: bulaşık
	for i in 2:
		pl.global_position = Vector3(0.3, 0.05, Camp.GATE_Z - 4.0)
		pl.face(Vector3(0, 1.4, Camp.GATE_Z))
		await o.kadar(func(): return ch._busy, 12.0)
		o.gec = true
		await o.kadar(func(): return ch.hud._choice_box.visible, 40.0)
		await o.bas("choice_6")
		await o.kadar(func(): return not ch._busy or ch._outcome != "", 60.0)
	await o.kadar(func(): return ch._sahanlar.size() == 3 and ch.player.has_meta("bakis_tut"), 60.0)
	o.gec = false
	await o.bekle(0.9)
	await o.kare("bulasik0")
	for i in 40:
		var a: String = ["move_left", "move_right"][i % 2]
		Input.action_press(a)
		await o.bekle(0.4)
		Input.action_release(a)
		if i in [1, 2, 7, 12, 17]:
			await o.kare("bulasik%d" % i)
		if not pl.has_meta("bakis_tut"):
			break
	await o.kare("bulasik_son")
	print("DO SONUC ", ch._outcome)
