extends Node3D
## KENDİNİ KORUMA mantık denemesi (görüntüsüz): bash C:/oyun/arac/bassiz.sh res://tests/_cevre/savunma_dene.tscn [ok|dusus|duel|karsi|kamera|tufek|merdiven|devir|dalga|yag]
## Düz bir alanda gerçek Player, Hud, Nisanci, DostTepki, Duel ve Melee. Satırlar: SAVUNMA …; sonuç SAVUNMADENE PASS/FAIL.
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
var hud: Hud
var player: Player
var _hata := 0
var _say := {"vurdu": 0, "kalkan": 0, "iska": 0}


func _ready() -> void:
	GameState.autotest = false
	seed(1453)
	_kutu(Vector3(0, -0.5, 0), Vector3(120, 1, 120))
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
	s.add_child(c)
	var m := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = boy
	m.mesh = bm
	s.add_child(m)
	add_child(s)
	s.global_position = yer
	return s


func _kisi(yer: Vector3) -> Person:
	var p := Person.new({"coat": Color("6a5a3a"), "pants": Color("3a2a1e"), "hat": "helmet"})
	add_child(p)
	p.global_position = yer
	return p


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, false).timeout


func _bak(ad: String, dogru: bool, not_ := "") -> void:
	print("SAVUNMA %s %s %s" % ["ok  " if dogru else "HATA", ad, not_])
	_hata += int(not dogru)


func _kos() -> void:
	await _bekle(1.0)
	player.frozen = false
	var ne := OS.get_cmdline_user_args()
	Engine.time_scale = 3.0
	if ne.is_empty() or "ok" in ne:
		await _oklar()
	if ne.is_empty() or "dusus" in ne:
		await _dusus()
	if ne.is_empty() or "duel" in ne:
		await _duel()
	if ne.is_empty() or "karsi" in ne:
		await _karsi()
	if ne.is_empty() or "karsi" in ne or "kamera" in ne:
		await _kamera()
	if ne.is_empty() or "devir" in ne:
		await _devir()
	if ne.is_empty() or "dalga" in ne:
		await _dalga()
	if ne.is_empty() or "yag" in ne:
		await _yag()
	if ne.is_empty() or "tufek" in ne:
		await _tufekci()
	if ne.is_empty() or "merdiven" in ne:
		await _merdiven()
	print("SAVUNMADENE %s hata=%d" % ["PASS" if _hata == 0 else "FAIL", _hata])
	get_tree().quit(0 if _hata == 0 else 1)


## sn boyunca say: [vuran, kalkan, iska, giden can]
func _olc(sn: float) -> Array:
	_say = {"vurdu": 0, "kalkan": 0, "iska": 0}
	var can := 0.0
	var son := player.hp
	var t := 0.0
	while t < sn:
		await get_tree().process_frame
		t += get_process_delta_time()
		can += maxf(0.0, son - player.hp)
		if player.hp < 60.0:
			player.hp = Player.MAX_HP
		son = player.hp
	return [_say["vurdu"], _say["kalkan"], _say["iska"], can]


func _oklar() -> void:
	var okcu := _kisi(Vector3(0.5, 0, -14))
	player.face(okcu.global_position + Vector3(0, 1.4, 0))
	var n: Node = Nisanci.tak(okcu, player, {"silah": "yay", "pay": 1.0, "hasar": 9.0, "yurur": false, "bekle": Vector2(0.5, 1.0)})
	n.connect("sonuc", func(s: String): _say[s] += 1)
	# Savunmasız duran: kalkan betiği kapalıyken ve açıkken giden can (denge)
	player.kalkan.set_process(false)
	var a := await _olc(60.0)
	player.kalkan.set_process(true)
	var b := await _olc(60.0)
	print("SAVUNMA olcum 60 sn duran oyuncu: betik kapali vurus=%d iska=%d can=%.0f | acik vurus=%d iska=%d can=%.0f" % [a[0], a[2], a[3], b[0], b[2], b[3]])
	_bak("duran oyuncu iki halde de vurulur", a[0] > 0 and b[0] > 0)
	# Yana atılma: yalnız nişan varken
	var acik := 0
	var yanlis := 0
	for i in 1500:
		await get_tree().process_frame
		var bana: bool = float(n.call("bana_nisan")) > 0.0
		acik += int(player.dive_ready > 0)
		yanlis += int(bana and player.dive_ready == 0)
	_bak("nisan varken atilma acik", acik > 0 and yanlis <= 40, "acik=%d kacan=%d/1500" % [acik, yanlis])
	_bak("dive_ready 0-1 arasinda", player.dive_ready in [0, 1], str(player.dive_ready))
	# Kalkan
	player.kalkan.ver("osm")
	Input.action_press("dive")
	await _bekle(0.5)
	_bak("kalkan kalkti", player.kalkan.yukari and bool(player.get_meta("kalkan_yukari", false)), "hiz=%.2f" % player.kalkan.hiz())
	var c := await _olc(60.0)
	print("SAVUNMA olcum 60 sn kalkanli: vurus=%d kalkan=%d iska=%d can=%.0f" % [c[0], c[1], c[2], c[3]])
	_bak("onden gelen ok kalkanda kalir", c[1] > 0 and c[0] == 0)
	var saplı: Array = player.kalkan._verilen.get_meta("oklar", [])
	_bak("ok sapli, en cok 6", saplı.size() > 0 and saplı.size() <= 6, str(saplı.size()))
	player.face(player.global_position + Vector3(0, 1.4, 10))
	var d := await _olc(40.0)
	_bak("arkadan gelen ok vurur", d[0] > 0 and d[1] == 0, "vurus=%d kalkan=%d" % [d[0], d[1]])
	Input.action_release("dive")
	await _bekle(0.6)
	_bak("indi", not player.kalkan.yukari and not bool(player.get_meta("kalkan_yukari", false)) and player.kalkan.hiz() == 1.0)
	player.kalkan.al()
	_bak("kalkansiz tus bir sey yapmaz", not player.kalkan.var_mi())
	# Siper: önünde 1,9 m duvar
	player.face(okcu.global_position + Vector3(0, 1.4, 0))
	var kutu := _kutu(Vector3(0.05, 0.95, -1.2), Vector3(2.4, 1.9, 0.4))
	await _bekle(3.0)
	var e := await _olc(40.0)
	_bak("siperin ardinda vurulmaz", e[0] == 0, "vurus=%d iska=%d" % [e[0], e[2]])
	kutu.queue_free()
	await _bekle(0.5)
	# Ok havadayken siper alma: ok elden çıkınca araya duvar girer, ok ona saplanır
	_say = {"vurdu": 0, "kalkan": 0, "iska": 0}
	var duvar: Array = []
	var koy := func(_y: Vector3) -> void:
		if bool(n.get("_bana")) and duvar.is_empty():
			duvar.append(_kutu(Vector3(0.05, 0.95, -1.4), Vector3(2.4, 1.9, 0.4)))
	n.connect("atti", koy)
	var bt := 0.0
	while (duvar.is_empty() or _say["vurdu"] + _say["iska"] == 0) and bt < 20.0:
		await get_tree().process_frame
		bt += get_process_delta_time()
	n.disconnect("atti", koy)
	_bak("ok havadayken siper alan vurulmaz", duvar.size() == 1 and _say["vurdu"] == 0 and _say["iska"] == 1, str(_say))
	for w in duvar:
		w.queue_free()
	await _bekle(1.0)
	# Yana atılma: nişanın sonunda Boşluk + D
	var kac := 0
	var vur := 0
	for i in 4:
		player.global_position = Vector3(0, 0.05, 0)
		player.face(okcu.global_position + Vector3(0, 1.4, 0))
		_say = {"vurdu": 0, "kalkan": 0, "iska": 0}
		bt = 0.0
		while float(n.call("bana_nisan")) < 0.9 and bt < 12.0:
			await get_tree().process_frame
			bt += get_process_delta_time()
		Input.action_press("move_right")
		Input.action_press("jump")
		await get_tree().physics_frame
		await get_tree().physics_frame
		Input.action_release("jump")
		Input.action_release("move_right")
		bt = 0.0
		while _say["vurdu"] + _say["iska"] == 0 and bt < 4.0:
			await get_tree().process_frame
			bt += get_process_delta_time()
		kac += _say["iska"]
		vur += _say["vurdu"]
	_bak("yana atilan kurtulur", kac >= 3, "kurtuldu=%d vuruldu=%d" % [kac, vur])
	player.global_position = Vector3(0, 0.05, 0)
	n.call("dur")
	await _bekle(1.5)
	_bak("nisanci susunca atilma kapanir", player.dive_ready == 0, str(player.dive_ready))
	okcu.queue_free()


func _dus(ad: String) -> Array:
	var o := player.global_position
	var say := player.downs
	player.hurt(500.0)
	var t := 0.0
	var kara := 0.0
	while player.is_down and t < 15.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		kara = maxf(kara, hud._fade.color.a)
	var yol := Vector2(player.global_position.x - o.x, player.global_position.z - o.z).length()
	print("SAVUNMA dusus %s: sure=%.1f yol=%.2f kararma=%.2f can=%.0f sayac+%d z=%.2f" % [ad, t, yol, kara, player.hp, player.downs - say, player.global_position.z - o.z])
	return [t, yol, kara, player.hp, player.downs - say]


func _dusus() -> void:
	player.global_position = Vector3(0, 0.05, 20)
	player.hp = 100.0
	await _bekle(0.5)
	var r := await _dus("dostsuz")
	_bak("dost yoksa eski yol", r[1] < 0.1 and r[2] > 0.8 and r[3] == 40.0 and r[4] == 1)
	var azap := _kisi(Vector3(4, 0, 16))
	DostTepki.tak(azap, player, {})
	await _bekle(0.5)
	r = await _dus("azap")
	_bak("dost geriye ceker", r[1] > 2.0 and r[1] < 3.4 and r[2] < 0.4 and r[3] == 40.0 and r[4] == 1 and r[0] < 9.0)
	# 2-3,5 sn çömelir, sonra yerine yürür: süre rastgele, bu yüzden ölçülür (sabit 6 sn ara sıra yetmiyordu)
	var tasi := azap.get_node("DostTepki")
	var gec := 0.0
	while bool(tasi.get("_tasiyor")) and gec < 12.0:
		await _bekle(0.25)
		gec += 0.25
	print("SAVUNMA olcum dost %.2f sn sonra bosta, yer=%s" % [gec, azap.global_position.snapped(Vector3.ONE * 0.1)])
	_bak("dost bosa cikti", not bool(tasi.get("_tasiyor")))
	# Arkası kapalı: yan yön ya da eski yol; duvara girmez
	var k := _kutu(player.global_position + Vector3(0, 1.0, 1.4), Vector3(6, 2, 0.4))
	await _bekle(0.3)
	r = await _dus("arkasi duvar")
	_bak("duvara cekilmez", r[3] == 40.0 and not Unclip.in_solid(player, player.global_position, 0.2))
	k.queue_free()
	azap.queue_free()
	await _yoldas()


## Düelloda yenilen: Melee'deki yoldaş (Duelist) geriye çeker, sonra dövüşebilir hâle döner
func _yoldas() -> void:
	player.global_position = Vector3(-20, 0.05, 0)
	player.hp = 100.0
	player.face(Vector3(-20, 1.5, -10))
	await _bekle(0.5)
	var duel := Duel.new()
	duel.link_player = true
	hud.add_child(duel)
	var melee := Melee.of(self, duel, player, "kilij")
	melee.hud = hud
	var f := StoryDuel.make(self, player, {"pos": Vector3(-20, 0, -3.0), "look": {"coat": Color("5a6a7a"), "hat": "helmet"}, "blade": "spathion", "hp": 200.0}, 0.3)
	var l: Array[Duelist] = [f]
	duel.start(player, l, "kilij")
	melee.add_foe(f)
	melee.reinforce(1, Vector3(-17, 0, 4), Vector3(-18.5, 0, 2.5))
	await _bekle(2.5)
	var y: Duelist = melee.allies[0] if not melee.allies.is_empty() else null
	_bak("yoldas geldi", y != null and y.alive())
	duel.stop()
	f.withdraw()
	melee.idle_allies()
	var r := await _dus("yoldas")
	_bak("yoldas geriye ceker", r[1] > 2.0 and r[1] < 3.4 and r[2] < 0.4 and r[3] == 40.0 and player.global_position.z > 1.8)
	await _bekle(0.5)
	_bak("yoldas serbest", y != null and is_instance_valid(y) and y.is_processing() and not y.has_meta("tasiyor") and not y.body.has_meta("geri_yuru"))
	melee.queue_free()
	duel.queue_free()


func _duel() -> void:
	player.global_position = Vector3(30, 0.05, 0)
	player.hp = 100.0
	player.face(Vector3(30, 1.5, -10))
	await _bekle(0.5)
	var duel := Duel.new()
	duel.link_player = true
	duel.god = true
	hud.add_child(duel)
	var melee := Melee.of(self, duel, player, "kilij")
	melee.hud = hud
	melee.max_on_player = 2
	var bitis := [0, 0]
	duel.finished.connect(func(k: bool): bitis[int(k)] += 1)
	var list: Array[Duelist] = []
	for i in 6:
		var d := StoryDuel.make(self, player, {"pos": Vector3(27.5 + i, 0, -6.0), "look": {"coat": Color("5a6a7a"), "hat": "helmet"}, "blade": "spathion",
			"hp": 60.0, "name": "SPK_SOLDIER"}, 0.3)
		list.append(d)
	duel.start(player, list, "kilij")
	for d in list:
		melee.add_foe(d)
	await _bekle(6.0)
	var acilar: Array = []
	var saldiran := 0
	for i in 20:
		await _bekle(0.3)
		saldiran = maxi(saldiran, list.filter(func(d): return d.alive() and not d.hold_back).size())
		for d in list:
			if d.alive() and d.hold_back and d.yan_eksen != Vector3.ZERO:
				var v := (d.global_position - player.global_position) * Vector3(1, 0, 1)
				acilar.append(rad_to_deg(absf(d.yan_eksen.signed_angle_to(v, Vector3.UP))))
	var ort := 0.0
	for x: float in acilar:
		ort += x / acilar.size()
	_bak("saldiran sayisi artmaz", saldiran <= 2, str(saldiran))
	_bak("bekleyen yana acilir", ort > 50.0 and ort < 90.0, "ortalama aci=%.0f (%d olcum)" % [ort, acilar.size()])
	for i in 4:
		list[i].kill()
		await _bekle(0.3)
	_bak("iki kisi kaldi, duello suruyor", duel.active and duel.alive_enemies().size() == 2)
	var t := 0.0
	while duel.active and t < 20.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	await _bekle(2.0)
	_bak("son ikisi cekildi, duello bir kez bitti", not duel.active and bitis[1] == 1 and bitis[0] == 0, "t=%.1f bitis=%s cekilen=%d" % [t, bitis,
		list.filter(func(d): return is_instance_valid(d) and d.has_meta("withdrawn")).size()])
	melee.queue_free()
	duel.queue_free()
	# Az kişi (2): kimse çekilmez
	await _bekle(0.5)
	var d2 := Duel.new()
	d2.link_player = true
	d2.god = true
	hud.add_child(d2)
	var m2 := Melee.of(self, d2, player, "kilij")
	var l2: Array[Duelist] = []
	for i in 2:
		l2.append(StoryDuel.make(self, player, {"pos": player.global_position + Vector3(i, 0, -3.0), "look": {"coat": Color("5a6a7a")}, "blade": "spathion", "hp": 60.0}, 0.3))
	d2.start(player, l2, "kilij")
	for d in l2:
		m2.add_foe(d)
	await _bekle(1.0)
	l2[0].kill()
	await _bekle(6.0)
	_bak("iki kisilik dovuste son rakip kacmaz", d2.active and l2[1].alive())
	d2.stop()


func _kur(k: Vector3, yerler: Array, tavan := 2) -> Array:
	player.global_position = k
	player.hp = 100.0
	player.face(k + Vector3(0, 1.5, -10))
	await _bekle(0.4)
	var duel := Duel.new()
	duel.link_player = true
	duel.god = true
	hud.add_child(duel)
	var melee := Melee.of(self, duel, player, "kilij")
	melee.hud = hud
	melee.max_on_player = tavan
	var l: Array[Duelist] = []
	for y: Vector3 in yerler:
		l.append(StoryDuel.make(self, player, {"pos": k + y, "look": {"coat": Color("5a6a7a"), "hat": "helmet"}, "blade": "spathion", "hp": 200.0}, 0.3))
	duel.start(player, l, "kilij")
	for d in l:
		melee.add_foe(d)
	return [duel, melee, l]


func _bosalt(k: Array) -> void:
	(k[0] as Duel).stop()
	for d in (k[2] as Array) + (k[1] as Melee).allies:
		if is_instance_valid(d):
			d.queue_free()
	(k[1] as Melee).queue_free()
	(k[0] as Duel).queue_free()
	await _bekle(0.4)


## Siperdeki oyuncuya "TÜFEKÇİ!" uyarısı yok, can gitmez; tüfekçi yine arada sipere sıkar (takılmaz). Siper kalkınca nişan alır
func _tufekci() -> void:
	var M := Vector3(-40, 0.05, 30)
	player.global_position = M
	player.hp = 100.0
	var duvar := _kutu(M + Vector3(0, 2, -2), Vector3(12, 4, 0.5))
	await _bekle(0.5)
	var g := Gunner.spawn(self, M + Vector3(0, 0, -14), player, hud, 0.5)
	var nisan := 0.0
	var t := 0.0
	while t < 24.0:
		player.global_position = M
		if g.state == "aim":
			nisan += get_process_delta_time()
		await get_tree().process_frame
		t += get_process_delta_time()
	_bak("siperdeyken tufekci uyarisi yok", nisan == 0.0, "nisan=%.2f sn" % nisan)
	_bak("siperdeyken can gitmez", g.hits == 0 and player.hp > 99.0, "can=%.0f" % player.hp)
	_bak("tufekci yine sikar, takilmaz", g.shots >= 1 and g.shots <= 3, "atis=%d" % g.shots)
	duvar.queue_free()
	g._t = 0.2
	t = 0.0
	while g.state != "aim" and t < 4.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	_bak("siper kalkinca nisan alir", g.state == "aim", "t=%.1f" % t)
	var h0 := g.hits
	t = 0.0
	while g.hits == h0 and t < 8.0:
		player.global_position = M
		await get_tree().process_frame
		t += get_process_delta_time()
	_bak("acikta duran vurulur", g.hits == h0 + 1, "can=%.0f" % player.hp)
	g.stop()
	g.queue_free()
	player.hp = 100.0
	await _bekle(0.5)


## sn boyunca bakışı yon'a kilitler (oyuncu oraya bakıyor)
func _bakarak(yon: Vector3, sn: float) -> void:
	var t := 0.0
	while t < sn:
		player.face(player.global_position + yon * 10.0 + Vector3(0, 1.5, 0))
		await get_tree().process_frame
		t += get_process_delta_time()


## "Merdiveni it" yalnız merdiven önündeyken: arkadayken istem yok, E itmez, soluk ok yönü söyler
func _merdiven() -> void:
	var M := Vector3(-40, 0.05, 30)
	var k: Array = await _kur(M, [Vector3(0, 0, -6)])
	var duel: Duel = k[0]
	var melee: Melee = k[1]
	var lad := Ladder.new(9.0, 16.0)
	add_child(lad)
	lad.rotation.y = PI
	lad.global_position += M + Vector3(0, 1.0, -1.8) - lad.point_at(8.7)
	var l := melee.add_ladder(lad, M + Vector3(0, 0, -1.0))
	(k[2][0] as Duelist).climb_in(l["base"], l["top"], l["land"])
	await _bakarak(Vector3(0, 0, 1), 0.5)
	_bak("merdiven arkadayken istem yok", not melee._ladder_prompt and not duel.e_iste and duel.isaret != Vector3.INF, "isaret=%s" % duel.isaret)
	Input.action_press("interact")
	await _bakarak(Vector3(0, 0, 1), 1.2)
	Input.action_release("interact")
	_bak("arkasi donukken E itmez", melee.pushed_ladders == 0)
	await _bakarak(Vector3(0, 0, -1), 0.4)
	_bak("merdiven ondeyken istem var", melee._ladder_prompt and duel.e_iste and duel.isaret == Vector3.INF)
	Input.action_press("interact")
	await _bakarak(Vector3(0, 0, -1), 1.2)
	Input.action_release("interact")
	_bak("onde E basili iter", melee.pushed_ladders == 1, str(melee.pushed_ladders))
	await _bosalt(k)
	lad.queue_free()


## Karşıda rakip var mı: duvarın ardındaki hedef olmaz, gösterge çıkmaz; dostlar hepsini tutsa da biri oyuncuya gelir;
## boşta duran bakış yaklaşana döner, oyuncunun çevirdiği bakışa karışılmaz
func _karsi() -> void:
	var M := Vector3(-40, 0.05, 30)
	var duvar := _kutu(M + Vector3(0, 2, -3), Vector3(16, 4, 0.5))
	var k: Array = await _kur(M, [Vector3(0, 0, -6)])
	(k[2][0] as Duelist).pinned = true
	await _bekle(1.5)
	var duel: Duel = k[0]
	_bak("duvar ardindaki hedef degil, gosterge yok", duel.target == null and duel.arayuz < 0.05, "arayuz=%.2f" % duel.arayuz)
	duvar.queue_free()
	await _bekle(1.2)
	_bak("gorununce hedef ve gosterge", duel.target == k[2][0] and duel.arayuz > 0.9, "arayuz=%.2f" % duel.arayuz)
	await _bosalt(k)
	# Yandan gelen: bakış döner
	k = await _kur(M, [Vector3(14, 0, 0)])
	(k[2][0] as Duelist).pinned = true
	player.face(M + Vector3(0, 1.5, -10))
	await _bekle(3.0)
	var gel := (k[2][0] as Duelist).global_position - player.global_position
	var sag := absf(wrapf(player.rotation.y - atan2(-gel.x, -gel.z), -PI, PI))
	_bak("bakis yaklasana doner", sag < 0.3 and absf(gel.x) > 9.0, "fark=%.2f rakip=%s" % [sag, gel])
	# Oyuncu bakışı çevirip duruyorsa karışılmaz
	player.face(M + Vector3(0, 1.5, -10))
	for i in 40:
		player.rotation.y += 0.004 * (1 if i % 2 == 0 else -1)
		await get_tree().process_frame
	_bak("oyuncu cevirirken karisilmaz", absf(wrapf(player.rotation.y, -PI, PI)) < 0.2, "yon=%.2f" % player.rotation.y)
	await _bosalt(k)
	# Dostlar gelenlerin hepsini yolda tutuyor: biri yine oyuncuya gelir
	k = await _kur(M, [Vector3(-1, 0, -11), Vector3(1, 0, -11)])
	var melee: Melee = k[1]
	for x: float in [-1.0, 1.0]:
		var a := StoryDuel.make(self, player, {"pos": M + Vector3(x, 0, -9.0), "look": {"coat": Color("2f5fa8"), "hat": "azap"}, "blade": "kilij", "hp": 400.0}, 0.3)
		melee.add_ally(a)
	for i in 2:
		(k[2][i] as Duelist).target = melee.allies[i]
	var t := 0.0
	var yakin := INF
	while t < 12.0 and yakin > 3.2:
		await get_tree().process_frame
		t += get_process_delta_time()
		for d: Duelist in k[2]:
			if d.target == player:
				yakin = minf(yakin, d.global_position.distance_to(player.global_position))
	_bak("dostlar tutsa da biri oyuncuya gelir", yakin <= 3.2, "t=%.1f uzak=%.1f" % [t, yakin])
	var ustunde: int = (k[2] as Array).filter(func(d: Duelist) -> bool: return d.target == player and not d.hold_back).size()
	_bak("saldiri hakki asilmaz", ustunde <= 2, str(ustunde))
	await _bosalt(k)


## Bitirici kamerası dar sur yolunda mazgal deliğinden dışarı düşmez; açık yerde üçüncü şahıs sürer
func _kamera() -> void:
	var kutular: Array = []
	var X := 50.0
	for z: Array in [[-9.0, -1.2], [-0.4, 8.0]]:      # sol diş: aradaki 0,8 m mazgal
		kutular.append(_kutu(Vector3(X - 1.5, 1.2, (z[0] + z[1]) * 0.5), Vector3(0.6, 2.4, z[1] - z[0])))
	kutular.append(_kutu(Vector3(X - 1.5, 0.45, -0.8), Vector3(0.6, 0.9, 0.8)))
	kutular.append(_kutu(Vector3(X + 1.5, 1.3, 0), Vector3(0.6, 2.6, 18)))
	for dar: bool in [true, false]:
		if not dar:
			for b: Node in kutular:
				b.queue_free()
			await _bekle(0.3)
		var k: Array = await _kur(Vector3(X, 0.05, 0), [Vector3(0, 0, -1.6)])
		var duel: Duel = k[0]
		var e: Duelist = k[2][0]
		e.pinned = true
		await _bekle(0.3)
		duel.killcam = true
		var ucuncu := duel._killcam_begin(e, Vector3(0, 0, -1))
		var c := duel._fin_cam.global_position if ucuncu else Vector3.ZERO
		if dar:
			# Eski kural (tek ince ışın) mazgaldan dışarıyı en açık yön sayardı: deneme gerçekten o durumu kuruyor mu
			var delik := duel._clearance(Vector3(X, 1.35, -0.8), Vector3.LEFT, 3.3)
			_bak("deneme mazgal deligini kuruyor", delik > 2.5, "delik yonu acik=%.1f m" % delik)
			_bak("kamera surun disina dusmez", not ucuncu or absf(c.x - X) < 1.2, "ucuncu=%s" % ucuncu)
		else:
			_bak("acik yerde ucuncu sahis surer", ucuncu, "yer=%s" % (c - Vector3(X, 0, 0)))
			# Çekim sürerken aradan geçen asker gözün önünde silinmez; yalnız merceğin dibine giren gizlenir, sonra geri gelir
			duel._fin_e = e
			var yon := Vector3(e.global_position.x - c.x, 0, e.global_position.z - c.z).normalized()
			var gecen := _kisi(Vector3(c.x, 0.0, c.z) + yon * 1.9)
			var dipte := _kisi(Vector3(c.x, 0.0, c.z) - yon * 0.6)
			await get_tree().process_frame
			var eski := duel._occluders(duel._fin_cam.global_position, [e.global_position + Vector3(0, 1.1, 0)], e)
			_bak("deneme cizgiye giren askeri kuruyor", gecen in eski and dipte in eski, "eski kural %d kisi silerdi" % eski.size())
			await _bekle(0.5)
			_bak("aradan gecen asker silinmez", duel._fin_cam != null and gecen.visible)
			_bak("mercegin dibindeki gizlenir", not dipte.visible)
			duel._end_killcam()
			_bak("cekim bitince geri gelir", dipte.visible and gecen.visible)
			gecen.queue_free()
			dipte.queue_free()
		duel._end_killcam()
		await _bosalt(k)


# ---------------------------------------------------------------- gövde devri (scripts/combat/devir.gd)

const Devir := preload("res://scripts/combat/devir.gd")
var _iz := {}                      # kişi → [son yer, en büyük sıçrama, görünmediği kare]

func _izle(kisiler: Array, sn: float, bitti := Callable()) -> float:
	var t := 0.0
	while t < sn:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		for k: Node3D in kisiler:
			var e: Array = _iz.get(k, [k.global_position, 0.0, 0])
			e[1] = maxf(e[1], k.global_position.distance_to(e[0]) - 6.0 * dt)
			e[0] = k.global_position
			e[2] += int(not k.is_visible_in_tree())
			_iz[k] = e
		if bitti.is_valid() and bitti.call():
			break
	return t


## Dövüşe kalkan asker aynı düğüm olarak dövüşür, aynı düğüm olarak yerine döner: hiçbir karede gizlenmez, sıçramaz
func _devir() -> void:
	player.global_position = Vector3(0, 0.05, 0)
	player.rotation = Vector3.ZERO
	var kule := Node3D.new()
	add_child(kule)
	kule.position = Vector3(1, 0, -4)
	kule.rotation.y = 0.7
	var a := Garrison.man(kule, Vector3(-2.5, 0, 0), 0.4, 1, "spear_shield")
	var b := Garrison.man(kule, Vector3(0, 0, -1.5), -0.3, 2, "", "hammer")
	b.give_tool("hammer")
	var c := Soldier.new(Color("7a2a24"), "stand", "helm")
	c.position = Vector3(2.4, 0, 0)
	kule.add_child(c)
	c.equip("sword_shield")
	await _bekle(1.0)
	var kisi: Array = [a, b, c]
	var ilk := {}
	for k: Node3D in kisi:
		var rg: Rig = k.get("rig")
		var es := {}
		for el: Node3D in [rg.elbow_r, rg.elbow_l]:
			for e in el.get_children():
				if e.has_meta("esya_tur") or e.has_meta("tool_kind") or e == rg.arm_shield:
					es[e] = el
		ilk[k] = {"t": k.transform, "ana": k.get_parent(), "is": k.get("activity" if k is Person else "pose"), "kilit": rg.lock,
			"kalkan": rg.arm_shield, "esya": es}
	var duel := Duel.new()
	add_child(duel)
	var m := Melee.of(self, duel, player, "spathion")
	_iz.clear()
	m.rally(player.global_position, 16.0, 3, 0)
	await _izle(kisi, 2.2)
	var dovusen := 0
	for k: Node3D in kisi:
		dovusen += int(k.get_parent() is Duelist and (k.get_parent() as Duelist).body == k)
	_bak("devir: üç asker kendi gövdesiyle dövüşe kalktı", dovusen == 3, "%d/3" % dovusen)
	var yerde := 0
	for k: Node3D in kisi:
		for e: Node3D in ilk[k]["esya"]:
			yerde += int(is_instance_valid(e) and e.get_parent() == self)
	_bak("devir: mızrak ve çekiç yere bırakıldı", yerde == 2, "%d" % yerde)
	for r: Dictionary in m._risen:      # biraz uzaklaşırlar
		r["d"].global_position += Vector3(0.8, 0, 0.8)
	for k: Node3D in kisi:
		_iz[k][0] = k.global_position
	m.stand_down()
	var sure: float = await _izle(kisi, 14.0, func() -> bool:
		return kisi.all(func(k: Node3D) -> bool: return not k.get_parent() is Duelist and not k.has_meta("devir_donuyor")))
	await _izle(kisi, 0.8)
	for k: Node3D in kisi:
		var o: Dictionary = ilk[k]
		var rg: Rig = k.get("rig")
		var ad := "%s" % ["mızraklı", "çekiçli", "Soldier"][kisi.find(k)]
		_bak("devir: %s hiç gizlenmedi, sıçramadı" % ad, _iz[k][2] == 0 and _iz[k][1] < 0.25, "gizli=%d sicrama=%.2f" % [_iz[k][2], _iz[k][1]])
		_bak("devir: %s eski yerinde, eski işinde" % ad, k.get_parent() == o["ana"] and k.position.distance_to((o["t"] as Transform3D).origin) < 0.05
			and k.get("activity" if k is Person else "pose") == o["is"] and rg.lock == o["kilit"],
			"uzak=%.2f is=%s kilit=%d/%d t=%.1f" % [k.position.distance_to((o["t"] as Transform3D).origin), k.get("activity" if k is Person else "pose"), rg.lock, o["kilit"], sure])
		var es_ok: bool = rg.arm_shield == o["kalkan"]
		for e in o["esya"]:
			es_ok = es_ok and is_instance_valid(e) and e.get_parent() == o["esya"][e] and e.visible
		var fazla := 0
		for el: Node3D in [rg.elbow_r, rg.elbow_l]:
			for e in el.get_children():
				fazla += int((e.has_meta("esya_tur") or e.has_meta("esya_kok")) and not o["esya"].has(e))
		_bak("devir: %s kendi silahını geri aldı" % ad, es_ok and fazla == 0, "esya=%s fazla=%d" % [es_ok, fazla])
	# Ölen dostun düellocusu silinince askerin başvurusu geçerli kalır, gövde gizli
	m.rallied_allies = 0
	m.rally(player.global_position, 16.0, 1, 0)
	await _bekle(2.2)
	var olen: Node3D = null
	for k: Node3D in kisi:
		if k.get_parent() is Duelist:
			olen = k
	_bak("devir: ikinci kez de kalkabiliyor", olen != null)
	if olen != null:
		var dd := olen.get_parent() as Duelist
		dd._die()
		await _bekle(2.5)
		_bak("devir: ceset askerin kendisi", is_instance_valid(olen) and olen.has_meta("corpse") and olen.is_visible_in_tree())
		dd.queue_free()
		await _bekle(0.3)
		_bak("devir: düellocu silinince asker silinmedi, gizli", is_instance_valid(olen) and not olen.visible and olen.get_parent() == ilk[olen]["ana"])
	m.queue_free()
	# Göz önündeki giriş noktası: rakip duvarın ardından gelir
	var duvar := _kutu(Vector3(-3, 1.5, -11), Vector3(5, 3, 0.5))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var m2 := Melee.of(self, duel, player, "spathion")
	# Kalkmayı beklerken silinen asker: dalga gelmeyecek rakibi beklemez (motor silinen nesneyi tipli parametreye vermez)
	var gidici := Soldier.new(Color("8a2b22"), "stand", "bork")
	gidici.position = Vector3(1.2, 0, -5)
	add_child(gidici)
	await _bekle(0.5)
	m2.rally(player.global_position, 16.0, 0, 1)
	var bekleyen := m2.pending_foes
	gidici.free()
	await _bekle(2.5)
	_bak("alarm: beklerken silinen rakip sayımda kalmadı", bekleyen == 1 and m2.pending_foes == 0, "%d -> %d" % [bekleyen, m2.pending_foes])
	var src := Vector3(1.0, 0, -10)
	_bak("giriş: deneme noktası görülüyor", Devir.yer_goruluyor(player, src))
	var t0 := Time.get_ticks_usec()
	var g := m2.gizli_giris(src, Vector3(0, 0, -4))
	_bak("giriş: rakip görülmeyen yerden çıkar", g != src and not Devir.yer_goruluyor(player, g), "%s %.1f ms" % [g, (Time.get_ticks_usec() - t0) / 1000.0])
	# Çekilen rakip göz önünde silinmez
	var kac := Duelist.new({"coat": Color("7a2a24"), "hat": "turban"}, "kilij", 0.4, true)
	add_child(kac)
	kac.global_position = Vector3(0.5, 0, -4)
	await _bekle(0.5)
	kac.withdraw()
	var gor := 0
	var t := 0.0
	while t < 25.0 and is_instance_valid(kac) and kac.visible:
		gor = int(Devir.yer_goruluyor(kac, kac.global_position, 44.0))
		await get_tree().process_frame
		t += get_process_delta_time()
	_bak("çekilen rakip görüşten çıkınca gizlendi", not kac.visible and gor == 0, "t=%.1f uzak=%.0f m son karede görülüyor=%d" % [t, kac.global_position.distance_to(player.global_position), gor])
	kac.queue_free()
	duvar.queue_free()
	kule.queue_free()
	duel.queue_free()
	m2.queue_free()


## Gerçek bir dalga (WaveRunner): kurcalayan botun ölçütüyle kimse göz önünde belirmez, kaybolmaz, sıçramaz
var _kd := {}
var _kd_bulgu: Array[String] = []

func _kisi_bak(dt: float, t: float) -> void:
	var simdi := {}
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
		var k := n as Node3D
		if k == null or simdi.has(k.get_instance_id()):
			continue
		var id := k.get_instance_id()
		var g := k.is_visible_in_tree()
		# Görünen gövde ölçülür: yerden kalkanın kökü yattığı yere taşınır, gövdesi yerinde kalır (Duelist._yig_kalk)
		var rg: Rig = k.get("rig")
		var p := k.global_position if rg == null else Vector3(rg.body.global_position.x, k.global_position.y, rg.body.global_position.z)
		var e: Array = _kd.get(id, [])
		var gor := Devir.yer_goruluyor(player, p, 40.0)
		if e.is_empty():
			if g and gor and not _kd.is_empty():
				_kd_bulgu.append("%.1f BELIRDI yeni %s %.0f m" % [t, k.get_parent().name, p.distance_to(player.global_position)])
		elif g and not e[0] and gor:
			_kd_bulgu.append("%.1f BELIRDI %s %.0f m" % [t, k.get_parent().name, p.distance_to(player.global_position)])
		elif not g and e[0] and Devir.yer_goruluyor(player, e[1], 40.0):
			_kd_bulgu.append("%.1f KAYBOLDU %s %.0f m" % [t, k.get_parent().name, p.distance_to(player.global_position)])
		elif g and e[0] and gor and p.distance_to(e[1]) > maxf(0.6, 14.0 * dt):
			var pd := k.get_parent() as Duelist
			_kd_bulgu.append("%.1f SICRADI %s %.1f m durum=%s yol=%d dt=%.2f" % [t, k.get_parent().name, p.distance_to(e[1]), pd.state if pd else -1, pd.path.size() if pd else 0, dt])
		simdi[id] = [g, p]
	for id in _kd:
		if not simdi.has(id) and _kd[id][0] and Devir.yer_goruluyor(player, _kd[id][1], 40.0):
			_kd_bulgu.append("%.1f SILINDI %s" % [t, _kd[id][1]])
	_kd = simdi


func _dalga() -> void:
	player.global_position = Vector3(0, 0.05, 0)
	player.rotation = Vector3.ZERO
	var duvarlar := [_kutu(Vector3(-9, 2, -13), Vector3(12, 4, 0.8)), _kutu(Vector3(9, 2, -13), Vector3(12, 4, 0.8))]
	var kule := Node3D.new()
	add_child(kule)
	var nobet: Array = []
	for i in 4:
		nobet.append(Garrison.man(kule, Vector3(-4.5 + 3.0 * i, 0, -5.0 - (i % 2)), 0.3 * i, i, ["spear_shield", "bow", "spear", "sword_shield"][i]))
	await _bekle(1.0)
	var specs := []
	for i in 4:
		specs.append({"pos": Vector3(-1.5 + i, 0, -3.5), "blade": "kilij", "shield": i % 2 == 0, "name": "SPK_JANISSARY",
			"look": {"coat": Color("8a2b22"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true}})
	_kd.clear()
	_kd_bulgu.clear()
	var st := {"bitti": false}
	(func() -> void:
		await WaveRunner.run(self, hud, player, [{"specs": specs, "max_active": 2, "skill": 0.3, "allies": 2, "limit": 16.0}], "spathion")
		st["bitti"] = true).call()
	var t := 0.0
	var dovusen := 0
	while t < 60.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		player.hp = Player.MAX_HP
		if t > 1.0 and fmod(t, 4.0) < 2.0:      # sağa sola bakar
			player.rotation.y = sin(t * 0.8) * 0.5
		_kisi_bak(dt, t)
		dovusen = maxi(dovusen, nobet.filter(func(k) -> bool: return is_instance_valid(k) and k.get_parent() is Duelist).size())
		if st["bitti"] and t > 12.0 and nobet.all(func(k) -> bool: return not is_instance_valid(k) or k.has_meta("corpse") or not k.get_parent() is Duelist):
			break
	for b in _kd_bulgu.slice(0, 14):
		print("SAVUNMA      ", b)
	_bak("dalga: nöbetçi dövüşe katıldı", dovusen > 0, "%d kişi t=%.0f" % [dovusen, t])
	_bak("dalga: kimse göz önünde belirmedi, kaybolmadı, sıçramadı", _kd_bulgu.is_empty(), "%d bulgu" % _kd_bulgu.size())
	var ayakta := nobet.filter(func(k) -> bool: return is_instance_valid(k) and not k.has_meta("corpse"))
	await _bekle(2.0)
	_bak("dalga: sağ kalan nöbetçi yerinde", ayakta.all(func(k) -> bool: return k.get_parent() == kule and k.visible and k.rig.lock == 0), "%s" % [ayakta.map(
		func(k) -> Array: return [k.get_parent().name, k.visible, k.rig.lock, k.position.snappedf(0.1)])])
	for w in duvarlar:
		w.queue_free()
	kule.queue_free()


## Kaynar yağ: yanan adam oyuncunun gözü önünde yoktan var olmaz; dipte bekleyen tutuşur
func _yag() -> void:
	player.global_position = Vector3(0, 0.05, 0)
	player.rotation = Vector3.ZERO
	var f := WallFight.new()
	add_child(f)
	await _bekle(0.5)
	_kd.clear()
	_kd_bulgu.clear()
	var dip := Vector3(0, 0, -8.0)
	f._stream(dip + Vector3(0, 6, 3), dip, 2, dip + Vector3(0, 0, 3), 0.1)
	var t := 0.0
	var ilk_yanan := 0
	while t < 12.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		_kisi_bak(get_process_delta_time(), t)
		ilk_yanan = maxi(ilk_yanan, f.burning.size())
	var bekleyen := f._dip.filter(func(e: Dictionary) -> bool: return e["hal"] == "bekle").map(func(e: Dictionary) -> Soldier: return e["s"])
	_bak("yağ: görülen yerde kimse yoktan yanmaz", ilk_yanan == 0, "%d" % ilk_yanan)
	_bak("yağ: iki adam sur dibine koşup bekler", bekleyen.size() == 2, "%s" % [f._dip.map(func(e: Dictionary) -> Array: return [e["hal"], (e["s"] as Node3D).global_position.snappedf(0.1), (e["hedef"] as Vector3).snappedf(0.1)])])
	f._stream(dip + Vector3(0, 6, 3), dip, 2, dip + Vector3(0, 0, 3), 0.1)
	var ayni := 0
	t = 0.0
	while t < 5.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		_kisi_bak(get_process_delta_time(), 12.0 + t)
		ayni = maxi(ayni, f.burning.filter(func(b: Dictionary) -> bool: return b["node"] in bekleyen).size())
	_bak("yağ: tutuşan, bekleyenin kendisi", ayni == 2 and f.burning.size() == 2, "aynı=%d yanan=%d" % [ayni, f.burning.size()])
	for b in _kd_bulgu.slice(0, 8):
		print("SAVUNMA      ", b)
	_bak("yağ: kimse göz önünde belirmedi, kaybolmadı, sıçramadı", _kd_bulgu.is_empty(), "%d bulgu" % _kd_bulgu.size())
	f.queue_free()
