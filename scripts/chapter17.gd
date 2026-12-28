extends Node3D
## Bölüm 17 — Kundak (Tolga · 28 Nisan 1453, şafaktan iki saat önce). docs/SIEGE.md §3, Perde IV'ün ilk bölümü.
##
## Önsöz (Salı, Zaman Bürosu): Vikipedi'deki kuşatma sayfası "kaynak belirtilmeli" ile dolmuştur. Nihat, Tolga'ya
## Geçici Tanık Sözleşmesi (Form Z-1453/GT) imzalatır: olayları değiştirmeyecek, tespit edecektir.
## Haliç: Venedikli Giacomo Coco, Osmanlı gemilerini yakmak için gece baskınına çıkar. Tolga Trevisano'nun
## kadırgasında kürek çeker (ritim). Galata'da bir ışık yanar (tespit karesi; kimin yaktığını kaynaklar tartışır).
## Osmanlı topları açılır, Coco'nun fustası vurulup batar. Tolga suya düşen denizcileri kayığa çeker.
##   17.1 Üç denizci kurtarıldı · 17.2 Bir kısmı kurtarıldı · 17.3 Tolga suda kaldı: ilk düşüşte tayfa çeker (süre gider),
##   ikincisinde halat yetişmez; Osmanlı kayıkçıları ağla çeker. Kaza rotası (Dallanma v3 §3): sıradaki sayfa Fıçı
##   Köprü, Osmanlı tarafında, esir işçi olarak (Siege.DETOUR).
## 10H'de Niko'nun zincir nöbetçilerine leblebi verildiyse nöbetçiler fenerli kayıkla gelir: kurtarma süresi uzar.
## Dallanma v3: 20 Nisan'da (29) Cattaneo'nun gemisi bütün girdiyse (29.1) iki Cenevizli denizcisi bu gece kadırgadadır,
## kurtarmaya el verir (süre uzar); gemi yaralı girdiyse (29.2) tayfası karakayı onarıyor, kürekçi eksik (süre kısalır).
##   --autotest[=two|fall|lost|nophoto|chain|ship_ok|ship_bad]   (fall: bir düşüş, 17.1; lost: iki düşüş, 17.3 ve sapma)   (varsayılan: 17.1; ship_ok: 29.1, ship_bad: 29.2)

const PATH := [Vector3(-14, 0, 9), Vector3(-40, 0, 50), Vector3(-66, 0, 96), Vector3(-84, 0, 126), Vector3(-92, 0, 140)]
const REST_BACK := 13.0        # kayık, Coco'nun vurulduğu yerin bu kadar gerisinde durur
const LIGHT_AT := 58.0         # yol üzerinde Galata ışığının yandığı yer (m)
var galata_light := Vector3(270, 60, 271)      # _build_lantern kuleden hesaplar
const RESCUE_TIME := 40.0
## 10H'de zincir nöbetçilerine leblebi verildiyse (chain_watch) nöbetçiler fenerli kayıkla gelir: süre bu kadar uzar
const CHAIN_BONUS := 12.0
## 29.1: Cattaneo'nun iki denizcisi kurtarmada (+), 29.2: karaka onarımda, kürekçi eksik (−)
const SHIP_BONUS := 8.0
const DECK_Y := 0.95
const DON := preload("res://scripts/level/donanma.gd")
const CAPTIVE_AT := Vector3(-91.0, 0.0, 146.0)   # kaza rotasının şafağı: kuzey kıyıda demirli Osmanlı donanmasının önü (z 158)
const ROWER_Z := [-3.2, -1.6, 1.6, 3.2]
## Coco'nun kadırgası bizimkinin 4,5 m solunda (Tolga sol sırada oturur): ona bakınca öndeki kürekçinin başı araya girmez
const COCO_LANE := -4.5
const COCO_HIZ := 2.4          # Coco beklemez: Tolga kürek çekmezse bu hızla kendi gider (m/sn)
const COCO_ARA := 34.0         # en çok bu kadar uzaklaşır, sonra ağırdan alır

var walls: SeaWalls
var bureau: Bureau
var player: Player
var hud: Hud
var meter: RowMeter
var cam: TespitCam
var phase := "intro"
var _outcome := ""
var _saved := 0
var _fell := false
var _lost := false          # ikinci düşüş: tayfa yetişemedi, Osmanlı kayıkçıları çekti (17.3)
var _photo := ""
var _total := 0.0

var boat: Node3D
var boat_d := 0.0
var _speed := 0.0
var rowers: Array[Person] = []
var oars: Array[Node3D] = []
var my_oar: Node3D
var _my_grip: OarGrip
var trevisano: Person
var coco_boat: Node3D
var coco_d := 14.0
var coco: Person
var coco_rowers: Array[Person] = []
var ships: Array[Node3D] = []
var lantern: Node3D
var _lantern_light: OmniLight3D
var batteries: Array[Vector3] = []
var swimmers: Array = []        # {node: Person, body: StaticBody3D, saved: bool}
var nihat: Person
var wiki_board: Node3D
var _t := 0.0
var _gun_t := 0.0
var _rescue_t := 0.0
var _rescue_total := RESCUE_TIME
var _chain_help := false
var _genoese: Array[Person] = []       # 29.1: Cattaneo'nun kadırgaya gelen iki denizcisi


var _last_press := -100.0
var _idle_from := 0.0          # kürek bu anda açıldı: "Kürek bırakılmaz" bundan (ya da son basıştan) 4 sn sonra söylenir
var _idle_warn_t := -100.0

func _ready() -> void:
	Siege.snapshot_scene17()
	if GameState.autotest and GameState.autotest_variant == "chain":
		GameState.flags["chain_watch"] = true        # 10H: zincir nöbetçilerine leblebi verildi
	if GameState.autotest and GameState.autotest_variant.begins_with("ship_"):
		GameState.chapter_outcomes[29] = "29.1" if GameState.autotest_variant == "ship_ok" else "29.2"
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(false)
	hud.set_signal(0)
	meter = RowMeter.new()
	hud.add_child(meter)
	meter.stroke.connect(_on_stroke)
	for i in PATH.size() - 1:
		_total += (PATH[i] as Vector3).distance_to(PATH[i + 1])
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


# ================================================================ yol

## Yol üzerindeki d metredeki nokta ve yön.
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


func _place_boat(n: Node3D, d: float, bob_phase := 0.0, lateral := 0.0) -> void:
	var at: Array = _along(d)
	var dir: Vector3 = at[1]
	var p: Vector3 = (at[0] as Vector3) + dir.cross(Vector3.UP).normalized() * lateral
	n.global_position = p + Vector3(0, sin(_t * 1.3 + bob_phase) * 0.05, 0)
	n.look_at(p + dir, Vector3.UP)
	n.rotation.z = sin(_t * 0.9 + bob_phase) * 0.02


# ================================================================ sahne

func _build_horn() -> void:
	walls = SeaWalls.new()
	walls.bolum = "17"     # TAŞIMA 11: --eskisur seçimi (SurSet.eski_istendi)
	walls.in_world = true
	add_child(walls)
	walls.niko.visible = false
	boat = _galley(12.0, 1.35, Color("4a3524"), Color("7a2a24"), true)
	coco_boat = _galley(9.0, 1.1, Color("3e2c1e"), Color("2a4a7a"), false)
	for i in 2:
		ships.append(_merchant())
	_build_fleet()
	_build_lantern()
	_place_boat(boat, 0.0)
	_place_boat(coco_boat, coco_d, 1.0, COCO_LANE)
	_place_ships()
	# Kayıkların izi (yayma P2): kıçta köpük halkaları, pruvada V; durunca seyrek halka. Baş -z (look_at), kıç +z
	Vfx.wake(boat, 0.0, {"stern": Vector3(0, 0, 6.4), "bow": Vector3(0, 0, -6.6), "width": 2.4})
	Vfx.wake(coco_boat, 0.0, {"stern": Vector3(0, 0, 4.9), "bow": Vector3(0, 0, -5.1), "width": 2.0, "far": 60.0})


## Kürekli kadırga: gövde, güverte (katı), korkuluk, sıralar, kürekçiler ve kürekler.
func _galley(length: float, w: float, hull: Color, band: Color, is_ours: bool) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	var h := length * 0.5
	var Gemi := preload("res://scripts/level/gemi.gd")      # ASCI 44: güverte ve küpeşte kutuydu
	var ks := [
		{"z": -h - 0.6, "w": 0.06, "top": 1.95, "bottom": 0.9},
		{"z": -h * 0.6, "w": w, "top": 1.46, "bottom": -0.25},
		{"z": 0.0, "w": w * 1.1, "top": 1.42, "bottom": -0.35},
		{"z": h * 0.6, "w": w, "top": 1.48, "bottom": -0.25},
		{"z": h + 0.4, "w": w * 0.55, "top": 2.0, "bottom": 0.5},
	]
	g.add_child(LowPoly.hull(ks, hull, band, 1.15))
	Gemi.guverte(g, ks, DECK_Y, -h * 0.98, h * 0.98, Color("a8845a"), 0.08, int(length))
	if is_ours:
		var deck := Props.solid(g, Vector3(w * 1.7, 0.2, length * 0.95), Vector3(0, DECK_Y - 0.1, 0), Color("a8845a"))
		deck.get_child(0).visible = false
		deck.set_meta("ground", true)      # görünen güverteyle aynı yükseklikte (19'daki gibi; Unclip.floor_y)
		for s in [-1.0, 1.0]:
			var rail := Props.solid(g, Vector3(0.12, 0.55, length * 0.9), Vector3(s * (w * 0.88), DECK_Y + 0.28, 0), Color("5a3e26"))
			rail.set_meta("no_climb", true)
			rail.get_child(0).visible = false
		for z in [-h * 0.95, h * 0.95]:
			var uc := Props.solid(g, Vector3(w * 1.7, 0.55, 0.12), Vector3(0, DECK_Y + 0.28, z), Color("5a3e26"))
			uc.set_meta("no_climb", true)
			uc.get_child(0).visible = false
	# Sıralar ve kürekçiler (kürekçiler kıça bakar: Person +Z'ye bakar)
	var zs: Array = ROWER_Z if is_ours else [-2.2, 0.0, 2.2]
	for z: float in zs:
		var otu: Array = [[Vector3(w * 1.62, 0.06, 0.3), Vector3(0, DECK_Y + 0.29, z + 0.09), Color("7a5a3a")]]      # üstü kalçanın altında (ölçüldü)
		for ax: float in [-0.72, 0.0, 0.72]:
			otu.append([Vector3(0.26, 0.27, 0.05), Vector3(ax * w, DECK_Y + 0.135, z + 0.09), Color("5a3e26"), Vector3(0, 90, 0)])
		preload("res://scripts/level/mutfak.gd").kalaslar(g, otu)
		for s in [-1.0, 1.0]:
			if is_ours and s < 0.0 and is_equal_approx(z, 1.6):
				continue   # Tolga'nın yeri
			var r := Person.new({"coat": [Color("6a5040"), Color("5a6a7a"), Color("7a4a3a"), Color("8a7a5a")][rowers.size() % 4],
				"pants": Color("3a3028"), "mustache": rowers.size() % 2 == 0})
			r.set_meta("gderi_tip", "venedik_denizci")      # G25b: kadro modeli tipi
			DON.tayfa(r, rowers.size(), true)
			r.set_meta("no_talk", true)
			r.position = Vector3(s * w * 0.45, DECK_Y, z)
			g.add_child(r)
			r.set_activity("row")
			r.rig.row_phase = Rig.ROW_REST
			(coco_rowers if not is_ours else rowers).append(r)
			# Iskarmoz kürekçinin yarım metre kıç tarafında: sap kürekçinin önünden geçer, iki eli sapta (OarGrip)
			var oar := _oar(g, Vector3(s * w * 0.95, DECK_Y + 0.55, z + 0.5), s)
			OarGrip.attach(r, [[oar, "both"]])
			oars.append(oar)
	if is_ours:
		# Tolga'nın küreği: onun yerinden hayalet kürekçi çeker (oyuncunun ritmiyle)
		my_oar = _oar(g, Vector3(-w * 0.95, DECK_Y + 0.55, 0.1), -1.0)
		_my_grip = OarGrip.phantom(g, Transform3D(Basis(), Vector3(-w * 0.45, DECK_Y, 1.6)), [[my_oar, "both"]], 0.0, true)
		trevisano = Person.new({"face": {"nose": "long", "brow": 1.2, "beard": "short", "head": Vector3(1.0, 1.05, 1.0)},
			"coat": Color("6a1e22"), "pants": Color("2a2226"), "hat": "berretta", "beard": true, "skin": Color("e0b08a")})
		trevisano.set_meta("spk", "SPK_TREVISANO")
		# Kıç güvertesi: kaptan kürekçilerin başları üstünden görünsün (araya kürekçi girmesin)
		Props.solid(g, Vector3(1.4, 0.45, 1.1), Vector3(0, DECK_Y + 0.225, h * 0.8), Color("6a4a2c")).set_meta("no_climb", true)
		trevisano.position = Vector3(0, DECK_Y + 0.45, h * 0.8)
		trevisano.rotation.y = PI
		g.add_child(trevisano)
	else:
		coco = Person.new({"face": {"nose": "hook", "brow": 1.4, "brow_tilt": 6.0, "beard": "short", "head": Vector3(1.04, 1.0, 1.0)},
			"coat": Color("2a3a6a"), "pants": Color("2a2226"), "hat": "berretta", "beard": true, "mustache": true, "skin": Color("dcae88")})
		coco.set_meta("spk", "SPK_COCO")
		# Kıçta, arkadan gelen bizim kadırgaya dönük (pruvada dursa kürekçileri araya girer)
		coco.position = Vector3(0, DECK_Y, h * 0.8)
		coco.rotation.y = 0.0
		g.add_child(coco)
	return g


## Sap içeride (1.1 m: iki el yan yana), palanın ortası dışarıda 3 m
func _oar(g: Node3D, lock: Vector3, side: float) -> Node3D:
	return OarGrip.make_oar(g, lock, side, minf(1.1, absf(lock.x) - 0.1), 3.0, 0.04, Vector2(0.7, 0.22), 0.14)


## Yün ve pamuk çuvallarıyla kaplı iki büyük gemi (top güllesine karşı; Barbaro'da geçer).
func _merchant() -> Node3D:
	var g := Node3D.new()
	add_child(g)
	var Gemi2 := preload("res://scripts/level/gemi.gd")
	var KS := [
		{"z": -10.0, "w": 0.1, "top": 4.2, "bottom": 2.2},
		{"z": -6.0, "w": 2.8, "top": 3.4, "bottom": -0.8},
		{"z": 0.0, "w": 3.2, "top": 3.2, "bottom": -1.0},
		{"z": 6.0, "w": 2.8, "top": 3.8, "bottom": -0.6},
		{"z": 9.0, "w": 2.0, "top": 5.2, "bottom": 1.2},
	]
	g.add_child(LowPoly.hull(KS, Color("4a3322"), Color("5a2a22"), 2.6))
	var Mut := preload("res://scripts/level/mutfak.gd")
	Mut.direkler(g, [[Vector3(0, 2.6, -1.0), Vector3(0, 19.0, -1.0), 0.24, 0.0, null, true], [Vector3(-3.2, 15.0, -0.75), Vector3(3.2, 15.0, -0.75), 0.1]], Color("5a3e26"), 17)
	preload("res://scripts/level/gemi.gd").sarili(g, Vector3(-3.0, 14.8, -0.7), Vector3(3.0, 14.8, -0.7), 0.3, Color("b3a583"), 3)
	preload("res://scripts/level/gemi.gd").carmih(g, [[Vector3(0, 16.6, -1.0), [Vector3(-3.15, 3.3, -0.6), Vector3(-3.15, 3.3, 0.2), Vector3(-3.12, 3.35, 1.0)]],
		[Vector3(0, 16.6, -1.0), [Vector3(3.15, 3.3, -0.6), Vector3(3.15, 3.3, 0.2), Vector3(3.12, 3.35, 1.0)]]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 28 + ships.size()
	Gemi2.guverte(g, KS, 2.65, -8.6, 8.2, Color("8a6a46"), 0.12, 28)
	var yun: Array = []
	for s in [-1.0, 1.0]:
		for i in 14:
			var z := -7.0 + i * 1.1
			var yy := 2.75 + rng.randf_range(-0.15, 0.2)
			yun.append([Vector3(s * (Gemi2.en(KS, yy, z) + 0.06), yy, z), rng.randf_range(0.9, 1.12), rng.randf_range(0.0, 0.22)])      # bordayı izler (baştakiler gövdeden açıkta asılıydı)
	DON.yun_cuvallari(g, yun)      # bordaya asılı, halatla bağlı yün çuvalları (altı kenarlı toplardı)
	# Tayfa: dümende biri, küpeştede iki gözcü (iki gemi bomboş gidiyordu); yelken sarılı, gemiyi önde bir kayık çeker
	for t: Array in [[Vector3(0.0, 2.72, 7.0), PI, "hands_behind"], [Vector3(-1.9, 2.72, -3.4), -PI * 0.62, ""], [Vector3(1.9, 2.72, 1.2), PI * 0.6, "arms_folded"]]:
		var d := Person.new({"coat": [Color("6a5040"), Color("5a6a7a"), Color("7a4a3a")][_gemi_tayfa.size() % 3], "pants": Color("3a3028"), "mustache": _gemi_tayfa.size() % 2 == 0})
		d.set_meta("gderi_tip", "venedik_denizci")
		DON.tayfa(d, 3 + _gemi_tayfa.size(), true)
		d.set_meta("no_talk", true)
		d.position = t[0]
		d.rotation.y = t[1]
		g.add_child(d)
		if t[2] != "":
			d.set_activity(t[2])
		_gemi_tayfa.append(d)
	var ky := DON.kayik(g, Vector3(0, 0, -17.0), 0.0, 1.25, Color("4a3524"), Color("7a5a34"), {"esya": false, "kurek": false, "tohum": 3 + ships.size()})
	var kr := Person.new({"coat": Color("5a4a3a"), "pants": Color("3a3028"), "hat": "berretta", "mustache": true, "n": 1770 + ships.size()})
	kr.set_meta("gderi_tip", "venedik_denizci")
	kr.set_meta("no_talk", true)
	kr.scale = Vector3.ONE / 1.25
	kr.position = Vector3(0, 0.12, 0.25)
	ky.add_child(kr)
	kr.set_activity("row")
	kr.rig.row_phase = Rig.ROW_REST
	var kur: Array = []
	for s: float in [-1.0, 1.0]:
		kur.append([OarGrip.make_oar(ky, Vector3(s * 0.58, 0.62, 0.7), s, 0.5, 1.5, 0.03, Vector2(0.42, 0.15), 0.12), "auto"])
	OarGrip.attach(kr, kur)
	_cekenler.append(kr)
	Stage.rope(g, Vector3(0, 3.7, -9.6), Vector3(0, 0.6, -15.1), 0.35, 0.035)
	return g


var _gemi_tayfa: Array[Person] = []
var _cekenler: Array[Person] = []      # yün çuvallı gemileri yedekte çeken kayıkların kürekçileri
var _safak := false                    # rıhtımda, şafak: gemiler açıkta demirli


## Kıyı topu yün çuvallı gemiyi vurur: gülle çuvala gömülüp geri seker, denize düşer (çuvalların işi buydu)
func _yun_sekmesi() -> void:
	await get_tree().create_timer(2.6, false).timeout
	if ships.is_empty() or not is_instance_valid(ships[0]) or not (phase in ["guns", "hit"]):
		return
	var g: Node3D = ships[0]
	var agiz := batteries[2] + Vector3(0, 0.5, -1.6)
	_top(batteries[2], Vector3.INF)
	var yan := signf(g.to_local(agiz).x)
	var vur := g.to_global(Vector3(yan * 3.2, 2.8, -4.0))
	var dus := g.to_global(Vector3(yan * 8.5, 0.0, -6.5))
	var top := Props.ball(self, 0.22, agiz, Color("2a2624"), Vector3.ONE, 8)
	var n: Node3D = EsyaModel.gulle(top)
	if n == null:
		n = top
	Vfx.iz(n)
	var tw := n.create_tween()
	tw.tween_method(func(t: float) -> void: n.global_position = agiz.lerp(vur, t) + Vector3(0, 7.0 * t * (1.0 - t), 0), 0.0, 1.0, 0.9)
	tw.tween_callback(func() -> void:
		Vfx.dust(self, vur, 1.3)
		Audio.sfx_at("gulle_yer", vur, -3.5, 0.90))
	tw.tween_method(func(t: float) -> void: n.global_position = vur.lerp(dus, t) + Vector3(0, 5.0 * t * (1.0 - t), 0), 0.0, 1.0, 0.7)
	tw.tween_callback(func() -> void:
		_splash(dus)
		n.queue_free())


func _place_ships() -> void:
	for i in ships.size():
		# İlki bizimle neredeyse baş başa, sağda; ilk yeri sur kulesinin önünde (kıçı kulenin içindeydi)
		var d := maxf(boat_d - (6.0 if i == 0 else 26.0), 9.0 if i == 0 else 0.0)
		var at: Array = _along(d)
		var dir: Vector3 = at[1]
		var side := dir.cross(Vector3.UP).normalized() * (13.0 if i == 0 else (-24.0 if _safak else -11.0))
		if i < _cekenler.size() and _cekenler[i].rig:
			var gider := boat_d > (15.0 if i == 0 else 26.0) and _speed > 0.6 and phase in ["row", "row2", "guns"]
			_cekenler[i].rig.row_phase = fmod(_t / 1.4 + i * 0.4, 1.0) if gider else Rig.ROW_REST
		var p: Vector3 = at[0] + side
		ships[i].global_position = p + Vector3(0, sin(_t * 0.8 + i) * 0.08, 0)
		ships[i].look_at(p + dir, Vector3.UP)


## Kuzey kıyısında (Kasımpaşa, Pınarlar Vadisi) demirli Osmanlı kadırgaları, fenerleri ve kıyı topları.
func _build_fleet() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1453
	# Donanma: güverteli, oturaklı, kürekleri içeri alınmış, kıçı tenteli kadırgalar; tek çizimde çoğalır (boş gövdelerdi)
	var yer: Array = []
	for i in 9:
		var p := Vector3(-150.0 + i * 11.0, 0, 158.0 + rng.randf_range(-2, 3))
		yer.append(Transform3D(Basis(Vector3.UP, deg_to_rad(80 + rng.randf_range(-10, 10))), p + Vector3(0, -0.6, 0)))      # karina yerelde 0,2: su (y 0) gövdeyi 0,4 m örter
	for t in 2:
		var l2: Array = []
		for i in 9:
			if i % 2 == t:
				l2.append(yer[i])
		DON.filo(self, l2, func(o: Node3D) -> void: DON.kadirga(o, {"tohum": t + 1} if t == 0 else
			{"tohum": 2, "tente": Color("4a5a3a"), "serit": Color("cfc09a"), "renk": Color("46321f"), "bant": Color("8a6a2a")}), "Donanma%d" % t)
	DON.fener_yansimasi(self, [yer[1] * Vector3(0, 3.5, 7.4), yer[4] * Vector3(0, 3.5, 7.4), yer[7] * Vector3(0, 3.5, 7.4)], 0.0)
	for i in 9:
		var g := Node3D.new()
		g.transform = yer[i]
		add_child(g)
		if i % 3 == 1:
			DON.fener(g, Vector3(0, 3.35, 6.95), 0.17)
			var l := OmniLight3D.new()
			l.position = Vector3(0, 3.2, 6.5)
			l.light_color = Color("ffb060")
			l.light_energy = 1.2
			l.omni_range = 9.0
			g.add_child(l)
	# Toplar gerçek kıyıda: tek haritada kıyı daha geride kalmış, üç batarya denizin ortasında tümseklerde duruyordu
	var bol := World1453.region("horn_chain")
	for x: float in [-128.0, -104.0, -80.0]:
		var bp := Vector3(x, 3.0, 171.0)
		for k in 60:
			var w := bol * Vector3(x, 0, 190.0 + k)
			var y := World1453.surface_h(w.x, w.z) - bol.origin.y
			if y > 1.6:
				w = bol * Vector3(x, 0, 193.0 + k)
				bp = Vector3(x, World1453.surface_h(w.x, w.z) - bol.origin.y + 1.4, 193.0 + k)
				break
		batteries.append(bp)
		# ASCI 44: kutu + silindirdi; toprak set üstünde kızaklı bombard, namlusu limana (-z) bakar
		preload("res://scripts/level/moloz.gd").toprak_set(self, 5.4, 1.2, 4.4, bp + Vector3(0, -1.5, 0.4), Color("4a4236"), 17 + int(x))
		EsyaModel.bombard(self, bp + Vector3(0, -0.32, 0.4), 180.0, 1.25)


func _build_lantern() -> void:
	lantern = Node3D.new()
	# Işık Galata Kulesi'nin şerefesinde yanar (kule tek haritadaki yerinde değildi: fener Tophane'nin üstünde havada asılıydı)
	var tw: Vector3 = World1453.LANDMARKS["galata_tower"]
	var bol := World1453.region("horn_chain")
	var kule := bol.affine_inverse() * Vector3(tw.x, World1453.galata_top(tw) - 1.2, tw.z)
	var don := (Vector3(0, 0, 60.0) - kule) * Vector3(1, 0, 1)
	galata_light = kule + don.normalized() * 7.2 + Vector3(0, 1.6, 0)
	lantern.position = galata_light
	lantern.scale = Vector3.ONE * 1.5
	add_child(lantern)
	DON.isaret_feneri(lantern)      # parlayan küreydi
	_lantern_light = OmniLight3D.new()
	_lantern_light.light_color = Color("ffc060")
	_lantern_light.light_energy = 6.0
	_lantern_light.omni_range = 40.0
	lantern.add_child(_lantern_light)
	lantern.visible = false


func _build_bureau() -> void:
	bureau = Bureau.new()
	add_child(bureau)
	nihat = Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true,
		"hair": Color("3a2a1e"), "skin": Color("ecb892")})
	nihat.position = Bureau.NIHAT_OFFICE_POS   # ofisin içinde, masanın yanında (eskiden koridordaydı: duvarın arkası)
	nihat.rotation.y = deg_to_rad(200)
	bureau.add_child(nihat)
	nihat.look_target = player
	# Duvardaki ekran: Vikipedi sayfası, her paragrafın yanında kırmızı [kaynak belirtilmeli]. Ara bölümden sonra
	# değişiklik farkını gösterir (EdirneInterlude.wiki_diff)
	var board := Node3D.new()
	wiki_board = board
	board.position = Vector3(-2.9, 1.65, 1.0)
	board.rotation.y = PI / 2.0
	bureau.add_child(board)
	var esya := preload("res://scripts/level/buro_esya.gd")
	if esya.acik():
		esya.beyaz_pano(board, 1.7, 1.2)      # düz beyaz kutuydu (27'deki gibi çerçeveli)
	else:
		Props.box(board, Vector3(1.7, 1.2, 0.06), Vector3.ZERO, Color("f4f4f0"))
	Props.label(board, tr("PROP17_WIKI_TITLE"), Vector3(-0.24, 0.44, 0.035), 28, Color("202122"), Vector3.ZERO, 1.0)
	for i in 5:
		var y := 0.22 - i * 0.18
		Props.box(board, Vector3(0.9, 0.045, 0.005), Vector3(-0.3, y, 0.035), Color("a2a9b1"))
		Props.label(board, tr("PROP17_WIKI_CN"), Vector3(0.46, y, 0.036), 13, Color("cc2a2a"), Vector3.ZERO)
	player.global_position = Bureau.SPAWN_POS + Vector3(0, 0.05, 0)
	player.face(nihat.global_position + Vector3(0, 1.5, 0))


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	# Büro önceden geçildiyse (kuşatma 28 Nisan'dan önceki bir bölümle başladı) doğrudan Haliç'e
	var skip_bureau: bool = GameState.flags.get("siege_bureau_done", false) and GameState.autotest_variant != "route"
	if not skip_bureau:
		# Büro açılış perdesinin altında kurulur: kartın ardından ikinci bir "Yükleniyor" çıkıyordu
		await GameState.kurulum_perdesi_bekle(scene_file_path, "buro")
		_build_bureau()
		await GameState.kurulum_perdesi_kapat()
		# Nihat Tolga'yı ayrıldığı andan (26 Nisan 1453) zamanın dışına çeker (v0.99.6: eskiden yalnız kart vardı)
		await hud.play_jump({"from": Siege.upper(tr("UI_JUMP_APRIL26")), "to": tr("UI_JUMP_BUREAU"),
			"caption": tr("UI_JUMP_CAP_IN"), "secs": 2.2})
		await hud.card([[tr("UI_ACT4_TITLE"), 38, Color("f2e6c9")], [tr("UI_ACT4_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
		hud.clear_card()
		Audio.music("bureau", 0.8)              # Büro önsözü: sur gecesinin müziği değil
		Audio.ambience("fluorescent")
		await _prologue()
		GameState.flags["siege_bureau_done"] = true
		# Kuşatmanın bu taraftaki ilk bölümü 17 değilse (11 ya da 20 Nisan) oraya. Otomatik test 17'nin kendisini
		# sınar (=route yalnız yolu yazar); Osmanlı tarafı her durumda kendi sahnesine geçer.
		var first := Siege.first_path()
		if GameState.autotest_variant == "route":
			print("ROUTE side=%s first=%s" % [Siege.side(), first])
			print("AUTOTEST PASS chapter=17 variant=route first=%s" % first)
			get_tree().quit(0)
			return
		# Asansörle ilk sayfaya (v0.99.6: eskiden ekran kararıp sahne değişiyordu)
		await _send_off(first)
		if GameState.autotest_variant.begins_with("edirne"):
			_edirne_report()
			return
		hud.set_fade(1.0)
		if Siege.side() == "O" or (first != scene_file_path and not GameState.autotest):
			GameState.change_scene(first)
			return
		bureau.queue_free()
		bureau = null
		nihat = null
		await get_tree().process_frame
	await GameState.kurulum_perdesi_bekle(scene_file_path, "halic")      # Büro'dan sonra siyahta (bölüm buradan açılıyorsa açılış perdesi durur)
	_build_horn()
	await GameState.kurulum_perdesi_kapat()
	Audio.music("walls_night", 1.5)
	Audio.ambience("amb_sea_night")
	Audio.voice_space("outdoor")             # Haliç açık deniz (Büro'nun oda yankısı kalıyordu)
	await hud.card([[tr("UI_CH17_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH17_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	player.pinned = true
	player.show_remote(false)
	_seat_player()
	player.face(boat.global_position + (-boat.global_transform.basis.z) * 20.0 + Vector3(0, 1.0, 0))
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	phase = "brief"
	# Öteki Bizans sayfaları gibi Nihat'ın açılış cümlesi (29'dan sekiz gün sonra, Venedik kadırgası). Büro önsözü
	# bu koşuda oynandıysa Nihat zaten gönderdi: tekrar yok
	if skip_bureau:
		await hud.say("SPK_NIHAT", "D17_N_HALIC")
	# Brifingte konuşan kaptan kadrajda (Tolga öne bakarken kaptan arkada kalıyordu)
	if is_instance_valid(trevisano):
		player.face(trevisano.global_position + Vector3(0, 1.5, 0))
	await hud.say("SPK_TREVISANO", "D17_TR_01")
	if GameState.autotest:
		await hud.say("SPK_TOLGA", "D17_T_01")
		await hud.say("SPK_TREVISANO", "D17_TR_02")
		await hud.say("SPK_TOLGA", "D17_T_02")
		if is_instance_valid(coco):
			player.face(coco.global_position + Vector3(0, 1.5, 0))
		await hud.say("SPK_COCO", "D17_CO_01")
	player.face(boat.global_position + (-boat.global_transform.basis.z) * 20.0 + Vector3(0, 1.0, 0))
	player.frozen = false
	hud.set_objective(GameState.tr_pad("UI_OBJ17_ROW"))
	meter.enabled = true
	_idle_from = _t
	phase = "row"
	if GameState.autotest:
		hud.bark("SPK_TOLGA", "D17_HINT_ROW", 5.0)
	else:
		# Brifingin kalanı kürek çekerken söylenir (yarım dakika kıpırdamadan dinleniyordu); kayık bu sırada ağır gider
		hud.soz_akisi([["SPK_TOLGA", "D17_T_01"], ["SPK_TREVISANO", "D17_TR_02"], ["SPK_TOLGA", "D17_T_02"], ["SPK_COCO", "D17_CO_01"],
			["SPK_TOLGA", "D17_HINT_ROW"]], {"is": true})
	while phase == "row":
		await get_tree().process_frame
		if boat_d >= LIGHT_AT:
			break
	await _light()
	phase = "row2"
	hud.set_objective(GameState.tr_pad("UI_OBJ17_ROW"))
	meter.enabled = true
	_idle_from = _t
	while boat_d < _total - REST_BACK - 26.0:
		await get_tree().process_frame
	phase = "guns"
	hud.bark("SPK_TREVISANO", "D17_TR_GUNS", 3.0)
	_egil()
	var gt := 0.0
	while coco_d < _total - 0.5 or (gt < 4.6 and not Stage.fast()):      # Coco uzaktaysa da eğilip doğrulacak kadar
		await get_tree().process_frame
		if not get_tree().paused:
			gt += get_process_delta_time()
	await _coco_hit()
	await _rescue()
	await _dawn()
	await _end_chapter()


## Asansörle ilk sayfaya: kesme, Nihat panelde, kadran ilk sayfanın yılı, girdap "ZAMANIN DIŞI → 9 NİSAN 1453".
func _send_off(first: String) -> void:
	hud.set_objective("")
	var to := Siege.jump_label(first)
	if to == "":
		to = Siege.date_label(17)
	await bureau.ride_lift(player, hud, nihat, to, "D17_N_LIFT", tr("UI_JUMP_CAP_FIRST"), not _yuruduk)


## edirne_* otomatik test varyantları: ara bölüm, taraf ve gönderiş bitti; seçimleri yazar ve çıkar.
func _edirne_report() -> void:
	var f := GameState.flags
	print("AUTOTEST PASS chapter=17 variant=%s vlad=%s who=%s answer=%s caesar=%s future=%s side=%s" % [
		GameState.autotest_variant, f.get("edirne_vlad", "-"), f.get("edirne_who", "-"), f.get("edirne_answer", "-"),
		f.get("edirne_caesar", "-"), f.get("edirne_future", "-"), Siege.side()])
	get_tree().quit(0)


## Tolga Nihat'ı yüz yüze gördü mü: Yüzleşme (Bölüm 11) iz kaybedilmeden oynandıysa ya da Arşiv yolunda (10A)
## Nihat onu otağa götürdüyse.
func _met_nihat() -> bool:
	var o11 := String(GameState.chapter_outcomes.get(11, ""))
	if o11 != "" and o11 != "11.4":
		return true
	if String(GameState.chapter_outcomes.get(10, "")).begins_with("10A"):
		return true
	if String(GameState.chapter_outcomes.get(10, "")) == "10L.3":      # lağımda yüz yüze (Bölüm 10L.3)
		return true
	return GameState.flags.get("nihat_joined", false) or GameState.flags.get("tolga_arrested", false)


func _prologue() -> void:
	# Yaratıcı menüsünün ara bölüm kartı (bureau_jump: edirne): tanışma, sözleşme ve kamera geçilir, doğrudan kalibrasyon
	var jump := str(GameState.flags.get("bureau_jump", ""))
	GameState.flags.erase("bureau_jump")
	if jump == "":
		await _prologue_intro()
	else:
		GameState.flags["siege_contract"] = true
		await hud.fade_to(0.0, 0.8)
		_capture_mouse()
	# Ara bölüm (v0.99.6): kalibrasyon atlaması arızalanır, Tolga 1444 Edirne Sarayı'na düşer. Taraf seçiminden önce:
	# Büro'dan geçen her oyun görür.
	if _plays_edirne():
		await EdirneInterlude.new().run(self, hud, player, bureau, nihat, wiki_board)
	await _prologue_side()


## Ara bölüm oynanır mı: oyunda her zaman; otomatik testte varsayılan, osm ve edirne_* varyantlarında (Haliç'i sınayan
## varyantlar hız için atlar).
func _plays_edirne() -> bool:
	if not GameState.autotest:
		return true
	var v := GameState.autotest_variant
	return v in ["", "osm"] or v.begins_with("edirne")


var _kagit_yeri: Node3D = null      # sözleşmenin, sonra tespit makinesinin alınacağı yer (Nihat'ın önü)

## Önsözün başı: Nihat'la tanışma ya da selam, Geçici Tanık Sözleşmesi, tespit kamerası.
func _prologue_intro() -> void:
	await hud.card([[tr(GameState.line_variant("UI_CH17_PRO")), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	await hud.fade_to(0.0, 0.8)
	_capture_mouse()
	var lines: Array = []
	if _met_nihat():
		# "Huzurdan çıktınız" yalnız huzurdan gelene; 12B'de surlardan, tutuklanan ya da dal bölümünü kapatan için "yine"
		var from := str(GameState.flags.get("bureau_from", "audience"))
		lines.append(["SPK_NIHAT", {"audience": "D17_N_01", "walls": "D17_N_01_WALLS"}.get(from, "D17_N_01_NOAUD")])
	else:
		# Bu oyunda Tolga Nihat'la hiç karşılaşmadı (Yüzleşmede iz kaybedildi ya da o bölüm atlandı): önce tanışma
		lines.append(["SPK_NIHAT", "D17_N_INTRO_1"])
		lines.append(["SPK_TOLGA", "D17_T_INTRO"])
		lines.append(["SPK_NIHAT", "D17_N_INTRO_2"])
	if GameState.flags.get("tolga_arrested", false) or GameState.chapter_outcomes.get(11, "") == "11.1":
		lines.append(["SPK_NIHAT", "D17_N_ARREST"])
	# "Şu ekrana bakın": Nihat gösterir, oyuncu ekrana kendisi gider. "Sözleşme hazırladım": kâğıt Nihat'ın elinde, oyuncu alır
	lines.append_array([["SPK_NIHAT", "D17_N_02", _ekrani_goster],
		["SPK_TOLGA", "D17_T_PRO_1" if "chickpeas" in GameState.bag else "D17_T_PRO_1_NOLEB"],
		["SPK_NIHAT", "D17_N_03"],
		["SPK_NIHAT", "D17_N_04", func():
			nihat.hold_item(Handover.form_model(), false, false)
			hud.marker.hide_near = ObjectiveMarker.HIDE_NEAR
			hud.set_objective(tr("UI_OBJ17_SOZLESME"), nihat, 1.9)
			# Ekrana bakan oyuncunun başı bir kez kâğıdı uzatana döner (yirmi saniye tahtaya bakılıyordu)
			var yuz := nihat.global_position + Vector3(0, 1.4, 0)
			if not Stage.fast() and (-player.camera.global_basis.z).angle_to(yuz - player.camera.global_position) > 0.5:
				Stage.oyuncu_don(player, yuz, 0.9)
			if not GameState.autotest:      # hedef göründüğü an kâğıt alınabilir (yirmi saniye E çalışmıyordu)
				_kagit_yeri = Props.is_kutusu(bureau, "sozlesme", Vector3(0.9, 1.7, 0.9), Bureau.NIHAT_OFFICE_POS + Vector3(0, 0.95, 0))
				phase = "sozlesme"
				_on_focus(player.focus_id)],
		["SPK_TOLGA", "D17_T_WINDOW"], ["SPK_NIHAT", "D17_N_BACK"]])
	# Büro konuşması oyuncu serbestken dinlenir; seçimden önce yeniden donar ve Nihat'a döner
	player.frozen = false
	hud.say_chain(lines)
	if not GameState.autotest:
		while _kagit_yeri == null or phase == "sozlesme":
			await get_tree().process_frame
		phase = "intro"
		_kagit_yeri.queue_free()
		hud.set_prompt("")
		hud.set_objective("")
		# Kâğıt şimdi Tolga'nın elinde: Nihat sözünü bitirirken okur, sonra imzalar
		await Handover.take_from(self, player, nihat, Handover.form_model(), "form", 90.0)
	while hud.chain_busy():
		await get_tree().process_frame
	if not GameState.autotest:
		await _nihata_don()
	hud.set_objective("")
	player.frozen = true
	player.face(nihat.global_position + Vector3(0, 1.5, 0))
	var pick := await hud.choose(["UI_C17_SIGN", "UI_C17_READ", "UI_C17_POLICY"], 0.0, 0)
	match pick:
		1:
			await hud.say("SPK_TOLGA", "D17_T_READ")
			await hud.say("SPK_NIHAT", "D17_N_READ")
		2:
			await hud.say("SPK_TOLGA", "D17_T_POLICY")
			await hud.say("SPK_NIHAT", "D17_N_POLICY")
	# Sözleşme elden ele geçer, Tolga imzalar, Nihat damgalar (kâğıt hiç görünmüyordu, yalnız damga sesi vardı)
	if not GameState.autotest:
		player.hand_gesture("write")
		Audio.sfx("paper_tear", -16.0, 1.4)
		await get_tree().create_timer(0.8, false).timeout
		player.drop_prop()
		await Handover.pass_to(self, player, nihat, Handover.form_model(), true)      # imzalı kâğıt Nihat'a döner, o damgalar
	Audio.sfx("stamp", -4.0)
	GameState.flags["siege_contract"] = true
	player.frozen = false      # gerisi serbestken (seçimden sonra 43 sn donuk sürüyordu)
	await hud.soz_akisi([["SPK_NIHAT", "D17_N_05"], ["SPK_TOLGA", "D17_T_05"], ["SPK_NIHAT", "D17_N_06"]], {"konusan": nihat, "menzil": 9.0})
	if not GameState.autotest:
		Handover.release(nihat)
	# Kayıtlar Büro'nun tespit makinesiyle çekilir (telefon gerekmez): Nihat çekmeceden çıkarıp uzatır, ilk kare deneme
	await _give_camera()


## "Şu ekrana bakın": Nihat ekrana döner ve gösterir (parmağı Tolga'ya bakıyordu); hedef bu sözle gelir (yarım dakika önce
## çıkıyordu), oyuncu yaklaşıp ekrana bakınca silinir (sözleşmeye dek duruyordu). Ekran yanıp söner, Nihat kolunu uzatır, bakış
## bir kez oraya döner; işaret yakında da durur (ekran 3 m ötede, işaret 4 m'den yakında gizleniyordu: 19 sn ekran görünmüyordu)
func _ekrani_goster() -> void:
	nihat.look_target = wiki_board
	hud.marker.hide_near = 0.8
	hud.set_objective(tr("UI_OBJ17_EKRAN"), wiki_board, 0.0)
	if Stage.fast():
		nihat.emote("point")
		nihat.look_target = player
		return
	_ekran_yan()
	await get_tree().create_timer(0.4, false).timeout
	nihat.reach_to(wiki_board.global_position, 3.0)
	await get_tree().create_timer(0.5, false).timeout
	if not is_instance_valid(wiki_board) or phase != "intro":
		return
	if (-player.camera.global_basis.z).angle_to(wiki_board.global_position - player.camera.global_position) > 0.4:
		Stage.oyuncu_don(player, wiki_board.global_position, 0.8)
	var t := 0.0
	var bakti := 0.0
	while is_instance_valid(wiki_board) and phase == "intro" and bakti < 0.5:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if GameState.autotest:      # film botu da yaklaşıp bakar
			var yer := bureau.to_global(Vector3(-1.0, 0.05, 1.1))
			player.global_position = player.global_position.move_toward(Vector3(yer.x, player.global_position.y, yer.z), 1.4 * get_process_delta_time())
			if t > 0.9:
				player.face(wiki_board.global_position)
		if t > 3.4 and nihat.look_target == wiki_board:
			nihat.look_target = player
		var to := wiki_board.global_position - player.camera.global_position
		if to.length() < 2.5 and to.normalized().dot(-player.camera.global_basis.z) > 0.86:
			bakti += get_process_delta_time()
	if is_instance_valid(nihat):
		nihat.look_target = player
	if phase == "intro":
		hud.set_objective("")
		hud.marker.hide_near = ObjectiveMarker.HIDE_NEAR


## Ekran üç kez parlar, sonra hafif ışığı kalır
func _ekran_yan() -> void:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.75, 0.88, 1.0, 0.0)
	var q := QuadMesh.new()
	q.size = Vector2(1.6, 1.1)
	q.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position.z = 0.05
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	wiki_board.add_child(mi)
	var isik := OmniLight3D.new()
	isik.light_color = Color("cfe2ff")
	isik.light_energy = 0.0
	isik.omni_range = 4.0
	isik.position.z = 0.7
	wiki_board.add_child(isik)
	Audio.sfx_at("ui_confirm", wiki_board, -10.0, 0.7)
	var tw := mi.create_tween()
	for k in 3:
		tw.tween_property(m, "albedo_color:a", 0.5, 0.16)
		tw.parallel().tween_property(isik, "light_energy", 1.6, 0.16)
		tw.tween_property(m, "albedo_color:a", 0.0, 0.34)
		tw.parallel().tween_property(isik, "light_energy", 0.45, 0.34)
	tw.tween_callback(mi.queue_free)


## Konuşma sürerken koridora çıkan oyuncu imzaya kendisi döner (olduğu yerde donuyor, Nihat duvarların içinden ona geliyordu)
func _nihata_don() -> void:
	var yakin := func() -> bool:
		var p := bureau.to_local(player.global_position)
		return p.z > 0.15 and player.global_position.distance_to(nihat.global_position) < 4.6
	if not GameState.autotest and not yakin.call():
		hud.set_objective(tr("UI_OBJ17_DON"), nihat, 1.9)
		while not yakin.call():
			await get_tree().process_frame
	hud.set_objective("")


## Son sözler asansöre yürürken: Nihat önden gider, oyuncu yanında yürür (Edirne dönüşünden asansöre iki dakika kıpırdamadan
## dinliyordu). Nihat panelin başına varınca durup oyuncuyu bekler; binmek yine oyuncunun işi (Bureau.lift_board).
var _yuruduk := false

func _asansore_yuru(lines: Array) -> void:
	if GameState.autotest:      # gerçek hızda oynayan bot da yürümez (film burada sonsuza dek bekliyordu)
		for l: Array in lines:
			await hud.say(l[0], l[1])
		return
	_yuruduk = true
	player.frozen = false
	# Koridorun dibindeki 1815 kapısı: isteğe bağlı uğrak (izler asansörün önünden oraya gider)
	var ugrak: Node = load("res://scripts/uc_sekme_1815.gd").ugrak_kur(self, bureau, player, hud, nihat)
	hud.set_objective(tr("UI_OBJ17_ASANSOR"), nihat, 1.9)
	hud.say_chain(lines)
	var oyuncu := func() -> float: return bureau.to_local(player.global_position).z
	for p: Vector3 in [Vector3(0.35, 0, 1.7), Vector3(0.0, 0, 0.3), Vector3(-0.35, 0, -2.0), Vector3(-0.7, 0, -9.0), Vector3(-0.7, 0, -17.0),
			Vector3(-0.7, 0, -25.0), Vector3(-0.9, 0, -30.5), Bureau.NIHAT_PANEL_POS]:
		nihat.look_target = null
		var w := Walker.go(nihat, bureau.to_global(p), 1.75)
		await w.arrived
		# Oyuncu geride kaldıysa Nihat durur, döner, bekler
		if p.z > -30.0 and oyuncu.call() - p.z > 7.0:
			nihat.look_target = player
			while oyuncu.call() - p.z > 4.0:
				await get_tree().process_frame
	nihat.position = Bureau.NIHAT_PANEL_POS
	nihat.look_target = player
	ugrak.nobet()
	while hud.chain_busy() or oyuncu.call() > Bureau.LIFT_Z + 5.0 or ugrak.suruyor():
		await get_tree().process_frame
	hud.set_objective("")


## Önsözün sonu: taraf seçimi, fes, ilk durak, tanık kuralı.
func _prologue_side() -> void:
	# Edirne ara bölümünden sonra oyuncu panoya bakıyor: konuşan Nihat'a çevrilir (kadrajda görünsün)
	player.face(nihat.global_position + Vector3(0, 1.5, 0))
	# Taraf: kayıtların iki nüshası (öneri, bu oyundaki yola göre)
	var suggest := suggested_side()
	var soz: Array = [["SPK_NIHAT", "D17_N_SIDE"], ["SPK_NIHAT", "D17_N_SUGGEST_" + suggest]]
	# Heyette Bizans'a yardım edildiyse dosyada açık bir sapma var: hükmü 29 Mayıs şafağı verecek (Siege.resolve)
	if Siege.has_claim():
		# Üç işin hepsi yapılmadıysa "bir gedik, bir omuz, bir zincir" denmez; İmparator'un sorusu yalnız 12B'de
		var claim := "D17_N_CLAIM"
		if int(GameState.flags.get("direnc", 0)) < 3:
			claim += "_SOME"
		if GameState.flags.get("bureau_from", "walls") != "walls":
			claim += "_NOQ"
		soz.append_array([["SPK_NIHAT", claim], ["SPK_TOLGA", "D17_T_CLAIM"]])
	# Büro'da oyuncu serbestken dinler; seçim Nihat'ın yanında açılır
	await preload("res://scripts/ui/serbest_soz.gd").soyle(self, nihat, soz, 8.0)
	player.face(nihat.global_position + Vector3(0, 1.5, 0))
	var auto := 1 if GameState.autotest_variant == "osm" else 0
	var side := await hud.choose(["UI_C17_SIDE_B", "UI_C17_SIDE_O"], 0.0, auto)
	GameState.flags["siege_side"] = "O" if side == 1 else "B"
	await hud.say("SPK_TOLGA", _side_line())
	# Osmanlı tarafında fessiz Frenk göze batar: Büro kılığı fesli (kuşatma bölümleri fesli yamak diye seslenir)
	if Siege.side() == "O" and not GameState.flags.get("fez", true):
		await hud.say("SPK_NIHAT", "D17_N_FEZ_ISSUE")
		GameState.flags["fez"] = true
		hud.set_fez(true)
	# Telefonu 1. bölümde garajda kalan Tolga'ya Büro zimmet telefonu verir (kuşatmada deprem ölçeri, fener; 27'de iade)
	if not GameState.has_item("phone") and GameState.bag.size() < GameState.BAG_MAX:
		await hud.say("SPK_NIHAT", "D17_N_PHONE_ISSUE_GIVEN" if GameState.given_to("phone") != "" else "D17_N_PHONE_ISSUE")
		await Handover.take_from(self, player, nihat, Handover.item_model("phone"), "phone", 1.5)
		GameState.gain("phone", "bureau")
		GameState.flags["bureau_phone"] = true
	await preload("res://scripts/ui/serbest_soz.gd").soyle(self, nihat, [["SPK_NIHAT", "D17_N_07" if Siege.side() == "B" else "D17_N_07O"], ["SPK_TOLGA", "D17_T_07"],
		["SPK_NIHAT", "D17_N_08"]], 8.0)
	# İlk durak 28 Nisan değilse Nihat söyler (Osmanlı: Ağustos 1452 hisarı; Bizans: 7 Nisan talimi)
	var first := Siege.chapters()[0]
	var son: Array = []
	if first != 17:
		son.append(["SPK_NIHAT", "D17_N_FIRST_%d" % first])
	# Tanık kuralı: yerliler onu bir ay tanır, dosya kapanınca unutur (Osmanlı nüshası 1452'de, Perde II'den önce açılır)
	son.append_array([["SPK_NIHAT", "D17_N_RULE"], ["SPK_TOLGA", "D17_T_RULE"]])
	await _asansore_yuru(son)


## Taraf seçilince Tolga orada kimi tanıdığını söyler: yalnız Perde II'de gerçekten karşılaştıklarını.
func _side_line() -> String:
	if Siege.side() == "O":
		return "D17_T_SIDE_O" if GameState.has_met("guards") and GameState.has_met("urban") else "D17_T_SIDE_O_NEW"
	var niko := GameState.has_met("niko")
	var giust := GameState.has_met("giustiniani")
	if niko and giust:
		return "D17_T_SIDE_B"
	if niko:
		return "D17_T_SIDE_B_NIKO"
	return "D17_T_SIDE_B_GIUST" if giust else "D17_T_SIDE_B_NEW"


## Bu oyundaki yol hangi tarafa daha çok değdi? Surların içi, Heyet, Arşiv, Bizans'ı Kurtar → Bizans; ordugâh → Osmanlı.
static func suggested_side() -> String:
	var fl := GameState.flags
	var byz := 0
	if String(GameState.chapter_outcomes.get(6, "")).begins_with("6b"):
		byz += 2
	if String(GameState.chapter_outcomes.get(10, "")).begins_with("10H") or String(GameState.chapter_outcomes.get(10, "")).begins_with("10A"):
		byz += 2
	if int(fl.get("direnc", 0)) > 0:
		byz += 1
	if String(GameState.chapter_outcomes.get(4, "")).begins_with("4b"):
		byz += 1
	return "B" if byz >= 2 else "O"


## Galata'da ışık: kürekler durur, Tolga tespit eder (ya da kaçırır).
func _light() -> void:
	phase = "light"
	meter.enabled = false
	lantern.visible = true
	Audio.sfx("radio_beep", -10.0)
	# Kaptan kıçtan bağırır (Tolga kürekte, sırtı ona dönük olabilir): görüş dışından konuşma değil, haykırış
	hud.bark("SPK_TREVISANO", "D17_TR_LIGHT", 3.5)
	await get_tree().create_timer(1.6, false).timeout
	hud.bark("SPK_NIHAT", "D17_N_RADIO_LIGHT", 5.0)
	hud.set_objective(GameState.tr_pad("UI_OBJ17_LIGHT"), galata_light)
	cam = TespitCam.new(player, hud, lantern, "siege17")
	hud.add_child(cam)
	cam.max_dist = 520.0
	cam.cone_deg = 8.0
	cam.taken.connect(func(path: String): _photo = path)
	if not GameState.autotest:
		cam.sure = 22.0      # ışık bu kadar yanar: kalan süre hedefin yanında sayılır (habersizce sönüyordu)
	if not (GameState.autotest and GameState.autotest_variant == "nophoto"):
		cam.start()
	var t := 0.0
	while not cam.done and not cam.doldu and (t < 4.0 or not GameState.autotest):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	cam.stop()
	hud.set_objective("")
	if cam.done:
		await hud.say("SPK_TOLGA", "D17_T_SHOT")
		await hud.say("SPK_NIHAT", "D17_N_SHOT")
	else:
		await hud.say("SPK_NIHAT", "D17_N_MISSED")
	lantern.visible = false
	await hud.say("SPK_COCO", "D17_CO_GO")


var _egik := 0.0      # 0..1: kürek başında eğilmiş (göz alçalır)


## "Eğilin!": tayfa, kaptan ve Tolga bir an küpeştenin arkasına siner, yakına gülle düşer; sonra kürek sürer
func _egil() -> void:
	# İş kürektir, işaret Coco'da kalır ("Coco'ya yetiş" deniyordu: önden gidip vurulan kayığa yetişilemez)
	hud.set_objective(GameState.tr_pad("UI_OBJ17_ROW"), func() -> Vector3: return coco_boat.global_position + Vector3(0, 2.4, 0))
	if Stage.fast():
		return
	_yun_sekmesi()
	meter.enabled = false
	_gun_t = 2.9
	_top(batteries[1], boat.to_global(Vector3(6.0, 0.0, -7.5)))
	# Kürekçiler küreğin üstüne kapanır (_animate_oars): çömelme duruşunda elleri küreği bırakıp boşlukta kalıyordu
	if is_instance_valid(trevisano):
		trevisano.set_activity("crouch")
	var tw := create_tween()
	tw.tween_property(self, "_egik", 1.0, 0.25).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(1.1)
	tw.tween_property(self, "_egik", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	await get_tree().create_timer(1.5, false).timeout
	if is_instance_valid(trevisano):
		trevisano.set_activity("")
	if phase == "guns":
		meter.enabled = true
		_idle_from = _t


## Ses uzaktaki bir şeyden gelir (Audio.sfx_at 18 m'de susuyor)
func _uzak_ses(ad: String, n: Node3D, db: float, pitch := 1.0) -> void:
	Audio.sfx_at(ad, n, db, pitch, 14.0, 140.0)


func _coco_hit() -> void:
	phase = "hit"
	meter.enabled = false
	hud.set_objective("")          # "Kürek çek" hedefi vuruş sahnesinde ekranda kalıyordu (tuş artık bir şey yapmıyor)
	var hitp := coco_boat.global_position
	# Bakış Coco'nun kayığına döner; kıyıdaki toptan ateş görünür, gülle 0,7 sn sonra kayığa iner (kimin vurduğu görünmüyordu)
	_look_at_pt = hitp + Vector3(0, 1.0, 0)
	_look_track = true
	get_tree().create_timer(2.4, false).timeout.connect(func() -> void:
		if phase == "hit":
			_look_track = false)
	if not Stage.fast():
		_gun_t = 4.0
		_top(batteries[1], Vector3.INF)
		await get_tree().create_timer(0.7, false).timeout
	Vfx.explosion(self, hitp + Vector3(0, 0.6, 0), 1.2)
	_uzak_ses("explosion_big", coco_boat, 2.0)
	player.shake(0.6)
	var fire := OmniLight3D.new()
	fire.light_color = Color("ff8a3a")
	fire.light_energy = 5.0
	fire.omni_range = 18.0
	fire.position = Vector3(0, 2.0, 0)
	coco_boat.add_child(fire)
	var crackle := Audio.loop_at("yangin", coco_boat, -3.0)     # yanan fusta sessiz yanıyordu
	for i in 5:
		Flame.blaze(coco_boat, 0.3 + i * 0.05, 1.4, Vector3(randf_range(-0.6, 0.6), DECK_Y + 0.7, -2.0 + i))      # alev (eskiden turuncu koni)
	_savrul()
	hud.bark("SPK_TREVISANO", "D17_TR_HIT", 3.0)       # haykırış (beklemeyen replik)
	var tw := create_tween().set_parallel()
	tw.tween_property(coco_boat, "rotation:x", deg_to_rad(-24), 5.0)
	tw.tween_property(coco_boat, "rotation:z", deg_to_rad(18), 5.0)
	tw.tween_property(coco_boat, "global_position:y", -3.2, 7.0).set_ease(Tween.EASE_IN)
	tw.tween_property(fire, "light_energy", 0.0, 7.0)
	if crackle:
		tw.tween_property(crackle, "volume_db", -40.0, 6.5)
	# Batış: tahta gıcırdar, su köpürür (7 sn sessiz batıyordu)
	Audio.sfx_at("wood_creak", coco_boat, -2.0)
	for k in 3:
		get_tree().create_timer(1.6 + k * 1.9, false).timeout.connect(func():
			if is_instance_valid(coco_boat):
				Audio.sfx_at("dalis", coco_boat, -4.0 - k * 2.0 + 5.5)
				Audio.sfx_at("wood_creak", coco_boat, -6.0))
	# Kayık kalan yolu gider ve durur
	while boat_d < _total - REST_BACK:
		boat_d = move_toward(boat_d, _total - REST_BACK, 3.0 * get_process_delta_time())
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
	_kayiga_yuz()              # batan fustadan savrulanlar kayığa yüzer ("Suda insanlar var" denirken su boştu)
	await get_tree().create_timer(1.2, false).timeout
	await hud.say("SPK_TOLGA", "D17_T_HIT")


func _rescue() -> void:
	phase = "rescue"
	player.pinned = false
	player.show_remote(true)       # kürekten kalkınca sağ el açık (29O ile aynı): tayfaya uzanır, eşya tutar
	hud.set_objective("")          # kürek hedefi ve top sayacı kurtarmada ekranda kalıyordu
	hud.set_chase("", 0.0)
	player.fall_guard = false      # kurtarma: güverteden suya düşmek oyunun parçası (tayfa çeker)
	player.eye_height = Player.EYE
	player.global_position = boat.to_global(Vector3(-0.3, DECK_Y + 0.05, 1.6))
	if is_instance_valid(trevisano):
		player.face(trevisano.global_position + Vector3(0, 1.6, 0))     # emri veren kaptana dönük
	await hud.say("SPK_TREVISANO", "D17_TR_RESCUE")
	_tayfa_ise()
	_rescue_total = RESCUE_TIME
	# 10H: Niko'nun zincir nöbetçilerine leblebi verildiyse üç gecedir uyumayanlar zincirin yanından fenerli bir
	# kayıkla gelir, feneri suya tutar: suya düşenler görünür, kurtarmaya vakit kalır
	if GameState.flags.get("chain_watch", false):
		_chain_help = true
		_rescue_total += CHAIN_BONUS
		var skiff := _chain_skiff()
		player.face(skiff.global_position + Vector3(0, 1.4, 0))
		await hud.say("SPK_LOOKOUT", "D17_L_CHAIN")
		await hud.say("SPK_TOLGA", "D17_T_CHAIN")
	await _cattaneo_memory()
	hud.set_objective(tr("UI_OBJ17_RESCUE") % [_saved, swimmers.size()], _nearest_swimmer, 0.6)
	hud.bark("SPK_TOLGA", "D17_HINT_RESCUE", 4.0)
	_rescue_t = _rescue_total if not _lost else 0.0
	_rescue_live = true
	if GameState.autotest:
		_auto_rescue()
	while _rescue_t > 0.0 and _saved < swimmers.size() and not _lost:
		await get_tree().process_frame
	_rescue_live = false
	_tut_birak()
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	hud.set_objective("")
	player.frozen = true
	if not _lost and _saved < swimmers.size() and not Stage.fast():
		await _yaylim()          # süre bitti: toplar menzili buldu, "Geri!" bunun üstüne
	# Süresi biterken halatla çekilen Tolga'nın güverteye çıkması beklenir (güverteye konuyor, sonra yeniden suya çekiliyordu)
	var cek := 0.0
	while not _lost and _cekiliyor and cek < 5.0:
		await get_tree().process_frame
		if get_tree().paused:      # menüde süre işlemez
			continue
		cek += get_process_delta_time()
	player.frozen = true
	# Süre bittiğinde suda kalan Tolga kayığa çekilir (yoksa donmuş halde batmaya devam eder); ikinci düşüşte kayık gider
	if not _lost and (player.global_position.y < DECK_Y - 0.3 or not player.is_on_floor()):
		player.velocity = Vector3.ZERO
		player.global_position = boat.to_global(Vector3(0.0, DECK_Y + 0.1, 0.0))


## 20 Nisan (29): Cattaneo'nun karakası bütün girdiyse kaptan iki denizcisini bu gece Trevisano'ya vermiştir; pruvadan
## gelip küpeşteden halat sarkıtırlar. Gemi yaralı girdiyse tayfası hâlâ karakayı onarıyor: kadırgada el eksik.
func _cattaneo_memory() -> void:
	match Siege.outcome(29):
		"29.1":
			_rescue_total += SHIP_BONUS
			# Sancak ve iskele küpeştesinin dibinde, kürekçi sıralarının arasında (−1,6 ile 1,6): oyuncunun suya
			# düşenlere bakışının ve oturan kürekçilerin üstüne binmez
			for spec: Array in [[Vector3(0.95, 0.0, -0.5), Color("8a2a2a"), 1801], [Vector3(-0.95, 0.0, -0.2), Color("2a4a6a"), 1802]]:
				var g := Person.new({"coat": spec[1], "pants": Color("3a3028"), "hat": "berretta", "mustache": true, "n": spec[2]})
				g.set_meta("spk", "SPK_GENOESE")
				var g_to: Vector3 = (spec[0] as Vector3) + Vector3(0, DECK_Y, 0)
				# Bordadan tırmanıp güverteye atlarlar (oyuncunun yanında tek karede beliriyorlardı)
				g.position = g_to * Vector3(2.4, 1, 1) + Vector3(0, -0.9, 0)
				boat.add_child(g)
				g.look_target = player
				_genoese.append(g)
				if Stage.fast():
					g.position = g_to
				else:
					var gtw := g.create_tween()
					gtw.tween_property(g, "position", g_to + Vector3(0, 0.35, 0), 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
					gtw.tween_property(g, "position", g_to, 0.25).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			player.face(_genoese[0].global_position + Vector3(0, 1.5, 0))
			await hud.say("SPK_GENOESE", "D17_G_HELP")
			for g in _genoese:
				g.look_target = null
				g.face_toward(g.global_position + (g.global_position - boat.global_position) * Vector3(1, 0, 1))
				_kangal_ver(g)
		"29.2":
			_rescue_total -= SHIP_BONUS
			await hud.say("SPK_TREVISANO", "D17_TR_SHORT")


## G38: "Halat bizden": denizcinin iki elinde kendir kangalı (elleri boşken yük taşır gibi duruyordu)
func _kangal_ver(g: Person) -> void:
	var h := Node3D.new()
	h.name = "Kangal"
	h.position = Vector3(0, 1.02, 0.34)
	h.rotation = Vector3(-0.35, 0, 0)
	g.add_child(h)
	if EsyaModel.k38_el(h, "halat_kangali") == null:
		h.queue_free()
		return
	Stage.grip_hold(g, h, [Vector3(-0.186, 0.02, 0), Vector3(0.186, 0.02, 0)], -1.0, 0.0, {"eksen": Vector3.UP, "r": 0.028})


## Süre dolunca üç batarya birden: gülleler kayığın iki yanına, kimseye değmeden
func _yaylim() -> void:
	for i in batteries.size():
		_top(batteries[i], boat.to_global(Vector3([-7.5, 7.0, -5.5][i % 3], 0.0, [-3.0, 0.5, 4.0][i % 3])))
		await get_tree().create_timer(0.22, false).timeout
	await get_tree().create_timer(1.0, false).timeout


## Zincir nöbetçilerinin kayığı: kürekçi ve pruvada fener tutan nöbetçi; fenerin ışığı suya düşenlerin üstüne düşer.
## Kadırganın iskele tarafında, suya düşenlerin arasında durur (kimsenin üstüne binmez).
func _chain_skiff() -> Node3D:
	var k := Node3D.new()
	_zincir_kayigi = k
	add_child(k)
	k.add_child(LowPoly.hull([
		{"z": -2.1, "w": 0.05, "top": 0.9, "bottom": 0.45},
		{"z": -1.0, "w": 0.7, "top": 0.65, "bottom": -0.2},
		{"z": 0.6, "w": 0.75, "top": 0.65, "bottom": -0.22},
		{"z": 2.0, "w": 0.45, "top": 0.8, "bottom": 0.2},
	], Color("4a3a2a"), Color("2a4a6a"), 0.7))
	DON.kayik_ici_ks(k, [{"z": -2.1, "w": 0.05, "top": 0.9, "bottom": 0.45}, {"z": -1.0, "w": 0.7, "top": 0.65, "bottom": -0.2},
		{"z": 0.6, "w": 0.75, "top": 0.65, "bottom": -0.22}, {"z": 2.0, "w": 0.45, "top": 0.8, "bottom": 0.2}], 0.45, [[0.69, 0.77]], Color("8a6a4a"), 17)
	var rower := Person.new({"coat": Color("5a4a3a"), "pants": Color("3a3028"), "hat": "helm", "mustache": true, "n": 1790})
	rower.set_meta("no_talk", true)
	rower.position = Vector3(0, 0.45, 0.6)
	k.add_child(rower)
	rower.set_activity("row")
	rower.rig.row_phase = Rig.ROW_REST          # kayık suya düşenlerin yanında durur: kürek başında bekler
	var skiff_oars: Array = []
	for s: float in [-1.0, 1.0]:
		skiff_oars.append([OarGrip.make_oar(k, Vector3(s * 0.72, 0.85, 1.1), s, 0.62, 1.6, 0.03, Vector2(0.45, 0.16), 0.15), "auto"])
	OarGrip.attach(rower, skiff_oars)
	var watch := Person.new({"coat": Color("6a2a2a"), "pants": Color("3a3028"), "hat": "helm", "beard": true, "mustache": true, "n": 1791})
	watch.set_meta("spk", "SPK_LOOKOUT")
	watch.position = Vector3(0, 0.45, -1.2)
	watch.rotation.y = PI
	k.add_child(watch)
	watch.equip("lamp")
	watch.look_target = player
	var ll := OmniLight3D.new()
	ll.light_color = Color("ffc070")
	ll.light_energy = 3.0
	ll.omni_range = 11.0
	ll.position = Vector3(0, 2.4, -1.6)
	k.add_child(ll)
	k.global_position = boat.to_global(Vector3(-5.6, 0.0, -0.4))
	k.global_rotation = boat.global_rotation
	Vfx.wake(k, 0.0, {"stern": Vector3(0, 0, 2.0), "bow": Vector3(0, 0, -2.1), "width": 1.2, "far": 30.0})
	return k


const YUZEN_YER := [Vector3(-2.7, 0, -2.6), Vector3(2.7, 0, 1.2), Vector3(-2.6, 0, 3.9)]
const SAVRULAN := [1, 3, 5]      # Coco'nun sağ sırası (bize bakan yan): suya savrulan, sonra yüzüp gelen üç kürekçi


## Kadırganın duracağı yerdeki (yol sonu) yerel nokta
func _durak(p: Vector3) -> Vector3:
	var at: Array = _along(_total - REST_BACK)
	return Transform3D(Basis.looking_at(at[1], Vector3.UP), at[0]) * p


## Gülle fustaya indi: üç kürekçi suya savrulur (yüzenler bunlar olur), Coco öbür yana uçup kaybolur, kalanlar kayıkla batar
func _savrul(hemen := false) -> void:
	hemen = hemen or Stage.fast()
	for k in SAVRULAN.size():
		var r: Person = coco_rowers[SAVRULAN[k]]
		var a := r.global_position
		var dus := coco_boat.to_global(Vector3([2.6, 3.6, 2.3][k], 0.0, [-1.4, 1.3, 4.9][k]))
		dus.y = -1.25
		r.reparent(self, true)
		var sw := {"node": r, "body": null, "saved": false, "base": dus, "yol": [], "spot": YUZEN_YER[k], "ucus": not hemen}
		swimmers.append(sw)
		if hemen:
			r.global_position = dus
			r.rotation = Vector3(0, r.rotation.y, 0)
			r.set_activity("swim")
			continue
		_ucur(r, a, dus, 1.9 + 0.3 * k, 0.85 + 0.12 * k, func() -> void:
			sw["ucus"] = false
			r.set_activity("swim"))
	var c := coco
	if hemen:
		c.visible = false
	else:
		var son := coco_boat.to_global(Vector3(-3.6, 0.0, 5.2)) + Vector3(0, -2.4, 0)
		c.reparent(self, true)
		_ucur(c, c.global_position, son, 2.2, 1.0, func() -> void: c.visible = false)
	for k in coco_rowers.size():
		if k in SAVRULAN:
			continue
		var r2: Person = coco_rowers[k]
		if hemen:
			r2.visible = false
			continue
		r2.set_activity("crouch")
		get_tree().create_timer(4.6, false).timeout.connect(func() -> void:
			if is_instance_valid(r2):
				r2.visible = false)      # suyun altında kaldı


## Patlamanın savurduğu kişi: yay çizip suya düşer
func _ucur(r: Person, a: Vector3, b: Vector3, h: float, sure: float, bitti: Callable) -> void:
	r.set_activity("fall")
	r.set_meta("airborne", true)
	var y0 := r.rotation.y
	var tw := create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(r):
			r.global_position = a.lerp(b, t) + Vector3(0, h * 4.0 * t * (1.0 - t), 0)
			r.rotation = Vector3(0, y0 + t * 1.8, 0), 0.0, 1.0, sure)
	tw.tween_callback(func() -> void:
		if not is_instance_valid(r):
			return
		r.remove_meta("airborne")
		var wp := Vector3(b.x, 0.0, b.z)
		Vfx.water_ring(self, wp, 0.0, 0.5, 2.6, 1.5, 0.55)
		Vfx.water_drops(self, wp, 0.0, 12)
		_uzak_ses("splash", r, -2.0)
		bitti.call())


## Kadırga durdu: sudakiler yanına yüzer. Sağdaki pruvanın önünden dolaşır (düz çizgide teknenin içinden geçiyordu)
func _kayiga_yuz(hemen := false) -> void:
	hemen = hemen or Stage.fast()
	for i in swimmers.size():
		var sw: Dictionary = swimmers[i]
		var son := _durak(YUZEN_YER[i]) + Vector3(0, -1.25, 0)
		if hemen:
			sw["base"] = son
			(sw["node"] as Person).global_position = son
			_uzanilir(i)
			continue
		sw["yol"] = [_durak(Vector3(3.0, 0, -8.6)) + Vector3(0, -1.25, 0), son] if i == 1 else [son]


func _spawn_swimmers() -> void:
	_savrul(true)
	_kayiga_yuz(true)


# ---------------------------------------------------------------- kurtarmada tayfa

const YARDIM_YER := [Vector3(-0.72, 0, -1.8), Vector3(0.72, 0, 0.3), Vector3(-0.72, 0, 4.8)]
var _yardim: Array[Person] = []      # küpeşteden el uzatan üç kürekçi: [sol ön, sağ, sol arka] (yüzenlerin sırasıyla)


## "Kürekleri bırakın!": kürekler bordaya yatırılır, üç kürekçi küpeşteye koşup el uzatır, ötekiler oturduğu yerden suya bakar
## (yedi adam kürek başında dinlenip seyrediyordu)
func _tayfa_ise() -> void:
	_kurek_topla()
	_yardim = [rowers[2], rowers[4], rowers[5]]
	for i in rowers.size():
		var r := rowers[i]
		if r in _yardim:
			continue
		r.set_activity("sit")
		if not swimmers.is_empty():
			r.look_target = swimmers[i % swimmers.size()]["node"]
	for k in _yardim.size():
		_yerine_gec(_yardim[k], YARDIM_YER[k], "lean_down")
	if is_instance_valid(trevisano) and not Stage.fast():
		get_tree().create_timer(0.8, false).timeout.connect(func() -> void:
			if phase == "rescue":
				trevisano.emote("point"))


## Kayıkta (yerel) bir yere yürür, dışa döner, işini tutar
func _yerine_gec(p: Person, yer: Vector3, is_: String, ice := false) -> void:
	var hedef := yer if ice else Vector3(yer.x, DECK_Y, yer.z)      # ice: kürek başındaki sırasına, öne dönük
	var yon := 0.0 if ice else signf(yer.x) * PI * 0.5
	p.set_activity("")
	p.look_target = null
	if Stage.fast():
		p.position = hedef
		p.rotation.y = yon
		p.set_activity(is_)
		return
	var tw := p.create_tween()
	tw.tween_property(p, "position", hedef, maxf(0.4, p.position.distance_to(hedef) / 2.4))
	tw.tween_property(p, "rotation:y", yon, 0.25)
	tw.tween_callback(p.set_activity.bind(is_))


## Kürekler içeri: bordaya koşut, küpeştenin üstünde yatar
func _kurek_topla() -> void:
	if is_instance_valid(_my_grip):
		_my_grip.queue_free()
	_my_grip = null
	var sira := 0
	for o: Node3D in oars + [my_oar]:
		if not is_instance_valid(o) or o.get_parent() != boat:
			continue
		var side: float = o.get_meta("side", 1.0)
		var kica := 1.0 if o.position.z < 0.0 else -1.0      # öndekilerin palası kıça, arkadakilerinki pruvaya (daralan bordadan taşmaz)
		var son := Transform3D(Basis(Vector3.UP, -side * kica * PI * 0.5), Vector3(side * (1.02 - 0.05 * (sira % 3)), DECK_Y + 0.6 + 0.045 * (sira % 3), o.position.z))
		sira += 1
		if Stage.fast():
			o.transform = son
			continue
		var ilk := o.transform.orthonormalized()
		var tw := o.create_tween()
		tw.tween_interval(0.08 * sira)
		tw.tween_method(func(t: float) -> void: o.transform = ilk.interpolate_with(son, t), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_SINE)


# ---------------------------------------------------------------- halat

var _ip: MeshInstance3D
var _ip_a := Callable()      # halatın elde duran ucu
var _ip_b := Callable()      # atılan ucu
var _ip_t := 0.0             # atılış (0..1)


func _ip_at(a: Callable, b: Callable, sure := 0.45) -> void:
	_ip_birak()
	_ip_a = a
	_ip_b = b
	_ip_t = 0.0
	_ip = Stage.rope(self, a.call(), (a.call() as Vector3) + Vector3(0, 0.05, 0.1), 0.02, 0.022)
	create_tween().tween_property(self, "_ip_t", 1.0, sure)
	Audio.sfx("ip_sur", 1.0, 1.07)


func _ip_birak() -> void:
	if is_instance_valid(_ip):
		_ip.queue_free()
	_ip = null


func _ip_tazele() -> void:
	if not is_instance_valid(_ip):
		return
	var a: Vector3 = _ip_a.call()
	var b: Vector3 = _ip_b.call()
	var uc := a.lerp(b, _ip_t) + Vector3(0, 1.6 * _ip_t * (1.0 - _ip_t), 0)
	Stage.rope_to(_ip, Stage.sag_points(a, uc, 0.25 * (1.0 - _tut_t) if _tutulan >= 0 else 0.12, 8))


## Düşen Tolga'ya halat: iki kürekçi küpeşteye gelir, atar, kendilerine çeker
func _tolgaya_halat(side: float) -> void:
	var iki: Array[Person] = [rowers[3], rowers[4]] if side > 0.0 else [rowers[2], rowers[5]]
	for k in 2:
		if not iki[k] in _yardim and not iki[k].has_meta("sira_yeri"):
			iki[k].set_meta("sira_yeri", iki[k].position)
		_yerine_gec(iki[k], Vector3(side * 0.7, 0, 0.45 + k * 0.75), "stretch_pull")
	await get_tree().create_timer(1.15, false).timeout
	if _lost or not _cekiliyor:
		return
	_ip_at(func() -> Vector3: return boat.to_global(Vector3(side * 1.12, DECK_Y + 1.12, 0.45)),
		func() -> Vector3: return player.camera.global_transform * Vector3(0.05, -0.36, -0.55))


## Halata yardıma kalkan kürekçi (küpeşte nöbetçisi olmayan) sırasına döner, oturup suya bakar (olmayan halatı çekerek kalıyordu)
func _siraya_don(hemen := false) -> void:
	for r in rowers:
		if r in _yardim or not r.has_meta("sira_yeri"):
			continue
		var yer: Vector3 = r.get_meta("sira_yeri")
		r.remove_meta("sira_yeri")
		if hemen:
			r.position = yer
			r.rotation.y = 0.0
			r.set_activity("sit")
			continue
		_yerine_gec(r, yer, "sit", true)
		if not swimmers.is_empty():
			r.look_target = swimmers[1]["node"]


# ---------------------------------------------------------------- çekiş

var _tutulan := -1           # elinden (ya da halattan) tutulan denizci
var _tut_t := 0.0
var _tut_ilk := Vector3.ZERO
var _tut_ses := 0.0
var _dalga_atildi := false


func _tut(i: int) -> void:
	var sw: Dictionary = swimmers[i]
	if _tutulan >= 0 or sw["saved"] or sw["body"] == null or phase != "rescue" or sw.get("altta", false):
		return
	var s: Person = sw["node"]
	if sw.get("uzak", false):
		# Akıntı onu uzaklaştırdı: elle yetişilmez, halat atılır
		player.hold_both(Vector3(-0.1, -0.3, -0.42), Vector3(0.12, -0.26, -0.58))
		_ip_at(func() -> Vector3: return player.camera.global_transform * Vector3(0.12, -0.27, -0.62),
			func() -> Vector3: return s.global_position + Vector3(0, 1.3, 0), 0.5)
	else:
		player.reach_grab(s.global_position + Vector3(0, 1.0, 0))
	_tutulan = i
	_tut_t = 0.0
	_tut_ses = 0.0
	_tut_ilk = sw["base"]
	sw["yol"] = []
	hud.set_prompt("")


func _tut_birak() -> void:
	if _tutulan < 0:
		return
	var sw: Dictionary = swimmers[_tutulan]
	if not sw["saved"]:
		sw["base"] = _tut_ilk
	_tutulan = -1
	_tut_t = 0.0
	hud.set_red_progress(0.0)
	player.release_grab()
	player.release_both()
	if not _cekiliyor:
		_ip_birak()


## E basılı tutuldukça denizci yükselir ya da halatla yaklaşır; bırakınca geri kayar
func _cekis(delta: float) -> void:
	if _tutulan < 0:
		return
	var i := _tutulan
	var sw: Dictionary = swimmers[i]
	var yer: Vector3 = boat.to_global(YUZEN_YER[i])
	if sw["saved"] or player.frozen or Vector2(player.global_position.x - yer.x, player.global_position.z - yer.z).length() > 3.6:
		_tut_birak()
		return
	var uzak: bool = sw.get("uzak", false)
	var asil := Input.is_action_pressed("interact") and (not uzak or _ip_t >= 1.0)
	_tut_t = clampf(_tut_t + (delta / (2.4 if uzak else ([1.5, 1.5, 1.9][i] as float)) if asil else -delta * 0.6), 0.0, 1.0)
	var varis := _durak(YUZEN_YER[i]) + Vector3(0, -1.25, 0)
	sw["base"] = _tut_ilk.lerp(varis, _tut_t) if uzak else _tut_ilk + Vector3(0, 0.55 * _tut_t, 0)
	hud.set_red_progress(maxf(_tut_t, 0.02), tr("UI_CH17_CEK"))
	if asil:
		_tut_ses -= delta
		var k := absf(sin(_tut_t * 9.0))
		if uzak:
			player.hold_both(Vector3(-0.1, -0.3, -0.42 + 0.12 * k), Vector3(0.12, -0.26, -0.58 + 0.16 * k))
		if _tut_ses <= 0.0:
			_tut_ses = 0.6
			Audio.sfx("ip_ger", 0.5, 0.91)
			Audio.sfx("gicir_ince", -5.5, 1.07)
	# Üçüncüsü çekilirken yakına gülle düşer: dalga kayığı sallar
	if i == 2 and _tut_t > 0.35 and not _dalga_atildi:
		_dalga_atildi = true
		_top(batteries[0], boat.to_global(Vector3(-8.0, 0.0, 7.0)))
	if _tut_t >= 1.0:
		_tut_birak()
		_pull(i)
	elif _tut_t <= 0.0 and not Input.is_action_pressed("interact"):
		_tut_birak()
		_on_focus(player.focus_id)


## Yüzen denizci kayığın yanına vardı: uzanıp çekilebilir
func _uzanilir(i: int) -> void:
	var sp: Vector3 = swimmers[i]["spot"]
	swimmers[i]["body"] = Props.is_kutusu(boat, "swim_%d" % i, Vector3(1.9, 2.8, 1.8), sp + Vector3(-signf(sp.x) * 0.4, 1.3, 0))


func _pull(i: int) -> void:
	var sw: Dictionary = swimmers[i]
	if sw["saved"] or phase != "rescue" or sw["body"] == null:
		return
	sw["saved"] = true
	(sw["body"] as Node).queue_free()
	_saved += 1
	var s: Person = sw["node"]
	# Sol el denizciyi kolundan yakalar ("Tuttum!": el kapalıydı, jest oynamıyordu)
	player.face(s.global_position + Vector3(0, 0.9, 0))      # küpeşteden aşağı, tutulan denizciye bakar
	player.reach_grab(s.global_position + Vector3(0, 1.0, 0))
	get_tree().create_timer(0.05 if GameState.autotest and not GameState.pace else 0.9, false).timeout.connect(player.release_grab)
	s.set_activity("")
	# El ele (yayma P2): denizcinin eli Tolga'nın görünen bileğinde, çekilirken bırakmaz; sudan çıkarken su köpürür,
	# giysisinden kayığa su damlar
	if player.hand:
		Stage.grip_hold(s, player.hand, [Vector3(0, 0.035, 0.07)], 0.8, 0.0, {"eksen": Vector3.BACK, "r": 0.032})
	var wp := Vector3(s.global_position.x, 0.0, s.global_position.z)
	Vfx.water_ring(self, wp, 0.0, 0.4, 2.0, 1.5, 0.5)
	Vfx.water_drops(self, wp, 0.0, 10)
	get_tree().create_timer(0.9, false).timeout.connect(func():
		if is_instance_valid(s):
			Vfx.drip(s, 6.0))
	Audio.sfx("dok", 1.5)
	Audio.sfx("bez", 0.5, 0.93)                 # ıslak giysiden tutup çeker
	Audio.sfx("wood_creak", -12.0, 1.3)           # küpeşte yük alır
	get_tree().create_timer(0.85, false).timeout.connect(func(): Audio.sfx("dus_govde", -15.5, 0.96))   # kayığa düşer
	# Küpeştedeki kürekçi de kolundan tutup çeker
	if i < _yardim.size():
		Stage.grip_hold(_yardim[i], s, [Vector3(0.16, 1.2, 0.05), Vector3(-0.16, 1.2, 0.05)], 0.9, 0.3)
	# Kurtarılanlar pruvaya doğru sıralanır (üçüncüsü Tolga'nın yarım metre önüne oturup kamerayı kapatıyordu).
	# Yol kayığın kendi ekseninde (kayığa bağlanır: _dawn kayığı yola taşıyınca kurtarılanlar da gelir; çekilirken kayık
	# sallanır): önce bordanın dışında küpeşte üstüne kalkar, sonra küpeştenin üstünden aşar, en son sırasına iner.
	# Eskiden suyla oturağın orta noktasından geçen tek yay, ayakları güverte altında, küpeştenin hizasında kalıyordu:
	# denizcinin bacakları küpeştenin içinden geçiyordu (tam143 17 two: VISAUDIT insolid, küpeşte 0,12 × 0,55).
	s.reparent(boat, true)
	var yan := signf(s.position.x) if absf(s.position.x) > 0.05 else 1.0
	var ust := DECK_Y + 0.62                     # ayak küpeştenin tepesinin (DECK_Y + 0,555) üstünde
	var seat := Vector3(0.0, DECK_Y, -4.6 + _saved * 0.95)
	# Çekilirken ayağı hiçbir yere basmaz (Tolga'nın elinden tutup küpeşteden aşırılır): "airborne", Hud'ın havada duran
	# denetimi onu küpeşte üstünde duran saymasın (CI 0.99.140, 12b → 17: VISAUDIT float, küpeştenin 0,27 m üstünde)
	s.set_meta("airborne", true)
	var tw := create_tween()
	tw.tween_property(s, "position", Vector3(yan * 1.85, ust, s.position.z), 0.45).set_ease(Tween.EASE_OUT)
	tw.tween_property(s, "position", Vector3(yan * 0.8, ust, s.position.z), 0.3)
	tw.tween_property(s, "position", seat, 0.35).set_ease(Tween.EASE_IN)
	tw.tween_callback(func():
		s.remove_meta("airborne")
		s.set_activity("sit")
		s.emote("nod"))
	hud.set_objective(tr("UI_OBJ17_RESCUE") % [_saved, swimmers.size()], _nearest_swimmer, 0.6)
	hud.bark("SPK_TOLGA", "D17_T_PULL_%d" % _saved, 2.5)
	_on_focus(player.focus_id)


func _auto_rescue() -> void:
	await get_tree().create_timer(0.5, false).timeout
	match GameState.autotest_variant:
		"two":
			_pull(0)
			_pull(1)
			_rescue_t = 0.01
		"fall":
			player.global_position = boat.to_global(Vector3(3.5, 1.0, 0.0))
			await get_tree().create_timer(2.0, false).timeout
			_pull(0)
			_pull(1)
			_pull(2)
		"lost":
			# İki kez küpeşteden düşer: ilkinde tayfa çeker, ikincisinde halat yetişmez
			for k in 2:
				while player.frozen:
					await get_tree().process_frame
				player.global_position = boat.to_global(Vector3(3.5, 1.0, 0.0))
				await get_tree().create_timer(2.0, false).timeout
		_:
			if not Stage.fast():
				await _auto_cek()
				return
			for i in swimmers.size():
				_pull(i)


## Gerçek hızda (--pace) oyuncu gibi: küpeşteye geçer, denizciye bakar, E'yi basılı tutar
func _auto_cek() -> void:
	for i: int in [0, 2, 1]:
		var sw: Dictionary = swimmers[i]
		var ky := Vector3(-0.7, DECK_Y + 0.05, [-3.0, 1.8, 3.2][i])
		ky.x = 0.7 * signf(YUZEN_YER[i].x)
		player.global_position = boat.to_global(ky)
		while phase == "rescue" and not sw["saved"] and _rescue_t > 0.0:
			player.face((sw["node"] as Node3D).global_position + Vector3(0, 1.2, 0))
			if _tutulan < 0:
				_tut(i)
			if _tutulan == i:
				Input.action_press("interact")
			await get_tree().process_frame
		Input.action_release("interact")
		await get_tree().create_timer(1.2, false).timeout


func _dawn() -> void:
	if _lost:
		await _captive_dawn()
		return
	phase = "dawn"
	player.fall_guard = true
	player.frozen = true
	await hud.say("SPK_TREVISANO", "D17_TR_BACK")
	await hud.fade_to(1.0, 1.0)
	await hud.card([[tr("UI_CH17_DAWN"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	# Rıhtım, şafak: kayık surun dibinde; gök ağarır (kart "şafak" derken gece kalıyordu)
	Night.dawn(walls)
	DON.isik_gucu(0.3)      # gün ağarınca duvar fenerlerinin ışığı solar
	boat_d = 0.0
	_safak = true
	_rihtima_yanas()
	player.global_position = Vector3(1.5, SeaWalls.QUAY_Y + 0.05, -1.4)     # rıhtımın üstü (x -5..20); -8 rıhtımın dışında, suya düşülüyordu
	player.face(boat.global_position + Vector3(0, 1.2, 0))
	for sw in swimmers:
		(sw["node"] as Node3D).visible = sw["saved"]
	# Trevisano karanlıkta kayıktan rıhtıma çıkmış, Tolga'nın yanında: teşekkür ve Coco haberi kıç güvertesinden
	# (6-7 m öteden, kürekçilerin üstünden) söyleniyordu (sahneleme raporu SAYDIST)
	if is_instance_valid(trevisano):
		trevisano.reparent(self)
		trevisano.global_position = Vector3(player.global_position.x + 1.7, SeaWalls.QUAY_Y, -0.9)
		trevisano.face_toward(player.global_position)
		trevisano.look_target = player
		player.face(trevisano.global_position + Vector3(0, 1.5, 0))
	_kurtulanlar_rihtimda()
	await hud.fade_to(0.0, 1.0)
	var son: Array = []
	if _saved > 0:
		son.append(["SPK_TREVISANO", "D17_TR_THANKS"])
	# Kalan kayıt sayısı tarafa ve yola göre değişir (END_ANY). Rıhtımda, şafakta oyuncu serbest
	son.append_array([["SPK_TREVISANO", "D17_TR_COCO"], ["SPK_TOLGA", "D17_T_END"], ["SPK_NIHAT", "D17_N_END_ANY"]])
	if is_instance_valid(trevisano):
		player.pinned = false
		player.eye_height = Player.EYE
		await preload("res://scripts/ui/serbest_soz.gd").soyle(self, trevisano, son, 9.0)
	else:
		await hud.soz_akisi(son)
	_outcome = "17.1" if _saved >= 3 else "17.2"
	GameState.flags["siege_saved"] = _saved
	Siege.record(17, _photo, "SIEGE_NOTE_17_%s" % _outcome.split(".")[1])


## Şafak: kadırga rıhtıma borda bordaya yanaşmış, iki halatla bağlı, rıhtıma kalas atılmış (19 m açıkta, oyuncunun arkasında kalıyordu)
func _rihtima_yanas() -> void:
	for k in walls.get_children():      # yanaşma yerindeki küçük kayık
		if k is Node3D and String(k.name).begins_with("Kayik") and absf((k as Node3D).position.x - 7.0) < 0.6:
			(k as Node3D).visible = false
	if is_instance_valid(coco_boat):
		coco_boat.visible = false
	if is_instance_valid(_zincir_kayigi):
		_zincir_kayigi.visible = false
	boat.global_position = Vector3(4.0, 0.0, 2.1)
	boat.rotation = Vector3(0, -PI * 0.5, 0)      # pruva +x; iskele (−x) bordası rıhtımda
	if _my_grip != null:
		_kurek_topla()
	var iki: Array = [[Vector3(1.0, SeaWalls.QUAY_Y + 0.5, -0.35), Vector3(-0.95, 1.5, 4.9)], [Vector3(11.0, SeaWalls.QUAY_Y + 0.5, -0.35), Vector3(-0.8, 1.6, -5.2)]]
	for h: Array in iki:
		Stage.rope(self, h[0], boat.to_global(h[1]), 0.18, 0.03)
	preload("res://scripts/level/mutfak.gd").kalaslar(self, [[Vector3(0.44, 0.06, 1.9), Vector3(8.3, 1.13, -0.12), Color("8a6440"), Vector3(-25.0, 0, 0)]])
	for r in _yardim:
		r.set_activity("")
		r.look_target = player
	_siraya_don(true)


## Kurtardığı denizciler rıhtımda, Trevisano'nun arkasında ıslak oturur; ilki başıyla selam verir
func _kurtulanlar_rihtimda() -> void:
	var n := 0
	for sw in swimmers:
		if not sw["saved"]:
			continue
		var s: Person = sw["node"]
		s.reparent(self, true)
		s.rotation = Vector3.ZERO
		s.global_position = Vector3(4.55 + n * 0.95, SeaWalls.QUAY_Y, -1.25 + 0.4 * (n % 2))
		s.set_activity("sit_ground")
		s.face_toward(player.global_position)
		s.look_target = player
		Vfx.drip(s, 14.0)
		if n == 0:
			get_tree().create_timer(2.4, false).timeout.connect(func() -> void:
				if is_instance_valid(s):
					s.emote("nod"))
		n += 1


## Kaza rotası (Dallanma v3 §3): ikinci kez suya düşen Tolga'ya tayfa yetişemez, kadırga toplardan kaçar. Karanlıkta
## Osmanlı kayıkçılarının ağı: şafak Haliç'in kuzey kıyısında. Sıradaki sayfa Fıçı Köprü (18), Osmanlı tarafında, esir
## işçi olarak; Büro sonra geri alır (Siege.next_path).
func _captive_dawn() -> void:
	phase = "dawn"
	player.fall_guard = true
	player.frozen = true
	await hud.fade_to(1.0, 1.2)
	Audio.sfx("kurek", -2.5, 0.90)
	await hud.card([[tr("UI_CH17_CAPTIVE"), 26, Color("f2e6c9")]], 2.4)
	hud.clear_card()
	# Kararmış ekranda konuşulmaz (eskiden beş replik siyahta, kayıkçının yüzü yoktu): şafak, kayıkçının kayığı; Tolga
	# kıçta ıslak oturur, kayıkçı küreklerde ona bakar, ağ pruvada; arkada kıyıda demirli Osmanlı donanması ve bataryalar.
	var boatman := _net_boat(CAPTIVE_AT, Vector3(-103.0, 0.0, 172.0))
	Night.dawn(walls)
	DON.isik_gucu(0.3)
	# "Geri çekilin!": Venedik gemileri gitti, batık fusta ve suda kalanlar da yok (kadırga Tolga'nın 16 m arkasında duruyordu)
	for n: Node3D in [boat, coco_boat, _zincir_kayigi] + ships + swimmers.map(func(sw: Dictionary) -> Node3D: return sw["node"]):
		if is_instance_valid(n):
			n.visible = false
	player.face(boatman.global_position + Vector3(0, 1.0, 0))
	await hud.fade_to(0.0, 1.0)
	player.frozen = GameState.autotest      # kıçta oturur ama başını çevirip kıyıya, donanmaya, ağa bakar
	await hud.soz_akisi([["SPK_ROWER", "D17_K_NET"], ["SPK_TOLGA", "D17_T_NET"], ["SPK_ROWER", "D17_K_BRIDGE"],
		["SPK_NIHAT", "D17_N_CAPTIVE"], ["SPK_TOLGA", "D17_T_CAPTIVE"]])
	player.frozen = true
	_outcome = "17.3"
	GameState.flags["siege_saved"] = _saved
	Siege.record(17, _photo, "SIEGE_NOTE_17_3")


## Osmanlı kayıkçısının kayığı (pruva `to` yönünde): kayıkçı ortada küreklerde, kıça bakar; Tolga kıçta oturur (pinned).
## Pruvada ağ yığını, mantarları; ağın bir ucu küpeşteden suya sarkar. Kayıkçıyı döndürür.
func _net_boat(at: Vector3, to: Vector3) -> Person:
	var g := Node3D.new()
	add_child(g)
	g.global_position = at
	g.look_at(Vector3(to.x, at.y, to.z), Vector3.UP)
	var deck := 0.5
	g.add_child(LowPoly.hull([
		{"z": -2.9, "w": 0.05, "top": 1.0, "bottom": 0.45},
		{"z": -1.4, "w": 0.75, "top": 0.8, "bottom": -0.2},
		{"z": 0.6, "w": 0.82, "top": 0.75, "bottom": -0.22},
		{"z": 2.4, "w": 0.5, "top": 0.95, "bottom": 0.2},
	], Color("4a3624"), Color("2f5f7a"), 0.7))
	# Dip tahtaları, kayıkçının ve kıçta Tolga'nın oturağı
	DON.kayik_ici_ks(g, [{"z": -2.9, "w": 0.05, "top": 1.0, "bottom": 0.45}, {"z": -1.4, "w": 0.75, "top": 0.8, "bottom": -0.2},
		{"z": 0.6, "w": 0.82, "top": 0.75, "bottom": -0.22}, {"z": 2.4, "w": 0.5, "top": 0.95, "bottom": 0.2}], deck, [[-0.36, deck + 0.32], [1.75, deck + 0.335]], Color("8a6a4a"), 18)
	var k := Person.new({"coat": Color("6a5040"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": true,
		"hair": Color("4a3a2a"), "skin": Color("c89070")})
	k.set_meta("spk", "SPK_ROWER")
	k.position = Vector3(0, deck, -0.45)
	g.add_child(k)
	k.set_activity("row")
	k.rig.row_phase = Rig.ROW_REST              # konuşurken kürekleri elinde, kayık durgun
	k.look_target = player
	var net_oars: Array = []
	for s: float in [-1.0, 1.0]:
		net_oars.append([OarGrip.make_oar(g, Vector3(s * 0.7, deck + 0.42, 0.05), s, 0.62, 1.7, 0.03, Vector2(0.45, 0.16), 0.12), "auto"])
	OarGrip.attach(k, net_oars)
	# Ağ: pruvada yığın (koyu ip örgüsü, mantar şamandıralar), bir ucu küpeşteden suya iner (Tolga'yı bu ağ çıkardı)
	DON.ag_yigini(g, Vector3(0, deck, -1.7), Vector3(0.95, 0.34, 1.0), 4, [Vector3(0.78, 0.86, -1.4), Vector3(1.0, -0.12, -1.35)])
	# Tolga kıçta: oturur, ıslak; bakışı serbest
	player.pinned = true
	player.eye_height = 1.15
	player.global_position = g.to_global(Vector3(0, deck + 0.02, 1.75))
	return k


# ================================================================ kare kare

func _process(delta: float) -> void:
	_t += delta
	_track_look(delta)
	if boat == null:
		return
	match phase:
		"row", "row2", "guns":
			# Kayığı gerçekten oyuncunun kürek ritmi yürütür: basmayı bırakınca tayfa da durur, kayık süzülüp yavaşlar
			var rowing := meter.enabled and _t - _last_press < RowMeter.PERIOD * 1.3
			var target := (0.9 + 5.2 * meter.speed_factor()) if rowing else 0.25
			if phase == "row" and hud.chain_busy():
				target = minf(target, 1.6)      # brifing bitmeden ışığın yandığı yere varılmaz
			# Küreği 4 sn bırakana, en çok 12 sn'de bir (ışıktan sonra kürek açılır açılmaz ve tek vuruş kaçırana da söyleniyordu)
			if meter.enabled and _t - maxf(_last_press, _idle_from) > 4.0 and _t - _idle_warn_t > 12.0 and not hud.is_talking():
				_idle_warn_t = _t
				hud.bark("SPK_TREVISANO", "D17_TR_IDLE", 3.0)
			_speed = move_toward(_speed, target, delta * 1.5)
			boat_d = minf(boat_d + _speed * delta, _total - REST_BACK)
			# Coco önden gider; toplar açılınca aceleyle öne atılır (Barbaro: ötekileri beklemedi)
			if phase == "guns":
				_coco_v = 5.5 if coco_d < _total - 0.1 else 0.0
				coco_d = minf(coco_d + 5.5 * delta, _total)
			else:
				_coco_git(delta)
			if (Input.is_action_just_pressed("jump") and not player.frozen) or (GameState.autotest and meter.enabled):
				if not GameState.autotest:
					meter.press()
				_last_press = _t
		"light":
			_speed = move_toward(_speed, 0.4, delta * 2.0)
			boat_d += _speed * delta
			coco_d = maxf(coco_d, boat_d + 14.0)
			_coco_v = _speed
	_ip_tazele()
	if phase in ["intro", "brief", "row", "row2", "light", "guns", "hit"]:
		_place_boat(boat, boat_d)
		if phase != "hit":
			_place_boat(coco_boat, coco_d, 1.0, COCO_LANE)
		_seat_player()
	_place_ships()
	_animate_oars()
	if lantern and lantern.visible:
		_lantern_light.light_energy = 6.0 if fmod(_t, 1.2) < 0.7 else 1.0
	if phase in ["guns", "hit", "rescue"]:
		_guns(delta)
	if phase in ["hit", "rescue"]:
		_yuzenler(delta)
	if phase == "rescue":
		_rescue_tick(delta)


func _seat_player() -> void:
	if not player.pinned:
		return
	player.eye_height = 1.15 - 0.32 * _egik
	player.global_position = boat.to_global(Vector3(-0.55, DECK_Y + 0.05, 1.6))


var _coco_v := 0.0


## Coco beklemez: Tolga kürek çekmeyince kendi hızıyla uzaklaşır (en çok COCO_ARA), çekince ara kapanır. Brifing sürerken
## yanımızda kalır (konuşuyor). Eskiden hep 14 m önde, biz durunca o da duruyordu.
func _coco_git(delta: float) -> void:
	var ara := coco_d - boat_d
	var kendi := _speed if hud.chain_busy() else COCO_HIZ
	var v := maxf(_speed, kendi) if ara <= 14.0 else kendi
	if ara >= COCO_ARA:
		v = minf(v, _speed)
	_coco_v = move_toward(_coco_v, v, delta * 1.5)
	coco_d = minf(maxf(coco_d + _coco_v * delta, boat_d + 13.5), _total)


var _duyan := 0


## Gürültü duyuldu: kıyıda bir fener yanıp sallanır, ardından kör bir gülle yakına düşer (söz boş kalıyordu; en çok üç kez)
func _duyuldu() -> void:
	_duyan += 1
	if _duyan > 3 or Stage.fast():
		return
	var b := batteries[(_duyan * 2) % 3]
	var f := Node3D.new()
	add_child(f)
	f.global_position = b + Vector3(randf_range(-6.0, 6.0), 1.3, -3.2)
	DON.fener(f, Vector3.ZERO, 0.24, true, 2.6)
	var l := OmniLight3D.new()
	l.light_color = Color("ffb868")
	l.light_energy = 3.0
	l.omni_range = 14.0
	l.position = Vector3(0, 0.6, -0.4)
	f.add_child(l)
	var x0 := f.position.x
	var tw := f.create_tween().set_loops(5)
	tw.tween_property(f, "position:x", x0 + 1.6, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(f, "position:x", x0 - 1.6, 0.9).set_trans(Tween.TRANS_SINE)
	tw.finished.connect(f.queue_free)
	await get_tree().create_timer(2.2, false).timeout
	if phase in ["row", "row2"]:
		_top(b, boat.to_global(Vector3([9.0, -11.0][_duyan % 2], 0.0, -13.0)))


## Kürekçiler yalnız kayık gerçekten kürekle ilerlerken çeker (eskiden ritim çubuğu açık diye oyuncu basmasa da,
## Coco'nunkiler de her an sallanıyordu); yoksa kürek başında dinlenirler. Bizimkiler ibrenin evresiyle (pala iyi
## pencerede suya girer), Coco'nunkiler kendi ritmiyle. Kürekleri ve elleri kürekçinin OarGrip'i sürer.
func _animate_oars() -> void:
	var ours := meter.enabled and _t - _last_press < RowMeter.PERIOD * 1.3 and phase in ["row", "row2", "guns"]
	var theirs := phase in ["row", "row2", "light", "guns"] and _coco_v > 0.7      # yalnız kayıkları yürürken
	var ph := OarGrip.meter(meter.phase) if ours else Rig.ROW_REST
	if _egik > 0.02:      # gülleden sinen küreğin üstüne kapanır, elini bırakmaz
		ph = 0.0
	for r in rowers:
		if r.rig:
			r.rig.row_phase = ph
	if _my_grip:
		_my_grip.phase = ph
	# Tolga'nın eli kürek sapında (kürek kendi kendine çekiliyordu); makine eldeyken el makinede
	player.oar_hold(_my_grip if phase in ["brief", "row", "row2", "light", "guns"] else null)
	var cph := fmod(_t / 1.3, 1.0) if theirs else Rig.ROW_REST
	for r in coco_rowers:
		if r.rig:
			r.rig.row_phase = cph


func _guns(delta: float) -> void:
	_gun_t -= delta
	if _gun_t > 0.0:
		return
	_gun_t = randf_range(1.6, 3.2)
	if phase == "guns" and not Stage.fast():
		_kurek_topu()
		return
	# Gülle suya düşer: su sütunu. Kurtarmada süre azaldıkça toplar menzili bulur, gülleler kayığa yaklaşır (yalnız görüntü)
	var k := clampf(_rescue_t / maxf(_rescue_total, 1.0), 0.0, 1.0) if _rescue_live else 1.0
	var yan := randf_range(-14, 14) * lerpf(0.55, 1.0, k)
	_top(batteries[randi() % batteries.size()], boat.global_position + Vector3(yan, 0, randf_range(lerpf(5.5, 6.0, k), lerpf(8.0, 22.0, k))))


var _kurek_top := 0

## Toplar açılınca biri de bizim kayığa nişan alır: kürek çeken altından çıkar, durana dibinden çarpar (kürekler ıslanır, kayık
## yavaşlar). Küreği bırakmakla çekmek arasında fark yoktu
func _kurek_topu() -> void:
	_kurek_top += 1
	var yan := 1.0 if _kurek_top % 2 == 1 else -1.0
	_top(batteries[_kurek_top % batteries.size()], Vector3.INF)
	await get_tree().create_timer(0.7, false).timeout
	if phase != "guns" or not is_instance_valid(boat):
		return
	var ceken := meter.enabled and _t - _last_press < RowMeter.PERIOD * 1.3
	_splash(boat.to_global(Vector3(yan * (7.0 if ceken else 2.8), 0.0, -4.0 if ceken else -3.0)))
	if ceken:
		meter.say(tr("UI_17_ISKA"), Color("9fe08a"), 1.8)
	else:
		_speed *= 0.4
		player.shake(0.8)
		meter.say(tr("UI_19O_ISLANDI"), Color("ff9a6a"), 2.0)


## Bir top atışı: namluda ateş ve ses, 0,7 sn sonra `hedef`te su sütunu (INF: sütun yok)
func _top(bp: Vector3, hedef: Vector3) -> void:
	var flash := OmniLight3D.new()
	flash.position = bp + Vector3(0, 0.5, -1.5)
	flash.light_color = Color("ffb060")
	flash.light_energy = 12.0
	flash.omni_range = 30.0
	add_child(flash)
	create_tween().tween_property(flash, "light_energy", 0.0, 0.4).finished.connect(flash.queue_free)
	Vfx.explosion(self, bp + Vector3(0, 0, -1.8), 0.5)
	Audio.sfx_at("top", bp, -4.0)
	if hedef != Vector3.INF:
		get_tree().create_timer(0.7, false).timeout.connect(func(): _splash(hedef))


func _splash(p: Vector3) -> void:
	DON.su_sutunu(self, p, 5.5)      # yükselip inen düz silindirdi
	Audio.sfx_at("sutun", p, 2.5, 0.93)
	if p.distance_to(player.global_position) < 16.0:
		player.shake(0.25)


## Sudaki, henüz çekilmemiş en yakın denizci (hedef işareti; denizcilerin işareti yoktu, süre işliyordu)
func _nearest_swimmer() -> Node3D:
	var best: Node3D = null
	var bd := INF
	for sw in swimmers:
		var s: Node3D = sw["node"]
		if not sw["saved"] and is_instance_valid(s):
			var d := player.global_position.distance_to(s.global_position)
			if d < bd:
				bd = d
				best = s
	return best


var _zincir_kayigi: Node3D
var _cekiliyor := false       # tayfa düşen Tolga'yı halatla çekiyor
var _rescue_live := false     # süre, giriş replikleri bitince başlar (o sırada ekranda "0 sn" ve dolu çubuk duruyordu)


## Suya düşenler: kayığa doğru yüzer, yanında çırpınır. İkincisini akıntı uzaklaştırır (halat ister), üçüncüsü batıp çıkar
func _yuzenler(delta: float) -> void:
	for i in swimmers.size():
		var sw: Dictionary = swimmers[i]
		if sw["saved"] or sw["ucus"]:
			continue
		var s: Person = sw["node"]
		var yol: Array = sw["yol"]
		var bak: Vector3 = boat.global_position - (sw["base"] as Vector3)
		if not yol.is_empty():
			var to: Vector3 = (yol[0] as Vector3) - (sw["base"] as Vector3)
			sw["base"] = (sw["base"] as Vector3).move_toward(yol[0], delta * (0.45 if sw.get("uzak", false) else 2.2))
			if not sw.get("uzak", false):
				bak = to
			if to.length() < 0.25:
				yol.pop_front()
		if sw["body"] == null and phase == "rescue" and (yol.is_empty() or (yol.size() == 1 and (yol[0] as Vector3).distance_to(sw["base"]) < 0.9)):
			_uzanilir(i)
		if Vector2(bak.x, bak.z).length() > 0.1:
			s.rotation = Vector3(0, lerp_angle(s.rotation.y, atan2(bak.x, bak.z), 1.0 - exp(-delta * 3.0)), 0)
		if i == 1 and _rescue_live and not sw.get("uzak", false) and sw["body"] != null and _tutulan != 1 and (_saved > 0 or _rescue_total - _rescue_t > 7.0) and not Stage.fast():
			sw["uzak"] = true
			sw["yol"] = [_durak(Vector3(6.0, 0, 2.6)) + Vector3(0, -1.25, 0)]
			_on_focus(player.focus_id)
		var dip := 0.0
		if i == 2 and _rescue_live and _tutulan != 2 and not Stage.fast():
			var u := fposmod(_t, 4.6)
			dip = smoothstep(2.6, 3.1, u) * (1.0 - smoothstep(4.0, 4.4, u))
		var altta := dip > 0.45
		if altta != bool(sw.get("altta", false)):
			sw["altta"] = altta
			_on_focus(player.focus_id)
		s.global_position = (sw["base"] as Vector3) + Vector3(sin(_t * 0.7 + s.get_instance_id()) * (0.3 if _tutulan != i else 0.04), sin(_t * 2.2) * 0.08 - dip * 0.95, 0)
		# Çırpınan denizcinin çevresinde su kıpırdar (yayma P2): seyrek halka, kulaçta damla
		var nt: float = sw.get("ring_t", randf() * 0.8) - delta
		if nt <= 0.0:
			nt = randf_range(0.6, 1.1)
			var wp := Vector3(s.global_position.x, 0.0, s.global_position.z)
			Vfx.water_ring(self, wp, 0.0, 0.35, 1.3, 1.2, 0.4)
			if randf() < 0.5:
				Vfx.water_drops(self, wp + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.3, 0.3)), 0.0, 4)
		sw["ring_t"] = nt


func _rescue_tick(delta: float) -> void:
	_cekis(delta)
	if _rescue_live:
		_rescue_t -= delta
		hud.set_chase(tr("UI_CH17_MENZIL") % maxi(0, int(ceil(_rescue_t))), 1.0 - _rescue_t / _rescue_total)
	# Güverteden suya düşen Tolga: tayfa çeker, zaman kaybı. İkinci kez düşerse halat yetişmez, toplar kayığı geri
	# çeker; Tolga'yı Osmanlı kayıkçıları sudan çeker (kaza rotası, 17.3)
	if player.global_position.y < -0.6 and not player.frozen:
		Audio.sfx("dalis", 5.5)
		_splash_around(player.global_position)      # halka ve damla, kameranın önünde köpük küresi yok (yayma P2)
		player.frozen = true
		player.flail(1.4)                         # çırpınır (düşüş hareketsizdi)
		hud.set_underwater(true)                  # suyun altı: boğuk (Haliç'te süzgeç hiç açılmıyordu)
		if _fell:
			_lost = true
			_rescue_t = 0.0
			hud.bark("SPK_TREVISANO", "D17_TR_LOST", 3.0, true)
			get_tree().create_timer(1.0, false).timeout.connect(func(): hud.set_underwater(false))
			return
		_fell = true
		_cekiliyor = true
		_rescue_t -= 6.0
		hud.bark("SPK_TREVISANO", "D17_TR_FELL", 3.0, true)      # haykırış sıra beklemez
		_tolgaya_halat(1.0 if boat.to_local(player.global_position).x >= 0.0 else -1.0)
		_surface()
		get_tree().create_timer(1.2 if Stage.fast() else 2.0, false).timeout.connect(_haul_back)      # halat atılana dek su yüzünde


## Düşen Tolga kısa bir dalıştan sonra kayığın yanında yüzeye çıkar (yayma P2): çırpınır, çevresinde su köpürür.
func _surface() -> void:
	player.pinned = true
	player.velocity = Vector3.ZERO
	player.stow_hands(true)
	var p := player.global_position
	var fast := GameState.autotest and not GameState.pace
	# Yüzeye gövdeden biraz açıkta çıkar: kürekçilerin başı kameranın dibine girmesin (tur 2)
	var lp := boat.to_local(p)
	var up := boat.to_global(Vector3(signf(lp.x) * maxf(absf(lp.x) + 1.4, 5.0), 0.0, lp.z))
	# Bakış tek ve yumuşak bir hareketle kayığın güvertesine (karşı küpeşte hizası) döner; çekilirken de oraya bakar
	var side := 1.0 if lp.x >= 0.0 else -1.0
	_look_at_pt = boat.to_global(Vector3(-side * 1.0, DECK_Y + 0.9, 0.0))
	_look_track = true
	var tw := create_tween()
	tw.tween_property(player, "global_position", Vector3(p.x, -Player.EYE - 0.7, p.z), 0.05 if fast else 0.3).set_ease(Tween.EASE_OUT)
	tw.tween_property(player, "global_position", Vector3(up.x, -Player.EYE + 0.2, up.z), 0.05 if fast else 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		hud.set_underwater(false)
		player.su_y = 0.0
		player.su_y = 0.0      # su çizgisi (scripts/player/yuzme.gd)
		player.floating = true
		Vfx.water_ring(self, Vector3(up.x, 0, up.z), 0.0, 0.4, 2.0, 1.4, 0.5)
		Vfx.water_drops(self, Vector3(up.x, 0, up.z), 0.0, 8))


## Tayfa Tolga'yı küpeşteden çeker (yayma P2: karartma + ışınlamaydı): sudan küpeşteye, oradan güverteye çekilir;
## giysisinden damlar, güvertede ıslak izler kalır. Kesme yok.
func _haul_back() -> void:
	Audio.sfx("bez", 2.5, 0.93)
	hud.set_underwater(false)
	var fast := GameState.autotest and not GameState.pace
	var p0 := player.global_position
	var lp := boat.to_local(p0)
	var side := 1.0 if lp.x >= 0.0 else -1.0
	# Küpeştenin kürekçi sıraları arasındaki boşluğundan (z 0: sıralar ±1,6'da) çekilir: kürekçinin başı kameranın
	# dibine girmesin (yayma P2 tur 2)
	# Ayak küpeştenin (DECK_Y + 0,555) üstünden geçer: gövde küpeştenin içinden geçmesin (PACE VISAUDIT insolid)
	var rail := boat.to_global(Vector3(side * 1.8, DECK_Y + 0.65, 0.0))
	var over := boat.to_global(Vector3(side * 0.6, DECK_Y + 0.65, 0.0))
	var deck := boat.to_global(Vector3(0.0, DECK_Y + 0.1, 0.0))
	var tw := create_tween()
	tw.tween_property(player, "global_position", rail, 0.05 if fast else 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		Audio.sfx("dok", -1.0, 1.07)
		Vfx.water_ring(self, Vector3(p0.x, 0, p0.z), 0.0, 0.4, 2.2, 1.6, 0.45)
		Vfx.water_drops(self, Vector3(p0.x, 0, p0.z), 0.0, 10))
	tw.tween_property(player, "global_position", over, 0.05 if fast else 0.3).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "global_position", deck, 0.05 if fast else 0.25).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_ip_birak()
	for k in _yardim.size():      # halatı çekenler küpeştedeki yerine döner
		_yerine_gec(_yardim[k], YARDIM_YER[k], "lean_down")
	_siraya_don()
	player.floating = false
	player.velocity = Vector3.ZERO
	_look_at_pt = boat.to_global(Vector3(0.0, DECK_Y + 1.4, -4.0))      # güvertede: bakış yumuşakça pruvaya
	get_tree().create_timer(0.6, false).timeout.connect(func(): _look_track = false)
	player.pinned = false
	player.stow_hands(false)
	Vfx.water_exit(player, func(_x: float, _z: float) -> float: return boat.to_global(Vector3(0, DECK_Y, 0)).y, 6.0, player.camera)
	Audio.sfx("dus_govde", -13.5, 0.96)
	player.shake(0.3)
	_cekiliyor = false
	if phase == "rescue" and (_rescue_t > 0.0 or not _rescue_live):
		player.frozen = false
	hud.bark("SPK_TOLGA", "D17_T_FELL", 3.0)
	get_tree().create_timer(3.2, false).timeout.connect(func():
		if phase == "rescue" and not _lost:
			hud.bark("SPK_TREVISANO", "D17_TR_WARN", 3.0))


## Düşüşte ve Coco'nun vuruluşunda bakış izleme: her karede hedefe yumuşakça döner (ani "face" sıçramaları yok).
var _look_track := false
var _look_at_pt := Vector3.ZERO


func _track_look(delta: float) -> void:
	if not _look_track or player == null:
		return
	var to := _look_at_pt - (player.global_position + Vector3(0, player.eye_height, 0))
	var yaw := atan2(-to.x, -to.z)
	var pitch := atan2(to.y, Vector2(to.x, to.z).length())
	var k := clampf(delta * 5.0, 0.0, 1.0)
	player.rotation.y = lerp_angle(player.rotation.y, yaw, k)
	player.camera.rotation.x = lerpf(player.camera.rotation.x, pitch, k)


## Suya giriş: girilen noktanın çevresinde iki halka, kameradan 1,2 m ötede dört yanda kısa ömürlü damla. Vfx.water_entry'nin
## köpük küreleri (Vfx.splash: 0,4×boy yarıçaplı, 1,6 sn) oyuncu kendisi düşünce kameranın içinde dev küre olarak görünüyordu.
func _splash_around(at: Vector3) -> void:
	var c := Vector3(at.x, 0.0, at.z)
	Vfx.water_ring(self, c, 0.0, 0.5, 2.4, 1.2, 0.55)
	get_tree().create_timer(0.3, false).timeout.connect(func(): Vfx.water_ring(self, c, 0.0, 0.9, 3.2, 1.6, 0.35))
	for k in 4:
		var a := k * TAU / 4.0 + 0.4
		Vfx.water_drops(self, c + Vector3(cos(a), 0, sin(a)) * 1.2, 0.0, 5)


func _on_stroke(good: bool) -> void:
	if not good and meter.noise > 0.85 and not hud.is_talking():
		hud.bark("SPK_TREVISANO", "D17_TR_NOISE", 2.5)
		meter.noise = 0.5
		_duyuldu()


func _on_focus(id: String) -> void:
	if phase == "sozlesme":
		hud.set_prompt(tr("UI_PROMPT17_SOZLESME") if id == "sozlesme" else "")
	elif phase == "makine":
		hud.set_prompt(tr("UI_PROMPT17_MAKINE") if id == "makine" else "")
	elif id.begins_with("swim_") and phase == "rescue":
		var sw: Dictionary = swimmers[int(id.trim_prefix("swim_"))]
		if _tutulan >= 0 or sw["saved"] or sw.get("altta", false):
			hud.set_prompt("")
		else:
			hud.set_prompt(tr("UI_PROMPT17_HALAT" if sw.get("uzak", false) else "UI_PROMPT17_CEK"))
	elif phase == "rescue":
		hud.set_prompt("")


func _on_interact(id: String) -> void:
	if phase == "sozlesme":
		if id == "sozlesme":
			phase = "imza"
	elif phase == "makine":
		if id == "makine":
			phase = "alindi"
	elif id.begins_with("swim_"):
		_tut(int(id.trim_prefix("swim_")))


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	meter.enabled = false
	GameState.set_outcome(17, _outcome)
	await Siege.show_page(hud, 17)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(17)
			if nxt != "":
				GameState.change_scene(nxt)
			else:
				hud.set_fade(1.0)
				await hud.card([[tr("UI_SIEGE_TBC"), 30, Color("f2e6c9")], [tr("UI_SIEGE_TBC_SUB"), 18, Color(1, 1, 1, 0.7)]], 3.5)
				GameState.change_scene("res://scenes/main.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW17_TITLE")
	c.nodes = [
		{"id": "sign", "key": "FLOW17_SIGN", "pos": Vector2(0.5, 0.14)},
		{"id": "light", "key": "FLOW17_LIGHT", "pos": Vector2(0.3, 0.32)},
		{"id": "nolight", "key": "FLOW17_NOLIGHT", "pos": Vector2(0.7, 0.32)},
		{"id": "17.1", "key": "FLOW_17_1", "pos": Vector2(0.2, 0.58), "outcome": true},
		{"id": "17.2", "key": "FLOW_17_2", "pos": Vector2(0.5, 0.58), "outcome": true},
		{"id": "17.3", "key": "FLOW_17_3", "pos": Vector2(0.8, 0.58), "outcome": true},
	]
	c.edges = [["sign", "light"], ["sign", "nolight"], ["light", "17.1"], ["light", "17.2"], ["light", "17.3"],
		["nolight", "17.1"], ["nolight", "17.2"], ["nolight", "17.3"]]
	c.taken["sign"] = true
	c.taken["light" if _photo != "" or (GameState.autotest and cam and cam.done) else "nolight"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH17_STATS") % [_saved, swimmers.size(), Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	if Siege.detour_target(17) > 0:
		c.footer_lines.insert(1, tr("UI_FLOW_DETOUR_17"))
	return c


## Büro'nun tespit makinesi: Nihat çekmeceden çıkarıp gösterir, uzatır; makine elinden Tolga'nın eline uçar.
## Deneme karesi Nihat'ın kendisine çekilir (dosyaya girmez). Oyuncu çekmezse yirmi saniye sonra Nihat geçer.
func _give_camera() -> void:
	var cam := Items.bureau_camera()
	cam.scale = Vector3.ONE * 1.25             # elde gösterirken okunur boyda (Nihat artık yakında); Tolga'nın eline gelince gerçek boyuna iner
	Audio.sfx("cekmece", -4.5, 1.28)        # masanın çekmecesi
	# Masanın ucundaki çekmeceden uzanıp alır (elinde beliriyordu); merceği Tolga'ya dönük durur (yürürken topaç gibi dönüyordu)
	var tutus := Node3D.new()
	bureau.add_child(tutus)
	tutus.position = Vector3(0.98, 0.68, 4.42)
	tutus.add_child(cam)
	cam.rotation.y = PI
	ElEsya.al(nihat, tutus)
	# Tanıtım oyuncu serbestken; makineyi almaya oyuncu gelir
	if not GameState.autotest:
		player.frozen = false
		phase = "tanitim"
		hud.soz_akisi([["SPK_NIHAT", "D17_N_CAM_1"], ["SPK_TOLGA", "D17_T_CAM_1"], ["SPK_NIHAT", "D17_N_CAM_2", func():
			phase = "makine"      # "Buyurun": hedef göründüğü an E ile alınır (söz bitince kendiliğinden veriliyordu)
			_kagit_yeri = Props.is_kutusu(nihat, "makine", Vector3(1.0, 2.0, 1.0), Vector3(0, 1.0, 0))
			hud.set_objective(tr("UI_OBJ17_MAKINE"), nihat, 1.9)
			_on_focus(player.focus_id)]], {"konusan": nihat, "menzil": 9.0})
		while phase in ["tanitim", "makine"]:
			await get_tree().process_frame
		phase = "intro"
		_kagit_yeri.queue_free()
		hud.set_prompt("")
		hud.set_objective("")
		player.frozen = true
		player.face(nihat.global_position + Vector3(0, 1.5, 0))
	# Makine elde, Nihat masadan Tolga'nın önüne yürür (makine 2,3 m havada uçuyordu)
	var to := player.global_position
	to.y = nihat.global_position.y
	var gap := nihat.global_position.distance_to(to)
	if gap > 1.0:
		var dest := nihat.global_position.move_toward(to, gap - 0.9)
		var secs := 0.05 if (GameState.autotest and not GameState.pace) else (gap - 0.9) / 1.1
		var wt := create_tween()
		wt.tween_property(nihat, "global_position", dest, secs)
		for k in int(secs / 0.5):
			get_tree().create_timer(0.25 + k * 0.5, false).timeout.connect(func(): Audio.sfx_at("footstep_wood_%d" % randi_range(1, 4), nihat, -10.0))
		await wt.finished
	if GameState.autotest:
		await hud.say("SPK_NIHAT", "D17_N_CAM_1")
		await hud.say("SPK_TOLGA", "D17_T_CAM_1")
		await hud.say("SPK_NIHAT", "D17_N_CAM_2")
	cam.reparent(self, true)
	nihat.release_item()
	nihat.emote("offer2")
	Audio.sfx("cloth", -8.0, 1.1)
	player.camera_hold(true, cam)
	await get_tree().create_timer(0.1 if GameState.autotest else 0.7, false).timeout
	player.frozen = false
	if not GameState.autotest:
		await hud.soz_bitsin()
		await _nihata_don()
	hud.soz_akisi([["SPK_NIHAT", "D17_N_CAM_3"]])      # "Bana doğrultun": söylenirken makine elde, denenir
	if GameState.autotest:
		await hud.soz_bitsin()
	var face := Node3D.new()
	nihat.add_child(face)
	face.position = Vector3(0, 1.62, 0)
	var tc := TespitCam.new(player, hud, face, "siege_test")
	tc.max_dist = 12.0
	tc.cone_deg = 14.0
	tc.shutter.connect(func(): nihat.shut_eyes(0.7))          # "Gözümü kapatmışım": flaşta gözünü kırpar
	hud.add_child(tc)
	hud.set_objective(tr("UI_OBJ17_TEST"), face)
	player.frozen = false
	player.face(face.global_position)
	tc.start()
	var t := 0.0
	while not tc.done and t < 20.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	if not tc.done:
		tc.stop()
	hud.set_objective("")
	await hud.soz_bitsin()
	player.frozen = true
	await get_tree().create_timer(0.1 if GameState.autotest else 1.6, false).timeout
	var shot := tc.done
	tc.queue_free()
	face.queue_free()
	await hud.say("SPK_NIHAT", "D17_N_CAM_4" if shot else "D17_N_CAM_4_NOSHOT")    # çekilmediyse "gözümü kapatmışım" denmez
	player.camera_hold(false)


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "17.1", "two": "17.2", "fall": "17.1", "lost": "17.3", "nophoto": "17.1", "chain": "17.1"}.get(v, "17.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("17", {})
	var shot_ok: bool = (cam != null and cam.done) == (v != "nophoto")
	var ok: bool = _outcome == expected and not page.is_empty() and shot_ok and GameState.flags.get("siege_contract", false) \
		and _chain_help == (v == "chain")
	# 20 Nisan'ın izi: gemi bütün girdiyse iki Cenevizli kurtarmada ve süre uzun, yaralı girdiyse süre kısa
	var want_t: float = RESCUE_TIME + {"ship_ok": SHIP_BONUS, "ship_bad": -SHIP_BONUS, "chain": CHAIN_BONUS}.get(v, 0.0)
	ok = ok and is_equal_approx(_rescue_total, want_t) and _genoese.size() == (2 if v == "ship_ok" else 0)
	# Kaza rotası: yalnız ikinci düşüş sıradaki sayfayı karşı tarafa (Osmanlı, 18, esir) çevirir; tek düşüş çevirmez
	ok = ok and _lost == (v == "lost") and _fell == (v in ["fall", "lost"])
	var nxt := Siege.next_path(17)
	var want_next := "res://scenes/chapter18.tscn" if v == "lost" else "res://scenes/chapter18b.tscn"
	ok = ok and nxt == want_next and Siege.side() == ("O" if v == "lost" else "B") and Siege.captive(18) == (v == "lost")
	if v == "lost":
		# Sapma sayfası ev tarafının sırasında 17'nin hemen ardından sayılır (Bölüm 36 eklenince sabit "3" eskimişti)
		ok = ok and Siege.number("res://scenes/chapter18.tscn") == Siege.number_of(18, "B") \
			and Siege.index_of(18) == Siege.index_of(17) + 1
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s, kare=%s, zincir=%s, sıradaki=%s)" % [expected, _outcome, not page.is_empty(),
			shot_ok, _chain_help, nxt])
	print("AUTOTEST %s chapter=17 variant=%s outcome=%s saved=%d fell=%s lost=%s next=%s shot=%s chain=%s rescue_t=%d genoese=%d" % [
		"PASS" if ok else "FAIL", v, _outcome, _saved, _fell, _lost, nxt.get_file(), cam != null and cam.done, _chain_help, int(_rescue_total),
		_genoese.size()])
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
	_build_bureau()
	# Ara bölümün görsel turu (v0.99.6): --flag=shots17:edirne [--flag=shots_vlad:policy]
	if str(GameState.flags.get("shots17", "")).begins_with("edirne"):
		await EdirneInterlude.new().shots(self, hud, player, bureau, nihat, wiki_board, _shot)
		get_tree().quit()
		return
	await get_tree().create_timer(0.5, false).timeout
	player.face(Vector3(-2.9, 1.6, 1.0))
	hud.bark("SPK_NIHAT", "D17_N_02", 30.0)
	await _shot("c17_01_bureau.png")
	hud.bark("SPK_NIHAT", "", 0.01)
	bureau.queue_free()
	bureau = null
	await get_tree().process_frame
	_build_horn()
	player.pinned = true
	player.show_remote(false)
	boat_d = 30.0
	coco_d = 44.0
	phase = "row"
	meter.enabled = true
	meter.streak = 4
	await get_tree().create_timer(0.6, false).timeout
	player.face(coco_boat.global_position + Vector3(0, 1.0, 0))
	hud.set_objective(GameState.tr_pad("UI_OBJ17_ROW"))
	await _shot("c17_02_row.png")
	phase = "light"
	meter.enabled = false
	lantern.visible = true
	cam = TespitCam.new(player, hud, lantern, "siege17")
	hud.add_child(cam)
	cam.max_dist = 520.0
	cam.active = true
	player.face(galata_light)
	hud.set_objective(GameState.tr_pad("UI_OBJ17_LIGHT"), galata_light)
	await _shot("c17_03_light.png")
	cam.stop()
	lantern.visible = false
	hud.set_objective("")
	hud.set_prompt("")
	phase = "guns"
	boat_d = _total - REST_BACK
	coco_d = _total
	await get_tree().create_timer(0.3, false).timeout
	phase = "hit"
	_coco_hit_fx()
	await get_tree().create_timer(1.2, false).timeout
	_spawn_swimmers()
	player.pinned = false
	player.global_position = boat.to_global(Vector3(-0.9, DECK_Y + 0.05, -2.4))
	player.face((swimmers[0]["node"] as Node3D).global_position + Vector3(0, 1.3, 0))
	phase = "rescue"
	_rescue_t = 24.0
	hud.set_objective(tr("UI_OBJ17_RESCUE") % [1, 3])
	hud.set_prompt(tr("UI_PROMPT17_PULL"))
	await _shot("c17_04_rescue.png")
	var top := Camera3D.new()
	add_child(top)
	top.global_position = boat.to_global(Vector3(0, 9.0, 7.0))
	top.look_at(boat.global_position, Vector3.UP)
	top.make_current()
	await _shot("c17_06_top.png")
	# Kapak: yanan fusta, önde kadırgamızın kürekleri, arkada Galata (yazısız)
	hud.visible = false
	top.global_position = boat.to_global(Vector3(-2.2, 2.6, 5.5))
	top.look_at(coco_boat.global_position + Vector3(0, 1.5, 0), Vector3.UP)
	top.fov = 55.0
	await _shot("c17_cover.png")
	hud.visible = true
	player.camera.make_current()
	hud.set_prompt("")
	hud.set_chase("", 0.0)
	hud.set_objective("")
	Siege.record(17, "", "SIEGE_NOTE_17_1")
	var page := func(): await Siege.show_page(hud, 17)
	page.call()
	await get_tree().create_timer(2.2, false).timeout
	await _shot("c17_05_page.png")
	get_tree().quit()


## Yalnız görüntü: vurulan fusta (ekran görüntüsü için, sesiz ve beklemesiz).
func _coco_hit_fx() -> void:
	Vfx.explosion(self, coco_boat.global_position + Vector3(0, 0.6, 0), 1.2)
	var fire := OmniLight3D.new()
	fire.light_color = Color("ff8a3a")
	fire.light_energy = 5.0
	fire.omni_range = 18.0
	fire.position = Vector3(0, 2.0, 0)
	coco_boat.add_child(fire)
	for i in 5:
		Flame.blaze(coco_boat, 0.3 + i * 0.05, 1.4, Vector3(randf_range(-0.6, 0.6), DECK_Y + 0.7, -2.0 + i))      # alev (eskiden turuncu koni)
	coco_boat.rotation.x = deg_to_rad(-14)
	coco_boat.global_position.y = -0.8
