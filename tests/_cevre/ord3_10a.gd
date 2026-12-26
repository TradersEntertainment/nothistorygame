extends RefCounted
## ORDUGAH3: 10a'nın bütün anları tek açılışta (ord_oyna.gd ile): giriş, dizme, tavuk, Nihat, belge, otağ, imza, toplantı; sonra red.
var o
var pl

func dizmece(ch, kareli: bool) -> void:
	var hud: Node = ch.hud
	var n := 0
	while ch.phase == "free" and n < 24:
		n += 1
		await o.kadar(func(): return not ch._busy or ch.phase != "free", 15.0)
		if ch.phase != "free":
			break
		if ch._raf_devrik():      # devrilen raf: önüne gelip E, üç asılışta kalkar
			await o.git(Vector3(0.2, 0, -5.5), 12.0, false, 0.4)
			await o.bak(Vector3(0, 0.6, -7.2))
			if kareli:
				await o.kare("raf_istem")
			await o.bas("interact")
			await o.bekle(0.3)
			if kareli:
				await o.kadar(func(): return ch._raf.rotation.x < 1.55, 8.0)
				await o.seri("kaldir", 9, 0.42)
			await o.kadar(func(): return not ch._raf_devrik(), 12.0)
			if kareli:
				await o.bekle(0.5)
				await o.kare("raf_kalkti")
				await o.bekle(2.2)
				await o.kare("katip_toplar")
			continue
		if ch._el.is_empty() and not ch._yerde.is_empty():
			var y: Dictionary = ch._yerde[0]
			await o.kadar(func(): return y.has("alan"), 5.0)
			await o.git((y["yer"] as Vector3) + Vector3(0, 0, 1.1), 14.0, true, 0.4)
			await o.bak((y["yer"] as Vector3) + Vector3(0, 0.15, 0))
			if kareli:
				await o.kare("yerde")
			await o.bas("interact")
			await o.bekle(0.4)
			continue
		if ch._el.is_empty() or (ch._el.size() < 2 and ch._alinan < 6 and ch._alinan % 2 == 1):
			if pl.global_position.distance_to(Vector3(0, 0, -0.3)) > 1.2:
				await o.git(Vector3(0.0, 0, -0.35), 14.0, true, 0.4)
			await o.bak(Vector3(-0.4, 1.0, -2.0))
			await o.bas("interact")
			await o.bekle(0.5)
			if kareli and ch._el.size() == 2:
				await o.kare("iki_dosya")
			continue
		var renk: String = ch.DOCS[ch._el.back()]
		if kareli and n == 3:      # bir kez bile bile yanlış raf
			renk = "red" if renk != "red" else "blue"
		var p: Vector3 = ch.SHELVES[renk]
		if renk == "blue":      # masayı dolaş
			await o.git(Vector3(2.2, 0, -2.4), 10.0, true, 0.6)
		await o.git(p + Vector3(0, 0, 2.3), 16.0, true, 0.4)
		await o.bak(p + Vector3(0, 1.9, 0))
		await o.bekle(0.2)
		if kareli:
			await o.kare("raf_" + renk)
		await o.bas("interact")
		await o.bekle(0.7)
		if kareli and n == 3:
			await o.kare("yanlis0")
			await o.bekle(0.5)
			await o.kare("yanlis1")
		if ch._tavuk_devirdi and ch._busy and kareli:      # görüşü oyun çevirir
			await o.seri("tavuk", 15, 0.28)
			await o.kadar(func(): return not ch._busy, 8.0)
			await o.kare("tavuk_son")
			if OS.get_environment("ORD3P") == "2":
				o.set_meta("raf_goruldu", true)
		if o.has_meta("raf_goruldu") and not ch._raf_devrik() and not ch._busy and ch._yerde.is_empty():
			o.remove_meta("raf_goruldu")
			return

func otag(ch, kareli: bool) -> void:
	await o.kadar(func(): return ch.hall != null and not pl.frozen, 90.0)
	if kareli:
		await o.kare("otag_gir")
	await o.oyna(func(): return pl.frozen, 25.0, {"ara": 30.0})
	if kareli:
		await o.kare("otag_arz")

func k(oo, ch, p) -> void:
	o = oo
	pl = p
	if OS.get_environment("ORD3P") == "2":      # kısa parça: yalnız devrilen raf
		o.gec = true
		await o.kadar(func(): return ch.phase == "giris", 40.0)
		ch._ip_coz()
		await o.kadar(func(): return ch.phase == "free", 60.0)
		o.n = 100
		await dizmece(ch, true)
		return
	if OS.get_environment("ORD3P") in ["4", "6", "8"]:      # ortak parçalardan sonra: raf, belgeye bakış, imza
		o.gec = true
		await o.kadar(func(): return ch.phase == "giris", 40.0)
		ch._ip_coz()
		await o.kadar(func(): return ch.phase == "free", 60.0)
		o.n = maxi(300, int(OS.get_environment("ORD3N")))
		await dizmece(ch, OS.get_environment("ORD3P") != "8")
		await o.kadar(func(): return ch.phase == "form", 90.0)
		await o.git(Vector3(-6.3, 0, -1.9), 16.0, false, 0.4)
		await o.bak(ch.FORM_AT)
		await o.kadar(func(): return pl.focus_id == "form", 6.0)
		await o.bas("interact")
		await o.kadar(func(): return ch.phase == "form_goruldu" or pl.camera.fov < 50.0, 6.0)
		await o.bekle(0.5)
		await o.kare("yakin")
		await otag(ch, false)
		if OS.get_environment("ORD3P") in ["6", "8"]:      # form iç oğlanının elinde Sultan'a
			o.gec = false
			await o.kadar(func(): return ch._arz_bitti, 60.0)
			await o.seri("arz", 20, 0.45)
			o.gec = true
		await o.kadar(func(): return ch.hud._choice_box.visible, 90.0)
		o.gec = false
		await o.sec(0)
		await o.kadar(func(): return ch.hud.prompt_text().contains("T."), 20.0)
		await o.kare("kalem_hazir")
		Input.action_press("interact")
		await o.seri("imza", 6, 0.35)
		Input.action_release("interact")
		await o.bekle(0.6)
		await o.kare("imza_son")
		return
	o.gec = false
	await o.kadar(func(): return ch.phase == "giris", 40.0)
	await o.kare("bas")
	await o.bak(Vector3(-6.2, 2.6, -8.0))
	await o.kare("raflar_ortulu")
	await o.git(Vector3(0.0, 0, -0.3), 10.0, false, 0.4)
	await o.bak(Vector3(-0.4, 1.0, -2.0))
	await o.kare("ip")
	await o.bas("interact")
	await o.bekle(0.5)
	await o.kare("ip_cozuldu")
	await o.bak(ch.HEN_AT + Vector3(0, 0.2, 0))
	await o.bekle(0.6)
	await o.kare("tavuga_bak")
	await o.kadar(func(): return ch.phase == "free", 60.0)
	await o.git(Vector3(0.6, 0, 1.6), 8.0, false)
	await o.bak(Vector3(0, 2.6, -9.0))
	await o.seri("renk", 5, 0.8)
	o.gec = true
	await dizmece(ch, true)
	await o.seri("dizildi", 3, 1.5)
	await o.kadar(func(): return ch.nihat.visible, 40.0)
	await o.seri("nihat", 2, 0.6)
	await o.kadar(func(): return ch.phase == "form", 60.0)
	await o.git(Vector3(-6.3, 0, -1.9), 16.0, false, 0.4)
	await o.bak(ch.FORM_AT)
	await o.kare("cerceve")
	await o.kadar(func(): return pl.focus_id == "form", 6.0)
	await o.kare("cerceve_istem")
	await o.bas("interact")
	await o.kadar(func(): return ch.phase == "form_goruldu" or pl.camera.fov < 40.0, 6.0)
	await o.bekle(0.4)
	await o.kare("yakin")
	o.gec = false
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10A_TH_FORM_5", 60.0)
	await o.bekle(1.0)
	await o.kare("theodoros_ben_yazdim")
	await o.kadar(func(): return not ch._form_resmi.visible or ch.hall != null, 30.0)
	await o.kare("indirildi0")
	await o.bekle(0.7)
	await o.kare("indirildi1")
	o.gec = true
	await otag(ch, true)
	await o.kadar(func(): return ch.hud._choice_box.visible, 90.0)
	await o.kare("imza_sec")
	o.gec = false
	await o.sec(0)
	await o.kadar(func(): return ch.hud.prompt_text().contains("T."), 20.0)
	await o.kare("kalem_hazir")
	Input.action_press("interact")
	await o.seri("imza", 5, 0.45)
	Input.action_release("interact")
	await o.bekle(0.6)
	await o.kare("imza_son")
	o.gec = true
	await o.kadar(func(): return ch.phase == "toplanti", 60.0)
	o.gec = false
	await o.seri("toplanti", 3, 1.6)
	await o.kadar(func(): return ch.phase == "as", 30.0)
	await o.kare("rulo_elde")
	await o.git(Vector3(-6.9, 0, -1.8), 16.0, false, 0.5)
	await o.bak(ch.FORM_AT)
	await o.kare("as_istem")
	await o.bas("interact")
	await o.seri("asilir", 6, 0.35)
	o.gec = true
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10A_N_MEET_5", 60.0)
	o.gec = false
	await o.bak(Vector3(0.6, 1.4, -3.0))
	await o.kare("tutanak")
	await o.kadar(func(): return ch._outcome != "", 20.0)
	# red
	await o.yeni("10a", {9: "9.5", 6: "6b.1", 4: "4b.1"})
	ch = o.ch
	pl = o.pl
	o.gec = true
	await o.kadar(func(): return ch.phase == "giris", 40.0)
	ch._ip_coz()
	await o.kadar(func(): return ch.phase == "free", 60.0)
	await dizmece(ch, false)
	await o.kadar(func(): return ch.phase == "form", 90.0)
	await o.git(Vector3(-6.3, 0, -1.9), 16.0, false, 0.4)
	await o.bak(ch.FORM_AT)
	await o.kadar(func(): return pl.focus_id == "form", 6.0)
	await o.bas("interact")
	await otag(ch, false)
	await o.kadar(func(): return ch.hud._choice_box.visible, 90.0)
	await o.sec(1)
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10A_N_REFUSE", 30.0)
	o.gec = false
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10A_F_REFUSE_CAMP", 30.0)
	await o.kare("katlandi")
	await o.seri("muhafiz", 9, 1.0)
