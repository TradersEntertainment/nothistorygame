extends RefCounted
## ORDUGAH3: 10'un bütün anları tek açılışta (ord_oyna.gd ile). Seçenekler karışık: metne göre seçilir.
var o
var pl

func sec(anahtar: String) -> void:
	var hud: Node = o.ch.get("hud")
	await o.kadar(func(): return hud._choice_box.visible, 60.0)
	await o.bekle(0.4)
	var d: Array = hud._choice_box.get_children().filter(func(x): return x is Button and not x.is_queued_for_deletion())
	var t: String = TranslationServer.translate(anahtar)
	for i in d.size():
		if d[i].text.trim_prefix("✓ ") == t:
			await o.sec(i)
			return
	print("DO SECENEK YOK ", t, " ", d.map(func(x): return x.text))
	await o.sec(0)

func aga_git(ch) -> void:
	await o.kadar(func(): return not ch._aga_mesgul and not ch._busy, 40.0)
	await o.git(Vector3(0.2, 0, -45.2), 25.0, true, 0.5)
	await o.bak(ch.aga.global_position + Vector3(0, 1.4, 0))
	await o.bas("interact")

func k(oo, ch, p) -> void:
	o = oo
	pl = p
	if OS.get_environment("ORD3P") == "2":      # ilk parçanın kareleri görüldüyse: kapı, Fatih, elçi, tepsi
		o.n = 100
		await tepsi(ch)
		await gecis()
		return
	if OS.get_environment("ORD3P") == "10":      # yalnız elçi yolu: çarpışma, kapı yazısı, içerideki işaret
		o.n = maxi(300, int(OS.get_environment("ORD3N")))
		await elci_yolu()
		return
	if OS.get_environment("ORD3P") in ["6", "8"]:      # tepsi ve elçi yolu
		o.n = maxi(300, int(OS.get_environment("ORD3N")))
		await tepsi(ch)
		await elci_yolu()
		return
	if OS.get_environment("ORD3P") in ["3", "4"]:      # son denetim: elde tepsi, sonra perde
		o.n = 200 if OS.get_environment("ORD3P") == "3" else maxi(300, int(OS.get_environment("ORD3N")))
		await tepsi(ch)
		await gecis(false)
		return
	o.gec = false
	await o.kadar(func(): return ch.phase == "free", 40.0)
	await o.bekle(1.0)
	await o.kare("bas")
	await o.kadar(func(): return ch._aga_mesgul, 30.0)
	await o.git(Vector3(0.4, 0, -37.6), 8.0, false)
	await o.bak(ch.aga.global_position + Vector3(0, 1.0, 0))
	await o.seri("ornek", 9, 1.3)
	o.gec = true
	# sıradakiyle konuş (deveci)
	await o.kadar(func(): return not ch._ikiz_yolda, 20.0)
	await o.git(ch.cameleer.global_position + Vector3(1.7, 0, 0.4), 20.0, false, 0.5)
	await o.bak(ch.cameleer.global_position + Vector3(0, 1.2, 0))
	await o.kare("deveci_istem")
	await o.bas("interact")
	await o.bekle(1.2)
	await o.kare("deveci_soz")
	await o.kadar(func(): return not ch._busy, 30.0)
	ch._q3 = "camel"
	await aga_git(ch)
	await o.bekle(1.0)
	await o.kare("aga_intro")
	await sec("UI_CH10O_READY")
	await sec("UI_CH10O_Q1_A")
	await sec("UI_CH10O_Q2_A")
	var hud: Node = ch.hud
	await o.kadar(func(): return hud._choice_box.visible, 40.0)
	await o.bekle(5.0)
	await o.kare("soru3_isaretli")
	o.gec = false
	await sec("UI_CH10O_Q3_CAMEL_B")
	await o.bekle(1.4)
	await o.seri("ikiz_gelir", 3, 0.8)
	await o.kadar(func(): return pl.has_meta("bakis_tut"), 20.0)
	await o.seri("tasin", 11, 0.8)
	await o.kadar(func(): return not ch._busy, 20.0)
	await o.seri("siradaki", 5, 1.2)
	o.gec = true
	await aga_git(ch)
	await o.kadar(func(): return hud._choice_box.visible, 60.0)
	await o.kare("soru3_ikinci")
	print("DO Q3 ", ch._q3, " gecti=", ch._gecti)
	if o.get_meta("son", "") == "fail":
		pass
	await sec("UI_CH10O_Q3_%s_B" % str(ch._q3).to_upper())
	await o.kadar(func(): return ch._tries == 2 and not ch._busy, 60.0)
	await aga_git(ch)
	await sec("UI_CH10O_Q3_%s_B" % str(ch._q3).to_upper())
	await o.kadar(func(): return ch.phase == "mutfak", 60.0)
	await _mutfak(ch)
	await gecis()


func tepsi(ch) -> void:
	await o.kadar(func(): return ch.phase == "free" and not ch._aga_mesgul, 40.0)
	await o.git(Vector3(0.3, 0, -43.5), 25.0, true, 0.5)
	o.bul(Vector3(-0.8, 0.2, -47.9), 0.9)
	ch._fail()
	await _mutfak(ch)


func _mutfak(ch) -> void:
	o.gec = false
	await o.bekle(1.6)
	await o.seri("kadri", 3, 1.2)
	await o.kadar(func(): return not pl.frozen, 20.0)
	o.gec = true
	var bit := func(): return ch._tepsi_alindi
	await o.oyna(bit, 70.0, {"ara": 3.0, "ad": "mutfak", "yakin": 1.2})
	await o.seri("tepsi_gelir", 3, 0.25)
	await o.bekle(0.5)
	await o.kare("tepsi_elde")
	var ex: float = pl.camera.rotation.x
	pl.camera.rotation.x = -0.75      # aşağı bakınca: eller kenarda, çorba kâsede
	await o.bekle(0.3)
	await o.kare("tepsi_asagi")
	for i in 8:      # fareyle başını kaldırır: 0,13 sn'de
		pl.camera.rotation.x += 0.0625
		await pl.get_tree().process_frame
	await o.kare("tepsi_kalkti")
	Input.action_press("move_back")      # 6 m yürüyünce bölüm biter
	await o.seri("tepsi_yuru", 3, 0.3)
	Input.action_release("move_back")
	for i in 14:      # sert dönüş: çorba çalkalanır
		pl.rotation.y += 0.09 if i < 7 else -0.09
		await o.get_tree().process_frame
	await o.seri("tepsi_calka", 4, 0.1)
	pl.camera.rotation.x = ex


func gecis(elci := true) -> void:
	var ch
	var hud
	# 2: geçiş yolu (kapı, Fatih)
	await o.yeni("10", {9: "9.6", 6: "6a.1"})
	ch = o.ch
	pl = o.pl
	hud = ch.hud
	await o.kadar(func(): return ch.phase == "free", 40.0)
	await o.kadar(func(): return ch._aga_mesgul, 30.0)
	await aga_git(ch)
	await sec("UI_CH10O_READY")
	await sec("UI_CH10O_Q1_B")
	await sec("UI_CH10O_Q2_B")
	await sec("UI_CH10O_Q3_IDK")
	await o.kadar(func(): return ch.fatih.visible, 30.0)
	await o.bekle(1.0)
	await o.kare("kapi_acilir")
	await o.kadar(func(): return not pl.frozen, 20.0)
	await o.kare("kapi_acik")
	await o.bak(Vector3(4.3, 1.2, -49.6))
	await o.kare("toren_kaftani")
	await o.git(Vector3(0, 0, -47.0), 12.0, false, 0.2)
	await o.seri("arama", 11, 0.65)
	await o.kadar(func(): return not pl.frozen, 20.0)
	await o.git(Vector3(0, 0, -50.2), 12.0, false, 0.4)
	await o.kare("esik")
	o.gec = false
	await o.git(Vector3(0, 0, -51.2), 6.0, false, 0.4)
	await o.kadar(func(): return hud.simdiki.get("anahtar", "") != "", 8.0)
	await o.seri("golge", 3, 0.9)
	await o.kadar(func(): return hud.simdiki.get("anahtar", "") == "D10O_T_ASK_WHEN", 30.0)
	await o.seri("perde_ac", 6, 0.3)
	await o.kadar(func(): return hud.simdiki.get("anahtar", "") == "D10O_F_TOMORROW", 20.0)
	await o.bekle(0.6)
	await o.kare("fatih_yarin")
	for q in [Vector3(-1.3, 2.9, -55.2), Vector3(1.3, 2.9, -55.2), Vector3(0.0, 0.2, -55.6)]:      # kapı boşluğunun kenarları: delik, sarkan kumaş var mı
		await o.bak(q)
		await o.kare("kapi_kenari")
	await o.kadar(func(): return hud.simdiki.get("anahtar", "") == "D10O_T_END", 20.0)
	await o.seri("perde_kapa", 5, 0.4)
	o.gec = true
	await o.kadar(func(): return ch._outcome != "", 40.0)
	if elci:
		await elci_yolu()


func elci_yolu() -> void:
	# 3: elçi yolu
	await o.yeni("10", {9: "9.6", 4: "4b.1", 6: "6b.1"})
	var ch = o.ch
	pl = o.pl
	var hud = ch.hud
	o.gec = false
	await o.kadar(func(): return ch.phase == "free", 40.0)
	await o.kare("elci_bas")
	await o.git(Vector3(0.3, 0, -40.5), 12.0, false)
	await o.bak(Vector3(0, 1.4, -49))
	await o.kare("elci_yol")
	var kf: Node = ch.find_child("AskiGiysi", true, false)      # tören kaftanı kapının yanında askıda
	if kf != null:
		await o.git((kf as Node3D).global_position + Vector3(-1.2, 0, 6.3), 10.0, false)      # tören çizgisinin dışından
		await o.bak((kf as Node3D).global_position + Vector3(0, 1.2, 0))
		await o.kare("kaftan")
	await o.git(Vector3(0.3, 0, -43.9), 8.0, false)
	await o.bak(Vector3(0, 1.4, -49))
	await o.kadar(func(): return ch._ikiz_yolda, 8.0)
	await o.seri("elci_carpis", 14, 0.33)
	await o.kadar(func(): return not pl.frozen and str(hud._hedef_ham) != "", 20.0)
	await o.kare("kapi_hedef")
	await o.git(Vector3(0, 0, -47.0), 12.0, false, 0.2)
	await o.kadar(func(): return pl.frozen, 3.0)
	await o.kadar(func(): return not pl.frozen, 20.0)
	await o.kare("iceri_isaret")
	await o.git(Vector3(0, 0, -52.25), 15.0, false, 0.4)
	await o.seri("elci_kos", 5, 0.5)
	o.gec = true
	await o.kadar(func(): return hud._choice_box.visible, 40.0)
	await o.kare("elci_soru")
