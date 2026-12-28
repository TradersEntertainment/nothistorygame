extends Node3D
## Ortak parçalar tek açılışta: TespitCam süresi, BalanceMeter.yurut, hud.sec_soz/bark_sec, hud.e_bekle, Yakalanma, VarisIsi.
##   SURE=235 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/p1_parca_dene.tscn
const Yakalanma := preload("res://scripts/level/yakalanma.gd")
const VarisIsi := preload("res://scripts/combat/varis_isi.gd")
const BattleExtras := preload("res://scripts/level/battle_extras.gd")
const Tirman := preload("res://scripts/npc/climb_anim.gd")
var kotu := 0
var hud: Hud
var player: Player


func _ready() -> void:
	GameState.autotest = false
	_kutu(Vector3(0, -0.5, 0), Vector3(200, 1, 200))
	player = Player.new()
	add_child(player)
	hud = Hud.new()
	add_child(hud)
	hud.set_fade(0.0)      # yeni Hud kararmış açılır: bölüm açar
	await _sn(0.6)
	_denge()
	await _soz_sec()
	await _kamera()
	await _e_bekle()
	await _yakala()
	await _varis()
	print("P1_PARCA ", "PASS" if kotu == 0 else "FAIL")
	get_tree().quit(kotu)


func _yaz(ad: String, ok: bool, ek := "") -> void:
	kotu += 0 if ok else 1
	print("P1_PARCA %s: %s %s" % [ad, ek, "tamam" if ok else "KÖTÜ"])


func _sn(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _kutu(yer: Vector3, boy: Vector3) -> void:
	var b := StaticBody3D.new()
	var s := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = boy
	s.shape = k
	b.add_child(s)
	add_child(b)
	b.position = yer


func _tus(kod: Key, basili: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = kod
	ev.keycode = kod
	ev.pressed = basili
	Input.parse_input_event(ev)


func _denge() -> void:
	var eski := BalanceMeter.olc(func(t: float) -> float: return sin(t * 2.1) * 0.4, 0.0)      # kaçış yok: 38o, 31o
	var yeni := BalanceMeter.olc(func(t: float) -> float: return sin(t * 2.1) * 0.4)
	_yaz("denge, kaçış yokken tuşsuz düşmez", eski[0] == INF, "%s" % [eski])
	_yaz("denge, kaçışla tuşsuz düşer, botla durur", yeni[0] < 20.0 and yeni[1] < 0.6, "tuşsuz %.1f sn, botla en çok %.2f" % yeni)
	var m := BalanceMeter.new()
	var dustu := false
	for i in 60 * 30:
		if m.yurut(0.1, 0.0, 1.0 / 60.0):
			dustu = true
			break
	_yaz("denge, yurut", dustu and absf(m.value) >= 1.0)
	m.free()


func _soz_sec() -> void:
	var l := ["D5_V_1", "D5_V_3", "D5_V_4"]
	var a: Array = []
	for i in 3:
		a.append(hud.sec_soz(l, {"sirayla": true}))
	var tekrar := false
	var son: String = a[2]
	for i in 12:
		var k := hud.sec_soz(l)
		tekrar = tekrar or k == son
		son = k
	_yaz("söz seçici", a == l and not tekrar, "ilk tur %s, sonra üst üste tekrar %s" % [a, tekrar])
	var b: Array = []
	for i in 3:
		b.append(hud.sec_soz(["D5_V_2", "D9_K_OFFER"], {"bir_kez": true, "sirayla": true}))
	_yaz("söz seçici, birer kez", b == ["D5_V_2", "D9_K_OFFER", ""], str(b))


func _kamera() -> void:
	var hedef := Node3D.new()
	add_child(hedef)
	hedef.global_position = Vector3(0, 1.5, 30)      # arkada: kadraja girmez
	player.global_position = Vector3(0, 0.05, 0)
	player.face(Vector3(0, 1.5, -10))
	hud.set_objective("Kareyi çek", hedef, 0.4)
	var c := TespitCam.kur(self, hedef, "siege_test", {"sure": 3.0})
	await _sn(0.3)
	var ilk := hud._hedef_ham
	await _sn(1.6)
	var ara := hud._hedef_ham
	hud.set_objective("Yeni yazı", hedef, 0.4)      # bölüm hedefi yeniden yazarsa sayaç ona eklenir
	await _sn(0.2)
	var yeni := hud._hedef_ham
	var yol := await c.bekle()
	_yaz("kamera, geri sayım görünür", ilk == "Kareyi çek  ·  3" and ara == "Kareyi çek  ·  2" and yeni.begins_with("Yeni yazı  ·  "), "'%s', '%s', '%s'" % [ilk, ara, yeni])
	_yaz("kamera, süre dolunca", yol == "" and hud._hedef_ham == "Yeni yazı", "yol '%s', hedef '%s'" % [yol, hud._hedef_ham])
	hud.set_objective("Kareyi çek", hedef, 0.4)
	c = TespitCam.kur(self, hedef, "siege_test")
	await _sn(4.0)
	_yaz("kamera, süresiz", c.active and not c.doldu and not c.done and hud._hedef_ham == "Kareyi çek" and c.kalan() == INF)
	c.stop()
	c.queue_free()
	hud.set_objective("")
	hedef.queue_free()


func _e_bekle() -> void:
	var hatirladi := [0]
	var sonuc := [null]
	var f := func() -> void: sonuc[0] = await hud.e_bekle("[E] Oku", {"sn": 1.0, "hatirla": func() -> void: hatirladi[0] += 1})
	f.call()
	await _sn(4.2)      # 1 sn ve ardından 2 sn sonra: iki hatırlatma; kendi kendine geçmez
	var durdu: bool = sonuc[0] == null and hud.prompt_text() != ""
	_tus(KEY_E, true)
	await _sn(0.15)
	_tus(KEY_E, false)
	await _sn(0.1)
	_yaz("E'yi bekle", durdu and hatirladi[0] == 2 and sonuc[0] == true and hud.prompt_text() == "", "hatırlatma %d, sonuç %s" % [hatirladi[0], sonuc[0]])
	var ac := [true]
	sonuc[0] = null
	var g := func() -> void: sonuc[0] = await hud.e_bekle("[E] Oku", {"surer": func() -> bool: return ac[0]})
	g.call()
	await _sn(0.3)
	ac[0] = false
	await _sn(0.2)
	_yaz("E'yi bekle, iş kapanınca", sonuc[0] == false and hud.prompt_text() == "")


func _yakala() -> void:
	var asker := Soldier.new(Color("b3262d"), "stand", "azap")
	add_child(asker)
	asker.global_position = Vector3(3, 0, -9)
	# Kısa yol: kararmadan yürüyerek
	player.global_position = Vector3(0, 0.05, -8)
	var karardi := [false]
	var goz := [0, 0, 0.0, 0]      # yürürken geçen kare, tutanın kadrajda olduğu kare, en yakın uzaklık, tutuş karesi
	goz[2] = INF
	var izle := func() -> void:
		while karardi.size() == 1:
			karardi[0] = karardi[0] or hud.is_faded()
			if is_instance_valid(asker) and (asker.has_meta("grip_tw") or asker.rig.lock > 0):      # bilekten tutar; el görünmüyorsa koluna uzanır
				goz[3] += 1
			if is_instance_valid(asker) and Vector2(player.velocity.x, player.velocity.z).length() > 0.5:
				var k := player.camera.global_transform.affine_inverse() * (asker.global_position + Vector3(0, 1.4, 0))
				goz[0] += 1
				if k.z < 0.0 and absf(rad_to_deg(atan2(k.x, -k.z))) < 48.0:
					goz[1] += 1
				goz[2] = minf(goz[2], Vector2(k.x, k.z).length())
			await get_tree().process_frame
	izle.call()
	var s: String = await Yakalanma.geri(self, Vector3(0, 0, 0), {"tutan": asker, "bak": Vector3(0, 0, -8)})
	_yaz("yakalanma, kısa yol", s == "yurudu" and not karardi[0] and player.global_position.distance_to(Vector3.ZERO) < 1.0 and not player.frozen,
		"%s, kararma %s, yer %s" % [s, karardi[0], player.global_position.snapped(Vector3.ONE * 0.1)])
	_yaz("yakalanma, tutan görünür", goz[3] > 5 and goz[0] > 20 and goz[1] > goz[0] * 0.7 and goz[2] > 0.55,
		"tutuş %d kare, yürürken %d karenin %d'inde kadrajda, en yakın %.2f m" % [goz[3], goz[0], goz[1], goz[2]])
	# Uzun yol: geçilen son durak
	player.global_position = Vector3(0, 0.05, -60)
	asker.global_position = Vector3(2, 0, -60)
	s = await Yakalanma.geri(self, Vector3(0, 0, 0), {"tutan": asker, "duraklar": [Vector3(0, 0, -15), Vector3(0, 0, -38), Vector3(0, 0, -80)]})
	_yaz("yakalanma, uzun yol", s == "durak" and karardi[0] and player.global_position.distance_to(Vector3(0, 0, -38)) < 0.6 and not hud.is_faded() and not player.frozen,
		"%s, yer %s" % [s, player.global_position.snapped(Vector3.ONE * 0.1)])
	_yaz("yakalanma, duraksız ortası", Yakalanma.durak(Vector3(0, 0, -60), Vector3.ZERO, []) == Vector3(0, 0, -30))
	karardi.append(true)
	player.global_position = Vector3(0, 0.05, -4)
	await Yakalanma.it(self, Vector3(0, 0, -5), 2.5)
	_yaz("yakalanma, geri itme", absf(player.global_position.z + 1.5) < 0.6, str(player.global_position.snapped(Vector3.ONE * 0.1)))
	asker.queue_free()


func _varis() -> void:
	player.global_position = Vector3(0, 0.05, 14)
	var bak := Vector3(0, 0, -20)
	var hepsi: Array = []
	for i in 4:
		var a: Node3D
		if i == 0:
			a = Person.new({"coat": Color("6a5040"), "pants": Color("e8e0d0")})
			add_child(a)
			BattleExtras.arm_shield(a, Color("8a2b22"), true)
		else:
			a = Soldier.new(Color("b3262d"), "stand", "azap")
			add_child(a)
		a.global_position = Vector3(-6 + i * 3, 0, 0)
		hepsi.append(a)
	var m := Ladder.new(5.0, 15.0)
	add_child(m)
	m.global_position = Vector3(3, 0, -4)
	var isler: Array = VarisIsi.dagit(hepsi, ["kalkan", "siper", "ok", "tirman"], {"bak": bak, "oyuncu": player, "merdivenler": [m],
		"siner": Vector2(1.0, 1.5), "bakar": Vector2(0.6, 0.9), "hedefler": [Vector3(0, 6, -18)]})
	var gordu := {"kalkan": false, "comeldi": false, "dogruldu": false, "nisan": false, "cikti": 0.0, "atildi": false, "yatti": false, "kalkti": false}
	isler[3].atildi.connect(func(_k: Node3D) -> void: gordu["atildi"] = true)
	var t := 0.0
	var el := INF      # eli boş çömelenin elleri başına ne kadar yaklaştı (uzaktaki el)
	while t < 32.0 and not (gordu["kalkti"] and gordu["nisan"] and gordu["dogruldu"] and isler[2].sayi > 0 and isler[2]._nisanci.atis > 0):
		await get_tree().process_frame
		t += get_process_delta_time()
		gordu["kalkan"] = gordu["kalkan"] or hepsi[0].rig.shield_up > 0
		if hepsi[1].rig.activity == "crouch":
			gordu["comeldi"] = true
			var bas: Vector3 = hepsi[1].rig.head.global_position + Vector3(0, 0.12, 0)
			el = minf(el, maxf(bas.distance_to(hepsi[1].rig.elbow_l.to_global(Vector3(0, -0.27, 0))),
				bas.distance_to(hepsi[1].rig.elbow_r.to_global(Vector3(0, -0.27, 0)))))
		elif gordu["comeldi"] and hepsi[1].rig.activity == "":
			gordu["dogruldu"] = true
		gordu["nisan"] = gordu["nisan"] or hepsi[2].rig.activity == "aim"
		gordu["atis"] = isler[2]._nisanci.atis
		gordu["cikti"] = maxf(gordu["cikti"], hepsi[3].global_position.y)
		if gordu["atildi"] and hepsi[3].rotation.x < -1.2 and hepsi[3].global_position.y < 0.2:
			gordu["yatti"] = true
		if gordu["yatti"] and absf(hepsi[3].rotation.x) < 0.05:
			gordu["kalkti"] = true
	_yaz("varış işi", gordu["atis"] > 0 and gordu["kalkan"] and gordu["comeldi"] and gordu["dogruldu"] and gordu["nisan"] and gordu["cikti"] > 1.8 and gordu["atildi"] and gordu["yatti"] and gordu["kalkti"],
		"%s %.1f sn" % [gordu, t])
	_yaz("varış işi, eli boş olan başını örter", el < 0.28, "eller başa %.2f m" % el)
	var yon: float = hepsi[1].global_basis.z.dot((bak - hepsi[1].global_position).normalized())
	for v in isler:
		if is_instance_valid(v):
			v.dur()
	await _sn(3.0)
	var ayakta := true
	for a: Node3D in hepsi:
		ayakta = ayakta and a.rig.activity == "" and a.rig.poz_ek.is_empty() and a.rig.shield_up == 0 and absf(a.rotation.x) < 0.05 and a.global_position.y < 0.2 and a.get_node_or_null("VarisIsi") == null
	_yaz("varış işi, bırakınca hepsi ayakta", ayakta and yon > 0.8, "yön %.2f, %s" % [yon, hepsi.map(func(a: Node3D) -> String: return "%s/%d/%.1f" % [a.rig.activity, a.rig.shield_up, a.global_position.y])])
