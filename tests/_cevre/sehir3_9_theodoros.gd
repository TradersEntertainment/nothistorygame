extends RefCounted
func k(o, ch, pl):
	GameState.bag = ["phone", "tape", "chickpeas", "cube", "book"]
	GameState.chapter_outcomes[6] = "6b.1"
	GameState.chapter_outcomes[8] = "8.2"
	GameState.telsiz_bag = 3
	GameState.flags["ch8y_done"] = true
	GameState.flags["ch8y_delik"] = 2
	await o.ac("9")
	ch = o.ch
	pl = o.pl
	await o.kadar(func(): return ch.phase == "free" and not pl.frozen, 90.0)
	o.gec = false
	await o.bekle(0.5)
	await o.kare("acilis")
	await o.git(Vector3(1.6, 0, 21.2), 8.0, false, 0.4)
	await o.don(ch.get_node("Havlu").global_position if ch.has_node("Havlu") else Vector3(2.1, 1.0, 19.6), 0.4)
	await o.kare("havlu")
	o.gec = true
	await o.kadar(func(): return ch._yol_bitti, 60.0)
	o.gec = false
	await o.kadar(func(): return ch._radyo_bitti and ch.hud.is_talking(), 20.0)
	await o.git(Vector3(0.4, 0, 14.0), 8.0, false, 0.4)
	await o.kare("telsiz")
	await o.kadar(func(): return ch.hud._choice_box.visible, 40.0)
	await o.kare("telsiz_secim")
	await o.bas("choice_1")
	await o.bekle(2.5)
	await o.kare("telsiz_cevap")
	o.gec = true
	await o.kadar(func(): return ch.phase == "free" and not ch._busy and not pl.frozen, 90.0)
	o.gec = false
	await o.git(Vector3(0.4, 0, 8.0), 10.0, false, 0.5)
	await o.kadar(func(): return ch.theodoros.visible, 20.0)
	print("DO THEO ", ch.theodoros.global_position, " oyuncu ", pl.global_position)
	await o.don(ch.theodoros.global_position + Vector3(0, 1.3, 0), 0.4)
	await o.seri("theo", 5, 0.7)
	await o.bekle(1.0)
	await o.don(ch.theodoros.global_position + Vector3(0, 1.3, 0), 0.3)
	await o.kare("theo_geldi")
	await o.bas("interact")
	await o.kadar(func(): return ch._busy, 5.0)
	o.gec = true
	await o.kadar(func(): return ch.hud._sub_text.text.contains(o.tr("D9_THEO_3").substr(0, 14)), 20.0)
	o.gec = false
	await o.seri("imza", 6, 0.6)
	o.gec = true
	await o.kadar(func(): return ch.hud._choice_box.visible, 60.0)
	await o.bas("choice_2")
	await o.kadar(func(): return not ch._busy, 40.0)
	o.gec = false
	await o.kare("hedef")
	pl.global_position = Vector3(1.2, ch._ground_y(-46.0) + 0.05, -46.0)
	pl.face(Vector3(0.8, ch._ground_y(-52.0) + 1.4, -52.5))
	await o.bekle(0.6)
	await o.kare("kapi")
	await o.git(Vector3(0.4, 0, -49.8), 6.0, false, 0.4)
	await o.don(Vector3(0, ch._ground_y(-52.0) + 1.4, -52.9), 0.3)
	await o.bas("interact")
	await o.kadar(func(): return ch._busy, 5.0)
	o.gec = true
	await o.kadar(func(): return ch.huseyin.look_target == ch._kaftan, 20.0)
	o.gec = false
	await o.bekle(0.7)
	await o.kare("kaftan")
	await o.bekle(0.8)
	await o.kare("kaftan2")
	o.gec = true
	await o.kadar(func(): return ch.hud._choice_box.visible, 60.0)
	o.gec = false
	await o.kare("kapi_secim")
	await o.bas("choice_1")
	o.gec = true
	await o.kadar(func(): return ch._outcome != "", 60.0)
	print("DO SONUC ", ch._outcome)
