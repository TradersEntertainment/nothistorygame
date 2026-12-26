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

## Kapı otağın perdesinden 4,75 m önde: ardında gerçek bir avlu var (1,25 m'ydi, "içeri gir" eşikte bitiyordu)
const GATE_Z := -49.0
const AGA_POS := Vector3(0.0, 0.0, -47.7)
const START := Vector3(0.3, 0.0, -33.5)
const CAMEL_POS := Vector3(-4.35, 0.0, -44.0)
const HASAN_EV := Vector3(-2.75, 0.0, GATE_Z - 0.4)
const HUSEYIN_EV := Vector3(2.75, 0.0, GATE_Z - 0.4)
## Kuyruk: yolun solunda, Ağa'dan geriye tek sıra. Yürüyüş hattı (|x| < 1,3) açık
const SIRA_X := -1.9
const SIRA_ARA := 1.5
const FATIH_POS := Vector3(0.0, 0.0, -55.72)      # otağın girişinde, perdenin ardında: kandil gölgesini perdeye vurur
const TEPSI_POS := Vector3(-8.8, 0.0, -6.9)      # mutfağın doğu yanındaki fıçı: kapıdan gelenle arasına çadır direği ve gergi ipi girmez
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
var arzucu: Person                  # elinde dilekçe, kuyruğun ilki: sınavın sonucu önce onun başına gelir
var _sira: Array[Person] = []       # kuyruk, baştan sona
var _konusulan: Person              # oyuncunun konuştuğu: sıra ilerlerken yerinde kalır
var _sinavda: Person                # Ağa'nın önündeki (sıradan biri)
var _aga_mesgul := false
var _ikiz_yolda := false            # ikizler yürüyor ya da birini taşıyor
var _gecti := {}                    # geçilmiş sorular ikinci denemede baştan sorulmaz
var _sorulan := {}                  # çıkmış üçüncü sorular
var _sabir_no := 0
var _tepsi: Node3D
var _tepsi_alindi := false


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
	_tepsi_tut(delta)


## Sıra beklemeden kapıya yanaşana ikizler döner, Ağa'yı gösterir; Ağa bağırır
func _kapi_bekcisi(delta: float) -> void:
	_bekci_t -= delta
	if phase != "free" or _busy or _envoy or _bekci_t > 0.0 or player == null or get_tree().paused or _ikiz_yolda or _aga_mesgul:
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
	preload("res://scripts/level/el_yazi.gd").tabela(self, tr("UI_CH10O_GATE_SIGN"), o + Vector3(0, 4.26, 0.172), 34, Color("ecc85a"), Vector3.ZERO, 2.7)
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
		var boy: float = gz - (CampDay.OTAG_POS.z + 1.6)
		var sb := Props.solid(self, Vector3(0.2, 2.0, boy), Vector3(s * 6.9, gy + 1.0, gz - boy * 0.5), Color.WHITE)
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
	if s > 0:      # binişme çıtası: kapalı kanatların arasındaki 10 cm'lik aralıktan avlu görünüyordu
		l.append([Vector3(0.15, 3.36, 0.045), Vector3(-s * 2.05, 1.75, 0.058), Color("5e4028")])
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
	# Avlu: kapıdan perdeye uzanan halı (Fatih'in durduğu yer)
	var av := mk.hali(self, _at(Vector3(0, 0, -52.7)) + Vector3(0, 0.012, 0), 90.0, Vector2(2.9, 1.6))
	if av:
		av.basis = Basis(Vector3.RIGHT, -atan((_gy(-51.4) - _gy(-54.0)) / 2.6)) * av.basis
	# Devecinin indirdiği yük devenin ardında, samanı ve suyu başının yanında
	for q: Array in [[Vector3(-5.6, 0, -46.5), Vector3(0.66, 0.56, 0.56), 20.0, Color(0.95, 0.88, 0.74)], [Vector3(-6.05, 0, -45.8), Vector3(0.6, 0.5, 0.54), 100.0, Color(0.84, 0.76, 0.62)],
			[Vector3(-5.3, 0, -45.75), Vector3(0.56, 0.48, 0.5), 60.0, Color(0.9, 0.8, 0.66)]]:
		mk.cuval(self, _at(q[0]), q[1], q[2], q[3])
	GModel.koy(self, "saman_yigini2", _at(Vector3(-3.95, 0, -42.35)) - Vector3(0, 0.04, 0), 30.0, GModel.gercek_hedef("saman_yigini2", {"kat": "bitki", "carpan": 0.42}))
	mk.kova(self, _at(Vector3(-3.05, 0, -43.05)), 0.16, 0.28, Color("5f7476"))
	# Terzi: sandığının üstünde dürülü kumaşlar
	var ts := _at(Vector3(-4.25, 0, -40.0))      # tuğun kuyruğu sandığa değmesin
	mk.sandik(self, ts, Vector3(0.95, 0.46, 0.52), 24.0)
	for i in 5:
		var kat := 1 if i > 2 else 0
		var yn := Basis(Vector3.UP, deg_to_rad(24.0 + (i % 3 - 1) * 3.0)) * Vector3(0.41 - 0.025 * (i % 2), 0, 0)
		var o := ts + Basis(Vector3.UP, deg_to_rad(24.0)) * Vector3(0.02 * i - 0.04, 0.53 + kat * 0.125, (i % 3 - 1) * 0.15 + kat * 0.075)
		mk.coklu(self, "esya/el/esya_hasir_rulo", [mk.direk(o - yn, o + yn, 0.07, i * 1.1)],
			{"ton": [Color(0.75, 0.2, 0.18), Color(0.24, 0.36, 0.62), Color(0.85, 0.7, 0.3), Color(0.25, 0.5, 0.34), Color(0.6, 0.24, 0.42)][i]})


## Bölüm 9'da aynı kapıda duranlar: askıda kırmızı tören kaftanı ve ikizlerin mızrakları. Burada ikisi de insan taşır, tepsi
## tutar: mızraklar yerlerinin yanında toprağa dikili bekler
func _nobet_yeri() -> void:
	const MK := preload("res://scripts/level/mutfak.gd")
	for s: float in [-1.0, 1.0]:
		var sp := Node3D.new()
		sp.name = "NobetMizragi"
		add_child(sp)
		sp.position = _at(Vector3(s * 3.4, 0, GATE_Z - 0.75)) + Vector3(0, 0.28, 0)
		sp.rotation_degrees = Vector3(-3.0, 0, -s * 2.5)
		Blades.mizrak(sp, -0.4, 2.7, 0.025)
	var k := Node3D.new()
	k.name = "TorenKaftani"
	add_child(k)
	k.position = _at(Vector3(4.3, 0, GATE_Z - 0.6))
	k.rotation.y = -0.3
	MK.direkler(k, [[Vector3(-0.42, -0.05, -0.16), Vector3(0, 1.0, 0), 0.026], [Vector3(0.42, -0.05, -0.16), Vector3(0, 1.0, 0), 0.026], [Vector3(0, -0.05, 0.34), Vector3(0, 1.0, 0.0), 0.026],
		[Vector3(0, 0.96, 0), Vector3(0, 1.93, 0), 0.028], [Vector3(-0.36, 1.78, 0), Vector3(0.36, 1.79, 0), 0.02]], Color("5a3a22"), 17)
	var kr := preload("res://scripts/level/buro_koridor.gd")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	kr._giysi(st, {"yer": Vector3(0, 1.86, 0), "yaw": 0.0, "renk": Color(0.56, 0.05, 0.055), "sus": Color(0.68, 0.42, 0.13), "boy": 1.52, "etek": 0.36, "kol": 0.86, "agiz": 0.1, "faz": 1.3})
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Kaftan"
	mi.mesh = st.commit()
	# Kumaş malzemesi arka yüzü karartır; giysi ağının dışı ters sarılı: kaftan siyaha dönüyordu (9'daki gibi)
	var mal := kr._kumas_mal().duplicate() as ShaderMaterial
	var sh := Shader.new()
	sh.code = mal.shader.code.replace("if (!FRONT_FACING) c *= 0.35;", "")
	mal.shader = sh
	mi.material_override = mal
	k.add_child(mi)
	MK.kati(self, Vector3(0.8, 1.8, 0.5), k.position + Vector3(0, 0.9, 0))


## Kapının içinden, sıranın önünden ve yolun ortasından her gün yüzlerce kişi geçer: yer örtüsü (dal yığını, çalı, taş)
## buralarda bitmez. Kapının tam eşiğinde bir kucak dal duruyordu, ikizler onun içinde nöbet tutuyordu
func _yol_ac() -> void:
	for o: Node in day.find_children("ZeminOrtu", "", true, false):
		var ayar := o.get("ayar") as Dictionary
		var eski: Callable = ayar.get("tut", Callable())
		var gx := (o as Node3D).global_transform
		ayar["tut"] = func(x: float, z: float) -> bool:
			var g := gx * Vector3(x, 0, z)
			if absf(g.x) < (2.8 if g.z < GATE_Z + 7.0 else 1.5) and g.z > -58.0 and g.z < -12.0:
				return false
			return not eski.is_valid() or bool(eski.call(x, z))
		(o.get("_hucre") as Dictionary).clear()      # 9'dan kalan ordugâhta hücreler kurulmuş olabilir
		o.set("_merkez", Vector2i(1 << 30, 0))


func _build_gate() -> void:
	_yol_ac()
	var gz := GATE_Z - 1.2
	var gy := _gy(gz)
	var yeni := MekanDoku.var_mi("otag_kumas") and EsyaModel.var_mi("esya_kalas")
	if yeni:
		_kapi_yeni(gz, gy)
		_kapi_onu()
		_nobet_yeri()
	# Ahşap kapı çerçevesi, sancaklar, kapı kanatları
	for s in ([] if yeni else [-1, 1]):
		Props.cyl(self, 0.18, 4.4, Vector3(s * 2.2, gy + 2.2, gz), Color("6a4028"), Vector3.ZERO, 8)
		Props.ball(self, 0.26, Vector3(s * 2.2, gy + 4.5, gz), Color("d8b040"), Vector3.ONE, 8)
		preload("res://scripts/world/ist/kumas.gd").bayrak(self, Vector3(s * 2.2, gy + 4.05, gz + 0.12), Vector3.BACK, 0.9, 1.5, Color("b3262d"), [], 8, "Sancak", 0.25)
	if not yeni:
		Props.box(self, Vector3(4.8, 0.4, 0.3), Vector3(0, gy + 4.2, gz), Color("8a2b22"))
		preload("res://scripts/level/el_yazi.gd").tabela(self, tr("UI_CH10O_GATE_SIGN"), Vector3(0, gy + 4.2, gz + 0.17), 34, Color("d8b040"), Vector3.ZERO, 3.6)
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
	hasan.position = _at(HASAN_EV)
	add_child(hasan)
	huseyin = Soldier.new(Color("2f5fa8"), "stand", Soldier.huseyin_hat())
	huseyin.set_meta("spk", "SPK_HUSEYIN")
	huseyin.position = _at(HUSEYIN_EV)
	add_child(huseyin)
	# Sıradakiler: Ağa'ya doğru tek sıra, yüzleri kapıya. E alanı kişiyle birlikte yürür
	arzucu = Person.new({"coat": Color("5a6a3a"), "pants": Color("4a3a28"), "hat": "turban", "mustache": true, "robe": Color("6a7a4a"), "skin": Color("d0a080")})
	arzucu.set_meta("gderi_tip", "osm_esnaf")
	cameleer = Person.new({"coat": Color("a8804a"), "pants": Color("5a4028"), "hat": "turban", "beard": true, "robe": Color("a8804a"), "skin": Color("c89070")})
	cameleer.set_meta("spk", "SPK_CAMELEER")
	tailor = Person.new({"coat": Color("6a1a2a"), "pants": Color("2a2a30"), "hat": "plume", "mustache": true, "glasses": true, "skin": Color("e8b894")})
	tailor.set_meta("spk", "SPK_TAILOR")
	dervish = Person.new({"coat": Color("efe6cf"), "pants": Color("e8e0cc"), "hat": "cook", "beard": true, "robe": Color("efe6cf"), "skin": Color("e0b08a")})
	dervish.set_meta("spk", "SPK_DERVISH")
	dervish.set_meta("no_turn", true)      # konuşurken de döner
	_sira = [arzucu, cameleer, tailor, dervish]
	if GameState.autotest or GameState.shots_dir != "":      # örnek sınav testte oynanmaz: sıra onun bittiği hâlde
		_sira = [cameleer, tailor, dervish, arzucu]
	for i in _sira.size():
		var k := _sira[i]
		k.position = _yuva(i)
		k.rotation.y = PI
		if k != dervish:
			k.look_target = aga
		add_child(k)
	for q: Array in [["cameleer", cameleer], ["tailor", tailor], ["dervish", dervish]]:
		Props.interactable(q[1], q[0], Vector3(1.2, 2.0, 1.2), Vector3(0, 1.0, 0))
	_camel(_at(CAMEL_POS))
	arzucu.hold_item(Handover.letter_model(), false, false)      # dilekçesi
	tailor.equip("rod")      # arşın (sarı çubuk yanında havada duruyordu)
	# Sıradakiler kıpırdar: ağırlık verir, kol kavuşturur, iç çeker, boynunu uzatıp öne bakar (eskiden kıpırtısız
	# dikiliyorlardı). Kapıdaki nöbetçiler de.
	Crowd.idle_vary([cameleer, tailor, hasan, huseyin], {"every": Vector2(2.0, 5.0),
		"emotes": ["nod", "arms_cross", "think", "sigh", "shrug", "lean"]})
	# Otağın girişinde, perdenin ardında Fatih (kapı açılana dek görünmez), perdenin önünde iki solağı
	fatih = Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true, "robe": Color("c8323a"),
		"hair": Color("2a1e14"), "skin": Color("e0b08a")})
	fatih.position = _at(FATIH_POS)
	fatih.visible = false
	add_child(fatih)
	for s: float in [-1.0, 1.0]:
		var solak := Soldier.new(Color("c8323a") if s < 0 else Color("3a6b3a"), "stand", "bork")
		solak.position = _at(Vector3(s * 1.9, 0, -54.0))
		add_child(solak)
		solak.equip("spear")
	# Otağın girişinde koyu perde: gölge ona arkadan vurur
	var cp := _at(CampDay.OTAG_POS + Vector3(0, 0, 7.05))
	if yeni:      # iki kanat, pileli perde (düz kutu levhaydı); kornişi yaldızlı sırık
		for s: float in [-1.0, 1.0]:
			var k := Node3D.new()      # kanat dış kenarından toplanır (_perde_ac)
			k.position = Vector3(cp.x + s * 1.28, 0, cp.z + 0.02)
			add_child(k)
			var on := 0.035 if s > 0.0 else 0.0      # sağ kanat öne biner: arada ışık çizgisi kalmaz
			OtagHall.pileli(k, Vector3(0, 0, on), Vector3(-s * 1.34, 0, on), cp.y + 0.03, cp.y + 3.3, "otag_tavan", Color(0.62, 0.42, 0.42),
				{"karo": 1.5, "dik": 2.2, "pile": 4.5, "derin": 0.06, "sark": 0.02, "aski": 6}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_perdeler.append(k)
		_giris_kur(cp)
		preload("res://scripts/level/mutfak.gd").direkler(self, [[cp + Vector3(-1.45, 3.32, 0.03), cp + Vector3(1.45, 3.32, 0.03), 0.045]], Color("b8903a"), 3)
	else:
		Props.box(self, Vector3(2.4, 3.3, 0.06), cp + Vector3(0, 1.65, 0), Color("4a1418"))
		Props.box(self, Vector3(2.6, 0.2, 0.1), cp + Vector3(0, 3.3, 0.02), Color("d8b040"))


## Kuyrukta i. sıradakinin yeri (0: Ağa'nın önündeki)
func _yuva(i: int) -> Vector3:
	return _at(Vector3(SIRA_X + 0.1 * float(i % 2), 0, AGA_POS.z + 2.6 + SIRA_ARA * i))


## Sıra ilerler: herkes kendi yerine yürür. Oyuncuyla konuşan kalır, sözü bitince yetişir
func _diz() -> void:
	for i in _sira.size():
		var k := _sira[i]
		if k != _konusulan and k != _sinavda:
			_sira_yuru(k, _yuva(i), 1.1)


## Kuyruktan biri p'ye yürür (derviş dönerek kayar)
func _sira_yuru(k: Person, p: Vector3, hiz: float) -> void:
	var d := Vector2(k.position.x - p.x, k.position.z - p.z).length()
	if d < 0.2:
		return
	if k == dervish:
		var tw := create_tween()
		tw.tween_property(k, "position", p, d / hiz)
		await tw.finished
	else:
		await Walker.go(k, p, hiz).arrived


func _bekle(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


## Biri düz yoldan yürür, ayağı ordugâhın toprağına basar
func _yuru(g: Node3D, noktalar: Array, hiz: float) -> void:
	for h: Vector3 in noktalar:
		if not is_instance_valid(g):
			return
		var a := g.global_position
		var d := Vector2(h.x - a.x, h.z - a.z).length()
		if d < 0.05:
			continue
		var tw := g.create_tween()
		tw.tween_method(func(u: float) -> void: g.global_position = _at(a.lerp(h, u)), 0.0, 1.0, d / hiz)
		await tw.finished


## Ağa sıradakini çağırınca öndeki sınava girer, cevap veremez; ikizler onu koltuk altından tutup kuyruğun sonuna taşır.
## Oyuncu, yanlış cevabın ne demek olduğunu önce onun başına gelirken görür
func _ornek() -> void:
	_aga_mesgul = true
	_sinavda = arzucu
	var on := AGA_POS + Vector3(-0.3, 0, 1.55)
	await _sira_yuru(arzucu, _at(on), 1.5)
	arzucu.emote("offer")
	aga.look_target = arzucu
	await _bekle(1.1)
	arzucu.emote("shrug")
	await _bekle(0.7)
	aga.emote("point")
	_ikiz_yolda = true
	hasan.look_target = null
	huseyin.look_target = null
	_yuru(hasan, [on + Vector3(-0.62, 0, -0.35), on + Vector3(-0.62, 0, 0)], 2.4)
	await _yuru(huseyin, [on + Vector3(0.62, 0, -0.35), on + Vector3(0.62, 0, 0)], 2.4)
	await _tasi_kisi(arzucu, _yuva(_sira.size() - 1))
	_ikizler_eve()


## İkizler birini iki yanından tutup kaldırır, ayakları yerden kesik, yüzü hâlâ Ağa'da, hedefe taşır
func _tasi_kisi(k: Person, son: Vector3) -> void:
	k.look_target = null
	k.set_meta("geri_yuru", true)      # sırtı gidiş yönünde: kendi dönmez
	k.set_meta("airborne", true)
	k.set_meta("no_audit", true)
	k.rotation.y = PI
	for s: float in [-1.0, 1.0]:
		var g := hasan if s < 0 else huseyin
		# k -z'ye bakıyor: yerelinde sağ ve sol dünyaya göre ters
		Stage.grip_hold(g, k, [Vector3(-s * 0.2, 1.24, 0.02), Vector3(-s * 0.24, 1.0, -0.06)], -1.0, 0.06)
	await _bekle(0.35)
	var p := k.global_position
	var kalk := 0.0
	var hizi := 0.0
	var serit := 0.0
	_sira.erase(k)
	_sira.append(k)
	_diz()
	_aga_mesgul = false
	aga.look_target = player
	player.odak_yenile()
	while is_instance_valid(k):
		await get_tree().process_frame
		var dt := get_process_delta_time()
		kalk = move_toward(kalk, 0.24, dt * 0.7)
		var kalan := son.z - p.z
		if kalan < 0.05:
			break
		# Oyuncu yolun ortasındaysa yanından geçilir; dibindeyse beklenir
		var o := player.global_position
		var yakin := o.z > p.z - 0.8 and o.z < p.z + 5.0
		serit = (-0.55 if o.x > 0.1 else 1.25) if yakin else -0.3
		if kalan < 1.6:
			serit = maxf(son.x, -1.9)
		var engel := o.z > p.z and o.z < p.z + 1.5 and absf(o.x - p.x) < 1.25
		hizi = move_toward(hizi, 0.0 if engel else 1.55, dt * 3.0)
		p.x = move_toward(p.x, serit, dt * (1.3 if hizi > 0.2 or engel else 0.0))
		p.z += hizi * dt
		_uclu_koy(k, p, kalk + 0.02 * sin(Time.get_ticks_msec() * 0.009))
	var yer := create_tween()
	yer.tween_method(func(u: float) -> void: _uclu_koy(k, p, u), kalk, 0.0, 0.3)
	await yer.finished
	for g: Soldier in [hasan, huseyin]:
		Stage.grip_release(g)
	for m in ["geri_yuru", "airborne", "no_audit"]:
		k.remove_meta(m)
	_sinavda = null
	k.look_target = aga
	k.emote("sigh")


func _uclu_koy(k: Person, p: Vector3, y: float) -> void:
	k.global_position = _at(p) + Vector3(0, y, 0)
	hasan.global_position = _at(p + Vector3(-0.62, 0, 0))
	huseyin.global_position = _at(p + Vector3(0.62, 0, 0))


## Taşıma bitti: ikizler yürüyerek kapıdaki yerlerine döner
func _ikizler_eve() -> void:
	_ikiz_yolda = true
	for g: Soldier in [hasan, huseyin]:
		g.look_target = null
	# Hasan kuyruğun ve Ağa'nın arasından geçer
	_yuru(huseyin, [Vector3(1.5, 0, -45.6), HUSEYIN_EV], 2.2)
	await _yuru(hasan, [Vector3(-0.75, 0, -46.0), HASAN_EV], 2.2)
	await _bekle(0.6)
	for g: Soldier in [hasan, huseyin]:
		Stage.face(g, g.global_position + Vector3(0, 0, 3))
	_ikiz_yolda = false


## "SIRADAKİ!": öndeki Ağa'nın önüne gider, o da bilemez, omuz silkip kuyruğun sonuna yürür; sıra bir adım ilerler
func _siradaki() -> void:
	if GameState.autotest or _sira.is_empty() or _aga_mesgul or _sira[0] == _konusulan:
		return
	var k := _sira[0]
	_aga_mesgul = true
	_sinavda = k
	await _sira_yuru(k, _at(AGA_POS + Vector3(-0.3, 0, 1.55)), 1.4)
	aga.look_target = k
	await _bekle(0.5)
	aga.emote("think")
	await _bekle(0.9)
	k.emote("shrug")
	aga.emote("arms_cross")
	await _bekle(1.1)
	_aga_mesgul = false
	aga.look_target = player
	player.odak_yenile()
	_sira.erase(k)
	_sira.append(k)
	_diz()
	# Kuyruğun içinden değil, yanından sona yürür
	await _sira_yuru(k, _at(Vector3(-0.6, 0, _yuva(_sira.size() - 1).z - 0.5)), 1.4)
	_sinavda = null
	_diz()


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
			hud.say_chain([["SPK_TOLGA", "D10O_T_01"], ["SPK_AGA", "D10O_A_SHOUT", func() -> void:
				don.call()
				_ornek()], ["SPK_TOLGA", "D10O_T_02"]])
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
	if target != "aga" or _busy or phase != "free" or _shown.has(item) or _aga_mesgul:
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
	_konusulan = node as Person
	if "look_target" in node and node != dervish:
		node.set("look_target", player)      # Ağa'ya dönmüşse konuşacağı Tolga'ya döner (tur 2)
	# Oyuncu yolun içinden, kuyruğun yanından konuşur: deve ve öbür sıradakiler konuşanın ardında ya da yanında kalır
	await Stage.walk_player(player, node.global_position + Vector3(1.75, 0.0, 0.3), 0.0, node.global_position + Vector3(0, 1.4, 0), 3.0)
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
	_konusulan = null
	if node != dervish:
		node.set("look_target", aga)
	if not GameState.autotest:
		_diz()      # söz sürerken sıra ilerlediyse yetişir
	_update_objective()
	Lore.scatter(self, "10")
	player.frozen = false
	_busy = false


# ---------------------------------------------------------------- üç soru

func _trial() -> void:
	if _busy or _outcome != "" or _aga_mesgul:
		return
	_busy = true
	player.frozen = true
	aga.look_target = player
	hud.set_prompt("")
	var on := _at(AGA_POS + Vector3(0.1, 0, 2.4))      # hep Ağa'nın tam önü: ikizler iki yandan yanaşır
	await Stage.walk_player(player, on, 0.0, aga.global_position + Vector3(0, 1.7, 0), 3.0)
	player.face(aga.global_position + Vector3(0, 1.7, 0))
	# Ağa kuralı anlatırken oyuncu serbesttir (on beş saniye donuk dinliyordu)
	await preload("res://scripts/ui/serbest_soz.gd").soyle(self, aga, [["SPK_AGA", "D10O_A_INTRO" if _tries == 0 else "D10O_A_AGAIN"]], 5.0)
	await Stage.walk_player(player, on, 0.0, aga.global_position + Vector3(0, 1.7, 0), 3.0)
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
		if _tries > 0 and keys.size() == 1:
			break      # ikinci denemede gösterecek eşya yoksa tek düğmeli menü çıkmaz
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
	if _tries == 0 or GameState.autotest:
		await _say("SPK_AGA", "D10O_A_BEGIN")
	_skipped = skip_q1 or skip_one
	_tur_idk = false
	var ok := true
	# 1. soru: Adın ne? (geçilmiş soru yeniden sorulmaz)
	if _gecti.has("q1"):
		pass
	elif skip_q1:
		await _say("SPK_AGA", "D10O_A_Q1_SKIP_FEZ" if vouched else "D10O_A_Q1_SKIP")
	else:
		ok = await _question("D10O_A_Q1", ["UI_CH10O_Q1_A", "UI_CH10O_Q1_B", "UI_CH10O_Q1_C"], [true, true, false], ["D10O_A_Q1_OK", "D10O_A_Q1_OK2", "D10O_A_Q1_LIE"])
		if ok:
			GameState.flags["fatih_name"] = true      # adı kapı defterine yazıldı: Sultan onu adıyla çağırabilir
	if ok:
		_gecti["q1"] = true
	# 2. soru: Buraya niye geldin?
	if ok and not _gecti.has("q2"):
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
	if ok:
		_gecti["q2"] = true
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
	var c := await _karisik_sec(keys, Q_TIME, pick, keys.size())
	_last_pick = c
	if c < 0:
		_ikizler_gel()
		await _say("SPK_AGA", "D10O_A_TIMEOUT")
		return false
	if not good[c]:
		_ikizler_gel()
	await _say("SPK_AGA", replies[c])
	return good[c]


## Seçenekler her soruda karışır (doğru cevap hep 1 numaraydı). kar: baştan kaç seçenek karışır; ötekiler yerinde kalır.
## Döner: seçilenin karışmadan önceki sırası (testin seçimi de asıl sıraya bağlı), süre dolunca -1
func _karisik_sec(keys: Array, sure: float, pick: int, kar: int) -> int:
	var sira := range(kar)
	sira.shuffle()
	for i in range(kar, keys.size()):
		sira.append(i)
	_sabirsiz()
	var c := await hud.choose(sira.map(func(i: int) -> String: return keys[i]), sure, sira.find(pick))
	_sabir_no += 1
	return sira[c] if c >= 0 else -1


## "Düşünerek ama hızlı": Tolga düşünürken Ağa gövdesiyle sabırsızlanır (süre ayarı kapalıyken de), asasını yere vurur
func _sabirsiz() -> void:
	if GameState.autotest or GameState.shots_dir != "":
		return
	_sabir_no += 1
	var no := _sabir_no
	var i := 0
	await _bekle(4.0)
	while no == _sabir_no and is_inside_tree() and is_instance_valid(aga):
		aga.emote(["arms_cross", "sigh", "lean"][i % 3])
		if i % 2 == 0:
			Audio.sfx_at("land_thud", aga, -16.0, 1.5)
		i += 1
		await _bekle(3.6)


func _q3_ask() -> bool:
	var up := _q3.to_upper()
	_sorulan[_q3] = true
	await _say("SPK_AGA", "D10O_A_Q3_" + up)
	var keys := ["UI_CH10O_Q3_%s_A" % up, "UI_CH10O_Q3_%s_B" % up, "UI_CH10O_Q3_%s_C" % up, "UI_CH10O_Q3_IDK"]
	if _know.has(_q3):
		keys[0] = "✓ " + tr(keys[0])      # sıradakinden öğrenilen cevap
	var pick := 0
	if GameState.autotest_variant == "honest":
		pick = 3
	var c := await _karisik_sec(keys, Q_TIME + 3.0, pick, 3)
	if (c < 0 or c == 1) and not _envoy:
		_ikizler_gel()
	match c:
		0:
			# Doğru cevap: sıradakilerden öğrenildiyse tam isabet, değilse şans
			if _know.has(_q3) or GameState.autotest:
				await _say("SPK_AGA", "D10O_A_Q3_OK")
			else:
				await _say("SPK_AGA", "D10O_A_Q3_LUCKY")
			return true
		1:
			if _envoy:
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


## Yanlış cevap: Ağa "yanlış" derken ikizler kapıdan kalkıp Tolga'nın ön-yanına yürür (hud 1,2 m'den yakındakine bakmaz)
func _ikizler_gel() -> void:
	if Stage.fast():
		return
	while _ikiz_yolda:
		await get_tree().process_frame
	_ikiz_yolda = true
	aga.emote("point")
	await _bekle(0.7)
	for g: Soldier in [hasan, huseyin]:
		g.look_target = null
	_yuru(hasan, [_ikiz_yeri(-1.0)], 2.4)
	await _yuru(huseyin, [_ikiz_yeri(1.0)], 2.4)
	for g: Soldier in [hasan, huseyin]:
		Stage.face(g, player.global_position)
	_ikiz_yolda = false


## Tolga'nın ön-yanı: ikisi de kadrajda, aralarından Ağa görünür. s: -1 sol (Hasan), 1 sağ (Hüseyin)
func _ikiz_yeri(s: float) -> Vector3:
	return _at(Vector3(player.global_position.x + s * 0.56, 0, player.global_position.z - 0.82))


## Hasan ile Hüseyin Tolga'yı koltuk altlarından kaldırır, geri geri kuyruğun sonuna taşır, hafifçe bırakır
func _thrown() -> void:
	_tries += 1
	GameState.flags["ch10_tries"] = _tries
	var son := _at(Vector3(-0.3, 0, _yuva(_sira.size()).z + 0.1)) + Vector3(0, 0.05, 0)
	if Stage.fast():
		for s: float in [-1.0, 1.0]:
			(hasan if s < 0 else huseyin).global_position = _ikiz_yeri(s)
		await _say("SPK_HASAN", "D10O_G_LIFT")
		await _say("SPK_HUSEYIN", "D10O_G_LIFT2")
		player.global_position = son
		player.face(_at(AGA_POS) + Vector3(0, 1.8, 0))
		hasan.global_position = _at(HASAN_EV)
		huseyin.global_position = _at(HUSEYIN_EV)
	else:
		await _tasin(son)
	if _tries >= MAX_TRIES:
		await _say("SPK_AGA", "D10O_A_NEXT")
		await _fail()
		return
	if not GameState.autotest:      # her taşınmadan sonra başka bir saçma soru: öbür sıradakilerin bildiği de işe yarar
		var yeni := Q3_IDS.filter(func(q: String) -> bool: return not _sorulan.has(q) and q != _q3)
		if yeni.is_empty():
			yeni = Q3_IDS.filter(func(q: String) -> bool: return q != _q3)
		_q3 = yeni.pick_random()
	_update_objective()        # kalan deneme replikten önce düşer (bir adım geride kalıyordu)
	var soz: Array = [["SPK_AGA", "D10O_A_NEXT", _siradaki], ["SPK_TOLGA", "D10O_T_THROWN_%d" % _tries]]
	if GameState.autotest:
		await hud.soz_akisi(soz)
	else:
		hud.soz_akisi(soz)      # Tolga yere basınca serbesttir: söz yürürken sürer


func _tasin(son: Vector3) -> void:
	while _ikiz_yolda:
		await get_tree().process_frame
	_ikiz_yolda = true
	player.set_meta("bakis_tut", true)      # bakışı bölüm çevirir: önce Hasan'a, sonra Hüseyin'e
	var tut := Node3D.new()      # koltuk altları: bakış dönerken yerinden oynamaz
	add_child(tut)
	tut.global_position = player.global_position
	for s: float in [-1.0, 1.0]:
		Stage.grip_hold(hasan if s < 0 else huseyin, tut, [Vector3(s * 0.3, 1.26, -0.06), Vector3(s * 0.17, 1.16, -0.16)], -1.0, 0.16)
	var bitti := [false]
	var ak := func() -> void:
		Stage.oyuncu_don(player, _omuz(hasan, huseyin), 0.6)
		await _say("SPK_HASAN", "D10O_G_LIFT")
		Stage.oyuncu_don(player, _omuz(huseyin, hasan), 0.7)
		await _say("SPK_HUSEYIN", "D10O_G_LIFT2")
		bitti[0] = true
	ak.call()
	await _bekle(0.7)
	Audio.sfx("cloth", -10.0)
	player.flail(1.2)
	player.gravity_on = false
	var p := player.global_position
	var y0 := p.y - _gy(p.z)
	var kalk := 0.0
	var hiz := 0.0
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		kalk = move_toward(kalk, 0.32, dt * 0.55)
		if kalk > 0.2:
			hiz = move_toward(hiz, 1.35 if son.z - p.z > 0.5 else 0.5, dt * 2.0)
		var kalan := son.z - p.z
		if kalan > 0.02:
			p.x = lerpf(p.x, son.x, clampf(hiz * dt / kalan, 0.0, 1.0))
			p.z = minf(p.z + hiz * dt, son.z)
		elif bitti[0]:
			break
		else:
			hiz = 0.0
		_tolga_koy(p, y0 + kalk + 0.018 * sin(Time.get_ticks_msec() * 0.0085) * signf(hiz), tut)
	await _bekle(0.15)
	var tw := create_tween()
	tw.tween_method(func(u: float) -> void: _tolga_koy(p, u, tut), y0 + kalk, 0.05, 0.45).set_trans(Tween.TRANS_SINE)
	await tw.finished
	player.gravity_on = true
	player.shake(0.2)
	Audio.sfx("land_thud", -20.0, 1.2)
	for g: Soldier in [hasan, huseyin]:
		Stage.grip_release(g)
		g.emote("nod")
	tut.queue_free()
	Stage.oyuncu_don(player, aga.global_position + Vector3(0, 1.7, 0), 0.8)
	await _bekle(0.8)
	player.remove_meta("bakis_tut")
	_ikizler_eve()


func _omuz(kim: Soldier, oteki: Soldier) -> Vector3:
	return kim.global_position.lerp(oteki.global_position, 0.2) + Vector3(0, 1.62, 0)


func _tolga_koy(p: Vector3, y: float, tut: Node3D) -> void:
	player.global_position = Vector3(p.x, _gy(p.z) + y, p.z)
	player.velocity = Vector3.ZERO
	tut.global_position = player.global_position
	hasan.global_position = _ikiz_yeri(-1.0)
	huseyin.global_position = _ikiz_yeri(1.0)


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
	var p := _at(AGA_POS + Vector3(-1.35, 0, 0.3))
	if Stage.fast():
		aga.position = p
	else:
		await _yuru(aga, [p], 1.5)
		Stage.face(aga, player.global_position)


## Fatih perdenin ardında: kapı kapalıyken yerini alır, arkasındaki kandil gölgesini perdeye vurur. Yüzü ancak perde açılınca
## görünür (gün ışığında bütün yüzüyle dikiliyor, "Perdenin önünde bir gölge" sözü boşa düşüyordu)
func _golge_kur() -> void:
	if fatih.visible:
		return
	fatih.visible = true
	fatih.position = _at(FATIH_POS)
	fatih.look_target = player
	_golge_vur()


var _perdeler: Array[Node3D] = []
var _golge_mal: ShaderMaterial
const GOLGE_LAMBA := 2.0      # kandilin perdeye uzaklığı (m): Fatih arada kalır, gölgesi perdede büyür
const GOLGE_BOY := 3.5         # gölge resminin perdedeki eni ve boyu (m)

## Kandilin gözünden Fatih'in karaltısı bir kez çekilir, perdenin kumaşına vurulur: gölge gerçek duruşundan gelir, kavuğu
## yakındaki kandilden kocaman düşer
func _golge_vur() -> void:
	if _perdeler.is_empty() or DisplayServer.get_name() == "headless":
		return
	await _bekle(0.9)      # duruşu otursun
	if not is_instance_valid(fatih):
		return
	const KAT := 1 << 13
	for v in fatih.find_children("*", "VisualInstance3D", true, false):
		(v as VisualInstance3D).layers |= KAT
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.transparent_bg = true
	vp.positional_shadow_atlas_size = 0
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	var cam := Camera3D.new()
	cam.cull_mask = KAT
	cam.environment = Environment.new()
	cam.near = 0.05
	cam.far = GOLGE_LAMBA + 0.3
	cam.fov = rad_to_deg(2.0 * atan(GOLGE_BOY * 0.5 / GOLGE_LAMBA))
	vp.add_child(cam)
	add_child(vp)
	var on: Vector3 = _perdeler[0].global_position
	var y := _at(FATIH_POS).y + 1.12
	cam.global_transform = Transform3D(Basis(Vector3.UP, PI), Vector3(fatih.global_position.x, y, on.z - GOLGE_LAMBA))
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;
uniform sampler2D iz : filter_linear, repeat_disable;
uniform vec3 alan;
uniform float guc = 0.0;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 u = vec2(0.5 - (wp.x - alan.x) / alan.z, 0.5 - (wp.y - alan.y) / alan.z);
	float ti = sin(TIME * 2.3) * 0.6 + sin(TIME * 5.9) * 0.4;      // kandil titredikçe gölge de oynar
	u = (u - vec2(0.5, 0.9)) * (1.0 - 0.012 * ti) + vec2(0.5 + 0.003 * sin(TIME * 1.7), 0.9);
	float a = 0.0;
	for (int i = -2; i <= 2; i++) for (int j = -2; j <= 2; j++) a += texture(iz, clamp(u + vec2(float(i), float(j)) * 0.0045, vec2(0.0), vec2(1.0))).a;
	a = smoothstep(0.08, 0.92, a / 25.0);
	float h = smoothstep(1.75, 0.15, distance(wp.xy, vec2(alan.x, alan.y + 0.35))) * (0.94 + 0.06 * ti);
	ALBEDO = mix(vec3(1.0, 0.52, 0.22), vec3(0.045, 0.012, 0.018), a);
	ALPHA = guc * mix(0.30 * h, 0.84, a);
}
"""
	_golge_mal = ShaderMaterial.new()
	_golge_mal.shader = sh
	_golge_mal.set_shader_parameter("iz", vp.get_texture())
	_golge_mal.set_shader_parameter("alan", Vector3(fatih.global_position.x, y, GOLGE_BOY))
	_golge_mal.set_shader_parameter("guc", 1.0)
	for k in _perdeler:
		for m in k.get_children():
			(m as MeshInstance3D).material_overlay = _golge_mal


## Söz bitince perde iki yana toplanır; "Yarın." denince yine kapanır
func _perde_ac(ac: bool) -> void:
	Audio.sfx("cloth", -5.0, 0.7 if ac else 0.8)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	for k in _perdeler:
		tw.tween_property(k, "scale", Vector3(0.30, 1.0, 1.9) if ac else Vector3.ONE, _s(1.3 if ac else 1.5))
	if _golge_mal:
		tw.tween_method(func(v: float) -> void: _golge_mal.set_shader_parameter("guc", v), 0.0 if not ac else 1.0, 1.0 if not ac else 0.0, _s(0.7)).set_delay(0.0 if ac else _s(0.8))


func _s(sn: float) -> float:
	return 0.05 if Stage.fast() else sn


## Perdenin ardı: otağın kumaşında gerçek kapı boşluğu, içinde loş bir geçit (yan ve arka perdeler, halı, fener)
func _giris_kur(cp: Vector3) -> void:
	_otagi_kes(AABB(cp + Vector3(-1.16, -1.0, -3.6), Vector3(2.32, 4.14, 3.55)))
	var ton := Color(0.36, 0.20, 0.20)
	var o := {"karo": 1.5, "dik": 2.2, "pile": 3.0, "derin": 0.05, "sark": 0.02, "aski": 5}
	for s: float in [-1.0, 1.0]:
		OtagHall.pileli(self, cp + Vector3(s * 1.24, 0, -0.03), cp + Vector3(s * 1.24, 0, -2.6), cp.y, cp.y + 3.24, "otag_tavan", ton, o)
	OtagHall.pileli(self, cp + Vector3(-1.28, 0, -2.55), cp + Vector3(1.28, 0, -2.55), cp.y, cp.y + 3.24, "otag_tavan", ton, o)
	preload("res://scripts/level/mekan_doku.gd").zemin(self, cp + Vector3(0, 3.2, -1.3), Vector2(2.7, 2.7), "otag_tavan", ton, -1.0, 0.0, true)
	preload("res://scripts/level/mutfak.gd").hali(self, cp + Vector3(0, 0.014, -1.35), 90.0, Vector2(2.3, 1.5))
	GModel.koy(self, "otag_ici_fener", cp + Vector3(0.86, 0, -2.1), 0.0, {"uyum": "boy", "boy": 1.45, "kat": "metal"})
	var l := OmniLight3D.new()
	l.position = cp + Vector3(0.5, 1.55, -2.0)
	l.light_color = Color("ffb060")
	l.light_energy = 1.1
	l.omni_range = 3.4
	add_child(l)


## Otağ modelinin kutu içinde kalan kumaşı kesilir (kenarları düz: üçgenler kutunun yüzlerinde bölünür)
func _otagi_kes(k: AABB) -> void:
	for mi: MeshInstance3D in day.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh.get_surface_count() != 1:
			continue
		var kutu := mi.global_transform * mi.get_aabb()
		if kutu.size.x < 11.0 or kutu.size.z < 11.0 or kutu.size.y < 5.0 or not kutu.intersects(k):
			continue
		var dz: Array = mi.mesh.surface_get_arrays(0)
		var ver: PackedVector3Array = dz[Mesh.ARRAY_VERTEX]
		if not (dz[Mesh.ARRAY_TEX_UV] is PackedVector2Array) or not (dz[Mesh.ARRAY_NORMAL] is PackedVector3Array) or not (dz[Mesh.ARRAY_INDEX] is PackedInt32Array):
			continue      # dokusuz ağ (UV yok): hata verip kesmeyi yarıda bırakıyordu, kapının içinde kumaş kalıyordu
		var nor: PackedVector3Array = dz[Mesh.ARRAY_NORMAL]
		var uv: PackedVector2Array = dz[Mesh.ARRAY_TEX_UV]
		var ix: PackedInt32Array = dz[Mesh.ARRAY_INDEX]
		if ix.is_empty() or uv.size() != ver.size() or nor.size() != ver.size():
			continue
		var g := mi.global_transform
		var son := k.end
		var yeni := PackedInt32Array()
		var v2 := ver.duplicate()
		var n2 := nor.duplicate()
		var u2 := uv.duplicate()
		for t in range(0, ix.size(), 3):
			var p := [g * ver[ix[t]], g * ver[ix[t + 1]], g * ver[ix[t + 2]]]
			var b := AABB(p[0], Vector3.ZERO).expand(p[1]).expand(p[2])
			if not b.intersects(k):
				yeni.append_array([ix[t], ix[t + 1], ix[t + 2]])
				continue
			var ic: Array = []      # [dünya yeri, köşe ağırlıkları]
			for q in 3:
				ic.append([p[q], Vector3(1.0 if q == 0 else 0.0, 1.0 if q == 1 else 0.0, 1.0 if q == 2 else 0.0)])
			for d: Array in [[0, k.position.x, -1.0], [0, son.x, 1.0], [1, son.y, 1.0]]:
				var dis := _bol(ic, d[0], d[1], d[2])
				ic = _bol(ic, d[0], d[1], -float(d[2]))
				for q in range(1, dis.size() - 1):
					for e: Array in [dis[0], dis[q], dis[q + 1]]:
						var w: Vector3 = e[1]
						yeni.append(v2.size())
						v2.append(ver[ix[t]] * w.x + ver[ix[t + 1]] * w.y + ver[ix[t + 2]] * w.z)
						n2.append((nor[ix[t]] * w.x + nor[ix[t + 1]] * w.y + nor[ix[t + 2]] * w.z).normalized())
						u2.append(uv[ix[t]] * w.x + uv[ix[t + 1]] * w.y + uv[ix[t + 2]] * w.z)
				if ic.size() < 3:
					break
		var y: Array = []
		y.resize(Mesh.ARRAY_MAX)
		y[Mesh.ARRAY_VERTEX] = v2
		y[Mesh.ARRAY_NORMAL] = n2
		y[Mesh.ARRAY_TEX_UV] = u2
		y[Mesh.ARRAY_INDEX] = yeni
		var ag := ArrayMesh.new()
		ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, y)
		var um := mi.get_surface_override_material(0)
		ag.surface_set_material(0, mi.mesh.surface_get_material(0))
		mi.mesh = ag
		mi.set_surface_override_material(0, um)
		mi.set_meta("birlesik", true)      # kutusu boşluğu da kapsar: görüş denetimi üçgenlere bakar
		_kesildi = true


var _kesildi := false

## Çokgenin e ekseninde c düzleminin yon yanında kalan parçası
static func _bol(c: Array, e: int, d: float, yon: float) -> Array:
	var o: Array = []
	for i in c.size():
		var a: Array = c[i]
		var b: Array = c[(i + 1) % c.size()]
		var ua := ((a[0] as Vector3)[e] - d) * yon
		var ub := ((b[0] as Vector3)[e] - d) * yon
		if ua >= 0.0:
			o.append(a)
		if (ua > 0.0 and ub < 0.0) or (ua < 0.0 and ub > 0.0):
			var t := ua / (ua - ub)
			o.append([(a[0] as Vector3).lerp(b[0], t), (a[1] as Vector3).lerp(b[1], t)])
	return o


## Açık kapıdan oyuncu kendisi girer (kararıp perdenin önüne konuyordu). Hedef kapının çizgisi gerçekten geçilince biter
func _kapidan_gir() -> void:
	var ic := _at(Vector3(0, 0, GATE_Z - 1.95))
	if GameState.autotest:
		await Stage.walk_player(player, ic, 0.0, fatih.global_position + Vector3(0, 1.5, 0), 3.0)
		return
	hud.set_objective(tr("UI_OBJ10O_ICERI"), ic + Vector3(0, 0.2, 0), 1.4)
	player.frozen = false
	while player.global_position.z > GATE_Z + 2.3 or absf(player.global_position.x) > 2.4:
		await get_tree().process_frame
	await _aranir()
	hud.set_objective(tr("UI_OBJ10O_ICERI"), ic + Vector3(0, 0.2, 0), 1.4)
	player.frozen = false
	while player.global_position.z > GATE_Z - 1.75 or absf(player.global_position.x) > 5.0:
		await get_tree().process_frame
	player.frozen = true
	hud.set_objective("")


## Eşikte sessiz bir arama: ikizler yolu keser, Hasan tepsiyi uzatır, Tolga ceplerini boşaltır; Hüseyin telefona bakıp irkilir,
## eşya geri verilir. (Bölüm 12'de Fatih: "Kapıda ceplerini de boşalttılar: konuşan bir kutu ve hiçbir ustamın
## yapamayacağı şeyler")
func _aranir() -> void:
	player.frozen = true
	hud.set_objective("")
	hud.set_prompt("")
	var yer := Vector3(0, 0, GATE_Z + 0.55)
	for g: Soldier in [hasan, huseyin]:
		g.look_target = null
	_yuru(huseyin, [yer + Vector3(0.5, 0, 0)], 1.9)
	Stage.walk_player(player, _at(Vector3(0, 0, GATE_Z + 1.95)), 0.0, _at(yer) + Vector3(0, 1.35, 0), 1.6)
	await _yuru(hasan, [yer + Vector3(-0.5, 0, 0)], 1.9)
	if not is_inside_tree():
		return
	for g: Soldier in [hasan, huseyin]:
		Stage.face(g, player.global_position)
	var tp := Node3D.new()
	var o: RefCounted = preload("res://scripts/level/ofis.gd").new()
	o.torna(Transform3D.IDENTITY, [[0.0, 0.0], [0.19, 0.0], [0.225, 0.026], [0.234, 0.03], [0.234, 0.026], [0.214, 0.011], [0.19, 0.006], [0.186, 0.0085], [0.15, 0.0085], [0.146, 0.006], [0.0, 0.006]], Color("8a4f28"), 40, "parlak")      # kenarı kalkık, göbeği yivli bakır
	o.kur(tp)
	add_child(tp)
	# Tepsi arkasından önüne gelir, iki eliyle tutar
	tp.global_position = hasan.global_transform * Vector3(-0.1, 1.0, -0.28)
	var on := hasan.global_transform * Vector3(0.16, 1.06, 0.42)
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(tp, "global_position", hasan.global_transform * Vector3(0.34, 0.98, 0.05), 0.25)
	tw.tween_property(tp, "global_position", on, 0.3)
	await tw.finished
	tp.rotation.y = hasan.rotation.y
	Stage.grip_hold(hasan, tp, [Vector3(-0.21, 0.0, -0.03), Vector3(0.21, 0.0, -0.03)])
	Stage.oyuncu_don(player, tp.global_position + Vector3(0.1, 0.2, 0), 0.5)
	await _bekle(0.3)
	var esya: Array[Node3D] = []
	var idler: Array = ["phone"]
	for id: String in GameState.bag:
		if id != "phone" and idler.size() < 4:
			idler.append(id)
	for k in idler.size():
		var m := Handover.item_model(str(idler[k]))
		add_child(m)
		m.global_transform = Transform3D(player.global_basis.scaled(m.scale), player.camera.global_transform * Vector3(0.18, -0.42, -0.4))
		player.hand_gesture("reach")
		var a := TAU * k / idler.size() + 0.7
		var hedef := tp.global_transform * Vector3(cos(a) * 0.11, 0.0, sin(a) * 0.11)
		var et := create_tween().set_trans(Tween.TRANS_SINE)
		et.tween_property(m, "global_position", hedef + Vector3(0, 0.12, 0), 0.32)
		et.parallel().tween_property(m, "rotation:x", 0.0, 0.32)      # telefonun modeli zaten sırtüstü yatar (dikiliyordu)
		et.tween_property(m, "global_position", hedef + Vector3(0, _alt(m), 0), 0.14)
		Audio.sfx("cloth", -16.0, 1.3)
		esya.append(m)
		await _bekle(0.55)
	# Hüseyin eğilip bakar; telefonun ekranı parlar, irkilir
	huseyin.look_target = esya[0]
	hasan.look_target = esya[0]
	Stage.reach(huseyin, esya[0].global_position + Vector3(0, 0.05, 0), 0.5)
	await _bekle(0.75)
	Audio.sfx("radio_static", -20.0, 1.6)
	var isik := OmniLight3D.new()
	isik.light_color = Color("bcd8ff")
	isik.light_energy = 0.9
	isik.omni_range = 1.1
	esya[0].add_child(isik)
	isik.global_position = esya[0].global_position + Vector3(0, 0.16, 0)
	huseyin.emote("surprise")
	await _bekle(1.3)
	isik.queue_free()
	huseyin.emote("shrug")
	await _bekle(0.8)
	player.hand_gesture("reach")
	for m in esya:      # hepsi cebe döner
		var et := create_tween().set_trans(Tween.TRANS_SINE)
		et.tween_property(m, "global_position", player.camera.global_transform * Vector3(0.15, -0.5, -0.3), 0.4)
		et.tween_callback(m.queue_free)
		await _bekle(0.12)
	await _bekle(0.4)
	Stage.grip_release(hasan)
	var gt := create_tween().set_trans(Tween.TRANS_SINE)      # tepsi geldiği gibi arkasına
	gt.tween_property(tp, "global_position", hasan.global_transform * Vector3(0.34, 0.98, 0.05), 0.25)
	gt.tween_property(tp, "global_position", hasan.global_transform * Vector3(-0.1, 1.0, -0.28), 0.25)
	await gt.finished
	tp.queue_free()
	for g: Soldier in [hasan, huseyin]:
		g.look_target = null
	_yuru(huseyin, [HUSEYIN_EV + Vector3(0, 0, 0.35)], 1.9)
	await _yuru(hasan, [HASAN_EV + Vector3(0, 0, 0.35)], 1.9)
	for g: Soldier in [hasan, huseyin]:
		Stage.face(g, g.global_position + Vector3(0, 0, 3))


## Eşyanın tepsiye oturması için kökünün tepsi yüzünden yüksekliği
func _alt(m: Node3D) -> float:
	var y0 := INF
	for n: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		if not n.visible:
			continue
		var kb := (m.global_transform.affine_inverse() * n.global_transform) * n.get_aabb()
		y0 = minf(y0, kb.position.y)
	return 0.008 if y0 == INF else 0.008 - y0 * m.scale.y


## Huzura gidecek çorba tepsisi mutfağın önündeki fıçının üstünde bekler
func _tepsi_kur() -> void:
	var yer := Vector3(TEPSI_POS.x, CampDay.height(TEPSI_POS.x, TEPSI_POS.z), TEPSI_POS.z)
	preload("res://scripts/level/mutfak.gd").fici(self, yer, 30.0)
	var ust := yer.y + 0.95
	await get_tree().physics_frame      # fıçının boyu çeşide göre değişir: tepsi görünen kapağa oturur
	for c in get_children().slice(-4):
		for n in ([c] if c is MeshInstance3D else []) + c.find_children("*", "MeshInstance3D", true, false):
			var m := n as MeshInstance3D
			var kutu := m.global_transform * m.get_aabb()
			if absf(kutu.get_center().x - yer.x) < 0.2 and kutu.size.y > 0.5 and kutu.size.y < 1.3:
				ust = kutu.end.y
	_tepsi = Node3D.new()
	Props.cyl(_tepsi, 0.26, 0.02, Vector3.ZERO, Color("b0703a"), Vector3.ZERO, 18)
	for x in [-0.1, 0.1]:
		Props.cyl(_tepsi, 0.07, 0.015, Vector3(x, 0.02, 0), Color("e8e2d4"), Vector3.ZERO, 12)
	EsyaModel.kase_tepsisi(_tepsi, 0.24, ["corba_kasesi", "corba_kasesi"])
	Props.strip_outlines(_tepsi)
	add_child(_tepsi)
	_tepsi.global_position = Vector3(yer.x, ust + 0.012, yer.z)
	Props.interactable(self, "tepsi10", Vector3(0.9, 0.7, 0.9), Vector3(yer.x, ust + 0.15, yer.z))


## Tolga tepsiyi fıçının üstünden kendisi alır, iki eliyle tutar
func _tepsi_al() -> void:
	if _tepsi_alindi or _tepsi == null:
		return
	_tepsi_alindi = true
	hud.set_prompt("")
	hud.set_objective("")
	_tepsi_bas = _tepsi.global_transform
	_tepsi.set_meta("tut_kip", "yok")      # eli de tepsiyi de _tepsi_tut yönetir
	player.hold_model(_tepsi)
	_tepsi.global_transform = _tepsi_bas
	_tepsi_gel = 0.0
	_tepsi_hiz = player.velocity
	_tepsi_yon = player.camera.global_rotation.y
	for k in _tepsi.get_children():
		if String(k.name).begins_with("Kase"):
			var c := _corbayi_ayir(k)
			if c:
				_corbalar.append(c)
	Audio.sfx("cloth", -14.0)


var _tepsi_bas := Transform3D.IDENTITY
var _tepsi_gel := -1.0        # 0-1: fıçıdan ele geliş
var _tepsi_adim := 0.0
var _tepsi_hiz := Vector3.ZERO
var _tepsi_yon := 0.0
var _corbalar: Array[Node3D] = []
var _calka := Vector2.ZERO    # çorbanın tepsiye göre eğimi (rad): x öne-arkaya, y yana
var _calka_v := Vector2.ZERO
var _damla_t := 0.0

## Tepsi yere paralel durur, iki el kenarında; yürüyünce, dönünce, durunca çorba çalkalanır, sert dönüşte kenardan damlar
## (tepsi kameraya dönük, neredeyse dikti; kâseler dökülmüyor, tutan el görünmüyordu)
func _tepsi_tut(delta: float) -> void:
	if _tepsi_gel < 0.0 or not is_instance_valid(_tepsi) or _tepsi.get_parent() != player.camera or delta <= 0.0:
		return
	_tepsi_gel = minf(1.0, _tepsi_gel + delta / 0.55)
	var c := player.camera
	var y := c.global_rotation.y
	var yaw := Basis(Vector3.UP, y)
	var hiz := Vector2(player.velocity.x, player.velocity.z).length()
	_tepsi_adim += delta * hiz * 2.5
	# ivme ve dönüş çorbayı geride bırakır
	var ivme := yaw.inverse() * ((player.velocity - _tepsi_hiz) / delta)
	_tepsi_hiz = player.velocity
	var donus := clampf(wrapf(y - _tepsi_yon, -PI, PI) / delta, -6.0, 6.0)
	_tepsi_yon = y
	var it := Vector2(clampf(-ivme.z, -14.0, 14.0) * 0.012, clampf(ivme.x, -14.0, 14.0) * 0.012 - donus * 0.035)
	it += Vector2(sin(_tepsi_adim * 2.0), cos(_tepsi_adim)) * 0.030 * minf(hiz / 3.0, 1.4)
	_calka_v += ((it - _calka) * 110.0 - _calka_v * 3.2) * delta
	_calka = (_calka + _calka_v * delta).limit_length(0.17)
	for k in _corbalar:
		if is_instance_valid(k):
			k.rotation = Vector3(_calka.x, 0.0, _calka.y)
	var egim := Basis(Vector3.RIGHT, -0.20 * _calka.x) * Basis(Vector3.BACK, 0.014 * sin(_tepsi_adim) - 0.20 * _calka.y)
	var h := Transform3D(yaw * egim, c.global_position + yaw * Vector3(0.006 * sin(_tepsi_adim), -0.262 + 0.008 * absf(cos(_tepsi_adim)), -0.56))
	var ky := c.to_local(h.origin)      # aşağı bakınca karnına iner: eller kenarından kopmaz
	ky.y = minf(ky.y, -0.05)
	h.origin = c.to_global(ky)
	_tepsi.global_transform = _tepsi_bas.interpolate_with(h, smoothstep(0.0, 1.0, _tepsi_gel))
	if _tepsi_gel > 0.4:      # iki avuç altında, yan kenarlarında
		player.avuclarla(Vector3(-0.228, -0.056, 0.03), Vector3(0.228, -0.056, 0.03), _tepsi)
	_damla_t -= delta
	if _calka.length() > 0.145 and _damla_t <= 0.0 and not _corbalar.is_empty():
		_damla_t = 0.5
		var k: Node3D = _corbalar[randi() % _corbalar.size()]
		var yan := Vector3(-_calka.y, 0, _calka.x).normalized() * 0.08
		Vfx.water_drops(self, k.global_transform.orthonormalized() * (yan + Vector3(0, 0.02, 0)), _gy(player.global_position.z) + 0.02, 3, 0.5, 0.006)
		Audio.sfx("splash", -28.0, 1.9)


## Kâse modelinin çorba yüzeyi kâseden ayrılır: kendi başına eğilip çalkalanır; kenarda açılan yere kâsenin iç yüzü konur
func _corbayi_ayir(kase: Node3D) -> Node3D:
	for mi: MeshInstance3D in kase.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or mi.mesh.get_surface_count() != 1:
			continue
		var dz: Array = mi.mesh.surface_get_arrays(0)
		var ver: PackedVector3Array = dz[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = dz[Mesh.ARRAY_INDEX]
		if ver.size() < 400 or ix.is_empty():
			continue
		var ic := PackedInt32Array()
		var dis := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var corba := true
			for q in 3:
				var v := ver[ix[t + q]]
				corba = corba and v.y > 0.0195 and v.y < 0.026 and Vector2(v.x, v.z).length() < 0.069
			if corba:
				ic.append_array([ix[t], ix[t + 1], ix[t + 2]])
			else:
				dis.append_array([ix[t], ix[t + 1], ix[t + 2]])
		if ic.size() < 90:
			continue
		var mal: Material = mi.get_active_material(0)
		var ust := MeshInstance3D.new()
		for q: Array in [[mi, dis], [ust, ic]]:
			dz[Mesh.ARRAY_INDEX] = q[1]
			var ag := ArrayMesh.new()
			ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz)
			ag.surface_set_material(0, mal)
			(q[0] as MeshInstance3D).mesh = ag
		var n := Node3D.new()      # çorba yüzeyinin ortası
		n.position = Vector3(0, 0.0222, 0)
		mi.add_child(n)
		n.add_child(ust)
		ust.position = -n.position
		ust.material_override = mi.material_override
		var o: RefCounted = preload("res://scripts/level/ofis.gd").new()
		o.torna(Transform3D.IDENTITY, [[0.071, 0.028], [0.066, 0.012], [0.052, 0.002], [0.0, 0.0]], Color("b98a4a"), 28)      # iç yüzdeki çorba izi
		o.kur(mi)
		return n
	return null


## Üç deneme de başarısız: Kadri kalabalığı yarıp gelir, Tolga'yı mutfağa götürür; tepsiyi orada oyuncu alır (Bölüm 12'ye
## Yol A gibi). Dolu tepsi kapının önünde veriliyor, kapı da açılmıyordu
func _fail() -> void:
	hud.set_objective("")      # "üç soruyu geç" Kadri konuşurken ekranda kalıyordu
	phase = "mutfak"
	var kadri: Person = day.kadri
	kadri.set_activity("")          # satır tezgâhta kalır
	kadri.look_target = player
	var o := player.global_position
	var yan := _at(Vector3(o.x + 1.1, 0, o.z + 1.5))
	var uzak := yan if Stage.fast() else _at(Vector3(2.6, 0, o.z + 9.0))
	kadri.discount_move(uzak - kadri.position)
	kadri.position = uzak
	if Stage.fast():
		player.face(kadri.global_position + Vector3(0, 1.5, 0))
		await _say("SPK_KADRI", "D10O_K_COME")
		await _t("D10O_T_KITCHEN")
		await _say("SPK_AGA", "D10O_A_BYE")
		_outcome = "10O.2"
		return
	await _tepsi_kur()
	kadri.set_meta("no_audit", true)
	var w := Walker.go(kadri, yan, 2.8)
	await _bekle(0.8)
	Stage.oyuncu_don(player, yan + Vector3(0.3, 1.5, 1.2), 0.8, 3.0)      # "Sen! Fesli!": arkadan gelir, bakış ona döner
	await w.arrived
	player.frozen = false
	var yola := func() -> void:
		preload("res://scripts/npc/yoldas.gd").onden(kadri, player, [_at(Vector3(0.9, 0, -34.0)), _at(Vector3(0.6, 0, -24.0)), _yer(-1.5, -14.0), _yer(-5.6, -9.4), _yer(-8.7, -8.1)], {"hiz": 2.3})
		hud.set_objective(tr("UI_OBJ24O_TRAY"), _tepsi, 0.5)
	hud.soz_akisi([["SPK_KADRI", "D10O_K_COME"], ["SPK_TOLGA", "D10O_T_KITCHEN", yola], ["SPK_AGA", "D10O_A_BYE", func() -> void:
		aga.set_meta("afar", true)      # giden adamın ardından seslenir
		aga.look_target = player
		aga.emote("nod")]], {"konusan": kadri, "menzil": 9.0})
	while not _tepsi_alindi:
		await get_tree().process_frame
	kadri.emote("nod")
	# Tepsi elde birkaç adım atar (alır almaz ekran kararıyordu)
	hud.set_objective(tr("UI_OBJ10_TEPSI"), _yer(-1.5, -14.0) + Vector3(0, 1.2, 0), 0.0)
	var al := player.global_position
	var sn := 0.0
	while sn < 14.0 and (sn < 1.6 or Vector2(player.global_position.x - al.x, player.global_position.z - al.z).length() < 6.0):
		await get_tree().process_frame
		sn += get_process_delta_time()
	await hud.soz_bitsin()
	hud.set_objective("")
	_outcome = "10O.2"


func _yer(x: float, z: float) -> Vector3:
	return Vector3(x, CampDay.height(x, z), z)


## İkizler elçiyi selamlamak için aynı anda öne atılır, omuz omuza çarpışır, geri sekip toparlanır.
func _twins_bump() -> void:
	if not (is_instance_valid(hasan) and is_instance_valid(huseyin)) or Stage.fast():
		return
	_ikiz_yolda = true
	var a0 := hasan.global_position
	var b0 := huseyin.global_position
	var mid := (a0 + b0) / 2.0
	for g: Soldier in [hasan, huseyin]:
		g.look_target = null
	var tw := create_tween().set_parallel()
	tw.tween_property(hasan, "global_position", a0.lerp(mid, 0.88), 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(huseyin, "global_position", b0.lerp(mid, 0.88), 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await tw.finished
	Audio.sfx("kick_metal", -12.0, 0.8)
	for g: Soldier in [hasan, huseyin]:
		g.set_meta("no_turn", true)      # sekerken arkasını dönmez
		g.emote("surprise")
	var geri := create_tween().set_parallel()
	geri.tween_property(hasan, "global_position", a0.lerp(mid, 0.5), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	geri.tween_property(huseyin, "global_position", b0.lerp(mid, 0.5), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	await geri.finished
	await _bekle(0.7)
	for g: Soldier in [hasan, huseyin]:
		g.remove_meta("no_turn")
	_yuru(hasan, [a0], 1.8)
	await _yuru(huseyin, [b0], 1.8)
	for g: Soldier in [hasan, huseyin]:
		g.look_target = player
	_ikiz_yolda = false


## Tören: kapının iki yanında çalan davulcular ve dalgalanan sancaklar (replik "davullar, bayraklar" diyor). Yürüyüş yolu açık
func _toren_kur() -> void:
	for s: float in [-1.0, 1.0]:
		var bd := Dressing.new(100 + int(s))
		bd.sancak(_at(Vector3(s * 5.3, 0, GATE_Z + 0.1)), 3.6, 1.3, 0.9, Color("b3262d"))
		bd.sancak(_at(Vector3(s * 3.35, 0, GATE_Z + 4.6)), 3.6, 1.3, 0.9, Color("b3262d"))
		bd.build(self)
		var dv := Soldier.new(Color("8a2b22") if s < 0 else Color("2f5fa8"), "stand", "turban")
		dv.position = _at(Vector3(s * 4.05, 0, GATE_Z + 1.0))
		add_child(dv)
		dv.rotation.y = -s * 0.45
		DrumBeat.attach(dv, Color("b8542e") if s < 0 else Color("c8a070"))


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
	hasan.set_meta("afar", true)      # kapıdan bütün kervana bağırır
	_golge_kur()
	var kenar := AGA_POS + Vector3(1.75, 0, 2.3)      # Ağa yolun kenarına çekilir, elçi önünden geçer
	if Stage.fast():
		aga.position = _at(kenar)
	else:
		aga.look_target = null
		_yuru(aga, [kenar], 1.6)
	# "(Hasan ile Hüseyin birbirine çarpar)": ikisi aynı anda selama koşup çarpışır, toparlanır; kapı ONDAN SONRA açılır
	var kapi := func() -> void:
		await _twins_bump()
		await _open_gate()
	kapi.call()
	await _say("SPK_HASAN", "D10O_G_ENVOY")
	hasan.remove_meta("afar")
	aga.look_target = player
	await _kapidan_gir()
	player.frozen = true
	GameState.flags["ch10_envoy"] = true       # Bölüm 12: "üç soruya da cevap verdi" denmez (yalnız üçüncü soruldu)
	# "(Arkandan koşarak)": Ağa birkaç metre geriden kapıdan geçip Tolga'ya yetişir
	var o := player.global_position
	var yanina := Vector3(clampf(o.x + 0.5, -1.2, 1.2), 0, o.z + 1.65)
	if Stage.fast():
		aga.global_position = _at(yanina)
		player.face(aga.global_position + Vector3(0, 1.7, 0))
		await _say("SPK_AGA", "D10O_A_CHASE")
	else:
		var soz := [false]
		var ak := func() -> void:
			await _say("SPK_AGA", "D10O_A_CHASE")
			soz[0] = true
		ak.call()
		Stage.oyuncu_don(player, Vector3(yanina.x, o.y + 1.75, yanina.z), 0.7, 6.0)
		aga.look_target = null
		await _yuru(aga, [Vector3(0.9, 0, GATE_Z + 0.4), yanina], 3.6)
		aga.look_target = player
		aga.emote("bow")      # soluğu kesilmiş, eğilip doğrulur
		while not soz[0]:
			await get_tree().process_frame
	player.face(aga.global_position + Vector3(0, 1.7, 0))
	var ok := await _q3_ask()
	if not ok:
		await _say("SPK_AGA", "D10O_A_ENVOY_WRONG")
	await _inside()
	_outcome = "10O.1"


func _open_gate() -> void:
	Audio.sfx("wood_creak", -6.0, 0.9)        # ağır kapı kanatları
	var tw := create_tween().set_parallel(true)
	# Kanatlar avluya, içeri açılır: kapının önünde duran kimseyi süpürmez
	tw.tween_property(_gate_l, "rotation:y", 1.5, 1.5 if not GameState.autotest else 0.05).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_gate_r, "rotation:y", -1.5, 1.5 if not GameState.autotest else 0.05).set_trans(Tween.TRANS_SINE)
	await tw.finished


## Kapının ardı: otağın perdesi, ardında bir gölge. "Yarın."
func _inside() -> void:
	hud.set_objective("")
	player.frozen = true
	_golge_kur()
	await Stage.oyuncu_don(player, fatih.global_position + Vector3(0, 1.55, 0), 0.8)
	await Handover.wait(self, 0.6)
	# "İki arşın" yalnız terziden öğrenildiyse ya da sorulduysa bilinir
	# "Yarın.": Fatih'in sözü Tolga'nın sorusuna cevap (sorusuz kalıyordu). Kapının ardında oyuncu serbesttir, perdeye yaklaşabilir
	await preload("res://scripts/ui/serbest_soz.gd").soyle(self, fatih, [["SPK_TOLGA", "D10O_T_INSIDE" if _know.has("kavuk") or _q3 == "kavuk" else "D10O_T_INSIDE_PLAIN"],
		["SPK_TOLGA", "D10O_T_ASK_WHEN", _perde_ac.bind(true)], ["SPK_FATIH", "D10O_F_TOMORROW"], ["SPK_TOLGA", "D10O_T_END", _perde_ac.bind(false)]], 16.0)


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
	if id == "tepsi10":
		hud.set_prompt(tr("UI_PROMPT24O_TRAY") if phase == "mutfak" and not _tepsi_alindi else "")
		return
	if not _busy and phase == "free" and SPEAKERS.has(id) and id != "guards" and not (id == "aga" and _aga_mesgul) and _npc(id) != _sinavda:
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
	if id == "tepsi10" and phase == "mutfak":
		_tepsi_al()
		return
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
			if _npc(id) != _sinavda:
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
	player.global_position = _at(Vector3(0.5, 0, -37.5)) + Vector3(0, 0.1, 0)
	player.face(_at(AGA_POS) + Vector3(0, 1.6, 0))
	hud.bark("SPK_AGA", "D10O_A_SHOUT", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c10_01_kapi.png")
	player.global_position = _at(cameleer.position + Vector3(1.75, 0, 0.3)) + Vector3(0, 0.1, 0)
	player.face(cameleer.global_position + Vector3(0, 1.4, 0))
	cameleer.look_target = player
	cameleer.talking = true
	hud.bark("SPK_CAMELEER", "D10O_CAMELEER_2", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c10_02_deveci.png")
	cameleer.talking = false
	player.global_position = _at(Vector3(0.4, 0, AGA_POS.z + 2.4)) + Vector3(0, 0.1, 0)
	player.face(aga.global_position + Vector3(0, 1.5, 0))
	aga.talking = true
	hud.bark("SPK_AGA", "D10O_A_Q3_CAMEL", 30.0)
	hud.choose(["UI_CH10O_Q3_CAMEL_A", "UI_CH10O_Q3_CAMEL_B", "UI_CH10O_Q3_CAMEL_C", "UI_CH10O_Q3_IDK"], 9.0, 0)
	await get_tree().create_timer(0.8, false).timeout
	await _shot("c10_03_soru.png")
	hud.choose_cancel()
	aga.talking = false
	_gate_l.rotation.y = 1.5
	_gate_r.rotation.y = -1.5
	_golge_kur()
	player.global_position = _at(Vector3(0, 0, GATE_Z - 1.95)) + Vector3(0, 0.1, 0)
	player.face(fatih.global_position + Vector3(0, 1.5, 0))
	hud.set_objective("")
	hud.bark("SPK_FATIH", "D10O_F_TOMORROW", 30.0)
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c10_04_otag.png")
	get_tree().quit()
