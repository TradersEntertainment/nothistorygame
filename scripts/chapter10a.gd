extends Node3D
## Bölüm 10A — Arşiv (Tolga · 25 Nisan 1453). CHAPTERS Bölüm 10, STORY_BRANCHES Son 9.
##
## 9.5'te Theodoros'un teklifi kabul edildi: Tolga Bizans arşivinde "meslektaş".
##   1. Arşiv düzeni: masadaki dosyaları renk koduna göre üç rafa yerleştir (plaza yöntemi; 🧊 varsa
##      Rubik küpünün renkleri). Yanlış raf: Theodoros iç çeker.
##   2. Nihat belirir, arşivde Form Z-1'i görür: Zaman Bürosu'nun kuruluş belgesi. İmza yeri boş: "T."
##   3. "Yerel makam onayı": Nihat Tolga'yı otağa götürür, Fatih formu okur ve imzalar:
##      "Bürokrasinin en iyisi, kısa olanıdır."
##   4. ⏱ Tolga imzalar ("T.") → 10A.1 Büronun Kuruluşu (W8): ilk Büro toplantısı, gündem maddesi 1
##      ya da son anda reddeder ("Ben sigortacıyım.") → 10A.2 → Bölüm 11 → 12
##   --autotest[=refuse|next]   (varsayılan: 10A.1)

const BizansIc := preload("res://scripts/world/ist/bizans_ic_kit.gd")
const TABLE := Vector3(0.0, 0.0, -2.0)
const SHELVES := {"red": Vector3(-6.2, 0.0, -8.0), "blue": Vector3(0.0, 0.0, -10.6), "green": Vector3(6.2, 0.0, -8.0)}
const SHELF_COLORS := {"red": Color("c8323a"), "blue": Color("2f5fa8"), "green": Color("3a8a4a")}
const DOCS := ["red", "blue", "green", "blue", "red", "green"]
const FORM_AT := Vector3(-8.8, 2.2, -2.0)       # G26b: rafsız duvar aralığında, duvara asılı (rafın içinden geçiyordu)
const SHELF_PLANKS := [0.9, 1.8, 2.7]    # renk kodlu rafların kat yükseklikleri
const HEN_AT := Vector3(0.6, 3.53, -10.2) # "Rafta bir tavuk var": mavi rafın tepesinde, 1204'ten beri
const OTAG_OFFSET := Vector3(300.0, 0.0, 0.0)

var _held_doc: Node3D
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _busy := false
var _doc := -1                  # elimdeki dosyanın indeksi (-1 yok)
var _placed := 0
var _mistakes := 0
var theodoros: Person
var nihat: Person
var _scribes: Array[Person] = []
var archive: Node3D
var _env: WorldEnvironment
var hall: OtagHall
var _pile: Array[MeshInstance3D] = []
var _alinan := 0                # masadaki yığından alınan dosya
var _rafta: Array[Dictionary] = []      # {d, renk}
var _yerde: Array[Dictionary] = []      # tavuğun düşürdükleri {d, renk, no, yer, alan}
var _tavuk_devirdi := false
var _tavuk: Chicken
var _imzali: Node3D              # toplantıda elde taşınan imzalı form
var _form_resmi: Node3D
var _form_yazi: Node3D
var _form_t: Label3D
var _on_shelf := {}


func _ready() -> void:
	GameState.snapshot(10)
	_apply_autotest_setup()
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.interacted.connect(_on_interact)
	player.focus_changed.connect(_on_focus)
	player.frozen = true
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(GameState.telsiz_bag)
	hud.bag_locked = true
	hud.update_bag(GameState.bag)
	player.show_remote(true)
	_build_archive()
	theodoros = Person.new({"coat": Color("5a3a6a"), "pants": Color("3a2a4a"), "hat": "kamelaukion", "robe": Color("5a3a6a"),
		"beard": true, "hair": Color("6a6a6a"), "skin": Color("e0b08a")})
	theodoros.set_meta("spk", "SPK_THEODOROS")
	theodoros.position = TABLE + Vector3(-2.0, 0, 0.8)
	theodoros.look_target = player
	archive.add_child(theodoros)
	# Kâtipler: yüksek pulpitlerde kopya çıkarırlar (Nihat belirince dönüp bakarlar)
	for spec in [[TABLE + Vector3(3.2, 0, -1.6), Color("3a4a6a")], [TABLE + Vector3(-4.2, 0, -2.0), Color("6a4a2a")]]:
		var sc := Person.new({"coat": spec[1], "pants": (spec[1] as Color).darkened(0.3), "robe": spec[1], "hat": "hood", "beard": true})
		sc.set_meta("gderi_tip", "biz_kesis")      # G25b: kadro modeli tipi
		sc.position = spec[0]
		sc.rotation.y = PI
		archive.add_child(sc)
		sc.set_activity("write")
		Props.solid(archive, Vector3(0.8, 1.1, 0.5), (spec[0] as Vector3) + Vector3(0, 0.55, -0.6), Color("5a3a22"))
		Props.box(archive, Vector3(0.6, 0.02, 0.45), (spec[0] as Vector3) + Vector3(0, 1.12, -0.55), Color("efe6cf"), Vector3(-20, 0, 0))
		_scribes.append(sc)
	BizansIc.arsiv(archive, _pile, DOCS, _form_resmi, TABLE.y + 0.904)
	nihat = Person.new({"face": "nihat", "coat": Color("4a4a52"), "pants": Color("4a4a52"), "hat": "fedora", "mustache": true,
		"hair": Color("3a2a1e"), "skin": Color("ecb892")})
	nihat.visible = false
	add_child(nihat)
	if GameState.autotest:
		Engine.time_scale = 2.5
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _apply_autotest_setup() -> void:
	if not GameState.autotest:
		return
	GameState.chapter_outcomes[9] = "9.5"
	GameState.chapter_outcomes[6] = "6b.1"
	GameState.chapter_outcomes[4] = "4b.1"


func _d(sec: float) -> float:
	return 0.05 if GameState.autotest else sec


func _wait(sec: float) -> void:
	await get_tree().create_timer(_d(sec), false).timeout      # duraklatmada beklemez


# ================================================================ sahne

func _make_env() -> void:
	_env = WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("1a1410")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("c89868")
	e.ambient_light_energy = 0.55
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.4
	_env.environment = e
	add_child(_env)
	BizansIc.ic_ortam(e)


## Bizans arşivi: tavana kadar raflar, rulolar, mum ışığı, pencereden süzülen gün ışığı.
func _build_archive() -> void:
	var bz := BizansIc.var_mi("arsiv_oda")      # F2: oda ve eşya kitten (görünüş); çarpışma, etkileşim ve lambalar burada aynen
	if not bz:
		GModel.on_yukle(["rulo_rafi2", "ordugah_tezgah", "arsiv_samdan", "arsiv_tavan_kandili", "arsiv_ikona", "arsiv_kursu", "arsiv_yazi_masasi", "arsiv_muhur_presi", "arsiv_belge_sandigi", "arsiv_kodeks_yigini", "arsiv_tomar_sepeti", "arsiv_harita_masasi"])      # G26: modeller iş parçacıklarında önden (yükleme bütçesi)
	archive = Node3D.new()
	add_child(archive)
	Audio.voice_space("hall")
	_make_env()
	var a := archive
	# G26b (DÜZELTME 20): oda tek üslupta: zemin `arsiv_zemin`, duvarlar `arsiv_duvar` (dokulu dörtgenler; kutular çarpışma
	# için yerinde, ağları gizli), tavan ve kirişler ahşap; tomar rafları `rulo_rafi2` (gerçek ölçü). Doku/model yoksa
	# bugünkü oda (oda başına ya hep ya hiç).
	var dk := _dokulu() or bz
	var zb := Props.solid(a, Vector3(18, 0.2, 26), Vector3(0, -0.1, -2), Color.WHITE)
	Props.set_pattern(zb, Color("b8a888"), "marble")
	var duvarlar: Array = []
	for w in [[Vector3(18, 7, 0.3), Vector3(0, 3.5, -13)], [Vector3(0.3, 7, 26), Vector3(-9, 3.5, -2)], [Vector3(0.3, 7, 26), Vector3(9, 3.5, -2)],
			[Vector3(18, 7, 0.3), Vector3(0, 3.5, 9)]]:
		var wb := Props.solid(a, w[0], w[1], Color.WHITE)
		Props.set_pattern(wb, Color("d8c8a8"), "plaster")
		duvarlar.append(wb)
	var tv := Props.box(a, Vector3(18, 0.3, 26), Vector3(0, 7.0, -2), Color("6a4a30"))
	var kirisler: Array = []
	for x in [-6.0, -2.0, 2.0, 6.0]:
		kirisler.append(Props.box(a, Vector3(0.3, 0.4, 26), Vector3(x, 6.7, -2), Color("4a3020")))
	if dk:
		MekanDoku.gizle(zb)
		MekanDoku.zemin(a, Vector3(0, 0.002, -2), Vector2(18, 26), "arsiv_zemin", Color(1.05, 1.0, 0.95))
		for wb: Node in duvarlar:
			MekanDoku.gizle(wb)
		var ton := Color(1.05, 1.0, 0.94)
		MekanDoku.duvar(a, Vector3(8.85, 0, -12.85), Vector3(-8.85, 0, -12.85), 0.0, 6.85, "arsiv_duvar", ton, -1.0, 2.0, 0.0, true)
		MekanDoku.duvar(a, Vector3(-8.85, 0, -12.85), Vector3(-8.85, 0, 8.85), 0.0, 6.85, "arsiv_duvar", ton, -1.0, 2.0, 0.3, true)
		MekanDoku.duvar(a, Vector3(8.85, 0, 8.85), Vector3(8.85, 0, -12.85), 0.0, 6.85, "arsiv_duvar", ton, -1.0, 2.0, 0.7, true)
		MekanDoku.duvar(a, Vector3(-8.85, 0, 8.85), Vector3(8.85, 0, 8.85), 0.0, 6.85, "arsiv_duvar", ton, -1.0, 2.0, 0.5, true)
		MekanDoku.gizle(tv)
		# tavan kalasları x boyunca (90°): döndürülmüş dikdörtgenin boyu (26, 18) → dünya x 18, z 26 (arka duvarın üstü açık kalıyordu)
		MekanDoku.zemin(a, Vector3(0, 6.85, -2), Vector2(26, 18), "ahsap_doseme", Color(0.75, 0.68, 0.6), 1.5, 90.0, true)
		for kb: MeshInstance3D in kirisler:
			MekanDoku.giydir(kb, "ahsap_doseme", Color(0.8, 0.72, 0.62))
	# Duvar rafları, rulolar
	var rng := RandomNumberGenerator.new()
	rng.seed = 1204
	for side in [-1, 1]:
		for z in range(-11, 8, 3):
			if dk and side == -1 and z == -2:
				continue          # G26b: belge panosunun duvarı (FORM_AT): rafsız
			var rb := Props.solid(a, Vector3(0.6, 5.6, 2.6), Vector3(side * 8.5, 2.8, z), Color("5a3a24"))      # rafın içine yürünmesin
			if dk:
				# G26b: yuva (0,6 × 5,6 × 2,6) başına 2 × 2 `rulo_rafi2` (2,2 × 1,2 × 0,4 m; yan yana iki, üst üste iki kat),
				# arkası duvarda (iç yüz ±8,85), sıra ve ton farkı (yan yana özdeş görünmesin)
				rb.get_child(0).visible = false
				rb.scale = Vector3(0.75, 1.0, 1.0)
				rb.position.x = side * 8.6
				if bz:
					continue
				for kat in 2:
					for yn in 2:
						var tn: Color = [Color.WHITE, Color(0.9, 0.86, 0.8), Color(0.95, 0.92, 0.88)][(kat + yn * 2 + absi(int(z))) % 3]
						var hd := GModel.gercek_hedef("rulo_rafi2", {"on": "+x", "kat": "ahsap", "ton": tn})
						GModel.koy(a, "rulo_rafi2", Vector3(side * 8.64, kat * 2.2, z - 0.61 + yn * 1.22), 90.0 * side, hd)
				continue
			# G26: tomar rafı modeli (4,3 m; arkası duvara 0,15 m gömülü, önü x = ±7,88); önündeki şerit de katı (görünmez)
			var gm := GModel.koy(a, "arsiv_raf_tomarlar", Vector3(side * 8.44, 0, z), 90.0 * side, {"on": "+x", "uyum": "boy", "boy": 4.3, "kat": "ahsap"})
			if gm != null:
				rb.get_child(0).visible = false
				var on := Props.solid(a, Vector3(0.34, 4.3, 2.6), Vector3(side * 8.04, 2.15, z), Color.WHITE)
				on.get_child(0).visible = false
			for shelf in 5:
				for k in 4:
					var col: Color = [Color("efe6cf"), Color("e0d4b0"), Color("d8c8a0")][rng.randi() % 3]
					if gm == null:
						Props.cyl(a, 0.12, 0.5, Vector3(side * 8.25, 0.5 + shelf * 1.1, z - 0.9 + k * 0.6), col, Vector3(0, 0, 90), 6)
	# Üç renk kodlu raf (Tolga'nın sistemi)
	# Açık raf: arka pano, yan dikmeler, üç kat; üstlerinde eski dosyalar ve rulolar (boş duvar gibi durmasın)
	for id in SHELVES:
		var p: Vector3 = SHELVES[id]
		var wood := Color("6a4a2c")
		var parcalar: Array = []
		var body := Props.solid(a, Vector3(3.0, 3.2, 0.1), p + Vector3(0, 1.6, -0.35), wood.darkened(0.25))
		parcalar.append(body.get_child(0))
		for sx in [-1.45, 1.45]:
			parcalar.append(Props.box(a, Vector3(0.1, 3.2, 0.8), p + Vector3(sx, 1.6, 0), wood))
		for py: float in SHELF_PLANKS:
			parcalar.append(Props.box(a, Vector3(2.9, 0.06, 0.75), p + Vector3(0, py, 0), wood.lightened(0.05)))
		parcalar.append(Props.box(a, Vector3(3.0, 0.08, 0.8), p + Vector3(0, 3.2, 0), wood))
		if dk:
			# G26b: oynanış rafı (kat yükseklikleri ve etkileşim kutusu değişmez) ahşap dokulu (tek görsel dil; KARARLARIM 6)
			for pc: MeshInstance3D in parcalar:
				MekanDoku.giydir(pc, "ahsap_doseme", Color(0.95, 0.85, 0.72))
		# Alt ve üst katlarda eski dosyalar, rulolar; orta kat Tolga'nın sistemine boş bırakılır
		for py: float in [SHELF_PLANKS[0], SHELF_PLANKS[2]]:
			for k in 7:
				var x := -1.2 + k * 0.4
				if rng.randf() < 0.55:
					Props.box(a, Vector3(0.08, 0.34, 0.5), p + Vector3(x, py + 0.2, 0), [Color("8a6a44"), Color("6a4a30"), Color("a88a5a")][rng.randi() % 3], Vector3(0, 0, rng.randf_range(-8, 8)))
				else:
					Props.cyl(a, 0.08, 0.5, p + Vector3(x, py + 0.11, 0), Color("efe6cf"), Vector3(90, 0, 0), 6)
		# 0.99.136 (Fable ikinci göz: "neon şerit, kutu"): renk kodu oynanış işareti olarak kalır, ama ışımayan, boyası
		# hafif solmuş ahşap levha; arkasında koyu ahşap çerçeve
		Props.box(a, Vector3(3.22, 0.45, 0.04), p + Vector3(0, 3.35, 0.395), Color("3e2c1c"))
		var renk: Color = (SHELF_COLORS[id] as Color).lerp(Color("6a5a48"), 0.22)
		var lbl := Props.box(a, Vector3(3.06, 0.33, 0.05), p + Vector3(0, 3.35, 0.42), renk)
		lbl.material_override = Props.mat(renk, 0.0)
		Props.interactable(a, "shelf_" + id, Vector3(3.0, 3.0, 1.4), p + Vector3(0, 1.5, 0.5))
	# 1204'ten beri rafta oturan tavuk
	var hen := Chicken.new()
	hen.position = HEN_AT
	hen.rotation.y = 0.4
	hen.scale = Vector3.ONE * 1.5
	a.add_child(hen)
	_tavuk = hen
	# Masa, mühür, dosya yığını
	var ms := Props.solid(a, Vector3(3.2, 0.9, 1.6), TABLE + Vector3(0, 0.45, 0), Color("6a4a30"))
	# G26b: masa sehpalı ahşap tezgâh (`ordugah_tezgah` ×1,2: 2,4 × 0,87 m, üstü 0,9 m; belge yığını ve mühür üstünde)
	if dk and (bz or GModel.koy(a, "ordugah_tezgah", TABLE, 0.0, GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 1.2})) != null):
		ms.get_child(0).visible = false
		ms.scale = Vector3(0.75, 1.0, 0.55)
	Props.cyl(a, 0.1, 0.12, TABLE + Vector3(0.9 if dk else 1.1, 0.96, 0.3), Color("8a2b22"), Vector3.ZERO, 8)
	for i in DOCS.size():
		var d := Props.box(a, Vector3(0.55, 0.06, 0.4), TABLE + Vector3(-0.5, 0.94 + i * 0.07, -0.1), SHELF_COLORS[DOCS[i]].lightened(0.25))
		_pile.append(d)
	Props.interactable(a, "table", Vector3(3.2, 1.2, 1.8), TABLE + Vector3(0, 0.8, 0))
	Props.interactable(a, "form", Vector3(0.7, 1.9, 1.5), FORM_AT + Vector3(0.25, -0.25, 0))
	# Form Z-1: çerçeveli, duvarda (Büro'nun odasındakinin aslı)
	Props.box(a, Vector3(0.08, 1.5, 1.1), FORM_AT, Color("c8a040"))
	if ResourceLoader.exists("res://assets/art/posters/form_z1.svg"):
		_form_resmi = Props.picture(a, "res://assets/art/posters/form_z1.svg", 0.9, FORM_AT + Vector3(0.06, 0, 0), Vector3(0, 90, 0))
		# Resmin yazıları oyunda çizilmiyor (svg yazısı): başlığı burada. İmza yeri boş; "T." toplantıda, Tolga asınca gelir
		_form_yazi = Node3D.new()
		a.add_child(_form_yazi)
		_form_yazi.position = FORM_AT + Vector3(0.068, 0, 0)
		_form_yazi.rotation_degrees = Vector3(0, 90, 0)
		Props.label(_form_yazi, "ZAMAN BÜROSU", Vector3(0, 0.49, 0), 26, Color("1d2330"), Vector3.ZERO, 0.6)
		Props.label(_form_yazi, "FORM Z-1", Vector3(0, 0.395, 0), 52, Color("1d2330"), Vector3.ZERO, 0.62)
		_form_t = Props.label(_form_yazi, "T.", Vector3(0.16, -0.385, 0), 60, Color("20264a"), Vector3(0, 0, 8), 0.3)
		_form_t.visible = false
	else:
		Props.box(a, Vector3(0.02, 1.3, 0.9), FORM_AT + Vector3(0.05, 0, 0), Color("efe6cf"))
	# Mumlar ve pencere ışığı
	var mumlar := [TABLE + Vector3(-1.3, 1.0, 0.5), TABLE + Vector3(1.3, 1.0, -0.5), Vector3(-6.5, 2.2, 4.0), Vector3(6.5, 2.2, 4.0)]
	if dk:
		# G26b: masa mumları tezgâhın üstünde; ayaklı şamdan gerçek boyda (1,5 m; mum ucu ve ışık 1,5 m'de), kitap
		# yığınından uzak
		mumlar = [TABLE + Vector3(-1.0, 0.92, 0.25), TABLE + Vector3(1.0, 0.92, -0.25), Vector3(-6.0, 1.5, 5.0), Vector3(6.0, 1.5, 4.2)]
	for p in mumlar:
		# G26: duvar mumları (havada duruyordu) yerde ayaklı şamdan modeli; mum ucu aynı yükseklikte, ışık aynı
		var smd: Node3D = null
		if p.y > 1.2 and not bz:
			smd = GModel.koy(a, "arsiv_samdan", Vector3(p.x, 0, p.z), 0.0, {"uyum": "boy", "boy": p.y, "kat": "metal"})
		if smd == null:
			Props.cyl(a, 0.04, 0.2, p, Color("f4f1ea"), Vector3.ZERO, 6)
			var fl := Flame.tongue(a, p + Vector3(0, 0.09, 0), 0.06, 0.115)      # parlak top yerine mum alevi
			fl.material_override = Flame.mat("flame", 2.2, Color("fff6cc"), Color("ffa634"))
		var l := OmniLight3D.new()
		l.position = p + Vector3(0, 0.3, 0)
		l.light_color = Color("ffc070")
		l.light_energy = 1.0
		l.omni_range = 6.0
		a.add_child(l)
	_arsiv_esya(a)
	var shaft := SpotLight3D.new()
	shaft.position = Vector3(0, 6.6, -2)
	shaft.rotation_degrees = Vector3(-90, 0, 0)
	shaft.spot_angle = 40.0
	shaft.spot_range = 10.0
	shaft.light_energy = 2.0
	shaft.light_color = Color("fff0d8")
	a.add_child(shaft)


## G26b: oda dokulu mu (paket dokuları ve raf modeli var; bayrak açık)
func _dokulu() -> bool:
	return GModel.acik() and MekanDoku.var_mi("arsiv_duvar") and MekanDoku.var_mi("arsiv_zemin") and GModel.var_mi("rulo_rafi2") and GModel.var_mi("ordugah_tezgah")


## G26: arşivin eşyası (G-model; bayrak kapalıysa yok). Oyuncu yolları (masa, üç renkli raf, tavuk) açık kalır: eşya duvar
## diplerinde ve köşelerde; çarpışma görünmez kutular. Tavan kandili kirişe asılı (üst halkası kirişin altında).
func _arsiv_esya(a: Node3D) -> void:
	var liste := [
		# [model, konum, yaw, hedef, çarpışma kutusu (boş: yok)]
		# G26b: tavan kandili ≤ 0,8 m, alt ucu 2,8 m; kirişe zincirle (aşağıda)
		["arsiv_tavan_kandili", Vector3(2.0, 2.8, -2.0), 0.0, {"uyum": "boy", "boy": 0.8, "kat": "metal", "gomme": 0.0}, Vector3.ZERO],
		["arsiv_tavan_kandili", Vector3(-2.0, 2.8, 4.0), 30.0, {"uyum": "boy", "boy": 0.8, "kat": "metal", "gomme": 0.0}, Vector3.ZERO],
		["arsiv_ikona", Vector3(-3.4, 1.45, -12.68), 180.0, {"on": "+x", "uyum": "boy", "boy": 1.5, "kat": "ahsap"}, Vector3.ZERO],
		["arsiv_ikona", Vector3(3.4, 1.45, -12.68), 180.0, {"on": "+x", "uyum": "boy", "boy": 1.5, "kat": "ahsap"}, Vector3.ZERO],
		["arsiv_kursu", Vector3(-3.0, 0, 6.6), 0.0, {"on": "+x", "uyum": "boy", "boy": 1.25, "kat": "ahsap"}, Vector3(0.7, 1.25, 0.7)],
		["arsiv_yazi_masasi", Vector3(4.2, 0, 7.6), 180.0, {"on": "+x", "uyum": "boy", "boy": 1.2, "kat": "ahsap"}, Vector3(1.1, 1.0, 0.9)],
		["arsiv_muhur_presi", Vector3(-6.6, 0, -12.1), 180.0, {"on": "+x", "uyum": "boy", "boy": 1.7, "kat": "ahsap"}, Vector3(1.0, 1.7, 0.8)],
		["arsiv_belge_sandigi", Vector3(6.9, 0, -12.2), 180.0, {"on": "+x", "uyum": "boy", "boy": 0.85, "kat": "ahsap"}, Vector3(1.0, 0.7, 0.8)],
		["arsiv_kodeks_yigini", Vector3(-7.2, 0, 2.6), 0.0, {"uyum": "boy", "boy": 0.8, "kat": "ahsap"}, Vector3(0.7, 0.8, 0.7)],
		["arsiv_tomar_sepeti", Vector3(7.25, 0, 5.6), 0.0, {"uyum": "boy", "boy": 0.75, "kat": "ahsap"}, Vector3(0.7, 0.75, 0.7)],
		["arsiv_tomar_sepeti", Vector3(-7.2, 0, -6.5), 70.0, {"uyum": "boy", "boy": 0.7, "kat": "ahsap"}, Vector3(0.7, 0.7, 0.7)],
		["arsiv_harita_masasi", Vector3(6.3, 0, 1.6), 0.0, {"uyum": "boy", "boy": 0.95, "kat": "ahsap"}, Vector3(1.1, 0.9, 2.2)],
	]
	var bz := BizansIc.var_mi("arsiv_oda")
	for e: Array in liste:
		var h: Node3D = null if bz else GModel.koy(a, String(e[0]), e[1], float(e[2]), e[3])
		if h != null and String(e[0]) == "arsiv_tavan_kandili":
			# zincir (r 0,02) kandilin tepesinden kirişin altına (6,5 m)
			var ky: float = (e[1] as Vector3).y + 0.8
			Props.cyl(a, 0.02, 6.5 - ky, Vector3((e[1] as Vector3).x, (ky + 6.5) * 0.5, (e[1] as Vector3).z), Color("3a3a3a"), Vector3.ZERO, 4)
		if (h == null and not bz) or (e[4] as Vector3) == Vector3.ZERO:
			continue
		var bx: Vector3 = e[4]
		var b := Props.solid(a, bx, (e[1] as Vector3) + Vector3(0, bx.y * 0.5, 0), Color.WHITE, Vector3(0, float(e[2]), 0))
		b.get_child(0).visible = false
		b.set_meta("no_climb", true)


# ================================================================ ana akış

func _run() -> void:
	hud.set_fade(1.0)
	Audio.music("byzantium")
	await hud.card([[tr("UI_CH10A_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH10A_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.6)
	hud.clear_card()
	player.global_position = TABLE + Vector3(0.8, 0.1, 3.0)
	player.face(theodoros.global_position + Vector3(0, 1.5, 0))
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	await _t("D10A_T_00_GATE")          # 9.5: ordugâhtan arşive geçiş (cephe hattı hiç anılmıyordu)
	var cube := "cube" in GameState.bag
	# Sözün gerisi oyuncu serbestken, hedef ekrandayken söylenir (34 sn donuk giriş; iş en sonda söyleniyordu). Tavuğu
	# Theodoros gösterir: oyuncunun başı zorla çevrilmez
	phase = "free"
	player.frozen = false
	_update_objective()
	hud.soz_akisi([["SPK_THEODOROS", "D10A_TH_01"], ["SPK_TOLGA", "D10A_T_02"],
		["SPK_THEODOROS", "D10A_TH_03", func():
			theodoros.look_target = _tavuk
			theodoros.emote("point")],
		["SPK_TOLGA", "D10A_T_04_CUBE" if cube else "D10A_T_04", func():
			theodoros.look_target = player
			if cube and _doc < 0:      # "(Rubik küpünü çıkarır)": elinde dosya yoksa küp görünür
				player.show_prop("cube", 3.2)],
		["SPK_THEODOROS", "D10A_TH_05"]], {"konusan": theodoros, "menzil": 14.0})
	if GameState.autotest:
		while hud.chain_busy():      # test botu ışınlanır: konuşan görüşten çıkmasın
			await get_tree().process_frame
		await _auto_sort()
	while phase == "free":
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	await _nihat_arrives()
	await _otag()
	await _sign()
	await _end_chapter()


func _update_objective() -> void:
	var line := tr("UI_OBJ10A") % [_placed, DOCS.size()]
	if not _yerde.is_empty():
		line = tr("UI_OBJ10A_TAVUK") % [_yerde.size(), _placed, DOCS.size()]
		if _doc < 0:
			hud.set_objective(line, (_yerde[0]["d"] as Node3D).global_position + Vector3(0, 0.35, 0), 0.0)
			return
	if _doc >= 0:
		line += "\n" + tr("UI_OBJ10A_HOLD") % tr("UI_CH10A_COLOR_" + String(DOCS[_doc]).to_upper())
	# Elde dosya yokken masayı göster; rafı bulmak (renk eşleştirme) oyuncuda
	hud.set_objective(line, hud.spot("table") if _doc < 0 else null, 0.3)


# ---------------------------------------------------------------- dosya düzeni

func _take() -> void:
	if _doc >= 0 or _alinan >= DOCS.size():
		return
	# Yığının en üstünden alınır (alttan alınca üsttekiler havada kalıyordu)
	_doc = DOCS.size() - 1 - _alinan
	_alinan += 1
	_pile[_doc].visible = false
	_ele_al()


## Tavuğun düşürdüğü dosya yerden alınır
func _yerden(i: int) -> void:
	if _doc >= 0:
		return
	for k in _yerde.size():
		var y: Dictionary = _yerde[k]
		if int(y["no"]) != i:
			continue
		_yerde.remove_at(k)
		_doc = DOCS.find(String(y["renk"]))
		(y["alan"] as Node).queue_free()
		(y["d"] as Node).queue_free()
		_ele_al()
		return


func _ele_al() -> void:
	Audio.sfx("paper_tear", -16.0, 1.6)
	# Dosya elde taşınır (yığından kaybolup rafta beliriyordu)
	player.hand_gesture("reach")
	_held_doc = Node3D.new()
	Props.box(_held_doc, Vector3(0.05, 0.22, 0.3), Vector3.ZERO, SHELF_COLORS[String(DOCS[_doc])].lightened(0.25))
	EsyaModel.k38_el(_held_doc, "dosya", Transform3D.IDENTITY, {"ton": SHELF_COLORS[String(DOCS[_doc])].lightened(0.25)})
	Props.strip_outlines(_held_doc)
	player.hold_model(_held_doc)
	_held_doc.position = Vector3(0.14, -0.28, -0.45)
	_held_doc.rotation = Vector3(0.2, 0.5, 0)
	_update_objective()


func _place(shelf: String) -> void:
	if _doc < 0:
		hud.bark("SPK_THEODOROS", "D10A_TH_EMPTY", 2.5)
		return
	var want: String = DOCS[_doc]
	if shelf != want:
		_mistakes += 1
		_yanlis_raf()
		hud.bark("SPK_THEODOROS", "D10A_TH_WRONG_%d" % mini(_mistakes, 3), 3.0)
		return
	var p: Vector3 = SHELVES[shelf]
	var n: int = _on_shelf.get(shelf, 0)
	_on_shelf[shelf] = n + 1
	# Orta katta, yan yana dik duran klasörler; yerine süzülerek oturur
	var spot := p + Vector3(-0.8 + n * 0.55, SHELF_PLANKS[1] + 0.2, 0.05)
	var doc := Props.box(archive, Vector3(0.1, 0.36, 0.5), spot + Vector3(0, 0.25, 0.5), SHELF_COLORS[shelf].lightened(0.25))
	if is_instance_valid(_held_doc):
		# Elden rafa: eldeki dosyanın yerinden süzülür
		doc.global_position = _held_doc.global_position
		_held_doc.queue_free()
		player.hand_gesture("reach")
	BizansIc.dosya(doc, shelf, true)
	var tw := create_tween()
	tw.tween_property(doc, "position", spot, _d(0.35)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	Vfx.dust(archive, spot + Vector3(0, 0.05, 0.2), 0.35)
	Audio.sfx("stamp", -10.0)
	_placed += 1
	_doc = -1
	_rafta.append({"d": doc, "renk": shelf})
	_update_objective()
	if _placed == 4 and not _tavuk_devirdi:
		_tavuk_devirdi = true
		_tavuk_devir()
	if _placed == 2:
		hud.bark("SPK_THEODOROS", "D10A_TH_PROGRESS", 3.5)
	if _placed >= DOCS.size():
		_busy = true
		player.frozen = true
		hud.set_objective("")
		await _th("D10A_TH_DONE_%s" % ("CLEAN" if _mistakes == 0 else "MESSY"))
		await _t("D10A_T_DONE")
		phase = "sorted"
		_busy = false


## "O tavuk 1204'ten beri orada": dördüncü dosyanın gürültüsüne uyanır, raftan uçar, iki dosyayı yere devirir. Oyuncu onları
## toplayıp yeniden dizer (altı kez aynı işti, hiçbir şey ters gitmiyordu)
func _tavuk_devir() -> void:
	_busy = true
	hud.set_prompt("")
	await _wait(0.5)
	Audio.sfx("chicken", -2.0)
	theodoros.look_target = _tavuk
	theodoros.emote("surprise")
	for s in _scribes:
		s.look_target = _tavuk
	var son := Vector3(2.7, 0.0, -6.4)
	_tavuk.flapping = true
	var bas := _tavuk.position
	var tw := create_tween()
	tw.tween_method(func(u: float):
		if is_instance_valid(_tavuk):
			_tavuk.position = bas.lerp(son, u) + Vector3(0, sin(u * PI) * 0.7, 0)
			_tavuk.rotation.y = lerp_angle(0.4, atan2(son.x - bas.x, son.z - bas.z), u), 0.0, 1.0, _d(1.3))
	Vfx.dust(archive, bas + Vector3(0, 0.1, 0.3), 0.7)
	# Önce mavi raftaki (tavuğun ayağının altındaki), sonra yanından geçtiği yeşil raftaki dosya düşer
	for k in 2:
		var renk: String = ["blue", "green"][k]
		for i in range(_rafta.size() - 1, -1, -1):
			if _rafta[i]["renk"] != renk:
				continue
			var d: MeshInstance3D = _rafta[i]["d"]
			_rafta.remove_at(i)
			_placed -= 1
			_on_shelf[renk] = int(_on_shelf.get(renk, 1)) - 1
			var yer := (SHELVES[renk] as Vector3) + Vector3(-0.5 + k * 0.3, 0.07, 2.0)
			var dt := d.create_tween()
			dt.tween_interval(_d(0.25 + k * 0.5))
			dt.tween_property(d, "position", d.position + Vector3(0, 0.05, 0.5), _d(0.16))
			dt.tween_property(d, "position", yer, _d(0.4)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			dt.parallel().tween_property(d, "rotation", Vector3(0, 0.5 + k * 0.9, 0), _d(0.4))
			dt.tween_callback(Audio.sfx.bind("land_thud", -12.0, 1.5))
			dt.tween_callback(func(): Vfx.dust(archive, yer, 0.4))
			_yerde.append({"d": d, "renk": renk, "no": k, "yer": yer})
			break
	await _wait(1.7)
	if not is_inside_tree():
		return
	for e: Dictionary in _yerde:
		e["alan"] = Props.interactable(archive, "yerde_%d" % int(e["no"]), Vector3(1.0, 0.9, 1.0), (e["yer"] as Vector3) + Vector3(0, 0.4, 0))
	if is_instance_valid(_tavuk):
		_tavuk.flapping = false
		_tavuk.position = son
		_tavuk.yard = Rect2(1.6, -7.6, 3.0, 3.2)      # yerde gezinir: "Tavuk hariç"
		_tavuk._catch_cd = 1.0e9
	theodoros.look_target = player
	for s in _scribes:
		s.look_target = null
	_busy = false
	_update_objective()
	_on_focus(player.focus_id)


## Yanlış raf: dosya rafa uzanır, geri çekilir (Theodoros'un sözü konuşma sürerken gecikebiliyor, hiçbir şey olmamış gibiydi)
func _yanlis_raf() -> void:
	Audio.sfx("wood_creak", -14.0, 1.7)
	if not is_instance_valid(_held_doc) or GameState.autotest:
		return
	var d := _held_doc
	var p0 := Vector3(0.14, -0.28, -0.45)
	var tw := d.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(d, "position", p0 + Vector3(-0.1, 0.12, -0.28), 0.16)
	tw.tween_property(d, "position", p0 + Vector3(-0.06, 0.1, -0.22), 0.07)
	tw.tween_property(d, "position", p0 + Vector3(-0.1, 0.12, -0.28), 0.07)
	tw.tween_property(d, "position", p0, 0.24)


func _auto_sort() -> void:
	while _placed < DOCS.size():
		while _busy:
			await get_tree().process_frame
		if phase != "free":
			return
		if _yerde.is_empty():
			_take()
		else:
			_yerden(int(_yerde[0]["no"]))
		await _wait(0.1)
		await _place(String(DOCS[_doc]))
		await _wait(0.1)


# ---------------------------------------------------------------- Nihat ve Form Z-1

func _nihat_arrives() -> void:
	# Işınlanarak gelir: ışık patlaması, yerde genişleyen halka, havalanan kâğıtlar; herkes dönüp bakar
	var at := Vector3(0, 0, 7.5)
	player.face(at + Vector3(0, 1.5, 0))
	Audio.sfx("machine_jump", -4.0)
	var flash := OmniLight3D.new()
	flash.position = at + Vector3(0, 1.4, 0)
	flash.light_color = Color("bfe8ff")
	flash.light_energy = 8.0
	flash.omni_range = 14.0
	add_child(flash)
	var ring := Props.ring(self, 0.2, 0.35, at + Vector3(0, 0.05, 0), Color("7ad8ff"), Vector3.ZERO, 3.0)
	var column := Props.cyl(self, 0.7, 3.0, at + Vector3(0, 1.5, 0), Color(0.6, 0.9, 1.0, 0.5), Vector3.ZERO, 16)
	column.material_override = Props.mat(Color(0.6, 0.9, 1.0, 0.45), 3.0, true, "", false)
	Vfx.stars(self, at + Vector3(0, 1.2, 0))
	for k in 8:
		var pg := Props.box(self, Vector3(0.22, 0.004, 0.3), at + Vector3(randf_range(-1.5, 1.5), 0.9, randf_range(-1.5, 1.5)), Color("f4f1ea"), Vector3(randf_range(-60, 60), randf_range(0, 180), 0))
		var ptw := pg.create_tween()
		ptw.tween_property(pg, "position", pg.position + Vector3(randf_range(-2, 2), randf_range(1.5, 3.0), randf_range(-2, 2)), _d(0.7)).set_ease(Tween.EASE_OUT)
		ptw.parallel().tween_property(pg, "rotation", Vector3(randf_range(-3, 3), randf_range(-3, 3), 0), _d(0.7))
		ptw.tween_property(pg, "position:y", 0.02, _d(1.4)).set_trans(Tween.TRANS_SINE)
	player.shake(0.4)
	var fx := create_tween().set_parallel(true)
	fx.tween_property(ring, "scale", Vector3.ONE * 9.0, _d(0.6))
	fx.tween_property(flash, "light_energy", 0.0, _d(0.9))
	fx.tween_property(column, "scale", Vector3(0.1, 1.4, 0.1), _d(0.5))
	await get_tree().create_timer(_d(0.25), false).timeout
	nihat.visible = true
	nihat.position = at
	nihat.face_toward(player.global_position)      # ışıktan çıkınca yüzü Tolga'ya dönük (sırtı dönük çıkıyordu)
	nihat.look_target = player
	if fx.is_running():
		await fx.finished
	ring.queue_free()
	column.queue_free()
	flash.queue_free()
	for p in [theodoros] + _scribes:
		(p as Person).set_activity("")
		(p as Person).look_target = nihat
		(p as Person).emote("surprise")
	await _n("D10A_N_01")
	# Tolga Nihat'ı ilk kez görüyor (Bölüm 7'de onu yalnız uzaktan izledi): önce adını öğrenir
	await _t("D10A_T_N_02_NEW")
	if Stage.fast():
		await Stage.approach(nihat, player.global_position, 2.0)
		await _n("D10A_N_INTRO")
	else:
		Stage.approach(nihat, player.global_position, 2.0)      # tanışma 6.6 m öteden olmasın: konuşarak Tolga'nın yanına gelir (6 sn susup yürüyordu)
		player.frozen = false      # Nihat gelirken oyuncu serbest
		await _n("D10A_N_INTRO")
		await Stage.settle(nihat)
	await _n("D10A_N_03")
	# Yürürken gittiği yere bakar (Tolga'ya bakarak yan yana kayıyordu)
	nihat.look_target = null
	nihat.face_toward(FORM_AT * Vector3(1, 0, 1) + Vector3(1.4, 0, 0.6))
	var tw := create_tween()
	tw.tween_property(nihat, "position", FORM_AT * Vector3(1, 0, 1) + Vector3(1.4, 0, 0.6), _d(2.0))
	if GameState.autotest:
		await tw.finished
		nihat.face_toward(FORM_AT)
		player.face(FORM_AT)
		await _n("D10A_N_FORM_1")
		await _n("D10A_N_FORM_2")
	else:
		# Oyuncu serbest: Nihat'ın donup kaldığı çerçeveye kendisi gidip bakar (son dosyadan imzaya iki dakika kıpırdayamıyordu)
		player.frozen = false
		hud.set_objective(tr("UI_OBJ10A_FORM"), FORM_AT, 0.0)
		await tw.finished
		nihat.face_toward(FORM_AT)
		phase = "form"
		hud.say_chain([["SPK_NIHAT", "D10A_N_FORM_1"], ["SPK_NIHAT", "D10A_N_FORM_2"]])
		while phase == "form" or hud.chain_busy():
			await get_tree().process_frame
		hud.set_objective("")
		player.frozen = true
	nihat.look_target = player
	# Soru doğrudan Tolga'ya: Tolga çerçevenin önündeki Nihat'ın yanına gider (7.7 m öteden soruluyordu)
	await Stage.walk_player(player, nihat.global_position, 2.2, nihat.global_position + Vector3(0, 1.5, 0), 4.0)
	nihat.face_toward(player.global_position)
	player.face(nihat.global_position + Vector3(0, 1.5, 0))
	await _n("D10A_N_FORM_3")
	await _t("D10A_T_FORM_4")
	player.frozen = GameState.autotest
	await _th("D10A_TH_FORM_5")
	await _n("D10A_N_FORM_6")
	player.frozen = true


## "Yerel makam onayı": otağda Fatih formu okur ve imzalar.
func _otag() -> void:
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH10A_OTAG"), 28, Color("f2e6c9")], [tr("UI_CH10A_OTAG_SUB"), 18, Color(1, 1, 1, 0.7)]], 2.2)
	hud.clear_card()
	await GameState.kurulum_perdesi_bekle(scene_file_path, "otag")
	archive.visible = false
	_env.queue_free()
	hall = OtagHall.new()
	hall.position = OTAG_OFFSET
	add_child(hall)
	# Nihat Tolga'nın önünde, sağda: Fatih'le birlikte kadrajda (arkasında kalıyordu); elinde Form Z-1
	# Girişten birlikte yürürler; kararma açılınca oyuncu kendisi kürsünün önüne gelir
	var yuru := not GameState.autotest
	nihat.position = OTAG_OFFSET + (OtagHall.ENTRY + Vector3(1.0, 0, -1.4) if yuru else Vector3(1.3, 0, -2.6))
	player.global_position = OTAG_OFFSET + (OtagHall.ENTRY if yuru else OtagHall.TOLGA_SPOT) + Vector3(0, 0.05, 0)
	player.face(hall.fatih.global_position + Vector3(0, 1.7, 0))
	hall.fatih.look_target = player
	nihat.look_target = null if yuru else hall.fatih
	nihat.hold_item(Handover.form_model(), true, false)
	# Nihat formu gösterirken ve iç oğlanı alıp götürürken oyuncunun eli ve eşyası kadrajdan iner (formu örtüyordu)
	player.tuck_hand(true)
	Audio.music("audience")          # huzurun müziği (arşivin Bizans müziği sürüyordu)
	await GameState.kurulum_perdesi_kapat()
	await hud.fade_to(0.0, 0.8)
	if yuru:
		var nw := Walker.go(nihat, OTAG_OFFSET + Vector3(1.3, 0, -2.6), 1.35)
		_nihat_arz(nw)
		await hall.huzura_yuru(player, hud)
		player.face(hall.fatih.global_position + Vector3(0, 1.7, 0))
		while not _arz_bitti:
			await get_tree().process_frame
	else:
		await _n("D10A_N_OTAG_1")
	# "(Formu alır, okur)": form Nihat'ın elinden Fatih'e geçer
	# Nihat Sultan'a yürümez: iç oğlanı formu elinden alıp tahtın önünde sunar (form 4 m havada uçuyordu)
	var hand_at := nihat.global_position + Vector3(0, 1.3, 0)
	# W19 adım 16: form Nihat'ın elinden iç oğlanına el ele geçer (page_present giver); eski yolda Nihat bırakır, form uçar
	if not Person.DEVIR:
		nihat.release_item()
	await hall.page_present(Handover.form_model(), hand_at, true, nihat if Person.DEVIR else null)
	player.tuck_hand(false)
	# Okuma bir sahne yönergesiydi ve Fatih'in balonunda mırıltıyla okunuyordu: Tolga'nın fısıltısı oldu
	await _wait(1.2)
	await preload("res://scripts/ui/serbest_soz.gd").soyle(self, hall.fatih, [["SPK_TOLGA", "D10A_T_READ"], ["SPK_FATIH", "D10A_F_2"],
		["SPK_NIHAT", "D10A_N_OTAG_2", func():
			hall.fatih.stamp()          # "(İmzalar)"
			Audio.sfx("stamp", -4.0)],
		["SPK_FATIH", "D10A_F_3"]], 9.0)
	player.face(hall.fatih.global_position + Vector3(0, 1.7, 0))


var _arz_bitti := false

## Nihat yerine varınca, oyuncu daha halıda yürürken arzını söyler
func _nihat_arz(nw: Variant) -> void:
	if is_instance_valid(nw):
		await nw.arrived
	if not is_inside_tree():
		return
	nihat.look_target = hall.fatih
	await _n("D10A_N_OTAG_1")
	_arz_bitti = true


## Kurucunun imzası: "T."
func _sign() -> void:
	# "(Kalemi uzatır)": Nihat kalemle imza nüshasını Tolga'ya uzatır. Fatih'in nüshası elinde kalır (siliniyordu).
	nihat.look_target = player
	# W19 FX-C: Nihat imza nüshasını kalemi üstünde tutar ve öyle yürür (kusurlar.md 2). Eskiden yalnız kalemi tutuyordu: yürürken
	# el kalçada avuç öne, parmaklar yelpaze; varınca kalem bırakılıp form take_from'da yoktan elde belirdi, kol tek karede
	# kalçadan göğse sıçradı (10a nihat yuru2 #10→#11). Aynı düğüm verilir (take_from yeniden tutmaz). GDERI_FXC0=1: eski yol
	var nusha: Node3D = null
	if not OS.has_environment("GDERI_FXC0"):
		nusha = _nusha_model()
		nihat.hold_item(nusha, false, false)
	else:
		nihat.hold_item(_pen_model(), false, false)
	await _n("D10A_N_SIGN")
	var pick := 1 if GameState.autotest_variant == "refuse" else 0
	var c := await hud.choose(["UI_CH10A_SIGN", "UI_CH10A_REFUSE"], 10.0, pick)
	if c == 1:
		await _t("D10A_T_REFUSE")
		await _n("D10A_N_REFUSE")
		hall.fatih.talking = true
		nihat.release_item()
		await hud.say("SPK_FATIH", "D10A_F_REFUSE_CAMP")    # gece ordugâhta ateş başı (Bölüm 11), ertesi gün huzur
		hall.fatih.talking = false
		await hud.fade_to(1.0, 0.8)
		await hud.card([[tr("UI_CH10A_GIUST"), 24, Color("f2e6c9")]], 2.6)
		hud.clear_card()
		GameState.flags["refused_bureau"] = true
		_outcome = "10A.2"
		return
	# Nihat yanına gelir, form ve kalem elden ele geçer; "(Yazar) T." (form Tolga'nın elinde boşluktan beliriyordu)
	await Stage.approach(nihat, player.global_position, 1.1, 1.4)
	if nusha != null and is_instance_valid(nusha) and nusha.is_inside_tree():
		await Handover.take_from(self, player, nihat, nusha, "form", 2.6)      # W19 FX-C: elindeki nüsha (kalemiyle) geçer
	else:
		nihat.release_item()
		await Handover.take_from(self, player, nihat, Handover.form_model(), "form", 2.6)
	player.hand_gesture("write")
	Audio.sfx("paper_tear", -16.0, 1.4)
	await _t("D10A_T_SIGN")
	Audio.sfx("typewriter_bell", -6.0)
	GameState.flags["form_z1_signed"] = true
	# İlk Büro toplantısı: arşivde, mum ışığında
	await hud.fade_to(1.0, 0.8)
	hall.queue_free()
	Audio.music("byzantium")
	_make_env()
	archive.visible = true
	nihat.position = TABLE + Vector3(1.8, 0, 0.9)
	theodoros.position = TABLE + Vector3(-1.8, 0, 0.9)
	player.global_position = TABLE + Vector3(0, 0.1, 2.4)
	player.face(TABLE + Vector3(0, 1.0, 0))
	nihat.look_target = player
	await hud.card([[tr("UI_CH10A_MEETING"), 28, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	# Çerçeve boş: imzalı form Tolga'nın elinde, toplantı sürerken yerine o asar (43 sn donuk dinleniyordu)
	if _form_resmi:
		_form_resmi.visible = false
		_form_yazi.visible = false
	_imzali = Handover.form_model()
	Props.label(_imzali, "T.", Vector3(0.05, -0.115, 0.004), 14, Color("20264a"), Vector3(0, 0, 8), 0.08)
	player.hold_model(_imzali)
	_imzali.position = Vector3(0.16, -0.2, -0.42)
	_imzali.rotation = Vector3(-0.35, -0.25, 0.05)
	await hud.fade_to(0.0, 0.8)
	hud.soz_akisi([["SPK_NIHAT", "D10A_N_MEET_1"], ["SPK_THEODOROS", "D10A_TH_MEET_2"], ["SPK_TOLGA", "D10A_T_MEET_3"],
		["SPK_NIHAT", "D10A_N_MEET_4"]])
	if GameState.autotest:
		_as()
	else:
		phase = "as"
		player.frozen = false
		hud.set_objective(tr("UI_OBJ10A_AS"), FORM_AT, 0.0)
	await hud.soz_bitsin()
	Audio.sfx("typewriter", -12.0)      # "Arkada daktilo sesi mi var?"
	if GameState.telsiz_bag <= 0 and str(GameState.chapter_outcomes.get(8, "")) != "8.4":
		Audio.sfx("radio_static", -8.0)
	if await _radio_ok():
		await hud.say("SPK_HIKMET", "D10A_H_RADIO")
		await _t("D10A_T_RADIO")
	while phase == "as":
		await get_tree().process_frame
	await _wait(0.8)
	await _n("D10A_N_MEET_5")
	player.frozen = true
	GameState.flags["world10"] = "W8"
	GameState.paradox += 10
	GameState.chapter_outcomes[11] = "11.2"
	_outcome = "10A.1"


## İmzalı form çerçevesine: Büro'nun duvarındakinin aslı. Kırk yıl sonra Nihat her sabah buna günaydın diyecek
func _as() -> void:
	phase = "asildi"
	hud.set_prompt("")
	hud.set_objective("")
	if not is_instance_valid(_imzali):
		return
	var f := _imzali
	_imzali = null
	var g := f.global_transform
	player.hand_gesture("reach")
	f.get_parent().remove_child(f)      # el boşalır (Player._stow)
	add_child(f)
	f.global_transform = g
	var son := Transform3D(Basis.from_euler(Vector3(0, PI * 0.5, 0)).scaled(Vector3.ONE * 4.2), FORM_AT + Vector3(0.07, 0, 0))
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(f, "global_transform", son, _d(0.7))
	await tw.finished
	f.queue_free()
	if _form_resmi:
		_form_resmi.visible = true
		_form_yazi.visible = true
		_form_t.visible = true
	Audio.sfx("stamp", -6.0)
	Vfx.dust(archive, FORM_AT + Vector3(0.2, -0.6, 0), 0.3)
	nihat.look_target = _form_resmi
	nihat.emote("bow")
	theodoros.emote("cheer")
	for s in _scribes:
		s.emote("nod")


# ================================================================ bölüm sonu

func _next_scene() -> String:
	# Büro'ya huzurdan değil arşiv toplantısından gelinir ("Huzurdan çıktınız" denmez)
	return Siege.gate("res://scenes/chapter13.tscn", "archive") if _outcome == "10A.1" else "res://scenes/chapter11.tscn"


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
		print("AUTOTEST chapter=10a -> %s outcome=%s" % [_next_scene().get_file(), _outcome])
		GameState.autotest_variant = ""
		get_tree().change_scene_to_file(_next_scene())
		return
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			GameState.change_scene(_next_scene())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW10A_TITLE")
	c.nodes = [
		{"id": "sort", "key": "FLOW10A_SORT", "pos": Vector2(0.15, 0.16)},
		{"id": "form", "key": "FLOW10A_FORM", "pos": Vector2(0.4, 0.16)},
		{"id": "otag", "key": "FLOW10A_OTAG", "pos": Vector2(0.65, 0.16)},
		{"id": "10A.1", "key": "FLOW_10A_1", "pos": Vector2(0.4, 0.48), "outcome": true},
		{"id": "10A.2", "key": "FLOW_10A_2", "pos": Vector2(0.8, 0.48), "outcome": true},
	]
	c.edges = [["sort", "form"], ["form", "otag"], ["otag", "10A.1"], ["otag", "10A.2"]]
	for id in ["sort", "form", "otag", _outcome]:
		c.taken[id] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH10A_STATS") % [_placed, _mistakes, GameState.paradox],
		tr("UI_FLOW_LEGEND"),
		Siege.next_line("UI_FLOW10A_NEXT_1") if _outcome == "10A.1" else tr("UI_FLOW10A_NEXT_2"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


# ================================================================ etkileşim

func _on_focus(id: String) -> void:
	var p := ""
	if not _busy and phase == "free":
		if id.begins_with("yerde_") and _doc < 0:
			for e: Dictionary in _yerde:
				if "yerde_%d" % int(e["no"]) == id:
					p = tr("UI_PROMPT10A_TOPLA") % tr("UI_CH10A_COLOR_" + String(e["renk"]).to_upper())
		elif id == "table" and _doc < 0 and _alinan < DOCS.size():
			p = tr("UI_PROMPT10A_TAKE")
		elif id.begins_with("shelf_"):
			p = tr("UI_PROMPT10A_RAF") % tr("UI_CH10A_COLOR_" + id.trim_prefix("shelf_").to_upper())
	elif phase == "form" and id == "form":
		p = tr("UI_PROMPT10A_FORM")
	elif phase == "as" and id == "form":
		p = tr("UI_PROMPT10A_ASIL")
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if phase == "form" and id == "form":
		phase = "form_bakti"
		hud.set_prompt("")
		player.face(FORM_AT)
		return
	if phase == "as" and id == "form":
		_as()
		return
	if _busy or phase != "free":
		return
	if id.begins_with("yerde_"):
		_yerden(int(id.trim_prefix("yerde_")))
	elif id == "table":
		_take()
	elif id.begins_with("shelf_"):
		await _place(id.trim_prefix("shelf_"))
	_on_focus(player.focus_id)


# ================================================================ yardımcılar

## Dolma kalem: siyah gövde, altın uç.
## W19 FX-C: imza nüshası (Handover.form_model) ön yüzünde dik yatan kalemle. Kalem ince (7 mm): yaprak 1,6 cm'yi aşmasın
## (GDeri._yaprak), ağlar formun doğrudan çocuğu (gösterme kart tutuşu: GDeri._goster_yaprak)
static func _nusha_model() -> Node3D:
	var n := Handover.form_model()
	Props.cyl(n, 0.0035, 0.13, Vector3(0.04, 0.0, 0.0056), Color("1a1a1e"), Vector3.ZERO, 8)
	Props.cyl(n, 0.002, 0.018, Vector3(0.04, -0.074, 0.0056), Color("d8a840"), Vector3.ZERO, 6)
	if EsyaModel.K38 and n.has_node("GModel"):
		# G38: dolma kalem modeli formun üstünde (ilkel kalem parçaları gider, form kalır)
		var kl := Node3D.new()
		kl.name = "Kalem"
		kl.set_meta("yaprak_ustu", true)      # form yaprak kalır: çimdikle tutulur (GDeri._goster_yaprak)
		for c in n.get_children().filter(func(c): return c is MeshInstance3D):
			n.remove_child(c)
			kl.add_child(c)
		n.add_child(kl)
		kl.position = Vector3(0.04, 0.0, 0.0105)
		EsyaModel.k38_el(kl, "dolma_kalem", Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	return n


func _pen_model() -> Node3D:
	var n := Node3D.new()
	Props.cyl(n, 0.008, 0.14, Vector3.ZERO, Color("1a1a1e"), Vector3(90, 0, 0), 8)
	Props.cyl(n, 0.004, 0.02, Vector3(0, 0, -0.078), Color("d8a840"), Vector3(90, 0, 0), 6)
	EsyaModel.k38_el(n, "dolma_kalem", Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO))
	Props.strip_outlines(n)
	return n


func _th(key: String) -> void:
	theodoros.talking = true
	await hud.say("SPK_THEODOROS", key)
	theodoros.talking = false


func _n(key: String) -> void:
	nihat.talking = true
	await hud.say("SPK_NIHAT", key)
	nihat.talking = false


func _t(key: String) -> void:
	await hud.say("SPK_TOLGA", key)


## Hikmet telsizi: 8.4'te Hikmet zaten 1453'te Tolga'yla (telsizden konuşmaz). Bağ sıfırsa yalnız "telsiz sessiz".
func _radio_ok() -> bool:
	# 8.4'te Hikmet 1453'te, Urban'ın atölyesinde: telsizden konuşur (_H1453 replikleri; Bölüm 9 "çok yakından")
	if GameState.telsiz_bag <= 0:
		if str(GameState.chapter_outcomes.get(8, "")) == "8.4":
			return false        # Hikmet ordugâhta, Tolga'nın yanında: "ses yok" denmez, telsiz sahnesi atlanır
		await _t("D9_T_RADIO_DEAD")
		return false
	return true


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "10A.1", "refuse": "10A.2", "next": "10A.1"}[v]
	var ok: bool = _outcome == expected and GameState.chapter_outcomes.get(10, "") == _outcome and _placed == DOCS.size()
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s" % [expected, _outcome])
	print("AUTOTEST %s chapter=10a variant=%s outcome=%s placed=%d mistakes=%d" % ["PASS" if ok else "FAIL", v, _outcome, _placed, _mistakes])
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
	player.global_position = TABLE + Vector3(2.5, 0.1, 4.0)
	player.face(SHELVES["blue"] + Vector3(-1.0, 1.8, 0))
	phase = "free"
	_placed = 2
	_doc = 2
	_update_objective()
	hud.bark("SPK_THEODOROS", "D10A_TH_PROGRESS", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c10a_01_arsiv.png")
	hud.set_objective("")
	nihat.visible = true
	nihat.position = FORM_AT * Vector3(1, 0, 1) + Vector3(1.4, 0, 0.6)
	nihat.face_toward(FORM_AT)
	player.global_position = FORM_AT * Vector3(1, 0, 1) + Vector3(4.2, 0.1, 1.6)
	player.face(FORM_AT + Vector3(0, -0.2, 0))
	hud.bark("SPK_NIHAT", "D10A_N_FORM_3", 30.0)
	await get_tree().create_timer(0.3, false).timeout
	await _shot("c10a_02_form_z1.png")
	get_tree().quit()
