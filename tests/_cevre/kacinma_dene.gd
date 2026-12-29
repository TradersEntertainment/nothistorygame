extends Node3D
## KAÇINMA mantık denemesi (görüntüsüz): bash C:/oyun/arac/bassiz.sh res://tests/_cevre/kacinma_dene.tscn [his|kenar|tirman|kapali|hiz|bot|duello|kare|nan|dost|muhafiz|yarim]
## Düz alan, kenarlı sahanlık, duvar; gerçek Player, Hud, Duel, Trespass; tuşlar gerçekten basılır. Satırlar: KACIN …; sonuç KACINMADENE PASS/FAIL.
var hud: Hud
var player: Player
var _hata := 0


func _ready() -> void:
	GameState.autotest = false
	seed(1453)
	_kutu(Vector3(0, -0.5, 0), Vector3(200, 1, 200))
	_kutu(Vector3(60, 2.0, 0), Vector3(6, 4, 12))            # üstü y=4: kenarlı sahanlık (sur yolu), x 57..63
	_kutu(Vector3(30.0, 1.5, 0), Vector3(0.6, 3, 12))        # duvar: yüzü x=29.7
	for i in 6:                                              # basamaklar: aşağı doğru +x yönünde, 0,28 m derin, 0,18 m yüksek
		_kutu(Vector3(-40.0 - i * 0.28, 0.09 + i * 0.09, 0), Vector3(0.28, 0.18 * (i + 1), 6))
	_kutu(Vector3(-43.0, 0.54, 0), Vector3(3.04, 1.08, 6))
	_kutu(Vector3(60, 0.45, 30), Vector3(4, 0.9, 6))         # alçak seki: üstü y=0,9, kenarı x=62
	_kutu(Vector3(100, 1.5, 0), Vector3(4, 3, 4))            # tırmanılacak duvar: x 98..102, z −2..2, üstü y=3
	hud = Hud.new()
	add_child(hud)
	hud.set_fade(0.0)
	player = Player.new()
	add_child(player)
	player.global_position = Vector3(0, 0.05, 0)
	get_tree().current_scene = self
	_kos.call_deferred()


func _kutu(yer: Vector3, boy: Vector3) -> StaticBody3D:
	var s := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = boy
	c.shape = b
	var m := MeshInstance3D.new()      # Duelist yalnız görünen zemini zemin sayar (yoksa ilk darbede "kenardan düşer")
	var bm := BoxMesh.new()
	bm.size = boy
	m.mesh = bm
	s.add_child(m)
	s.add_child(c)
	add_child(s)
	s.global_position = yer
	return s


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, false).timeout


func _bak(ad: String, dogru: bool, not_ := "") -> void:
	print("KACIN %s %s %s" % ["ok  " if dogru else "HATA", ad, not_])
	_hata += int(not dogru)


func _birak() -> void:
	for a in ["move_left", "move_right", "move_forward", "move_back", "jump", "sprint", "sword_block", "sword_attack"]:
		Input.action_release(a)


func _koy(yer: Vector3, yaw := 0.0) -> void:
	_birak()
	player.global_position = yer
	player.rotation.y = yaw
	player.velocity = Vector3.ZERO
	player.hp = Player.MAX_HP
	player.kacinma.birak()
	player.kacinma._bekle = 0.0
	player.kacinma._tampon = 0.0
	player.kacinma._kenar = 0.0
	for i in 12:
		await get_tree().physics_frame


## Tuşları basar, bir fizik adımı Boşluk; bitene dek ölçer. {yol, sure, hava, tepe, inis_yerde, basladi, bitis_hiz, en_hiz, en_az_y, yatis}
func _at(tuslar: Array, birak_sn := 9.0, bekle_sn := 0.9) -> Dictionary:
	var k: RefCounted = player.kacinma
	for a: Array in tuslar:
		Input.action_press(a[0], a[1])
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ilk := player.global_position
	var sayi: int = k.sayi
	var o := {"yol": 0.0, "sure": 0.0, "hava": 0.0, "tepe": 0.0, "basladi": false, "bitis_hiz": -1.0, "en_hiz": 0.0, "en_az_y": INF, "yatis": 0.0, "inis_yerde": false, "inis_t": -1.0, "zipladi": false}
	Input.action_press("jump")
	var t := 0.0
	var atti := false
	var birakti := false
	while t < bekle_sn:
		await get_tree().physics_frame
		t += get_physics_process_delta_time()
		if t > 0.04 and Input.is_action_pressed("jump"):
			Input.action_release("jump")
		if not birakti and t > birak_sn:
			birakti = true
			for a: Array in tuslar:
				Input.action_release(a[0])
		if k.sayi > sayi and not atti:
			atti = true
			o["basladi"] = true
			ilk = player.global_position
			o["t0"] = t
		o["en_az_y"] = minf(o["en_az_y"], player.global_position.y)
		o["tepe"] = maxf(o["tepe"], player.global_position.y - ilk.y)
		o["yatis"] = maxf(o["yatis"], absf(rad_to_deg(player.camera.rotation.z)))
		if not player.is_on_floor():
			o["hava"] += get_physics_process_delta_time()
		if player.velocity.y > 3.0:
			o["zipladi"] = true
		if atti and o["bitis_hiz"] < 0.0:
			o["en_hiz"] = maxf(o["en_hiz"], Vector2(player.velocity.x, player.velocity.z).length())
			if not k._inis_var and o["inis_t"] < 0.0:
				o["inis_t"] = t - float(o["t0"])
				o["inis_yerde"] = player.is_on_floor()
			if k.t < 0.0:
				o["bitis_hiz"] = Vector2(player.velocity.x, player.velocity.z).length()
				o["sure"] = t - float(o["t0"])
				o["yol"] = Vector2(player.global_position.x - ilk.x, player.global_position.z - ilk.z).length()
	o["son"] = Vector2(player.global_position.x - ilk.x, player.global_position.z - ilk.z).length()
	_birak()
	return o


func _yaz(o: Dictionary) -> String:
	return "yol=%.2f sure=%.2f hava=%.2f tepe=%.2f inis_t=%.2f bitis_hiz=%.1f en_hiz=%.1f yatis=%.1f" % [o["yol"], o["sure"], o["hava"], o["tepe"], o["inis_t"], o["bitis_hiz"], o["en_hiz"], o["yatis"]]


func _kos() -> void:
	await _bekle(1.0)
	player.frozen = false
	var ne := OS.get_cmdline_user_args()
	Engine.time_scale = 3.0
	Engine.physics_ticks_per_second = 180          # adım yine 1/60 sn
	for ad: String in ["his", "kenar", "tirman", "kapali", "hiz", "bot", "duello", "kare", "nan", "dost", "muhafiz", "yarim"]:
		if (ne.is_empty() or ad in ne) and has_method("_" + ad):
			await call("_" + ad)
			_birak()
	print("KACINMADENE %s hata=%d" % ["PASS" if _hata == 0 else "FAIL", _hata])
	get_tree().quit(0 if _hata == 0 else 1)


# ---------------------------------------------------------------- his: yol, süre, iniş, bağlanma

func _his() -> void:
	for a: String in ["move_left", "move_right", "move_back"]:
		await _koy(Vector3(0, 0.05, 0))
		var o := await _at([[a, 1.0]])
		_bak("basili " + a, o["basladi"] and absf(o["yol"] - 2.1) < 0.12 and o["inis_yerde"] and o["bitis_hiz"] > 2.8 and not o["zipladi"], _yaz(o))
		await _koy(Vector3(0, 0.05, 0))
		o = await _at([[a, 1.0]], 0.1)
		_bak("birakinca " + a, o["basladi"] and absf(o["yol"] - 2.0) < 0.12 and o["son"] < 2.2 and o["inis_yerde"], _yaz(o) + " son=%.2f" % o["son"])
	await _koy(Vector3(0, 0.05, 0))
	var c := await _at([["move_left", 0.9], ["move_forward", 0.1]])
	_bak("cubuk hafif ileri: atilir", c["basladi"] and not c["zipladi"], _yaz(c))
	await _koy(Vector3(0, 0.05, 0))
	c = await _at([["move_left", 0.8], ["move_forward", 0.5]])
	_bak("cubuk ileri: ziplar", not c["basladi"] and c["zipladi"], _yaz(c))
	await _koy(Vector3(0, 0.05, 0))
	c = await _at([["move_forward", 1.0], ["sprint", 1.0]])
	_bak("W: bugunku ziplama", not c["basladi"] and c["zipladi"] and absf(c["tepe"] - 0.7) < 0.05, "tepe=%.2f hava=%.2f" % [c["tepe"], c["hava"]])
	await _koy(Vector3(0, 0.05, 0))
	c = await _at([])
	_bak("bos: bugunku ziplama", not c["basladi"] and c["zipladi"], "tepe=%.2f" % c["tepe"])


# ---------------------------------------------------------------- kenar, duvar, basamak

func _kenar() -> void:
	for tehdit: bool in [false, true]:
		player.dive_ready = 1 if tehdit else 0
		for uz: float in [0.35, 0.5, 1.0, 1.5, 2.0, 2.6]:
			await _koy(Vector3(63.0 - uz, 4.05, 0))
			var o := await _at([["move_right", 1.0]], 0.35)
			var dustu: bool = o["en_az_y"] < 3.7
			_bak("kenara %.2f %s" % [uz, "nisan" if tehdit else "serbest"], not dustu and not o["zipladi"] and o["basladi"] == (uz > 0.8),
				"atildi=%s yol=%.2f zipladi=%s dustu=%s kalan=%.2f" % [o["basladi"], o["yol"], o["zipladi"], dustu, 63.0 - player.global_position.x])
		for uz: float in [0.4, 0.8, 1.3, 2.0]:
			await _koy(Vector3(29.7 - uz, 0.05, 0))
			var o := await _at([["move_right", 1.0]], 0.35)
			_bak("duvara %.2f %s" % [uz, "nisan" if tehdit else "serbest"], player.global_position.x < 29.45 and (uz < 0.95) == (not o["basladi"]), "atildi=%s yol=%.2f x=%.2f" % [o["basladi"], o["yol"], player.global_position.x])
	player.dive_ready = 0
	# Yönü basılı tutup Boşluk'a art arda basan (saniyede 6) kenardan düşmez; ileri basıp zıplayan atlar
	for u: Array in [[0.35, 10], [0.9, 10], [1.5, 10], [2.2, 10], [0.9, 24], [1.5, 32]]:      # [uzaklık, basışlar arası adım (60 = 1 sn)]
		var uz: float = u[0]
		await _koy(Vector3(63.0 - uz, 4.05, 0))
		Input.action_press("move_right")
		var en_az := INF
		for i in 300:
			if i % int(u[1]) == 0:
				Input.action_press("jump")
			elif i % int(u[1]) == 6:
				Input.action_release("jump")
			await get_tree().physics_frame
			en_az = minf(en_az, player.global_position.y)
		_birak()
		_bak("kenara %.2f art arda basan (%.2f sn)" % [uz, int(u[1]) / 60.0], en_az > 3.9, "en_az_y=%.2f kalan=%.2f" % [en_az, 63.0 - player.global_position.x])
	await _koy(Vector3(62.4, 4.05, 0), -PI * 0.5)
	var w := await _at([["move_forward", 1.0]], 0.5, 1.8)
	_bak("kenardan ileri ziplayan atlar", w["zipladi"] and w["en_az_y"] < 3.0, _yaz(w))
	await _koy(Vector3(61.6, 0.95, 30))
	w = await _at([["move_right", 1.0]], 0.5, 1.8)
	_bak("alcak sekiden yana ziplayip iner", w["zipladi"] and player.global_position.y < 0.2, _yaz(w))
	await _koy(Vector3(-42.2, 1.15, 0))
	var b := await _at([["move_right", 1.0]], 0.35)
	_bak("basamaktan asagi", b["basladi"] and b["yol"] > 1.9 and player.global_position.y > -0.1, _yaz(b) + " engel=" + player.kacinma.engel)
	await _koy(Vector3(-39.0, 0.05, 0))
	b = await _at([["move_left", 1.0]], 0.35)
	_bak("basamaga dogru", not player.global_position.is_equal_approx(Vector3.ZERO) and player.is_on_floor(), _yaz(b) + " y=%.2f" % player.global_position.y)


# ---------------------------------------------------------------- atılırken duvara tutunma: atılma biter, kamera doğrulur, damda kaymaz

func _tirman() -> void:
	player.enable_climb()
	for kip: String in ["W", "tik"]:
		await _koy(Vector3(97.35, 0.05, 2.5), -PI * 0.5)      # yüzü duvara, ucunun yarım metre dışında: sola atılınca önüne duvar girer
		player.held = 0
		player.hands_free = true
		var s0: int = player.kacinma.sayi
		Input.action_press("move_left")
		await get_tree().physics_frame
		Input.action_press("jump")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("jump")
		var t := 0.0
		var tuttu := -1.0
		var ust_z := INF
		var kayma := 0.0
		var yatis := 0.0
		var suren := false
		while t < 3.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			if t > 0.13 and tuttu < 0.0:
				Input.action_release("move_left")
				Input.action_press("move_forward" if kip == "W" else "kick")
			if t > 0.3:
				Input.action_release("kick")
			if player.traversal.state != "":
				if tuttu < 0.0:
					tuttu = t
				suren = suren or (t > tuttu + 0.05 and player.diving())
			if tuttu >= 0.0 and t > tuttu + 0.5:
				yatis = maxf(yatis, absf(rad_to_deg(player.camera.rotation.z)))
			if tuttu >= 0.0 and player.traversal.state == "" and player.global_position.y > 2.9:
				Input.action_release("move_forward")
				if ust_z == INF:
					ust_z = player.global_position.z
				kayma = maxf(kayma, absf(player.global_position.z - ust_z))
		_birak()
		Input.action_release("kick")
		_bak("atilirken tutunma " + kip, player.kacinma.sayi > s0 and tuttu > 0.0 and not suren and yatis < 1.5 and (kip == "tik" or (ust_z != INF and kayma < 0.15)),
			"tuttu=%.2f suren=%s yatis=%.1f damda=%s kayma=%.2f" % [tuttu, suren, yatis, ust_z != INF, kayma])
		player.traversal.cancel()
		await _bekle(0.5)
	player.can_climb = false


# ---------------------------------------------------------------- atılmanın kapalı olduğu yerler

func _kapali() -> void:
	var yok := func(ad: String) -> void:
		var o := await _at([["move_right", 1.0]], 0.3, 0.5)
		_bak("kapali: " + ad, not o["basladi"], "zipladi=%s" % o["zipladi"])
	await _koy(Vector3(0, 0.05, 0))
	player.frozen = true
	await yok.call("donuk")
	player.frozen = false
	await _koy(Vector3(0, 0.05, 0))
	player.pinned = true
	await yok.call("sabit (at, kayik)")
	player.pinned = false
	await _koy(Vector3(0, 0.05, 0))
	player.is_down = true
	await yok.call("yerde")
	player.is_down = false
	await _koy(Vector3(0, 0.05, 0))
	player.ritim_tusu = true
	await yok.call("ritim")
	player.ritim_tusu = false
	await _koy(Vector3(0, 0.05, 0))
	player.hiz_ver("omuz", 0.55)
	await yok.call("sirtta yarali")
	player.hiz_al("omuz")
	await _koy(Vector3(0, 0.05, 0))
	player._both_r = Vector3(0.2, 1.0, 0)
	await yok.call("iki elli yuk")
	player._both_r = Vector3.INF
	await _koy(Vector3(0, 0.05, 0))
	player.move_mode = "script"
	await yok.call("bolum yurutuyor")
	player.move_mode = "walk"
	await _koy(Vector3(0, 0.05, 0))
	player.kacinma.acik = false
	await yok.call("acik=false")
	player.kacinma.acik = true
	await _koy(Vector3(0, 0.05, 0))
	player.free_hold = Vector3(-0.2, -0.2, -0.4)
	var o := await _at([["move_right", 1.0]], 0.3)
	_bak("tek yuk: kisa adim", o["basladi"] and absf(o["yol"] - 1.1) < 0.12, _yaz(o))
	player.free_hold = Vector3.INF
	GameState.settings["sway"] = false
	await _koy(Vector3(0, 0.05, 0))
	o = await _at([["move_right", 1.0]], 0.3)
	_bak("sallanma kapali: yatis yok", o["basladi"] and o["yatis"] < 1.6, _yaz(o))
	GameState.settings["sway"] = true


# ---------------------------------------------------------------- art arda atılma koşudan hızlı değil

func _hiz() -> void:
	for a: Array in [["move_right"], ["move_right", "sprint"]]:
		await _koy(Vector3(-20, 0.05, 40))
		for k: String in a:
			Input.action_press(k)
		var ilk := player.global_position
		var s0: int = player.kacinma.sayi
		var t := 0.0
		while t < 9.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			if Engine.get_physics_frames() % 6 == 0:
				Input.action_press("jump")
			elif Engine.get_physics_frames() % 6 == 3:
				Input.action_release("jump")
		var v := (player.global_position.x - ilk.x) / t
		_bak("art arda %s" % "+".join(a), v < Player.RUN + 0.15, "hiz=%.2f atilma=%d" % [v, player.kacinma.sayi - s0])


# ---------------------------------------------------------------- bot: Boşluk + A bugünkü zıplama

func _bot() -> void:
	GameState.autotest = true
	await _koy(Vector3(0, 0.05, 0))
	await _bekle(0.5)
	var o := await _at([["move_left", 1.0]])
	_bak("botta ziplama", not o["basladi"] and o["zipladi"], "tepe=%.2f" % o["tepe"])
	player.dive_ready = 1
	await _koy(Vector3(0, 0.05, 0))
	o = await _at([["move_left", 1.0]])
	_bak("botta nisan altinda atilma", o["basladi"], _yaz(o))
	player.dive_ready = 0
	GameState.autotest = false


# ---------------------------------------------------------------- düello

func _rakip(yer: Vector3, duel: Duel) -> Duelist:
	var f := StoryDuel.make(self, player, {"pos": yer, "look": {"coat": Color("5a6a7a"), "hat": "helmet"}, "blade": "spathion", "hp": 4000.0}, 0.3)
	duel.start(player, [f] as Array[Duelist], "kilij")
	f._think = 99.0
	return f


## Rakip kolunu kaldırır; darbeye `once` sn kala A/D/S + Boşluk. {vurdu, kacti, can, dayanik, yol}
func _darbe(duel: Duel, f: Duelist, once: float, tus: String, ara := Callable(), vur := false) -> Dictionary:
	await _koy(Vector3(-60, 0.05, 40))
	player.face(Vector3(-60, 1.5, 30))
	f.global_position = Vector3(-60, 0, 37.9)
	f.state = Duelist.St.IDLE
	f._think = 99.0
	duel.stamina = 100.0
	duel.pstate = Duel.P.IDLE
	await _bekle(0.25)
	var v0 := duel.hits_taken
	var k0 := duel.kacislar
	var hp0 := f.hp
	f._start_attack()
	f._feint = false
	f.windup_time = 0.9
	while f.time_to_impact() > once:
		await get_tree().process_frame
		if f.state != Duelist.St.WINDUP:
			break
	Input.action_press(tus)
	Input.action_press("jump")
	await get_tree().physics_frame
	await get_tree().physics_frame
	Input.action_release("jump")
	if ara.is_valid():
		ara.call()
	if vur:      # atılırken tıklanan vuruş inişte çıkmalı
		var ev := InputEventAction.new()
		ev.action = "sword_attack"
		ev.pressed = true
		duel._input(ev)
	var t := 0.0
	var gec := 0.0
	while t < 1.5:
		await get_tree().process_frame
		t += get_process_delta_time()
		if f.state == Duelist.St.RECOVER:
			gec += get_process_delta_time()
		if t > 0.3:
			Input.action_release(tus)
	return {"vurdu": duel.hits_taken - v0, "kacti": duel.kacislar - k0, "dayanik": duel.stamina, "hasar": hp0 - f.hp, "gec": gec, "bitirici": duel._finish_ready(), "sersem": f.stagger_kind}


func _duello() -> void:
	Engine.time_scale = 1.0
	Engine.physics_ticks_per_second = 60
	var duel := Duel.new()
	duel.god = true
	hud.add_child(duel)
	await _koy(Vector3(-60, 0.05, 40))
	var f := _rakip(Vector3(-60, 0, 37.9), duel)
	await _bekle(0.5)
	var sinir: float = duel.parry_win + Duel.KACIS_PAY
	for fps: int in [60, 15]:
		Engine.max_fps = fps
		for o: float in ([0.0, 0.11, 0.2, 0.3, 0.45, 0.6] if fps == 60 else [0.0, 0.18, 0.26, 0.5]):
			var r := await _darbe(duel, f, o, "move_right")
			var olmali: bool = o >= 0.1 and o < sinir - (0.0 if fps == 60 else 0.04)
			if fps == 15 and o == 0.0 or fps == 15 and absf(o - sinir) < 0.07:      # tek kare payı: iki sonuç da doğru
				olmali = r["kacti"] > 0
			_bak("%d kare/sn, darbeye %.2f sn kala" % [fps, o], (r["kacti"] == 1 and r["vurdu"] == 0) if olmali else (r["kacti"] == 0 and r["vurdu"] == 1), "%s sinir=%.2f" % [r, sinir])
	Engine.max_fps = 0
	var g := await _darbe(duel, f, 0.2, "move_back")
	_bak("geri siçrama kurtarir, rakip acilmaz", g["vurdu"] == 0 and g["gec"] < 0.75, str(g))
	var s := await _darbe(duel, f, 0.25, "move_left", Callable(), true)
	_bak("atilirken tiklanan vurus iniste cikar, acik rakibe iner", s["vurdu"] == 0 and s["hasar"] > 25.0 and s["hasar"] < 27.0, str(s))
	var engel := [null]
	var d := await _darbe(duel, f, 0.25, "move_right", func(): engel[0] = _kutu(player.global_position + Vector3(0.62, 1, 0), Vector3(0.5, 2, 2)))
	_bak("yolda birine takilan vurulur", d["vurdu"] == 1 and d["kacti"] == 0, str(d))
	d = await _darbe(duel, f, 0.25, "move_right")
	_bak("dibinde duvar: atilma yok, darbe iner", d["vurdu"] == 1 and d["dayanik"] > 99.0, str(d))
	(engel[0] as Node).queue_free()
	duel.stamina = 10.0
	await _koy(Vector3(-60, 0.05, 40))
	duel.stamina = 10.0
	duel.stamina_regen = 0.0
	var y := await _at([["move_right", 1.0]], 0.2, 0.4)
	_bak("dayaniklilik yoksa atilma da ziplama da yok", not y["basladi"] and not y["zipladi"], "dayanik=%.0f" % duel.stamina)
	duel.stamina = 100.0
	duel.atilma_acik = false
	await _koy(Vector3(-60, 0.05, 40))
	y = await _at([["move_right", 1.0]], 0.2, 0.4)
	_bak("talim dersinde kapali", not y["basladi"], "")
	duel.atilma_acik = true
	duel.stamina_regen = 1.0
	f.queue_free()
	duel.stop()
	duel.queue_free()
	await _bekle(0.3)
	Engine.time_scale = 3.0
	Engine.physics_ticks_per_second = 180


## Düelloda çok sayıda atılma: konum ve kamera hep sonlu sayı
func _nan() -> void:
	var duel := Duel.new()
	duel.god = true
	hud.add_child(duel)
	await _koy(Vector3(-60, 0.05, 40))
	var f := _rakip(Vector3(-60, 0, 37.9), duel)
	Engine.time_scale = 8.0
	Engine.physics_ticks_per_second = 240          # adım 1/30 sn: fragman kaydı gibi kaba
	var bozuk := 0
	var n := 0
	for i in 300:
		player.kacinma._bekle = 0.0
		if player.kacinma.basla(Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)), "duello"):
			n += 1
		while player.diving():
			await get_tree().physics_frame
		await get_tree().physics_frame
		if not player.global_position.is_finite() or not player.camera.global_transform.is_finite() or player.global_position.length() > 400.0:
			bozuk += 1
			break
		if player.global_position.distance_to(Vector3(-60, 0, 40)) > 25.0:
			player.global_position = Vector3(-60, 0.05, 40)
	_bak("duelloda art arda atilma: sayilar sonlu", bozuk == 0 and n > 200, "atilma=%d" % n)
	f.queue_free()
	duel.stop()
	duel.queue_free()
	await _bekle(0.3)
	Engine.time_scale = 3.0
	Engine.physics_ticks_per_second = 180


# ---------------------------------------------------------------- muhafızın hamlesi

func _muhafiz() -> void:
	Engine.time_scale = 2.0
	Engine.physics_ticks_per_second = 120
	var tr_ := Trespass.attach(self, player, hud, func(p: Vector3) -> bool: return p.x > 80.0, func() -> Vector3: return Vector3(74, 0.05, 0), Vector3(92, 0, 0))
	await _bekle(0.5)
	for ad: String in ["durur", "yurur", "kosar", "uzaklasir", "sert doner", "yana atilir", "geri atilir", "gec atilir", "atilip cikar", "her hamlede", "bot"]:
		tr_.enabled = false
		await _koy(Vector3(74, 0.05, 0), -PI * 0.5)      # yüzü içeri (+x)
		await _bekle(1.4)
		tr_.enabled = true
		tr_.caught = 0
		tr_.kurtuldu = 0
		tr_._t = -1.0
		GameState.autotest = ad == "bot"
		player.global_position = Vector3(84, 0.05, 0)
		var hp0 := player.hp
		var t := 0.0
		var atildi := false
		var dondu := false
		var kacis := 0
		var cikti := false
		var hamle := 0
		var onceki := ""
		var geri := 9.0              # mızrak ne kadar geri çekildi, ne kadar uzandı (h), öne yatma ağırlığı
		var ileri := -9.0
		var yatik := 0.0
		var aci := -1.0              # hamle boşa gidince öbürlerinin yüzü oyuncudan kaç derece ayrı
		var bos := 0.0
		while t < (9.0 if ad != "her hamlede" else 24.0):
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			if Input.is_action_pressed("jump"):
				Input.action_release("jump")
			match ad:
				"yurur", "kosar", "uzaklasir", "sert doner":
					player.rotation.y = PI if ad != "uzaklasir" else -PI * 0.5      # +z boyunca (içeride, muhafıza yan) ya da muhafıza doğru
					Input.action_press("move_forward")
					if ad != "yurur":
						Input.action_press("sprint")
					if ad == "sert doner" and tr_._hamle == "at" and not dondu:
						dondu = true
					if dondu:
						Input.action_release("move_forward")
						Input.action_press("move_back")
				"yana atilir", "atilip cikar":
					if tr_._hamle == "kalk" and tr_._hamle_t > 0.15 and not atildi:
						atildi = true
						Input.action_press("move_right")
						Input.action_press("jump")
				"her hamlede":
					if tr_._hamle == "kalk" and onceki != "kalk":
						atildi = false
					if tr_._hamle == "kalk" and tr_._hamle_t > 0.2 and not atildi:
						atildi = true
						Input.action_press("move_left" if hamle % 2 == 0 else "move_right")
						Input.action_press("jump")
					elif tr_._hamle in ["tokez", ""]:
						Input.action_release("move_left")
				"geri atilir":
					if tr_._hamle == "kalk" and tr_._hamle_t > 0.15 and not atildi:
						atildi = true
						Input.action_press("move_back")
						Input.action_press("jump")
				"gec atilir":
					if tr_._hamle == "at" and tr_._hamle_t > 0.12 and not atildi:
						atildi = true
						Input.action_press("move_right")
						Input.action_press("jump")
			if atildi and tr_._hamle in ["tokez", ""] and ad != "atilip cikar":
				Input.action_release("move_right")
				Input.action_release("move_back")
			kacis = maxi(kacis, tr_.kurtuldu)
			hamle += int(tr_._hamle == "kalk" and onceki != "kalk")
			if ad == "her hamlede" and tr_._hamle != onceki:
				var ne := ""
				for g in tr_._guards:
					ne += " %s(%.1f,%.1f)" % ["*" if g == tr_._hamleci else "", g.global_position.x, g.global_position.z]
				print("KACIN iz t=%.2f %s oyuncu=(%.1f,%.1f) atilma=%d yol=%.2f engel=%s hedef=%s%s" % [t, tr_._hamle, player.global_position.x, player.global_position.z, player.kacinma.sayi, player.kacinma.yol, player.kacinma.engel, tr_._hamle_hedef.snapped(Vector3.ONE * 0.1) if tr_._hamle_hedef != Vector3.INF else "-", ne])
			onceki = tr_._hamle
			var sp: Dictionary = tr_._saplar.get(tr_._hamleci, {})
			if tr_._hamle in ["kalk", "at"] and not sp.is_empty():
				geri = minf(geri, sp["m"].h)
				ileri = maxf(ileri, sp["m"].h)
				yatik = maxf(yatik, sp["m"].k)
			if ad == "atilip cikar" and kacis > 0:      # kurtulunca koşarak dışarı
				Input.action_release("move_right")
				player.rotation.y = PI * 0.5
				Input.action_press("move_forward")
				Input.action_press("sprint")
				if player.global_position.x < 79.5:
					cikti = true
					break
			elif tr_.caught > 0:
				break
			elif kacis > 0 and ad != "her hamlede":
				bos += get_physics_process_delta_time()
				if bos > 0.7:
					for g in tr_._guards:
						if g != tr_._hamleci:
							var v := player.global_position - g.global_position
							aci = maxf(aci, absf(rad_to_deg(wrapf(atan2(v.x, v.z) - g.global_rotation.y, -PI, PI))))
					break
		_birak()
		var o := "tutuldu=%d kacis=%d hamle=%d t=%.2f can=%.0f mizrak geri=%.2f ileri=%.2f yatik=%.2f oburleri=%.0f°" % [tr_.caught, kacis, hamle, t, player.hp - hp0, geri, ileri, yatik, aci]
		if ad != "bot" and hamle > 0:      # koşanı süre dolunca tutarlar: hamle yok. Muhafıza doğru koşan mızrak uzanmadan üstüne gelir
			_bak("mizrak: " + ad, geri < -0.9 and (ileri > 0.7 or ad == "uzaklasir") and yatik > 0.95 and aci < 50.0, "")
		match ad:
			"durur", "yurur", "kosar", "uzaklasir", "gec atilir", "bot":
				_bak("muhafiz: " + ad, tr_.caught == 1 and kacis == 0 and (hamle > 0 or ad in ["kosar", "bot"]), o)
			"her hamlede":      # hamle başına bir atılış yeter, ama sonsuza dek değil (SABIR)
				_bak("muhafiz: " + ad, hamle >= 8 and hamle <= 11 and t > 13.0 and t < 19.0 and tr_.caught == 1, o)
			"sert doner":
				print("KACIN bilgi muhafiz: sert doner ", o)
			"atilip cikar":
				await _bekle(0.3)
				_bak("muhafiz: " + ad, cikti and tr_.caught == 0 and player.hp >= hp0, o + " yazi=" + hud._qte.text)
			_:
				_bak("muhafiz: " + ad, tr_.caught == 0 and kacis == 1, o)
		await _bekle(2.6)
	GameState.autotest = false
	tr_.queue_free()
	Engine.time_scale = 3.0
	Engine.physics_ticks_per_second = 180


# ---------------------------------------------------------------- hamlenin ortasında donan, kapatılan: yazı ve duruş asılı kalmaz

func _yarim() -> void:
	Engine.time_scale = 2.0
	Engine.physics_ticks_per_second = 120
	var tr_ := Trespass.attach(self, player, hud, func(p: Vector3) -> bool: return p.x > 80.0, func() -> Vector3: return Vector3(74, 0.05, 0), Vector3(92, 0, 0))
	await _bekle(0.5)
	for kip: String in ["donar", "kapatilir"]:
		tr_.enabled = true
		await _koy(Vector3(84, 0.05, 0), -PI * 0.5)
		var t := 0.0
		while not (tr_._hamle == "kalk" and tr_._hamle_t > 0.2) and t < 8.0:
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
		var once := hud._qte.text
		if kip == "donar":
			player.frozen = true
		else:
			tr_.enabled = false
		await _bekle(1.2)
		_bak("yarida %s: yazi ve mizrak iner" % kip, once != "" and tr_._hamle == "" and not hud._qte.visible and tr_._saplar.is_empty(), "once='%s' sonra='%s' mizrak=%d" % [once, hud._qte.text if hud._qte.visible else "", tr_._saplar.size()])
		if kip == "donar":
			player.frozen = false
			await _bekle(0.05)
			_bak("yarida donar: cozulunce uyari geri gelir", hud._qte.visible, hud._qte.text)
			await _koy(Vector3(74, 0.05, 0), -PI * 0.5)
			await _bekle(3.0)
	tr_.queue_free()
	Engine.time_scale = 3.0
	Engine.physics_ticks_per_second = 180
