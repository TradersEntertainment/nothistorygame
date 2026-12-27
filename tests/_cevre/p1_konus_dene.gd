extends Node3D
## hud.kisiyle_konus denemesi: yolda söz akarken kişiye basılan E açık cümleyi kesmeden konuşmayı başlatıyor mu, kalan sözler
## düşüyor mu, oyuncunun işini anlatan söz kayboluyor mu, hedef ve istem geri geliyor mu.
##   SURE=235 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/p1_konus_dene.tscn
const YururSoz := preload("res://scripts/level/yurur_soz.gd")
const Serbest := preload("res://scripts/ui/serbest_soz.gd")
const UC := [["SPK_NIHAT", "D41O_N_PHOTO"], ["SPK_SAILOR", "D39O_SA_01"], ["SPK_SAILOR", "D39O_SA_02"]]
const KONUSMA := [["SPK_KADRI", "D9_K_OFFER"]]
var kotu := 0
var hud: Hud
var player: Player      # SerbestSoz bölümden bu adla okur
var kisi: Person
var _satirlar: Array = []
var _acilis := {}
var _kapanis := {}


func _ready() -> void:
	GameState.autotest = false
	var zemin := StaticBody3D.new()
	var sh := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(80, 1, 80)
	sh.shape = bs
	sh.position.y = -0.5
	zemin.add_child(sh)
	add_child(zemin)
	player = Player.new()
	add_child(player)
	hud = Hud.new()
	add_child(hud)
	hud.set_fade(0.0)
	kisi = Person.new({"coat": Color("6a5040"), "pants": Color("e8e0d0")})
	kisi.set_meta("no_talk", true)
	kisi.set_meta("spk", "SPK_KADRI")
	add_child(kisi)
	Props.interactable(kisi, "kisi", Vector3(1.2, 2.0, 1.2), Vector3(0, 1, 0))
	player.focus_changed.connect(func(id: String) -> void: hud.set_prompt("[E] Konuş" if id == "kisi" else ""))
	hud.line_shown.connect(func(k: String) -> void: _satirlar.append(k))
	await get_tree().process_frame
	await _e_ile()
	await _hedefsiz()
	await _is_sozu()
	await _satir_satir()
	await _ana_sahne()
	await _uzaklasan()
	await _yeni_hedef()
	print("P1_KONUS ", "PASS" if kotu == 0 else "FAIL")
	get_tree().quit(kotu)


func _yaz(ad: String, ok: bool, ek := "") -> void:
	kotu += 0 if ok else 1
	print("P1_KONUS %s: %s %s" % [ad, ek, "tamam" if ok else "KÖTÜ"])


func _sn(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _yerlestir() -> void:
	player.frozen = false
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(0, 0.05, 2.0)
	kisi.rotation.y = 0.0
	player.face(Vector3(0, 1.2, 0))
	_satirlar.clear()
	hud.set_prompt("")
	await _sn(0.5)
	player.odak_yenile()


func _bas_e() -> void:
	for basili: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		ev.keycode = KEY_E
		ev.pressed = basili
		Input.parse_input_event(ev)
		for i in 6:
			await get_tree().process_frame


func _sus() -> void:
	var t0 := Time.get_ticks_msec()
	while (hud.chain_busy() or hud.line_open) and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
	await _sn(0.7)


func _istem_var() -> bool:
	return hud.prompt_text() != "" and (hud._istem_zemin == null or hud._istem_zemin.visible)


## Gerçek E: yoldaşın sözü ({"is": true}) akarken kişiye basılır
func _e_ile() -> void:
	await _yerlestir()
	kisi.rotation.y = PI      # sırtı dönük
	hud.set_objective("Sınama hedefi", kisi, 1.6)
	var cumle := [0, 0]       # E'nin ve açık cümlenin bittiği an
	var acik := [false]
	var oldu := [false]
	var soz_hedefi := [""]
	var bas := func(id: String) -> void:
		if id == "kisi" and not hud.konusma_acik():
			cumle[0] = Time.get_ticks_msec()
			hud.kisiyle_konus(kisi, func() -> void:
				cumle[1] = Time.get_ticks_msec()
				acik[0] = hud.line_open or hud.chain_busy()
				await hud.soz_akisi(KONUSMA)
				soz_hedefi[0] = hud._hedef_ham
				oldu[0] = true)
	player.interacted.connect(bas)
	hud.soz_akisi(UC, {"is": true})
	await _sn(1.0)
	player.odak_yenile()
	await _sn(0.2)
	var istem := _istem_var()
	await _bas_e()
	var ilk: String = _satirlar[0] if not _satirlar.is_empty() else ""
	var saklandi := not _istem_var()
	var t0 := Time.get_ticks_msec()
	while not oldu[0] and Time.get_ticks_msec() - t0 < 30000:
		await get_tree().process_frame
	await _sn(0.4)
	player.interacted.disconnect(bas)
	_yaz("E, yolda söz akarken", istem and saklandi and oldu[0] and not acik[0] and ilk == UC[0][1] and _satirlar == [UC[0][1], KONUSMA[0][1]],
		"istem %s, basınca kalktı %s, söylenen %s, bekleme %.1f sn" % [istem, saklandi, _satirlar, (cumle[1] - cumle[0]) / 1000.0])
	_yaz("açık cümle yarıda kesilmedi", cumle[1] - cumle[0] > 900, "%.1f sn sürdü" % ((cumle[1] - cumle[0]) / 1000.0))
	_yaz("hedef", soz_hedefi[0].contains(tr("SPK_KADRI")) and hud._hedef_ham == "Sınama hedefi", "konuşurken '%s', sonra '%s'" % [soz_hedefi[0], hud._hedef_ham])
	_yaz("istem geri geldi", _istem_var(), "'%s'" % hud.prompt_text())
	var yon := kisi.global_basis.z
	_yaz("kişi oyuncuya döndü", yon.dot(Vector3(0, 0, 1)) > 0.8, "%.2f" % yon.dot(Vector3(0, 0, 1)))
	await _sus()


## Ekranda hedef yok: düşen söz işin tek anlatımı olabilir, hiçbiri düşmez
func _hedefsiz() -> void:
	await _yerlestir()
	hud.set_objective("")
	hud.soz_akisi(UC, {"is": true})
	await _sn(0.8)
	await hud.kisiyle_konus(kisi, func() -> void: await hud.soz_akisi(KONUSMA))
	_yaz("hedef yokken söz düşmez", _satirlar == [UC[0][1], UC[1][1], UC[2][1], KONUSMA[0][1]] and hud._hedef_ham == "", str(_satirlar))
	await _sus()


## İşi anlatan söz düşerse konuşmadan sonra söylenir
func _is_sozu() -> void:
	await _yerlestir()
	hud.set_objective("Sınama hedefi", kisi, 1.6)
	hud.soz_akisi(UC, {"is": true, "is_sozu": ["D39O_SA_02"]})
	await _sn(0.8)
	await hud.kisiyle_konus(kisi, func() -> void: await hud.soz_akisi(KONUSMA))
	await _sus()
	_yaz("iş sözü sonraya kalır", _satirlar == [UC[0][1], KONUSMA[0][1], "D39O_SA_02"], str(_satirlar))


## Satır satır söyleten sarmalayıcı (YururSoz): yalnız açık satır değil kalanı da düşer
func _satir_satir() -> void:
	await _yerlestir()
	hud.set_objective("Sınama hedefi", kisi, 1.6)
	var bitti := [false]
	var f := func() -> void:
		await YururSoz.oyna(hud, player, UC, null, 8.0, {"is": true})
		bitti[0] = true
	f.call()
	await _sn(0.8)
	await hud.kisiyle_konus(kisi, func() -> void: await hud.soz_akisi(KONUSMA))
	await _sus()
	_yaz("satır satır söyleyen", bitti[0] and _satirlar == [UC[0][1], KONUSMA[0][1]], str(_satirlar))


## Ana sahnenin sözü (SerbestSoz: ardından seçim gelir) düşmez
func _ana_sahne() -> void:
	await _yerlestir()
	hud.set_objective("Sınama hedefi", kisi, 1.6)
	Serbest.soyle(self, kisi, UC)
	await _sn(0.8)
	await hud.kisiyle_konus(kisi, func() -> void: await hud.soz_akisi(KONUSMA))
	await _sus()
	_yaz("ana sahnenin sözü düşmez", _satirlar == [UC[0][1], UC[1][1], UC[2][1], KONUSMA[0][1]], str(_satirlar))


## Beklerken çekip giden oyuncunun arkasından konuşulmaz; kişi yine konuşulabilir kalır
func _uzaklasan() -> void:
	await _yerlestir()
	hud.set_objective("Sınama hedefi", kisi, 1.6)
	hud.soz_akisi(UC, {"is": true})
	await _sn(0.8)
	var konustu := [false]
	var sonuc := [true]
	var f := func() -> void: sonuc[0] = await hud.kisiyle_konus(kisi, func() -> void: konustu[0] = true)
	f.call()
	await _sn(0.2)
	player.global_position = Vector3(0, 0.05, 12.0)
	await _sus()
	await _sn(0.3)
	_yaz("uzaklaşınca başlamaz", not konustu[0] and not sonuc[0] and not hud.konusma_acik() and hud._hedef_ham == "Sınama hedefi",
		"konuştu %s, hedef '%s'" % [konustu[0], hud._hedef_ham])


## Konuşma yeni hedef koyduysa eskisi üstüne yazılmaz; "hedef" verilmişse o konur
func _yeni_hedef() -> void:
	await _yerlestir()
	hud.set_objective("Eski", kisi, 1.6)
	await hud.kisiyle_konus(kisi, func() -> void: hud.set_objective("Yeni", null))
	var a := hud._hedef_ham
	hud.set_objective("Eski", kisi, 1.6)
	await hud.kisiyle_konus(kisi, func() -> void: await _sn(0.1), {"hedef": ["Verilen", kisi, 1.2]})
	_yaz("yeni hedef korunur", a == "Yeni" and hud._hedef_ham == "Verilen", "'%s', '%s'" % [a, hud._hedef_ham])
