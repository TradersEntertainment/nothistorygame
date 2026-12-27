extends RefCounted
## 9: küp geri verme (4a'da Hüseyin'de kaldı) + kaftan
func k(o, ch, pl):
	GameState.bag = ["phone", "tape", "chickpeas", "book", "cube"]
	GameState.chapter_outcomes[6] = "6a.1"
	GameState.chapter_outcomes[8] = "8.4"
	print("DO VERILDI ", GameState.give("cube", "guards", "cube_huseyin_4a"))
	await o.ac("9")
	ch = o.ch
	pl = o.pl
	await o.kadar(func(): return ch.phase == "free" and not pl.frozen, 90.0)
	await o.kadar(func(): return ch._yol_bitti, 60.0)
	o.gec = false
	pl.global_position = Vector3(1.0, ch._ground_y(-36.0) + 0.05, -36.0)
	await o.don(Vector3(0, ch._ground_y(-49.0) + 1.6, -49.4), 0.3)
	await o.kare("kapi_cok_uzak")
	await o.git(Vector3(0.6, 0, -43.5), 8.0, false, 0.3)
	await o.don(Vector3(0, ch._ground_y(-49.0) + 1.4, -49.4), 0.3)
	await o.kare("kapi_uzak")
	await o.git(Vector3(0.3, 0, -46.1), 6.0, false, 0.3)
	await o.don(Vector3(0, ch._ground_y(-49.0) + 1.4, -49.4), 0.3)
	await o.bas("interact")
	await o.kadar(func(): return ch._busy, 5.0)
	await o.kadar(func(): return ch.hud._sub_text.text.contains(o.tr("D9_G_2").substr(0, 5)), 30.0)
	await o.seri("kaftan", 3, 0.8)
	o.gec = true
	await o.kadar(func(): return ch.hud._sub_text.text.contains(o.tr("D9_HU_CUBE_BACK").substr(0, 10)), 40.0)
	o.gec = false
	await o.seri("kup", 14, 0.9)
	o.gec = true
	await o.kadar(func(): return ch.hud._choice_box.visible, 60.0)
	await o.bas("choice_1")
	await o.kadar(func(): return ch._outcome != "", 60.0)
	print("DO SONUC ", ch._outcome)
