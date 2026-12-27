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
