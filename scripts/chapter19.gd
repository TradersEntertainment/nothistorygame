extends Node3D
## Bölüm 19 — Brigantin (Tolga · 3 Mayıs gecesi → 23 Mayıs 1453). docs/SIEGE.md §3.
##
## Türk kılığına girmiş küçük bir gemi (on iki kişi, sarık ve Osmanlı sancağı) gece Haliç'ten çıkar; Venedik
## donanmasını aramaya gider (Barbaro). Ege'de yirmi gün: tek yelken yok. Tayfa oylar: kaçıp kurtulmak mı, şehre
## dönmek mi? Tarihte döndüler; döneriz. Tolga'nın oyu yalnız kendi sayfasını değiştirir.
## Oynanış: zincir indirilir, gemi Haliç'ten çıkar, Tolga yelken halatında; dışarıda fenerli bir Osmanlı devriyesi dolaşır,
## çırpınan yelkeni duyar, yanaşır: Tolga "tercüman" olur (seçim). Ege: güverte serbest; boş ufkun karesi (tespit). Şafakta
## oylama (el kaldırarak). 23 Mayıs'ta gün doğarken dönüş: arkada devriye, önde zincir; rıhtımda halat Niko'ya atılır.
##   19.1 Dönmek için oy · 19.2 Kaçmak için oy (tayfa yine döner)
##   Sultan'ın tezkiresi cepteyse (Bölüm 12) devriyeye tuğra gösterilebilir: şüphe doğmaz, ama tayfa da görür
##   (brig_tezkire: oylama, dönüş ve Bölüm 27'de Galata rıhtımı).
##   Bölüm 17'de Haliç'te sudan çekilen denizcilerden biri bu tayfadadır (siege_saved): oylamada dönmekten yana konuşur.
##   Dallanma v3: 20 Nisan'da (29) imparatorluğun tahıl gemisinde olan tayfa Tolga'yı Cattaneo'nun güvertesinden
##   hatırlar. Gemi bütün girdiyse (29.1) oyu Tolga'nınkini izler; yaralı girdiyse (29.2) Tolga'nın oyunu yarım sayar.
##   --autotest[=flee|tezkire|saved|ship_ok|ship_bad|ship_ok_flee]   (varsayılan: 19.1; ship_ok: 29.1, ship_bad: 29.2)

const SeaBattle := preload("res://scripts/level/sea_battle.gd")
const DON := preload("res://scripts/level/donanma.gd")
const Olay := preload("res://scripts/level/deniz_olay.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
# Haliç'in içinden (yerel +x) zincirin dışına: zincir x ~104'te. Eskiden tersiydi, gemi dışarıdan zincire doğru gidiyordu
const PATH := [Vector3(138, 0, 34), Vector3(128, 0, 38), Vector3(104, 0, 42), Vector3(70, 0, 50), Vector3(28, 0, 60), Vector3(8, 0, 65)]
const PATROL_AT := 0.57
const ZINCIR_D := 35.0        # yolun zinciri kestiği yer (m)
const HIZ := 3.6
const ISKOTA := Vector3(0.1, 3.65, 1.96)      # ön yelkenin alt köşesi (geminin yereli): halat buraya bağlı
const BABA := Vector3(-1.42, 1.62, 0.55)      # tutulmadan önce halatın bağlı olduğu küpeşte babası
const DECK_Y := 1.0

var walls: SeaWalls
var _fez_was_on := true
var sea: Node3D
var player: Player
var hud: Hud
var ship: Node3D
var crew: Array[Person] = []
var _coil: Node3D
var captain: Person
var patrol: Node3D
var patrol_reis: Soldier
var _patrol_rowers: Array = []
var phase := "intro"
var _outcome := ""
var _d := 0.0
var _total := 0.0
var _suspicion := 0
var _tezkire := false          # devriyeye Sultan'ın tezkiresi gösterildi
var _saved_aboard := false     # Bölüm 17'de sudan çekilen denizci tayfada
var _vote := 0
var _grain := 0               # 20 Nisan (29): 1 tahıl gemisinin tayfası Tolga'nın oyunu izler, −1 yarım sayar
var _photo := ""
var cam: TespitCam
var horizon: Node3D
var _t := 0.0
var _v := 0.0                  # geminin o anki hızı (birden durmasın, birden kalkmasın)
var _kapi: Node3D              # zincirin indirilen parçası
var _kapi_y := 0.0
var _ip: MeshInstance3D        # elden (ya da babadan) yelkenin köşesine giden halat
var _halat_al := false
var _yelken: Node3D
var _dev_a := 0.0              # devriyenin dolaştığı yolun açısı
var _dikkat := 0.0
var _fener: SpotLight3D        # surdaki fener: yelken çırpınınca gemiye döner
var _okcu: Soldier
var _okcu_n: Node
var _tayfa_ek: Array[Person] = []
var _ara := 0.0                # dönüşte devriyeyle ara (m)
var _bagli := false


func _ready() -> void:
	GameState.snapshot(19)
	if GameState.autotest and GameState.autotest_variant == "captive18":
		GameState.flags["siege_captive_18"] = true       # 17.3 → 18 (Osmanlı, esir) → buraya dönüş
	if GameState.autotest and GameState.autotest_variant == "tezkire":
		GameState.pocket_add("tezkire", "tezkire_12")
	if GameState.autotest and GameState.autotest_variant == "saved":
		GameState.flags["siege_saved"] = 3            # Bölüm 17: üç denizci de kurtarıldı
	if GameState.autotest and GameState.autotest_variant.begins_with("ship_"):
		GameState.chapter_outcomes[29] = "29.2" if GameState.autotest_variant == "ship_bad" else "29.1"
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	# Gemi Türk kılığında: fes takılır (Nihat'ın brifingi takılmadan önceki duruma göre konuşur)
	_fez_was_on = GameState.flags.get("fez", true)
	hud.set_fez(true)
	GameState.flags["fez"] = true
	hud.set_signal(0)
	for i in PATH.size() - 1:
		_total += (PATH[i] as Vector3).distance_to(PATH[i + 1])
	walls = SeaWalls.new()
	walls.bolum = "19"     # TAŞIMA 11: --eskisur seçimi (SurSet.eski_istendi)
	walls.in_world = true
	add_child(walls)
	_build_ship()
	_build_patrol()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _along(d: float) -> Array:
	d = clampf(d, 0.0, _total)
	for i in PATH.size() - 1:
		var a: Vector3 = PATH[i]
		var b: Vector3 = PATH[i + 1]
		var l := a.distance_to(b)
		if d <= l or i == PATH.size() - 2:
			return [a.lerp(b, clampf(d / l, 0.0, 1.0)), (b - a).normalized()]
		d -= l
	return [PATH[-1], Vector3.FORWARD]


func _place_ship(d: float) -> void:
	var p: Vector3 = _along(d)[0]
	# Dönüşler yayılır: köşede burun tek karede dönmez
	var dir: Vector3 = ((_along(d + 7.0)[0] as Vector3) - (_along(d - 7.0)[0] as Vector3)) * Vector3(1, 0, 1)
	if phase == "donus":
		dir = -dir
	ship.global_position = p + Vector3(0, sin(_t * 1.1) * 0.06, 0)
	ship.look_at(p + dir.normalized(), Vector3.UP)
	ship.rotation.z = sin(_t * 0.8) * 0.03


## Brigantin: dar gövde, iki direk, Latin yelkenleri, direkte Osmanlı sancağı (kılık), sarıklı tayfa.
func _build_ship() -> void:
	ship = Node3D.new()
	add_child(ship)
	# ASCI 44: güverte, küpeşte ve yelken kutuydu → Gemi; küpeşte gövdenin kendisi (güverteden 0,6 m)
	var Gemi := preload("res://scripts/level/gemi.gd")
	var ks := [
		{"z": -7.0, "w": 0.08, "top": 2.3, "bottom": 1.0},
		{"z": -4.0, "w": 1.6, "top": 1.66, "bottom": -0.3},
		{"z": 0.0, "w": 1.8, "top": 1.56, "bottom": -0.4},
		{"z": 4.0, "w": 1.6, "top": 1.7, "bottom": -0.2},
		{"z": 5.6, "w": 0.95, "top": 2.2, "bottom": 0.6},
	]
	ship.add_child(LowPoly.hull(ks, Color("4a3322"), Color("7a2a24"), 1.35))
	Gemi.guverte(ship, ks, DECK_Y + 0.01, -6.4, 5.5, Color("a8845a"), 0.1, 19)
	var deck := Props.solid(ship, Vector3(3.0, 0.2, 10.5), Vector3(0, DECK_Y - 0.1, -0.5), Color("a8845a"))
	deck.get_child(0).visible = false
	# Üstü görünen tahta güverteyle aynı yükseklikte (DECK_Y): görünen zeminin çarpışmasıdır. İşaretsizken Unclip.floor_y
	# bunu zemin saymıyor, yana çekilen tayfayı küpeşte üstüne koyuyordu (CI 0.99.140, 19: VISAUDIT float).
	deck.set_meta("ground", true)
	for s in [-1.0, 1.0]:
		var rl := Props.solid(ship, Vector3(0.12, 0.6, 10.0), Vector3(s * 1.5, DECK_Y + 0.3, -0.5), Color("5a3e26"))
		rl.set_meta("no_climb", true)
		rl.get_child(0).visible = false
	for z: float in [-5.6, 4.6]:
		var ru := Props.solid(ship, Vector3(3.0, 0.6, 0.12), Vector3(0, DECK_Y + 0.3, z), Color("5a3e26"))
		ru.set_meta("no_climb", true)
		ru.get_child(0).visible = false
	# Küpeşteden (0,6 m) zıplayıp denize atlanmasın: üstünde görünmez sınır (denizin çarpışması yok, düşen suyun
	# içinden boşluğa iniyordu)
	for spec: Array in [[Vector3(0.12, 1.2, 10.0), Vector3(-1.5, 0, -0.5)], [Vector3(0.12, 1.2, 10.0), Vector3(1.5, 0, -0.5)],
			[Vector3(3.0, 1.2, 0.12), Vector3(0, 0, -5.6)], [Vector3(3.0, 1.2, 0.12), Vector3(0, 0, 4.6)]]:
		var g := Props.solid(ship, spec[0], (spec[1] as Vector3) + Vector3(0, DECK_Y + 1.2, 0), Color.WHITE)
		g.get_child(0).visible = false
		g.set_meta("no_climb", true)
	for spec in [[Vector3(0, 0, -2.0), 8.0], [Vector3(0, 0, 2.2), 6.5]]:
		var mp: Vector3 = spec[0]
		var h: float = spec[1]
		# Yelken baş hizasının üstünde (alt kenarı güverteden ~2.6 m yukarıda): güvertede konuşanları örtmesin
		var once := ship.get_child_count()
		Gemi.latin_takim(ship, ks, mp + Vector3(0, DECK_Y, 0), h, {"bayrak": Color("b3262d")})
		if _yelken == null:      # ön yelken: çırpınınca sallanır
			for k in range(once, ship.get_child_count()):
				if ship.get_child(k).name.begins_with("Latin"):
					_yelken = ship.get_child(k)
	# Tayfa: sarıklı (kılık); kaptan kıçta
	for i in 5:
		var c := Person.new({"coat": [Color("6a5040"), Color("5a6a7a"), Color("7a4a3a"), Color("8a7a5a"), Color("4a4a5a")][i], "pants": Color("3a3028"),
			"hat": "turban", "beard": i % 2 == 0, "mustache": true})
		c.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
		preload("res://scripts/level/donanma.gd").tayfa(c, i)      # beşi de aynı adamdı
		c.set_meta("no_talk", true)
		c.position = Vector3(-0.8 + (i % 2) * 1.6, DECK_Y, -4.2 + i * 1.2 if i < 4 else 1.8)   # beşincisi oyuncunun koltuğunda (z 0,5) değil, arkasında
		ship.add_child(c)
		crew.append(c)
	# Tayfa işinde (yayma P2: güvertede donuk dikiliyorlardı): biri baş gözcüsü, biri güverteyi süpürür, biri halat sarar (çömelmiş,
	# önünde kangal), biri kıymık yontar; oyuncunun önündeki tayfa (z −0,6) bir adım ileride, sırtı dönük bakmasın diye yanlamasına
	crew[0].set_activity("arms_folded")       # baş gözcüsü (pruvada daralan gövdede süpürgeci küpeşteye giriyordu)
	crew[2].position.x = -0.45
	crew[2].give_tool("broom")
	crew[1].set_activity("crouch")       # çömelmiş, önündeki halatı sarar (kıymık yontma oturma pozuydu: havada kalıyordu)
	crew[3].position = Vector3(1.0, DECK_Y, -1.5)
	crew[3].rotation.y = -PI * 0.5
	crew[3].set_activity("arms_folded")
	crew[4].set_activity("crouch")
	_coil = Node3D.new()
	ship.add_child(_coil)
	for k: int in [4, 1]:
		var cp := crew[k].position + Vector3(0.1, 0.01, 0.55)
		Stage.rope_coil(_coil, cp, 0.24, 4.0, 0.024)
		Stage.rope(_coil, cp + Vector3(0.05, 0.07, 0), crew[k].position + Vector3(0.05, 0.55, 0.3), 0.05, 0.022)
	# "On iki kişilik gemi": oylamaya ve işlere karışmayan altı kişi daha, oturan ve küpeşteye yaslanan (altı kişi görünüyordu)
	for i in 6:
		var c := Person.new({"coat": [Color("5a4a5a"), Color("6a5a3a"), Color("3a4a4a"), Color("7a5a4a"), Color("4a3a2a"), Color("5a5a6a")][i], "pants": Color("3a3028"),
			"hat": "turban", "beard": i % 3 == 0, "mustache": true})
		c.set_meta("gderi_tip", "osm_isci")
		DON.tayfa(c, i + 5)
		c.set_meta("no_talk", true)
		c.position = [Vector3(0.75, DECK_Y, -4.9), Vector3(-0.75, DECK_Y, -5.0), Vector3(1.15, DECK_Y, -3.3), Vector3(-1.15, DECK_Y, 3.3), Vector3(-0.6, DECK_Y, 4.2), Vector3(1.2, DECK_Y, 2.3)][i]
		c.rotation.y = [PI, PI, PI * 0.5, -PI * 0.5, PI, PI * 0.5][i]
		ship.add_child(c)
		c.set_activity(["crouch", "crouch", "arms_folded", "arms_folded", "crouch", "arms_folded"][i])
		_tayfa_ek.append(c)
	_ip = Stage.rope(ship, BABA, ISKOTA, 0.1, 0.016)
	Props.interactable(ship, "halat", Vector3(0.7, 1.3, 0.9), Vector3(-1.2, DECK_Y + 0.7, 0.5))
	Vfx.wake(ship, 0.0, {"stern": Vector3(0, 0, 5.4), "bow": Vector3(0, 0, -6.8), "width": 3.0})
	captain = Person.new({"coat": Color("2a3a6a"), "pants": Color("2a2226"), "hat": "turban", "beard": true, "mustache": true, "skin": Color("dcae88"),
		"face": {"nose": "long", "brow": 1.2, "beard": "short", "head": Vector3(1.0, 1.05, 1.0)}})
	captain.set_meta("spk", "SPK_BRIG")
	# Kıçta, sancak yanında: koltuktan (x −0,7, z 0,5) bakınca kıç direği (x 0, z 2,2) tam önüne gelmesin
	captain.position = Vector3(1.1, DECK_Y, 3.8)
	captain.rotation.y = PI
	ship.add_child(captain)


func _build_patrol() -> void:
	patrol = Node3D.new()
	add_child(patrol)
	# Osmanlı devriye kayığı: uzun, dar, kıç yüksek; kara gövde, kırmızı küpeşte; iki çift kürekçi
	var ks := [
		{"z": -4.2, "w": 0.05, "top": 1.35, "bottom": 0.75},
		{"z": -3.2, "w": 0.7, "top": 1.1, "bottom": 0.1},
		{"z": -1.2, "w": 1.05, "top": 1.0, "bottom": -0.15},
		{"z": 1.0, "w": 1.05, "top": 1.0, "bottom": -0.15},
		{"z": 2.8, "w": 0.8, "top": 1.1, "bottom": 0.05},
		{"z": 3.7, "w": 0.35, "top": 1.3, "bottom": 0.5},
	]
	patrol.add_child(LowPoly.hull(ks, Color("3a2a1c"), Color("7e2420"), 0.9))
	# Dip tahtaları ve başta reisin durduğu yarım güverte (döşemesi yoktu: kürekçilerin ayağı, reis havadaydı)
	var Gemi := preload("res://scripts/level/gemi.gd")
	Gemi.guverte(patrol, ks, 0.4, -1.12, 3.3, Color("8a6a4a"), 0.08, 190)
	Gemi.guverte(patrol, ks, 0.6, -3.7, -1.1, Color("7d6044"), 0.08, 192)
	preload("res://scripts/level/mutfak.gd").kalaslar(patrol, [[Vector3(1.94, 0.2, 0.04), Vector3(0, 0.49, -1.1), Color("5a3e26")]])
	for k in 2:
		var tz := -0.6 + k * 1.4
		preload("res://scripts/level/mutfak.gd").kalaslar(patrol, [[Vector3(1.96, 0.06, 0.28), Vector3(0, 0.69, tz + 0.09), Color("6a4c30")],
			[Vector3(0.24, 0.27, 0.05), Vector3(0, 0.535, tz + 0.09), Color("5a3e26"), Vector3(0, 90, 0)]])
		var rower := Person.new({"coat": [Color("b3262d"), Color("6a4a3a")][k], "pants": Color("e8e0d0"), "hat": "turban",
			"mustache": true, "skin": Color("d9a07a")})
		rower.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
		preload("res://scripts/level/donanma.gd").tayfa(rower, k + 1)
		rower.set_meta("no_talk", true)
		rower.position = Vector3(0, 0.4, tz)
		patrol.add_child(rower)
		rower.rotation.y = 0.0
		rower.set_activity("row")             # Person.activity da: denetçi kürekte oturanı ayakta gömülü saymasın
		rower.rig.row_phase = Rig.ROW_REST          # bordada dururken kürek başında bekler
		_patrol_rowers.append(rower)
		# Her ele bir kürek; ıskarmoz kürekçinin yarım metre kıç tarafında (OarGrip: kürek elden çıkmaz)
		var pair: Array = []
		for sx: float in [-1.0, 1.0]:
			pair.append([OarGrip.make_oar(patrol, Vector3(sx * 0.95, 1.0, tz + 0.5), sx, 0.85, 2.0, 0.035, Vector2(0.5, 0.18), 0.12), "auto"])
		OarGrip.attach(rower, pair)
	patrol_reis = Soldier.new(Color("2f5fa8"), "stand", "bork")
	patrol_reis.set_meta("spk", "SPK_PATROL")
	patrol_reis.set_meta("afar", true)      # devriye kayığından gemiye seslenir (borda borda yanaşmaz)
	patrol_reis.position = Vector3(0, 0.6, -1.5)
	patrol.add_child(patrol_reis)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.25, -2.75)
	lamp.light_color = Color("ffb060")
	lamp.light_energy = 2.0
	lamp.omni_range = 10.0
	patrol.add_child(lamp)
	# Fener baştaki direğin tepesinde, demir kafesli (reisin yanında havada duran parlak küreydi)
	preload("res://scripts/level/mutfak.gd").direkler(patrol, [[Vector3(0, 0.55, -3.0), Vector3(0, 1.95, -3.0), 0.035]], Color("5a3e26"), 9)
	preload("res://scripts/level/donanma.gd").fener(patrol, Vector3(0, 1.95, -3.0), 0.12, true, 0.8)
	# Kıçta okçu: 23 Mayıs'ta kovalarken atan odur (geceki yoklamada oturur)
	_okcu = Soldier.new(Color("6a4a3a"), "stand", "azap")
	_okcu.position = Vector3(0, 0.4, 2.55)
	_okcu.rotation.y = PI
	patrol.add_child(_okcu)
	patrol.position = _dev_yer()
	Vfx.wake(patrol, 0.0, {"stern": Vector3(0, 0, 3.6), "bow": Vector3(0, 0, -4.2), "width": 1.6})


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH19_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH19_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	_kapi_kur()
	_place_ship(0.0)
	player.show_remote(true)        # el açık, elde eşya
	player.global_position = ship.to_global(Vector3(0.45, DECK_Y + 0.05, 0.9))
	player.face(captain.global_position + Vector3(0, 1.6, 0))
	_capture_mouse()
	_fener_kur()
	await hud.fade_to(0.0, 1.0)
	# Sözler oyuncu güvertede serbestken: halatın başına kendi geçer, gemi o zaman yol alır (19 sn kilitli duruyordu)
	player.frozen = false
	_captive_back = GameState.flags.get("siege_captive_18", false)
	var soz := [["SPK_NIHAT", "D19_N_01" if _fez_was_on else "D19_N_01_NOFEZ"]]
	# Kaza rotasından dönüş (17.3 → 18): Türklerin köprüsünde fıçı taşıyan Tolga'yı tayfa görmüştü
	if _captive_back:
		soz += [["SPK_BRIG", "D19_C_01_CAPTIVE"], ["SPK_TOLGA", "D19_T_01_CAPTIVE"]]
	else:
		soz += [["SPK_BRIG", "D19_C_01"], ["SPK_TOLGA", "D19_T_01"]]
	hud.say_chain(soz + [["SPK_BRIG", "D19_C_02"], ["SPK_BRIG", "D19_C_SHEET"]])
	await _halati_al("UI_OBJ19_HALAT")
	player.pinned = true
	_take_sheet()
	hud.set_objective(tr("UI_OBJ19_SHEET"))
	phase = "sail"
	if GameState.autotest:
		while hud.chain_busy():
			await get_tree().process_frame
	while _d < _total * PATROL_AT:
		await get_tree().process_frame
	await _patrol_scene()
	phase = "sail2"
	while _d < _total - 1.0:
		await get_tree().process_frame
	await _aegean()
	await _vote_scene()
	await _return()
	await _end_chapter()


## Zincirin geçilecek parçası ayrı düğüme alınır: gemi yaklaşınca suya iner, arkasından kapanır
func _kapi_kur() -> void:
	_kapi = SeaBattle.zincir_kapisi(walls, 26.0, 60.0)
	_kapi_y = _kapi.position.y if _kapi else 0.0


## Oyuncu halatın başına gelip E'ye basana dek bekler
func _halati_al(hedef: String) -> void:
	_halat_al = false
	hud.set_objective(tr(hedef), hud.spot("halat"))
	while not _halat_al and not GameState.autotest:
		await get_tree().process_frame
	hud.set_prompt("")
	hud.set_objective("")
	_halat_al = true


func _on_focus(id: String) -> void:
	var k := ""
	if id == "halat" and not _halat_al and phase in ["intro", "oy_bitti"]:
		k = "UI_PROMPT19_HALAT"
	elif id == "bagla" and phase == "rihtim" and not _bagli:
		k = "UI_PROMPT19_BAGLA"
	hud.set_prompt(tr(k) if k != "" else "")


func _on_interact(id: String) -> void:
	if id == "halat" and phase in ["intro", "oy_bitti"]:
		_halat_al = true
	elif id == "bagla" and phase == "rihtim":
		_bagli = true


# ---------------------------------------------------------------- devriye: zincirin dışında dolaşır, yelkeni duyar

## Devriyenin dolaştığı halka; dikkatini çektikçe (çırpınan yelken) geminin yoluna sokulur
func _dev_yer() -> Vector3:
	var m := Vector3(40, 0, 96).lerp(Vector3(58, 0, 76), _dikkat)
	return m + Vector3(cos(_dev_a) * 15.0, 0, sin(_dev_a) * 6.0)


func _devriye(dt: float) -> void:
	_dikkat = move_toward(_dikkat, clampf(_luff_pre / 3.0, 0.0, 1.0), dt * 0.25)
	_dev_a += dt * 0.2
	var yer := _dev_yer()
	_kayik_yuru(patrol, yer, 4.6, dt)
	patrol_reis.look_target = player if _dikkat > 0.2 else null


func _kayik_yuru(g: Node3D, yer: Vector3, hiz: float, dt: float) -> void:
	var v := (yer - g.global_position) * Vector3(1, 0, 1)
	g.global_position = g.global_position.move_toward(yer, hiz * dt)
	g.global_position.y = sin(_t * 1.3) * 0.04
	if v.length() > 0.1:
		g.rotation.y = lerp_angle(g.rotation.y, atan2(-v.x, -v.z), clampf(dt * 1.6, 0.0, 1.0))


## Surdaki fener: kulenin üstünde yanar; yelken çırpınınca ışığı gemiye döner ("fener bize döndü" deniyor, hiçbir şey dönmüyordu)
func _fener_kur() -> void:
	_fener = SpotLight3D.new()
	_fener.light_color = Color("ffc070")
	_fener.light_energy = 0.0
	_fener.spot_range = 90.0
	_fener.spot_angle = 7.5
	_fener.spot_angle_attenuation = 0.6
	_fener.shadow_enabled = false
	add_child(_fener)


func _fener_doner() -> void:
	if not is_instance_valid(_fener):
		return
	_fener.global_position = Vector3(ship.global_position.x - 5.0, 15.5, -2.5)
	var tw := _fener.create_tween()
	tw.tween_method(func(k: float):
		var h := ship.global_position + Vector3(9.0 * (1.0 - k), 2.0, 7.0 * (1.0 - k))
		_fener.look_at(h, Vector3.UP)
		_fener.light_energy = 16.0 * minf(1.0, k * 1.6), 0.0, 1.0, 0.7)
	tw.tween_method(func(_k: float): _fener.look_at(ship.global_position + Vector3(0, 2.0, 0), Vector3.UP), 0.0, 1.0, 1.4)
	tw.tween_property(_fener, "light_energy", 0.0, 0.6)


func _seat() -> void:
	if player.pinned:
		player.eye_height = Player.EYE
		player.global_position = ship.to_global(Vector3(-0.7, DECK_Y + 0.05, 0.5))   # iki direk arası: kıç yelkenin (alt kenarı ~2,1–2,7 m, z 2–5,4) altında değil


func _patrol_scene() -> void:
	while hud.chain_busy():          # açılış sözleri bitmeden devriye başlamasın
		await get_tree().process_frame
	phase = "patrol"
	player.frozen = true
	# Zincirden çıkarken iki kez çırpınan yelken devriyenin dikkatini çekmişti
	if _luff_pre >= 2:
		_suspicion += 1
	hud.set_objective("")
	# Dolaşan kayık bordaya (sola, açık suya) yanaşır; reis fenerin ışığında oyuncuya bakar. Yelkeni duyduysa zaten yakındır
	var start := patrol.global_position
	var q0 := patrol.global_basis.get_rotation_quaternion()
	for r: Person in _patrol_rowers:
		r.rig.row_phase = -1.0
	patrol_reis.look_target = player
	player.free_look = true
	player.face(patrol.global_position + Vector3(0, 1.0, 0))
	Audio.sfx("splash", -16.0, 0.8)
	var ptw := create_tween()
	var psn := 0.05 if Stage.fast() else clampf(start.distance_to(ship.global_position) / 5.5, 3.0, 9.0)
	ptw.tween_method(func(k: float):
		# gemi yavaşlarken yer onunla kayar; son çeyrekte bordaya paralel döner
		var dock := ship.to_global(Vector3(-5.2, 0, -0.5)) * Vector3(1, 0, 1)
		var yon := dock - start
		var q1 := Basis(Vector3.UP, atan2(-yon.x, -yon.z)).get_rotation_quaternion()
		var q2 := Basis(Vector3.UP, ship.global_rotation.y).get_rotation_quaternion()
		patrol.global_position = start.lerp(dock, k)
		patrol.global_basis = Basis(q0.slerp(q1, smoothstep(0.0, 0.25, k)).slerp(q2, smoothstep(0.72, 1.0, k))), 0.0, 1.0, psn).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	# Kaptan güverteden oyuncunun yanına yürür (yanına ışınlanıyordu)
	var cap_to := ship.to_global(Vector3(0.6, DECK_Y, 0.9))
	var ctw := create_tween()
	ctw.tween_property(captain, "position", Vector3(0.6, DECK_Y, 0.9), 0.05 if Stage.fast() else 2.2)
	captain.face_toward(cap_to)
	await ptw.finished
	for r: Person in _patrol_rowers:
		r.rig.row_phase = Rig.ROW_REST
	if ctw.is_running():
		await ctw.finished
	captain.look_target = patrol_reis
	player.face(patrol_reis.global_position + Vector3(0, 1.5, 0))
	Audio.sfx("wood_creak", -8.0)
	await hud.say("SPK_PATROL", "D19_P_01")
	await hud.say("SPK_BRIG", "D19_C_WHISPER")
	var opts := ["UI_C19_SALAM", "UI_C19_INSURE", "UI_C19_SILENT"]
	# Sultan'ın tezkiresi cepteyse (Bölüm 12) dördüncü cevap: tuğrayı fenerin ışığına tutmak
	if GameState.in_pocket("tezkire"):
		opts.append("UI_C19_TEZKIRE")
	var c := await hud.choose(opts, 10.0, 3 if GameState.autotest_variant == "tezkire" else 0)
	match c:
		0:
			await hud.say("SPK_TOLGA", "D19_T_SALAM")
			await hud.say("SPK_PATROL", "D19_P_SALAM")
		1:
			_suspicion += 1
			await hud.say("SPK_TOLGA", "D19_T_INSURE")
			await hud.say("SPK_PATROL", "D19_P_INSURE")
		3:
			await _show_tezkire()
		_:
			_suspicion += 1
			await hud.say("SPK_BRIG", "D19_C_BROKEN")
			await hud.say("SPK_PATROL", "D19_P_BROKEN")
	# Kayık dönüp uzaklaşır (kürekle; reis kayıkta durur)
	var away := (patrol.global_position - ship.global_position) * Vector3(1, 0, 1)
	away = away.normalized()
	patrol_reis.look_target = null
	captain.look_target = null
	# Bordadan açılırken döner (tek karede 90 derece dönüyordu)
	var d0 := patrol.global_basis.get_rotation_quaternion()
	var d1 := patrol.global_transform.looking_at(patrol.global_position + away, Vector3.UP).basis.get_rotation_quaternion()
	create_tween().tween_method(func(k: float): patrol.global_basis = Basis(d0.slerp(d1, k)), 0.0, 1.0, 0.05 if Stage.fast() else 2.4).set_trans(Tween.TRANS_SINE)
	for r: Person in _patrol_rowers:
		r.rig.row_phase = -1.0                  # kendi temposuyla çekip uzaklaşırlar
	var tw := create_tween()
	tw.tween_property(patrol, "global_position", patrol.global_position + away * 75.0, 17.0).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)      # karanlığa dek kürekle
	hud.set_objective(tr("UI_OBJ19_SAIL2"))
	player.free_look = false
	player.frozen = false
	# Sözler halat yeniden elde, gemi yol alırken (15 sn kilitli dinleniyordu)
	var soz := [["SPK_BRIG", "D19_C_PASSED"]]
	if _tezkire:
		# Devriye eğildi ama kaptan da gördü: Venedik gemisinin tercümanının cebinde Sultan'ın kâğıdı
		captain.look_target = player
		soz += [["SPK_BRIG", "D19_C_TEZKIRE"], ["SPK_TOLGA", "D19_T_TEZKIRE_2"], ["SPK_BRIG", "D19_C_TEZKIRE_2"]]
	hud.soz_akisi(soz, {"is": true})
	if GameState.autotest:
		await hud.soz_bitsin()


## Tuğralı kâğıt fenere tutulur: reis eğilir, kayık yol verir. Şüphe doğmaz; ama tayfa da görür (brig_tezkire:
## oylamada, dönüşte Niko'ya rapor verilirken ve Galata rıhtımında anılır).
func _show_tezkire() -> void:
	_tezkire = true
	GameState.flags["brig_tezkire"] = true
	GameState.pocket_use("tezkire", "brigantine_19")
	player.show_prop("tezkire", 2.6)
	await hud.say("SPK_TOLGA", "D19_T_TEZKIRE")
	patrol_reis.emote("bow")
	await hud.say("SPK_PATROL", "D19_P_TEZKIRE")


func _aegean() -> void:
	phase = "aegean"
	await hud.soz_bitsin()
	captain.look_target = null
	hud.set_objective("")
	_drop_sheet()
	await hud.fade_to(1.0, 1.0)
	walls.queue_free()
	walls = null
	_kapi = null
	patrol.visible = false      # 23 Mayıs'ta yine o devriye kovalar
	await get_tree().process_frame
	_build_sea()
	# Ege, gündüz: açık deniz rüzgârı ve gemi gıcırtısı (gece sur müziği ve gece denizi çalıyordu)
	Audio.music("tender", 1.5)
	Audio.ambience("amb_shore_day")
	Audio.voice_space("outdoor")
	ship.global_position = Vector3(0, 0, 0)
	ship.rotation = Vector3.ZERO
	player.pinned = false
	captain.position = Vector3(1.1, DECK_Y, 3.8)      # devriyede oyuncunun dibine yürümüştü, orada kalıyordu
	captain.rotation.y = PI
	# Kaptanın 2.8 m önünde, direğin (z 2.2) görüşü kesmediği yanda: boş denizi 8.8 m öteden anlatıyordu (SAYDIST)
	player.global_position = ship.to_global(Vector3(0.9, DECK_Y + 0.05, 1.0))
	player.face(Vector3(0, 1.0, -200.0))
	for key in ["UI_CH19_DAY_1", "UI_CH19_DAY_2", "UI_CH19_DAY_3"]:
		await hud.card([[tr(key), 26, Color("f2e6c9")]], 1.6)
		hud.clear_card()
	if is_instance_valid(captain):
		player.face(captain.global_position + Vector3(0, 1.6, 0))      # boş denizi anlatan kaptana dönük
	await hud.fade_to(0.0, 1.2)
	# Güverte serbest: sözler gezerken duyulur, ufuk o sırada da çekilir
	player.frozen = false
	hud.say_chain([["SPK_BRIG", "D19_C_EMPTY"], ["SPK_TOLGA", "D19_T_EMPTY"]])
	hud.set_objective(tr("UI_OBJ19_PHOTO"), horizon.global_position)
	cam = TespitCam.new(player, hud, horizon, "siege19")
	hud.add_child(cam)
	cam.max_dist = 600.0
	cam.cone_deg = 14.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # ufuk kaçmıyor: görev süreyle kapanmaz
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	hud.set_objective("")
	while hud.chain_busy():
		await get_tree().process_frame
	if cam.done:      # kare çekilmediyse "bir hiçliği fotoğrafladınız" denmez
		hud.say_chain([["SPK_NIHAT", "D19_N_EMPTY"]])
	await _kaptana_git()
	while hud.chain_busy():
		await get_tree().process_frame
	player.frozen = true


## Oylama kaptanın yanına gidilince başlar (çok oyalanırsa kaptan kendisi çağırır)
func _kaptana_git() -> void:
	hud.set_objective(tr("UI_OBJ19_KAPTAN"), captain, 1.9)
	var t := 0.0
	while t < 70.0 and not GameState.autotest:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var v := captain.global_position + Vector3(0, 1.4, 0) - player.camera.global_position
		var yakin := not hud.chain_busy() and v.length() < 2.6 and (-player.camera.global_basis.z).angle_to(v) < 0.7
		hud.set_prompt(tr("UI_PROMPT_TALK_TO") % tr("SPK_BRIG") if yakin else "")
		if yakin and Input.is_action_just_pressed("interact"):
			break
	hud.set_prompt("")
	hud.set_objective("")


## Şafak ışığı (oylama "şafak" diyor, sahne öğle ışığındaydı)
func _deniz_safagi() -> void:
	for c in sea.get_children():
		if c is WorldEnvironment:
			var e := (c as WorldEnvironment).environment
			var sm := e.sky.sky_material as ProceduralSkyMaterial
			sm.sky_top_color = Color("4a5a8a")
			sm.sky_horizon_color = Color("f0a878")
			e.ambient_light_energy = 0.75
		elif c is DirectionalLight3D:
			(c as DirectionalLight3D).light_color = Color("ffc890")
			(c as DirectionalLight3D).light_energy = 1.1
			(c as DirectionalLight3D).rotation_degrees = Vector3(-12, -28, 0)


## Açık deniz: gündüz, adalar, boş ufuk (tespit hedefi).
func _build_sea() -> void:
	sea = Node3D.new()
	add_child(sea)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("3a7ac8")
	sm.sky_horizon_color = Color("d8e8f4")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.9
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	sea.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	sun.light_energy = 1.2
	sea.add_child(sun)
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1200, 1200)
	pm.subdivide_width = 100
	pm.subdivide_depth = 100
	w.mesh = pm
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/shaders/water.gdshader")
	w.material_override = sh
	sea.add_child(w)
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	for i in 5:
		var a := rng.randf_range(0.6, 2.4) * (1.0 if i % 2 == 0 else -1.0)
		var r := rng.randf_range(160.0, 320.0)
		var p := Vector3(sin(a) * r, 0.0, cos(a) * r)
		# Kireçtaşı yarlı, makili ada, kıyısında köpük (dokuz kenarlı düz koniydi)
		preload("res://scripts/level/donanma.gd").ada(sea, p, rng.randf_range(26.0, 50.0), rng.randf_range(12.0, 25.0), 190 + i)
	# Geminin ardına takılmış martılar
	load("res://scripts/level/gulls.gd").make(sea, Vector3(4.0, 0, -8.0), 7, 20.0, 13.0, 19)
	horizon = Node3D.new()
	horizon.position = Vector3(0, 2.0, -400.0)
	sea.add_child(horizon)


func _vote_scene() -> void:
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH19_VOTE"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	if is_instance_valid(_coil):
		_coil.queue_free()
	_deniz_safagi()
	# Kaptan ön direğin önünde, tayfa iki yanında: oyuncu hepsini ve kalkan elleri görür (tayfa arkada kalıyordu, biri direğin içindeydi)
	captain.position = Vector3(0.0, DECK_Y, -1.25)
	captain.rotation.y = 0.0
	for i in crew.size():
		crew[i].drop_tools()
		crew[i].set_activity("")
		crew[i].position = [Vector3(-1.12, DECK_Y, -1.0), Vector3(1.12, DECK_Y, -0.9), Vector3(0.8, DECK_Y, -2.3), Vector3(-1.15, DECK_Y, 0.15), Vector3(1.15, DECK_Y, 0.25)][i]
		crew[i].rotation.y = [0.9, -0.9, -0.3, 1.5, -1.5][i]
	# Oylamada konuşan iki tayfa öndekiler (kartta sarıklı kılıklarıyla görünürler)
	crew[3].set_meta("spk", "SPK_SAILOR")
	crew[4].set_meta("spk", "SPK_SAILOR2")
	player.global_position = ship.to_global(Vector3(0.0, DECK_Y + 0.05, 1.5))
	player.face(captain.global_position + Vector3(0, 1.5, 0))
	await hud.fade_to(0.0, 1.0)
	player.frozen = false      # tartışma sürerken güvertede gezebilir
	var soz := [["SPK_BRIG", "D19_C_VOTE"], ["SPK_SAILOR", "D19_S_FLEE"], ["SPK_SAILOR2", "D19_S_RETURN"]]
	# 20 Nisan (29): "Venedik'e derim" diyen tayfa o gün tahıl gemisindeydi; Cattaneo'nun karakasına bağlıydılar.
	# Tezkireyi gördüyse (brig_tezkire) Tolga'yı kâğıttan tanır: o zaman 20 Nisan'ı anmaz.
	if not _tezkire:
		match Siege.outcome(29):
			"29.1":
				_grain = 1
				soz.append(["SPK_SAILOR", "D19_S_GRAIN_OK"])
			"29.2":
				_grain = -1
				soz.append(["SPK_SAILOR", "D19_S_GRAIN_BAD"])
	# Bölüm 17: 28 Nisan gecesi Haliç'te sudan çekilen Venedikli denizcilerden biri bu tayfada
	_saved_aboard = int(GameState.flags.get("siege_saved", 0)) > 0
	if _saved_aboard:
		soz.append(["SPK_SAILOR2", "D19_S2_SAVED"])
	soz.append(["SPK_BRIG", "D19_C_ASK"])
	if _tezkire:
		soz.append(["SPK_SAILOR", "D19_S_TEZKIRE"])       # tuğralı kâğıdı gören tayfa oyu tartar
	await hud.say_chain(soz)
	var c := await hud.choose(["UI_C19_RETURN", "UI_C19_FLEE"], 0.0, 1 if GameState.autotest_variant.ends_with("flee") else 0)
	_vote = c
	# Oy el kaldırarak verilir: önce Tolga ve onunla aynı oyu verenler, karardan önce ötekiler (yanlış kişiler kaldırıyordu)
	player.reach_grab(player.camera.global_position - player.camera.global_basis.z * 0.6 + Vector3(0, 0.3, 0))
	get_tree().create_timer(0.05 if (GameState.autotest and not GameState.pace) else 1.4, false).timeout.connect(player.release_grab)
	var donen := [crew[0], crew[1], crew[2], crew[4]]
	_el_kaldir(donen if c == 0 else [crew[3]])
	soz = [["SPK_TOLGA", "D19_T_RETURN" if c == 0 else "D19_T_FLEE"]]
	if _grain == 1:
		soz.append(["SPK_SAILOR", "D19_S_GRAIN_RETURN" if c == 0 else "D19_S_GRAIN_FLEE"])
	elif _grain == -1:
		soz.append(["SPK_BRIG", "D19_C_GRAIN_HALF"])
	if _tezkire:
		if c == 0:
			soz.append(["SPK_SAILOR2", "D19_S2_TEZKIRE_RETURN"])
		else:
			soz.append(["SPK_SAILOR", "D19_S_TEZKIRE_FLEE"])
	await hud.say_chain(soz)
	if c == 1:
		_el_kaldir(donen)
	elif _grain == 1:
		_el_kaldir([crew[3]])      # "o zaman ben de dönerim"
	# Karar: tayfa işinin başına dağılır, oyuncu halatın başına geçince gemi döner
	soz = [["SPK_BRIG", "D19_C_DECIDED"]]
	if c == 1:
		soz.append(["SPK_TOLGA", "D19_T_ASHAMED"])
	hud.say_chain(soz)
	phase = "oy_bitti"
	get_tree().create_timer(0.1 if GameState.autotest else 2.6, false).timeout.connect(_tayfa_isbasi)
	await _halati_al("UI_OBJ19_DON")
	while hud.chain_busy():
		await get_tree().process_frame
	player.frozen = true


func _el_kaldir(l: Array) -> void:
	for p: Person in l:
		var sn := randf_range(0.05, 0.5)
		get_tree().create_timer(sn, false).timeout.connect(func():
			if is_instance_valid(p):
				p.reach_to(p.global_transform * Vector3(-0.22, 2.35, 0.2), 0.05 if Stage.fast() else 2.8))


func _tayfa_isbasi() -> void:
	if not is_inside_tree() or phase != "oy_bitti":
		return
	var yer := [Vector3(-0.9, DECK_Y, -3.4), Vector3(0.95, DECK_Y, -1.9), Vector3(0.9, DECK_Y, -3.9), Vector3(1.05, DECK_Y, 0.9), Vector3(0.9, DECK_Y, 3.0)]
	for i in crew.size():
		var c := crew[i]
		var tw := c.create_tween()
		var v: Vector3 = (yer[i] as Vector3) - c.position
		c.rotation.y = atan2(v.x, v.z)
		tw.tween_property(c, "position", yer[i], maxf(v.length() / 1.6, 0.05))
		tw.tween_callback(c.set_activity.bind(["arms_folded", "stretch_up", "crouch", "stretch_up", "crouch"][i]))
	var kt := captain.create_tween()
	captain.rotation.y = 0.3
	kt.tween_property(captain, "position", Vector3(1.1, DECK_Y, 3.8), 3.2)
	kt.tween_property(captain, "rotation:y", PI, 0.5)


func _return() -> void:
	await hud.fade_to(1.0, 1.0)
	sea.queue_free()
	sea = null
	await get_tree().process_frame
	await GameState.kurulum_perdesi_bekle(scene_file_path, "donus")      # siyah kararma altında: sur ve liman yeniden kurulur
	walls = SeaWalls.new()
	walls.bolum = "19"     # TAŞIMA 11: --eskisur seçimi (SurSet.eski_istendi)
	walls.in_world = true
	add_child(walls)
	Audio.music("walls_night", 1.5)
	Audio.ambience("amb_sea_night")
	preload("res://scripts/level/night.gd").dawn(walls)      # 19o'da aynı dönüş şafakta kovalanıyor
	DON.isik_gucu(0.3)
	_kapi_kur()
	# Zincire dönüş: Haliç'in ağzına dışarıdan gelinir, geceki devriye bu kez kovalar
	phase = "donus"
	_d = _total - 6.0
	_v = HIZ
	_slow_t = 0.0
	_luffs = 0
	_place_ship(_d)
	player.pinned = true
	_seat()
	patrol.visible = true
	var geri := ship.global_basis.z * Vector3(1, 0, 1)
	patrol.global_position = ship.global_position + geri.normalized() * 34.0 + Vector3(0, 0, 9.0)
	patrol.rotation.y = ship.rotation.y
	for r: Person in _patrol_rowers:
		r.rig.row_phase = -1.0
	_okcu.equip("bow")
	_okcu_n = Nisanci.tak(_okcu, player, {"silah": "yay", "pay": 0.0, "yurur": false, "menzil": 90.0})
	for q: Person in crew + _tayfa_ek:
		DostTepki.tak(q, player, {"is": true})
	player.face(ship.to_global(Vector3(0, 3.0, -30.0)))
	await GameState.kurulum_perdesi_kapat()
	await hud.card([[tr("UI_CH19_BACK2"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	_take_sheet()
	hud.set_objective(tr("UI_OBJ19_KAC"))
	player.frozen = false
	await hud.fade_to(0.0, 1.0)
	_ok_dongusu()
	while _d > 12.0:
		await get_tree().process_frame
	# Zincir arkalarından kapanır; devriye önünde kalır
	hud.set_chase("", 0.0)
	hud.set_objective("")
	_okcu_n.call("dur")
	patrol_reis.emote("facepalm")
	Audio.sfx("kick_metal", -6.0, 0.5)
	for q in crew:
		q.emote("cheer")
	await get_tree().create_timer(0.1 if Stage.fast() else 2.6, false).timeout
	player.frozen = true
	_drop_sheet()
	await _rihtim()
	_outcome = "19.1" if _vote == 0 else "19.2"
	GameState.flags["brig_vote"] = _vote
	Siege.record(19, _photo, "SIEGE_NOTE_19_%s" % _outcome.split(".")[1])


## Rıhtım: gemi yanaşırken halat Niko'ya atılır, o çeker; rapor o sırada verilir (kapanış yaklaşık bir dakika donuktu)
func _rihtim() -> void:
	await hud.fade_to(1.0, 0.7)
	phase = "rihtim"
	patrol.visible = false
	ship.global_position = Vector3(-10.0, 0, 8.4)
	ship.rotation.y = PI * 0.5
	walls.niko.position = Vector3(-10.2, SeaWalls.QUAY_Y, -0.7)     # kulenin (x -9..-3) önünde değil, yanında
	walls.niko.look_target = player
	var ky := ship.to_local(walls.niko.global_position)      # Niko'nun olduğu borda
	var bs := signf(ky.x)
	player.pinned = false
	player.global_position = ship.to_global(Vector3(0.0, DECK_Y + 0.05, 0.0))
	player.face(walls.niko.global_position + Vector3(0, 1.5, 0))
	captain.position = Vector3(bs * 0.9, DECK_Y, -1.6)
	captain.look_target = walls.niko
	for q in crew:
		q.set_activity("")
		q.look_target = walls.niko
	var hy := Vector3(bs * 1.3, DECK_Y + 0.6, 0.9)
	Props.interactable(ship, "bagla", Vector3(0.8, 1.2, 0.9), hy)
	var kangal := Node3D.new()
	ship.add_child(kangal)
	Stage.rope_coil(kangal, Vector3(bs * 1.15, DECK_Y + 0.02, 0.9), 0.24, 4.0, 0.024)
	await hud.fade_to(0.0, 0.8)
	player.frozen = false
	var soz := [["SPK_NIKO", "D19_NK_01"], ["SPK_BRIG", "D19_C_REPORT"]]
	if _tezkire:
		soz += [["SPK_BRIG", "D19_C_REPORT_TEZKIRE"], ["SPK_NIKO", "D19_NK_TEZKIRE"]]
	soz += [["SPK_NIKO", "D19_NK_02"], ["SPK_NIHAT", "D19_N_END_TEZKIRE" if _tezkire else "D19_N_END"]]
	# Takvim geri sarılır (20 Mayıs'taki Bizans sayfası 7 Mayıs'ta açılır). Osmanlı tarafında bu satır UI_RECAP_19O_NEXT'te;
	# Bizans tarafında Siege.recap boş döner, o yüzden burada söylenir.
	if Siege.side() == "B":
		soz.append(["SPK_NIHAT", "D19_N_BACK_B"])
	hud.say_chain(soz)
	hud.set_objective(tr("UI_OBJ19_BAGLA"), hud.spot("bagla"))
	var t := 0.0
	while not _bagli and not GameState.autotest and t < 40.0:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	_bagli = true
	hud.set_prompt("")
	hud.set_objective("")
	kangal.queue_free()
	player.reach_grab(player.camera.global_position - player.camera.global_basis.z * 0.55)
	get_tree().create_timer(0.35, false).timeout.connect(player.release_grab)
	Audio.sfx("whoosh_fly", -8.0, 0.8)
	var ip := Stage.rope(self, ship.to_global(hy), ship.to_global(hy) + Vector3(0, 0.1, 0), 0.0, 0.024)
	var tw := create_tween()
	tw.tween_method(func(k: float):
		var a := ship.to_global(hy)
		var b := a.lerp(walls.niko.global_position + Vector3(0.1, 1.15, 0.35), k) + Vector3(0, sin(k * PI) * 1.3, 0)
		Stage.rope_to(ip, Stage.sag_points(a, b, 0.25, 8)), 0.0, 1.0, 0.05 if Stage.fast() else 0.8)
	await tw.finished
	walls.niko.reach_to(walls.niko.global_transform * Vector3(0, 1.15, 0.5), 0.05 if Stage.fast() else 3.2)
	# Niko çeker, gemi rıhtıma yanaşır
	var z0 := ship.global_position.z
	tw = create_tween()
	tw.tween_method(func(k: float):
		ship.global_position.z = lerpf(z0, 5.0, k)
		if not player.pinned:
			player.global_position.z += lerpf(z0, 5.0, k) - _yanas_z
		_yanas_z = lerpf(z0, 5.0, k)
		Stage.rope_to(ip, Stage.sag_points(ship.to_global(hy), walls.niko.global_position + Vector3(0.1, 1.15, 0.35), 0.18 * (1.0 - k) + 0.05, 8)), 0.0, 1.0, 0.05 if Stage.fast() else 3.4).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): Audio.sfx("land_thud", -8.0, 0.7))
	while hud.chain_busy():
		await get_tree().process_frame
	player.frozen = true


var _yanas_z := 8.4


## Kovalayan kayığın okçusu görünür, nişan alır, atar; yelken çırpındıkça kayık yaklaşır, oklar güverteye düşer
func _ok_dongusu() -> void:
	while is_inside_tree() and phase == "donus":
		await get_tree().create_timer(clampf(_ara / 9.0, 1.7, 4.5), false).timeout
		if not is_inside_tree() or phase != "donus" or _d < 16.0:
			return
		var yakin := _ara < 24.0
		var yer := ship.to_global(Vector3(randf_range(0.7, 1.5), DECK_Y if yakin else -1.0, randf_range(1.6, 4.0))) if yakin \
			else ship.to_global(Vector3(randf_range(-3.0, 3.0), -1.0, randf_range(7.0, 12.0)))
		_okcu_n.call("at_simdi", yer)


func _kovala(dt: float) -> void:
	# Yelken doluyken ara açılır, çırpınınca kapanır; zincirin önünde durur
	var arka := ship.global_position + (ship.global_basis.z * Vector3(1, 0, 1)).normalized() * 9.0 + Vector3(0, 0, 3.0)
	var v := arka - patrol.global_position
	var hiz := clampf(3.75 if v.length() > 9.0 else _v, 0.0, 4.2)
	if ship.global_position.x > 92.0 and patrol.global_position.x > 88.0:
		hiz = 0.0
		for r: Person in _patrol_rowers:
			r.rig.row_phase = Rig.ROW_REST
	_kayik_yuru(patrol, arka, hiz, dt)
	_ara = patrol.global_position.distance_to(ship.global_position)
	if _d > 14.0:
		hud.set_chase(tr("UI_CH19_ARA") % int(_ara), clampf(1.0 - (_ara - 12.0) / 26.0, 0.0, 1.0))


func _process(delta: float) -> void:
	_t += delta
	if ship == null:
		return
	if _kapi:
		var acik := _d > ZINCIR_D - 24.0 and _d < ZINCIR_D + 12.0 and phase != "intro"
		if phase == "donus":
			acik = _d < ZINCIR_D + 24.0 and _d > ZINCIR_D - 13.0
		_kapi.position.y = move_toward(_kapi.position.y, _kapi_y - (3.6 if acik else 0.0), delta * 2.2)
	match phase:
		"intro", "sail", "sail2", "patrol", "donus":
			_slow_t = maxf(0.0, _slow_t - delta)
			var hv := (7.0 if GameState.autotest else HIZ) * (0.45 if _slow_t > 0.0 else 1.0)
			if phase in ["intro", "patrol"]:
				hv = 0.0
			_v = move_toward(_v, hv, delta * (2.6 if not GameState.autotest else 9.0))
			_d = clampf(_d + _v * delta * (-1.0 if phase == "donus" else 1.0), 0.0, _total)
			_place_ship(_d)
			_seat()
			if phase in ["intro", "sail"]:
				_devriye(delta)
			elif phase == "donus":
				_kovala(delta)
			_sheet_step(delta)
		"rihtim":
			ship.global_position.y = sin(_t * 1.1) * 0.05
		"aegean":
			ship.global_position.y = sin(_t * 1.1) * 0.08
			ship.rotation.z = sin(_t * 0.8) * 0.03
	if is_instance_valid(_ip):
		var el := BABA
		if is_instance_valid(_sheet_rope):
			el = ship.to_local(_sheet_rope.global_position)
		Stage.rope_to(_ip, Stage.sag_points(el, ISKOTA, 0.02 if is_instance_valid(_sheet_rope) else 0.1, 6))


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(19, _outcome)
	await Siege.show_page(hud, 19)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(19)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW19_TITLE")
	c.nodes = [
		{"id": "out", "key": "FLOW19_OUT", "pos": Vector2(0.5, 0.12)},
		{"id": "empty", "key": "FLOW19_EMPTY", "pos": Vector2(0.5, 0.3)},
		{"id": "19.1", "key": "FLOW_19_1", "pos": Vector2(0.3, 0.5), "outcome": true},
		{"id": "19.2", "key": "FLOW_19_2", "pos": Vector2(0.7, 0.5), "outcome": true},
	]
	c.edges = [["out", "empty"], ["empty", "19.1"], ["empty", "19.2"]]
	for k in ["out", "empty", _outcome]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH19_STATS") % [_suspicion, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


## Kaza rotasından dönüş (siege_captive_18): kaptan Tolga'yı Türklerin köprüsünden tanır
var _captive_back := false

# ---------------------------------------------------------------- yelken halatı (v0.99.95)
# Zincirden kaçış eskiden seyirdi: gemi kendi gidiyor, oyuncu güvertede bekliyordu. Artık Tolga yelkenin halatını tutar;
# rüzgâr döndükçe A/D ile salar ya da çeker. Yelken çırpınırsa ses çıkar: gemi yavaşlar, kaptan fısıldar; devriyeden
# önce iki kez çırpınan yelken devriyenin şüphesini artırır (_suspicion).
var sheet_meter: BalanceMeter
var _sheet_rope: Node3D
var _wind := 0.0
var _wind_to := 0.0
var _wind_t := 0.0
var _trim := 0.0
var _off_t := 0.0
var _luffs := 0
var _luff_pre := 0
var _slow_t := 0.0


func _take_sheet() -> void:
	_sheet_rope = Node3D.new()
	_sheet_rope.set_meta("transient", true)
	player.camera.add_child(_sheet_rope)
	# Eldeki kısa parça; gerisi _ip: elden ön yelkenin alt köşesine (kameraya yapışık 1,8 m'lik düz çubuktu)
	Props.cyl(_sheet_rope, 0.016, 0.5, Vector3(0, -0.02, 0), Color("c8b48a"), Vector3.ZERO, 6)
	Props.strip_outlines(_sheet_rope)
	_sheet_rope.position = Vector3(-0.2, -0.42, -0.5)
	_sheet_rope.rotation_degrees = Vector3(-38, 0, 15)
	player.free_hold = Vector3(-0.2, -0.42, -0.5)
	if EsyaModel.k38_el(_sheet_rope, "halat_duz") != null:      # G38: bükümlü kendir, yumruğun içinden geçer
		player.sol_tut(_sheet_rope.position, _sheet_rope.basis.y)
	Audio.sfx("cloth", -10.0, 0.9)
	sheet_meter = BalanceMeter.new()
	sheet_meter.label_text = tr("UI_CH19_SAIL")
	sheet_meter.show_keys = true
	hud.add_child(sheet_meter)
	sheet_meter.place_bottom(220.0)          # güvertedeki tayfanın yüz hizasının altında (ortada yüzleri örtüyordu)


func _drop_sheet() -> void:
	if is_instance_valid(_sheet_rope):
		_sheet_rope.queue_free()
	_sheet_rope = null
	if is_instance_valid(sheet_meter):
		sheet_meter.queue_free()
	sheet_meter = null
	player.free_hold = Vector3.INF


func _sheet_step(dt: float) -> void:
	if sheet_meter == null:
		return
	sheet_meter.visible = not player.frozen
	# Eldeki parça yelkenin köşesine doğru gerilir
	if is_instance_valid(_sheet_rope):
		var u := (ship.to_global(ISKOTA) - _sheet_rope.global_position).normalized()
		var yz := u.cross(player.camera.global_basis.x)
		if yz.length() > 0.05:
			yz = yz.normalized()
			_sheet_rope.global_basis = Basis(u.cross(yz).normalized() * -1.0, u, yz * -1.0).orthonormalized()
	if player.frozen or get_tree().paused:
		return
	_wind_t -= dt
	if _wind_t <= 0.0:
		_wind_t = randf_range(2.0, 4.0)
		_wind_to = randf_range(-0.9, 0.9)
	_wind = move_toward(_wind, _wind_to, dt * 0.35)
	if GameState.autotest:
		_trim = _wind
	else:
		_trim = clampf(_trim + Input.get_axis("move_left", "move_right") * dt * 0.9, -1.0, 1.0)
	var err := _trim - _wind
	sheet_meter.value = clampf(err, -1.0, 1.0)
	if is_instance_valid(_sheet_rope):
		_sheet_rope.position = Vector3(-0.2 - _trim * 0.05, -0.42 - _trim * 0.05, -0.5 + _trim * 0.08)     # çekince el geri gelir, salınca gider
		if _sheet_rope.has_node("GModel"):
			player.sol_tut(_sheet_rope.position, _sheet_rope.basis.y)
		else:
			player.free_hold = _sheet_rope.position
	# Boşa düşen yelken gözle görülür çırpınır
	if is_instance_valid(_yelken):
		var cr := smoothstep(0.35, 0.8, absf(err)) + (0.8 if _slow_t > 0.0 else 0.0)
		_yelken.rotation.z = sin(_t * 17.0) * 0.022 * cr
		_yelken.position.x = sin(_t * 23.0) * 0.05 * cr
	if absf(err) > 0.55:
		_off_t += dt
	else:
		_off_t = maxf(0.0, _off_t - dt * 2.0)
	if _off_t > 1.2:
		_luff()


func _luff() -> void:
	_off_t = 0.0
	_luffs += 1
	if phase == "sail":
		_luff_pre += 1
	_slow_t = 2.0
	Audio.sfx("cloth", -2.0, 0.7)
	Audio.sfx("wood_creak", -8.0, 0.9)
	player.shake(0.15)
	if phase == "sail" and _luffs % 2 == 0:
		_fener_doner()      # "Fener bize döndü"
	hud.bark("SPK_BRIG", "D19_C_LUFF_1" if _luffs % 2 == 1 or phase == "donus" else "D19_C_LUFF_2", 2.6)


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "19.1", "flee": "19.2", "ship_ok_flee": "19.2"}.get(v, "19.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("19", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done
	# Tezkire yalnız cepteyken seçenek olur: gösterilince şüphe doğmaz, bayrak Galata'ya taşınır
	ok = ok and _tezkire == (v == "tezkire") and GameState.flags.get("brig_tezkire", false) == _tezkire
	ok = ok and _saved_aboard == (v == "saved") and _captive_back == (v == "captive18")
	ok = ok and _grain == {"ship_ok": 1, "ship_ok_flee": 1, "ship_bad": -1}.get(v, 0)
	if v == "tezkire":
		ok = ok and _suspicion == 0 and GameState.last_use("tezkire") == "brigantine_19"
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=19 variant=%s outcome=%s suspicion=%d tezkire=%s saved=%s grain=%d" % ["PASS" if ok else "FAIL", v, _outcome,
		_suspicion, _tezkire, _saved_aboard, _grain])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(name: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(name))
	print("shot: " + name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.show_remote(false)
	_d = _total * PATROL_AT
	_place_ship(_d)
	player.pinned = true
	phase = "patrol"
	_seat()
	patrol.visible = true
	for r: Person in _patrol_rowers:
		r.rig.row_phase = Rig.ROW_REST
	var at: Array = _along(_d)
	var side := (at[1] as Vector3).cross(Vector3.UP).normalized()
	patrol.global_position = ship.global_position + side * 5.5 + (at[1] as Vector3) * 3.0
	patrol.look_at(ship.global_position, Vector3.UP)
	await get_tree().create_timer(0.6, false).timeout
	player.face(patrol_reis.global_position + Vector3(0, 1.5, 0))
	hud.bark("SPK_PATROL", "D19_P_01", 30.0)
	await _shot("c19_01_patrol.png")
	hud.bark("SPK_PATROL", "", 0.01)
	phase = "aegean"
	walls.queue_free()
	walls = null
	patrol.visible = false
	await get_tree().process_frame
	_build_sea()
	ship.global_position = Vector3.ZERO
	ship.rotation = Vector3.ZERO
	player.pinned = false
	player.global_position = ship.to_global(Vector3(0.0, DECK_Y + 0.05, -5.0))
	await get_tree().create_timer(0.5, false).timeout
	player.face(Vector3(0, 1.0, -200.0))
	await _shot("c19_02_empty.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(9.0, 4.0, 12.0)
	cv.look_at(Vector3(0, 3.0, -2.0), Vector3.UP)
	cv.fov = 55.0
	cv.make_current()
	await _shot("c19_cover.png")
	get_tree().quit()
