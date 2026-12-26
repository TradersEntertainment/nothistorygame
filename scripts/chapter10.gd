extends Node3D
## Bölüm 10 — Dal bölümü (Tolga · 25 Nisan 1453). CHAPTERS Bölüm 10, GDD §5.8, §9.6.
##
## Şu an oynanabilen dal: **10 · Otağ Kapısı** (9.6, bütün teklifler reddedildi).
## Kapıda Sorucu Ağa, Holy Grail'deki köprü bekçisi gibi üç soru sorar:
##   1. "Adın ne?"  2. "Buraya niye geldin?"  3. Saçma soru (deve / otağın direkleri / kavuğun boyu)
## Her soru ⏱ süreli. Yalan ya da yanlış cevapta Hasan ile Hüseyin seni hafifçe dışarı taşır.
## Sıradaki insanlar (deveci, derviş, Venedikli terzi) üçüncü sorunun cevabını bilir.
## "Bilmiyorum" dürüst bir cevaptır: geçersin, Merak +1 (Fatih dürüst "bilmiyorum"u ödüllendirir).
## Eşyalar: 🥜 birinci soruyu geçirir, 🤳 "asa" sayılır ve bir soru atlanır.
## Bizans'tan mektupla gelenler resmî elçi töreniyle geçer; Ağa üçüncü soru için arkalarından koşar.
##   10O.1 Kapı geçildi → Bölüm 12 · 10O.2 Üç denemede geçilemedi → mutfağa (Bölüm 12'ye Yol A gibi)
##   --autotest[=fail|honest|selfie|byz|retry]   (varsayılan: 10O.1)

const GATE_Z := -52.5
const AGA_POS := Vector3(0.0, 0.0, -51.2)
const START := Vector3(0.3, 0.0, -37.0)
const CAMEL_POS := Vector3(-3.4, 0.0, -45.5)
const DERVISH_POS := Vector3(2.6, 0.0, -44.0)
const TAILOR_POS := Vector3(-2.2, 0.0, -41.0)
const MAX_TRIES := 3
const Q_TIME := 9.0
const Q3_IDS := ["camel", "poles", "kavuk"]
const Q3_SOURCE := {"camel": "cameleer", "poles": "dervish", "kavuk": "tailor"}
const SPEAKERS := {"aga": "SPK_AGA", "cameleer": "SPK_CAMELEER", "dervish": "SPK_DERVISH", "tailor": "SPK_TAILOR",
	"guards": "SPK_HASAN"}

var _talked: Dictionary = {}
var _last_pick := -1
var _said_idk := false
var _tur_idk := false      # bu denemede ikinci soruda yine "bilmiyorum" dendi (üçüncüde aynı söz hemen yinelenmez)
var _elci_geldi := false   # elçi Ağa'ya E bastı: tören başlasın
var _bekci_t := 0.0
var day: CampDay
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _busy := false
var _tries := 0
var _vouched := false     # Hüseyin fesinden tanıyıp kefil oldu (yedek fes, 4a)
var _know: Dictionary = {}          # öğrenilen üçüncü soru cevapları
var _shown: Dictionary = {}         # Ağa'ya gösterilen eşyalar
var _q3 := "camel"
var _envoy := false
var aga: Person
var cameleer: Person
var dervish: Person
var tailor: Person
var hasan: Soldier
var _skipped := false      # kapıda bir soru eşyayla ya da kefille atlandı
var huseyin: Soldier
var fatih: Person
var _gate_l: Node3D
var _gate_r: Node3D


func _ready() -> void:
	GameState.snapshot(10)
	_apply_autotest_setup()
	var ch6: String = GameState.chapter_outcomes.get(6, "6a.1")
	_envoy = ch6.begins_with("6b") and ch6 != "6b.3"
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.interacted.connect(_on_interact)
	player.item_handler = _on_item_used
	player.focus_changed.connect(_on_focus)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	player.show_remote(true)
	day = CampDay.al(self, {"ates": load("res://scripts/acikdunya/yol.gd").yolda()})      # 9'dan yürüyerek gelindiyse aynı ordugâh
	day.meydan_doldur()
	day.goat.chase = player
	if day.ring_node:
		day.ring_node.queue_free()
	_build_gate()
	_q3 = "camel" if GameState.autotest else Q3_IDS[randi() % Q3_IDS.size()]
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	GameState.chapter_outcomes[9] = "9.6"
	match GameState.autotest_variant:
		"selfie":
			if not "selfie" in GameState.bag:
				GameState.bag.append("selfie")
		"byz":
			GameState.chapter_outcomes[4] = "4b.1"
			GameState.chapter_outcomes[6] = "6b.1"
		"fez":
			# 4a'da Haliç'ten çıkan yedek fes Hüseyin'e verildi
			GameState.chapter_outcomes[4] = "4a.2"
			GameState.flags["given"] = {"spare_fez": "huseyin"}


func _process(delta: float) -> void:
	if dervish:
		dervish.look_target = null      # Tolga'ya dönmeye çalışınca dönüşü yarıda takılıyordu
		dervish.rotation.y += delta * 2.4
	_kapi_bekcisi(delta)


## Sıra beklemeden kapıya yanaşana ikizler döner, Ağa'yı gösterir; Ağa bağırır
func _kapi_bekcisi(delta: float) -> void:
	_bekci_t -= delta
	if phase != "free" or _busy or _envoy or _bekci_t > 0.0 or player == null or get_tree().paused:
		return
	var p := player.global_position
	if p.z < GATE_Z + 0.9 and absf(p.x) < 5.0:
		_bekci_t = 11.0
		for g: Soldier in [hasan, huseyin]:
			g.look_target = player
			g.emote("point")
		aga.look_target = player
		hud.bark("SPK_AGA", "D10O_A_NEXT", 2.5, true)


func _gy(z: float) -> float:
	return CampDay.height(0.0, z)


func _at(p: Vector3) -> Vector3:
	return Vector3(p.x, _gy(p.z), p.z)


# ================================================================ sahne

## Kapı ve zokak (padişah otağını çeviren bez duvar): baltayla yontulmuş direkler, kuşaklı kalas kanatlar, yaldızlı alemler,
## kemerli panolu kumaş perde duvar. (Eskiden düz kutu kanatlar ve 1,2 m'lik düz tahta levhaydı.)
func _kapi_yeni(gz: float, gy: float) -> void:
	const MK := preload("res://scripts/level/mutfak.gd")
	var o := Vector3(0, gy, gz)
	var koyu := Color("6a4028")
	var d: Array = []
	for s: float in [-1.0, 1.0]:
		d.append([o + Vector3(s * 2.2, -0.2, 0), o + Vector3(s * 2.2, 4.62, 0), 0.19])
		d.append([o + Vector3(s * 2.2, 3.1, 0), o + Vector3(s * 1.25, 3.98, 0), 0.075])
	d.append([o + Vector3(-2.85, 4.02, 0), o + Vector3(2.85, 4.02, 0), 0.13])
	d.append([o + Vector3(-2.6, 4.5, 0), o + Vector3(2.6, 4.5, 0), 0.09])
	MK.direkler(self, d, koyu, 10)
	for s: float in [-1.0, 1.0]:
		for y: float in [3.93, 4.42]:
			Stage.rope_wrap(self, o + Vector3(s * 2.2, y, 0), 0.215, 0.0, 0.18, 4.0, 0.016, Color("a08256"))
		_alem(o + Vector3(s * 2.2, 4.62, 0), 1.0)
	# Levha: koyu kırmızı boyalı kalas, yaldız çerçeve
	MK.kalaslar(self, [[Vector3(3.0, 0.42, 0.07), o + Vector3(0, 4.26, 0.13), Color("6e1f1a")],
		[Vector3(3.08, 0.05, 0.09), o + Vector3(0, 4.48, 0.135), Color("b8903a")], [Vector3(3.08, 0.05, 0.09), o + Vector3(0, 4.04, 0.135), Color("b8903a")]])
	Props.label(self, tr("UI_CH10O_GATE_SIGN"), o + Vector3(0, 4.26, 0.172), 34, Color("ecc85a"), Vector3.ZERO, 2.7)
	# Zokak: kapıdan otağın iki yanına dönen bez duvar
	for s: float in [-1.0, 1.0]:
		var kose: Array = [o + Vector3(s * 2.42, 0, 0), o + Vector3(s * 6.75, 0, 0), Vector3(s * 7.0, gy, CampDay.OTAG_POS.z + 1.6)]
		var u := 0.0
		var dd: Array = []
		for k in 2:
			var a: Vector3 = kose[k]
			var b: Vector3 = kose[k + 1]
			var n := maxi(2, roundi(a.distance_to(b) / 2.1))
			for i in n:
				var p := a.lerp(b, float(i) / n)
				var q := a.lerp(b, float(i + 1) / n)
				OtagHall.pileli(self, p + Vector3(0, 0, 0), q, gy + 0.03, gy + 2.02, "otag_kumas", Color(1.0, 0.93, 0.88),
					{"karo": 2.4, "u0": u, "pile": 1.4, "derin": 0.035, "sark": 0.05, "aski": 3})
				u += p.distance_to(q) / 2.4
				if i > 0 or k > 0:
					dd.append([p + Vector3(0, -0.2, 0), p + Vector3(0, 2.16, 0), 0.045])
					_alem(p + Vector3(0, 2.15, 0), 0.42)
			dd.append([a + Vector3(0, 2.0, 0), b + Vector3(0, 2.0, 0), 0.02])
		MK.direkler(self, dd, Color("8a2f26"), 20 + int(s))
		var sb := Props.solid(self, Vector3(0.2, 2.0, 6.9), Vector3(s * 6.9, gy + 1.0, gz - 3.4), Color.WHITE)
		sb.get_child(0).visible = false
		sb.set_meta("no_climb", true)


## Yaldızlı direk başı: boğum, küre, sivri uç (tek torna ağı)
func _alem(p: Vector3, k: float) -> void:
	var b := preload("res://scripts/level/mutfak.gd").Boya.new()
	b.torna(Transform3D(Basis.from_scale(Vector3.ONE * k), p), [Vector2(0.0, -0.04), Vector2(0.2, -0.03), Vector2(0.21, 0.03), Vector2(0.1, 0.07), Vector2(0.09, 0.11), Vector2(0.2, 0.2),
		Vector2(0.235, 0.29), Vector2(0.2, 0.38), Vector2(0.08, 0.46), Vector2(0.06, 0.5), Vector2(0.1, 0.55), Vector2(0.06, 0.61), Vector2(0.02, 0.78), Vector2(0.0, 0.8)],
		func(t: float, _a: float, g: float) -> Color: return Color("d8a83a").lerp(Color("8a6420"), clampf(0.45 * float(t < 0.35) + 0.4 * g, 0.0, 1.0)), 18)
	b.kur(self, "Alem")


## Kapı kanadı: yan yana kalaslar, üç kuşak, çapraz destek, dövme demir menteşe ve iri çiviler. s: -1 sol, 1 sağ
func _kanat(leaf: Node3D, s: float) -> void:
	const MK := preload("res://scripts/level/mutfak.gd")
	var rn := RandomNumberGenerator.new()
	rn.seed = 40 + int(s)
	var l: Array = []
	var n := 6
	var w := 2.0 / n
	for i in n:
		var c := Color("7a5a38").lightened(rn.randf_range(0.0, 0.12)).darkened(rn.randf_range(0.0, 0.16))
		l.append([Vector3(w - 0.012, 3.4 + rn.randf_range(-0.03, 0.03), 0.07), Vector3(-s * (w * (i + 0.5)), 1.75, rn.randf_range(-0.006, 0.006)), c])
	var civi: Array = []
	for y: float in [0.55, 1.75, 2.95]:
		l.append([Vector3(1.94, 0.17, 0.055), Vector3(-s * 1.0, y, 0.055), Color("5a3c24")])
		l.append([Vector3(1.05, 0.07, 0.014), Vector3(-s * 0.53, y, 0.089), Color("2e2b2a")])
		for i in n:
			civi.append(Vector3(-s * (w * (i + 0.5)), y, 0.1))
	for q: Array in [[0.55, 1.75], [1.75, 2.95]]:
		var a := Vector3(-s * 0.12, q[0], 0.05)
		var b := Vector3(-s * 1.88, q[1], 0.05)
		l.append([Vector3(a.distance_to(b), 0.13, 0.045), (a + b) * 0.5, Color("5e4028"), Vector3(0, 0, rad_to_deg(atan2(b.y - a.y, b.x - a.x)))])
	MK.kalaslar(leaf, l)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var sm := SphereMesh.new()
	sm.radius = 0.026
	sm.height = 0.036
	sm.radial_segments = 10
	sm.rings = 5
	mm.mesh = sm
	mm.instance_count = civi.size()
	for i in civi.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, civi[i]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Props.mat(Color("3a3634"), 0.0, false, "", false)
	leaf.add_child(mi)
	# Halka tokmak
	Props.ring(leaf, 0.055, 0.075, Vector3(-s * 1.8, 1.32, 0.105), Color("3a3634"), Vector3(90, 0, 0))


## Kapının önü (oylama 3: geniş, boş toprak): Ağa'ya giden halı yolluk, devecinin indirdiği yük ve samanı, terzinin kumaş
## topları ve sandığı. Yürüyüş hattı (|x| < 1,3) açık; yolluk çarpışmasız.
func _kapi_onu() -> void:
	var mk := preload("res://scripts/level/mutfak.gd")
	for i in 2:
		var z := GATE_Z + 2.5 + i * 2.72
		var g := mk.hali(self, Vector3(0, _gy(z) + 0.012, z), 90.0, Vector2(2.7, 1.55))
		if g:
			g.basis = Basis(Vector3.RIGHT, -atan((_gy(z + 1.3) - _gy(z - 1.3)) / 2.6)) * g.basis
	for q: Array in [[Vector3(-5.5, 0, -44.9), Vector3(0.66, 0.56, 0.56), 20.0, Color(0.95, 0.88, 0.74)], [Vector3(-5.95, 0, -44.2), Vector3(0.6, 0.5, 0.54), 100.0, Color(0.84, 0.76, 0.62)],
			[Vector3(-5.2, 0, -44.15), Vector3(0.56, 0.48, 0.5), 60.0, Color(0.9, 0.8, 0.66)]]:
		mk.cuval(self, _at(q[0]), q[1], q[2], q[3])
	GModel.koy(self, "saman_yigini2", _at(Vector3(-4.7, 0, -47.3)) - Vector3(0, 0.04, 0), 30.0, GModel.gercek_hedef("saman_yigini2", {"kat": "bitki", "carpan": 0.42}))
	mk.kova(self, _at(Vector3(-3.7, 0, -46.9)), 0.16, 0.28, Color("5f7476"))
	# Terzi: sandığının üstünde dürülü kumaşlar
	var ts := _at(Vector3(-4.25, 0, -40.0))      # tuğun kuyruğu sandığa değmesin
	mk.sandik(self, ts, Vector3(0.95, 0.46, 0.52), 24.0)
	for i in 5:
		var kat := 1 if i > 2 else 0
		var yn := Basis(Vector3.UP, deg_to_rad(24.0 + (i % 3 - 1) * 3.0)) * Vector3(0.41 - 0.025 * (i % 2), 0, 0)
		var o := ts + Basis(Vector3.UP, deg_to_rad(24.0)) * Vector3(0.02 * i - 0.04, 0.53 + kat * 0.125, (i % 3 - 1) * 0.15 + kat * 0.075)
		mk.coklu(self, "esya/el/esya_hasir_rulo", [mk.direk(o - yn, o + yn, 0.07, i * 1.1)],
			{"ton": [Color(0.75, 0.2, 0.18), Color(0.24, 0.36, 0.62), Color(0.85, 0.7, 0.3), Color(0.25, 0.5, 0.34), Color(0.6, 0.24, 0.42)][i]})


func _build_gate() -> void:
	var gz := GATE_Z - 1.2
	var gy := _gy(gz)
	var yeni := MekanDoku.var_mi("otag_kumas") and EsyaModel.var_mi("esya_kalas")
	if yeni:
		_kapi_yeni(gz, gy)
		_kapi_onu()
	# Ahşap kapı çerçevesi, sancaklar, kapı kanatları
	for s in ([] if yeni else [-1, 1]):
		Props.cyl(self, 0.18, 4.4, Vector3(s * 2.2, gy + 2.2, gz), Color("6a4028"), Vector3.ZERO, 8)
		Props.ball(self, 0.26, Vector3(s * 2.2, gy + 4.5, gz), Color("d8b040"), Vector3.ONE, 8)
		preload("res://scripts/world/ist/kumas.gd").bayrak(self, Vector3(s * 2.2, gy + 4.05, gz + 0.12), Vector3.BACK, 0.9, 1.5, Color("b3262d"), [], 8, "Sancak", 0.25)
	if not yeni:
		Props.box(self, Vector3(4.8, 0.4, 0.3), Vector3(0, gy + 4.2, gz), Color("8a2b22"))
		Props.label(self, tr("UI_CH10O_GATE_SIGN"), Vector3(0, gy + 4.2, gz + 0.17), 34, Color("d8b040"), Vector3.ZERO, 3.6)
	for s in [-1, 1]:
		var leaf := Node3D.new()
		leaf.position = Vector3(s * 2.05, gy, gz)
		add_child(leaf)
		if yeni:
			_kanat(leaf, s)
		else:
			Props.box(leaf, Vector3(1.9, 3.4, 0.1), Vector3(-s * 0.95, 1.7, 0), Color("7a5a38"))
		for k in (0 if yeni else 3):
			Props.box(leaf, Vector3(1.9, 0.08, 0.12), Vector3(-s * 0.95, 0.6 + k * 1.1, 0), Color("4a3020"))
		var col := Props.solid(leaf, Vector3(1.9, 3.4, 0.2), Vector3(-s * 0.95, 1.7, 0), Color(0, 0, 0, 0))
		col.get_child(0).visible = false
		if s < 0:
			_gate_l = leaf
		else:
			_gate_r = leaf
	# Çitler: kapıdan başka yerden girilemez
	for s in [-1, 1]:
		var ct := Props.solid(self, Vector3(4.55 if yeni else 8.0, 1.2, 0.2), Vector3(s * (4.48 if yeni else 6.2), gy + 0.6, gz), Color("7a5a38"))      # bez duvarın bittiği yerde biter
		ct.get_child(0).visible = not yeni
	# Sorucu Ağa: kocaman bıyık, asa, kırmızı kaftan
	aga = Person.new({"coat": Color("8a2b22"), "pants": Color("4a2a20"), "hat": "turban", "mustache": true, "robe": Color("8a2b22"),
		"hair": Color("2a1e14"), "skin": Color("d9a07a")})
	aga.set_meta("spk", "SPK_AGA")
	aga.position = _at(AGA_POS)
	aga.scale = Vector3(1.12, 1.12, 1.12)
	aga.look_target = player
	add_child(aga)
	aga.equip("staff")      # kapıağası asası (yanında, elinden kopuk dikiliyordu)
	Props.interactable(self, "aga", Vector3(1.4, 2.2, 1.4), _at(AGA_POS) + Vector3(0, 1.1, 0))
	hasan = Soldier.new(Color("b3262d"), "stand", "bork")
	hasan.set_meta("spk", "SPK_HASAN")
	# Kanatların süpürdüğü yerin dışında (kapı açılırken kanat ikizlerin içinden geçiyordu)
	hasan.position = _at(Vector3(-2.75, 0, GATE_Z - 0.4))
	add_child(hasan)
	huseyin = Soldier.new(Color("2f5fa8"), "stand", Soldier.huseyin_hat())
	huseyin.set_meta("spk", "SPK_HUSEYIN")
	huseyin.position = _at(Vector3(2.75, 0, GATE_Z - 0.4))
	add_child(huseyin)
	# Sıradakiler
	cameleer = Person.new({"coat": Color("a8804a"), "pants": Color("5a4028"), "hat": "turban", "beard": true, "robe": Color("a8804a"), "skin": Color("c89070")})
	cameleer.set_meta("spk", "SPK_CAMELEER")
	cameleer.position = _at(CAMEL_POS + Vector3(1.2, 0, 0.3))
	cameleer.look_target = player
	add_child(cameleer)
	_camel(_at(CAMEL_POS))
	Props.interactable(self, "cameleer", Vector3(1.2, 2.0, 1.2), cameleer.position + Vector3(0, 1.0, 0))
	dervish = Person.new({"coat": Color("efe6cf"), "pants": Color("e8e0cc"), "hat": "cook", "beard": true, "robe": Color("efe6cf"), "skin": Color("e0b08a")})
	dervish.set_meta("spk", "SPK_DERVISH")
	dervish.position = _at(DERVISH_POS)
	dervish.set_meta("no_turn", true)      # konuşurken de döner
	add_child(dervish)
	Props.interactable(self, "dervish", Vector3(1.2, 2.0, 1.2), dervish.position + Vector3(0, 1.0, 0))
	tailor = Person.new({"coat": Color("6a1a2a"), "pants": Color("2a2a30"), "hat": "plume", "mustache": true, "glasses": true, "skin": Color("e8b894")})
	tailor.set_meta("spk", "SPK_TAILOR")
	tailor.position = _at(TAILOR_POS)
	tailor.rotation.y = PI * 0.4
	tailor.look_target = player
	add_child(tailor)
	tailor.equip("rod")      # arşın (sarı çubuk yanında havada duruyordu)
	Props.interactable(self, "tailor", Vector3(1.2, 2.0, 1.2), tailor.position + Vector3(0, 1.0, 0))
	# Sıradakiler kıpırdar: ağırlık verir, kol kavuşturur, iç çeker, boynunu uzatıp öne bakar (eskiden kıpırtısız
	# dikiliyorlardı). Kapıdaki nöbetçiler de.
	Crowd.idle_vary([cameleer, tailor, hasan, huseyin], {"every": Vector2(2.0, 5.0),
		"emotes": ["nod", "arms_cross", "think", "sigh", "shrug", "lean"]})
	# Otağın içinde, perde arkasında: gölge
	fatih = Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true, "robe": Color("c8323a"),
		"hair": Color("2a1e14"), "skin": Color("e0b08a")})
	fatih.position = CampDay.OTAG_POS + Vector3(0, _gy(CampDay.OTAG_POS.z), 3.4)
	fatih.visible = false
	add_child(fatih)
	# Otağın girişinde koyu perde: gölge onun önünde belirir
	var cp := _at(CampDay.OTAG_POS + Vector3(0, 0, 7.05))
	if yeni:      # iki kanat, pileli perde (düz kutu levhaydı); kornişi yaldızlı sırık
		for s: float in [-1.0, 1.0]:
			OtagHall.pileli(self, cp + Vector3(s * 1.28, 0, 0.02), cp + Vector3(s * 0.02, 0, 0.02), cp.y + 0.03, cp.y + 3.3, "otag_tavan", Color(0.62, 0.42, 0.42),
				{"karo": 1.5, "dik": 2.2, "pile": 4.5, "derin": 0.06, "sark": 0.02, "aski": 6})
		preload("res://scripts/level/mutfak.gd").direkler(self, [[cp + Vector3(-1.45, 3.32, 0.03), cp + Vector3(1.45, 3.32, 0.03), 0.045]], Color("b8903a"), 3)
	else:
		Props.box(self, Vector3(2.4, 3.3, 0.06), cp + Vector3(0, 1.65, 0), Color("4a1418"))
		Props.box(self, Vector3(2.6, 0.2, 0.1), cp + Vector3(0, 3.3, 0.02), Color("d8b040"))


func _camel(pos: Vector3) -> void:
	# CANLI (kalite notu 32): deve canli_kit'ten (tek hörgüç, uzun kavisli boyun, yarık dudak, nasırlı diz); kutu yok.
	var c := Node3D.new()
	c.position = pos
	c.rotation.y = PI * 0.5
	add_child(c)
	# G30: gerçek deve modeli (HayvanModel: durma pozu, soluma, kuyruk; post rengi boyanır)
	if HayvanModel.var_mi("deve"):
		c.add_child(HayvanModel.yeni("deve", 1.78, {"renk": Color("c8a060"), "ortu": Color("b3262d")}))
		return
	var kit: Dictionary = preload("res://scripts/world/ist/canli_kit.gd").dugum("deve", {"renk": Color("c8a060"), "lod": 0, "takim": ["cul", "yular"], "cul_renk": Color("b3262d")})
	c.add_child(kit["root"])


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH10O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH10O_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	player.global_position = _at(START) + Vector3(0, 0.1, 0)
	player.face(_at(AGA_POS) + Vector3(0, 1.8, 0))
	_capture_mouse()
	if _envoy:
		_toren_kur()
	await hud.fade_to(0.0, 1.0)
	if _envoy:
		await _ceremony()
	else:
		var don := func() -> void: Crowd.look_at_event([cameleer, tailor, hasan, huseyin], aga, 3.5, 0.8)     # bağırınca sıra Ağa'ya döner
		if GameState.autotest:
			await _t("D10O_T_01")
			don.call()
			await _say("SPK_AGA", "D10O_A_SHOUT")
			await _t("D10O_T_02")
		phase = "free"
		Lore.scatter(self, "10")
		player.frozen = false
		_update_objective()
		if GameState.autotest:
			await _auto()
		else:
			# İlk sözler sıraya yürürken söylenir (on saniye yerinde bekliyordu)
			hud.say_chain([["SPK_TOLGA", "D10O_T_01"], ["SPK_AGA", "D10O_A_SHOUT", don], ["SPK_TOLGA", "D10O_T_02"]])
	while _outcome == "":
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	await _end_chapter()


func _update_objective() -> void:
	var head := tr("UI_OBJ10O") % [MAX_TRIES - _tries] if not _envoy else tr("UI_OBJ10O_ELCI")
	var hints := PackedStringArray()
	for q in _know:
		hints.append("✓ " + tr("UI_CH10O_KNOW_" + String(q).to_upper()))
	# Sıradaki üç kişi üçüncü sorunun cevabını bilir: konuşulmamış olanlar adlarıyla işaretli (hiçbir şey göstermiyordu)
	var names := {}
	for id in ["cameleer", "dervish", "tailor"]:
		names[id] = tr(SPEAKERS[id])
	var queue: Array = hud.spots(["cameleer", "dervish", "tailor"], func(id): return _talked.has(str(id)), names, 1.9)
	if _talked.size() >= 3:
		queue = []
	hud.set_objective(head + ("\n" + "   ".join(hints) if not hints.is_empty() else ""), hud.spot("aga"), 0.9, queue,
		tr("SPK_AGA") if not queue.is_empty() else "")


# ---------------------------------------------------------------- sıradakiler

## Eldeki eşyayı Ağa'ya doğrudan göstermek (sağ tık): menüdeki gösterimle aynı etki.
func _on_item_used(target: String, item: String) -> bool:
	if target != "aga" or _busy or phase != "free" or _shown.has(item):
		return false
	_busy = true
	player.frozen = true
	player.face(aga.global_position + Vector3(0, 1.7, 0))
	await _show_item(item)
	Lore.scatter(self, "10")
	player.frozen = false
	_busy = false
	return true


## Eşya Ağa'ya gösterilir (menüden de sağ tıkla da aynı): elde görünür, leblebi ve termos harcanır (sağ tık yolu
## harcamıyordu), Ağa tadar ya da bir yudum alır.
func _show_item(item: String) -> void:
	_shown[item] = true
	if item in ["chickpeas", "thermos"]:
		# Leblebi ve termos Ağa'nın eline geçer, o tadar ya da bir yudum alır (havadan yiyip içiyordu)
		await Handover.pass_to(self, player, aga, Handover.item_model(item))
	else:
		player.show_prop(item, 2.2)
		player.hand_gesture("show")
	await _say("SPK_AGA", "D10O_A_ITEM_" + item.to_upper())
	if item == "chickpeas":
		aga.emote("eat")
		GameState.spend("chickpeas", "aga_leb_10o")      # Ağa bir avuç ister ("Bir tane daha verir misin?")
	elif item == "thermos":
		aga.emote("sip")
		GameState.spend("thermos", "aga_tea_10o")
	if item in ["chickpeas", "thermos"]:
		await Handover.wait(self, 0.8)
		Handover.release(aga)
	Quests.menuden(hud, "aga", item)


func _queue_talk(who: String) -> void:
	if _busy:
		return
	_busy = true
	player.frozen = true
	var node := _npc(who)
	if "look_target" in node and node != dervish:
		node.set("look_target", player)      # Ağa'ya dönmüşse konuşacağı Tolga'ya döner (tur 2)
	# Deveci devenin başının yanında durur (başı devecinin başından 0,4 m ötede); Ağa'dan dönen oyuncu doğrudan yaklaşınca
	# devenin başı ikisinin arasına giriyordu (tam paket 10 =fail ×2'de 1: VISAUDIT meshhidden D10O_CAMELEER_1 by=deve bas).
	# Oyuncu devecinin önüne-sağına durur: devenin başı devecinin ardında kalır.
	var hedef := node.global_position
	var dur := 1.8
	if who == "cameleer":
		hedef = node.global_position + Vector3(1.0, 0.0, 1.5)
		dur = 0.0
	await Stage.walk_player(player, hedef, dur, node.global_position + Vector3(0, 1.4, 0), 3.0)   # sıradakiyle yanına gidip konuşulur
	player.face(node.global_position + Vector3(0, 1.4, 0))
	var up := who.to_upper()
	if _talked.has(who):
		await _say(SPEAKERS[who], "D10O_%s_2" % up)       # ikinci konuşmada yalnız bildiği (tanışma baştan oynamaz)
	else:
		_talked[who] = true
		await _say(SPEAKERS[who], "D10O_%s_1" % up)
		await _t("D10O_T_%s_ASK" % up)
		await _say(SPEAKERS[who], "D10O_%s_2" % up)
	for q in Q3_SOURCE:
		if Q3_SOURCE[q] == who:
			_know[q] = true
	_update_objective()
	Lore.scatter(self, "10")
	player.frozen = false
	_busy = false


# ---------------------------------------------------------------- üç soru

func _trial() -> void:
	if _busy or _outcome != "":
		return
	_busy = true
	player.frozen = true
	await Stage.walk_player(player, aga.global_position, 2.4, aga.global_position + Vector3(0, 1.7, 0), 3.0)   # Ağa'nın önüne gelinir (14 m öteden sınav olmasın)
	player.face(aga.global_position + Vector3(0, 1.7, 0))
	await _say("SPK_AGA", "D10O_A_INTRO" if _tries == 0 else "D10O_A_AGAIN")
	# Eşyalar önceden (elden) gösterildiyse de geçerlidir
	var skip_q1 := _shown.has("chickpeas")
	var skip_one := _shown.has("selfie")
	# Sorulardan önce eşya gösterilebilir
	while true:
		var keys: Array = ["UI_CH10O_READY"]
		var ids: Array = [""]
		for id in GameState.bag:
			if not _shown.has(id):
				keys.append(Items.name_key(id))
				ids.append(id)
		var auto_i := 0
		if GameState.autotest_variant == "selfie" and not _shown.has("selfie"):
			auto_i = ids.find("selfie")
		var c := await hud.choose(keys, 0.0, auto_i)
		if c <= 0:
			break
		var item: String = ids[c]
		await _show_item(item)
		if item == "chickpeas":
			skip_q1 = true
		elif item == "selfie":
			skip_one = true
	# Hüseyin'in başında Tolga'nın Haliç'ten çıkan yedek fesi (4a): fesli dostuna kefil olur, ilk soru atlanır
	var vouched := false
	if not skip_q1 and GameState.given_to("spare_fez") == "huseyin":
		if not _vouched:      # sonraki denemelerde kefillik yeniden kurulmaz, geçerli sayılır
			await _say("SPK_HUSEYIN", "D10O_HU_FEZ_VOUCH")
			await _say("SPK_AGA", "D10O_A_FEZ_VOUCH")
		skip_q1 = true
		vouched = true
		_vouched = true
		GameState.flags["fatih_name"] = true          # "Adı Tolga": Hüseyin adını kapı defterine söyledi
		GameState.flags["huseyin_vouched"] = true     # finalde İnsanların Akıbeti'nde ikizlerin bir adımı
	await _say("SPK_AGA", "D10O_A_BEGIN")
	_skipped = skip_q1 or skip_one
	_tur_idk = false
	var ok := true
	# 1. soru: Adın ne?
	if skip_q1:
		await _say("SPK_AGA", "D10O_A_Q1_SKIP_FEZ" if vouched else "D10O_A_Q1_SKIP")
	else:
		ok = await _question("D10O_A_Q1", ["UI_CH10O_Q1_A", "UI_CH10O_Q1_B", "UI_CH10O_Q1_C"], [true, true, false], ["D10O_A_Q1_OK", "D10O_A_Q1_OK2", "D10O_A_Q1_LIE"])
		if ok:
			GameState.flags["fatih_name"] = true      # adı kapı defterine yazıldı: Sultan onu adıyla çağırabilir
	# 2. soru: Buraya niye geldin?
	if ok:
		if skip_one:
			await _say("SPK_AGA", "D10O_A_Q2_SKIP")
		else:
			var keys := ["UI_CH10O_Q2_A", "UI_CH10O_Q2_B", "UI_CH10O_Q2_C"]
			var good := [true, true, false]
			var rep := ["D10O_A_Q2_OK", "D10O_A_Q3_IDK_AGAIN" if _said_idk else "D10O_A_Q2_OK2", "D10O_A_Q2_LIE"]
			if GameState.flags.get("letter_route", "") == "fatih":
				keys.append("UI_CH10O_Q2_D")
				good.append(true)
				rep.append("D10O_A_Q2_LETTER")
			ok = await _question("D10O_A_Q2", keys, good, rep)
			if _last_pick == 2:      # "Tarihi düzeltmeye." (süre dolunca da Paradoks yazılıyordu)
				GameState.paradox += 5
			elif _last_pick == 1:
				# "Açıkçası... bilmiyorum": Ağa "ilk kez biri 'bilmiyorum' dedi" der; dürüstlük Merak getirir (Q3'teki gibi, bir kez)
				_tur_idk = _said_idk
				if not _said_idk:
					GameState.flags["merak"] = int(GameState.flags.get("merak", 0)) + 1
				_said_idk = true
				GameState.flags["ch10_honest"] = true
	# 3. soru: saçma soru
	if ok:
		ok = await _q3_ask()
	if ok:
		await _pass()
	else:
		await _thrown()
	Lore.scatter(self, "10")
	player.frozen = false
	_busy = false


## Süreli soru. Süre dolarsa ya da yanlışsa false döner.
func _question(q_key: String, keys: Array, good: Array, replies: Array) -> bool:
	await _say("SPK_AGA", q_key)
	var pick := 0
	if GameState.autotest_variant == "fail" or (GameState.autotest_variant == "retry" and _tries == 0):
		pick = keys.size() - 1 if keys.size() == 3 else 2
	var c := await hud.choose(keys, Q_TIME, pick)
	_last_pick = c
	if c < 0:
		await _say("SPK_AGA", "D10O_A_TIMEOUT")
		return false
	await _say("SPK_AGA", replies[c])
	return good[c]


func _q3_ask() -> bool:
	var up := _q3.to_upper()
	await _say("SPK_AGA", "D10O_A_Q3_" + up)
	var keys := ["UI_CH10O_Q3_%s_A" % up, "UI_CH10O_Q3_%s_B" % up, "UI_CH10O_Q3_%s_C" % up, "UI_CH10O_Q3_IDK"]
	var pick := 0
	if GameState.autotest_variant == "honest":
		pick = 3
	var c := await hud.choose(keys, Q_TIME + 3.0, pick)
	match c:
		0:
			# Doğru cevap: sıradakilerden öğrenildiyse tam isabet, değilse şans
			if _know.has(_q3) or GameState.autotest:
				await _say("SPK_AGA", "D10O_A_Q3_OK")
			else:
				await _say("SPK_AGA", "D10O_A_Q3_LUCKY")
			return true
		1:
			aga.emote("shrug")
			await _say("SPK_AGA", "D10O_A_Q3_WRONG")
			return false
		2:
			# Soruyu soruyla karşılamak: Ağa'nın kafası karışır (köprü bekçisi göndermesi)
			await _say("SPK_AGA", "D10O_A_Q3_%s_TWIST" % up)
			await _t("D10O_T_TWIST")
			GameState.flags["ch10_twist"] = true
			return true
		3:
			if _tur_idk:
				aga.emote("sigh")
				await Handover.wait(self, 1.0)
			elif _said_idk:
				await _say("SPK_AGA", "D10O_A_Q3_IDK_AGAIN")      # ikinci "bilmiyorum": "ilk kez" denmez, Merak bir kez
			else:
				await _say("SPK_AGA", "D10O_A_Q3_IDK")
				GameState.flags["merak"] = int(GameState.flags.get("merak", 0)) + 1
			GameState.flags["ch10_honest"] = true
			return true
	await _say("SPK_AGA", "D10O_A_TIMEOUT")
	return false


## Yanlış cevap: Hasan ile Hüseyin seni kaldırıp birkaç adım geri koyar.
func _thrown() -> void:
	_tries += 1
	GameState.flags["ch10_tries"] = _tries
	# Koltuk altlarından kaldırılır: görüş yükselir, nöbetçiler kollarını uzatır
	# Nöbetçiler Tolga'nın iki yanına gelir, koltuk altlarından kavrar (yerlerinden kıpırdamadan "kaldırıyorlardı")
	# Kapıdaki yerleri kavramadan ÖNCE alınır: sonra alınınca Tolga'nın durduğu yerin yanına dönüyorlardı; ikinci denemede
	# Tolga aynı yere gelince nöbetçi gözünün dibinde kalıp Ağa'yı örtüyordu (VISAUDIT personhidden, 0.99.125 tam paket)
	var homes: Array[Vector3] = [hasan.global_position, huseyin.global_position]
	var reach := create_tween().set_parallel(true)
	for g_i in 2:
		var gg: Node3D = hasan if g_i == 0 else huseyin
		var side_p := player.global_position + player.global_transform.basis.x * (-0.75 if g_i == 0 else 0.75)
		side_p.y = gg.global_position.y
		reach.tween_property(gg, "global_position", side_p, 0.05 if GameState.autotest else 0.5)
	await reach.finished
	player.sit_view(true, 0.35)
	for g in [hasan, huseyin]:
		g.emote("offer2")
	await _say("SPK_HASAN", "D10O_G_LIFT")
	await _say("SPK_HUSEYIN", "D10O_G_LIFT2")
	player.sit_view(false)
	player.shake(0.3)
	var from := player.global_position
	var to := _at(Vector3(0.4, 0, GATE_Z + 6.5)) + Vector3(0, 0.1, 0)
	# Nöbetçiler Tolga'yla birlikte yürür: iki yanında taşır, sonra kapıdaki yerine döner
	var carry := 0.9 if not GameState.autotest else 0.05
	for g_i in 2:
		var g: Node3D = hasan if g_i == 0 else huseyin
		var side := -1.0 if g_i == 0 else 1.0
		var home := homes[g_i]
		var gtw := create_tween()
		gtw.tween_interval(0.3)
		gtw.tween_property(g, "global_position", Vector3(to.x + side * 1.1, g.global_position.y, to.z), carry)
		gtw.tween_property(g, "global_position", home, 0.8 if not GameState.autotest else 0.05)
	var tw := create_tween()
	tw.tween_property(player, "global_position", from + Vector3(0, 0.7, 0), 0.3)
	tw.tween_property(player, "global_position", to + Vector3(0, 0.7, 0), 0.9 if not GameState.autotest else 0.05)
	tw.tween_property(player, "global_position", to, 0.25)
	await tw.finished
	player.face(_at(AGA_POS) + Vector3(0, 1.8, 0))
	await _say("SPK_AGA", "D10O_A_NEXT")
	if _tries >= MAX_TRIES:
		await _fail()
		return
	_update_objective()        # kalan deneme replikten önce düşer (bir adım geride kalıyordu)
	await _t("D10O_T_THROWN_%d" % _tries)


func _pass() -> void:
	hud.set_objective("")      # kapı geçildi: "üç soruyu geç" hedefi artık geçerli değil
	GameState.flags["ch10_skipped"] = _skipped      # 12: "üç soruya da düzgün cevap verdi" denmez
	await _say("SPK_AGA", "D10O_A_PASS_SKIP" if _skipped else "D10O_A_PASS")      # soru atlandıysa "üç soru, üç cevap" denmez
	_aga_cekil()
	_golge_kur()
	await _open_gate()
	await _kapidan_gir()
	await _inside()
	_outcome = "10O.1"


## Ağa yolun ortasından çekilir
func _aga_cekil() -> void:
	create_tween().tween_property(aga, "position", _at(AGA_POS + Vector3(-1.4, 0, 0.3)), 0.6 if not GameState.autotest else 0.05)


## Otağın perdesinin önündeki gölge: kapı kapalıyken yerini alır, kanatlar açılınca görünür
func _golge_kur() -> void:
	if fatih.visible:
		return
	fatih.visible = true
	fatih.position = _at(CampDay.OTAG_POS + Vector3(0, 0, 7.4))
	Person.make_hologram(fatih, Color(0.1, 0.05, 0.05, 0.75))


## Açık kapıdan oyuncu kendisi girer (kararıp perdenin önüne konuyordu)
func _kapidan_gir() -> void:
	var esik := _at(Vector3(0, 0, GATE_Z - 0.3))
	if GameState.autotest:
		await Stage.walk_player(player, esik, 0.0, fatih.global_position + Vector3(0, 1.5, 0), 3.0)
		return
	hud.set_objective(tr("UI_OBJ10O_ICERI"), esik + Vector3(0, 0.2, 0), 1.4)
	player.frozen = false
	while player.global_position.z > GATE_Z - 0.1 or absf(player.global_position.x) > 1.9:
		await get_tree().process_frame
	player.frozen = true
	hud.set_objective("")


## Kadri'nin elindeki tepsi (bakır tepsi, iki tabak)
func _tepsi_ver(kadri: Person) -> Node3D:
	var tray := Node3D.new()
	Props.cyl(tray, 0.26, 0.02, Vector3.ZERO, Color("b0703a"), Vector3.ZERO, 18)
	for x in [-0.1, 0.1]:
		Props.cyl(tray, 0.07, 0.015, Vector3(x, 0.02, 0), Color("e8e2d4"), Vector3.ZERO, 12)
	EsyaModel.kase_tepsisi(tray, 0.24, ["corba_kasesi", "corba_kasesi"])
	Props.strip_outlines(tray)
	kadri.hold_item(tray, false, false)
	return tray


## Tepsi Kadri'nin elinden Tolga'nın eline geçer, elinde kalır
func _take_tray(kadri: Person, tray: Node3D) -> void:
	if tray == null or Handover.instant():
		return
	await Handover.wait(self, 0.3)
	var gt := tray.global_transform
	tray.get_parent().remove_child(tray)
	kadri.release_item()
	player.hold_model(tray)
	tray.global_transform = gt
	tray.scale = Vector3.ONE * 0.6
	var tw := create_tween()
	tw.tween_property(tray, "position", Vector3(0.0, -0.26, -0.5), 0.45).set_trans(Tween.TRANS_SINE)
	tw.parallel().tween_property(tray, "rotation", Vector3(0.5, 0, 0), 0.45)
	await tw.finished


## Üç deneme de başarısız: Kadri gelir, mutfağa götürür (Bölüm 12'ye Yol A gibi).
func _fail() -> void:
	hud.set_objective("")      # "üç soruyu geç" Kadri konuşurken ekranda kalıyordu
	# Kadri Tolga'nın arkasından, kalabalığın içinden elinde tepsiyle gelir (karartılıp yanına konuyordu, elinde satır vardı)
	var kadri: Person = day.kadri
	kadri.set_activity("")          # satır tezgâhta kalır
	kadri.look_target = player
	kadri.discount_move(_at(Vector3(3.6, 0, GATE_Z + 17.0)) - kadri.position)
	kadri.position = _at(Vector3(3.6, 0, GATE_Z + 17.0))
	var tray: Node3D = null if Handover.instant() else _tepsi_ver(kadri)
	if Stage.fast():
		kadri.position = _at(Vector3(1.6, 0, GATE_Z + 7.9))
	else:
		kadri.set_meta("no_audit", true)
		var w := Walker.go(kadri, _at(Vector3(1.6, 0, GATE_Z + 8.1)), 2.6)
		await get_tree().create_timer(0.9, false).timeout
		player.face(kadri.global_position + Vector3(0, 1.5, 0))
		await w.arrived
	player.face(kadri.global_position + Vector3(0, 1.5, 0))     # "Sen! Fesli!": arkadan bağırıyordu, kadrajda değildi
	await _say("SPK_KADRI", "D10O_K_COME")
	await _take_tray(kadri, tray)  # "tepsiyi sen taşıyacaksın": tepsi Kadri'nin elinden Tolga'ya geçer
	await _t("D10O_T_KITCHEN")
	await _say("SPK_AGA", "D10O_A_BYE")
	_outcome = "10O.2"


## İkizler elçiyi selamlamak için aynı anda öne atılır, omuz omuza çarpışır, geri sekip toparlanır.
func _twins_bump() -> void:
	if not (is_instance_valid(hasan) and is_instance_valid(huseyin)) or Stage.fast():
		return
	var a0 := hasan.global_position
	var b0 := huseyin.global_position
	var mid := (a0 + b0) / 2.0
	var tw := create_tween().set_parallel()
	tw.tween_property(hasan, "global_position", a0.lerp(mid, 0.86), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(huseyin, "global_position", b0.lerp(mid, 0.86), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(func():
		Audio.sfx("kick_metal", -12.0, 0.8)
		hasan.emote("surprise")
		huseyin.emote("surprise"))
	tw.chain().tween_property(hasan, "global_position", a0, 0.45).set_trans(Tween.TRANS_BACK)
	tw.parallel().tween_property(huseyin, "global_position", b0, 0.45).set_trans(Tween.TRANS_BACK)


## Tören: kapının iki yanında dalgalanan sancaklar (replik "davullar, bayraklar" diyor)
func _toren_kur() -> void:
	for s in [-1.0, 1.0]:
		var bd := Dressing.new(100 + int(s))
		bd.sancak(_at(Vector3(s * 3.4, 0, GATE_Z + 2.6)), 3.6, 1.3, 0.9, Color("b3262d"))
		bd.build(self)


## Bizans'tan mektupla gelen: resmî elçi töreni; Ağa üçüncü soru için arkandan koşar. Oyuncu kapıya da kapıdan içeri de
## kendisi yürür; yolda sıradakilerle konuşup üçüncü sorunun cevabını öğrenebilir (bütün bölümü durup izliyordu)
func _ceremony() -> void:
	hud.set_objective("")
	Audio.sfx("drum_boom", -4.0)
	await _t("D10O_T_ENVOY")
	phase = "free"
	Lore.scatter(self, "10")
	player.frozen = false
	_update_objective()
	if GameState.autotest:
		_elci_geldi = true
	while not _elci_geldi and (player.global_position.z > GATE_Z + 6.2 or absf(player.global_position.x) > 7.0 or _busy):
		await get_tree().process_frame
	phase = "toren"
	hud.set_prompt("")
	hud.set_objective("")
	Audio.sfx("drum_boom", -4.0)
	_twins_bump()          # "(Hasan ile Hüseyin birbirine çarpar)": ikisi aynı anda selama koşup çarpışır
	hasan.set_meta("afar", true)      # kapıdan bütün kervana bağırır
	_aga_cekil()
	_golge_kur()
	_open_gate()
	await _say("SPK_HASAN", "D10O_G_ENVOY")
	hasan.remove_meta("afar")
	await _kapidan_gir()
	player.frozen = true
	var fast := GameState.autotest
	aga.look_target = player
	GameState.flags["ch10_envoy"] = true       # Bölüm 12: "üç soruya da cevap verdi" denmez (yalnız üçüncü soruldu)
	# "(Arkandan koşarak)": Ağa kapıdan içeri, Tolga'nın yanına koşar (yerinde duruyordu)
	var run_to := player.global_position + Vector3(-1.2, 0, 1.6)
	run_to.y = aga.global_position.y
	var rt := create_tween()
	rt.tween_property(aga, "global_position", run_to, 0.05 if fast else clampf(aga.global_position.distance_to(run_to) / 4.5, 0.4, 2.0))
	player.face(run_to + Vector3(0, 1.7, 0))
	await _say("SPK_AGA", "D10O_A_CHASE")
	player.face(aga.global_position + Vector3(0, 1.7, 0))
	var ok := await _q3_ask()
	if not ok:
		await _say("SPK_AGA", "D10O_A_ENVOY_WRONG")
	await _inside()
	_outcome = "10O.1"


func _open_gate() -> void:
	Audio.sfx("wood_creak", -6.0, 0.9)        # ağır kapı kanatları
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_gate_l, "rotation:y", -1.5, 1.2 if not GameState.autotest else 0.05)
	tw.tween_property(_gate_r, "rotation:y", 1.5, 1.2 if not GameState.autotest else 0.05)
	await tw.finished


## Kapının ardı: otağın perdesi, ardında bir gölge. "Yarın."
func _inside() -> void:
	hud.set_objective("")
	player.frozen = true
	_golge_kur()
	player.face(fatih.global_position + Vector3(0, 1.5, 0))
	await Handover.wait(self, 0.6)
	# "İki arşın" yalnız terziden öğrenildiyse ya da sorulduysa bilinir
	# "Yarın.": Fatih'in sözü Tolga'nın sorusuna cevap (sorusuz kalıyordu). Kapının ardında oyuncu serbesttir, perdeye yaklaşabilir
	await preload("res://scripts/ui/serbest_soz.gd").soyle(self, fatih, [["SPK_TOLGA", "D10O_T_INSIDE" if _know.has("kavuk") or _q3 == "kavuk" else "D10O_T_INSIDE_PLAIN"],
		["SPK_TOLGA", "D10O_T_ASK_WHEN"], ["SPK_FATIH", "D10O_F_TOMORROW"], ["SPK_TOLGA", "D10O_T_END"]], 16.0)


# ---------------------------------------------------------------- otomatik test

func _auto() -> void:
	match GameState.autotest_variant:
		"fail":
			for i in MAX_TRIES:
				if _outcome == "":
					await _trial()
		"retry":
			await _trial()
			await _queue_talk("cameleer")
			await _trial()
		_:
			await _queue_talk("cameleer")
			await _trial()


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	phase = "done"
	player.frozen = true
	hud.set_objective("")
	GameState.set_outcome(10, _outcome)
	await hud.fade_to(1.0, 0.8)
	var chart := _make_chart()
	var result := await hud.show_flowchart(chart, true)
	Engine.time_scale = 1.0
	if GameState.autotest and GameState.autotest_variant == "next":
		print("AUTOTEST chapter=10 -> 11 outcome=%s" % _outcome)
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file("res://scenes/chapter11.tscn")
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene("res://scenes/chapter11.tscn")
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW10O_TITLE")
	c.nodes = [
		{"id": "queue", "key": "FLOW10O_QUEUE", "pos": Vector2(0.3, 0.15)},
		{"id": "envoy", "key": "FLOW10O_ENVOY", "pos": Vector2(0.75, 0.15)},
		{"id": "q", "key": "FLOW10O_QUESTIONS", "pos": Vector2(0.3, 0.32)},
		{"id": "honest", "key": "FLOW10O_HONEST", "pos": Vector2(0.62, 0.42)},
		{"id": "10O.1", "key": "FLOW_10O_1", "pos": Vector2(0.3, 0.56), "outcome": true},
		{"id": "10O.2", "key": "FLOW_10O_2", "pos": Vector2(0.1, 0.72), "outcome": true},
	]
	c.edges = [["queue", "q"], ["q", "10O.1"], ["q", "10O.2"], ["q", "honest"], ["envoy", "10O.1"], ["honest", "10O.1"]]
	c.taken["envoy" if _envoy else "queue"] = true
	if not _envoy:
		c.taken["q"] = true
	if GameState.flags.get("ch10_honest", false):
		c.taken["honest"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH10O_STATS") % [_tries, int(GameState.flags.get("merak", 0)), GameState.paradox],
		tr("UI_FLOW_LEGEND"),
		tr("UI_FLOW10_NEXT"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	var p := ""
	if not _busy and phase == "free" and SPEAKERS.has(id) and id != "guards":
		p = tr("UI_PROMPT3_TALK") % tr(SPEAKERS[id])
	elif not _busy and phase == "free" and ORDUGAH.has(id):
		p = tr("UI_PROMPT3_TALK") % tr(ORDUGAH[id][0])
	elif not _busy and phase == "free" and id in ["goat", "cannon", "letter"]:
		p = tr("UI_PROMPT3_LOOK")
	hud.set_prompt(p)


## Ordugâhtakiler: kısa cevap verirler (E'ye hiç cevap yoktu, istem de çıkmıyordu)
const ORDUGAH := {"kadri": ["SPK_KADRI", "D9_KADRI_BUSY"], "lutfi": ["SPK_LUTFI", "D9_LUTFI_BUSY"], "urban": ["SPK_URBAN", "D9_URBAN_BUSY"],
	"candarli": ["SPK_CANDARLI", "D9_C_NOBODY_GONE"]}


func _on_interact(id: String) -> void:
	if _busy or phase != "free":
		return
	if ORDUGAH.has(id):
		var kim: Person = {"kadri": day.kadri, "lutfi": day.lutfi, "urban": day.urban, "candarli": day.candarli}[id]
		if is_instance_valid(kim):
			kim.look_target = player
		hud.bark(ORDUGAH[id][0], ORDUGAH[id][1], 4.0)
	match id:
		"cannon":
			hud.bark("SPK_TOLGA", "D6A_T_CANNON", 3.5)
		"letter":
			hud.bark("SPK_SOLDIER", GameState.letter_reply_key(), 3.5)
		"aga":
			if _envoy:
				_elci_geldi = true
			else:
				_trial()
		"cameleer", "dervish", "tailor":
			_queue_talk(id)
		"goat":
			hud.bark("SPK_TOLGA", "D9_T_GOAT" if GameState.flags.get("goat_caught", false) else "D9_T_GOAT_PLAIN", 2.5)
	_on_focus(player.focus_id)


# ================================================================ yardımcılar

func _npc(who: String) -> Node3D:
	match who:
		"aga": return aga
		"cameleer": return cameleer
		"dervish": return dervish
		"tailor": return tailor
	return null


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


func _say(speaker: String, key: String) -> void:
	var who: Person = null
	for k in SPEAKERS:
		if SPEAKERS[k] == speaker:
			who = _npc(k) as Person
	if speaker == "SPK_FATIH":
		who = fatih
	if speaker == "SPK_KADRI":
		who = day.kadri
	if who:
		who.talking = true
	await hud.say(speaker, key)
	if who and is_instance_valid(who):
		who.talking = false


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var expected: String = {"": "10O.1", "fail": "10O.2", "honest": "10O.1", "selfie": "10O.1", "byz": "10O.1",
		"retry": "10O.1", "next": "10O.1", "fez": "10O.1"}[GameState.autotest_variant]
	var ok := _outcome == expected
	match GameState.autotest_variant:
		"honest":
			ok = ok and GameState.flags.get("ch10_honest", false)
		"selfie":
			ok = ok and _shown.has("selfie")
		"retry":
			ok = ok and _tries == 1
		"fail":
			ok = ok and _tries == MAX_TRIES
		"byz":
			ok = ok and _envoy
		"fez":
			ok = ok and _vouched and huseyin.hat == "fez" and GameState.flags.get("huseyin_vouched", false)
	if GameState.chapter_outcomes.get(10, "") != _outcome:
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=10 variant=%s outcome=%s tries=%d envoy=%s merak=%d" % [
		"PASS" if ok else "FAIL", GameState.autotest_variant, _outcome, _tries, str(_envoy), int(GameState.flags.get("merak", 0))])
	get_tree().quit(0 if ok else 1)


# ================================================================ ekran görüntüleri

func _shot(file_name: String) -> void:
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(GameState.shots_dir.path_join(file_name))
	print("shot: ", file_name)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	await get_tree().create_timer(0.8, false).timeout
	phase = "free"
	_update_objective()
	dervish.position = _at(DERVISH_POS + Vector3(1.4, 0, -1.0))
	player.global_position = _at(Vector3(-0.4, 0, -40.0)) + Vector3(0, 0.1, 0)
	player.face(_at(AGA_POS) + Vector3(0, 1.6, 0))
	hud.bark("SPK_AGA", "D10O_A_SHOUT", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c10_01_kapi.png")
	player.global_position = _at(CAMEL_POS + Vector3(2.4, 0, 2.6)) + Vector3(0, 0.1, 0)
	player.face(cameleer.global_position + Vector3(0, 1.4, 0))
	cameleer.talking = true
	hud.bark("SPK_CAMELEER", "D10O_CAMELEER_2", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c10_02_deveci.png")
	cameleer.talking = false
	player.global_position = _at(Vector3(0.6, 0, GATE_Z + 4.2)) + Vector3(0, 0.1, 0)
	player.face(aga.global_position + Vector3(0, 1.5, 0))
	aga.talking = true
	hud.bark("SPK_AGA", "D10O_A_Q3_CAMEL", 30.0)
	hud.choose(["UI_CH10O_Q3_CAMEL_A", "UI_CH10O_Q3_CAMEL_B", "UI_CH10O_Q3_CAMEL_C", "UI_CH10O_Q3_IDK"], 9.0, 0)
	await get_tree().create_timer(0.8, false).timeout
	await _shot("c10_03_soru.png")
	hud.choose_cancel()
	aga.talking = false
	_gate_l.rotation.y = -1.5
	_gate_r.rotation.y = 1.5
	var p := _at(CampDay.OTAG_POS + Vector3(0, 0, 9.2)) + Vector3(0, 0.1, 0)
	player.global_position = p
	player.face(fatih.global_position + Vector3(0, 1.5, 0))
	fatih.visible = true
	fatih.position = _at(CampDay.OTAG_POS + Vector3(0, 0, 7.4))
	Person.make_hologram(fatih, Color(0.1, 0.05, 0.05, 0.75))
	hud.set_objective("")
	hud.bark("SPK_FATIH", "D10O_F_TOMORROW", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c10_04_otag.png")
	get_tree().quit()
