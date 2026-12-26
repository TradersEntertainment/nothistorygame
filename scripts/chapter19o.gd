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
# Şafakta gemi açıktan, Boğaz'dan kıvrılıp gelir (düz yolda son kovalama 5-13 saniyeye sıkışıyordu)
const BRIG_DONUS := [Vector3(128, 0, 38), Vector3(104, 0, 42), Vector3(70, 0, 50), Vector3(28, 0, 60), Vector3(-20, 0, 72), Vector3(-62, 0, 90), Vector3(-88, 0, 122), Vector3(-98, 0, 158)]
const CHASE_PATH := [Vector3(-96, 0, 198), Vector3(-90, 0, 160), Vector3(-80.5, 0, 125), Vector3(-57.5, 0, 97), Vector3(-18, 0, 79.5), Vector3(30, 0, 67.5), Vector3(70, 0, 57.5), Vector3(94, 0, 52)]
const NOBET_YERI := Vector3(54, 0, 87)      # devriyenin döndüğü yer: demirli nöbet kadırgasının bordası
const MEET_BRIG := 62.0     # brigantinin yolu üzerinde karşılaşma noktası (m)
const SPOT_AT := 0.79
const ZINCIR_D := 24.0      # brigantin yolunun zinciri kestiği yer (m)
const Olay := preload("res://scripts/level/deniz_olay.gd")
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const SeaBattle := preload("res://scripts/level/sea_battle.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const DECK_Y := 0.75
const BRIG_DECK := 1.0
const DON := preload("res://scripts/level/donanma.gd")
const B19 := preload("res://scripts/chapter19.gd")      # brigantin ve on iki adamı iki bölümde aynı
const Nisanci := preload("res://scripts/combat/nisanci.gd")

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
var _brig_yol: Array = BRIG_PATH
var brig_ek: Array[Person] = []
var _yelkenler: Array[Node3D] = []
var _sinen := 0
var _nobetci: Node                       # surdaki okçu: gürültüyü duyunca meşalesini kaldırır, bir ok atar
var _nobet_isik: OmniLight3D
var _duydu := 0
var _duy_t := 0.0
var _fd: Array[float] = [0.0, 0.0]       # dost kayıkların kendi yolu
var _fv: Array[float] = [0.0, 0.0]
var _fyol: Array = [CHASE_PATH, CHASE_PATH]
var _siya_sn := 0.0                      # top uyarısından beri kürek suda tutulan süre
var _toparla := 0.0
var _reis_onde := false
var _cekili := false                     # kancanın ipi gergin: kayık geminin ardında sürüklenir
var _don_q := Quaternion.IDENTITY
var _fdon_q: Array = [Quaternion.IDENTITY, Quaternion.IDENTITY]
var _don_t := 0.0
var _izle := false                       # final: Tolga ayağa kalkıp zincire bakar
var _izle_k := 0.0
var _izle_yan := -1.0
var _kapi_acik := false
var _kapi_gergin := 0.0                  # kalkan zincir gerilince bir an sudan çıkar
var _surdakiler: Array[Person] = []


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
	kad.append([Vector3(44, 0, 100), PI * 0.5])      # nöbet kadırgası: devriye buradan çıkar, buraya döner
	Horn.demirli_filo(self, kad, kay)
	for c in walls.get_children():      # 3 Mayıs gecesi ay ince hilaldi, sabaha karşı doğdu (dolunay 22-24 Mayıs'ta): diski gizli, ışık aynı
		if c is SkyBody:
			(c as SkyBody).visible = false
	_nobetci_kur()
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


## Vurulan tayfa ölmez, siner: halatı bırakıp küpeştenin ardına çöker ve orada görünür kalır ("korkut, yelken boşalsın"; yığılıyor,
## iki buçuk saniye sonra gözün önünde siliniyordu). İsabet sayısı aynıdır
class Tayfa extends Person:
	var sindi := Callable()

	func _init(p := {}) -> void:
		super(p)

	func shot(_from: Vector3) -> void:
		if sindi.is_valid():
			sindi.call(self)


## Brigantin: bölüm 19'dakinin aynısı, aynı on iki adam (sarıklı tayfa, direkte Osmanlı sancağı; kılık), hepsi işinin başında.
func _build_ship() -> void:
	ship = Node3D.new()
	add_child(ship)
	B19.brig_govde(ship)
	Mutfak.kati(ship, Vector3(3.0, 0.08, 10.5), Vector3(0, BRIG_DECK - 0.03, -0.5)).remove_meta("no_climb")
	_yelkenler = B19.brig_yelken(ship)
	var k: Dictionary = B19.brig_kisiler(ship, Tayfa)
	captain = k["kaptan"]
	brig_crew.assign(k["crew"])
	brig_ek.assign(k["ek"])
	for p: Tayfa in brig_crew + brig_ek:
		p.sindi = _tayfa_sindi
	B19.brig_gece(ship, brig_crew, brig_ek, boat)
	# Reise cevap veren kaptan sancak yanında: iskeleden yanaşan devriyeden çizmesine kadar görünür, önündeki hat boş
	captain.position = Vector3(1.0, BRIG_DECK, 0.6)
	captain.rotation.y = -PI * 0.5
	Vfx.wake(ship, 0.0, {"stern": Vector3(0, 0, 5.4), "bow": Vector3(0, 0, -6.8), "width": 3.0})


## Şafakta kaçarken: iskotada bir, kandilisada iki, halatta iki kişi ve yekeci ayakta (tüfeğin hedefi onlar); ötekiler küpeştenin
## ardına çökmüş, kaptan kıçta
func _safak_isi() -> void:
	B19.is_yeke(ship, brig_ek[4])
	B19.is_iskota(ship, brig_ek[5])
	B19.is_kandilisa(ship, brig_crew[3], 1.0)
	B19.is_kandilisa(ship, brig_crew[2], -1.0)
	B19.brig_birak(brig_crew[4])
	brig_crew[4].position = Vector3(-1.1, BRIG_DECK, 0.7)
	brig_crew[4].rotation.y = 0.0
	brig_crew[1].position = Vector3(1.1, BRIG_DECK, 0.3)
	brig_crew[1].rotation.y = 0.0
	B19.is_kangal(brig_crew[1])
	var cok := {brig_crew[0]: Vector3(-1.05, 0, -4.0), brig_ek[0]: Vector3(0.95, 0, -4.2), brig_ek[1]: Vector3(-0.45, 0, -5.2), brig_ek[2]: Vector3(1.15, 0, -2.9), brig_ek[3]: Vector3(-1.15, 0, -2.8)}
	for p: Person in cok:
		B19.brig_birak(p)
		p.position = (cok[p] as Vector3) + Vector3(0, BRIG_DECK, 0)
		p.rotation.y = 0.0
		p.set_activity("crouch")
	captain.look_target = null
	captain.position = Vector3(1.05, BRIG_DECK, 3.6)
	captain.rotation.y = 0.1


func _tayfa_sindi(p: Person) -> void:
	_sinen += 1
	B19.brig_birak(p)
	p.set_activity("crouch")
	Olay.kiymik(self, ship.to_global(Vector3(signf(p.position.x) * 1.45, 1.75, p.position.z)), 0.7)
	Audio.sfx_at("kick_metal", p, -8.0, 0.6)
	brig_slow = 0.45 * _sinen      # gemi isabet anında ağırlaşır
	_yelken_bosalt(_sinen)


## Halatı bırakılan yelken: seren iner, bezin karnı söner, rüzgârda çırpınır. İlk isabette kıç yelken, ikincide büyük yelken
func _yelken_bosalt(n: int) -> void:
	if n > 2:
		return
	var y := _yelkenler[1 if n == 1 else 0]
	y.set_meta("bos", true)
	y.set_meta("dolu", Vector2(y.position.y, (y.get_node("Bez") as Node3D).scale.x))
	Audio.sfx_at("cloth", y, 4.0, 0.7)
	var tw := y.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(y, "position:y", y.position.y - (1.0 if n == 1 else 1.4), 1.1)
	tw.tween_property(y.get_node("Bez"), "scale:x", 0.2, 0.7)


## Zincirin önünde tayfa halatlara yeniden asılır: gemi aradan dolu yelkenle geçer
func _yelken_doldur() -> void:
	for y in _yelkenler:
		if not y.has_meta("dolu"):
			continue
		var d: Vector2 = y.get_meta("dolu")
		y.remove_meta("dolu")
		y.remove_meta("bos")
		Audio.sfx_at("cloth", y, 6.0, 0.8)
		var tw := y.create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
		tw.tween_property(y, "position:y", d.x, 1.0)
		tw.tween_property(y, "rotation:y", 0.0, 0.4)
		tw.tween_property(y.get_node("Bez"), "scale:x", d.y, 0.8)


func _nobetci_kur() -> void:
	var yer := Vector3(30.0, SeaWalls.QUAY_Y + SeaWalls.WALL_H + 5.0, SeaWalls.WALL_Z + 1.2)
	var n := Person.new({"coat": Color("6a3a32"), "pants": Color("3a3028"), "hat": "helm", "mustache": true})
	n.set_meta("gderi_tip", "biz_muhafiz")
	n.set_meta("no_talk", true)
	n.set_meta("no_chat", true)
	n.position = yer
	add_child(n)
	_nobetci = Nisanci.tak(n, player, {"silah": "yay", "pay": 0.0, "yurur": false, "menzil": 1.0, "alev": 1.0})
	_nobet_isik = OmniLight3D.new()
	_nobet_isik.light_color = Color("ffa850")
	_nobet_isik.light_energy = 0.0
	_nobet_isik.omni_range = 16.0
	add_child(_nobet_isik)
	_nobet_isik.position = yer + Vector3(0.9, 2.6, 0.6)


## Reis "erken çekersen su şapırdar, sur duyar" der: gürültü çubuğu dolunca sur gerçekten duyar. Kulede meşale parlar, alevli bir ok
## kayığın önüne, suya düşer; kimse yaralanmaz, ama bütün kayık bir an donar
func _sur_duydu() -> void:
	_duydu += 1
	_duy_t = 9.0
	meter.noise = 0.25
	meter.streak = 0
	meter.say(tr("UI_19O_SUR_DUYDU"), Color("ff9a6a"), 3.0)
	Audio.sfx("fire_whoosh", -10.0, 0.8)
	var tw := _nobet_isik.create_tween()
	tw.tween_property(_nobet_isik, "light_energy", 7.0, 0.35)
	tw.tween_interval(3.5)
	tw.tween_property(_nobet_isik, "light_energy", 0.0, 1.5)
	var ileri := (-boat.global_basis.z * Vector3(1, 0, 1)).normalized()
	var p := boat.global_position + ileri * 7.0 - ileri.cross(Vector3.UP) * 3.0
	p += ileri * _speed * float(_nobetci.call("varis_sn", p))
	p.y = 0.0
	_nobetci.call("at_simdi", p)
	await _nobetci.dustu
	if is_inside_tree():
		DON.su_sutunu(self, p, 0.8)
		_speed *= 0.45
		player.shake(0.15)


func _world_env() -> Environment:
	for c in walls.get_children():
		if c is WorldEnvironment:
			return (c as WorldEnvironment).environment
	return null


func _make_dawn() -> void:
	preload("res://scripts/level/night.gd").dawn(walls)
	DON.isik_gucu(0.3)      # fenerlerin sudaki ve duvardaki ışığı solar
	for c in walls.get_children():      # 23 Mayıs: dolunaydan bir gün sonra
		if c is SkyBody:
			(c as SkyBody).visible = true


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
	meter.say(GameState.tr_pad("UI_19O_ILK"), Color("fff3d6"), 7.0)      # öğreten söz 24 sn sonra geliyor
	while boat_d < _total * SPOT_AT:      # iyi çeken erken varır: sözün kalanı gözcülükte sürer (yolun sonunda yerinde kürek sallıyordu)
		await get_tree().process_frame
		if meter.noise >= 0.7 and _duy_t <= 0.0 and not GameState.autotest:
			_sur_duydu()
	# Gözcülük: zincirin açıklığında bir gölge
	phase = "watch"
	meter.enabled = false
	hud.set_objective("")
	var arandi := [false]
	hud.soz_akisi([["SPK_PATROL", "D19O_R_WATCH", func():
		arandi[0] = true
		hud.set_objective(GameState.tr_pad("UI_OBJ19O_WATCH"))]], {"is": true})      # reis konuşurken de aranır
	if GameState.autotest:
		await hud.soz_bitsin()
		_spot()
	var wt := 0.0
	var marked := false
	while not _spotted:
		await get_tree().process_frame
		if get_tree().paused or not arandi[0]:      # duraklatmada ve reis istemeden sayaç akmaz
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
		if _izle_k > 0.0:      # finalde kürekten kalkar, zincirin yanındaki küpeşteye geçer: öndeki kürekçiler önünü kapatmaz
			var k := smoothstep(0.0, 1.0, _izle_k)
			player.eye_height = lerpf(1.15, Player.EYE, k)
			x = lerpf(0.45, 0.8 * _izle_yan, k)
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
	await get_tree().create_timer(0.1 if Stage.fast() else 2.5, false).timeout      # geminin ardından bakar
	player.frozen = true


## Yirmi gün sonra, şafak: brigantin döner; devriye ve iki kayık daha kovalar. Brigantin zincirin ardına girer.
func _chase() -> void:
	await hud.fade_to(1.0, 1.0)
	# "Brigantin Ege'ye çıktı" sözü yirmi gün geçerken: gemi daha gözümüzün önündeyken söyleniyordu
	await hud.card([[tr("UI_CH19O_LATER"), 26, Color("f2e6c9")]], 0.8)
	await hud.say_chain([["SPK_NIHAT", "D19O_N_GONE"]])
	hud.clear_card()
	_make_dawn()
	_set_path(CHASE_PATH)
	_brig_yol = BRIG_DONUS
	boat_d = 18.0
	brig_d = 250.0
	_safak_isi()
	_surdakiler_kur()
	for i in fleet.size():
		fleet[i].visible = true
		_fd[i] = boat_d - 6.0 - i * 4.0
		_fv[i] = 3.0
	for q: Person in brig_crew + brig_ek:
		DostTepki.tak(q, player, {"is": true})
	phase = "chase_intro"
	_place(boat, _path, boat_d)
	_place(ship, _brig_yol, brig_d, true)
	_seat()
	player.face(ship.global_position + Vector3(0, 2.0, 0))
	await hud.fade_to(0.0, 1.0)
	# "Kürek! Yetişin!": bağırınca gerçekten çekilir (46 sn yalnız dinleniyordu); tüfek ondan sonra uzatılır
	player.frozen = false
	hud.set_objective(tr("UI_OBJ19O_CHASE"), ship, 4.0)
	phase = "kovala"
	_speed = 3.0
	meter.enabled = true
	# Sözlerin hepsi kürekte ve atışta akar; donukluk yalnız tüfeğin elden ele geçişinde (7-19 sn donuk dinleniyordu)
	hud.say_chain([["SPK_PATROL", "D19O_R_BACK"], ["SPK_TOLGA", "D19O_T_BACK"], ["SPK_PATROL", "D19O_R_GUN", _tufek_goster]])
	var kt := 0.0
	while (kt < (1.0 if GameState.autotest else 9.0) or hud.chain_busy()) and brig_d > 160.0:
		await get_tree().process_frame
		if not get_tree().paused:
			kt += get_process_delta_time()
	meter.enabled = false
	hud.set_objective("")
	# Reis tüfeği uzatır; brigantinin güvertesindeki tayfa (yelken ve halat başındakiler).
	# Sinen her tayfa brigantini yavaşlatır (tarih aynı: yine zincirin ardına girer, ama ara daralır).
	phase = "shoot"
	player.frozen = true
	await hud.soz_bitsin()
	_tufek_goster()
	await _rifle_from_reis()
	_hooks_memory()
	_atis = true
	await Stage.oyuncu_don(player, ship.global_position + Vector3(0, 2.4, 0), 0.1 if Stage.fast() else 0.6)      # tüfek elde, yüz reise dönük kalıyordu
	var hedef: Array = brig_crew.slice(1) + [brig_ek[4], brig_ek[5]]
	var res: Dictionary = await GunRange.run(self, hud, player, {"targets": hedef, "shots": _rifle_shots,
		"limit": 18.0 + maxf(0.0, _rifle_shots - 4) * 4.5,
		"objective": tr("UI_OBJ19O_GUN") % _rifle_shots, "look": ship})
	_atis = false
	gun_shots = res["shots"]
	gun_hits = res["hits"]
	brig_slow = 0.45 * gun_hits
	GameState.bump_stat("osm_boat_gun", gun_hits, true)
	hud.soz_akisi([["SPK_TOLGA", "D19O_T_GUN_GOOD" if gun_hits >= 2 else "D19O_T_GUN_BAD"]], {"is": true})      # küreğe otururken
	phase = "chase"
	_reis_pruvaya()
	meter.enabled = true
	player.frozen = false
	hud.set_objective(tr("UI_OBJ19O_CHASE"), ship, 4.0)   # brigantinin üstünde işaret
	var start_gap := _gap()
	gap = start_gap
	_sur_atesi()
	var kanca := false
	while brig_d > ZINCIR_D + 16.0 or (_cekili and brig_d > ZINCIR_D + 11.0):
		await get_tree().process_frame
		# Ara kapanınca ya da son kulaçlarda reis kancayı savurur (yalnız arası 24 m'den az olan görüyordu)
		if not kanca and _reis_onde and ((_gap() < 16.5 and brig_d < ZINCIR_D + 72.0) or brig_d < ZINCIR_D + 42.0):
			kanca = true
			_son_kanca()
		var g := _gap()
		gap = minf(gap, g)
		hud.set_chase(tr("UI_CH19O_GAP") % int(g), clampf(1.0 - (g - 8.0) / maxf(1.0, start_gap - 8.0), 0.0, 1.0))
	meter.enabled = false
	hud.set_chase("", 0.0)
	hud.set_objective("")
	await _zincir_finali()
	_don_kur()
	phase = "don"
	meter.enabled = true
	hud.set_objective(tr("UI_OBJ19O_DON"), NOBET_YERI, 3.0)
	var soz: Array = []
	if gap < 14.0:
		soz.append(["SPK_PATROL", "D19O_R_CLOSE"])
	soz.append(["SPK_TOLGA", "D19O_T_END_TOLD" if told else ("D19O_T_END_WISH" if wished else "D19O_T_END")])
	soz.append(["SPK_NIHAT", "D19O_N_END"])
	hud.say_chain(soz)
	# Hem varınca hem söz bitince kapanır; çekmeyeni öbür kürekçiler götürür
	while boat_d < _total - 1.0 and _don_t < 25.0:
		await get_tree().process_frame
	meter.enabled = false
	hud.set_objective("")
	while hud.chain_busy():
		await get_tree().process_frame
	player.frozen = true
	_outcome = "19O.1" if told else "19O.2"
	Siege.record(19, _photo, "SIEGE_NOTE_19O_W" if wished and not told else "SIEGE_NOTE_19O_%s" % _outcome.split(".")[1])


## 20 Nisan'da Baltaoğlu'nun kadırgasında atılan kancalar (29o) donanmada konuşulmuş: reis tüfeği ona göre verir.
func _hooks_memory() -> void:
	match Siege.outcome(29):
		"29O.1":
			_rifle_shots = 5
			hud.soz_akisi([["SPK_PATROL", "D19O_R_HOOKS_OK"]], {"is": true})      # nişan alırken duyulur
		"29O.2":
			_rifle_shots = 2
			reis.emote("facepalm")
			hud.soz_akisi([["SPK_PATROL", "D19O_R_HOOKS_BAD"]], {"is": true})


# ---------------------------------------------------------------- kovalamanın ortası ve sonu

## Surdaki savunanlar dönen gemiyi korur: mazgaldan top atılır, gülle kayığın varacağı yere gelir. Küreği suda tutup (geri tuşu)
## yavaşlayan kurtulur; çekmeyi sürdürenin dibine düşer, kürek ritmi bozulur. Üç atış, sonuncusu zincirin önünde.
func _sur_atesi() -> void:
	var yol := brig_d - ZINCIR_D - 10.0
	for esik: float in [0.78, 0.5, 0.24]:
		while is_inside_tree() and phase == "chase" and brig_d - ZINCIR_D - 10.0 > yol * esik:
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
	_siya_sn = 0.0
	var seri := meter.streak
	Audio.sfx_at("fuse_burn", isik, 0.0)
	await get_tree().create_timer(0.05 if Stage.fast() else 0.7, false).timeout
	var u := agiz.distance_to(boat.global_position)
	var ucus := clampf(u / 52.0, 0.5, 2.2)      # Olay.gulle_at'in uçuş süresi
	# Yavaş kayığa da öne nişanlanır: küreği tutan her zaman kurtulur (yavaşken S tutmak işe yaramıyordu)
	var hedef := boat.global_position + ileri * (maxf(_speed, 3.8) * (ucus + 0.1) + (3.5 if _siya_sn > 0.1 else 1.0)) + ileri.cross(Vector3.UP) * 2.4
	hedef.y = 0.0
	await Olay.gulle_at(self, agiz, hedef, 0.0, 0.5, -2.0)
	if not is_inside_tree():
		return
	isik.queue_free()
	hud.set_qte("")
	var uz := boat.global_position.distance_to(hedef)
	if uz < 4.6 and _siya_sn < 0.35 and not GameState.autotest:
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
		if _siya_sn >= 0.35:      # uyarıya uyan ritmini yitirmez, kayık çabuk toparlanır (uyan, uymayandan geride kalıyordu)
			meter.streak = maxi(meter.streak, seri)
			_toparla = 3.0
		meter.say(tr("UI_19O_KURTULDU"), Color("9fe08a"), 1.6)


## Reis tüfeği aldıktan sonra kürekçilerin arasından, oturakların üstünden basarak pruvaya geçer: kanca oyuncunun önünden atılır
func _reis_pruvaya() -> void:
	reis.look_target = null
	var o := DECK_Y + 0.32      # oturağın üstü
	var yol := [Vector3(0, DECK_Y, 1.6), Vector3(0, o, 1.3), Vector3(0, o, 0.85), Vector3(0, DECK_Y, 0.55), Vector3(0, DECK_Y, -0.65), Vector3(0, o, -0.95), Vector3(0, o, -1.35), Vector3(0, DECK_Y, -1.65), Vector3(0.18, DECK_Y, -2.55)]
	var tw := reis.create_tween()
	var a := reis.position
	for p: Vector3 in yol:
		tw.tween_property(reis, "position", p, maxf(0.02, a.distance_to(p) / (12.0 if Stage.fast() else 1.0)))
		a = p
	tw.tween_callback(func(): _reis_onde = true)


## Son kulaçlar: reis pruvadan kancayı brigantinin kıçına savurur. Yakınsa tutar, ip gerilir, kayık sürüklenir; kaptan baltayla keser.
## Ara büyükse kanca kısa kalır, suya düşer. Ne olduğu kısa yazıyla da söylenir
func _son_kanca() -> void:
	if not is_instance_valid(reis):
		return
	var kic := func() -> Vector3: return ship.to_global(Vector3(0.7, 2.25, 5.3))
	var gemi_ileri := (-ship.global_basis.z * Vector3(1, 0, 1)).normalized()
	var kisa := _gap() > 24.0
	reis.look_target = ship
	if kisa:
		var el := reis.global_position + Vector3(0, 1.4, 0)
		var su: Vector3 = el + ((kic.call() as Vector3) - el).normalized() * 14.0 + gemi_ileri * _speed * 1.4
		su.y = 0.0
		await Olay.kanca_at(self, reis, su, 0.9, 3.4)
		if not is_inside_tree():
			return
		DON.su_sutunu(self, su, 0.8)
		Audio.sfx("splash", -4.0, 1.2)
		meter.say(tr("UI_19O_KISA"), Color("ff9a6a"), 2.4)
		reis.look_target = null
		reis.emote("facepalm")
		return
	# Atılan kanca geminin varacağı yere gider (savurma ve uçuş 1,65 sn)
	await Olay.kanca_at(self, reis, (kic.call() as Vector3) + gemi_ileri * _kovala_v * 1.65, 0.9, 2.6)
	if not is_inside_tree() or not (phase in ["chase", "enter"]):
		return
	var ip := Stage.rope(self, reis.global_position + Vector3(0, 1.3, 0), kic.call(), 0.3, 0.022, Color("c8a878"))
	var kn := Node3D.new()
	ship.add_child(kn)
	kn.position = Vector3(0.7, 2.25, 5.3)
	SeaBattle.demir_kanca(kn).rotation.x = PI
	Audio.sfx("kick_metal", -2.0, 1.3)
	Audio.sfx("wood_creak", -2.0, 0.8)
	player.shake(0.3)
	meter.say(tr("UI_19O_KANCA"), Color("9fe08a"), 2.4)
	_cekili = true
	brig_slow += 0.9
	_kaptan_keser()
	var t := 0.0
	while is_inside_tree() and t < 3.4 and (phase in ["chase", "enter"]):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		Stage.rope_to(ip, Stage.sag_points(Olay.sag_el(reis), kic.call(), 0.12, 7))
	if not is_inside_tree():
		return
	_cekili = false
	brig_slow -= 0.9
	_speed *= 0.5
	Audio.sfx("cloth", 0.0, 1.4)
	player.shake(0.35)
	meter.say(tr("UI_19O_KESTI"), Color("ff9a6a"), 2.6)
	var uc: Vector3 = kic.call()
	var tw := create_tween()
	tw.tween_method(func(k: float): Stage.rope_to(ip, Stage.sag_points(Olay.sag_el(reis), uc.lerp(Vector3(uc.x, 0.0, uc.z), k * k), 0.4, 7)), 0.0, 1.0, 0.6)
	tw.tween_callback(ip.queue_free)
	reis.look_target = null
	reis.emote("facepalm")


## İpi kesen kaptandır (vurulan tayfadan biri, bıçaksız, üç metre öteden "kesiyordu"): kıç küpeştesine gelir, baltayla vurur
func _kaptan_keser() -> void:
	captain.equip("axe")
	var tw := captain.create_tween()
	tw.tween_property(captain, "position", Vector3(0.62, BRIG_DECK, 4.55), 0.05 if Stage.fast() else 1.1)
	tw.parallel().tween_property(captain, "rotation:y", 0.1, 0.5)
	tw.tween_callback(func(): captain.activity = "chop")
	for i in 3:
		tw.tween_interval(0.02 if Stage.fast() else 0.62)
		tw.tween_callback(func(): Audio.sfx_at("pick_tap", captain, 2.0, randf_range(0.8, 1.0)))
	tw.tween_interval(0.02 if Stage.fast() else 0.5)
	tw.tween_callback(func():
		captain.activity = ""
		captain.emote("wave"))


# ---------------------------------------------------------------- final: zincir iner, brigantin aradan geçer, zincir ardından kalkar

## Zincirin inip kalkan parçasındaki kütüklerin su yüzündeki yerleri (dünya)
func _kapi_yerleri() -> Array:
	var l: Array = []
	var a: Vector3 = World1453.LANDMARKS["chain_s"]
	var b: Vector3 = World1453.LANDMARKS["chain_n"]
	var yer := World1453.region("horn_chain").affine_inverse()
	var n := int(a.distance_to(b) / 6.0)
	for k in n:
		var p := yer * a.lerp(b, (k + 0.5) / n)
		if p.z > 26.0 and p.z < 60.0:
			l.append(walls.to_global(Vector3(p.x, 0.0, p.z)))
	return l


## Baklalar babadan boşanır ya da toplanır: demir gürültüsü, her kütüğün yerinde kalkan su ve halka
func _zincir_yurur(yer: Array) -> void:
	Audio.sfx("wood_creak", -4.0, 0.55)
	for i in yer.size():
		var p: Vector3 = yer[i]
		Audio.sfx("kick_metal", -7.0, randf_range(0.42, 0.6))
		if i % 2 == 0:
			Audio.sfx("splash", -9.0, randf_range(0.7, 0.9))
		DON.su_sutunu(self, p, 1.7)
		Vfx.water_ring(self, p, 0.02, 0.8, 5.0, 2.4, 0.7)
		await get_tree().create_timer(0.02 if Stage.fast() else 0.2, false).timeout
		if not is_inside_tree():
			return


## Zincir gerildi: bir an sudan çıkar, baklalardan su boşalır; gemidekiler ve surdakiler bağırır
func _zincir_gerildi(yer: Array) -> void:
	Audio.sfx("kick_metal", -1.0, 0.4)
	Audio.sfx("wood_creak", -2.0, 0.7)
	var tw := create_tween()
	tw.tween_property(self, "_kapi_gergin", 0.75, 0.3).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_interval(0.5)
	tw.tween_property(self, "_kapi_gergin", 0.0, 1.1).set_trans(Tween.TRANS_SINE)
	var boyu := Vector3(0, 0, 1)
	if yer.size() > 1:
		boyu = ((yer[1] as Vector3) - (yer[0] as Vector3)).normalized()
	for p: Vector3 in yer:
		for k: float in [-1.6, 0.2, 1.9]:
			DON.su_savur(self, p + boyu * k + Vector3(0, 0.95, 0), p + boyu * (k + 0.3) + Vector3(-0.35, 0.0, 0), 0.55)
		Vfx.water_ring(self, p, 0.02, 0.6, 3.6, 1.8, 0.6)
	captain.activity = ""
	for q: Person in [captain] + brig_crew + brig_ek:
		if is_instance_valid(q) and not q.has_meta("gun_down"):
			q.emote("cheer")
	Audio.sfx("war_cry", -15.0, 1.08)
	for tur in 3:
		for q in _surdakiler:
			if is_instance_valid(q):
				q.get_tree().create_timer(randf_range(0.0, 0.5), false).timeout.connect(q.emote.bind("cheer"))
		if tur == 1:
			Audio.sfx("heave_shout", -15.0, 1.12)
			reis.look_target = null
			reis.emote("facepalm")
		await get_tree().create_timer(0.05 if Stage.fast() else 1.5, false).timeout
		if not is_inside_tree():
			return


## Zincirin iki yanındaki surda nöbetçiler: gemi içeri girince sevinirler
func _surdakiler_kur() -> void:
	var sp := get_world_3d().direct_space_state
	for i in 7:
		var x := 92.0 + i * 4.6
		var yer := Vector3.INF
		for z: float in [-1.0, -1.8, -2.6, -3.4]:
			var u := walls.to_global(Vector3(x, 45.0, z))
			var r := sp.intersect_ray(PhysicsRayQueryParameters3D.create(u, u + Vector3(0, -38.0, 0)))
			if not r.is_empty() and (r["normal"] as Vector3).y > 0.85 and (yer == Vector3.INF or (r["position"] as Vector3).y < yer.y - 0.3):
				yer = r["position"]
		if yer == Vector3.INF:
			continue
		var n := Person.new({"coat": [Color("6a3a32"), Color("4a5a6a"), Color("7a5a3a")][i % 3], "pants": Color("3a3028"), "hat": "helm", "mustache": true, "beard": i % 2 == 0})
		n.set_meta("gderi_tip", "biz_muhafiz")
		n.set_meta("no_talk", true)
		n.set_meta("no_chat", true)
		add_child(n)
		n.global_position = yer
		_surdakiler.append(n)
	print("ZINCIR surdaki=%d %s" % [_surdakiler.size(), _surdakiler[0].global_position if not _surdakiler.is_empty() else Vector3.ZERO])


## Dokuz on saniyelik an: kayık zincire dönük süzülür, Tolga ayağa kalkar; zincir gürültüyle iner, brigantin dolu yelkenle aradan geçer,
## zincir ardından kalkıp gerilir. (Gemi iki kürekçi ile reisin sırtının ardında kayboluyor, hedef yazısı da siliniyordu)
func _zincir_finali() -> void:
	phase = "enter"
	var yer := _kapi_yerleri()
	var orta := walls.to_global(Vector3(104.0, 0.0, 43.0))
	_izle_yan = 1.0 if boat.to_local(orta).x >= 0.0 else -1.0
	_izle = true
	hud.set_objective(tr("UI_OBJ19O_ZINCIR"), orta + Vector3(0, 1.0, 0), 0.0)
	_yelken_doldur()
	_kapi_acik = true
	_zincir_yurur(yer)
	var fov := player.camera.fov
	if not Stage.fast():
		create_tween().tween_property(player.camera, "fov", fov * 0.74, 1.6).set_trans(Tween.TRANS_SINE)
	player.frozen = true
	await Stage.oyuncu_don(player, orta.lerp(ship.global_position, 0.35) + Vector3(0, 3.0, 0), 0.1 if Stage.fast() else 1.0)
	player.frozen = false
	var t := 1.0
	var kap := -1.0
	var soz := false
	var gergin := false
	while brig_d > 2.0 or kap < 5.2 or hud.chain_busy():
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		t += dt
		brig_d = move_toward(brig_d, 2.0, 4.3 * dt)
		if not soz and t > 1.4:
			soz = true
			hud.say_chain([["SPK_PATROL", "D19O_R_CHAIN"]])
		if kap >= 0.0:
			kap += dt
			if kap > 1.7 and not gergin:
				gergin = true
				_zincir_gerildi(yer)
		elif brig_d < ZINCIR_D - 8.0:      # kıçı zinciri geçti
			kap = 0.0
			_kapi_acik = false
			_zincir_yurur(yer)
	hud.set_objective("")
	if not Stage.fast():
		create_tween().tween_property(player.camera, "fov", fov, 0.8).set_trans(Tween.TRANS_SINE)
	else:
		player.camera.fov = fov
	_izle = false


## Devriye yerine dönüş: yol kayığın o an durduğu yerden kurulur, burun birkaç saniyede döner (kayık tek karede zincirin dibine
## sıçrayıp 80 derece dönüyordu); dost kayıklar da kendi yerlerinden döner. Ucunda demirli nöbet kadırgası
func _don_kur() -> void:
	var p := boat.global_position * Vector3(1, 0, 1)
	var h := (-boat.global_basis.z * Vector3(1, 0, 1)).normalized()
	var r := h.cross(Vector3.UP)
	_don_q = boat.global_basis.get_rotation_quaternion()
	_don_t = 0.0
	_set_path([p, p + h * 3.0 + r, p + h * 4.0 + r * 6.0, p - h * 1.0 + r * 11.0, (p - h * 1.0 + r * 11.0).lerp(NOBET_YERI, 0.5) + r * 1.5, NOBET_YERI])
	boat_d = 0.0
	for i in 2:
		var q := fleet[i].global_position * Vector3(1, 0, 1)
		_fdon_q[i] = fleet[i].global_basis.get_rotation_quaternion()
		if i == 0:      # sağdaki bizden önce açığa döner, soldaki sur yanından
			_fyol[i] = [q, q + h * 2.0 + r * 4.0, q - h * 2.0 + r * 9.0, q - h * 20.0 + r * 16.0, q - h * 60.0 + r * 24.0]
		else:
			_fyol[i] = [q, q + h * 2.0 - r * 3.0, q - h * 4.0 - r * 6.0, q - h * 22.0 - r * 7.0, q - h * 60.0 - r * 4.0]
		_fd[i] = 0.0


## Dost kayıklar kendi küreğiyle gelir: biri sağda, öbürü solda geride. Oyuncu kürek tutunca durmazlar (kayığa çivili gibiydiler)
func _dostlar(delta: float) -> void:
	for i in fleet.size():
		var v := 3.0
		if phase != "don":
			v = clampf((boat_d - (4.0 + i * 5.0) - _fd[i]) * 0.7 + _speed, 0.4, 6.2) if phase != "enter" else clampf(boat_d - (6.0 + i * 5.0) - _fd[i], 0.0, 1.0) * _speed
			if _siya > 0.3:
				v = maxf(v, 2.6)
			if _fd[i] > boat_d + (3.0 if i == 0 else -4.0):
				v = 0.4
		_fv[i] = move_toward(_fv[i], v, delta * 1.4)
		_fd[i] = minf(_fd[i] + _fv[i] * delta, _length(_fyol[i]))
		var at: Array = _along(_fyol[i], _fd[i])
		_place(fleet[i], _fyol[i], _fd[i])
		if phase == "don":
			if _don_t < 4.0:
				fleet[i].global_basis = Basis((_fdon_q[i] as Quaternion).slerp(fleet[i].global_basis.get_rotation_quaternion(), smoothstep(0.0, 4.0, _don_t)))
			continue
		var ileri := -fleet[i].global_basis.z * Vector3(1, 0, 1)
		var yan := ileri.normalized().cross(Vector3.UP)
		fleet[i].global_position = (at[0] as Vector3) + yan * (8.5 if i == 0 else -8.5) + Vector3(0, sin(_t * 1.2 + i) * 0.05, 0)


func _gap() -> float:
	return boat.global_position.distance_to(ship.global_position)


func _process(delta: float) -> void:
	_t += delta
	_duy_t = maxf(0.0, _duy_t - delta)
	for y in _yelkenler:
		if y.has_meta("bos"):      # boşalan yelken rüzgârda çırpınır
			y.rotation.y = sin(_t * 4.3 + y.position.z) * 0.1 + sin(_t * 9.1) * 0.03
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
			var yon := boat.global_rotation.y
			_place(boat, _path, boat_d)
			_kayikla_don(yon)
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
				# Kaçan gemi biz durunca durmaz: yoluna gider, isabet aldıkça ağırlaşır; kayığı öbür üç kürekçi sürdürür
				_kovala_v = move_toward(_kovala_v, 3.7 - brig_slow, delta * 1.6)
				_speed = move_toward(_speed, 3.0 if _gap() > 13.0 else _kovala_v, delta * 2.0)
				boat_d = minf(boat_d + _speed * delta, _total)
				brig_d = maxf(brig_d - _kovala_v * delta, 0.0)
			if phase in ["kovala", "chase", "don"]:
				_siya = move_toward(_siya, 1.0 if Input.is_action_pressed("move_back") and not player.frozen else 0.0, delta * 5.0)
				_islak = maxf(0.0, _islak - delta)
				if _siya > 0.5:
					_siya_sn += delta
				_toparla = maxf(0.0, _toparla - delta)
				var target := (2.4 + 4.6 * meter.speed_factor()) if meter.enabled else 1.0
				if phase == "don":
					target = target * 0.72 if boat_d < _total - 6.0 else 0.8
					_don_t += delta
				elif _gap() < 13.5:      # kıçına değmeden ardında kalır
					target = minf(target, _kovala_v + (_gap() - 11.5) * 0.8)
				if _cekili:
					target = maxf(target, _kovala_v)
				if _islak > 0.0:
					target = minf(target, 3.0)
				target = lerpf(target, 0.4, _siya)
				_speed = move_toward(_speed, target, delta * lerpf(4.5 if _toparla > 0.0 else 1.5, 5.0, _siya))
				boat_d = minf(boat_d + _speed * delta, _total)
				if phase == "kovala":      # ilk bölüm: gemi önde, ara 28-40 m
					_kovala_v = clampf(4.4 + (32.0 - _gap()) * 0.12, 3.2, 6.0)
					brig_d = maxf(brig_d - _kovala_v * delta, 0.0)
				elif phase == "chase":
					_kovala_v = move_toward(_kovala_v, maxf(1.6, 4.1 - brig_slow), delta * 1.2)
					brig_d = maxf(brig_d - _kovala_v * delta, 0.0)
				if Input.is_action_just_pressed("jump") and not player.frozen:
					meter.press()
			elif phase == "enter":      # öbür kürekçiler kayığı zincirin önüne, bakılacak yere getirir
				_speed = move_toward(_speed, clampf((_total - 20.0 - boat_d) * 0.4, 0.0, 4.6), delta * 1.6)
				boat_d = minf(boat_d + _speed * delta, _total)
			var yon := boat.global_rotation.y
			_place(boat, _path, boat_d)
			if phase == "don" and _don_t < 4.0:
				boat.global_basis = Basis(_don_q.slerp(boat.global_basis.get_rotation_quaternion(), smoothstep(0.0, 4.0, _don_t)))
			if phase != "shoot":
				_kayikla_don(yon)
			if _islak > 0.0:
				boat.rotation.z += sin(_t * 6.0) * 0.09 * _islak / 2.2
			_place(ship, _brig_yol, brig_d, true)
			_dostlar(delta)
			_izle_k = move_toward(_izle_k, 1.0 if _izle else 0.0, delta / 0.9)
			_seat()
	if _kapi:
		var acik := _kapi_acik if phase in ["enter", "don"] else absf(brig_d - ZINCIR_D) < 24.0 and brig_d > 1.0 and phase in ["watch", "meet"]
		_kapi.position.y = move_toward(_kapi.position.y, _kapi_y + _kapi_gergin - (3.6 if acik else 0.0), delta * 2.6)
	_animate_oars()


## Oturan Tolga kayıkla birlikte döner (kayık yarım daire dönerken bakış denizde kalıyor, pruva yandan çıkıyordu)
func _kayikla_don(onceki: float) -> void:
	var fark := wrapf(boat.global_rotation.y - onceki, -PI, PI)
	if player.pinned and absf(fark) < 0.2:      # yol değişince kurulan kayık sıçrama sayılmaz
		player.rotation.y += fark


## Kürekçiler (ve Tolga'nın küreği) ibreyle çeker; ibre kapalıyken kayık kovalamacada ağır ağır yürürse kendi
## temposuyla, durgunken kürek başında beklerler. Kürekleri ve elleri OarGrip sürer.
func _animate_oars() -> void:
	var ph := Rig.ROW_REST
	if _siya > 0.5:
		ph = Rig.ROW_REST      # kürekler suda tutulur
	elif meter.enabled:
		ph = OarGrip.meter(meter.phase)
	elif (phase in ["chase", "shoot"] and _speed > 0.3) or (phase == "enter" and _speed > 0.8) or _yanas:          # zincirin ardında kayık durur: kürekler de (durgun kayıkta çekiliyordu)
		ph = fmod(_t * 0.45, 1.0)
	for r in rowers:
		if r.rig:
			var dost := fleet.find(r.get_parent())
			r.rig.row_phase = ph if dost < 0 else (fmod(_t * 0.5 + dost * 0.3, 1.0) if _fv[dost] > 0.7 else Rig.ROW_REST)
	if _my_grip:
		_my_grip.phase = ph
	# Kürekteyken Tolga'nın eli sapta (kürek kendi kendine çekiliyordu); ayaktayken bırakır
	player.oar_hold(_my_grip if (phase in ["intro", "row", "watch", "chase_intro", "kovala", "chase", "enter", "don"] or _yanas) and not _stand_up and _izle_k < 0.2 else null)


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
	# Vurulan siner (silinmez), yelken gerçekten boşalır, reis pruvaya geçer, kayık devriye yerine varır
	ok = ok and _sinen == gun_hits and _yelkenler[1].has_meta("bos") and (brig_crew + brig_ek).all(func(p): return p.visible)
	ok = ok and _reis_onde and phase == "don" and boat.global_position.distance_to(NOBET_YERI) < 6.0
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
