extends Node3D
## Bölüm 19 (Osmanlı tarafı) — Devriye (Tolga · 3 Mayıs gecesi ve 23 Mayıs şafağı, Haliç'in ağzı).
##
## Bölüm 19'un öbür yüzü: Hamza Bey'in donanmasından bir devriye kayığı zincirin dışında dolaşır. Tolga kürektedir.
##   Gece zincirin açıklığından sarıklı, Osmanlı sancaklı bir brigantin çıkar. Devriye yanaşır; Tolga bir şey fark eder
##   (sarıklar ters sarılmış, kaptanın "aleyküm"ü İtalyanca). Reise söyler ya da susar; brigantin her durumda geçer.
##   Tespit: sancaklı brigantin açığa giderken. Yirmi gün sonra, şafakta aynı gemi geri döner; devriye kovalar
##   (kürek ritmi), brigantin zincirin ardına girer. Tarih yine aynı.
##   19O.1 Reise söyledi (inanmadı) · 19O.2 Sustu
##   Dallanma v3: 20 Nisan'da (29o) kancaları tutan kürekçiye reis şafak kovalamasında beş atış verir, tutmayana iki.
##   --autotest[=silent|hooks_ok|hooks_bad]   (varsayılan: 19O.1; hooks_ok: 29O.1, hooks_bad: 29O.2)

# Zincir yerel x ~104'te, Haliç'in içi +x: devriye dışarıda dolaşır, brigantin içeriden çıkıp açığa gider (yollar tersti)
const PATROL_PATH := [Vector3(-84, 0, 124), Vector3(-40, 0, 108), Vector3(-4, 0, 96), Vector3(20, 0, 80), Vector3(42, 0, 66), Vector3(56, 0, 60)]
const BRIG_PATH := [Vector3(128, 0, 38), Vector3(104, 0, 42), Vector3(70, 0, 50), Vector3(28, 0, 60), Vector3(-20, 0, 72), Vector3(-95, 0, 92)]
const CHASE_PATH := [Vector3(-132, 0, 109), Vector3(-92, 0, 99), Vector3(-18, 0, 79.5), Vector3(30, 0, 67.5), Vector3(70, 0, 57.5), Vector3(94, 0, 52)]
const DON_YOLU := [Vector3(94, 0, 52), Vector3(97, 0, 60), Vector3(90, 0, 70), Vector3(66, 0, 82), Vector3(10, 0, 98)]
const MEET_BRIG := 62.0     # brigantinin yolu üzerinde karşılaşma noktası (m)
const SPOT_AT := 0.79
const ZINCIR_D := 24.0      # brigantin yolunun zinciri kestiği yer (m)
const Olay := preload("res://scripts/level/deniz_olay.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const SeaBattle := preload("res://scripts/level/sea_battle.gd")
const DECK_Y := 0.75
const BRIG_DECK := 1.0
const DON := preload("res://scripts/level/donanma.gd")

var walls: SeaWalls
var player: Player
var hud: Hud
var meter: RowMeter
var cam: TespitCam
var boat: Node3D
var reis: Soldier
var rowers: Array[Person] = []
var _my_grip: OarGrip
var oars: Array[Node3D] = []
var ship: Node3D
var captain: Person
var brig_crew: Array[Person] = []
var fleet: Array[Node3D] = []
var phase := "intro"
var _outcome := ""
var told := false
var wished := false           # "Hayırlı yolculuklar" dedi: kayda kâtip olarak değil, iyi dilek olarak geçer
var gun_shots := 0
var gun_hits := 0
## Dallanma v3: 20 Nisan'ın (29o) izi. Kancaları tutan kürekçiye (29O.1) reis beş atış verir; tutmayana (29O.2) iki.
var _rifle_shots := 4
var brig_slow := 0.0
var _spotted := false
var _path: Array = PATROL_PATH
var _total := 0.0
var boat_d := 0.0
var brig_d := 0.0
var _speed := 0.0
var gap := 0.0
var _photo := ""
var _stand_up := false        # tespitte kayıkta ayakta (oturunca öndeki kürekçinin başı kareye girer)
var _t := 0.0
var _el_acik := false         # telsiz eli açık mı (yalnız değişince yazılır: vizör kalkınca el yeniden fırlıyordu)
var _atis := false            # tüfek sürüyor: iki tekne de ağır ağır kayar
var _kovala_v := 0.0
var _yanas := false           # kayık brigantine kürekle sokuluyor
var _siya := 0.0              # kürekler suda tutuluyor (geri tuşu)
var _islak := 0.0             # gülle dibine düştü: kayık yalpalar
var _kapi: Node3D
var _kapi_y := 0.0
var sur_gulle := 0
var sur_yedi := 0


func _ready() -> void:
	GameState.snapshot(19)
	if GameState.autotest and GameState.autotest_variant.begins_with("hooks"):
		GameState.chapter_outcomes[29] = "29O.1" if GameState.autotest_variant == "hooks_ok" else "29O.2"
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	meter = RowMeter.new()
	hud.add_child(meter)
	walls = SeaWalls.new()
	walls.bolum = "19o"     # TAŞIMA 11: --eskisur seçimi (SurSet.eski_istendi)
	walls.in_world = true
	add_child(walls)
	walls.niko.visible = false
	boat = _kayik(true)
	for i in 2:
		fleet.append(_kayik(false))
		fleet[i].visible = false
		DON.gizli_tayfa_uyut(fleet[i])
	_build_ship()
	# Hamza Bey'in donanması: Haliç'in ağzının dışında demirli kadırgalar (fenerleri yanık), aralarında kayıklar
	var rng := RandomNumberGenerator.new()
	rng.seed = 1903
	var kad: Array = []
	# Zincirin dışında, Boğaz'ın ağzında demirli: ızgara düzeninde (içeride, İtalyan gemilerinin arasındaydılar, bazıları iç içe)
	for i in 16:
		var gp := Vector3(-160.0 - (i / 4) * 46.0 + rng.randf_range(-6.0, 6.0), 0, 62.0 + (i % 4) * 44.0 + rng.randf_range(-5.0, 5.0))
		kad.append([gp, rng.randf_range(-0.3, 0.3) + PI * 0.5])
	var kay: Array = []
	for i in 6:
		kay.append([Vector3(-183.0 - (i / 3) * 46.0 + rng.randf_range(-3.0, 3.0), 0, 84.0 + (i % 3) * 44.0 + rng.randf_range(-3.0, 3.0)), rng.randf() * TAU])
	Horn.demirli_filo(self, kad, kay)
	_set_path(PATROL_PATH)
	_place(boat, _path, 0.0)
	_place(ship, BRIG_PATH, 0.0)
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


# ================================================================ yol

static func _length(path: Array) -> float:
	var l := 0.0
	for i in path.size() - 1:
		l += (path[i] as Vector3).distance_to(path[i + 1])
	return l


static func _along(path: Array, d: float) -> Array:
	d = clampf(d, 0.0, _length(path))
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var l := a.distance_to(b)
		if d <= l or i == path.size() - 2:
			return [a.lerp(b, clampf(d / l, 0.0, 1.0)), (b - a).normalized()]
		d -= l
	return [path[-1], Vector3.FORWARD]


func _set_path(p: Array) -> void:
	_path = p
	_total = _length(p)


func _place(n: Node3D, path: Array, d: float, flip := false) -> void:
	var at: Array = _along(path, d)
	var p: Vector3 = at[0]
	# Dönüş yola yayılır: köşede burun tek karede dönmez
	var dir := (((_along(path, d + 6.0)[0] as Vector3) - (_along(path, d - 6.0)[0] as Vector3)) * Vector3(1, 0, 1)).normalized() * (-1.0 if flip else 1.0)
	n.global_position = p + Vector3(0, sin(_t * 1.3 + n.get_index()) * 0.05, 0)
	n.look_at(p + dir, Vector3.UP)
	n.rotation.z = sin(_t * 0.9 + n.get_index()) * 0.02


# ================================================================ sahne

## Devriye kayığı: dar gövde, iki çift kürek, pruvada fener, kıçta reis. Tolga sol arka kürekte.
func _kayik(ours: bool) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	var ks := [
		{"z": -4.4, "w": 0.06, "top": 1.3, "bottom": 0.6},
		{"z": -2.0, "w": 1.0, "top": 1.0, "bottom": -0.2},
		{"z": 1.0, "w": 1.1, "top": 0.95, "bottom": -0.25},
		{"z": 3.8, "w": 0.7, "top": 1.3, "bottom": 0.3},
	]
	g.add_child(LowPoly.hull(ks, Color("3a2a1c"), Color("7e2420"), 0.9))
	# Dip tahtaları ve oturaklar gövdenin içine göre kesilmiş kalas (tek geniş levhaydı)
	preload("res://scripts/level/gemi.gd").guverte(g, ks, DECK_Y, -3.4, 3.6, Color("8a6a4a"), 0.08, 191)
	var otu: Array = []
	for z: float in [-1.2, 1.0]:
		otu.append([Vector3(1.86, 0.06, 0.3), Vector3(0, DECK_Y + 0.29, z + 0.09), Color("7a5a38")])      # üstü kalçanın altında (ölçüldü)
		for ax: float in [-0.8, 0.0, 0.8]:
			otu.append([Vector3(0.26, 0.27, 0.05), Vector3(ax, DECK_Y + 0.135, z + 0.09), Color("5a3e26"), Vector3(0, 90, 0)])
		for s: float in [-1.0, 1.0]:
			# Tolga sağ sırada: brigantin sağdan yanaşır, reise bakarken yanında kürekçi olmaz
			var mine := ours and s > 0.0 and z > 0.0
			if not mine:
				var r := Person.new({"coat": [Color("6a5040"), Color("5a6a7a"), Color("7a4a3a")][(rowers.size() + int(z)) % 3],
					"pants": Color("e8e0d0"), "hat": "bork" if s > 0.0 else "turban", "mustache": true})
				r.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
				DON.tayfa(r, rowers.size())
				r.set_meta("no_talk", true)
				r.position = Vector3(s * 0.45, DECK_Y, z)
				g.add_child(r)
				r.set_activity("row")
				r.rig.row_phase = Rig.ROW_REST
				rowers.append(r)
			# Iskarmoz kürekçinin yarım metre kıç tarafında: sap önünden geçer, iki eli sapta (OarGrip)
			var oar := OarGrip.make_oar(g, Vector3(s * 0.95, DECK_Y + 0.5, z + 0.5), s, 0.85, 2.4, 0.035, Vector2(0.55, 0.2), 0.12)
			if mine:
				_my_grip = OarGrip.phantom(g, Transform3D(Basis(), Vector3(s * 0.45, DECK_Y, z)), [[oar, "both"]])
			else:
				OarGrip.attach(rowers[-1], [[oar, "both"]])
			oars.append(oar)
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(0, 2.0, -3.4)
	lamp.light_color = Color("ffb060")
	lamp.light_energy = 2.0
	lamp.omni_range = 12.0
	g.add_child(lamp)
	# Fener direğin tepesinde demir kafesli gemi feneri (parlayan küreydi)
	preload("res://scripts/level/mutfak.gd").kalaslar(g, otu)
	preload("res://scripts/level/mutfak.gd").direkler(g, [[Vector3(0, DECK_Y, -3.4), Vector3(0, 1.72, -3.4), 0.035]], Color("5a3e26"), 9)
	DON.fener(g, Vector3(0, 1.72, -3.4), 0.12, true, 0.8)
	if ours:
		reis = Soldier.new(Color("2f5fa8"), "stand", "bork")
		reis.set_meta("spk", "SPK_PATROL")
		reis.position = Vector3(0, DECK_Y, 3.0)
		reis.rotation.y = PI
		g.add_child(reis)
	# Kayık izi (yayma P2): kıçta köpük, pruvada V, durgunken seyrek halka. Küçük kayıklar yakından üretir
	Vfx.wake(g, 0.0, {"stern": Vector3(0, 0, 3.8), "bow": Vector3(0, 0, -4.4), "width": 1.8, "far": 45.0 if ours else 30.0})
	return g


## Brigantin: bölüm 19'dakinin aynısı (sarıklı tayfa, direkte Osmanlı sancağı; kılık).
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
	Gemi.guverte(ship, ks, BRIG_DECK + 0.01, -6.4, 5.5, Color("a8845a"), 0.1, 19)
	preload("res://scripts/level/mutfak.gd").kati(ship, Vector3(3.0, 0.08, 10.5), Vector3(0, BRIG_DECK - 0.03, -0.5)).remove_meta("no_climb")
	for spec in [[Vector3(0, 0, -2.0), 8.0], [Vector3(0, 0, 2.2), 6.5]]:
		var mp: Vector3 = spec[0]
		var h: float = spec[1]
		# Yelken baş hizasının üstünde (alt kenarı güverteden ~2.6 m yukarıda): güvertede konuşanları örtmesin
		Gemi.latin_takim(ship, ks, mp + Vector3(0, BRIG_DECK, 0), h, {"bayrak": Color("b3262d")})
	for i in 5:
		var c := Person.new({"coat": [Color("6a5040"), Color("5a6a7a"), Color("7a4a3a"), Color("8a7a5a"), Color("4a4a5a")][i], "pants": Color("3a3028"),
			"hat": "turban", "beard": i % 2 == 0, "mustache": true})
		c.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
		DON.tayfa(c, i + 1)
		c.set_meta("no_talk", true)
		# Reisin (x 1, z 0.6) devriyeye (-X) bakan hattı boş kalır: sonuncusu kıça geçer
		c.position = Vector3(-0.8 + (i % 2) * 1.6, BRIG_DECK, -4.2 + i * 1.2 if i < 4 else 2.6)
		ship.add_child(c)
		brig_crew.append(c)
	captain = Person.new({"coat": Color("2a3a6a"), "pants": Color("2a2226"), "hat": "turban", "beard": true, "mustache": true, "skin": Color("dcae88"),
		"face": {"nose": "long", "brow": 1.2, "beard": "short", "head": Vector3(1.0, 1.05, 1.0)}})
	captain.set_meta("spk", "SPK_BRIG")
	captain.position = Vector3(1.0, BRIG_DECK, 0.6)
	captain.rotation.y = -PI * 0.5
	ship.add_child(captain)
	Vfx.wake(ship, 0.0, {"stern": Vector3(0, 0, 5.4), "bow": Vector3(0, 0, -6.8), "width": 3.0})


func _world_env() -> Environment:
	for c in walls.get_children():
		if c is WorldEnvironment:
			return (c as WorldEnvironment).environment
	return null


func _make_dawn() -> void:
	preload("res://scripts/level/night.gd").dawn(walls)
	DON.isik_gucu(0.3)      # fenerlerin sudaki ve duvardaki ışığı solar


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH19O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH19O_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	player.pinned = true
	player.show_remote(false)
	_seat()
	player.face(reis.global_position + Vector3(0, 1.4, 0))
	_capture_mouse()
	_kapi = SeaBattle.zincir_kapisi(walls, 26.0, 60.0)
	_kapi_y = _kapi.position.y if _kapi else 0.0
	await hud.fade_to(0.0, 1.0)
	# Kürek baştan elde: zincirin dışında devriye. Sözler çekerken duyulur (ilk kürek 36 sn sonra geliyordu)
	phase = "row"
	player.frozen = false
	meter.enabled = true
	hud.set_objective(GameState.tr_pad("UI_OBJ19O_ROW"))
	hud.say_chain([["SPK_NIHAT", "D19O_N_01"], ["SPK_PATROL", "D19O_R_01"], ["SPK_TOLGA", "D19O_T_01"], ["SPK_PATROL", "D19O_R_02"]])
	while boat_d < _total * SPOT_AT or hud.chain_busy():
		await get_tree().process_frame
	# Gözcülük: zincirin açıklığında bir gölge
	phase = "watch"
	meter.enabled = false
	hud.set_objective(GameState.tr_pad("UI_OBJ19O_WATCH"))
	hud.soz_akisi([["SPK_PATROL", "D19O_R_WATCH"]], {"is": true})      # reis konuşurken de aranır
	if GameState.autotest:
		await hud.soz_bitsin()
		_spot()
	var wt := 0.0
	var marked := false
	while not _spotted:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		wt += get_process_delta_time()
		if wt > 12.0 and not marked:
			marked = true          # 12 sn'de bulunamadıysa gölge işaretlenir (25 sn'de gözcü kendisi görür)
			hud.set_objective(GameState.tr_pad("UI_OBJ19O_WATCH"), ship, 3.0)
		if (Input.is_action_just_pressed("interact") and _looking_at(ship.global_position + Vector3(0, 3, 0), 12.0)) or wt > 25.0:
			_spot()
	hud.set_objective("")
	await _meet()
	await _photo_step()
	await _chase()
	await _end_chapter()


func _seat() -> void:
	if player.pinned:
		player.eye_height = Player.EYE if _stand_up else 1.15
		# Kürekte iki el kürekte; ayağa kalkınca sağ el açılır (29O ile aynı kural)
		if _stand_up != _el_acik:
			_el_acik = _stand_up
			player.show_remote(_stand_up)        # yeniden oturunca sağ el kürek için cebe
		if _atis:      # tüfekte de ayakta: öndeki kürekçinin başı hedefi kapatıyordu
			player.eye_height = Player.EYE
		var x := 0.45
		if (_stand_up or _atis) and is_instance_valid(captain):
			# Ayakta küpeşteye, brigantin tarafına geçer: öndeki kürekçinin başı kaptanı örtmesin
			var cx := boat.to_local(captain.global_position).x
			x = 0.8 * (1.0 if cx >= 0.0 else -1.0)
		player.global_position = boat.to_global(Vector3(x, DECK_Y + 0.05, 1.0))


func _looking_at(p: Vector3, cone: float) -> bool:
	var cam3 := player.camera
	var to := p - cam3.global_position
	return rad_to_deg((-cam3.global_transform.basis.z).angle_to(to.normalized())) < cone


func _spot() -> void:
	if _spotted:
		return
	_spotted = true
	hud.bark("SPK_TOLGA", "D19O_T_SPOT", 3.0)


## "Al şu tüfeği" derken tüfek reisin elindedir (söz bitince boş elde beliriyordu)
var _tufek: Node3D

func _tufek_goster() -> void:
	if is_instance_valid(reis) and not is_instance_valid(_tufek):
		_tufek = Handover.tufek_goster(reis)


## "Al şu tüfeği": reis tüfeği uzatır, Tolga'nın eline geçer (tüfek elde kendiliğinden beliriyordu)
func _rifle_from_reis() -> void:
	if not is_instance_valid(reis):
		return
	player.face(reis.global_position + Vector3(0, 1.4, 0))
	await Handover.take_from(self, player, reis, _tufek if is_instance_valid(_tufek) else Handover.rifle_model(), "rifle", 0.6)


## Yanaşma: brigantin karşılaşma noktasında, devriye yanında durur.
func _meet() -> void:
	phase = "meet"
	player.frozen = true
	# Brigantini karşılaşma noktasına getir; devriye yanına
	_yanas = true
	while brig_d < MEET_BRIG or boat_d < _total:
		brig_d = move_toward(brig_d, MEET_BRIG, 5.0 * get_process_delta_time())
		boat_d = move_toward(boat_d, _total, 5.0 * get_process_delta_time())
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
	var at: Array = _along(BRIG_PATH, MEET_BRIG)
	var side := (at[1] as Vector3).cross(Vector3.UP).normalized()
	var to := (at[0] as Vector3) - side * 5.0
	boat_d = _total          # _process kayığı yoldan yeniden yazmasın (yanaşma tween'i eziliyor, 25 m uzakta kalıyordu)
	Audio.sfx("wood_creak", -6.0, 0.8)
	# Kayık yanaşırken brigantine paralel döner (sonda 171° anında dönüyordu)
	var q0 := boat.global_basis.get_rotation_quaternion()
	var q1 := boat.global_transform.looking_at(to + (at[1] as Vector3), Vector3.UP).basis.get_rotation_quaternion()
	var tw := create_tween()
	var ysn := 0.1 if Stage.fast() else clampf(boat.global_position.distance_to(to) / 4.0, 1.6, 5.0)      # kürekle, kayarak değil
	tw.tween_property(boat, "global_position", to, ysn).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_method(func(k: float): boat.global_basis = Basis(q0.slerp(q1, k)), 0.0, 1.0, ysn).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): Audio.sfx("land_thud", -8.0, 0.7))      # bordalar değer
	await tw.finished
	_yanas = false
	# Tespitte olduğu gibi ayakta: oturunca öndeki kürekçinin başı brigantini ve kaptanı kapatıyordu
	_stand_up = true
	_seat()
	player.face(captain.global_position + Vector3(0, 1.5, 0))
	# Ayakta, serbest bakışla dinlenir: Tolga'nın fark ettiği sarığı, çizmeyi oyuncu da arayıp görsün
	player.frozen = false
	await hud.soz_bitsin()
	await hud.soz_akisi([["SPK_PATROL", "D19_P_01"], ["SPK_BRIG", "D19O_C_ANSWER"], ["SPK_TOLGA", "D19O_T_NOTICE"]], {"is": true})
	var c := await hud.choose(["UI_C19O_TELL", "UI_C19O_WISH", "UI_C19O_SILENT"], 12.0, 2 if GameState.autotest_variant == "silent" else 0)
	player.frozen = false      # ayakta, iki gemiye de bakabilir
	match c:
		0:
			told = true
			await hud.soz_akisi([["SPK_TOLGA", "D19O_T_TELL"], ["SPK_PATROL", "D19O_R_TELL"], ["SPK_BRIG", "D19O_C_TELL"]], {"is": true})
		1:
			wished = true
			await hud.soz_akisi([["SPK_TOLGA", "D19O_T_WISH"], ["SPK_BRIG", "D19O_C_WISH"]], {"is": true})
		_:
			await hud.soz_akisi([["SPK_PATROL", "D19O_R_SILENT"]], {"is": true})
	await hud.soz_akisi([["SPK_PATROL", "D19O_R_PASS"]], {"is": true})
	_stand_up = false
	_seat()
	phase = "leave"


func _photo_step() -> void:
	var target := Node3D.new()
	ship.add_child(target)
	target.position = Vector3(0, 4.0, 0)
	# Tespit için kayıkta ayağa kalkar: oturunca öndeki kürekçinin başı karenin altına girer
	_stand_up = true
	_seat()
	for i in 2:            # physics_frame oyuncunun fizik adımından önce gelir: göz ikinci adımda kalkmış olur
		await get_tree().physics_frame
	hud.set_objective(tr("UI_OBJ19O_PHOTO"), target, 0.0)      # işaret gemiyle gider
	player.frozen = false
	cam = TespitCam.new(player, hud, target, "siege19o")
	hud.add_child(cam)
	cam.max_dist = 120.0
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else 30.0):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	_stand_up = false
	_seat()
	hud.set_objective("")
	await hud.say_chain([["SPK_NIHAT", "D19O_N_GONE"]])      # geminin ardından bakabilir
	player.frozen = true


## Yirmi gün sonra, şafak: brigantin döner; devriye ve iki kayık daha kovalar. Brigantin zincirin ardına girer.
func _chase() -> void:
	await hud.fade_to(1.0, 1.0)
	await hud.card([[tr("UI_CH19O_LATER"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	_make_dawn()
	_set_path(CHASE_PATH)
	boat_d = 22.0
	brig_d = _length(BRIG_PATH) - 26.0
	for i in fleet.size():
		fleet[i].visible = true
	for q: Person in brig_crew:
		DostTepki.tak(q, player, {"is": true})
	phase = "chase_intro"
	_place(boat, _path, boat_d)
	_place(ship, BRIG_PATH, brig_d, true)
	_seat()
	player.face(ship.global_position + Vector3(0, 2.0, 0))
	await hud.fade_to(0.0, 1.0)
	# "Kürek! Yetişin!": bağırınca gerçekten çekilir (46 sn yalnız dinleniyordu); tüfek ondan sonra uzatılır
	player.frozen = false
	hud.set_objective(tr("UI_OBJ19O_CHASE"), ship, 4.0)
	phase = "kovala"
	_speed = 3.0
	meter.enabled = true
	hud.say_chain([["SPK_PATROL", "D19O_R_BACK"], ["SPK_TOLGA", "D19O_T_BACK"]])
	var kt := 0.0
	var tufek_soz := false
	while (kt < (1.0 if GameState.autotest else 11.0) or hud.chain_busy()) and brig_d > 118.0:
		await get_tree().process_frame
		if not get_tree().paused:
			kt += get_process_delta_time()
			if not tufek_soz and kt > 6.5:
				tufek_soz = true
				hud.soz_akisi([["SPK_PATROL", "D19O_R_GUN", _tufek_goster]], {"is": true})      # reis tüfeği uzatmadan kürek başında söyler
	meter.enabled = false
	hud.set_objective("")
	# Reis tüfeği uzatır; brigantinin güvertesindeki tayfa (yelken ve kürek başındakiler).
	# Vurulan her tayfa brigantini yavaşlatır (tarih aynı: yine zincirin ardına girer, ama ara daralır).
	phase = "shoot"
	player.frozen = true
	if tufek_soz:
		await hud.soz_bitsin()
	else:
		_tufek_goster()
		await hud.say("SPK_PATROL", "D19O_R_GUN")
	await _rifle_from_reis()
	await _hooks_memory()
	_atis = true
	var res: Dictionary = await GunRange.run(self, hud, player, {"targets": brig_crew, "shots": _rifle_shots,
		"limit": 22.0 + maxf(0.0, _rifle_shots - 4) * 5.5,
		"objective": tr("UI_OBJ19O_GUN") % _rifle_shots, "look": ship})
	_atis = false
	gun_shots = res["shots"]
	gun_hits = res["hits"]
	brig_slow = 0.45 * gun_hits
	GameState.bump_stat("osm_boat_gun", gun_hits, true)
	hud.soz_akisi([["SPK_TOLGA", "D19O_T_GUN_GOOD" if gun_hits >= 2 else "D19O_T_GUN_BAD"]], {"is": true})      # küreğe otururken
	phase = "chase"
	meter.enabled = true
	player.frozen = false
	hud.set_objective(tr("UI_OBJ19O_CHASE"), ship, 4.0)   # brigantinin üstünde işaret
	var start_gap := _gap()
	gap = start_gap
	_sur_atesi()
	var kanca := false
	while brig_d > ZINCIR_D + 6.0:
		await get_tree().process_frame
		if not kanca and brig_d < ZINCIR_D + 32.0 and _gap() < 24.0:
			kanca = true
			_son_kanca()      # son kulaçlar: reis kancayı savurur
		var g := _gap()
		gap = minf(gap, g)
		hud.set_chase(tr("UI_CH19O_GAP") % int(g), clampf(1.0 - (g - 8.0) / maxf(1.0, start_gap - 8.0), 0.0, 1.0))
	meter.enabled = false
	hud.set_chase("", 0.0)
	hud.set_objective("")
	phase = "enter"
	# Zincir brigantinin arkasından kalkar; kayık önünde kalır, reis lafını ederken geri dönülür
	Audio.sfx("kick_metal", -6.0, 0.5)
	hud.say_chain([["SPK_PATROL", "D19O_R_CHAIN"]])
	while brig_d > 2.0:
		brig_d = move_toward(brig_d, 0.0, 5.0 * get_process_delta_time())
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
	while hud.chain_busy():
		await get_tree().process_frame
	phase = "don"
	_set_path(DON_YOLU)
	boat_d = 0.0
	_speed = 0.0
	meter.enabled = true
	hud.set_objective(tr("UI_OBJ19O_DON"))
	var soz: Array = []
	if gap < 14.0:
		soz.append(["SPK_PATROL", "D19O_R_CLOSE"])
	soz.append(["SPK_TOLGA", "D19O_T_END_TOLD" if told else ("D19O_T_END_WISH" if wished else "D19O_T_END")])
	soz.append(["SPK_NIHAT", "D19O_N_END"])
	await hud.say_chain(soz)
	meter.enabled = false
	hud.set_objective("")
	player.frozen = true
	_outcome = "19O.1" if told else "19O.2"
	Siege.record(19, _photo, "SIEGE_NOTE_19O_W" if wished and not told else "SIEGE_NOTE_19O_%s" % _outcome.split(".")[1])


## 20 Nisan'da Baltaoğlu'nun kadırgasında atılan kancalar (29o) donanmada konuşulmuş: reis tüfeği ona göre verir.
func _hooks_memory() -> void:
	match Siege.outcome(29):
		"29O.1":
			_rifle_shots = 5
			await hud.say("SPK_PATROL", "D19O_R_HOOKS_OK")
		"29O.2":
			_rifle_shots = 2
			reis.emote("facepalm")
			await hud.say("SPK_PATROL", "D19O_R_HOOKS_BAD")


# ---------------------------------------------------------------- kovalamanın ortası ve sonu

## Surdaki savunanlar dönen gemiyi korur: mazgaldan top atılır, gülle kayığın varacağı yere gelir. Küreği suda tutup (geri tuşu)
## yavaşlayan kurtulur; çekmeyi sürdürenin dibine düşer, kürek ritmi bozulur. Üç atış, sonuncusu zincirin önünde.
func _sur_atesi() -> void:
	var yol := brig_d - ZINCIR_D
	for esik: float in [0.78, 0.5, 0.24]:
		while is_inside_tree() and phase == "chase" and brig_d - ZINCIR_D > yol * esik:
			await get_tree().process_frame
		if not is_inside_tree() or phase != "chase":
			return
		await _sur_topu()


func _sur_topu() -> void:
	var ileri := -boat.global_basis.z * Vector3(1, 0, 1)
	ileri = ileri.normalized()
	var agiz := Vector3(clampf(boat.global_position.x + 26.0, -40.0, 72.0), 14.6, -1.5)
	sur_gulle += 1
	# Önce mazgalda fitil ışır, uyarı çıkar; sonra atar
	var isik := OmniLight3D.new()
	isik.light_color = Color("ffb060")
	isik.light_energy = 4.0
	isik.omni_range = 9.0
	add_child(isik)
	isik.global_position = agiz + Vector3(0, 0.6, 1.2)
	hud.set_qte(tr("UI_19O_SUR_TOPU"))
	Audio.sfx_at("fuse_burn", isik, 0.0)
	await get_tree().create_timer(0.05 if Stage.fast() else 0.7, false).timeout
	var u := agiz.distance_to(boat.global_position)
	var ucus := clampf(u / 52.0, 0.5, 2.2)      # Olay.gulle_at'in uçuş süresi
	var hedef := boat.global_position + ileri * (_speed * (ucus + 0.1) + 1.0) + ileri.cross(Vector3.UP) * 2.4
	hedef.y = 0.0
	await Olay.gulle_at(self, agiz, hedef, 0.0, 0.5, -2.0)
	if not is_inside_tree():
		return
	isik.queue_free()
	hud.set_qte("")
	var uz := boat.global_position.distance_to(hedef)
	if uz < 4.6 and not GameState.autotest:
		sur_yedi += 1
		_islak = 2.2
		_speed *= 0.35
		meter.streak = 0
		player.shake(0.7)
		meter.say(tr("UI_19O_ISLANDI"), Color("ff9a6a"), 2.0)
		for r in rowers:
			if is_instance_valid(r) and r.get_parent() == boat and randf() < 0.6:
				r.emote("shrug")
	else:
		player.shake(0.25)
		meter.say(tr("UI_19O_KURTULDU"), Color("9fe08a"), 1.6)


## Ara kapandıysa reis kancayı brigantinin kıçına savurur; ip gerilir, brigantinin tayfası keser
func _son_kanca() -> void:
	if not is_instance_valid(reis):
		return
	var kic := func() -> Vector3: return ship.to_global(Vector3(0.7, 2.25, 5.3))
	reis.look_target = ship
	await Olay.kanca_at(self, reis, kic.call(), 0.9, 3.4)
	if not is_inside_tree() or not (phase in ["chase", "enter"]):
		return
	var ip := Stage.rope(self, reis.global_position + Vector3(0, 1.3, 0), kic.call(), 0.3, 0.022, Color("c8a878"))
	Audio.sfx("wood_creak", -2.0, 0.8)
	brig_slow += 0.9
	var kesen: Person = brig_crew[4]
	kesen.set_activity("lean_down")
	var t := 0.0
	while is_inside_tree() and t < 2.6 and (phase in ["chase", "enter"]):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		Stage.rope_to(ip, Stage.sag_points(Olay.sag_el(reis), kic.call(), 0.12, 7))
	if not is_inside_tree():
		return
	brig_slow -= 0.9
	kesen.set_activity("")
	kesen.emote("wave")
	Audio.sfx("cloth", 0.0, 1.4)
	var uc: Vector3 = kic.call()
	var tw := create_tween()
	tw.tween_method(func(k: float): Stage.rope_to(ip, Stage.sag_points(Olay.sag_el(reis), uc.lerp(Vector3(uc.x, 0.0, uc.z), k * k), 0.4, 7)), 0.0, 1.0, 0.5)
	tw.tween_callback(ip.queue_free)
	reis.look_target = null
	reis.emote("facepalm")


func _gap() -> float:
	return boat.global_position.distance_to(ship.global_position)


func _process(delta: float) -> void:
	_t += delta
	match phase:
		"intro", "row", "watch":
			if phase == "row":
				var target := (2.0 + 4.2 * meter.speed_factor()) if meter.enabled else 0.6
				_speed = move_toward(_speed, target, delta * 1.5)
				boat_d = minf(boat_d + _speed * delta, _total)
				if Input.is_action_just_pressed("jump") and not player.frozen:
					meter.press()
			if phase == "watch":
				brig_d = minf(brig_d + 3.0 * delta, MEET_BRIG - 14.0)
				_speed = move_toward(_speed, 0.5, delta)
				boat_d = minf(boat_d + _speed * delta, _total)
			_place(boat, _path, boat_d)
			_place(ship, BRIG_PATH, brig_d)
			_seat()
		"meet":
			_place(ship, BRIG_PATH, brig_d)
			if boat_d < _total:
				_place(boat, _path, boat_d)
			_seat()
		"leave":
			brig_d = minf(brig_d + 4.0 * delta, _length(BRIG_PATH))
			_place(ship, BRIG_PATH, brig_d)
			_seat()
		"chase_intro", "kovala", "chase", "enter", "shoot", "don":
			if phase == "shoot":      # iki tekne de ağırlaşır, ara korunur: beş atışın beşi de menzilde
				_kovala_v = move_toward(_kovala_v, 1.1 if _atis else 1.6, delta * 1.6)
				_speed = move_toward(_speed, _kovala_v, delta * 2.0)
				boat_d = minf(boat_d + _speed * delta, _total)
				brig_d = maxf(brig_d - _kovala_v * delta, 0.0)
			if phase in ["kovala", "chase", "don"]:
				_siya = move_toward(_siya, 1.0 if Input.is_action_pressed("move_back") and not player.frozen else 0.0, delta * 5.0)
				_islak = maxf(0.0, _islak - delta)
				var target := (3.0 + 5.0 * meter.speed_factor()) if meter.enabled else 1.0
				if phase == "don":
					target *= 0.55
				if _islak > 0.0:
					target = minf(target, 3.0)
				target = lerpf(target, 0.4, _siya)
				_speed = move_toward(_speed, target, delta * lerpf(1.5, 5.0, _siya))
				boat_d = minf(boat_d + _speed * delta, _total)
				if phase == "kovala":      # ilk bölüm: gemi önde, ara 28-40 m
					_kovala_v = clampf(5.4 + (32.0 - _gap()) * 0.12, 3.5, 7.0)
					brig_d = maxf(brig_d - _kovala_v * delta, 0.0)
				elif phase == "chase":
					_kovala_v = move_toward(_kovala_v, 5.2 - brig_slow, delta * 1.2)
					brig_d = maxf(brig_d - _kovala_v * delta, 0.0)
				if Input.is_action_just_pressed("jump") and not player.frozen:
					meter.press()
			_place(boat, _path, boat_d)
			if _islak > 0.0:
				boat.rotation.z += sin(_t * 6.0) * 0.09 * _islak / 2.2
			_place(ship, BRIG_PATH, brig_d, true)
			for i in fleet.size():
				# Biri sağda altı, öbürü solda on metre geride (ikisi iç içe duruyordu)
				var at: Array = _along(_path, boat_d)
				var y: Vector3 = at[1]
				var yan := y.cross(Vector3.UP)
				_place(fleet[i], _path, boat_d)
				fleet[i].global_position = (at[0] as Vector3) - y * (6.0 + i * 4.0) + yan * (8.5 if i == 0 else -8.5) + Vector3(0, sin(_t * 1.2 + i) * 0.05, 0)
			_seat()
	if _kapi:
		var acik := absf(brig_d - ZINCIR_D) < 24.0 and brig_d > 1.0 and phase in ["watch", "meet", "chase", "enter"]
		if phase in ["chase", "enter"] and brig_d < ZINCIR_D - 11.0:
			acik = false
		_kapi.position.y = move_toward(_kapi.position.y, _kapi_y - (3.6 if acik else 0.0), delta * 2.4)
	_animate_oars()


## Kürekçiler (ve Tolga'nın küreği) ibreyle çeker; ibre kapalıyken kayık kovalamacada ağır ağır yürürse kendi
## temposuyla, durgunken kürek başında beklerler. Kürekleri ve elleri OarGrip sürer.
func _animate_oars() -> void:
	var ph := Rig.ROW_REST
	if _siya > 0.5:
		ph = Rig.ROW_REST      # kürekler suda tutulur
	elif meter.enabled:
		ph = OarGrip.meter(meter.phase)
	elif (phase == "chase" and _speed > 0.3) or _yanas:          # zincirin ardında kayık durur: kürekler de (durgun kayıkta çekiliyordu)
		ph = fmod(_t * 0.45, 1.0)
	for r in rowers:
		if r.rig:
			r.rig.row_phase = ph
	if _my_grip:
		_my_grip.phase = ph
	# Kürekteyken Tolga'nın eli sapta (kürek kendi kendine çekiliyordu); ayaktayken bırakır
	player.oar_hold(_my_grip if (phase in ["intro", "row", "watch", "chase_intro", "kovala", "chase", "enter", "don"] or _yanas) and not _stand_up else null)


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
	c.title_text = tr("UI_FLOW19O_TITLE")
	c.nodes = [
		{"id": "patrol", "key": "FLOW19O_PATROL", "pos": Vector2(0.5, 0.12)},
		{"id": "19O.1", "key": "FLOW_19O_1", "pos": Vector2(0.3, 0.34), "outcome": true},
		{"id": "19O.2", "key": "FLOW_19O_2", "pos": Vector2(0.7, 0.34), "outcome": true},
		{"id": "back", "key": "FLOW19O_BACK", "pos": Vector2(0.5, 0.56)},
	]
	c.edges = [["patrol", "19O.1"], ["patrol", "19O.2"], ["19O.1", "back"], ["19O.2", "back"]]
	for k in ["patrol", _outcome, "back"]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH19O_STATS") % [int(gap), Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	c.footer_lines.insert(0, Grade.finish("19o"))
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "19O.1", "silent": "19O.2"}.get(v, "19O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("19", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and _spotted
	# Tüfek: en az üç atış (kancası tutmayana iki), en az bir isabet (brigantin yavaşlamış olmalı)
	ok = ok and gun_shots >= mini(3, _rifle_shots) and gun_hits >= 1 and brig_slow > 0.0
	ok = ok and _rifle_shots == {"hooks_ok": 5, "hooks_bad": 2}.get(v, 4)
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=19o variant=%s outcome=%s gap=%d gun=%d/%d rifle=%d" % ["PASS" if ok else "FAIL", v, _outcome, int(gap), gun_hits,
		gun_shots, _rifle_shots])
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
	player.show_remote(false)
	player.pinned = true
	phase = "meet"
	brig_d = MEET_BRIG
	_set_path(PATROL_PATH)
	boat_d = _total * 0.8
	meter.enabled = true
	await get_tree().create_timer(0.6, false).timeout
	player.face(ship.global_position + Vector3(0, 2.0, 0))
	hud.set_objective(GameState.tr_pad("UI_OBJ19O_ROW"))
	await _shot_png("c19o_01_row.png")
	meter.enabled = false
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	var mid := boat.global_position.lerp(ship.global_position, 0.5)
	var back := (boat.global_position - ship.global_position).normalized()
	cv.global_position = boat.global_position + back * 5.0 + back.cross(Vector3.UP) * 5.0 + Vector3(0, 3.0, 0)
	cv.look_at(mid + Vector3(0, 2.0, 0), Vector3.UP)
	cv.fov = 42.0
	cv.make_current()
	await get_tree().create_timer(0.3, false).timeout
	await _shot_png("c19o_cover.png")
	get_tree().quit()
