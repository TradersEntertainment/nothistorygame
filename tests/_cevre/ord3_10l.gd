extends RefCounted
## ORDUGAH3: 10l'nin bütün anları tek açılışta (ord_oyna.gd ile): kazma, kazı, destek, susma, buluşma, sofra; sonra çöküş yolu.
var o
var ch
var pl

func _yuze() -> void:
	await o.git(Vector3(0.0, 0, ch._face.global_position.z + 1.6), 12.0, true, 0.35)
	await o.bak(ch._face.global_position + Vector3(0, 1.3, 0))

func kaz(ad := "") -> void:
	var p: int = ch._progress
	await o.kadar(func(): return not ch._busy or ch._outcome != "", 12.0)
	if ch._outcome != "" or ch.phase != "free":
		return
	await _yuze()
	var t := 0.0
	var k := 0
	Input.action_press("interact")
	while ch._progress == p and t < 14.0 and ch.phase == "free":
		if ch._sus > 0.0:
			if ad != "":
				await o.kare(ad + "_sus")
			Input.action_release("interact")
			await o.kadar(func(): return ch._sus <= 0.0, 9.0)
			await o.bekle(0.2)
			if ad != "":
				await o.kare(ad + "_duydu")
			Input.action_press("interact")
		if ad != "" and t > k * 0.4:
			k += 1
			await o.kare("%s%d" % [ad, k])
		await pl.get_tree().process_frame
		t += pl.get_process_delta_time()
	Input.action_release("interact")
	await o.bekle(0.3)

func destek(ad := "") -> void:
	await o.kadar(func(): return not ch._busy, 10.0)
	var k: Vector3 = ch._kutukler.global_position
	await o.git(k + Vector3(0.95, 0, 0.1), 10.0, true, 0.35)
	await o.bak(k + Vector3(0, 1.0, 0))
	await o.bekle(0.15)
	if ad != "":
		await o.kare(ad + "_istem")
	await o.bas("interact")
	if ad != "":
		await o.seri(ad, 7, 0.4)
	await o.kadar(func(): return not ch._busy, 12.0)

func k(oo, c, p) -> void:
	o = oo
	ch = c
	pl = p
	o.gec = false
	await o.kadar(func(): return ch.phase == "ver", 40.0)
	await o.kare("bas")
	await o.kadar(func(): return ch.phase == "kazma", 20.0)
	await o.git(ch.dragan.global_position + Vector3(-0.2, 0, 1.2), 5.0, false, 0.5)
	await o.bak(ch.dragan.global_position + Vector3(0, 1.3, 0))
	await o.kare("kazma")
	await o.bas("interact")
	await o.bekle(0.5)
	await o.kare("kazma_elde")
	await o.kadar(func(): return ch.phase == "free", 30.0)
	await o.kare("talimat")
	await _yuze()
	await o.kadar(func(): return not ch._acilis, 15.0)
	await kaz("kazi1_")
	await o.bekle(1.6)
	await o.bak(Vector3(0.1, 0.7, pl.global_position.z + 2.6))
	await o.kare("arka1")
	await kaz()
	await o.kare("ikinci")
	await o.bekle(3.0)
	await o.kare("uyari")
	await destek("destek")
	await o.bekle(2.0)
	await kaz()
	await o.bak(Vector3(0.1, 0.6, pl.global_position.z + 2.6))
	await o.seri("dragan_kurer", 4, 1.8)
	await o.kadar(func(): return ch._dinle_ac, 15.0)
	await o.bak(ch._face.global_position + Vector3(1.0, 1.1, 1.5))
	await o.kare("dinle_hedef")
	await kaz("kazi4_")
	await destek()
	await kaz()
	await o.kare("mum_az")
	await kaz("son_")
	await o.seri("gedik", 4, 0.5)
	o.gec = true
	await o.sec(0)
	o.gec = false
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "").begins_with("D10L_D_TRUCE"), 40.0)
	await o.seri("sulh", 3, 1.3)
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10L_G_TRUCE", 30.0)
	await o.bak(ch.SOFRA + Vector3(0, 0.4, 0))
	await o.seri("sofra", 10, 0.7)
	await o.kadar(func(): return ch.phase == "sofra", 25.0)
	await o.git(ch.SOFRA + Vector3(0, 0, 1.3), 6.0, false, 0.35)
	await o.bak(ch.SOFRA + Vector3(-0.2, 0.1, 0.1))
	await o.kare("ekmek_istem")
	await o.bas("interact")
	await o.seri("yemek", 6, 1.1)
	# çöküş yolu
	await o.yeni("10l", {9: "9.7"})
	ch = o.ch
	pl = o.pl
	o.gec = true
	await o.kadar(func(): return ch.phase == "kazma", 40.0)
	await o.git(ch.dragan.global_position + Vector3(-0.2, 0, 1.2), 5.0, false, 0.5)
	await o.bak(ch.dragan.global_position + Vector3(0, 1.3, 0))
	await o.bas("interact")
	await o.kadar(func(): return ch.phase == "free", 30.0)
	await kaz()
	await kaz()
	o.gec = false
	await kaz()
	await o.seri("cokus", 5, 0.8)
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10L_N_DIG_1", 30.0)
	await o.seri("nihat", 3, 1.5)
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10L_N_DIG_2", 30.0)
	await o.seri("kazar", 4, 1.1)
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10L_N_DECLARED", 30.0)
	await o.seri("ceker", 9, 0.6)
