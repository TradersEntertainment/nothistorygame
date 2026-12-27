extends RefCounted
## 43o baştan sona, oyuncu gibi (sözler olayla basılan "advance" ile geçilir)
var o
var ch
var pl
var hizli := false      # açık söz geçilsin mi
var bitti := false
func gecir() -> void:
	while not bitti:
		if hizli and ch.hud.line_open and not ch.hud.is_choosing():
			await o.bas("advance", 0.05)
		await o.bekle(0.15)
func durum(ad: String) -> void:
	print("DO2 ", ad, " t=%.1f" % o.t, " faz=", ch.phase, " oyuncu=", pl.global_position.snapped(Vector3.ONE * 0.1), " urban=", ch.urban.global_position.snapped(Vector3.ONE * 0.1),
		" kus=", ch.drone.global_position.snapped(Vector3.ONE), " yuk=%.0f pil=%.0f" % [ch.drone.altitude(), ch.drone.battery], " hedef='", ch.hud._hedef_ham, "'")
func sec(k: int, ad: String) -> void:
	await o.kadar(func(): return ch.hud.is_choosing(), 60.0)
	await o.bekle(0.3)
	await o.kare(ad)
	ch.hud._choice_made.emit(k)
	await o.bekle(0.3)
func uc(h: Vector3, yakin: float, en: float, yuk := 6.0, hiz := false) -> void:
	var u := 0.0
	if hiz:
		Input.action_press("sprint")
	while u < en and ch.drone.piloted:
		var d: Vector3 = h - ch.drone.global_position
		if Vector2(d.x, d.z).length() < yakin:
			break
		ch.drone.yaw = atan2(-d.x, -d.z)
		Input.action_press("move_forward")
		if ch.drone.altitude() < yuk:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		await o.bekle(0.1)
		u += 0.1
	for a in ["move_forward", "jump", "sprint"]:
		Input.action_release(a)
## Yürür; takılırsa kareler boşa gitmesin diye yazarak yanına konur
func yuru(h: Vector3, sure: float, kos: bool, yakin: float) -> void:
	await o.git(h, sure, kos, yakin)
	var d: Vector3 = pl.global_position - h
	if Vector2(d.x, d.z).length() > yakin + 1.2:
		print("DO2 ISINLANDI ", pl.global_position.snapped(Vector3.ONE * 0.1), " -> ", h)
		pl.global_position = h + Vector3(0, 0.05, 0)
		await o.bekle(0.3)
## Yeni figürler ve gedik açık/kapalı: çizim sayısı ve kare süresi
func olc(ad: String) -> void:
	var vp: RID = pl.get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var kok = ch._sur_ek
	for tur in 4:
		var acik := tur % 2 == 0
		if kok:
			kok.visible = acik
		for i in 20:
			await pl.get_tree().process_frame
		var g := 0.0
		var c := 0.0
		var t0 := Time.get_ticks_usec()
		for i in 60:
			await pl.get_tree().process_frame
			g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
			c += RenderingServer.viewport_get_measured_render_time_cpu(vp)
		print("DO2 OLC ", ad, " yeni=", acik, " cizim=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			" ucgen=", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " gpu=%.2f cpu=%.2f kare=%.2f ms" % [g / 60.0, c / 60.0, (Time.get_ticks_usec() - t0) / 60000.0])
	if kok:
		kok.visible = true
func k(p_o, p_ch, p_pl):
	o = p_o
	ch = p_ch
	pl = p_pl
	o.gec = false
	gecir()
	await o.kadar(func(): return ch.phase == "radio" and not pl.frozen, 40.0)
	await o.bekle(1.2)
	durum("bas")
	await o.kare("bas")
	# Ortak parçalar bölümsüz ayarla: soldan yazılı mühürlü mektup, 1815 paketinden iki nöbetçi (yalnız denetim karesi)
	var EK = load("res://scripts/player/el_kagidi.gd")
	EK.kur(pl, {"model": "", "yon": "soldan", "muhur": Color("23408a"), "resim": [[[0, 0.03, -0.4, -0.3, 0.4, -0.3, 0.4, 0.3, -0.4, 0.3, -0.4, -0.3]], [[2, 0.03, -0.3, -0.4, 0.0, 0.4, 0.3, -0.4]]], "isaret": [1, 0], "sure": 0.0})
	await o.bekle(0.9)
	await o.kare("mektup")
	EK.birak(pl)
	var on: Vector3 = -pl.global_basis.z
	on.y = 0.0
	var yr: Vector3 = pl.global_position + on.normalized() * 5.0
	var bn = load("res://scripts/level/burc_nobeti.gd").kur(ch, [[ch.to_local(yr), Vector2(1.6, 1.2)]], {"donem": "1815"})
	await o.bak(yr + Vector3(0, 1.0, 0))
	await o.bekle(0.5)
	await o.kare("nobet1815")
	bn.queue_free()
	await o.git(Vector3(-3.0, 0, -5.0), 9.0, false, 0.8)
	await o.git(Vector3(-2.0, 0, -10.0), 6.0, false, 0.6)
	await o.bak(ch.urban.global_position + Vector3(0, 1.3, 0))
	durum("urban")
	await o.kare("urban_kutuyla")
	for q in [Vector3(3.0, 0, -15.0), Vector3(10.0, 0, -17.0), Vector3(10.0, 0, -25.5)]:
		await yuru(q, 6.0, true, 0.6)
	hizli = true
	await o.bak(ch.urban.global_position + Vector3(0, 1.2, 0))
	await o.kare("urban_yolda")
	await yuru(Vector3(4.0, 0, -27.0), 5.0, true, 0.8)
	await yuru(Vector3(0.5, 0, -34.0), 5.0, true, 0.8)
	durum("yol")
	await o.kare("n03_hedef")
	await yuru(Vector3(3.0, 0, -44.6), 6.0, true, 0.5)
	await o.bak(ch._gy(ch.STAGE) + Vector3(0.4, 1.2, 0))
	await o.kadar(func(): return ch._canta.visible or ch._kutu_geldi, 40.0)
	await o.bak(ch._gy(ch.STAGE) + Vector3(0.4, 0.6, 0))
	await o.kare("kutu_acildi")
	await o.kadar(func(): return ch._kutu_geldi, 15.0)
	durum("geldi")
	await o.kadar(func(): return ch.phase == "box", 40.0)
	await o.bekle(0.5)
	await o.bak(ch.fatih.global_position + Vector3(0, 1.3, 0))
	durum("huzur")
	await o.kare("huzur")
	await o.kadar(func(): return ch.phase == "oku", 60.0)
	var kt: Vector3 = ch._gy(ch.STAGE) + Vector3(0.95, 0.5, -0.2)
	await yuru(kt + Vector3(0.15, 0, 1.25), 8.0, false, 0.3)
	await o.bak(kt)
	await o.bekle(0.3)
	await o.kare("etiket")
	await o.bas("interact")
	await sec(0, "soru1")
	await o.kadar(func(): return ch.phase == "power", 30.0)
	await yuru(ch.drone.global_position + Vector3(0, 0, 1.4), 5.0, false, 0.3)
	await o.bak(ch.drone.global_position + Vector3(0, 0.3, 0))
	await o.bekle(0.3)
	await o.bas("interact")
	await o.bekle(0.4)
	durum("calisti")
	await o.kadar(func(): return ch.drone.piloted, 30.0)
	Input.action_press("jump")
	await o.bekle(2.0)
	await o.kare("pil_satiri")
	await o.kadar(func(): return ch.drone.altitude() > 6.0, 8.0)
	Input.action_release("jump")
	await o.kadar(func(): return ch.hud._hedef_ham == TranslationServer.translate("UI_OBJ43O_KITCHEN"), 20.0)
	await uc(ch._gy(ch.CAULDRON) + Vector3(4, 7, 3), 13.0, 20.0)
	for i in 4:
		print("DO2 NIHAT gorunur=", ch.nihat.visible, " yon=%.0f" % rad_to_deg(ch.nihat.global_rotation.y), " govde=%.0f" % rad_to_deg(ch.nihat.rig.body.rotation.y), " kamera=%.0f" % rad_to_deg(ch.drone.cam.global_rotation.y))
		await o.kare("nihat_gelir%d" % i)
		await o.bekle(0.3)
	await sec(1, "nihat_eli")
	await o.kadar(func(): return not ch.drone.lens_covered, 40.0)
	ch.drone.yaw = PI
	Input.action_press("jump")
	await o.kadar(func(): return ch.drone.altitude() > 29.0, 20.0)
	Input.action_release("jump")
	await o.kadar(func(): return ch.phase == "learn", 20.0)
	await sec(0, "yuksel_soru")
	await sec(0, "don_soru")
	await sec(1 if o.has_meta("yanlis") else 0, "ileri_soru")
	await o.kadar(func(): return ch.drone.piloted, 40.0)
	durum("el")
	await o.kare("sur_hedefi")
	hizli = false
	# Gerçek Boşluk tuşu: söz açıkken kuşu yükseltir, sözü geçmez
	await o.kadar(func(): return ch.hud.line_open, 6.0)
	var y0: float = ch.drone.altitude()
	var acik0: bool = ch.hud.line_open
	for bas in [true, false]:
		var ek := InputEventKey.new()
		ek.physical_keycode = KEY_SPACE
		ek.keycode = KEY_SPACE
		ek.pressed = bas
		Input.parse_input_event(ek)
		if bas:
			await o.bekle(0.6)
	print("DO2 BOSLUK soz_once=", acik0, " soz_sonra=", ch.hud.line_open, " yuksek %.1f -> %.1f" % [y0, ch.drone.altitude()], " sahip=", ch.hud.tus.bosluk)
	await uc(Vector3(2, 0, 352), 70.0, 60.0, 36.0, true)
	ch.drone.pitch = deg_to_rad(-16.0)
	await o.bekle(0.4)
	durum("view1")
	await o.kare("sur_onu")
	await o.kadar(func(): return ch.hud._hedef_ham == TranslationServer.translate("UI_OBJ43O_GEDIK"), 25.0)
	await uc(Vector3(24, 0, 400), 58.0, 25.0, 34.0)
	ch.drone.pitch = deg_to_rad(-32.0)
	await o.bekle(0.5)
	durum("view2")
	await o.kare("gedik")
	var fg: float = ch.drone.cam.fov      # dürbün gibi dar açı: yalnız denetim karesi
	ch.drone.cam.fov = 24.0
	await o.bekle(0.4)
	await o.kare("gedik_yakin")
	ch.drone.cam.fov = fg
	await o.kadar(func(): return ch.hud._hedef_ham == TranslationServer.translate("UI_OBJ43O_SEHIR"), 25.0)
	await uc(Vector3(20, 0, 475), 85.0, 15.0, 36.0)
	ch.drone.pitch = deg_to_rad(-50.0)
	await o.bekle(0.8)
	durum("over")
	await o.kare("sur_ustu")
	# Yakın bakış: aynı görüntü, dar açı (dürbün gibi); yalnız denetim karesi
	var f0: float = ch.drone.cam.fov
	ch.drone.cam.fov = 26.0
	ch.drone.pitch = deg_to_rad(-44.0)
	await o.bekle(0.4)
	await o.kare("burc_yakin")
	ch.drone.cam.fov = f0
	ch.drone.pitch = deg_to_rad(-26.0)
	await uc(Vector3(20, 0, 475), 6.0, 25.0, 36.0)
	durum("view3")
	await o.kare("sehir")
	hizli = true
	await o.kadar(func(): return ch.nihat.visible, 30.0)
	for i in 3:
		await o.kare("nihat_pil%d" % i)
		await o.bekle(0.35)
	await sec(0, "parazit")
	await o.kadar(func(): return ch.phase == "photo" and not pl.frozen, 60.0)
	await o.bak(ch.fatih.global_position + Vector3(0, 1.4, 0))
	await o.bekle(0.6)
	await o.kare("foto")
	await o.bekle(1.2)
	await o.kare("foto2")
	await o.bas("tespit")
	await o.kadar(func(): return ch.phase == "last", 20.0)
	await o.kadar(func(): return ch.drone.piloted, 60.0)
	durum("son_ucus")
	for i in 3:
		await uc(ch.SANCAKLAR[i], 16.0, 20.0, 9.0)
		await o.kare("sancak%d" % i)
		await uc(ch.SANCAKLAR[i], 4.5, 8.0, 9.0)
	durum("kazana")
	await uc(ch._gy(ch.CAULDRON), 14.0, 20.0, 5.0)
	await o.kare("kazana")
	await uc(ch._gy(ch.CAULDRON), 1.0, 20.0, 5.0)
	await o.kadar(func(): return ch.cut.current, 6.0)
	for i in 22:
		print("DO2 DUSUS ", i, " kus_y=%.1f" % ch.drone.global_position.y, " kondu=", ch.drone.kondu)
		await o.kare("dusus%02d" % i)
		await o.bekle(0.05)
	await o.kadar(func(): return ch.hud._hedef_ham == TranslationServer.translate("UI_OBJ43O_KAZANA"), 25.0)
	durum("kosu")
	await o.kare("kazana_kos")
	await yuru(Vector3(-5.8, 0, -30.0), 8.0, true, 1.0)
	await yuru(Vector3(-11.5, 0, -29.0), 5.0, true, 1.0)
	await yuru(Vector3(-14.0, 0, -25.0), 5.0, true, 1.0)
	await o.kare("yolda")
	await yuru(Vector3(-14.0, 0, -14.0), 6.0, true, 1.0)
	await yuru(Vector3(-16.5, 0, -12.8), 4.0, true, 0.8)
	await yuru(Vector3(-18.6, 0, -7.6), 5.0, true, 0.6)
	await o.bak(ch._gy(ch.CAULDRON) + Vector3(-1.0, 1.3, -1.2))
	durum("kazan_basi")
	hizli = false
	await o.kadar(func(): return ch.phase == "soup_talk" or (is_instance_valid(ch._asili) and ch._hdist(ch.urban.global_position, ch.KAZAN_YER[2]) < 0.6), 40.0)
	await o.bak((ch.urban.global_position + ch._gy(ch.CAULDRON)) * 0.5 + Vector3(0, 1.4, 0))
	for i in 12:
		await o.kare("daldir%02d" % i)
		print("DO2 KEPCE ", i, " ", is_instance_valid(ch._asili), " urban ", ch.urban.global_position, " parca ", is_instance_valid(ch._parca))
		await o.bekle(0.22)
	await o.kadar(func(): return is_instance_valid(ch._parca), 30.0)
	await o.bak(ch.urban.global_position + Vector3(0, 1.3, 0))
	await o.kare("kepce0")
	await o.bekle(0.8)
	await o.kare("kepce1")
	var fk: float = pl.camera.fov      # yalnız denetim: Urban'ın eline dürbünle bakış
	pl.camera.fov = 26.0
	await o.bak(ch.urban.global_position + Vector3(0, 1.3, 0))
	await o.bekle(0.2)
	await o.kare("parca_yakin")
	pl.camera.fov = fk
	hizli = true
	await o.kadar(func(): return ch._outcome != "", 30.0)
	await o.bak(ch.fatih.global_position + Vector3(0, 1.3, 0))
	await o.bekle(0.5)
	print("DO2 SONUC ", ch._outcome, " corba ", ch.soup, " ders ", ch.lessons, " kotu ", ch.bad)
	await o.kare("son")
	await o.kadar(func(): return ch.hud._hedef_ham == TranslationServer.translate("UI_OBJ43O_CADIR"), 30.0)
	await o.bekle(2.0)
	await o.kare("donus")
	bitti = true
