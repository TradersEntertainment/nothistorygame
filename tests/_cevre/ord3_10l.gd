extends RefCounted
## ORDUGAH3: 10l'nin bütün anları tek açılışta (ord_oyna.gd ile): kazma, kazı, destek, susma, buluşma, sofra; sonra çöküş yolu.
var o
var ch
var pl

func _yuze() -> void:
	await o.git(Vector3(0.0, 0, ch._face.global_position.z + 1.6), 12.0, true, 0.35)
	await o.bak(ch._face.global_position + Vector3(0, 1.3, 0))

## Ritimle kazar: ibre yeşildeyken E. ad verilirse vuruş öncesi, vuruş anı ve oyuk kareleri alınır
func kaz(ad := "", sasir := 0) -> void:
	var p: int = ch._progress
	await o.kadar(func(): return not ch._busy or ch._outcome != "", 12.0)
	if ch._outcome != "" or ch.phase != "free":
		return
	await _yuze()
	await o.kadar(func(): return pl.focus_id == "face", 3.0)
	if ad != "":
		await o.kare(ad + "_yuz")
	var t := 0.0
	var k := 0
	while ch._progress == p and t < 40.0 and ch.phase == "free" and ch._outcome == "":
		if ch._sus > 0.0:
			if ad != "":
				await o.bekle(0.35)
				await o.kare(ad + "_sus")
			await o.kadar(func(): return ch._sus <= 0.0, 9.0)
			await o.bekle(0.2)
			if ad != "":
				await o.kare(ad + "_duydu")
			await _yuze()
		var f: float = ch._ritim.phase
		if ch._ritim.enabled and not ch._ritim._pressed_this and ((sasir > k and f > 0.4 and f < 0.6) or (sasir <= k and f > 0.76 and f < 0.88)):
			k += 1
			if ad != "" and k == 1:
				await o.kare(ad + "_kalkik")
			await o.bas("interact", 0.05)
			if ad != "" and k <= 2:
				await o.bekle(0.06)
				await o.kare("%s_vur%d" % [ad, k])
				await o.bekle(0.5)
				await o.kare("%s_oyuk%d" % [ad, k])
		await pl.get_tree().process_frame
		t += pl.get_process_delta_time()
	print("DO KAZI %d -> %d vurus=%d sure=%.1f" % [p, ch._progress, k, t])
	if ad != "":
		await o.kare(ad + "_acildi")
	await o.bekle(0.3)

## Dolan küfe kuyuya taşınır, halata asılır
func kufe(ad := "") -> void:
	await o.kadar(func(): return ch._kufe_is == 1, 5.0)
	var y: Vector3 = ch._kufe.global_position
	await o.git(y + Vector3(-0.9, 0, 0.2), 10.0, true, 0.4)
	await o.bak(y + Vector3(0, 0.35, 0))
	if ad != "":
		await o.kare(ad + "_istem")
	await o.bas("interact")
	await o.bekle(0.7)
	if ad != "":
		await o.kare(ad + "_kucak")
	await o.git(Vector3(0.0, 0, -1.6), 14.0, false, 0.4)
	if ad != "":
		await o.kare(ad + "_yol")
	await o.git(Vector3(0.1, 0, 0.75), 8.0, false, 0.4)
	await o.bak(ch.KANCA)
	await o.bekle(0.3)
	if ad != "":
		await o.kare(ad + "_kanca")
	await o.bas("interact")
	if ad != "":
		await o.seri(ad + "_asti", 5, 0.7)
	await o.kadar(func(): return ch._kufe_is == 0, 12.0)

func destek(ad := "") -> void:
	await o.kadar(func(): return not ch._busy, 10.0)
	var k: Vector3 = ch._kutukler.global_position
	for tur in 3:      # kütükler oyuncu bakmazken yeni yerine geçer: varınca yeri yeniden okunur
		await o.git(k + Vector3(0.95, 0, 0.1), 10.0, true, 0.35)
		await o.bak(ch._kutukler.global_position + Vector3(0, 1.0, 0))
		await o.bekle(0.2)
		if ch._kutukler.global_position.distance_to(k) < 0.3 and pl.focus_id == "destek":
			break
		k = ch._kutukler.global_position
	if ad != "":
		await o.kare(ad + "_istem")
	await o.bas("interact")
	if ad != "":
		await o.seri(ad, 10, 0.36)
	await o.kadar(func(): return ch._cak_kalan > 0.0 or not ch._busy, 6.0)
	var u := 0.0
	var v := 0
	while ch._cak_kalan > 0.0 and u < 12.0:
		var f: float = ch._ritim.phase
		if ch._ritim.enabled and not ch._ritim._pressed_this and f > 0.76 and f < 0.88:
			v += 1
			if ad != "":
				await o.kare("%s_kalkik%d" % [ad, v])
			await o.bas("interact", 0.05)
			if ad != "":
				await o.bekle(0.06)
				await o.kare("%s_vur%d" % [ad, v])
		await pl.get_tree().process_frame
		u += pl.get_process_delta_time()
	print("DO CAKTI vurus=%d sure=%.1f" % [v, u])
	await o.kadar(func(): return not ch._busy, 12.0)
	if ad != "":
		await o.kare(ad + "_bitti")

func _sulh() -> void:
	await o.seri("gedik", 4, 0.5)
	o.gec = true
	await o.sec(0)
	o.gec = false
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "").begins_with("D10L_D_TRUCE"), 40.0)
	await o.seri("sulh", 3, 1.3)
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10L_G_TRUCE", 30.0)
	await o.bak(ch.SOFRA + Vector3(0, 0.4, 0))
	await o.seri("sofra", 24, 0.3)
	await o.kadar(func(): return ch.phase == "sofra", 25.0)
	await o.git(ch.SOFRA + Vector3(0, 0, 1.3), 6.0, false, 0.35)
	await o.bak(ch.SOFRA + Vector3(-0.2, 0.1, 0.1))
	await o.kare("ekmek_istem")
	await o.bas("interact")
	await o.seri("yemek", 6, 1.1)

## Tüneli sofraya kadar açar: kazı ve destek bölümün kendi işlevleriyle iner, ritim ve yürüme atlanır
func _kisa_yol() -> void:
	await o.kadar(func(): return ch.phase == "kazma", 40.0)
	await o.git(ch.dragan.global_position + Vector3(-0.2, 0, 1.2), 5.0, false, 0.5)
	await o.bak(ch.dragan.global_position + Vector3(0, 1.3, 0))
	await o.bas("interact")
	await o.kadar(func(): return ch.phase == "free" and not ch._acilis, 40.0)
	while ch._progress < ch.GOAL and ch.phase == "free":
		pl.global_position = Vector3(0, 0.05, ch._face.global_position.z + 1.7)
		if ch._unsupported >= 2:
			ch._add_support(ch._progress - 1)
			ch._add_support(ch._progress)
			ch._unsupported = 0
		if ch._progress + 1 >= ch.GOAL:
			ch._dig()      # son kazı buluşmayı da oynatır: beklenmez
			break
		await ch._dig()
		if ch._kufe_is == 1:
			ch._kufe_is = 0
		await o.bekle(0.4)


## Botun atladığı zorunlu işler, karesiz: kazma → iki kazı → dolan küfe kucağa → halata → kazma yeniden elde → destek → kazı.
## Sonuç günlüğe tek AUTOTEST satırı olarak düşer. Koşmak: ORD3P=9 bassiz.sh res://tests/_cevre/ord3_bul.tscn 10l oyna ord3_10l.gd 3
func _is_dene(cik := true) -> void:
	var kusur: Array[String] = []
	var bak := func(ad: String, tamam: bool) -> void:
		print("IS ", "ok   " if tamam else "KUSUR ", ad)
		if not tamam:
			kusur.append(ad)
	await o.kadar(func(): return ch.phase == "kazma", 40.0)
	await o.git(ch.dragan.global_position + Vector3(-0.2, 0, 1.2), 5.0, false, 0.5)
	await o.bak(ch.dragan.global_position + Vector3(0, 1.3, 0))
	await o.bas("interact")
	await o.kadar(func(): return ch.phase == "free" and not ch._acilis, 40.0)
	bak.call("kazma Dragan'dan alındı", ch.phase == "free" and is_instance_valid(ch._pick) and ch._pick.get_parent() == pl.camera)
	await kaz()
	await kaz()
	bak.call("iki kazı", ch._progress == 2)
	await o.kadar(func(): return ch._kufe_is == 1, 8.0)
	bak.call("küfe doldu", ch._kufe_is == 1)
	var y: Vector3 = ch._kufe.global_position
	await o.git(y + Vector3(-0.9, 0, 0.2), 10.0, true, 0.4)
	await o.bak(y + Vector3(0, 0.35, 0))
	await o.bas("interact")
	await o.bekle(0.7)
	bak.call("küfe kucakta", ch._kufe_is == 2)
	bak.call("hedef yazısı küfe", String(ch.hud._hedef_ham).begins_with(ch.tr("UI_OBJ10L_KUFE")))
	bak.call("işaret kancada", ch.hud.marker.target is Vector3 and (ch.hud.marker.target as Vector3).distance_to(ch.KANCA) < 0.1)
	await o.git(Vector3(0.0, 0, -1.6), 14.0, false, 0.4)
	await o.git(Vector3(0.1, 0, 0.75), 8.0, false, 0.4)
	await o.bak(ch.KANCA)
	await o.bekle(0.3)
	await o.bas("interact")
	await o.kadar(func(): return ch._kufe_is == 0, 14.0)
	bak.call("küfe halata asıldı", ch._kufe_is == 0)
	await destek()
	bak.call("destek kondu", ch._unsupported == 0)
	bak.call("kazma yeniden elde", is_instance_valid(ch._pick) and ch._pick.get_parent() == pl.camera)
	await kaz()
	bak.call("üçüncü kazı", ch._progress == 3 and ch._outcome == "")
	print("AUTOTEST %s chapter=10l variant=is progress=%d kusur=%s" % ["PASS" if kusur.is_empty() else "FAIL", ch._progress, ", ".join(kusur)])
	if cik:
		pl.get_tree().quit(0 if kusur.is_empty() else 1)


## Yalnız sofra kurulur; ekmek ele geldiğinden bırakılana dek her 0,12 saniyede yeri yazılır
func _ekmek_olc() -> void:
	await o.kadar(func(): return ch.phase == "ver", 40.0)
	ch.grant.visible = true
	ch.grant.global_position = ch.SOFRA + Vector3(-0.98, 0, -0.12)
	ch.dragan.global_position = ch.SOFRA + Vector3(0.98, 0, 0)
	var zemin := StaticBody3D.new()      # sofra odası daha açılmadı: ölçüm için geçici yer
	var kutu := CollisionShape3D.new()
	kutu.shape = BoxShape3D.new()
	(kutu.shape as BoxShape3D).size = Vector3(8, 0.2, 8)
	zemin.add_child(kutu)
	ch.add_child(zemin)
	zemin.global_position = ch.SOFRA + Vector3(0, -0.1, 0)
	pl.global_position = ch.SOFRA + Vector3(0.1, 0.02, 1.4)
	ch._sofra_hazir = false
	ch._somun = null
	ch._spread(false)
	var t := 0.0
	while t < 40.0 and (ch._somun == null or not ch._sofra_hazir):
		if ch._somun != null and ch._somun.is_inside_tree():
			var s: Node3D = ch._somun
			var c: Camera3D = pl.camera
			var y: Vector3 = c.to_local(s.global_position)
			print("EKMEK t=%.2f goz=%.2f egim=%.2f dunya=%s kamera=%s ekran=%s gorunur=%s ana=%s el=%s" % [t, c.global_position.y, c.global_rotation.x, s.global_position.snappedf(0.01), y.snappedf(0.01), c.unproject_position(s.global_position).round() if y.z < 0.0 else "arkada", s.is_visible_in_tree(), s.get_parent().name, pl.hand.position.snappedf(0.01)])
		await o.bekle(0.12)
		t += 0.12
	print("EKMEK bitti t=%.1f" % t)
	pl.get_tree().quit()


## Çöküş ve kurtarma: üç desteksiz kazma (planksız tünelde, oyundaki yerinde)
func _cokus_kisa(yeni := true) -> void:
	if yeni:
		await o.yeni("10l", {9: "9.7"})
		ch = o.ch
		pl = o.pl
	o.gec = true
	await o.kadar(func(): return ch.phase == "kazma", 40.0)
	await o.git(ch.dragan.global_position + Vector3(-0.2, 0, 1.2), 5.0, false, 0.5)
	await o.bak(ch.dragan.global_position + Vector3(0, 1.3, 0))
	await o.bas("interact")
	await o.kadar(func(): return ch.phase == "free" and not ch._acilis, 40.0)
	await kaz()
	await kaz()
	await kufe()
	o.gec = false
	await kaz()      # desteksiz üçüncü kazma: tavan iner
	await o.seri("cokus", 7, 0.45)
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10L_N_DIG_1", 30.0)
	await o.seri("nihat", 3, 1.2)
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10L_N_DIG_2", 30.0)
	await o.seri("kazar", 5, 1.0)
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10L_N_DECLARED", 30.0)
	await o.seri("ceker", 11, 0.45)


func k(oo, c, p) -> void:
	o = oo
	ch = c
	pl = p
	if OS.get_environment("ORD3P") in ["4", "6"]:      # ortak parçalardan sonra: topaklar, elde dikme, ekmek
		o.gec = true
		await o.kadar(func(): return ch.phase == "kazma", 40.0)
		await o.git(ch.dragan.global_position + Vector3(-0.2, 0, 1.2), 5.0, false, 0.5)
		await o.bak(ch.dragan.global_position + Vector3(0, 1.3, 0))
		await o.bas("interact")
		await o.kadar(func(): return ch.phase == "free", 30.0)
		o.n = maxi(300, int(OS.get_environment("ORD3N")))
		await _yuze()
		await o.kadar(func(): return not ch._acilis, 15.0)
		await kaz()
		await _yuze()
		await kaz("k2")
		await o.bekle(0.6)
		await destek("destek")
		await kufe()
		await kaz()
		await kaz()
		await destek("d2")
		await kaz()
		await kaz()
		await _sulh()
		await _cokus_kisa()
		return
	if OS.get_environment("ORD3P") in ["8", "10"]:      # kısa yol: kazı oyuncusuz iner, yalnız buluşma ve sofra kareleri
		o.gec = true
		await _kisa_yol()
		o.n = int(OS.get_environment("ORD3N"))
		await _sulh()
		return
	if OS.get_environment("ORD3P") == "9":      # zorunlu işler PASS / FAIL
		await _is_dene()
		return
	if OS.get_environment("ORD3P") == "7":      # ekmeği bölüp koyma, sayıyla: ekmek ve eller kameraya göre nerede
		await _ekmek_olc()
		return
	if OS.get_environment("ORD3P") == "5":      # yalnız çöküş ve kurtarma
		o.n = 400
		await _cokus_kisa(false)
		return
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
	await kaz("k1")
	await _yuze()
	await o.bekle(1.4)
	await o.kare("k2_uzak")
	await o.bak(Vector3(0.1, 0.7, pl.global_position.z + 2.6))
	await o.kare("arka1")
	await kaz("k2")
	await o.bekle(1.0)
	await o.kare("uyari")
	await destek("destek")
	await kufe("kufe")
	await kaz("k3", 1)
	await o.bak(Vector3(0.1, 0.6, pl.global_position.z + 2.6))
	await o.seri("dragan_kurer", 3, 1.8)
	await o.kadar(func(): return ch._dinle_ac, 15.0)
	await o.bak(ch._face.global_position + Vector3(1.0, 1.1, 1.5))
	await o.kare("dinle_hedef")
	await kaz("k4")
	await o.bak(Vector3(0.9, 0.9, pl.global_position.z + 0.4))
	await o.kare("yan_temel")
	await destek("d2")
	await kaz("k5")
	await o.kare("mum_az")
	await kaz("k6")
	await _sulh()
	if OS.get_environment("ORD3P") == "3":      # çöküş yolu önceki çekimde görüldü
		return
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
	await kufe()
	o.gec = false
	await kaz()
	await o.seri("cokus", 5, 0.8)
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10L_N_DIG_1", 30.0)
	await o.seri("nihat", 3, 1.5)
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10L_N_DIG_2", 30.0)
	await o.seri("kazar", 4, 1.1)
	await o.kadar(func(): return ch.hud.simdiki.get("anahtar", "") == "D10L_N_DECLARED", 30.0)
	await o.seri("ceker", 9, 0.6)
