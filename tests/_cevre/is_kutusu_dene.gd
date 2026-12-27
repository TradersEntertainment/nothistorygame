extends Node3D
## İş kutusu denemesi (Props.is_kutusu, TusSahibi): söz sürerken kişinin üstündeki kutuda E kimin, istem görünüyor mu; sonra
## gerçek talim sahnesi: "üç yol" dersi sürerken E tahta kılıcı verir, ders sonuna dek okunur.
##   N=200 SURE=235 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/is_kutusu_dene.tscn
const TusSahibiIs := preload("res://scripts/ui/tus_sahibi.gd")
var kotu := 0
var hud: Hud
var pl: Player


func _ready() -> void:
	GameState.autotest = false
	var zemin := StaticBody3D.new()
	var sh := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(60, 1, 60)
	sh.shape = bs
	sh.position.y = -0.5
	zemin.add_child(sh)
	add_child(zemin)
	pl = Player.new()
	add_child(pl)
	hud = Hud.new()
	add_child(hud)
	await get_tree().process_frame
	await _kutular()
	await _sinirli()
	await _leblebi()
	await _talim()
	print("IS_KUTUSU ", "PASS" if kotu == 0 else "FAIL")
	get_tree().quit(kotu)


func _yaz(ad: String, ok: bool, ek := "") -> void:
	kotu += 0 if ok else 1
	print("IS_KUTUSU %s: %s %s" % [ad, ek, "tamam" if ok else "KÖTÜ"])


func _kutular() -> void:
	var kisi := Person.new({"coat": Color("6a5040"), "pants": Color("e8e0d0")})
	kisi.set_meta("no_talk", true)
	add_child(kisi)
	kisi.global_position = Vector3(0, 0, 0)
	var ac := [true]
	for d: Array in [["konuşma kutusu", 0, TusSahibiIs.KONUSMA], ["iş kutusu", 1, TusSahibiIs.IS],
			["koşullu, iş", 2, TusSahibiIs.IS], ["koşullu, konuşma", 3, TusSahibiIs.KONUSMA], ["kutusuz bekleyiş", 4, TusSahibiIs.IS]]:
		var boy := Vector3(1.2, 2.0, 1.2)
		var k: StaticBody3D
		ac[0] = d[1] == 2
		match int(d[1]):
			1: k = Props.is_kutusu(kisi, "is%d" % d[1], boy, Vector3(0, 1, 0))
			2, 3: k = Props.is_kutusu(kisi, "is%d" % d[1], boy, Vector3(0, 1, 0), func() -> bool: return ac[0])
			_: k = Props.interactable(kisi, "is%d" % d[1], boy, Vector3(0, 1, 0))
		hud.tus.is_yazisi = "[E] Deneme" if d[1] == 4 else ""
		pl.frozen = false
		pl.global_position = Vector3(0, 0.05, 2.2)
		pl.face(Vector3(0, 1.2, 0))
		for i in 14:
			await get_tree().physics_frame
		hud.set_prompt("[E] Deneme")
		hud.line_open = true
		var kim: int = hud.tus._bak(Time.get_ticks_msec())[0]
		hud.tus.adim()
		hud._istem_tick(0.5)
		var gorunur: bool = hud._istem_zemin == null or hud._istem_zemin.visible
		_yaz(d[0], pl.focus_id == "is%d" % d[1] and kim == d[2] and gorunur == (d[2] == TusSahibiIs.IS),
			"odak \"%s\", E sahibi %d, istem %s" % [pl.focus_id, kim, "görünür" if gorunur else "saklı"])
		hud.line_open = false
		hud.set_prompt("")
		hud.tus.is_yazisi = ""
		k.queue_free()
		await get_tree().process_frame
	kisi.queue_free()


func _sn(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Oyuncuyu kişinin önüne koyar, ona baktırır
func _karsisina(p: Vector3, ara := 2.0, boy := 1.1) -> void:
	pl.frozen = false
	pl.global_position = p + Vector3(0, 0.05, ara)
	pl.velocity = Vector3.ZERO
	pl.face(p + Vector3(0, boy, 0))
	await _sn(0.4)


func _istem_var() -> bool:
	return hud.prompt_text() != "" and (hud._istem_zemin == null or hud._istem_zemin.visible)


func _sus_bekle() -> void:
	var t0 := Time.get_ticks_msec()
	while hud.street_busy() and Time.get_ticks_msec() - t0 < 25000:
		await get_tree().process_frame
	await _sn(0.7)      # sözü kapatan basışın payı


## Hakkı sınırlı kutu (39o'da tezkire): kişinin kendi sözünde üç E hakkı yakmaz, söz bitince bir E işi yapar, başkasının sözü engel değil
func _sinirli() -> void:
	var kisi := Person.new({"coat": Color("6a5040"), "pants": Color("e8e0d0")})
	kisi.set_meta("no_talk", true)
	kisi.set_meta("spk", "SPK_SAILOR")
	add_child(kisi)
	kisi.global_position = Vector3(0, 0, 6)
	Props.is_kutusu(kisi, "hak", Vector3(1.4, 2.0, 1.4), Vector3(0, 1, 0), Props.sinirli_is(kisi))
	var hak := [2]
	var odak := func(id: String) -> void: hud.set_prompt("[E] Göster" if id == "hak" else "")
	var bas := func(id: String) -> void:
		if id == "hak":
			hak[0] -= 1
	pl.focus_changed.connect(odak)
	pl.interacted.connect(bas)
	await _karsisina(kisi.global_position)
	hud.say_chain([["SPK_SAILOR", "D39O_SA_01"], ["SPK_TOLGA", "D39O_T_38_OK"], ["SPK_SAILOR", "D39O_SA_02"], ["SPK_SAILOR", "D39O_SA_38_OK"]])
	await _sn(0.8)
	var sakli := not _istem_var()
	for i in 3:
		await _bas_e()
		await _sn(0.5)
	_yaz("sınırlı, kendi sözünde 3 E", hak[0] == 2 and sakli and pl.focus_id == "hak", "hak %d, istem %s, söz sürüyor %s" % [hak[0], "saklı" if sakli else "görünür", hud.chain_busy()])
	await _sus_bekle()
	var gorunur := _istem_var()
	await _bas_e()
	_yaz("sınırlı, söz bitince 1 E", hak[0] == 1 and gorunur, "hak %d, istem %s" % [hak[0], "görünür" if gorunur else "saklı"])
	hud.say_chain([["SPK_NIHAT", "D41O_N_PHOTO"]])
	await _sn(0.8)
	gorunur = _istem_var()
	await _bas_e()
	_yaz("sınırlı, başkasının sözünde 1 E", hak[0] == 0 and gorunur and hud.line_open, "hak %d, istem %s" % [hak[0], "görünür" if gorunur else "saklı"])
	await _sus_bekle()
	pl.focus_changed.disconnect(odak)
	pl.interacted.disconnect(bas)
	hud.set_prompt("")
	kisi.queue_free()
	await get_tree().process_frame


## Yoldaki derviş ve ağlayan çocuk: kendi sözü sürerken basılan E leblebiyi vermez, susunca bir E verir
func _leblebi() -> void:
	GameState.bag = ["phone", "chickpeas"] as Array[String]
	pl.hand_style = "tolga"
	var k: Node3D = preload("res://scripts/acikdunya/karsilasma.gd").kur(self, {"yer": "CAMP", "donem": "siege", "bolum": "9", "gece": false})
	k.test_on = true
	for d: Array in [["dervis", "CAMP", 0.75], ["cocuk", "BYZ", 0.6]]:
		var yer := Vector3(0, 0, -8)
		k.ayarla({"yer": d[1]})
		pl.global_position = yer + Vector3(0, 0.05, 14.0 if d[0] == "cocuk" else 5.0)
		k.cagir(d[0], yer)
		var t0 := Time.get_ticks_msec()
		while (k.olay() == null or not k.olay().hazir) and Time.get_ticks_msec() - t0 < 9000:
			await get_tree().process_frame
		var once := GameState.charge("chickpeas")
		await _karsisina(yer, 1.9, d[2])
		if d[0] == "dervis":
			await _bas_e()      # ilk E: konuş
		var kim: Node3D = k.olay().v.get("c", k.olay().v.get("a"))
		t0 = Time.get_ticks_msec()
		while not hud.tus.sozu_suruyor(kim) and Time.get_ticks_msec() - t0 < 9000:
			await get_tree().process_frame
		var soyler: bool = hud.tus.sozu_suruyor(kim)
		await _sn(0.2)
		var sakli := not _istem_var()
		for i in 3:
			await _bas_e()
			await _sn(0.15)
		_yaz(d[0] + ", kendi sözünde 3 E", soyler and sakli and GameState.charge("chickpeas") == once, "söylüyor %s, istem %s, avuç %d → %d, odak %s" % [soyler,
			"saklı" if sakli else "görünür", once, GameState.charge("chickpeas"), pl.focus_id])
		await _sus_bekle()
		await _sn(0.5)
		var gorunur := _istem_var()
		var susunca := GameState.charge("chickpeas")
		await _bas_e()
		await _sn(0.3)
		_yaz(d[0] + ", susunca 1 E", gorunur and susunca == once and GameState.charge("chickpeas") == once - 1, "istem %s, avuç %d → %d" % [
			"görünür" if gorunur else "saklı", susunca, GameState.charge("chickpeas")])
		await _sus_bekle()
		k.temizle()
	k.queue_free()


## Talim: Hızır kılıcı getirirken Turgut "üç yol" dersini anlatır. E basılınca kılıç gelir, ders kesilmez.
func _talim() -> void:
	var yard := TrainingYard.new("O")
	add_child(yard)
	yard.global_position = Vector3(0, 0, -100)
	zemin_yap(yard.global_position)
	yard.make_kukla("O")
	var hoca := Person.new({"coat": Color("b3262d"), "pants": Color("b3262d"), "hat": "bork"})
	hoca.set_meta("spk", "SPK_AZAPBASI")
	add_child(hoca)
	hoca.global_position = yard.at(Vector3(-1.0, 0, 6.0))
	var hizir := Duelist.new({"coat": Color("6a1f2a"), "pants": Color("3a2a22"), "hat": "azap", "mustache": true}, "kilij", 0.4, true)
	hizir.drill = true
	add_child(hizir)
	hizir.global_position = yard.at(Drill.SEHPA_ONU)
	pl.global_position = yard.at(Vector3(0.0, 0.05, 4.0))
	var dr := Drill.new()
	add_child(dr)
	dr.setup(self, hud, pl, yard, "D41O", "kilij")
	dr.teacher = hoca
	dr.teacher_spk = "SPK_AZAPBASI"
	dr.partner = hizir
	dr.partner_spk = "SPK_AZAP"
	# Ölçü: dersin kendi boyu (hiç tuşa basılmadan)
	var t0 := Time.get_ticks_msec()
	await hud.say_chain([["SPK_AZAPBASI", "D41O_H_03"]])
	var boy := (Time.get_ticks_msec() - t0) / 1000.0
	_yaz("ders tuşsuz", boy > 7.0, "%.1f sn" % boy)
	dr.kilic_getir()
	var bekle := 0.0
	while pl.focus_id != "talim_kilic" and bekle < 15.0:
		pl.face(hizir.global_position + Vector3(0, 1.2, 0))
		await get_tree().process_frame
		bekle += get_process_delta_time()
	var bitti := [false, 0.0]
	t0 = Time.get_ticks_msec()
	_ders(bitti, t0)
	await get_tree().create_timer(1.5).timeout
	pl.face(hizir.global_position + Vector3(0, 1.2, 0))
	await get_tree().create_timer(0.3).timeout
	var gorunur: bool = hud._istem_zemin != null and hud._istem_zemin.visible and hud.prompt_text() != ""
	_yaz("istem ders sürerken", gorunur and hud.line_open, "\"%s\" %s" % [hud.prompt_text(), "görünür" if gorunur else "saklı"])
	await _bas_e()
	var gecen := (Time.get_ticks_msec() - t0) / 1000.0
	_yaz("E bir kez", dr.kilic_elde and hud.line_open and not bitti[0], "%.1f. sn: kılıç elde %s, ders sürüyor %s" % [gecen, dr.kilic_elde, hud.line_open])
	while not bitti[0] and Time.get_ticks_msec() - t0 < 25000:
		await get_tree().process_frame
	_yaz("ders sonuna dek", bitti[0] and absf(float(bitti[1]) - boy) < 0.8, "%.1f sn (tuşsuz %.1f)" % [bitti[1], boy])


func _ders(bitti: Array, t0: int) -> void:
	await hud.say_chain([["SPK_AZAPBASI", "D41O_H_03"]])
	bitti[1] = (Time.get_ticks_msec() - t0) / 1000.0
	bitti[0] = true


func _bas_e() -> void:
	for basili: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.physical_keycode = KEY_E
		ev.keycode = KEY_E
		ev.pressed = basili
		Input.parse_input_event(ev)
		for i in 6:
			await get_tree().process_frame


func zemin_yap(yer: Vector3) -> void:
	var z := StaticBody3D.new()
	var sh := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(60, 1, 60)
	sh.shape = bs
	sh.position.y = -0.5
	z.add_child(sh)
	add_child(z)
	z.global_position = yer
