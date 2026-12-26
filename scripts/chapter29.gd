extends Node3D
## Bölüm 29 (Bizans tarafı) — Zincirin Önü (Tolga · 20 Nisan 1453, öğleden sonra, Haliç'in ağzının dışı).
##
## Üç Ceneviz gemisi ve imparatorluğun tahıl gemisi şehre erzak ve asker getirir. Rüzgâr kesilir; Osmanlı kadırgaları
## yüksek bordalı gemileri sarar, gemiler birbirine bağlanıp savaşır. Tolga Kaptan Cattaneo'nun karakasının
## güvertesindedir:
##   1. bordaya takılan kancaların iplerini kes (E basılı). Kesilmeyen ipten biri bordaya çıkar.
##   2. bordaya çıkanlarla güvertede kılıç (StoryDuel; çıkan kadar)
##   3. kadırgalardan atılan ateş çömlekleri: fıçıdan kovayı doldur, ateşe dök (her ateşe iki kova)
##   4. kıyı: Sultan atını denize sürer. Tespit karesi.
##   5. akşam rüzgârı: yelkenler dolar, gemiler zincirden içeri.
##   29.1 Gemi bütün girdi (en çok bir kişi bordaya çıktı, ateş kalmadı) · 29.2 Gemi yaralı girdi
##   --autotest[=lose]   (varsayılan: 29.1; =lose: ipler kesilmez, ateş söndürülmez)

const HOOKS := 6
const HOOK_EVERY := 5.5
const HOOK_LIFE := 9.0
const CUT_NEED := 0.6
const FIRES := 3
const FIRE_TIME := 45.0
const DECK := SeaBattle.CARRACK_DECK
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
const Olay := preload("res://scripts/level/deniz_olay.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const ATIS_ONCE := 1.7               # kanca küpeşteye takılmadan bu kadar önce azap çevirip savurmaya başlar
const TIRMAN_T := 1.8                # ipin son saniyelerinde azap tırmanıyor (ip o anda kesilirse aşağı düşer)
const YOL_T := 6.0                   # Sultan kumsaldan suya
const HALAT_T := 10.0                # gemileri bağlayan halatlar: oyuncu çözmezse tayfa çözer
## İskelede (kıyı tarafı) bordaya yanaşmış kadırga: bütün kancaların altında (karakanın yereli)
const BORDA := Vector3(-(SeaBattle.RAIL_X + SeaBattle.GALLEY_RAIL_X + 0.7), 0.0, 4.0)
## Çevredeki kadırgalar [yer, dönüş]: gövde, mahmuz ve kürekler ne gemilerin ne komşu kadırganın içinde (hesapla dizildi;
## rastgele dizilince üçü Ceneviz gemilerinin içinde kalıyordu). Kıyı tarafı açık: Sultan oradan görünür.
const CEVRE := [[Vector3(62.0, 0, 120.8), 3.56], [Vector3(68.4, 0, 108.5), 3.648], [Vector3(37.7, 0, 119.8), 4.381],
	[Vector3(85.4, 0, 111.4), 2.88], [Vector3(99.1, 0, 123.2), 2.758], [Vector3(100.9, 0, 185.6), 0.977], [Vector3(49.0, 0, 151.4), 4.765]]
## Final: gemiler zincirin (yerel x ≈ 113) hemen dışından Haliç'in içine (+x) yürür; geçtikleri kütükler suya iner
const YOL_BAS := Vector3(93.0, 0.0, 150.0)
const YOL_SON := Vector3(128.0, 0.0, 150.0)
const TAHIL_FINAL := Vector3(-11.0, 0.0, 4.0)      # tahıl gemisi iskelede, karakanın yanında girer
## Bordaya çıkanların kılığı (ipin ucunda görünenle güvertede dövüşen aynı kişi)
const CIKAN := [{"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": false},
	{"coat": Color("6a5040"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "beard": true},
	{"coat": Color("2f5fa8"), "pants": Color("e8e0d0"), "hat": "turban", "mustache": true, "beard": false}]
## Deniz yüzeyi: küpeşteden atılan suya gömülür (Melee)
var sea_y := 0.0

const YARIM := 0.29                  # yarım basamağın yüksekliği (m)

var walls: SeaWalls
var player: Player
var hud: Hud
var cam: TespitCam
var carrack: Node3D
var ships: Array[Node3D] = []
var captain: Person
var horse: Horse
var sultan: Person
var phase := "intro"
var _outcome := ""
var cut := 0
var spawned := 0
var _bot_look := ""
var boarders := 0
var _duel_won := true
var fires_left := 0
var _hooks: Dictionary = {}          # id -> {"node", "life", "stand", "z", "azap"}
var filo: Node3D                     # Osmanlı kadırgaları: finalde geride kalır
var tahil: Node3D                    # imparatorluğun tahıl gemisi
var _atan: Person                    # ateş çömleklerini atan azap (yanaşmış kadırgada)
var _kancaci: Array = []             # yanaşmış kadırgada kanca savuranlar (ilki _atan)
var _ucan := 0                       # havadaki kancalar
var _nis: Array = []                 # [Nisanci, hedef noktasını veren Callable]: iki yanın okçuları
var _asili: Array = []               # küpeşteye asılı azaplar: {"p", "ca", "z", "k", "duck", "ip"}
var _cikan_n := 0
var _taslar: Dictionary = {}         # taşçı -> elindeki taş
var _kovaci: Array = []              # elinde kova bekleyen tayfa
var _halat: Array = []               # yandaki gemiye bağlı halatlar: {"r", "p", "far", "rail", "post"}
var _halat_acik: Dictionary = {}     # id -> _halat kaydı (çözülmeyi bekleyen)
var _yanan := 0                      # süre dolunca tayfanın söndüreceği ateşler
var _carry_c: Carry
var _fires: Dictionary = {}          # id -> {"node", "need"}
var _focus := ""
var _hold := 0.0
var carrying := ""
var _carry: Node3D
var _photo := ""
var _t := 0.0


func _ready() -> void:
	GameState.snapshot(29)
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	walls = SeaWalls.new()
	walls.bolum = "29"     # TAŞIMA 11: --eskisur seçimi (SurSet.eski_istendi)
	walls.in_world = true
	add_child(walls)
	SeaBattle.make_day(walls)
	_build()
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


# ================================================================ sahne

func _build() -> void:
	var d := Vector3(0, 0, 34) - SeaBattle.BATTLE
	var yaw := atan2(-d.x, -d.z)
	carrack = SeaBattle.carrack(self, SeaBattle.BATTLE, yaw, 8, 29)
	# Kancalar düşünce bağıran Cenevizli: güvertedeki tayfadan en yakını (kartta onun yüzü)
	for c: Node in carrack.get_meta("crew"):
		c.set_meta("spk", "SPK_GENOESE")
	ships.append(carrack)
	ships.append(SeaBattle.carrack(self, carrack.to_global(Vector3(7.4, 0, 1.5)), yaw + 0.04, 6, 30))
	ships.append(SeaBattle.carrack(self, carrack.to_global(Vector3(15.0, 0, -2.0)), yaw - 0.05, 6, 31))
	# Dördüncü gemi: imparatorluğun tahıl gemisi ("Dört gemi, yüz kadırga"), sancakta biraz geride
	tahil = SeaBattle.tahil_gemisi(self, carrack)
	ships.append(tahil)
	# Yandaki gemilerin askerleri dövüşe çağrılmaz: iki küpeşte arasından geçemiyor, yardımın yerini dolduruyorlardı
	for s: Node3D in ships.slice(1):
		s.set_meta("no_rally", true)
	filo = Node3D.new()
	filo.name = "Filo"
	add_child(filo)
	# İskele bordasında (kıyı tarafı) bir kadırga yanaşmış, ikincisi mahmuzunu baş omuzluğa dayamış (ikisi aynı hatta,
	# 11 m iç içeydi); çevrede daha fazlası
	var borda := SeaBattle.war_galley(filo, carrack.to_global(BORDA), yaw, true, true)
	SeaBattle.bos_kurekleri_bagla(borda)
	SeaBattle.bos_kurekleri_bagla(SeaBattle.war_galley(filo, carrack.to_global(Vector3(-10.2, 0, -26.7)), yaw - 2.583, true, true))
	# Ateş çömleklerini atan azap: yanaşmış kadırganın orta yolunda, yüzü karakaya
	_atan = Person.new({"coat": Color("8a6a4a"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true})
	_atan.set_meta("no_talk", true)
	_atan.position = Vector3(0, SeaBattle.GALLEY_DECK, -6.2)
	_atan.rotation.y = PI * 0.5
	borda.add_child(_atan)
	_kancaci = [_atan]
	for k in 2:
		var kn := Person.new({"coat": [Color("6a4a3a"), Color("2f5fa8")][k], "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": k == 1})
		kn.set_meta("no_talk", true)
		kn.position = Vector3(0, SeaBattle.GALLEY_DECK, [-9.0, -0.6][k])
		kn.rotation.y = PI * 0.5
		borda.add_child(kn)
		_kancaci.append(kn)
	_okcular(borda)
	var cevre: Array = []
	for i in CEVRE.size():
		cevre.append(SeaBattle.war_galley(filo, CEVRE[i][0], CEVRE[i][1], false, i % 2 == 0))
	SeaBattle.tayfa_kalabalik(filo, cevre)
	# Savaş basamağına çıkan yarım basamak: 57 cm'lik basamağa oyuncu çıkamıyor, kancayı atan kadırgayı küpeştenin üstünden
	# göremiyordu
	SeaBattle._doseme(carrack, Vector3(0.3, YARIM, 14.6), Vector3(-(SeaBattle.RAIL_X - 0.96), DECK + YARIM * 0.5, -0.3))
	var yb: Array = []
	for k in 3:
		var kz := -5.2 + k * 4.87
		yb.append([Vector3(0.31, 0.05, 4.84), Vector3(-(SeaBattle.RAIL_X - 0.96), DECK + YARIM - 0.025, kz), Color("8a6a48").darkened(0.06 * (k % 2))])
		yb.append([Vector3(0.05, YARIM - 0.05, 4.84), Vector3(-(SeaBattle.RAIL_X - 1.08), DECK + (YARIM - 0.05) * 0.5, kz), Color("74573a").darkened(0.06 * ((k + 1) % 2))])
	preload("res://scripts/level/mutfak.gd").kalaslar(carrack, yb)
	# Küpeştenin üstü görünmez duvar (güverteden denize atlanmasın)
	for sx: float in [-1.0, 1.0]:
		var w := Props.solid(carrack, Vector3(0.2, 2.4, 15.2), Vector3(sx * SeaBattle.RAIL_X, SeaBattle.RAIL_TOP + 1.2, -0.3), Color.WHITE)
		w.get_child(0).visible = false
		w.set_meta("no_climb", true)
	captain = Person.new({"coat": Color("2a3a6a"), "pants": Color("2a2226"), "hat": "berretta", "beard": true, "mustache": true,
		"skin": Color("dcae88"), "face": {"nose": "long", "brow": 1.1}})
	captain.set_meta("spk", "SPK_CATTANEO")
	captain.position = Vector3(0.6, DECK, 5.6)
	captain.rotation.y = PI
	carrack.add_child(captain)
	captain.look_target = player
	# Su fıçısı (ana direğin dibinde)
	preload("res://scripts/level/mutfak.gd").su_ficisi(carrack, Vector3(1.2, DECK, 2.6), 0.45, 1.0)
	Props.interactable(carrack, "barrel", Vector3(1.2, 1.4, 1.2), Vector3(1.2, DECK + 0.7, 2.6))
	var sh := SeaBattle.shore(self)
	horse = sh["horse"]
	sultan = sh["sultan"]
	_crew_jobs()


## Savaşın iki yanı da görünür biçimde atar: yakın iki kadırganın okçusu bordaya ve güverteye, kasaralardaki iki Ceneviz arbaletçisi
## kadırgalara (güvertede kimse kimseye atmıyordu). Oklar tayfanın yanına, küpeşteye ve yelkenin dibine saplanır; oyuncudan 2,5 m
## uzağa düşer.
func _okcular(borda: Node3D) -> void:
	var dusman: Array = []
	for y: Vector3 in [Vector3(0.0, SeaBattle.GALLEY_DECK, 8.6), Vector3(-0.35, SeaBattle.GALLEY_DECK, 3.4)]:
		var o := Person.new({"coat": [Color("8a6a4a"), Color("b3262d")][dusman.size()], "pants": Color("e8e0d0"), "hat": ["azap", "bork"][dusman.size()], "mustache": true})
		o.set_meta("no_talk", true)
		borda.add_child(o)
		o.position = y
		o.rotation.y = PI * 0.5
		dusman.append(o)
	for o: Person in dusman:
		_nis.append([Nisanci.tak(o, player, {"silah": "yay", "pay": 0.0, "hasar": 0.0, "bekle": Vector2(4.0, 8.0), "yurur": false}), _guverte_nokta])
	for k in 2:
		var g := Person.new({"coat": [Color("8a8e96"), Color("6a2a24")][k], "pants": Color("2a2226"), "hat": "helm", "mustache": true, "beard": k == 0})
		g.set_meta("gderi_tip", "ceneviz_asker")
		g.set_meta("no_talk", true)
		g.set_meta("no_rally", true)
		carrack.add_child(g)
		g.position = [Vector3(-1.75, 6.42, -9.3), Vector3(-1.75, 7.12, 9.2)][k]
		g.rotation.y = -PI * 0.5
		_nis.append([Nisanci.tak(g, player, {"silah": "arbalet", "pay": 0.0, "hasar": 0.0, "bekle": Vector2(4.0, 8.0), "yurur": false}), _kadirga_nokta])
	for c: Node in carrack.get_meta("crew"):
		if c is Person:
			DostTepki.tak(c as Person, player)
	_ok_dongusu()


func _guverte_nokta() -> Vector3:
	for d in 6:
		var p := _deck(Vector3(randf_range(-3.0, 2.0), 0.02, randf_range(-6.0, 6.0)))
		if p.distance_to(player.global_position) > 2.5:
			return p
	return Vector3.INF


func _kadirga_nokta() -> Vector3:
	var b: Array = CEVRE[[0, 6][randi() % 2]]
	if randf() < 0.5:
		return carrack.to_global(BORDA + Vector3(randf_range(-0.8, 0.8), SeaBattle.GALLEY_DECK, randf_range(5.0, 9.0)))
	return (b[0] as Vector3) + Vector3(randf_range(-1.5, 1.5), SeaBattle.GALLEY_DECK, randf_range(-4.0, 4.0))


func _ok_dongusu() -> void:
	var i := 0
	while is_inside_tree() and phase != "cast" and phase != "wind":
		await get_tree().create_timer(randf_range(1.6, 3.2), false).timeout
		if not is_inside_tree():
			return
		if phase in ["hooks", "fire", "sultan"] and not Stage.fast():
			var n: Node = _nis[i % _nis.size()][0]
			var y: Vector3 = (_nis[i % _nis.size()][1] as Callable).call()
			if is_instance_valid(n) and y != Vector3.INF:
				n.call("at_simdi", y)
		i += 1
	for n: Array in _nis:
		if is_instance_valid(n[0]):
			(n[0] as Node).call("dur")


func _deck(local: Vector3) -> Vector3:
	return carrack.to_global(local + Vector3(0, DECK, 0))


## Güvertedeki tayfa iş başında (yayma P3: savaşın ortasında kollar yanda dikiliyorlardı). İskele (kadırgalar) yanında:
## taş atanlar — taşı iki eliyle tutar, aralıklarla küpeşteden aşağıdaki kadırganın güvertesine atar, ayağının dibindeki
## yığından yenisini alır. Sancak yanında: ikisi yandaki Ceneviz gemisine bağlanan halatı çeker (gemiler birbirine
## bağlanmıştı), ikisi elinde kova bekler.
func _crew_jobs() -> void:
	var ship2: Node3D = ships[1] if ships.size() > 1 else null
	var piles := Dressing.new(2929)          # babalar tek ağda (çizim çağrısı artmasın)
	var tas: Array = []      # atılacak safra taşları: kırık, köşeli (yan yana üç düzgün küreydi, biri ayağın içindeydi)
	for c: Node in carrack.get_meta("crew"):
		var p := c as Person
		if p == null:
			continue
		var sx := signf(p.position.x)
		var z := p.position.z
		if sx < 0.0:
			# Ayağının yanında (basamakta) küçük yığın: altta beş, üstte iki taş
			for k in 7:
				var ust := k >= 5
				tas.append([Vector3(p.position.x + (0.1 if ust else 0.0) + 0.21 * (k % 2), p.position.y + (0.13 if ust else 0.0), z + 0.52 + (0.12 + 0.2 * (k - 5) if ust else 0.19 * (k / 2)) + 0.03 * sin(k * 2.7)), 0.19 - 0.012 * (k % 3), false])
			_stone_loop(p)
		elif ship2 and int(round((z + 5.6) / 2.9)) % 2 == 1:
			# Halat: yandaki geminin iskele küpeştesinden bizim küpeştenin üstünden ellere, oradan güvertedeki babaya
			# (yayma P3 düzeltme turu: ip kollar yana açık tutuluyordu, ucu bacağın arkasında bitiyordu). Tayfa küpeşteye
			# dönük; ip gövdesinin sağ yanından geçer (iki el ipte, biri önde biri belde): içeriden, sırttan bakınca eller
			# ve ip gövdenin yanında görünür. İpin ucu basamağın dibindeki babaya sarılır, artanı babanın yanında kangal.
			var far_pt := carrack.to_local(ship2.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP - 0.1, z - 1.5)))
			var side := 0.24            # tayfanın sağı (+z: küpeşteye, +x'e dönük kişinin sağı)
			var rail := Vector3(SeaBattle.RAIL_X + 0.02, SeaBattle.RAIL_TOP + 0.04, z + side)
			var hy := p.position.y + 0.98
			var hr := Vector3(p.position.x + 0.36, hy + 0.08, z + side)          # öndeki el (sağ)
			var hl := Vector3(p.position.x + 0.02, hy - 0.06, z + side + 0.02)   # belindeki el (sol)
			var post := Vector3(SeaBattle.RAIL_X - 1.12, SeaBattle.CARRACK_DECK, z + side + 0.1)       # baba: basamağın dibinde
			var post_top := post + Vector3(0, 0.46, 0)
			piles.cyl(0.09, 0.5, post + Vector3(0, 0.25, 0), Color("5a3e26"), Vector3.ZERO, 8)
			piles.cyl(0.035, 0.34, post_top - Vector3(0, 0.08, 0), Color("6a4a2c"), Vector3(0, 0, 90), 6)      # babanın çaprazı
			var pts: Array = Stage.sag_points(far_pt, rail, 0.02, 4)
			pts.append_array([hr, hl])
			pts.append_array(Stage.sag_points(hl, post_top + Vector3(0.05, 0.0, 0.0), 0.04, 3).slice(1))
			# Babaya bir tur (sarılı), ucu babanın dibindeki kangala
			for k in 5:
				var a := TAU * k / 4.0 + PI * 0.5
				pts.append(post_top + Vector3(cos(a) * 0.11, -0.03 - k * 0.025, sin(a) * 0.11))
			var coil := post + Vector3(-0.42, 0.0, 0.12)
			pts.append(post + Vector3(-0.12, 0.04, 0.08))
			pts.append(coil + Vector3(0.2, 0.05, 0.0))
			var r := Stage.rope(carrack, pts[0], pts[1], 0.0, 0.024)
			Stage.rope_to(r, pts)
			Stage.rope_coil(carrack, coil, 0.24, 3.0, 0.024)
			Stage.grip_hold(p, carrack, [hl, hr], -1.0, -0.12, {"r": 0.024})      # geriye yaslanıp çeker
			_halat.append({"r": r, "p": p, "far": far_pt, "rail": rail, "post": post_top})
		else:
			p.give_tool("bucket")
			_kovaci.append(p)
	piles.build(carrack)
	var tr2 := RandomNumberGenerator.new()
	tr2.seed = 2930
	preload("res://scripts/level/moloz.gd").serp(carrack, tas, tr2, "AtmaTasi")


## Taş atan: taşı göğsünde iki eliyle tutar; 4-7 sn'de bir küpeşteden aşağıdaki kadırganın güvertesine atar (toz, gümbürtü),
## bir an sonra yığından yenisini alır. Küpeşteye asılı bir azap varsa taşı ona atar. Güvertede dövüş sürerken taş
## elinde bekler; yardıma çağrılan ("yardim") işi bırakır. Akşam rüzgârında (gemi yola çıkınca) durur.
func _stone_loop(p: Person) -> void:
	await get_tree().create_timer(randf_range(0.5, 4.0), false).timeout
	while is_instance_valid(p) and phase != "wind" and is_inside_tree() and not p.has_meta("yardim"):
		var st := EsyaModel.tas(p, 0.15, Vector3(0, 1.12, 0.36), Vector3(1.0, 0.8, 0.9), Color("4a4640"))
		Props.strip_outlines(st)
		Stage.grip_hold(p, p, [Vector3(-0.15, 1.1, 0.34), Vector3(0.15, 1.1, 0.34)], -1.0, 0.0, {"top": true})
		_taslar[p] = st
		await get_tree().create_timer(randf_range(4.0, 7.0), false).timeout
		while phase == "duel" and is_instance_valid(p) and is_instance_valid(st):
			await get_tree().process_frame
		if not is_instance_valid(p) or not is_instance_valid(st) or p.has_meta("yardim"):
			return
		_taslar.erase(p)
		Stage.grip_release(p)
		var from := st.global_position
		var hz := p.position.z + randf_range(-0.6, 0.6)
		for az: Dictionary in _asili:
			if absf(float(az["z"]) - p.position.z) < 3.2:
				hz = float(az["z"])
				az["duck"] = 1.0               # taş başının üstünden geçer: siner
				break
		var land := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 1.6), SeaBattle.GALLEY_DECK + 0.12, hz))
		st.reparent(self)
		var tw := st.create_tween()
		tw.tween_method(func(k: float):
			if is_instance_valid(st):
				st.global_position = from.lerp(land, k * k) + Vector3(0, sin(k * PI) * 0.35, 0), 0.0, 1.0, 0.75)
		tw.tween_callback(func():
			if is_instance_valid(st):
				Audio.sfx("land_thud", -16.0, 1.3)
				get_tree().create_timer(5.0, false).timeout.connect(st.queue_free))      # güvertede kalır, sonra silinir
		await get_tree().create_timer(randf_range(1.2, 2.0), false).timeout


## Eldeki taşlar yığına bırakılır (kimse: hepsi)
func _tas_birak(kimse: Person = null) -> void:
	for p in _taslar.keys():
		if kimse != null and p != kimse:
			continue
		if is_instance_valid(p):
			Stage.grip_release(p)
		if is_instance_valid(_taslar[p]):
			_taslar[p].queue_free()
		_taslar.erase(p)


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH29_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH29_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	Audio.ambience("amb_sea_battle")      # Haliç'in ağzında çarpışma: kürek, dalga, uzak top
	player.global_position = _deck(Vector3(-1.0, 0.05, 3.4))
	player.face(captain.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)             # Tolga'nın eli açık (hiç açılmıyordu; kova havada asılıydı)
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	# Nihat'ı ve kaptanı güvertede serbestken dinler: küpeşteden kadırgalara bakabilir (açılış 27 sn kilitliydi)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ29_KUPESTE"), _deck(Vector3(-SeaBattle.RAIL_X + 0.7, 1.2, 0.4)))
	hud.say_chain([["SPK_NIHAT", "D29_N_01"], ["SPK_CATTANEO", "D29_C_01"], ["SPK_TOLGA", "D29_T_01"], ["SPK_CATTANEO", "D29_C_02"]])
	while hud.chain_busy():
		await get_tree().process_frame
	await _hooks_phase()
	if boarders > 0:
		await _board_fight()
	await _fire_phase()
	await _sultan()
	await _wind()
	await _end_chapter()


## 1. Kancalar: iskele küpeştesine kanca takılır; ipi kesilmezse (HOOK_LIFE) biri bordaya çıkar.
func _hooks_phase() -> void:
	phase = "hooks"
	player.frozen = false
	var next := 1.0
	_update_objective()
	while spawned < HOOKS or not _hooks.is_empty() or _ucan > 0:
		await get_tree().process_frame
		if get_tree().paused:           # duraklatmada ip ömrü dolmaz, kimse bordaya çıkmaz
			continue
		var dt := get_process_delta_time()
		next -= dt
		if spawned < HOOKS and next <= (0.0 if Stage.fast() else ATIS_ONCE) and _hooks.size() + _ucan < 3:
			next = maxf(next, 0.0) + HOOK_EVERY
			_spawn_hook()
		for id in _hooks.keys():
			var h: Dictionary = _hooks[id]
			h["life"] = float(h["life"]) - dt
			if float(h["life"]) < TIRMAN_T:      # ipin ucundaki azap tırmanıyor
				if not h.has("azap"):
					h["azap"] = _azap_cikar(float(h["z"]))
				h["azap"]["k_yol"] = lerpf(1.0, 0.25, clampf(float(h["life"]) / TIRMAN_T, 0.0, 1.0))
			if float(h["life"]) <= 0.0:
				_board(id)
		if GameState.autotest and GameState.autotest_variant != "lose" and not _hooks.is_empty():
			# Bot en eski kancaya gider ve keser. Keseceği kancaya bakar (oyuncu E'ye basmak için ona bakmak zorunda;
			# bot bakmadan kesiyordu, kancalı ip oynanış karesine hiç girmiyordu). Yolu ve zamanlaması aynı.
			var id: String = _hooks.keys()[0]
			if _bot_look != id:
				_bot_look = id
				player.face((_hooks[id]["node"] as Node3D).global_position + Vector3(0, -0.15, 0))
			if float(_hooks[id]["life"]) < HOOK_LIFE - 1.5:
				player.global_position = Person.clear_spot(get_tree(), _hooks[id]["stand"], null, 0.5)    # güvertedeki topun, fıçının içine değil
				_cut(id)
	player.frozen = true
	hud.set_prompt("")
	hud.set_chase("", 0.0)
	hud.set_objective("")


func _spawn_hook() -> void:
	spawned += 1
	var id := "hook_%d" % spawned
	var z := -5.4 + ((spawned * 7) % 6) * 2.0
	var top := _deck(Vector3(-SeaBattle.RAIL_X - 0.1, SeaBattle.RAIL_TOP - DECK, z))
	var bottom := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 2.4), SeaBattle.GALLEY_DECK + 0.6, z))
	# Kancayı aşağıdaki kadırgadan bir azap çevirip savurur; ip elinden uzar (kanca küpeştede kendiliğinden beliriyordu)
	if not Stage.fast():
		var at: Person = _kancaci[0]
		for q: Person in _kancaci:
			if absf(q.global_position.distance_to(bottom)) < absf(at.global_position.distance_to(bottom)) and not q.has_meta("atiyor"):
				at = q
		_ucan += 1
		at.set_meta("atiyor", true)
		await Olay.kanca_at(self, at, top, 0.95)
		_ucan -= 1
		if is_instance_valid(at):
			at.remove_meta("atiyor")
		if phase != "hooks" or not is_inside_tree():
			return
	DostTepki.tehdit(get_tree(), top, "tas")
	# Burgulu ip, kadırganın küpeştesine bağlı (yayma P3). Kanca küpeştenin üstüne oturur, ipin düğümü ve gergin
	# parçası küpeştenin üstünden geçer: kesmeye gelen oyuncu (küpeştenin 1 m içi) ipi görür
	var n := SeaBattle.hook_line(self, top, bottom, 0.06, carrack.global_transform.basis.x * 0.22)
	Props.interactable(n, id, Vector3(1.0, 1.4, 1.0), Vector3(0.6, -0.4, 0)).global_position = top + carrack.global_transform.basis.x * 0.6 - Vector3(0, 0.4, 0)
	_hooks[id] = {"node": n, "life": HOOK_LIFE, "z": z, "stand": _deck(Vector3(-SeaBattle.RAIL_X + 1.0, 0.05, z))}
	Audio.sfx("kick_metal", -6.0, 1.5)
	hud.bark("SPK_GENOESE", "D29_S_HOOK", 2.0)
	_update_objective()


func _update_objective() -> void:
	if phase == "hooks":
		var look := Vector3.INF
		if not _hooks.is_empty():
			look = (_hooks[_hooks.keys()[0]]["node"] as Node3D).global_position
		hud.set_objective(tr("UI_OBJ29_HOOKS") % [cut, HOOKS], look if look != Vector3.INF else null)
	elif phase == "fire":
		# Kova boşken işaret su fıçısında, doluyken ateşte (hep ateşi gösteriyordu, fıçı işaretsizdi)
		var look2: Variant = null
		if carrying != "water":
			look2 = hud.spot("barrel")
		elif not _fires.is_empty():
			look2 = (_fires[_fires.keys()[0]]["node"] as Node3D).global_position
		hud.set_objective(tr("UI_OBJ29_FIRE") % fires_left, look2)


func _cut(id: String) -> void:
	if not _hooks.has(id):
		return
	var n: Node3D = _hooks[id]["node"]
	if _hooks[id].has("azap"):
		_dusur(_hooks[id]["azap"])
	_hooks.erase(id)
	cut += 1
	Audio.sfx("pick_tap", -4.0, 0.8)
	SeaBattle.cut_hook(n, sea_y)       # kopan ip kadırgadan sarkar, kanca suya düşer (yayma P3; anında siliniyordu)
	player.hand_gesture("reach")       # ipi kesen el
	_hold = 0.0
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	_update_objective()


## Kesilmeyen ipten bir azap bordaya çıkar: küpeşteye asılı kalır, taşçılar onu dövüş başlayana dek oyalar (ip de adam
## da o anda yok oluyordu). Dövüş en çok üç kişi: dördüncüden sonrası taşla aşağı düşürülür.
func _board(id: String) -> void:
	var n: Node3D = _hooks[id]["node"]
	var az: Dictionary = _hooks[id].get("azap", {})
	_hooks.erase(id)
	boarders += 1
	for ch in n.get_children():
		if ch is StaticBody3D:
			ch.queue_free()             # ip artık kesilmez
	if not az.is_empty():
		az["ip"] = n
		az["k_yol"] = 1.0
		if boarders <= 3:
			_asili.append(az)
		else:
			_tasla_dusur(az)
	hud.bark("SPK_CATTANEO", "D29_C_BOARD", 2.5)
	Audio.stinger("warn", -8.0)
	_update_objective()


## İpin ucunda tırmanan azap: gövdesi küpeştenin dışında; tepede elleri küpeştenin üstünde, başı ve omuzları görünür
func _azap_cikar(z: float) -> Dictionary:
	var k := _cikan_n % CIKAN.size()
	_cikan_n += 1
	var p := Person.new((CIKAN[k] as Dictionary).duplicate())
	for m: String in ["no_talk", "climber", "no_audit", "no_rally"]:
		p.set_meta(m, true)
	add_child(p)
	p.global_position = carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 0.6), SeaBattle.GALLEY_DECK, z))
	var out := -carrack.global_transform.basis.x.normalized()
	var ca: Node = CLIMB.attach(p, null, 0.0, "")
	# Borda başa ve kıça doğru yükselir (SeaBattle.carrack kesitleri): eller kaplamanın içinden çıkmasın
	var ust := maxf(SeaBattle.RAIL_TOP, remap(z, -3.0, -9.0, 5.72, 6.5) if z < 0.0 else remap(z, 4.0, 9.0, 5.74, 7.3))
	var dip := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 0.7), SeaBattle.GALLEY_DECK, z))
	var tepe := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 0.2), ust + 0.06, z))
	ca.set_line(dip, tepe, out, fposmod(dip.distance_to(tepe) - 0.06, 0.36) + 0.001, 0.36, 0.5)      # en üst tutuş küpeştenin üstü
	var az := {"p": p, "ca": ca, "z": z, "k": k, "duck": 0.0, "k_yol": 0.25, "cek": 0.0}
	# Küpeşteye varırken bacakları aşağı sallanır (basamakta gibi bükülü dizi ve kaftanı bordadan güverteye taşıyordu)
	var rg: Rig = p.rig
	var tw := p.create_tween().set_loops()
	tw.tween_method(func(_t: float):
		if not is_instance_valid(p) or not is_instance_valid(ca) or ca.state == "off":
			return
		var w := smoothstep(0.5, 0.8, float(az["k_yol"]))
		for b: Array in [[rg.leg_l, rg.knee_l, 0.14, 0.3], [rg.leg_r, rg.knee_r, 0.06, 0.5]]:
			if b[0] and b[1]:
				(b[0] as Node3D).quaternion = (b[0] as Node3D).quaternion.slerp(Quaternion.from_euler(Vector3(b[2], 0, 0)), w)
				(b[1] as Node3D).quaternion = (b[1] as Node3D).quaternion.slerp(Quaternion.from_euler(Vector3(b[3], 0, 0)), w), 0.0, 1.0, 1.0)
	return az


func _azap_kos(delta: float) -> void:
	var hepsi := _asili.duplicate()
	for id in _hooks:
		if _hooks[id].has("azap"):
			hepsi.append(_hooks[id]["azap"])
	for az: Dictionary in hepsi:
		var ca = az["ca"]
		if not is_instance_valid(ca):
			continue
		az["duck"] = move_toward(float(az["duck"]), 0.0, delta * 0.7)
		var sin_ := smoothstep(0.0, 0.5, float(az["duck"]))
		ca.follow_frac(float(az["k_yol"]) - 0.22 * sin_)
		# Tepede iki eli küpeştede, kendini çeker (0,2'nin üstünde el sallar: ClimbAnim.peek)
		az["cek"] = move_toward(float(az["cek"]), 0.19 if float(az["k_yol"]) >= 1.0 and sin_ < 0.05 else 0.0, delta * 0.5)
		ca.peek = az["cek"]


## İpi kesilen ya da taş yiyen azap aşağıdaki kadırgaya düşer
func _dusur(az: Dictionary) -> void:
	var p = az["p"]
	if not is_instance_valid(p):
		return
	if is_instance_valid(az["ca"]):
		az["ca"].release(true, "fall")
	Audio.sfx_at("fall_scream", p, -8.0)
	var from: Vector3 = p.global_position
	var to := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 1.7), SeaBattle.GALLEY_DECK, float(az["z"])))
	var tw: Tween = p.create_tween()
	tw.tween_method(func(t: float):
		if is_instance_valid(p):
			p.global_position = Vector3(lerpf(from.x, to.x, t), lerpf(from.y, to.y, t * t), lerpf(from.z, to.z, t))
			p.rotation.x = -t * 1.3, 0.0, 1.0, 0.05 if Stage.fast() else 0.9)
	tw.tween_callback(func():
		Audio.sfx("land_thud", -10.0)
		if is_instance_valid(p):
			p.queue_free())


func _tasla_dusur(az: Dictionary) -> void:
	_asili.append(az)               # taşçılar onu da görür
	await get_tree().create_timer(1.4, false).timeout
	_asili.erase(az)
	Audio.sfx("land_thud", -6.0, 1.3)
	_dusur(az)
	SeaBattle.cut_hook(az["ip"], sea_y)


## 2. Bordaya çıkanlarla güvertede: kadırganın güvertesinden kanca ipine tırmanır, küpeşteden güverteye atlarlar
## (yoktan belirmezler). Küpeşteye itilen, tekmelenen denize ya da kadırganın güvertesine düşer.
func _board_fight() -> void:
	phase = "duel"
	player.frozen = false
	hud.soz_akisi([["SPK_CATTANEO", "D29_C_DUEL"]], {"is": true})      # adamlar tırmanırken bağırır (donup dinleniyordu)
	var specs := []
	var lanes := []
	var ipler := []
	var orta := 0.0
	for k in mini(boarders, 3):
		var az: Dictionary = _asili[k] if k < _asili.size() else {"z": -2.0 + k * 2.2, "k": k}
		var z: float = az["z"]
		orta += z / mini(boarders, 3)
		specs.append({"pos": _deck(Vector3(-SeaBattle.RAIL_X + 1.2, 0, z)), "blade": "kilij", "shield": k % 2 == 0,
			"name": "SPK_SOLDIER", "look": (CIKAN[int(az["k"])] as Dictionary).duplicate()})
		var top := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 0.5), SeaBattle.RAIL_TOP - 1.3, z))
		var bottom := carrack.to_global(Vector3(-(SeaBattle.RAIL_X + 2.4), SeaBattle.GALLEY_DECK, z))
		ipler.append(az["ip"] if az.has("ip") else SeaBattle.hook_line(self, _deck(Vector3(-SeaBattle.RAIL_X - 0.1, SeaBattle.RAIL_TOP - DECK, z)),
			bottom + Vector3(0, 0.6, 0), 0.06, carrack.global_transform.basis.x * 0.22))
		lanes.append({"base": bottom, "top": top, "land": _deck(Vector3(-SeaBattle.RAIL_X + 1.0, 0, z))})
		if az.has("p"):
			# Küpeştedeki azap, dövüşçü tepeye varıp atlayana dek görünür (WaveRunner: 0,7 sn arayla, saniyede 1,35 m)
			get_tree().create_timer(0.7 * k + bottom.distance_to(top) / 1.35, false).timeout.connect(func():
				if is_instance_valid(az["p"]):
					az["p"].queue_free())
	_asili.clear()
	var yardim := _yardim_cagir(orta)
	child_entered_tree.connect(_esya_dustu)
	player.frozen = false
	var r: Dictionary = await StoryDuel.fight(self, hud, player, specs, "spathion", 0.38, 75.0, {"ladders": lanes})
	_duel_won = r["won"]
	player.frozen = true
	phase = "duel_son"
	child_entered_tree.disconnect(_esya_dustu)
	for ip: Node3D in ipler:
		SeaBattle.cut_hook(ip, sea_y)       # boş kalan ipler kesilir (gemiyle birlikte havada gidiyordu)
	for c: Node in carrack.get_meta("crew"):
		if is_instance_valid(c):
			c.set("look_target", null)
			if c is Person and (c as Person).visible:
				_cesetten_cekil(c)
	for p: Person in yardim:
		_yardim_bitti(p)
	player.sheathe_blade()                  # sırada kova var (indirilmiş kılıç ateş çömlekleri düşerken elde kalıyordu)
	player.frozen = false
	await hud.soz_akisi([["SPK_TOLGA", "D29_T_DUEL" if _duel_won else "D29_T_LOST"]])


## Dövüşe en yakın iki taşçı taşı bırakıp yardıma gelir (StoryDuel'in tasarlanmış dost sayısı); öbürleri başını çevirir.
func _yardim_cagir(z: float) -> Array:
	var tas: Array = []
	for c: Node in carrack.get_meta("crew"):
		var p := c as Person
		if p == null:
			continue
		p.look_target = player
		if p.position.x < 0.0:
			tas.append(p)
	tas.sort_custom(func(a: Person, b: Person): return absf(a.position.z - z) < absf(b.position.z - z))
	tas = tas.slice(0, 2)
	for p: Person in tas:
		p.set_meta("yardim", true)
		p.remove_meta("spk")              # Melee konuşan işaretlisini çağırmaz
		_tas_birak(p)
	return tas


## Yardıma gelen yerine dönünce işine döner (düşen dönmez)
func _yardim_bitti(p: Person) -> void:
	p.set_meta("spk", "SPK_GENOESE")
	var t := 0.0
	while is_instance_valid(p) and not p.visible and t < 9.0:
		await get_tree().process_frame
		if get_tree().paused:           # menüde dönüş yolu durur, süre de dursun (taşçı eli boş kalıyordu)
			continue
		t += get_process_delta_time()
	if is_instance_valid(p) and p.visible:
		p.remove_meta("yardim")
		_cesetten_cekil(p)
		_stone_loop(p)


## Ayağının dibine biri yığıldıysa tayfa küpeşte boyunca bir iki adım açılır (cesedin üstünde dikiliyordu)
func _cesetten_cekil(p: Person) -> void:
	var dolu: Array = []
	for d in get_children():
		if d is Duelist and (d as Duelist).state == Duelist.St.DEAD and (d as Duelist).visible:
			var l := carrack.to_local((d as Duelist).global_position)
			if absf(l.x - p.position.x) < 1.0:
				dolu.append(l.z)
	if not dolu.any(func(z: float): return absf(z - p.position.z) < 1.0):
		return
	for c: Node in carrack.get_meta("crew"):
		if c is Person and c != p and signf((c as Person).position.x) == signf(p.position.x):
			dolu.append((c as Person).position.z)
	for dz: float in [1.1, -1.1, 1.6, -1.6, 2.1, -2.1]:
		var z := p.position.z + dz
		if absf(z) < 6.4 and not dolu.any(func(q: float): return absf(q - z) < 0.95):
			p.create_tween().tween_property(p, "position:z", z, 0.05 if Stage.fast() else 0.6).set_trans(Tween.TRANS_SINE)
			return


## Dövüşte elden düşen kalkan ya da kılıç havada kalırsa altındaki döşemeye düşer: küpeşteye denk gelen kalkan (görünmez
## korkuluk görünen tahtadan geniş) yanında, basamaktaki rakibin bıraktığı kılıç güvertenin 0,6 m üstünde asılı duruyordu
func _esya_dustu(n: Node) -> void:
	var elden := false
	for d in get_children():
		if d is Duelist and ((d as Duelist).sword == n or (d as Duelist).shield == n):
			elden = true
	if not elden:
		return
	await get_tree().create_timer(0.55, false).timeout      # Duelist.drop_weapons 0,5 sn'de yere yatırır
	if not is_instance_valid(n) or n.get_parent() != self:
		return
	var w := n as Node3D
	var l := carrack.to_local(w.global_position)
	var x := absf(l.x)
	var y := DECK
	if x > SeaBattle.RAIL_X + 0.5:
		if l.x > 0.0 or l.y < SeaBattle.GALLEY_DECK + 0.5:
			return
		x = SeaBattle.RAIL_X + 1.6              # küpeşteden aşan aşağıdaki kadırgaya düşer
		y = SeaBattle.GALLEY_DECK
	elif x > SeaBattle.RAIL_X - 0.81:
		if l.y < DECK + SeaBattle.STEP_H - 0.15:
			x = SeaBattle.RAIL_X - 1.1          # basamağın içinde kalan güverteye
		else:
			x = minf(x, SeaBattle.RAIL_X - 0.5)
			y = DECK + SeaBattle.STEP_H
	if absf(l.y - y) < 0.15 and absf(absf(l.x) - x) < 0.02:
		return
	var yere := carrack.to_global(Vector3(signf(l.x) * x, y + 0.05, l.z))
	var tw := w.create_tween()
	tw.tween_property(w, "global_position", yere, 0.3 if y >= DECK else 0.8).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(Audio.sfx.bind("kick_metal", -16.0, 0.7))


## Kadırgadan atılan ateş çömleği yay çizerek güverteye düşer, kırılır (ateş güvertede kendiliğinden beliriyordu).
## Yanaşmış kadırgadaki azabın elinden çıkar (denizin üstünde, dost geminin üstünde havada beliriyordu).
func _pot_flies(at: Vector3) -> void:
	await Olay.comlek_at(self, _atan, at, 0.8, 4.0)      # başının üstüne kaldırır, küpeşteyi ve tayfayı aşırır
	Audio.sfx("land_thud", -8.0)        # çömlek güverteye çarpar
	DostTepki.tehdit(get_tree(), at, "tas")


## Oyuncunun başı noktaya yumuşakça döner
func _bak_yumusak(nokta: Vector3) -> void:
	if Stage.fast():
		player.face(nokta)
		return
	var to := nokta - player.camera.global_position
	var tw := player.create_tween().set_parallel(true)
	tw.tween_property(player, "rotation:y", player.rotation.y + wrapf(atan2(-to.x, -to.z) - player.rotation.y, -PI, PI), 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player.camera, "rotation:x", atan2(to.y, Vector2(to.x, to.z).length()), 0.5).set_trans(Tween.TRANS_SINE)


## 3. Ateş çömlekleri: güverteye üç ateş düşer. Fıçıdan kova, ateşe iki kova.
func _fire_phase() -> void:
	phase = "fire"
	# Çömlekler düşerken oyuncu serbesttir: atanı görür, düşen ilk ateşe hemen koşabilir (üçü de düşene dek donuk seyrediyordu)
	player.frozen = Stage.fast()
	hud.soz_akisi([["SPK_CATTANEO", "D29_C_FIRE"]], {"is": true})
	_bak_yumusak(carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.RAIL_TOP + 1.2, BORDA.z - 6.2)))      # atışlar oradan
	fires_left = 0
	var spots := [Vector3(-1.8, 0, -4.6), Vector3(0.6, 0, -1.6), Vector3(-1.6, 0, 1.2)]
	for i in FIRES:
		var at := _deck(spots[i] + Vector3(0, 0.05, 0))
		await _pot_flies(at)
		var f := Vfx.fire(self, at, 0.7)
		var id := "fire_%d" % i
		Props.interactable(f, id, Vector3(1.4, 1.2, 1.4), Vector3(0, 0.5, 0))
		_fires[id] = {"node": f, "need": 2}
		fires_left += 1
		_update_objective()
		Audio.sfx("fire_crackle", -10.0, 1.0)
	player.frozen = false
	_update_objective()
	var t := 0.0
	var bot := 0.0
	while fires_left > 0 and t < FIRE_TIME:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		if GameState.autotest and GameState.autotest_variant != "lose":
			bot -= dt
			if bot <= 0.0:
				bot = 1.0
				if carrying == "":
					_on_interact("barrel")
				else:
					_on_interact(_fires.keys()[0])
		elif GameState.autotest and t > 3.0:
			break
	player.frozen = true
	_drop()
	hud.set_prompt("")
	hud.set_objective("")
	if fires_left > 0:
		_tayfa_sondurur()
	player.frozen = false
	await hud.soz_akisi([["SPK_TOLGA", "D29_T_FIRE_OK" if fires_left == 0 else "D29_T_FIRE_BAD"]])
	var bek := 0.0
	while _yanan > 0 and bek < 6.0:      # söz geçilse de ateş sönmeden kıyıya dönülmez
		await get_tree().process_frame
		if get_tree().paused:           # menüde tayfa durur, bekleme de dursun
			continue
		bek += get_process_delta_time()


## Süre dolduysa kalan ateşleri kova bekleyen iki tayfa söndürür (Tolga bunu söylerken ateşler bölüm sonuna dek
## yanıyor, gemiyle birlikte gidiyordu). Sonuç değişmez: fires_left sayılmış kalır.
func _tayfa_sondurur() -> void:
	var kalan: Array = _fires.values()
	_fires.clear()
	_yanan = kalan.size()
	for j in _kovaci.size():
		var pay: Array = []
		for i in kalan.size():
			if i % _kovaci.size() == j:
				pay.append(kalan[i]["node"])
		if not pay.is_empty():
			_sondur(_kovaci[j], pay)


func _sondur(p: Person, atesler: Array) -> void:
	var ev := p.global_position
	var yon := p.rotation.y
	p.set_meta("isbasi", true)
	for n: Node3D in atesler:
		var at := n.global_position
		var yan := p.global_position - at
		yan.y = 0.0
		await Stage.walk_on_ground(p, at + yan.normalized() * 0.95, _guverte_y, 2.8, at)
		if not is_instance_valid(p) or not is_instance_valid(n):
			_yanan -= 1
			continue
		p.reach_to(at + Vector3(0, 0.5, 0), 0.4)
		Vfx.splash(self, at + Vector3(0, 0.3, 0), 0.5)
		Vfx.steam(self, at + Vector3(0, 0.3, 0), true, 3.0)
		Audio.sfx("splash", -8.0, 1.2)
		var tw := n.create_tween()
		tw.tween_property(n, "scale", Vector3.ONE * 0.05, 0.05 if Stage.fast() else 0.6)
		tw.tween_callback(n.queue_free)
		_yanan -= 1
		if _yanan == 0:
			Vfx.smoke_wisp(self, at + Vector3(0, 0.08, 0), 1.6)      # "Biri hâlâ tütüyor"
		await get_tree().create_timer(0.7, false).timeout
	if is_instance_valid(p):
		await Stage.walk_on_ground(p, ev, _guverte_y, 2.2)
		p.rotation.y = yon
		p.remove_meta("isbasi")


## Güvertenin yüksekliği: küpeşte dibinde savaş basamağı
func _guverte_y(x: float, z: float) -> float:
	var lx := absf(carrack.to_local(Vector3(x, 0, z)).x)
	return carrack.global_position.y + DECK + SeaBattle.STEP_H * smoothstep(SeaBattle.RAIL_X - 1.18, SeaBattle.RAIL_X - 0.78, lx)


## 4. Kıyıda Sultan (tespit karesi)
func _sultan() -> void:
	phase = "sultan"
	await hud.soz_akisi([["SPK_CATTANEO", "D29_C_SHORE"]], {"is": true})
	player.frozen = true
	_sultan_yurur()          # Tolga küpeşteye giderken at kumsaldan iner
	# Küpeşte boyunca tayfanın arasındaki boşluk (z 1,65): kıyı önünde kimse durmaz
	# Tolga küpeşteye yürür (göz önünde ışınlanıyordu)
	await Stage.walk_player(player, _deck(Vector3(-SeaBattle.RAIL_X + 0.95, 0.05, 1.65)), 0.0, sultan.global_position + Vector3(0, 1.8, 0))
	player.face(sultan.global_position + Vector3(0, 1.8, 0))
	# Tolga makineyle küpeşteye gelince yanındaki tayfa bir adım geri çekilir: Sultan denize at sürdükçe görüş çizgisi
	# kıça doğru kayar, kıçtaki adam kareye girip yarısını kapatıyordu (v0.88). Kare çekilince yerine döner (güverte
	# ortasında kalsa kaptanın sonraki repliklerinde kartın önüne giriyor).
	var stepped := {}
	for c: Node in carrack.get_meta("crew"):
		var cp := c as Node3D
		if cp and not cp.has_meta("isbasi") and cp.global_position.distance_to(player.global_position) < 4.5:
			stepped[cp] = cp.position
			var back := cp.position - Vector3(signf(cp.position.x) * 1.7, 0, 0)
			back.y = SeaBattle.CARRACK_DECK          # savaş basamağından güverteye iner (basamak yüksekliğinde havada kalıyordu)
			var cto := Person.clear_spot(get_tree(), carrack.to_global(back), cp, 0.5)
			if Stage.fast():
				cp.global_position = cto
			else:
				create_tween().tween_property(cp, "global_position", cto, 0.8)     # bir adım geri çekilir (tek karede kayıyordu)
	var target := Node3D.new()
	sultan.add_child(target)
	target.position = Vector3(0, 1.6, 0)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ29_PHOTO"), sultan, 4.5)      # işaret Sultan'la birlikte suya iner, vizörde üstünü örtmez
	cam = TespitCam.new(player, hud, target, "siege29")
	hud.add_child(cam)
	cam.max_dist = 80.0
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String): _photo = path)
	var fov0 := player.camera.fov
	var t := 0.0
	var suda := -1.0           # atın suya girdiği an
	var said := false
	while (not cam.done or t < suda + 2.0) and t < (14.0 if GameState.autotest else 40.0):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if suda < 0.0 and SeaBattle.denizde(horse, 0.6):
			suda = t
			create_tween().tween_property(player.camera, "fov", 44.0, 0.8)      # makine yakınlaştırır: Sultan 50 m ötede bir noktaydı
			cam.start()        # kare ancak Sultan sudayken çekilir (tutanak: "Kıyıda Sultan suyun içindeydi")
		if suda >= 0.0 and t > suda + 0.8 and not said:
			said = true
			hud.bark("SPK_FATIH", "D29O_F_SEA", 4.0)
	SeaBattle.ride_in(horse, 1.0)
	cam.stop()
	create_tween().tween_property(player.camera, "fov", fov0, 0.4)
	for cp: Node3D in stepped:
		if is_instance_valid(cp):
			cp.position = stepped[cp]
	if _photo != "":
		GameState.bump_stat("horse_sea", 1, true)
	hud.set_objective("")
	await hud.soz_akisi([["SPK_TOLGA", "D29_T_SULTAN"], ["SPK_NIHAT", "D29_N_SULTAN"]])


## Sultan atını kumsaldan denize sürer; atın ayağı suya değince su sıçrar
func _sultan_yurur() -> void:
	var t := 0.0
	var girdi := false
	while t < YOL_T:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		SeaBattle.ride_in(horse, t / YOL_T)
		if not girdi and SeaBattle.denizde(horse):
			girdi = true
			Vfx.splash(self, Vector3(horse.position.x, sea_y + 0.1, horse.position.z - 1.0), 1.2)


## Güvertede kalanlar (dövüşten sonra nefeslenen dost askerler, yatan düşmanlar, düşen kılıçlar) gemiyle birlikte
## gitsin: sahnenin kökündeydiler, gemi yelken açınca yerlerinde kalıyor, kasara perdesi içlerinden geçip denizin
## üstünde asılı kalıyorlardı.
func _board_cargo() -> void:
	for c in get_children():
		var n := c as Node3D
		if n == null or n == carrack or n in ships or n == player or n is Camera3D or not n.is_inside_tree():
			continue
		var lp := carrack.to_local(n.global_position)
		if absf(lp.x) < SeaBattle.RAIL_X + 0.4 and absf(lp.z) < 12.0 and lp.y > DECK - 0.6 and lp.y < DECK + 4.0:
			n.reparent(carrack, true)


## "Halatları bırakın!": gemileri birbirine bağlayan iki halat babalarından kesilir (kancadaki gibi E basılı). Oyuncu
## yetişmezse tayfa çözer; sonuca etkisi yok.
func _halatlar() -> void:
	for i in _halat.size():
		var id := "halat_%d" % i
		var h: Dictionary = _halat[i]
		h["kutu"] = Props.interactable(carrack, id, Vector3(0.9, 1.3, 0.9), (h["post"] as Vector3) + Vector3(0, 0.15, 0))
		_halat_acik[id] = h
	player.frozen = false
	hud.set_objective(tr("UI_PROMPT29_CUT"), hud.spot(_halat_acik.keys()), 0.6)
	var t := 0.0
	while not _halat_acik.is_empty() and t < HALAT_T:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if GameState.autotest and t > 0.6:
			_halat_kes(_halat_acik.keys()[0])
	for id: String in _halat_acik.keys():
		_halat_kes(id)
	player.frozen = true
	hud.set_objective("")
	await get_tree().create_timer(0.6, false).timeout      # son halat denize düşsün


func _halat_kes(id: String) -> void:
	var h: Dictionary = _halat_acik[id]
	_halat_acik.erase(id)
	_hold = 0.0
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	Audio.sfx("pick_tap", -4.0, 0.8)
	Stage.grip_release(h["p"])
	if is_instance_valid(h["kutu"]):
		h["kutu"].queue_free()
	# Kopan ip yandaki geminin küpeştesinden sarkar; babada kısa bir ucu kalır
	var r: MeshInstance3D = h["r"]
	var far: Vector3 = h["far"]
	var rail: Vector3 = h["rail"]
	var post: Vector3 = h["post"]
	Stage.rope(carrack, post + Vector3(0.05, 0, 0), post + Vector3(0.42, -0.43, -0.12), 0.0, 0.024)
	var tw := r.create_tween()
	tw.tween_method(func(k: float):
		if is_instance_valid(r):
			Stage.rope_to(r, Stage.sag_points(far, rail.lerp(far + Vector3(-0.12, -2.8, 0.1), k * k), 0.25 * (1.0 - k), 6)), 0.0, 1.0, 0.05 if Stage.fast() else 0.8)


## 5. Akşam rüzgârı: gemiler zincirden içeri (Tolga güvertede, gemiyle birlikte). Kısa kararmada akşam olur, gemiler
## zincirin hemen dışına gelir, kadırgalar geride kalır; zincirin önlerindeki parçası suya iner.
func _wind() -> void:
	phase = "cast"
	hud.soz_akisi([["SPK_CATTANEO", "D29_C_WIND"]], {"is": true})      # emir, halatlara koşarken duyulur
	await _halatlar()
	await hud.soz_bitsin()
	phase = "wind"
	await hud.fade_to(1.0, 0.35)
	SeaBattle.make_dusk(walls)
	_tas_birak()
	_board_cargo()
	filo.position.x -= 42.0
	var kapi := SeaBattle.zincir_kapisi(walls, 133.0, 172.0)
	var eski := carrack.global_transform
	var yeni := Transform3D(Basis(Vector3.UP, -PI * 0.5), YOL_BAS)
	var starts: Array = []
	for s: Node3D in ships:
		var yerel := eski.affine_inverse() * s.global_transform
		if s == tahil:
			yerel.origin = TAHIL_FINAL
		s.global_transform = yeni * yerel
		starts.append(s.global_position)
	var local := Vector3(-1.6, DECK + 0.05, 3.2)
	player.global_position = carrack.to_global(local)
	player.face(carrack.to_global(Vector3(0.0, DECK + 9.0, -7.0)))      # dolan yelkenler
	await hud.fade_to(0.0, 0.5)
	Audio.sfx("whoosh_fly", -4.0, 0.6)
	player.free_look = true              # gemi giderken başını çevirebilir (9 sn kilitliydi)
	var t := 0.0
	var acildi := false
	while t < 9.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, t / 9.0)
		for i in ships.size():
			SeaBattle.fill_sails(ships[i], clampf(t / 2.0, 0.0, 1.0))
			ships[i].global_position = (starts[i] as Vector3) + (YOL_SON - YOL_BAS) * k
		if kapi:
			kapi.position.y = -3.6 * smoothstep(0.3, 2.2, t)
		if not acildi and t > 0.3:
			acildi = true
			Audio.sfx("kick_metal", -6.0, 0.5)
		player.global_position = carrack.to_global(local)
	_outcome = "29.1" if boarders <= 1 and fires_left == 0 else "29.2"
	# Yaralı girişte "sıfır kayıp" denmez (güvertede kılıç ve ateş varken de söyleniyordu)
	await hud.say("SPK_CATTANEO", "D29_C_END" if _outcome == "29.1" else "D29_C_END_HURT")
	await hud.say("SPK_TOLGA", "D29_T_END")
	await hud.say("SPK_NIHAT", "D29_N_END")
	player.free_look = false
	# "İplerin bazısı kaldı" yalnız ip kaldıysa (hepsi kesilip ateş kaldığında da yazıyordu)
	Siege.record(29, _photo, "SIEGE_NOTE_29_2_ATES" if _outcome == "29.2" and boarders == 0 else "SIEGE_NOTE_29_%s" % _outcome.split(".")[1])


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	_focus = id
	var k := ""
	if id.begins_with("hook_") and phase == "hooks" and _hooks.has(id):
		k = "UI_PROMPT29_CUT"
	elif phase == "cast" and _halat_acik.has(id):
		k = "UI_PROMPT29_CUT"
	elif id == "barrel" and phase == "fire" and carrying == "":
		k = "UI_PROMPT29_FILL"
	elif id.begins_with("fire_") and phase == "fire" and carrying == "water" and _fires.has(id):
		k = "UI_PROMPT29_POUR"
	hud.set_prompt(tr(k) if k != "" else "")


func _on_interact(id: String) -> void:
	if phase != "fire":
		return
	if id == "barrel" and carrying == "":
		_pick()
	elif id.begins_with("fire_") and carrying == "water" and _fires.has(id):
		# Güverte sallanırken koşan kovanın suyunu döker (Carry dengesi): iki kez taşan kova yangına yetmez, yeniden doldurulur
		var empty := is_instance_valid(_carry_c) and _carry_c.fill < 0.4
		_pour((_fires[id]["node"] as Node3D).global_position + Vector3(0, 0.3, 0), empty)
		_drop()
		if empty:
			Audio.sfx("splash", -14.0, 1.6)
			hud.bark("SPK_TOLGA", "D_CARRY_EMPTY", 2.4)
			_update_objective()
			_on_focus(_focus)             # elde su yok: "suyu dök" yazısı kalmasın
			return
		Audio.sfx("splash", -6.0, 1.2)
		var f: Dictionary = _fires[id]
		var n: Node3D = f["node"]
		Vfx.steam(self, n.global_position + Vector3(0, 0.4, 0), false, 2.5)
		f["need"] = int(f["need"]) - 1
		n.scale = Vector3.ONE * 0.55
		if int(f["need"]) <= 0:
			_fires.erase(id)
			n.queue_free()
			fires_left -= 1
		_update_objective()
		_on_focus(_focus)


func _pick() -> void:
	carrying = "water"
	_carry = Node3D.new()
	_carry.position = Vector3(-0.32, -0.6, -0.72)
	player.camera.add_child(_carry)
	player.free_hold = Vector3(-0.32, -0.38, -0.72)       # sol el kovanın kenarında (kova havada asılıydı)
	_carry_c = Carry.attach(player, _carry, {"weight": 0.6, "balance": true})
	Props.cyl(_carry, 0.16, 0.3, Vector3.ZERO, Color("6a4a2c"), Vector3.ZERO, 8, 0.19)
	Props.cyl(_carry, 0.15, 0.02, Vector3(0, 0.14, 0), Color("4a7aa8"), Vector3.ZERO, 8)
	EsyaModel.degistir(_carry, "esya_kova", {"e": EsyaModel._DUZ_E, "k": Vector3(1, 0, 1), "y": "merkez", "golge": false})      # G28: kova modeli
	Props.strip_outlines(_carry)
	Audio.sfx("splash", -14.0, 1.6)
	# Kova fıçıya daldırılınca fıçının suyu dalgalanır (yayma P3)
	var wtop := carrack.to_global(Vector3(1.2, DECK + 1.045, 2.6))
	Vfx.water_ring(self, wtop, wtop.y, 0.06, 0.36, 0.9, 0.6)
	Vfx.water_drops(self, wtop, wtop.y, 5, 1.0, 0.016)
	hud.set_prompt("")
	_update_objective()


## Kova ateşe boşaltılır: öne eğilir, su ateşe dökülür, sonra elden bırakılır (kova anında kayboluyordu).
func _pour(at: Vector3, little: bool) -> void:
	if not is_instance_valid(_carry):
		return
	var b := _carry
	_carry = null          # _drop silmesin: döküldükten sonra kendisi silinir
	var t := 0.05 if Stage.fast() else 0.25
	var tw := b.create_tween()
	tw.tween_property(b, "rotation_degrees:x", -80.0, t).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(Vfx.splash.bind(self, at, 0.25 if little else 0.8))
	tw.tween_interval(t)
	tw.tween_callback(b.queue_free)


func _drop() -> void:
	carrying = ""
	player.free_hold = Vector3.INF
	if is_instance_valid(_carry):
		_carry.queue_free()
	_carry = null


func _process(delta: float) -> void:
	_t += delta
	_azap_kos(delta)
	if phase in ["hooks", "cast"] and not player.frozen:
		if (_hooks.has(_focus) or _halat_acik.has(_focus)) and Input.is_action_pressed("interact"):
			if _hold <= 0.0:
				player.show_prop("knife", CUT_NEED + 0.4)      # ip bıçakla kesilir (elde kumanda varken kesiliyordu)
			_hold += delta
			hud.set_chase(tr("UI_CH29_CUT"), _hold / CUT_NEED, false, false)      # iş çubuğu: kovalama müziği değil
			if _hold >= CUT_NEED:
				if _hooks.has(_focus):
					_cut(_focus)
				else:
					player.hand_gesture("reach")
					_halat_kes(_focus)
		elif _hold > 0.0:
			_hold = 0.0
			hud.set_chase("", 0.0)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(29, _outcome)
	await Siege.show_page(hud, 29)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(29)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW29_TITLE")
	c.nodes = [
		{"id": "deck", "key": "FLOW29_DECK", "pos": Vector2(0.5, 0.12)},
		{"id": "29.1", "key": "FLOW_29_1", "pos": Vector2(0.3, 0.34), "outcome": true},
		{"id": "29.2", "key": "FLOW_29_2", "pos": Vector2(0.7, 0.34), "outcome": true},
		{"id": "wind", "key": "FLOW29_WIND", "pos": Vector2(0.5, 0.56)},
	]
	c.edges = [["deck", "29.1"], ["deck", "29.2"], ["29.1", "wind"], ["29.2", "wind"]]
	for k in ["deck", _outcome, "wind"]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH29_STATS") % [cut, HOOKS, boarders, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	if boarders > 0:
		c.footer_lines.insert(0, Grade.finish("29"))
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "29.1", "lose": "29.2"}.get(v, "29.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("29", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and spawned == HOOKS
	if v == "lose":
		ok = ok and boarders >= 2 and not _duel_won
	else:
		ok = ok and cut >= HOOKS - 1 and fires_left == 0
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s foto=%s)" % [expected, _outcome, not page.is_empty(), cam != null and cam.done])
	print("AUTOTEST %s chapter=29 variant=%s outcome=%s cut=%d/%d boarders=%d fires=%d duel=%s" % ["PASS" if ok else "FAIL", v, _outcome,
		cut, HOOKS, boarders, fires_left, _duel_won])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot_png(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.global_position = _deck(Vector3(-1.0, 0.05, 2.0))
	_spawn_hook()
	_spawn_hook()
	player.face((_hooks[_hooks.keys()[0]]["node"] as Node3D).global_position)
	await get_tree().create_timer(0.6, false).timeout
	await _shot_png("c29_01_hooks.png")
	SeaBattle.ride_in(horse, 0.8)
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = carrack.to_global(Vector3(-14.0, 9.0, 14.0))
	cv.look_at(carrack.to_global(Vector3(-2.0, 6.0, 0.0)), Vector3.UP)
	cv.fov = 55.0
	cv.make_current()
	await get_tree().create_timer(0.3, false).timeout
	await _shot_png("c29_cover.png")
	get_tree().quit()
