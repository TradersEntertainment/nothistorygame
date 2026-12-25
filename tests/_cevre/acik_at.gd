extends Node3D
## Açık dünya "at" yapı taşının mantık denemesi (görüntüsüz): bash C:/oyun/arac/bassiz.sh res://tests/_cevre/acik_at.tscn
## Gerçek girdi eylemleriyle sürer; her satır "AT <ad> tamam|HATA <ölçü>". Fizik 8 kat hızlı akar, adım yine 1/60 sn.
## Süre yetmezse bölünür: … acik_at.tscn hiz donus engel   (adlar: binis hiz donus engel insan nefes bag koruma ayar maliyet)
const Binek := preload("res://scripts/acikdunya/binek.gd")
const D := 1.0 / 60.0

var pl: Player
var at
var hata := 0
var olay: Array = []


func _ready() -> void:
	get_tree().create_timer(900.0).timeout.connect(func() -> void: _son("ZAMAN DOLDU"))
	_yaz("AT basladi")
	Engine.physics_ticks_per_second = 480
	Engine.time_scale = 8.0
	Engine.max_physics_steps_per_frame = 64
	_kat(Vector3(700, 1, 700), Vector3(0, -0.5, 0))
	var kam := Camera3D.new()
	add_child(kam)
	pl = Player.new()
	pl.hand_style = "tolga"
	add_child(pl)
	pl.camera.current = true
	pl.global_position = Vector3(1.7, 0.05, 0.2)
	await _bekle(0.3)
	_yaz("AT oyuncu hazir")
	var t0 := Time.get_ticks_usec()
	at = Binek.kur(self, pl, Vector3.ZERO, 0.0, {"su": true})
	_yaz("AT kurulum_ms %.0f (model ilk kez yüklenir)" % ((Time.get_ticks_usec() - t0) / 1000.0))
	t0 = Time.get_ticks_usec()
	if at.at._hm == null:
		_yaz("AT GECERSIZ: at modeli kurulmadi (agacta o an derlenmeyen betik var)")
		get_tree().quit()
		return
	var iki = Binek.kur(self, pl, Vector3(0, 0, -60), 0.0)
	_yaz("AT ikinci_kurulum_ms %.0f" % ((Time.get_ticks_usec() - t0) / 1000.0))
	at.su_sor = func(p: Vector3) -> bool: return p.z > 60.0 and absf(p.x) < 12.0
	for s: Array in [["binildi", "bindi"], ["inildi", "indi"], ["geldi", "geldi"], ["gelemedi", "gelemedi"], ["atladi", "atladi"]]:
		at.connect(s[0], func() -> void: olay.append(s[1]))
	at.baglandi.connect(func(_b: Node3D) -> void: olay.append("baglandi"))
	at.durdu.connect(func(n: String) -> void: olay.append("durdu:" + n))
	var istek := OS.get_cmdline_user_args()
	for k: Array in [["binis", _binis], ["hiz", _hizlar], ["donus", _donus], ["maliyet", _maliyet], ["engel", _engeller], ["insan", _insanlar],
			["bag", _inis_bag_islik], ["koruma", _koruma], ["ayar", _ayar], ["nefes", _nefes]]:
		if istek.is_empty() or k[0] in istek:
			await (k[1] as Callable).call()
	if "serit" in istek:
		_serit()
	iki.queue_free()
	_son("BITTI")


## Kare yardımcısının (acik_at_kare.gd) şerit seçimi: levha direkleri ve eğik bezler arasında boş yer bulmalı (yalnız istenince)
func _serit() -> void:
	var o := Vector3(150, 0, 0)
	for i in 40:
		_kat(Vector3(0.2, 2.4, 0.2), o + Vector3(sin(i * 2.4) * (6.0 + i), 1.2, cos(i * 2.4) * (6.0 + i)))
	_kat(Vector3(6.0, 0.05, 6.0), o + Vector3(0, 1.6, 9), 0.9)
	var n = load("res://tests/_cevre/acik_at_kare.gd").new()
	n.ch = self
	n.pl = pl
	n.at = at
	var t := Time.get_ticks_msec()
	var y: Array = n.yer_bul(o)
	_bak("serit", y.size() == 3 and int(y[2]) == 0, "%s, %d ms" % [y, Time.get_ticks_msec() - t])
	n.free()


## Süre dolup süreç kesilirse de görünsün: satır hem ekrana hem dosyaya
func _yaz(t: String) -> void:
	print(t)
	var yol := OS.get_environment("AT_LOG")
	if yol != "":
		var f := FileAccess.open(yol, FileAccess.READ_WRITE if FileAccess.file_exists(yol) else FileAccess.WRITE)
		f.seek_end()
		f.store_line("%6.1f %s" % [Time.get_ticks_msec() / 1000.0, t])
		f.close()


func _son(ad: String) -> void:
	_yaz("AT %s hata=%d" % [ad, hata])
	get_tree().quit()


func _bak(ad: String, tamam: bool, olcu: String) -> void:
	if not tamam:
		hata += 1
	_yaz("AT %s %s %s" % [ad, "tamam" if tamam else "HATA", olcu])


func _bekle(sn: float) -> void:
	for i in int(ceilf(sn / D)):
		await get_tree().physics_frame


func _kat(boy: Vector3, p: Vector3, rx := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = boy
	m.mesh = bm
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = boy
	c.shape = s
	b.add_child(c)
	m.add_child(b)
	m.position = p
	m.rotation.x = rx
	add_child(m)
	return m


func _tus(eylem: String, bas: bool) -> void:
	var e := InputEventAction.new()
	e.action = eylem
	e.pressed = bas
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _birak_tuslar() -> void:
	for a: String in ["move_forward", "move_back", "move_left", "move_right", "sprint", "jump", "interact"]:
		if Input.is_action_pressed(a):
			_tus(a, false)


## Atı verilen yere koyar, Tolga'yı bindirir
func _basla(p: Vector3, yon := 0.0) -> void:
	_birak_tuslar()
	at.birak()
	at.coz()
	at._yerles(p, yon)
	pl.global_position = p + Basis(Vector3.UP, yon) * Vector3(1.3, 0.05, 0)
	await _bekle(0.1)
	at.bin(true)
	await _bekle(0.3)
	olay.clear()


func _binis() -> void:
	# oyuncu yaklaşır, ata bakar, E'ye basar
	pl.face(Vector3(0, 1.2, 0))
	await _bekle(0.3)
	_bak("bakis", pl.focus_id == at._id, "focus=%s" % (pl.focus_id != ""))
	_tus("interact", true)
	await _bekle(0.05)
	_tus("interact", false)
	var en_cok := 0.0
	var dustu := false
	for i in 200:
		await get_tree().physics_frame
		en_cok = maxf(en_cok, pl.eye_height)
		if en_cok > 1.9 and pl.eye_height < 1.72:
			dustu = true
		if at.binili():
			break
	_bak("ilk_binis", at.binili() and pl.pinned and dustu, "ilk deneme kaydi=%s goz=%.2f" % [dustu, pl.eye_height])
	var bas := wrapf(pl.rotation.y + PI - at.yon(), -PI, PI)
	_bak("bakis_ileri", absf(bas) < 0.05, "fark=%.3f rad" % bas)
	_bak("goz_yuksekligi", pl.eye_height > 2.1 and pl.eye_height < 2.55, "%.2f m" % pl.eye_height)


func _hizlar() -> void:
	await _basla(Vector3(-200, 0, -250))
	_tus("move_forward", true)
	await _bekle(1.0)
	var v1: float = at.hiz()
	var y1: String = at.yuruyus()
	var t := 0.0
	while at.hiz() < 3.8 and t < 8.0:
		await get_tree().physics_frame
		t += D
	_bak("adim_tiris", v1 > 1.2 and v1 <= 1.75 and y1 == "adim" and at.yuruyus() == "tiris", "1 sn'de %.2f m/sn (%s), tiris %.2f m/sn %.1f sn'de" % [v1, y1, at.hiz(), t + 1.0])
	await _bekle(3.0)
	_bak("tiris_sabit", absf(at.hiz() - 3.9) < 0.1, "%.2f" % at.hiz())
	_tus("sprint", true)
	t = 0.0
	while at.hiz() < 8.5 and t < 8.0:
		await get_tree().physics_frame
		t += D
	_bak("dortnal", at.hiz() >= 8.5 and at.yuruyus() == "dortnal" and t > 1.2, "%.2f m/sn, tiristan %.1f sn'de" % [at.hiz(), t])
	var p: Vector3 = at.yer()
	_birak_tuslar()
	t = 0.0
	while at.hiz() > 0.02 and t < 9.0:
		await get_tree().physics_frame
		t += D
	_bak("birakinca", t > 3.0 and t < 6.0, "%.1f sn, %.1f m'de durur" % [t, p.distance_to(at.yer())])
	await _basla(Vector3(-200, 0, -250))
	_tus("move_forward", true)
	_tus("sprint", true)
	await _bekle(5.0)
	p = at.yer()
	var v0: float = at.hiz()
	_birak_tuslar()
	_tus("move_back", true)
	t = 0.0
	while at.hiz() > 0.02 and t < 9.0:
		await get_tree().physics_frame
		t += D
	_bak("fren", t < 2.2, "%.1f m/sn'den %.1f sn, %.1f m" % [v0, t, p.distance_to(at.yer())])
	await _bekle(1.6)
	_bak("geri", at.hiz() < -0.6 and at.hiz() > -0.9, "%.2f" % at.hiz())
	_birak_tuslar()


func _donus() -> void:
	for k: Array in [["tiris", false, 2.3, 4.5], ["dortnal", true, 9.0, 14.0]]:
		await _basla(Vector3(-200, 0, -200))
		_tus("move_forward", true)
		if k[1]:
			_tus("sprint", true)
		await _bekle(5.0)
		var y00: float = at.yon()
		var b0 := pl.rotation.y
		_tus("move_left", true)
		await _bekle(1.5)
		var y0: float = at.yon()
		var tur := 0.0
		var once: float = y0
		for i in 60:
			await get_tree().physics_frame
			tur += wrapf(at.yon() - once, -PI, PI)
			once = at.yon()
		await get_tree().process_frame
		var r: float = at.hiz() / maxf(absf(tur), 0.001)
		_bak("donus_" + str(k[0]), tur > 0.0 and r > float(k[2]) and r < float(k[3]), "yaricap %.1f m, %.2f rad/sn" % [r, tur])
		# bakış kare başına yazılır: dönüş bitip kareler yetişince karşılaştırılır
		_tus("move_left", false)
		await _bekle(1.5)
		await get_tree().process_frame
		var top := wrapf(at.yon() - y00, -PI, PI)
		var sap := wrapf(pl.rotation.y - b0 - top, -PI, PI)
		_bak("bakis_tasinir_" + str(k[0]), absf(sap) < 0.1 and absf(top) > 0.3, "at %.2f rad dondu, sapma %.3f" % [top, sap])
		_birak_tuslar()
	# W + bakış: at Tolga'nın baktığı yöne döner, bakış sabit kalır
	await _basla(Vector3(-200, 0, -200))
	_tus("move_forward", true)
	await _bekle(3.0)
	pl.rotation.y += 1.0
	var h := pl.rotation.y
	await _bekle(2.5)
	_bak("bakisa_doner", absf(wrapf(h + PI - at.yon(), -PI, PI)) < 0.12 and absf(wrapf(pl.rotation.y - h, -PI, PI)) < 0.02, "kalan %.3f" % wrapf(h + PI - at.yon(), -PI, PI))
	_birak_tuslar()
	await _bekle(0.5)
	pl.rotation.y += 1.2
	var a: float = at.yon()
	await _bekle(1.0)
	_bak("serbest_bakis", absf(wrapf(at.yon() - a, -PI, PI)) < 0.1, "at %.3f dondu" % wrapf(at.yon() - a, -PI, PI))


func _kosu(p: Vector3, sn: float, kos := true) -> void:
	await _basla(p)
	_tus("move_forward", true)
	if kos:
		_tus("sprint", true)
	await _bekle(sn)


func _engeller() -> void:
	await _kosu(Vector3(0, 0, 10), 12.0)
	_bak("su", at.yer().z < 59.6 and at.yer().z > 55.0 and at.hiz() < 0.1 and "durdu:su" in olay, "kiyi 60, on ayak %.2f, olay %s" % [at.yer().z + 0.62, olay])
	_kat(Vector3(14, 4, 0.6), Vector3(-60, 2, 60))
	await _kosu(Vector3(-60, 0, 10), 12.0)
	_bak("sur", at.yer().z + 1.55 < 59.72 and at.yer().z > 56.0 and at.hiz() < 0.1 and "durdu:duvar" in olay, "yuz 59.7, burun %.2f" % (at.yer().z + 1.55))
	_kat(Vector3(14, 0.85, 0.2), Vector3(-90, 0.42, 60))
	await _kosu(Vector3(-90, 0, 30), 3.0)
	var en := 0.0
	for i in 260:
		await get_tree().physics_frame
		en = maxf(en, at.yer().y)
	_bak("alcak_engel", at.yer().z > 63.0 and "atladi" in olay and en > 0.6, "tepe %.2f m, z=%.1f, hiz %.1f" % [en, at.yer().z, at.hiz()])
	await _kosu(Vector3(-90, 0, 56), 3.0, false)
	_bak("alcak_engel_adimda", at.yer().z < 59.0 and not "atladi" in olay, "z=%.2f" % at.yer().z)
	_tus("move_forward", false)
	await _basla(Vector3(-120, 0, 0))
	_tus("move_forward", true)
	await _bekle(4.0)
	_tus("jump", true)
	await _bekle(0.3)
	_tus("jump", false)
	_bak("bosluk_atlar", "atladi" in olay and at.yer().y > 0.5, "0.3 sn'de %.2f m" % at.yer().y)
	# yokuş: 15° ve 45°
	var e := deg_to_rad(15.0)
	_kat(Vector3(14, 1, 80), Vector3(60, 40.0 * sin(e) - 0.5 * cos(e), 40.0 * cos(e) + 0.5 * sin(e)), -e)
	await _kosu(Vector3(60, 0, -14), 8.0, false)
	var duz := 3.9
	_bak("yokus", at.yer().y > 1.0 and at.hiz() < duz * 0.75 and at.hiz() > duz * 0.4, "15 derece: %.2f m/sn (duz %.1f), y=%.1f" % [at.hiz(), duz, at.yer().y])
	e = deg_to_rad(45.0)
	_kat(Vector3(14, 1, 20), Vector3(90, 10.0 * sin(e) - 0.5 * cos(e), 10.0 * cos(e) + 0.5 * sin(e)), -e)
	await _kosu(Vector3(90, 0, -14), 7.0)
	_bak("dik_yokus", at.yer().y < 1.0 and at.hiz() < 0.3, "45 derece: y=%.2f z=%.2f olay %s" % [at.yer().y, at.yer().z, olay])
	# uçurum: yüksek düzlükten
	_kat(Vector3(14, 6, 40), Vector3(120, 3, 0))
	await _basla(Vector3(120, 6, -15))
	_tus("move_forward", true)
	_tus("sprint", true)
	await _bekle(8.0)
	_bak("ucurum", at.yer().y > 5.9 and at.yer().z < 20.0 and at.yer().z > 17.0, "kenar 20, on ayak %.2f" % (at.yer().z + 0.62))
	# alçak kemer: Tolga eğilir
	_kat(Vector3(6, 0.6, 1.2), Vector3(150, 2.6, 20))
	await _basla(Vector3(150, 0, 0))
	_tus("move_forward", true)
	var enaz := 9.0
	for i in 480:
		await get_tree().physics_frame
		if absf(at.yer().z - 20.0) < 0.5:
			enaz = minf(enaz, pl.eye_height)
	_bak("alcak_kemer", at.yer().z > 22.0 and enaz < 2.18, "kemer alti 2.3, goz en az %.2f, z=%.1f" % [enaz, at.yer().z])
	_birak_tuslar()


func _kisi(p: Vector3, a := "") -> Person:
	var k := Person.new({"coat": Color("7a4a2a")})
	k.set_meta("gderi_yok", true)
	add_child(k)
	k.global_position = p
	if a != "":
		k.set_activity(a)
	return k


## Atın omurgasına (burun–sağrı) en yakın uzaklık
func _mesafe(k: Node3D) -> float:
	var l: Vector3 = Basis(Vector3.UP, at.yon()).inverse() * (k.global_position - at.yer())
	return Vector2(l.x, l.z - clampf(l.z, -0.9, 1.45)).length()


func _insanlar() -> void:
	# boş duran biri: çekilir, at geçer, sonra yerine döner
	var a := _kisi(Vector3(-150, 0, 30))
	await _kosu(Vector3(-150, 0, 0), 0.1)
	var en := 9.0
	var i := 0
	while at.yer().z < 45.0 and i < 1500:
		await get_tree().physics_frame
		en = minf(en, _mesafe(a))
		i += 1
	_bak("insan_cekilir", at.yer().z >= 45.0 and en > 0.5, "en yakin %.2f m, gecis %.1f sn" % [en, i * D])
	_birak_tuslar()
	at.birak()
	pl.global_position = Vector3(-140, 0.05, 60)
	at._yerles(Vector3(-140, 0, 65), 0.0)
	at.bin(true)
	await _bekle(8.0)
	_bak("insan_doner", a.global_position.distance_to(Vector3(-150, 0, 30)) < 0.6, "yerine %.2f m" % a.global_position.distance_to(Vector3(-150, 0, 30)))
	# oturan biri çekilmez: at önünde durur
	var b := _kisi(Vector3(-170, 0, 30), "sit_ground")
	await _kosu(Vector3(-170, 0, 0), 8.0)
	_bak("oturana_carpmaz", at.hiz() < 0.3 and _mesafe(b) > 0.3 and at.yer().z < 28.6, "hiz %.2f, araya %.2f m" % [at.hiz(), _mesafe(b)])
	# kalabalık: iki yanda on iki kişi, ortada geçit
	var sira: Array = []
	for k in 12:
		sira.append(_kisi(Vector3(-190.0 + (1.5 if k % 2 == 0 else -1.5), 0, 20.0 + k * 1.1), "sit_ground"))
	await _basla(Vector3(-190, 0, -5))
	_tus("move_forward", true)
	_tus("sprint", true)
	var hzl := 0.0
	en = 9.0
	for t in 900:
		await get_tree().physics_frame
		if at.yer().z > 20.0 and at.yer().z < 30.0:
			hzl = maxf(hzl, at.hiz())
		for k: Node3D in sira:
			en = minf(en, _mesafe(k))
		if at.yer().z > 36.0:
			break
	_bak("kalabalikta", at.yer().z > 36.0 and hzl > 0.5 and hzl < 3.0 and en > 0.5, "kalabalikta en cok %.2f m/sn, en yakin %.2f m" % [hzl, en])
	_birak_tuslar()
	for k: Node in sira + [a, b]:
		k.queue_free()


func _nefes() -> void:
	# iki kilometrelik düzlük yok: at yerinde tutulup yalnız nefes ve hız hesabı yürütülür
	await _basla(Vector3(-200, 0, -300))
	_tus("move_forward", true)
	_tus("sprint", true)
	var t := 0.0
	while at.hiz() < 8.4 and t < 6.0:
		await get_tree().physics_frame
		t += D
	t = 0.0
	while not at._yorgun and t < 40.0:
		await get_tree().physics_frame
		t += D
		if at.yer().z > 200.0 or at.yer().x > 300.0:
			at.global_position.z = -300.0      # başa sarılır (deneme düzeneği)
			at._son_oyuncu = Vector3.INF
	var bitti := t
	await _bekle(4.0)
	var vy: float = at.hiz()
	_bak("nefes_biter", at._yorgun and bitti > 18.0 and bitti < 30.0 and vy < 4.1, "%.0f sn dortnal, sonra %.2f m/sn" % [bitti, vy])
	_birak_tuslar()
	t = 0.0
	while at._yorgun and t < 40.0:
		await get_tree().physics_frame
		t += D
	_bak("nefes_doner", not at._yorgun, "%.0f sn dinlenince" % t)


func _inis_bag_islik() -> void:
	# E: hızlıyken önce durur, sonra iner
	await _basla(Vector3(0, 0, -200))
	_tus("move_forward", true)
	await _bekle(4.0)
	_birak_tuslar()
	olay.clear()
	_tus("interact", true)
	await _bekle(0.05)
	_tus("interact", false)
	await _bekle(6.0)
	var yan: float = absf((Basis(Vector3.UP, at.yon()).inverse() * (pl.global_position - at.yer())).x)
	_bak("inis", "indi" in olay and not pl.pinned and absf(pl.eye_height - pl.eye_rest) < 0.01 and yan > 0.8 and pl.is_on_floor(), "yanda %.2f m, goz %.2f, kati=%d alan=%d" % [yan, pl.eye_height, at._kati.collision_layer, at._alan.collision_layer])
	_bak("golge_geri", pl.get_node("ShadowBody").is_processing(), "")
	_bak("inince_is_yok", not at.is_physics_processing(), "fizik kapali")
	# yürüyünce atın içinden geçemez
	pl.global_position = at.yer() + Vector3(1.6, 0.05, 0)
	pl.face(at.yer())
	_tus("move_forward", true)
	await _bekle(1.5)
	_tus("move_forward", false)
	_bak("at_kati", pl.global_position.x - at.yer().x > 0.5, "%.2f m'de durdu" % (pl.global_position.x - at.yer().x))
	# E basılı: ıslık
	pl.global_position = at.yer() + Vector3(20, 0.05, 26)
	pl.camera.rotation.x = 0.0
	pl.rotation.y = 0.0
	await _bekle(0.3)
	olay.clear()
	_tus("interact", true)
	await _bekle(1.5)
	_tus("interact", false)
	var t := 1.5
	while not "geldi" in olay and t < 30.0:
		await get_tree().physics_frame
		t += D
	_bak("islik", "geldi" in olay and at.yer().distance_to(pl.global_position) < 3.4, "33 m'den %.1f sn'de, araya %.2f m, hal %d, odak '%s'" % [t, at.yer().distance_to(pl.global_position), at._hal, pl.focus_id])
	# duvarın ardından, uzaktan
	pl.global_position = Vector3(250, 0.05, 250)
	pl.rotation.y = 0.0
	await _bekle(0.3)
	olay.clear()
	at.cagir()
	var ilk: Vector3 = at.yer()
	t = 0.0
	while not "geldi" in olay and t < 30.0:
		await get_tree().physics_frame
		t += D
	_bak("islik_uzak", "geldi" in olay and t < 20.0 and ilk.z > 250.0, "%.1f sn; oyuncunun arkasindan (z %.0f) cikti" % [t, ilk.z])
	# bağlama yeri: dibinde inince at gider, bağlanır
	var bag: Node3D = Binek.baglama_yeri(self, Vector3(200, 0, -200), 0.0)
	await _basla(Vector3(201.5, 0, -205), 0.4)
	olay.clear()
	at.in_()
	t = 0.0
	while not "baglandi" in olay and t < 25.0:
		await get_tree().physics_frame
		t += D
	var y: Vector3 = bag.global_transform * (bag.get_meta("bag_yer") as Vector3)
	_bak("baglama", "baglandi" in olay and at.yer().distance_to(y) < 0.25 and absf(wrapf(at.yon(), -PI, PI)) < 0.12 and at.bagli() == bag, "%.1f sn, yerine %.2f m, aci %.2f" % [t, at.yer().distance_to(y), at.yon()])
	# kayıt
	var k: Dictionary = at.durum()
	at.coz()
	at._yerles(Vector3(0, 0, 0), 1.0)
	at.durum_yukle(k)
	_bak("kayit", at.yer().distance_to(y) < 0.25 and at.bagli() == bag, "yer ve bag geri geldi")


func _koruma() -> void:
	# sahne Tolga'yı başka yere alırsa at bırakır
	await _basla(Vector3(-200, 0, -250))
	pl.global_position = Vector3(-100, 0.05, -100)
	await _bekle(0.2)
	_bak("isinlanma", not at.binili() and not pl.pinned and pl.global_position.distance_to(Vector3(-100, 0, -100)) < 0.5, "birakti")
	# konuşmada (frozen) at durur
	await _basla(Vector3(-200, 0, -250))
	_tus("move_forward", true)
	await _bekle(4.0)
	pl.frozen = true
	await _bekle(4.0)
	_bak("konusmada_durur", at.hiz() < 0.05 and at.binili(), "%.2f" % at.hiz())
	pl.frozen = false
	_birak_tuslar()


func _ayar() -> void:
	var o: Array = []
	for acik: bool in [true, false]:
		GameState.settings["sway"] = acik
		await _basla(Vector3(-200, 0, -250))
		_tus("move_forward", true)
		await _bekle(5.0)
		# ölçüm gerçek hızda: sekiz kat hızda kare başına göz birkaç adım atlıyor
		Engine.physics_ticks_per_second = 60
		Engine.time_scale = 1.0
		var lo := 9.0
		var hi := 0.0
		var yat := 0.0
		var ey := Vector2(9, -9)
		for i in 120:
			await get_tree().physics_frame
			lo = minf(lo, pl.eye_height)
			hi = maxf(hi, pl.eye_height)
			yat = maxf(yat, absf(pl.camera.rotation.z))
			var gy: float = (at._gov.transform * at._gov.goz).y
			ey = Vector2(minf(ey.x, gy), maxf(ey.y, gy))
		if acik:
			_yaz("AT   eyer %.3f m iner kalkar, kosu agirligi %s, kare hizi %d" % [ey.y - ey.x, at.at._hm._ks, Engine.get_frames_per_second()])
		o.append(hi - lo)
		_birak_tuslar()
		Engine.physics_ticks_per_second = 480
		Engine.time_scale = 8.0
	GameState.settings["sway"] = true
	_bak("sallanti_ayari", o[0] < 0.09 and o[0] > 0.008 and o[1] < 0.006, "tirista acik %.3f m, kapali %.3f m" % o)


func _maliyet() -> void:
	at.birak()
	at._yerles(Vector3(-200, 0, -250), 0.0)
	pl.global_position = Vector3(-198.7, 0.05, -250)
	at.bin(true)
	for i in 5:
		at._physics_process(D)
	var fizik := func() -> void:
		at._dongu(D, 1.0, 0.1, true, false, true)
		at._oyuncuyu_tasi(D)
	var f := _olc(fizik, 60)
	var k := _olc(func() -> void: at._process(D), 60)
	_yaz("AT   parcalar (ms, en temiz dilim / orta): zemin %s, engel %s, kisiler %s, donus %s, gorunus %s, goz %s" % [
		_olc(func() -> void: at._zemin(D), 60), _olc(func() -> void: at._engel_bak(), 30), _olc(func() -> void: at._kisiler(D), 60),
		_olc(func() -> void: at._donus_acik(0.01), 60), _olc(func() -> void: at._gorunus(D), 60), _olc(func() -> void: at._oyuncuyu_tasi(D), 60)])
	at.birak()
	var d := _olc(func() -> void: at._process(D), 60)
	_bak("maliyet", f.x + k.x < 0.3, "surerken %.3f ms (fizik %.3f + kare %.3f; makine doluyken orta %.3f), inince %.3f ms" % [f.x + k.x, f.x, k.x, f.y + k.y, d.x])


## Bir çağrının süresi (ms): 20 dilimde ölçülür; x en temiz dilim (başka süreçlerin payı en az), y ortadaki dilim
func _olc(c: Callable, n: int) -> Vector2:
	var l: Array = []
	for i in 20:
		var t0 := Time.get_ticks_usec()
		for j in n:
			c.call()
		l.append((Time.get_ticks_usec() - t0) / 1000.0 / n)
	l.sort()
	return Vector2(l[0], l[10])
