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
const MK := preload("res://scripts/level/mutfak.gd")
const SOZ := preload("res://scripts/ui/serbest_soz.gd")
## Kabında renk yok, konusu yazan ciltler (DOCS sırası): rafı Tolga'nın kuralından oyuncu bulur (kırmızı acil, mavi rutin,
## yeşil "bir gün bakarız")
const KONULU := [0, 2, 3]
const DERI := Color("6e5034")
## Yere saçılmış tomar yığınları: her doğru dosyada bir kâtip gelip birini toplar
const DAGINIK := [Vector3(3.3, 0, 0.9), Vector3(-4.3, 0, -5.9), Vector3(-3.4, 0, 1.3), Vector3(4.0, 0, -9.0), Vector3(-3.3, 0, -10.2), Vector3(5.6, 0, -3.9)]

var _held_doc: Node3D           # kucaktaki dosyaların taşıyıcısı (en çok iki)
var player: Player
var hud: Hud
var phase := "intro"
var _outcome := ""
var _busy := false
var _el: Array[int] = []        # eldeki dosyalar (DOCS sırası); sonuncusu öndeki
var _doc: int:                  # öndeki dosyanın indeksi (-1 yok)
	get:
		return _el.back() if not _el.is_empty() else -1
var _yer_no := 0
var _ip: Array[MeshInstance3D] = []      # yığını bağlayan ip
var _ip_cozuldu := false
var _tavuga_bakti := false
var _ortu := {}                 # raf levhalarının üstündeki bezler (renk kodu söylenince iner)
var _yigin: Array[Node3D] = []  # DAGINIK'taki tomarlar
var _toplayan := [0, 0]         # iki kâtibin elindeki iş sayısı
var _masa_eli: Node3D           # toplantı: tutanak ve daktilo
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
	if not Stage.fast():
		_rafi_ayir()
	_daginik_kur()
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
	Props.interactable(a, "form", Vector3(1.5, 1.9, 1.5), FORM_AT + Vector3(0.65, -0.25, 0))      # iki kişinin ardından da bakılabilsin (3 m öteden istem çıkmıyordu)
	# Form Z-1: çerçeveli, duvarda (Büro'nun odasındakinin aslı). Önce onaysız: mührü ve işareti yok, imza çizgisi boş
	Props.box(a, Vector3(0.08, 1.5, 1.1), FORM_AT, Color("c8a040"))
	_form_resmi = _belge(0.9, false)
	a.add_child(_form_resmi)
	_form_resmi.position = FORM_AT + Vector3(0.06, 0, 0)
	_form_resmi.rotation_degrees = Vector3(0, 90, 0)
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
	# Oyuncu serbesttir ama dosya dizme işi ancak Tolga renk kodunu söyleyince açılır (iş, onu anlatan sözden önce
	# başlıyordu). O ana dek yığının ipini çözer, tavuğa bakar. Tavuğu Theodoros gösterir: oyuncunun başı zorla çevrilmez
	phase = "giris"
	player.frozen = false
	_update_objective()
	hud.soz_akisi([["SPK_THEODOROS", "D10A_TH_01"], ["SPK_TOLGA", "D10A_T_02"],
		["SPK_THEODOROS", "D10A_TH_03", func():
			theodoros.look_target = _tavuk
			theodoros.emote("point")],
		["SPK_TOLGA", "D10A_T_04_CUBE" if cube else "D10A_T_04", func():
			theodoros.look_target = player
			if cube and _doc < 0:      # "(Rubik küpünü çıkarır)": elinde dosya yoksa küp görünür
				player.show_prop("cube", 3.2)
			_renk_ac()],
		["SPK_THEODOROS", "D10A_TH_05"]], {"konusan": theodoros, "menzil": 14.0})
	if GameState.autotest:
		while hud.chain_busy():      # test botu ışınlanır: konuşan görüşten çıkmasın
			await get_tree().process_frame
		await _auto_sort()
	while phase in ["giris", "free"]:
		if phase == "giris" and not _tavuga_bakti and _ip_cozuldu and is_instance_valid(_tavuk):
			var goz := player.camera.global_position
			if (_tavuk.global_position + Vector3(0, 0.2, 0) - goz).normalized().dot(-player.camera.global_transform.basis.z) > 0.975:
				_tavuga_bakti = true
				Audio.sfx("chicken", -8.0)
				_update_objective()
		await get_tree().process_frame
	while _busy:
		await get_tree().process_frame
	await _nihat_arrives()
	await _otag()
	await _sign()
	await _end_chapter()


func _update_objective() -> void:
	if phase == "giris":
		if not _ip_cozuldu:
			hud.set_objective(tr("UI_OBJ10A_IP"), hud.spot("table"), 0.3)
		elif not _tavuga_bakti:
			hud.set_objective(tr("UI_OBJ10A_TAVUGA"), _tavuk, 0.5)
		else:
			hud.set_objective("")
		return
	if _raf_devrik:
		hud.set_objective(tr("UI_OBJ10A_RAF") % [_placed, DOCS.size()], archive.to_global(Vector3(0, 0.9, -6.9)), 0.0)
		return
	var line := tr("UI_OBJ10A") % [_placed, DOCS.size()]
	if not _yerde.is_empty():
		line = tr("UI_OBJ10A_TAVUK" if _yerde.any(func(e: Dictionary) -> bool: return e.get("tavuk", false)) else "UI_OBJ10A_DUSTU") % [_yerde.size(), _placed, DOCS.size()]
		if _el.is_empty():
			hud.set_objective(line, (_yerde[0]["d"] as Node3D).global_position + Vector3(0, 0.35, 0), 0.0)
			return
	for i in _el:
		if i in KONULU:
			line += "\n" + tr("UI_OBJ10A_KONU") % _konu(i)
		else:
			line += "\n" + tr("UI_OBJ10A_HOLD") % _konu(i)
	# Elde dosya yokken masayı göster; rafı bulmak (renk eşleştirme) oyuncuda
	hud.set_objective(line, hud.spot("table") if _el.is_empty() else null, 0.3)


## Dosyanın üstünde yazan: konusu ya da kabının rengi
func _konu(i: int) -> String:
	return tr(("UI_CH10A_KONU_" if i in KONULU else "UI_CH10A_COLOR_") + String(DOCS[i]).to_upper())


# ---------------------------------------------------------------- dosya düzeni

func _take() -> void:
	if _el.size() >= 2 or _alinan >= DOCS.size():
		return
	# Yığının en üstünden alınır (alttan alınca üsttekiler havada kalıyordu)
	var i := DOCS.size() - 1 - _alinan
	_alinan += 1
	_pile[i].visible = false
	_ele_al(i)


## Yere düşen dosya alınır (tavuğun devirdiği ya da yanlış raftan kayan)
func _yerden(i: int) -> void:
	if _el.size() >= 2:
		return
	for k in _yerde.size():
		var y: Dictionary = _yerde[k]
		if int(y["no"]) != i:
			continue
		_yerde.remove_at(k)
		(y["alan"] as Node).queue_free()
		(y["d"] as Node).queue_free()
		_ele_al(int(y["dosya"]))
		return


func _ele_al(i: int) -> void:
	Audio.sfx("paper_tear", -16.0, 1.6)
	player.hand_gesture("reach")
	_el.append(i)
	_kucak_kur()
	_update_objective()


## Dosyalar kolda taşınır: öndeki en son alınan, öteki onun ardında. Kabı oyuncuya dönük (rengi ya da konusu okunur)
func _kucak_kur() -> void:
	if is_instance_valid(_held_doc):
		_held_doc.get_parent().remove_child(_held_doc)
		_held_doc.queue_free()
	_held_doc = null
	if _el.is_empty():
		return
	_held_doc = Node3D.new()
	for k in _el.size():
		var i := _el[_el.size() - 1 - k]
		var d := Node3D.new()
		var ton: Color = DERI.lightened(0.12) if i in KONULU else SHELF_COLORS[String(DOCS[i])].lightened(0.25)
		var kap := Props.box(d, Vector3(0.05, 0.22, 0.3), Vector3.ZERO, ton)
		if i in KONULU or not BizansIc.var_mi("arsiv_dosya_" + String(DOCS[i])):
			EsyaModel.k38_el(d, "dosya", Transform3D.IDENTITY, {"ton": ton})
		else:      # rafta ve yerde duran ciltle aynı ağ: sırımı, etiketi elde de görünür (elde düz renk levhaydı)
			BizansIc.dosya(kap, String(DOCS[i]), false)
			kap.basis = Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)).scaled(Vector3.ONE * 0.58)
			kap.position = -(kap.basis * kap.mesh.get_aabb().get_center())
		if i in KONULU:
			_etiket(d, Vector3(-0.029, 0.062, -0.034), Vector3(0, -90, 0), i, 0.17)      # sağ alt köşeyi el örter
		_held_doc.add_child(d)
		d.position = Vector3(0.058 * k, 0.035 * k, -0.02 * k)
		d.rotation.z = -0.05 * k
	Props.strip_outlines(_held_doc)
	player.hold_model(_held_doc)
	_held_doc.position = Vector3(0.13, -0.24, -0.46)
	_held_doc.rotation = Vector3(0.18, 0.95, 0)


## Konulu cildin kabına yapıştırılmış kâğıt etiket
func _etiket(d: Node3D, yer: Vector3, don: Vector3, i: int, en: float) -> void:
	var e := Node3D.new()
	e.position = yer
	e.rotation_degrees = don
	d.add_child(e)
	var k := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(en + 0.03, 0.075)
	k.mesh = q
	k.material_override = _kagit_mal()
	e.add_child(k)
	Props.label(e, _konu(i), Vector3(0, 0, 0.0015), 14, Color("2a2016"), Vector3.ZERO, en)


static var _kagit_m: StandardMaterial3D

static func _kagit_mal() -> StandardMaterial3D:
	if _kagit_m == null:
		_kagit_m = StandardMaterial3D.new()
		_kagit_m.albedo_color = Color("e9ddbd")
		_kagit_m.roughness = 0.95
		_kagit_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _kagit_m


## Rafta ya da yerde duran dosyanın ağı
func _dosya_ag(i: int, yer: Vector3, dik: bool) -> MeshInstance3D:
	var renk := String(DOCS[i])
	var doc := Props.box(archive, Vector3(0.1, 0.36, 0.5), yer, SHELF_COLORS[renk].lightened(0.25))
	BizansIc.dosya(doc, renk, dik)
	if i in KONULU:
		_konulu_yap(doc, i, not dik)
	return doc


func _konulu_yap(d: MeshInstance3D, i: int, yazili: bool) -> void:
	d.material_override = Props.mat(DERI, 0.0)
	if yazili:
		var kb := d.mesh.get_aabb()
		_etiket(d, Vector3(kb.get_center().x, kb.end.y + 0.003, kb.get_center().z), Vector3(-90, 0, 0), i, minf(kb.size.x * 0.6, 0.24))


func _place(shelf: String) -> void:
	if _el.is_empty():
		hud.bark("SPK_THEODOROS", "D10A_TH_EMPTY", 2.5)
		return
	# Eldekilerden bu rafın olanı konur; ikisi de değilse öndeki uzatılır ve yanlıştır
	var k := -1
	for j in _el.size():
		if DOCS[_el[j]] == shelf:
			k = j
	var bas := _held_doc.global_position if is_instance_valid(_held_doc) else player.camera.global_transform * Vector3(0.13, -0.24, -0.46)
	if k < 0:
		_mistakes += 1
		_yanlis_raf(shelf, bas)
		hud.bark("SPK_THEODOROS", "D10A_TH_WRONG_%d" % mini(_mistakes, 3), 3.0)
		return
	var i := _el[k]
	_el.remove_at(k)
	_kucak_kur()
	player.hand_gesture("reach")
	var p: Vector3 = SHELVES[shelf]
	var n: int = _on_shelf.get(shelf, 0)
	_on_shelf[shelf] = n + 1
	# Orta katta, yan yana dik duran klasörler; elden yerine süzülerek oturur
	var spot := p + Vector3(-0.8 + n * 0.55, SHELF_PLANKS[1] + 0.2, 0.05)
	var doc := _dosya_ag(i, spot, true)
	doc.global_position = bas
	var tw := create_tween()
	tw.tween_property(doc, "position", spot, _d(0.35)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	_toz(spot + Vector3(0, 0.05, 0.2), 0.35)
	Audio.sfx("stamp", -10.0)
	_placed += 1
	_rafta.append({"d": doc, "renk": shelf, "dosya": i})
	_topla(_placed - 1)
	_update_objective()
	if _placed == 4 and not _tavuk_devirdi:
		_tavuk_devirdi = true
		_tavuk_devir()
	if _placed == 2 and not _ilerledi:
		_ilerledi = true
		_ilerleme_sozu()
	if _placed >= DOCS.size():
		await _dizildi()


var _ilerledi := false

## "İki dosya, iki doğru raf": açılış konuşması sürüyorsa bitmesini bekler (bark sırada düşüyordu)
func _ilerleme_sozu() -> void:
	if not GameState.autotest:
		await hud.soz_bitsin()
		if phase != "free":
			return
	theodoros.emote("cheer")
	hud.soz_akisi([["SPK_THEODOROS", "D10A_TH_PROGRESS"]])


## Son dosya da yerinde: Theodoros üç rafın önüne yürür, onlara bakıp ağlar. Oyuncu serbest (20 sn donuk dinliyordu)
func _dizildi() -> void:
	_busy = true
	hud.set_prompt("")
	hud.set_objective("")
	var soz := [["SPK_THEODOROS", "D10A_TH_DONE_%s" % ("CLEAN" if _mistakes == 0 else "MESSY")], ["SPK_TOLGA", "D10A_T_DONE"]]
	if GameState.autotest:
		await hud.soz_akisi(soz)
	else:
		theodoros.look_target = null
		_raflara_bak()
		await hud.soz_akisi(soz)
	theodoros.look_target = player
	phase = "sorted"
	_busy = false


func _raflara_bak() -> void:
	var on := Vector3(-1.6, 0, -6.2) if player.global_position.x > -0.4 else Vector3(1.2, 0, -5.6)
	await Stage.approach(theodoros, on, 0.0, 1.7)
	Stage.face(theodoros, SHELVES["blue"])
	theodoros.emote("tearful")


# ---------------------------------------------------------------- dağınıklık ve renk kodu

## "Arşiv... biraz dağınık. Bin yıldır.": yere ve masaya saçılmış tomarlar, kâğıtlar; raf levhaları bezle örtülü (renk kodu
## Tolga söylemeden boyalı duruyordu); masadaki yığın iple bağlı
func _daginik_kur() -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 1204
	var ton := [Color(0.95, 0.88, 0.7), Color(0.86, 0.76, 0.56), Color(0.98, 0.93, 0.8)]
	for g in DAGINIK.size():
		var y := Node3D.new()
		y.position = DAGINIK[g]
		archive.add_child(y)
		_yigin.append(y)
		for t in 3:
			var xf: Array = []
			for i in 3:
				var a := rn.randf_range(0.0, TAU)
				var r := rn.randf_range(0.06, 0.62)
				var o := Vector3(cos(a) * r, 0.034, sin(a) * r)
				var d := Vector3(cos(a * 2.3 + i), 0, sin(a * 2.3 + i)) * rn.randf_range(0.17, 0.27)
				if i == 2:      # ötekilerin üstüne yaslanmış
					o.y = 0.085
					d.y = 0.045
				xf.append(MK.direk(o - d, o + d, rn.randf_range(0.026, 0.036), a))
			MK.coklu(y, "esya/el/esya_harita_rulosu", xf, {"ton": ton[t]})
		_kagitlar(y, rn, 7, 0.85, 0.004)
	# Masanın üstü: yığının iki yanında açık kâğıtlar
	var m := Node3D.new()
	m.position = TABLE + Vector3(0.38, 0.906, 0.12)
	archive.add_child(m)
	_kagitlar(m, rn, 6, 0.3, 0.0)
	_yigin[0].set_meta("masa", m)
	for id in SHELVES:
		var p: Vector3 = SHELVES[id]
		var o := Node3D.new()
		o.position = p + Vector3(0, 3.35, 0.5)
		archive.add_child(o)
		OtagHall.pileli(o, Vector3(-1.62, 0, 0), Vector3(1.62, 0, 0), -0.27, 0.25, "otag_tavan", Color(0.86, 0.8, 0.68), {"karo": 1.6, "dik": 0.4, "pile": 1.6, "derin": 0.03, "sark": 0.04, "aski": 4})
		_ortu[id] = o
	for i: int in KONULU:
		_konulu_yap(_pile[i], i, true)
	# Yığının ipi: enine ve boyuna birer tur
	var kb := AABB(_pile[0].position, Vector3.ZERO)
	for d in _pile:
		kb = kb.merge(d.transform * d.mesh.get_aabb())
	var c := kb.get_center()
	var h := kb.size * 0.5 + Vector3(0.012, 0.008, 0.012)
	for e in 2:
		var u := Vector3(h.x, 0, 0) if e == 0 else Vector3(0, 0, h.z)
		var v := Vector3(0, h.y, 0)
		_ip.append(_ip_ag([c + u - v, c + u + v, c - u + v, c - u - v, c + u - v]))
	_ip.append(Stage.rope_coil(archive, c + Vector3(0, h.y, 0), 0.05, 1.6, 0.006, Color("a88a5a")))


func _ip_ag(pts: Array) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Stage.rope_mesh(pts, 0.007, Color("a88a5a"))
	mi.material_override = Stage.rope_material()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	archive.add_child(mi)
	return mi


## Yazılı kâğıtlar: kenarı kıvrık yapraklar, düz zemine serili
func _kagitlar(y: Node3D, rn: RandomNumberGenerator, n: int, yay: float, yuk: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 5
	for j in 2:
		for i in NX + 1:
			var u := float(i) / NX
			st.set_uv(Vector2(u, j))
			st.add_vertex(Vector3((j - 0.5) * 0.2, 0.034 * pow(absf(u - 0.4) * 1.6, 3.0), (u - 0.5) * 0.29))
	for i in NX:
		for q: int in [i, i + 1, i + NX + 1, i + 1, i + NX + 2, i + NX + 1]:
			st.add_index(q)
	st.generate_normals()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = n
	for i in n:
		var a := rn.randf_range(0.0, TAU)
		var r := yay * sqrt(rn.randf())
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, rn.randf_range(0.0, TAU)), Vector3(cos(a) * r, yuk + 0.0025 * i, sin(a) * r * 0.8)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _yazili_mal()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	y.add_child(mi)


static var _yazili_m: StandardMaterial3D

static func _yazili_mal() -> StandardMaterial3D:
	if _yazili_m == null:
		var s := "<svg xmlns='http://www.w3.org/2000/svg' width='160' height='112'><rect width='160' height='112' fill='#e6d8b4'/><g stroke='#4a3622' stroke-width='1.6' opacity='0.75'>"
		for i in 9:
			s += "<path d='M%d 12 L%d %d' stroke-dasharray='%d 3 %d 2'/>" % [16 + i * 15, 16 + i * 15, 100 - (i * 37) % 26, 9 + i % 4, 5 + i % 3]
		s += "</g></svg>"
		_yazili_m = StandardMaterial3D.new()
		_yazili_m.albedo_texture = _svg(s, 2.0)
		_yazili_m.roughness = 0.95
		_yazili_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _yazili_m


static func _svg(s: String, olcek: float) -> Texture2D:
	var im := Image.new()
	if im.load_svg_from_string(s, olcek) != OK:
		return null
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


## Arşivin tozu boz: mum ışığında turuncu duman gibi okunuyordu
func _toz(p: Vector3, boy: float) -> void:
	Vfx.dust_puff(archive, p, boy, Color(0.6, 0.57, 0.53, 0.42))


## Yığının ipi çözülür: düğüm açılır, ip masanın kenarına kayar
func _ip_coz() -> void:
	if _ip_cozuldu:
		return
	_ip_cozuldu = true
	hud.set_prompt("")
	player.hand_gesture("reach")
	Audio.sfx("cloth", -12.0, 1.4)
	for m in _ip:
		var tw := m.create_tween()
		tw.tween_property(m, "position", m.position + Vector3(0, 0.05, 0.12), _d(0.3)).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(m.queue_free)
	_ip.clear()
	await _wait(0.32)
	Stage.rope_coil(archive, TABLE + Vector3(-0.92, 0.905, 0.2), 0.09, 3.2, 0.007, Color("a88a5a"))
	_update_objective()


## "Renk kodu. Kırmızı acil, mavi rutin, yeşil...": söylenen rengin levhasındaki bez iner, dosya işi açılır
func _renk_ac() -> void:
	if not _ip_cozuldu:
		_ip_coz()
	phase = "free"
	_update_objective()
	player.odak_yenile()
	await _wait(1.3)
	for id: String in ["red", "blue", "green"]:
		var o: Node3D = _ortu.get(id)
		if o == null or not is_instance_valid(o):
			continue
		_ortu.erase(id)
		Audio.sfx("cloth", -9.0, 0.9)
		var tw := o.create_tween()
		tw.tween_property(o, "rotation:z", 0.16 if id != "blue" else -0.16, _d(0.22)).set_trans(Tween.TRANS_SINE)
		tw.tween_property(o, "position:y", 0.3, _d(0.75)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(o, "position:z", o.position.z + 0.35, _d(0.75))
		tw.parallel().tween_property(o, "rotation:x", -1.25, _d(0.75))
		# Yerde büzülür: kıvrımları kabarır, en alçak yeri döşemeye değer (dümdüz serilip döşemeye gömülüyor, kenarı yırtık görünüyordu)
		var son := Vector3(0.7, 0.8, 2.4)
		var alt := INF
		for m: MeshInstance3D in o.find_children("*", "MeshInstance3D", true, false):
			alt = minf(alt, (o.global_transform.affine_inverse() * m.global_transform * m.get_aabb()).position.z)
		tw.tween_property(o, "position:y", 0.008 - alt * son.z if alt < INF else 0.09, _d(0.18))
		tw.parallel().tween_property(o, "rotation:x", -PI * 0.5, _d(0.18))
		tw.parallel().tween_property(o, "scale", son, _d(0.22))
		_toz((SHELVES[id] as Vector3) + Vector3(0, 3.3, 0.6), 0.5)
		await _wait(0.95)


## Doğru konan her dosyada bir kâtip yazısını bırakır, yerdeki yığını kucaklayıp sepete götürür, işine döner
func _topla(g: int) -> void:
	if g >= _yigin.size() or not is_instance_valid(_yigin[g]) or _yigin[g].has_meta("toplaniyor"):
		return
	var y := _yigin[g]
	y.set_meta("toplaniyor", true)
	var no := 0 if y.position.x > 0.0 else 1
	var k := _scribes[no]
	if Stage.fast():
		_yigin_kaldir(y)
		return
	_toplayan[no] += 1
	while _toplayan[no] > 1 and k.has_meta("tasiyor"):      # önceki yığını bitirsin
		await get_tree().process_frame
	k.set_meta("tasiyor", true)
	k.set_activity("")
	k.look_target = null
	var ev: Vector3 = [TABLE + Vector3(3.2, 0, -1.6), TABLE + Vector3(-4.2, 0, -2.0)][no]
	await Stage.approach(k, archive.to_global(y.position), 0.75, 1.5)
	k.emote("bow")
	await _wait(0.9)
	_yigin_kaldir(y)
	var kucak := Node3D.new()
	MK.coklu(kucak, "esya/el/esya_harita_rulosu", [MK.direk(Vector3(-0.24, 0, 0), Vector3(0.24, 0.02, 0), 0.034), MK.direk(Vector3(-0.22, 0.01, 0.07), Vector3(0.23, 0, 0.07), 0.03, 1.0),
		MK.direk(Vector3(-0.2, 0.06, 0.035), Vector3(0.25, 0.055, 0.03), 0.032, 2.0)], {"ton": Color(0.93, 0.85, 0.68)})
	k.hold_item(kucak, false, false)
	await _wait(0.4)
	await Stage.approach(k, archive.to_global([Vector3(7.0, 0, 5.2), Vector3(-6.9, 0, -6.2)][no]), 0.9, 1.5)
	k.emote("bow")
	await _wait(0.7)
	k.release_item()
	await Stage.approach(k, archive.to_global(ev), 0.0, 1.5)
	k.rotation.y = PI
	_toplayan[no] -= 1
	k.remove_meta("tasiyor")
	if phase == "free":
		k.set_activity("write")


func _yigin_kaldir(y: Node3D) -> void:
	if y.has_meta("masa"):
		(y.get_meta("masa") as Node3D).queue_free()
		y.remove_meta("masa")
	y.visible = false


## Kâtipler (yerinde olan) yazısına döner
func _katipler_yazsin() -> void:
	for k in _scribes:
		if is_instance_valid(k) and not k.has_meta("tasiyor"):
			k.look_target = null
			k.rotation.y = PI
			k.set_activity("write")


# ---------------------------------------------------------------- Form Z-1'in kendisi

## form_z1.svg'nin aynı kâğıdı; onay işareti ve mühür ayrı parçadır (belge önce onaysızdır, Fatih imzalayınca gelir)
const Z1_BAS := "<svg xmlns='http://www.w3.org/2000/svg' width='300' height='420' viewBox='0 0 300 420'><path d='M16 12 Q90 6 150 10 Q220 6 284 14 Q292 80 288 150 Q293 230 287 310 Q292 370 284 408 Q210 414 148 410 Q80 415 18 408 Q10 340 14 270 Q9 190 15 120 Q10 60 16 12 Z' fill='#f0e6cc' stroke='#1d2330' stroke-width='5' stroke-linejoin='round'/><circle cx='250' cy='380' r='16' fill='#c9b98f' opacity='0.25'/><circle cx='40' cy='60' r='10' fill='#c9b98f' opacity='0.25'/><path d='M40 126 L260 126 M40 131 L260 131' stroke='#1d2330' stroke-width='2.5'/><g stroke='#6a6e76' stroke-width='2.5' stroke-linecap='round'><path d='M40 162 L262 162'/><path d='M40 194 L262 194'/><path d='M40 226 L262 226'/><path d='M40 258 L262 258'/></g><rect x='38' y='278' width='16' height='16' fill='none' stroke='#1d2330' stroke-width='3'/><path d='M62 292 L176 292' stroke='#6a6e76' stroke-width='2'/><path d='M186 356 L272 356' stroke='#1d2330' stroke-width='2.5' stroke-linecap='round'/>"
const Z1_ONAY := "<path d='M41 286 L47 292 L54 279' fill='none' stroke='#8a2b22' stroke-width='3.5' stroke-linecap='round'/><g transform='rotate(-12 100 350)' opacity='0.85'><circle cx='100' cy='350' r='48' fill='none' stroke='#8a2b22' stroke-width='4'/><circle cx='100' cy='350' r='40' fill='none' stroke='#8a2b22' stroke-width='2'/><path d='M100 336 L100 364 M92 350 L108 350' stroke='#8a2b22' stroke-width='3' stroke-linecap='round'/><circle cx='100' cy='350' r='6' fill='none' stroke='#8a2b22' stroke-width='3'/><circle cx='100' cy='350' r='22' fill='none' stroke='#8a2b22' stroke-width='2' stroke-dasharray='5 4'/></g>"
static var _z1 := {}

static func _z1_doku(onayli: bool) -> Texture2D:
	if not _z1.has(onayli):
		_z1[onayli] = _svg(Z1_BAS + (Z1_ONAY if onayli else "") + "</svg>", 3.0)
	return _z1[onayli]


## Form Z-1: w metre eninde, yüzü +z. Duvarda, Nihat'ın ve Tolga'nın elinde hep bu kâğıt
static func _belge(w: float, onayli: bool) -> Node3D:
	var n := Node3D.new()
	var sp := Sprite3D.new()
	sp.name = "Kagit"
	sp.texture = _z1_doku(onayli)
	sp.pixel_size = w / 900.0
	sp.shaded = true
	sp.double_sided = false
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	n.add_child(sp)
	var y := Node3D.new()      # yazılar 0,9 m'lik asıl ölçüde
	y.name = "Yazi"
	y.scale = Vector3.ONE * (w / 0.9)
	y.position.z = 0.0012 + 0.006 * (w / 0.9)
	n.add_child(y)
	Props.label(y, "ZAMAN BÜROSU", Vector3(0, 0.49, 0), 26, Color("1d2330"), Vector3.ZERO, 0.6)
	Props.label(y, "FORM Z-1", Vector3(0, 0.395, 0), 52, Color("1d2330"), Vector3.ZERO, 0.62)
	Props.label(y, TranslationServer.translate("UI_CH10A_Z1_ALT"), Vector3(0, 0.308, 0), 16, Color("6a6e76"), Vector3.ZERO, 0.42)
	Props.label(y, TranslationServer.translate("UI_CH10A_IMZA"), Vector3(0.237, -0.487, 0), 16, Color("6a6e76"), Vector3.ZERO, 0.12)
	var t := MeshInstance3D.new()
	t.name = "T"
	t.position.z = 0.001
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mk := StandardMaterial3D.new()
	mk.albedo_color = Color("1a2150")
	mk.roughness = 0.6
	mk.cull_mode = BaseMaterial3D.CULL_DISABLED
	t.material_override = mk
	y.add_child(t)
	return n


## Kurucunun el yazısı "T.": tepe çizgisi, gövde, nokta (belgenin 0,9 m'lik ölçüsünde)
const T_YOL := [[Vector2(0.135, -0.322), Vector2(0.165, -0.313), Vector2(0.2, -0.316), Vector2(0.246, -0.306)],
	[Vector2(0.192, -0.314), Vector2(0.189, -0.35), Vector2(0.182, -0.388), Vector2(0.172, -0.424)], [Vector2(0.232, -0.414), Vector2(0.24, -0.417)]]

## Harfin u (0-1) kadarı yazılmış hâli. Döner: kalemin ucu (belgenin 0,9 m'lik ölçüsünde)
static func _t_yaz(belge: Node3D, u: float) -> Vector3:
	var mi := belge.get_node("Yazi/T") as MeshInstance3D
	var top := 0.0
	for c: Array in T_YOL:
		for i in c.size() - 1:
			top += (c[i] as Vector2).distance_to(c[i + 1])
	var kalan := top * clampf(u, 0.0, 1.0)
	var uc := T_YOL[0][0] as Vector2
	if u <= 0.0:
		mi.mesh = null
		return Vector3(uc.x, uc.y, 0)
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for c: Array in T_YOL:
		for i in c.size() - 1:
			if kalan <= 0.0:
				break
			var a: Vector2 = c[i]
			var d := (c[i + 1] as Vector2) - a
			var b := a + d * minf(1.0, kalan / d.length())
			kalan -= d.length()
			uc = b
			var e := d.normalized().orthogonal() * 0.0075
			var o := d.normalized() * 0.003
			for v: Vector2 in [a - o + e, b + o + e, b + o - e, a - o + e, b + o - e, a - o - e]:
				im.surface_set_normal(Vector3.BACK)
				im.surface_add_vertex(Vector3(v.x, v.y, 0))
	im.surface_end()
	mi.mesh = im
	return Vector3(uc.x, uc.y, 0)


## Dürülmüş Form Z-1: iki ucunda sarımı görünen parşömen rulo, ortasında kırmızı kurdele. Boyu x ekseninde
static func _rulo_model(boy: float, r := 0.026) -> Node3D:
	var n := Node3D.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const TUR := 2.75
	const N := 60
	for i in N + 1:
		var u := float(i) / N
		var a := u * TUR * TAU
		var rr := lerpf(r * 0.45, r, u)
		for s: float in [-0.5, 0.5]:
			st.set_uv(Vector2(u * 3.0, s))
			st.add_vertex(Vector3(s * boy, sin(a) * rr, cos(a) * rr))
	for i in N:
		var k := i * 2
		for q: int in [k, k + 1, k + 2, k + 1, k + 3, k + 2]:
			st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _kagit_mal()
	n.add_child(mi)
	var kr := Stage.rope_wrap(n, Vector3.ZERO, r + 0.002, -0.012, 0.012, 3.0, 0.0035, Color("8a2b22"))
	kr.rotation.z = PI * 0.5
	return n


## "O tavuk 1204'ten beri orada": dördüncü dosyanın gürültüsüne uyanır, kanat çırptıkça mavi raf sallanır, sonra raf önüne
## devrilir: üstündeki dosyalar ve tomarlar saçılır. Oyuncu geri sıçrar, hepsini görür; raf Theodoros'la kaldırılır, dosyalar
## yeniden dizilir (yazı "Tavuk rafı devirdi" diyor, raf yerinde duruyordu)
func _tavuk_devir() -> void:
	_busy = true
	hud.set_prompt("")
	await _wait(0.5)
	if not is_inside_tree():
		return
	Audio.sfx("chicken", -2.0)
	theodoros.look_target = _tavuk
	theodoros.emote("surprise")
	for s in _scribes:
		if not s.has_meta("tasiyor"):
			s.look_target = _tavuk
	var gercek: bool = not Stage.fast() and is_instance_valid(_raf_pivot)
	var bagli: Array = []      # rafla birlikte devrilen dosyalar: [ağ, eksene göre yeri]
	for i in range(_rafta.size() - 1, -1, -1):
		if _rafta[i]["renk"] != "blue":
			continue
		var d: MeshInstance3D = _rafta[i]["d"]
		var k := bagli.size()
		bagli.append([d, Transform3D(Basis.IDENTITY, RAF_EKSEN).affine_inverse() * d.transform])
		_yerde.append({"d": d, "renk": "blue", "no": _yer_no, "yer": Vector3(-2.3 + k * 4.45, 0.07, -5.95 - k * 1.5), "dosya": int(_rafta[i]["dosya"]), "tavuk": true})
		_yer_no += 1
		_rafta.remove_at(i)
		_placed -= 1
		_on_shelf["blue"] = int(_on_shelf.get("blue", 1)) - 1
	_tavuk.flapping = true
	if gercek:
		player.frozen = true
		var p := archive.to_local(player.global_position)
		if absf(p.x) < 2.6 and p.z < -5.6:      # rafın düşeceği yerden geri sıçrar
			create_tween().tween_property(player, "global_position", archive.to_global(Vector3(clampf(p.x, -1.2, 1.2), p.y, -5.2)), 0.75).set_trans(Tween.TRANS_SINE)
		var t := archive.to_local(theodoros.global_position)
		if absf(t.x) < 2.4 and t.z < -5.6:
			Stage.approach(theodoros, archive.to_global(Vector3(-3.1 if t.x < 0.0 else 3.1, 0, minf(t.z, -5.8))), 0.0, 2.6)
		Stage.oyuncu_don(player, archive.to_global(Vector3(0, 2.75, -10.2)), 0.6, 2.2)
		_raf_kit.mesh = _raf_kalan
		_raf_pivot.visible = true
		var once := 0.0
		var sal := create_tween().set_trans(Tween.TRANS_SINE)
		for q: Array in [[0.05, 0.24], [0.0, 0.22], [0.09, 0.26], [0.02, 0.24]]:
			sal.tween_callback(func() -> void:
				Audio.sfx_at("wood_creak", _raf_pivot, -2.0, randf_range(0.8, 1.0))
				_toz(HEN_AT + Vector3(randf_range(-0.9, 0.4), 0.0, 0.3), 0.6))
			sal.tween_method(_raf_yatir.bind(bagli), once, float(q[0]), float(q[1]))
			once = q[0]
		await sal.finished
		if not is_inside_tree():
			return
	var son := Vector3(2.9, 0.0, -5.9)
	var bas := _tavuk.position
	Audio.sfx("chicken", -1.0, 1.1)
	var tw := create_tween()
	tw.tween_method(func(u: float):
		if is_instance_valid(_tavuk):
			_tavuk.position = bas.lerp(son, u) + Vector3(0, sin(u * PI) * 0.8, 0)
			_tavuk.rotation.y = lerp_angle(0.4, atan2(son.x - bas.x, son.z - bas.z), u), 0.0, 1.0, _d(1.4))
	_toz(bas + Vector3(0, 0.1, 0.3), 0.7)
	if gercek:
		var dus := create_tween()
		dus.tween_method(_raf_yatir.bind(bagli), 0.02, PI * 0.5, 0.95).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		dus.tween_callback(_raf_carpti)
		dus.tween_method(_raf_yatir.bind(bagli), PI * 0.5, PI * 0.5 - 0.035, 0.09)
		dus.tween_method(_raf_yatir.bind(bagli), PI * 0.5 - 0.035, PI * 0.5, 0.10)
		Stage.oyuncu_don(player, archive.to_global(Vector3(0, 0.7, -7.6)), 0.95)
		await dus.finished
		await _wait(0.9)
	else:
		for e: Dictionary in _yerde:
			if e.get("tavuk", false):
				(e["d"] as Node3D).position = e["yer"]
				(e["d"] as Node3D).rotation = Vector3(0, 0.6, 0)
		await _wait(1.7)
	if not is_inside_tree():
		return
	for e: Dictionary in _yerde:
		if not e.has("alan"):
			e["alan"] = Props.interactable(archive, "yerde_%d" % int(e["no"]), Vector3(1.0, 0.9, 1.0), (e["yer"] as Vector3) + Vector3(0, 0.4, 0))
	if is_instance_valid(_tavuk):
		_tavuk.flapping = false
		_tavuk.position = son
		_tavuk.yard = Rect2(1.9, -6.6, 3.0, 3.0)      # yerde gezinir: "Tavuk hariç"
		_tavuk._catch_cd = 1.0e9
	theodoros.look_target = player
	for s in _scribes:
		s.look_target = null
	if gercek:
		Stage.approach(theodoros, archive.to_global(Vector3(-1.98, 0, -6.95)), 0.0, 1.8)      # yan dikmenin başına geçer, Tolga'yı bekler
		_raf_devrik = true
		_raf_kati = Props.solid(archive, Vector3(3.2, 0.86, 3.4), Vector3(0, 0.43, -8.42), Color.WHITE)
		_raf_kati.get_child(0).visible = false
		_raf_alan = Props.interactable(archive, "raf_kaldir", Vector3(3.3, 1.3, 1.5), Vector3(0, 0.7, -6.9))
		player.frozen = false
	_busy = false
	_update_objective()
	_on_focus(player.focus_id)


# ---------------------------------------------------------------- devrilen raf

const RAF_EKSEN := Vector3(0.0, 0.0, -10.16)      # mavi rafın önünün dibi
var _raf_kit: MeshInstance3D      # arşivin raf ağı (hepsi bir arada)
var _raf_tam: Mesh
var _raf_kalan: Mesh              # mavi raf çıkınca kalan
var _raf_pivot: Node3D
var _raf_devrik := false
var _raf_kati: Node3D
var _raf_alan: Node3D

## Mavi rafın üçgenleri (üstündeki eski dosyalarla) ortak ağdan ayrılır; devrilene dek ortak ağ görünür
func _rafi_ayir() -> void:
	for mi: MeshInstance3D in archive.find_children("arsiv_raf*", "MeshInstance3D", true, false):
		if not mi.mesh is ArrayMesh or mi.mesh.get_surface_count() != 1:
			continue
		var dz: Array = mi.mesh.surface_get_arrays(0)
		var ver: PackedVector3Array = dz[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = dz[Mesh.ARRAY_INDEX]
		var yeni := PackedInt32Array()      # köşe → ayrılan ağdaki sırası
		yeni.resize(ver.size())
		yeni.fill(-1)
		var al := PackedInt32Array()
		for k in ver.size():
			var v := ver[k]
			if v.x < 1.75 and v.x > -1.75 and v.z < -9.98 and v.z > -11.22 and v.y < 3.9:
				yeni[k] = al.size()
				al.append(k)
		if al.size() < 500:
			continue
		var raf := PackedInt32Array()
		var kalan := PackedInt32Array()
		for t in range(0, ix.size(), 3):
			var k := yeni[ix[t]]
			if k < 0:
				kalan.append(ix[t])
				kalan.append(ix[t + 1])
				kalan.append(ix[t + 2])
			else:
				raf.append(k)
				raf.append(yeni[ix[t + 1]])
				raf.append(yeni[ix[t + 2]])
		var bic: int = (mi.mesh as ArrayMesh).surface_get_format(0) & (Mesh.ARRAY_FORMAT_CUSTOM_MASK << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
		var rz: Array = []
		rz.resize(Mesh.ARRAY_MAX)
		for c in Mesh.ARRAY_MAX:
			if dz[c] == null or c == Mesh.ARRAY_INDEX:
				continue
			var eski: Variant = dz[c]
			var bol: int = eski.size() / ver.size()
			var kop: Variant = eski.duplicate()
			kop.resize(al.size() * bol)
			for k in al.size():
				for q in bol:
					kop[k * bol + q] = eski[al[k] * bol + q]
			rz[c] = kop
		rz[Mesh.ARRAY_INDEX] = raf
		if rz[Mesh.ARRAY_COLOR] is PackedColorArray:      # tepesinin pişmiş ışığı lamba hizasından: yere yatınca apak kalıyordu
			var rk: PackedColorArray = rz[Mesh.ARRAY_COLOR]
			for k in rk.size():
				if (rz[Mesh.ARRAY_NORMAL][k] as Vector3).y > 0.7 and (rz[Mesh.ARRAY_VERTEX][k] as Vector3).y > 3.3:
					rk[k] = Color(rk[k].r * 0.42, rk[k].g * 0.42, rk[k].b, rk[k].a)
			rz[Mesh.ARRAY_COLOR] = rk
		dz[Mesh.ARRAY_INDEX] = kalan
		var ra := ArrayMesh.new()
		ra.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rz, [], {}, bic)
		var ka := ArrayMesh.new()
		ka.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz, [], {}, bic)
		_raf_kit = mi
		_raf_tam = mi.mesh
		_raf_kalan = ka
		_raf_pivot = Node3D.new()
		_raf_pivot.name = "MaviRaf"
		_raf_pivot.position = RAF_EKSEN
		_raf_pivot.visible = false
		archive.add_child(_raf_pivot)
		var m := MeshInstance3D.new()
		m.mesh = ra
		m.material_override = mi.material_override
		m.layers = mi.layers
		m.cast_shadow = mi.cast_shadow
		m.position = -RAF_EKSEN
		m.set_meta("no_bake", true)
		m.set_meta("birlik_yok", true)
		_raf_pivot.add_child(m)
		return


## Raf önüne a kadar yatar; dosyalar yarı yola dek üstünde gelir, sonra kayıp saçılır
func _raf_yatir(a: float, bagli: Array) -> void:
	if not is_instance_valid(_raf_pivot):
		return
	_raf_pivot.rotation.x = a
	for q: Array in bagli:
		var d: MeshInstance3D = q[0]
		if d.has_meta("saciliyor"):
			continue
		d.transform = _raf_pivot.transform * (q[1] as Transform3D)
		if a < 0.75:
			continue
		d.set_meta("saciliyor", true)
		var e: Dictionary = {}
		for y: Dictionary in _yerde:
			if y["d"] == d:
				e = y
		var yer: Vector3 = e["yer"]
		var bas := d.position
		var q0 := d.basis.get_rotation_quaternion()
		var q1 := Quaternion.from_euler(Vector3(0, 0.6 + yer.x, 0))
		var olc := d.scale
		var tw := d.create_tween()
		tw.tween_method(func(t: float) -> void:
			d.position = bas.lerp(yer, t) + Vector3(0, 0.9 * t * (1.0 - t), 0)
			d.basis = Basis(q0.slerp(q1, t)).scaled(olc), 0.0, 1.0, 0.62).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func() -> void:
			Audio.sfx("land_thud", -10.0, 1.4)
			_toz(yer, 0.45)
			d.remove_meta("saciliyor"))


## Raf yere çarpar: toz, gümbürtü; altından tomarlar yuvarlanır (sonra kâtipler toplar)
func _raf_carpti() -> void:
	Audio.sfx("land_thud", 0.0, 0.55)
	Audio.sfx("cave_in", -9.0, 1.35)
	Audio.sfx("wood_creak", -3.0, 0.6)
	player.shake(0.7)
	for q: Vector3 in [Vector3(-1.4, 0.2, -6.6), Vector3(0.0, 0.2, -6.4), Vector3(1.4, 0.2, -6.6), Vector3(-1.7, 0.2, -8.4), Vector3(1.7, 0.2, -8.4), Vector3(0, 0.9, -8.2)]:
		_toz(q, 1.9)
	theodoros.emote("surprise")
	var rn := RandomNumberGenerator.new()
	rn.seed = 1204
	for g: Vector3 in [Vector3(-3.0, 0, -7.9), Vector3(2.6, 0, -7.9), Vector3(-0.3, 0, -5.95)]:
		var y := Node3D.new()
		y.position = g
		y.set_meta("raf", true)
		archive.add_child(y)
		_yigin.append(y)
		for i in 5:
			var t := Node3D.new()
			var ic := Node3D.new()
			y.add_child(t)
			t.add_child(ic)
			var r := rn.randf_range(0.027, 0.036)
			MK.coklu(ic, "esya/el/esya_harita_rulosu", [MK.direk(Vector3(-0.23, 0, 0), Vector3(0.23, 0, 0), r, rn.randf() * TAU)], {"ton": [Color(0.95, 0.88, 0.7), Color(0.86, 0.76, 0.56), Color(0.98, 0.93, 0.8)][i % 3]})
			t.rotation.y = rn.randf_range(-0.9, 0.9) + (PI * 0.5 if absf(g.x) > 1.0 else 0.0)
			var son := Vector3(rn.randf_range(-0.55, 0.55), r + 0.004, rn.randf_range(-0.38, 0.38) if absf(g.x) < 1.0 else rn.randf_range(-0.7, 0.7))
			var bas := Vector3(clampf(g.x, -1.35, 1.35) + rn.randf_range(-0.3, 0.3), 0.12, -6.75 if absf(g.x) < 1.0 else g.z + son.z) - g
			t.position = bas
			var yol := bas.distance_to(son)
			var tw := t.create_tween()
			tw.tween_method(func(u: float) -> void:
				t.position = Vector3(lerpf(bas.x, son.x, u), lerpf(bas.y, son.y, minf(1.0, u * 3.0)), lerpf(bas.z, son.z, u))
				ic.rotation.x = u * yol / r, 0.0, 1.0, rn.randf_range(0.7, 1.3)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		_kagitlar(y, rn, 5, 0.7, 0.004)


## Raf Theodoros'la birlikte üç asılışta kaldırılır: ucundan tutulur, diklendikçe altına girilip itilir
func _raf_kaldir() -> void:
	_busy = true
	hud.set_prompt("")
	hud.set_objective("")
	player.frozen = true
	_raf_alan.queue_free()
	_raf_kati.queue_free()
	if is_instance_valid(_held_doc):
		_held_doc.visible = false
	theodoros.look_target = null
	Stage.approach(theodoros, archive.to_global(Vector3(-1.98, 0, -6.95)), 0.0, 2.1)      # o yan dikmesinden tutar
	await Stage.walk_player(player, archive.to_global(Vector3(0.45, 0, -6.05)), 0.0, archive.to_global(Vector3(0.1, 0.45, -7.4)), 1.5)
	var bek := 0.0
	while bek < 2.0 and theodoros.get_meta("stage_walk", false):
		await get_tree().process_frame
		bek += get_process_delta_time()
	if not is_inside_tree():
		return
	Stage.face(theodoros, archive.to_global(Vector3(-1.5, 0.6, -7.1)))
	player.duck(0.55, 0.8)
	await _wait(0.45)
	var a := PI * 0.5
	for h: Array in [[deg_to_rad(65.0), 0.95], [deg_to_rad(36.0), 1.25], [0.0, 1.1]]:
		Audio.sfx("wood_creak", -4.0, randf_range(0.7, 0.85))
		Audio.sfx("cloth", -10.0, 0.8)
		if a < 1.5 and float(h[0]) > 0.0:
			player.duck(0.4, 0.75)      # raf başının üstünden geçerken eğilir
		var z := _raf_tut_yeri(h[0]).z - 0.15
		Stage.approach(theodoros, archive.to_global(Vector3(-1.98, 0, z)), 0.0, 1.5)
		Stage.reach(theodoros, archive.to_global(Vector3(-1.5, 1.15, z - 0.05)), float(h[1]))
		var tw := create_tween().set_trans(Tween.TRANS_SINE)
		tw.tween_method(_raf_dikle, a, float(h[0]), float(h[1]))
		await tw.finished
		if not is_inside_tree():
			return
		a = h[0]
		if a > 0.0:
			await _wait(0.22)
	player.release_both()
	Audio.sfx("land_thud", -5.0, 0.7)
	player.shake(0.2)
	for x: float in [-1.2, 0.0, 1.2]:
		_toz(Vector3(x, 0.1, -9.9), 0.8)
	_raf_kit.mesh = _raf_tam
	_raf_pivot.visible = false
	_raf_devrik = false
	if is_instance_valid(_held_doc):
		_held_doc.visible = true
	theodoros.look_target = player
	theodoros.emote("nod")
	for g in range(DAGINIK.size(), _yigin.size()):
		_topla(g)
	player.frozen = false
	_busy = false
	_update_objective()
	player.odak_yenile()


## Raf a kadar yatıkken elin tuttuğu yer (arşivin yerelinde, x 0): önce tepesinin kenarı, tepe baş boyunu aşınca omuz boyu
func _raf_tut_yeri(a: float) -> Vector3:
	return Transform3D(Basis(Vector3.RIGHT, a), RAF_EKSEN) * _raf_tut_yerel(a)


## 0: raf hâlâ önünde alçak, 1: tepesi başının üstünden geçti
static func _raf_alti(a: float) -> float:
	return smoothstep(1.55, 2.1, 3.46 * cos(a))


static func _raf_tut_yerel(a: float) -> Vector3:
	return Vector3(0, lerpf(3.46, 1.32 / maxf(0.38, cos(a)), _raf_alti(a)), lerpf(0.03, -0.30, smoothstep(1.2, 1.55, a)))


func _raf_dikle(a: float) -> void:
	if not is_instance_valid(_raf_pivot):
		return
	_raf_pivot.rotation.x = a
	var y := _raf_tut_yerel(a)
	var g := _raf_tut_yeri(a)
	var p := archive.to_global(Vector3(0.45, 0, g.z + 0.66))
	player.global_position = Vector3(p.x, player.global_position.y, p.z)
	player.face(archive.to_global(Vector3(lerpf(0.1, 0.4, _raf_alti(a)), maxf(0.75, g.y), g.z - 0.25)))
	player.hold_both(Vector3(0.45 - 0.24, y.y, y.z), Vector3(0.45 + 0.24, y.y, y.z), _raf_pivot)


## Yanlış raf: cilt rafın kenarına konur, durmaz, kayıp yere düşer; oyuncu eğilip yeniden alır
func _yanlis_raf(shelf: String, bas: Vector3) -> void:
	var i: int = _el.pop_back()
	_kucak_kur()
	player.hand_gesture("reach")
	Audio.sfx("wood_creak", -14.0, 1.7)
	var p: Vector3 = SHELVES[shelf]
	var x := randf_range(-0.7, 0.7)
	var yer := p + Vector3(x, 0.05, 1.75)
	var d := _dosya_ag(i, yer, false)
	d.global_position = bas
	d.rotation = Vector3(0.0, 0.3, 0.0)
	var e := {"d": d, "renk": String(DOCS[i]), "no": _yer_no, "yer": yer, "dosya": i}
	_yer_no += 1
	_yerde.append(e)
	var tw := d.create_tween()
	tw.tween_property(d, "position", p + Vector3(x, SHELF_PLANKS[1] + 0.05, 0.3), _d(0.3)).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(_d(0.25))
	tw.tween_property(d, "position", p + Vector3(x, SHELF_PLANKS[1] + 0.02, 0.62), _d(0.3)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(d, "rotation:x", 0.7, _d(0.3))
	tw.tween_property(d, "position", yer, _d(0.42)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(d, "rotation", Vector3(0, 0.3 + x, 0), _d(0.42))
	tw.tween_callback(Audio.sfx.bind("land_thud", -10.0, 1.5))
	tw.tween_callback(func() -> void:
		_toz(yer, 0.35)
		e["alan"] = Props.interactable(archive, "yerde_%d" % int(e["no"]), Vector3(1.0, 0.9, 1.0), yer + Vector3(0, 0.4, 0)))
	_update_objective()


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
	# Işınlanarak gelir: ışık patlaması, yerde genişleyen halka, havalanan kâğıtlar; herkes dönüp bakar. Oyuncu yalnız bu
	# bir iki saniye durur
	var at := Vector3(0, 0, 7.5)
	player.frozen = true
	Audio.sfx("machine_jump", -4.0)
	Stage.oyuncu_don(player, at + Vector3(0, 1.5, 0), 0.45)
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
		if (p as Person).has_meta("tasiyor"):
			continue      # kucağı tomar dolu: işini bitirir
		(p as Person).set_activity("")
		(p as Person).look_target = nihat
		(p as Person).emote("surprise")
	player.frozen = GameState.autotest      # ışık söndü: söz oyuncu serbestken sürer
	await _n("D10A_N_01")
	# Tolga Nihat'ı ilk kez görüyor (Bölüm 7'de onu yalnız uzaktan izledi): önce adını öğrenir
	await _t("D10A_T_N_02_NEW")
	if Stage.fast():
		await Stage.approach(nihat, player.global_position, 2.0)
		await _n("D10A_N_INTRO")
	else:
		Stage.approach(nihat, player.global_position, 2.0)      # tanışma 6.6 m öteden olmasın: konuşarak Tolga'nın yanına gelir (6 sn susup yürüyordu)
		await _n("D10A_N_INTRO")
		_katipler_yazsin()
		await Stage.settle(nihat)
	await _n("D10A_N_03")
	# Çerçevenin önü: Nihat sağda, Theodoros solda, oyuncunun yeri ortada (üçü ve belge aynı kadrajda)
	nihat.look_target = null
	var n_yer := FORM_AT * Vector3(1, 0, 1) + Vector3(1.4, 0, -0.95)
	var t_yer := FORM_AT * Vector3(1, 0, 1) + Vector3(1.5, 0, 1.15)
	if GameState.autotest:
		await Stage.approach(nihat, n_yer, 0.0, 1.8)
		nihat.face_toward(FORM_AT)
		player.face(FORM_AT)
		await _n("D10A_N_FORM_1")
		await _n("D10A_N_FORM_2")
	else:
		# Oyuncu serbest: Nihat'ın donup kaldığı çerçeveye kendisi gidip bakar (son dosyadan imzaya iki dakika kıpırdayamıyordu)
		await Stage.approach(nihat, n_yer, 0.0, 1.9)      # kâtibi ve masayı dolaşır (2 sn'de içlerinden kayıyordu)
		nihat.face_toward(FORM_AT)
		phase = "form"
		hud.set_objective(tr("UI_OBJ10A_FORM"), FORM_AT, 0.0)
		player.odak_yenile()
		theodoros.look_target = null
		_theodoros_gelsin(t_yer)      # belgeyi o yazdı: sözü gelmeden çerçevenin öbür yanında
		hud.say_chain([["SPK_NIHAT", "D10A_N_FORM_1"], ["SPK_NIHAT", "D10A_N_FORM_2"]])
		while phase in ["form", "form_bakti"] or hud.chain_busy():
			await get_tree().process_frame
		hud.set_objective("")
		player.frozen = true
	nihat.look_target = player
	# Soru doğrudan Tolga'ya: Tolga çerçevenin önüne, ikisinin arasına gelir (7.7 m öteden soruluyordu)
	await Stage.walk_player(player, FORM_AT * Vector3(1, 0, 1) + Vector3(3.15, 0, 0.15), 0.0, nihat.global_position + Vector3(0, 1.5, 0), 4.0)
	nihat.face_toward(player.global_position)
	player.face(nihat.global_position + Vector3(0, 1.5, 0))
	await _n("D10A_N_FORM_3")
	await _t("D10A_T_FORM_4")
	if not GameState.autotest:
		theodoros.look_target = player
		theodoros.emote("point")      # "O formu ben yazdım!"
		await Stage.oyuncu_don(player, theodoros.global_position.lerp(FORM_AT * Vector3(1, 0, 1), 0.3) + Vector3(0, 1.6, 0), 0.5)
	player.frozen = GameState.autotest
	await _th("D10A_TH_FORM_5")
	await _n("D10A_N_FORM_6")
	player.frozen = true
	if not Stage.fast():
		await _duvardan_indir()


func _theodoros_gelsin(yer: Vector3) -> void:
	await Stage.approach(theodoros, yer, 0.0, 1.9)
	Stage.face(theodoros, FORM_AT)


## Belge çerçeveden Nihat'ın eliyle iner, dürülür; otağa giden de geri asılan da budur
func _duvardan_indir() -> void:
	nihat.look_target = null
	Stage.oyuncu_don(player, FORM_AT + Vector3(0, -0.35, 0), 0.5)
	await Stage.approach(nihat, FORM_AT * Vector3(1, 0, 1) + Vector3(0.95, 0, -0.45), 0.0, 1.4)
	Stage.face(nihat, FORM_AT)
	Stage.reach(nihat, FORM_AT + Vector3(0.05, -0.55, -0.1), 0.7)
	Stage.reach(nihat, FORM_AT + Vector3(0.05, -0.55, 0.35), 0.7, true)
	await _wait(0.6)
	Audio.sfx("newspaper", -10.0, 0.9)
	var rl := _rulo_model(0.9, 0.03)
	archive.add_child(rl)
	rl.global_transform = Transform3D(Basis(Vector3.UP, PI * 0.5), FORM_AT + Vector3(0.09, -0.66, 0))
	var tw := create_tween()
	tw.tween_method(_ac.bind(_form_resmi, rl), 1.0, 0.0, 0.9).set_trans(Tween.TRANS_SINE)      # aşağıdan yukarı dürülür
	await tw.finished
	_form_resmi.visible = false
	archive.remove_child(rl)
	nihat.hold_item(rl, false, false)
	nihat.look_target = player
	await _wait(0.9)


## Çerçevedeki kâğıt u kadar açık (0: bütünü ruloda, 1: açılmış); rulo açık kısmın altındadır
func _ac(u: float, kagit: Node3D, rl: Node3D) -> void:
	var sp := kagit.get_node("Kagit") as Sprite3D
	var boy: float = sp.texture.get_height()
	sp.region_enabled = u < 1.0
	sp.region_rect = Rect2(0, 0, sp.texture.get_width(), maxf(1.0, boy * u))
	sp.position.y = boy * sp.pixel_size * 0.5 * (1.0 - u)
	var alt := boy * sp.pixel_size * (0.5 - u)
	for c in kagit.get_node("Yazi").get_children():
		(c as Node3D).visible = u >= 1.0 or ((c as Node3D).position.y > alt + 0.02 and c.name != "T") or (c.name == "T" and alt < -0.45)
	rl.global_position = kagit.global_position + Vector3(0.035, alt, 0)
	rl.rotation.x = u * 12.0
	rl.scale = Vector3(1.0, 1.0, 1.0) * lerpf(1.0, 0.45, u)
	rl.scale.x = 1.0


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
	nihat.hold_item(_el_belgesi(false), true, false)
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
	await hall.page_present(_el_belgesi(false), hand_at, true, nihat if Person.DEVIR else null)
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
		if Stage.fast() or nusha == null:
			nihat.release_item()
		else:
			await _katla(nusha)
		hall.fatih.talking = true
		player.face(hall.fatih.global_position + Vector3(0, 1.7, 0))
		var gelen := [] if Stage.fast() else _muhafizlar_gelsin()
		await hud.say("SPK_FATIH", "D10A_F_REFUSE_CAMP")    # gece ordugâhta ateş başı (Bölüm 11), ertesi gün huzur
		hall.fatih.talking = false
		if not gelen.is_empty():
			_kapiya_goturulur(gelen)
			await _wait(2.4)
		await hud.fade_to(1.0, 0.8)
		await hud.card([[tr("UI_CH10A_GIUST"), 24, Color("f2e6c9")]], 2.6)
		hud.clear_card()
		GameState.flags["refused_bureau"] = true
		_outcome = "10A.2"
		return
	# Nihat yanına gelir, form ve kalem elden ele geçer; "(Yazar) T." (form Tolga'nın elinde boşluktan beliriyordu)
	await Stage.approach(nihat, player.global_position, 1.1, 1.4)
	if Stage.fast() or nusha == null or not is_instance_valid(nusha) or not nusha.is_inside_tree():
		nihat.release_item()
		await _t("D10A_T_SIGN")
	else:
		await _imza_at(nusha)
	Audio.sfx("typewriter_bell", -6.0)
	GameState.flags["form_z1_signed"] = true
	await _wait(0.9)
	if is_instance_valid(nusha) and nusha.is_inside_tree():
		nusha.get_parent().remove_child(nusha)
		nusha.queue_free()
	# İlk Büro toplantısı: arşivde, mum ışığında
	await hud.fade_to(1.0, 0.8)
	hall.queue_free()
	Audio.music("byzantium")
	_make_env()
	archive.visible = true
	# Masanın karşı yanında yan yana, yüzleri kurucu üyeye; önlerinde tutanak ve Nihat'ın daktilosu
	nihat.release_item()
	nihat.position = TABLE + Vector3(0.62, 0, -0.98)
	nihat.rotation.y = 0.0
	theodoros.discount_move(TABLE + Vector3(-0.72, 0, -0.98) - theodoros.position)
	theodoros.position = TABLE + Vector3(-0.72, 0, -0.98)
	theodoros.rotation.y = 0.0
	_toplanti_masasi()
	_katipler_yazsin()
	for o in _yigin:
		_yigin_kaldir(o)
	player.global_position = TABLE + Vector3(0, 0.1, 2.3)
	player.face(TABLE + Vector3(0, 1.45, -0.98))
	nihat.look_target = player
	theodoros.look_target = player
	await hud.card([[tr("UI_CH10A_MEETING"), 28, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	# Çerçeve boş: imzalı form dürülü hâlde Tolga'nın elinde, toplantı sürerken yerine o asar (43 sn donuk dinleniyordu)
	_form_resmi.visible = false
	(_form_resmi.get_node("Kagit") as Sprite3D).texture = _z1_doku(true)
	_t_yaz(_form_resmi, 1.0)
	_imzali = _rulo_model(0.9, 0.03)
	player.hold_model(_imzali)
	_imzali.position = Vector3(0.2, -0.24, -0.62)
	_imzali.rotation = Vector3(0, 1.15, 0.32)
	await hud.fade_to(0.0, 0.8)
	hud.soz_akisi([["SPK_NIHAT", "D10A_N_MEET_1", _daktilo_yaz.bind(4)], ["SPK_THEODOROS", "D10A_TH_MEET_2", func():
			if not GameState.autotest:      # açılış sözü dinlendi: form yerine asılsın
				phase = "as"
				hud.set_objective(tr("UI_OBJ10A_AS"), FORM_AT, 0.0)
				player.odak_yenile()],
		["SPK_TOLGA", "D10A_T_MEET_3"], ["SPK_NIHAT", "D10A_N_MEET_4", _daktilo_yaz.bind(5)]])
	if GameState.autotest:
		_as()
	else:
		phase = "toplanti"
		player.frozen = false
	await hud.soz_bitsin()
	_daktilo_yaz(6)      # "Arkada daktilo sesi mi var?"
	await _wait(0.7)
	if GameState.telsiz_bag <= 0 and str(GameState.chapter_outcomes.get(8, "")) != "8.4":
		Audio.sfx("radio_static", -8.0)
	if await _radio_ok():
		await hud.say("SPK_HIKMET", "D10A_H_RADIO")
		await _t("D10A_T_RADIO")
	while phase == "as":
		await get_tree().process_frame
	await _wait(0.8)
	# "Kurucu üye erken ayrıldı": Nihat tutanağa yazar, Tolga masadan uzaktadır; görüntü sözün üstüne kararır
	nihat.look_target = null
	Stage.face(nihat, TABLE + Vector3(0.62, 0, 0))
	_daktilo_yaz(5)
	if GameState.autotest:
		await _n("D10A_N_MEET_5")
	else:
		var soz := [false]
		var ak := func() -> void:
			await _n("D10A_N_MEET_5")
			soz[0] = true
		ak.call()
		await _wait(4.2)
		hud.fade_to(1.0, 2.2)
		while not soz[0]:
			await get_tree().process_frame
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
	# Rulo çerçevenin üst kenarına takılır, belge aşağı doğru açılır: başlık, Fatih'in mührü, en son "T."
	var ust := Transform3D(Basis(Vector3.UP, PI * 0.5), FORM_AT + Vector3(0.095, 0.6, 0))
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(f, "global_transform", ust, _d(0.7))
	tw.tween_callback(func() -> void:
		_ac(0.0, _form_resmi, f)
		_form_resmi.visible = true
		Audio.sfx("newspaper", -8.0, 0.85))
	tw.tween_method(_ac.bind(_form_resmi, f), 0.0, 1.0, _d(1.1))
	await tw.finished
	f.queue_free()
	Audio.sfx("stamp", -6.0)
	_toz(FORM_AT + Vector3(0.2, -0.6, 0), 0.3)
	nihat.look_target = _form_resmi
	nihat.emote("bow")
	theodoros.emote("cheer")
	for s in _scribes:
		s.emote("nod")
	hud.set_prompt("")


## Toplantı masası: ortada kâtip tutanağı, Nihat'ın önünde Büro daktilosu (tuşları ona bakar)
func _toplanti_masasi() -> void:
	_masa_eli = Node3D.new()
	_masa_eli.position = TABLE + Vector3(0, 0.904, 0)
	archive.add_child(_masa_eli)
	preload("res://scripts/level/buro_koridor.gd").daktilo(_masa_eli, Vector3(0.62, 0, -0.2), PI)
	var rn := RandomNumberGenerator.new()
	rn.seed = 1977
	_kagitlar(_masa_eli, rn, 3, 0.09, 0.002)


## Nihat iki eliyle n tuş dizisi vurur; ses daktilonun durduğu yerden gelir
func _daktilo_yaz(n: int) -> void:
	if Stage.fast() or not is_instance_valid(_masa_eli):
		return
	var tus := Node3D.new()
	_masa_eli.add_child(tus)
	tus.position = Vector3(0.62, 0.1, -0.31)
	Stage.grip_hold(nihat, tus, [Vector3(0.075, 0.0, 0.0), Vector3(-0.075, 0.0, 0.0)], -1.0, 0.16)
	for i in n:
		Audio.sfx_at("typewriter", _masa_eli, -4.0, randf_range(0.96, 1.04))
		for k in 5:
			if not is_instance_valid(tus):
				return
			tus.position.y = 0.1 + (0.018 if k % 2 == 0 else 0.0)
			tus.position.x = 0.62 + randf_range(-0.03, 0.03)
			await _wait(0.13)
	Stage.grip_release(nihat)
	tus.queue_free()


## Nihat'ın elinde tuttuğu Z-1 (el boyu): yüzü duvardakinin aynısı
static func _el_belgesi(onayli: bool) -> Node3D:
	var n := Handover.form_model()
	var b := _belge(0.207, onayli)
	b.name = "Z1"
	b.position.z = 0.0042
	n.add_child(b)
	Props.strip_outlines(n)
	return n


## "(Yazar) T.": nüsha ve kalem Nihat'ın elinden Tolga'nın önüne gelir; oyuncu E'yi basılı tuttukça kalemin ucu satırda
## gezer, harf o anda kâğıtta belirir. Söz harf çıkarken başlar
func _imza_at(nusha: Node3D) -> void:
	player.tuck_hand(true)
	player.face(nihat.global_position + Vector3(0, 1.45, 0))
	var gt := nusha.global_transform
	nihat.release_item()
	player.hold_model(nusha)
	nusha.global_transform = gt
	Audio.sfx("newspaper", -12.0, 1.3)
	nusha.set_meta("transient", true)
	var kalem := nusha.get_node_or_null("Kalem") as Node3D
	if kalem:
		kalem.visible = false
	for c in nusha.get_children():      # G38'siz yolda kalem ilkel parça: gizlenir, elle tutulan kalem gelir
		if c is MeshInstance3D and (c as MeshInstance3D).mesh is CylinderMesh:
			c.visible = false
	var belge := nusha.get_node("Z1") as Node3D
	var kl := _pen_model()
	nusha.add_child(kl)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(nusha, "position", Vector3(-0.045, 0.055, -0.36), 0.6)
	tw.tween_property(nusha, "rotation", Vector3(-0.22, 0.06, 0.02), 0.6)
	tw.tween_property(nusha, "scale", Vector3.ONE, 0.6)
	_kalem_koy(belge, kl, 0.0, 0.03)
	await tw.finished
	if not is_inside_tree():
		return
	nihat.look_target = player
	var u := 0.0
	var soz := [false]
	var basladi := false
	hud.konusurken_is = true      # E yazar, sözü geçmez
	hud.set_prompt(tr("UI_PROMPT10A_IMZA"))
	while u < 1.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if get_tree().paused:
			continue
		var yaz := Input.is_action_pressed("interact") or GameState.autotest
		if yaz:
			u = minf(1.0, u + get_process_delta_time() / 1.9)
			if not basladi:
				basladi = true
				hud.set_prompt("")
				Audio.sfx("paper_tear", -18.0, 1.5)
				var ak := func() -> void:
					await _t("D10A_T_SIGN")
					soz[0] = true
				ak.call()
		_kalem_koy(belge, kl, u, 0.0 if yaz else 0.012)
	hud.konusurken_is = false
	hud.set_prompt("")
	var kt := kl.create_tween()
	kt.tween_property(kl, "position", kl.position + Vector3(0.09, -0.05, 0.08), 0.5).set_trans(Tween.TRANS_SINE)
	while not soz[0]:
		await get_tree().process_frame
	player.tuck_hand(false)


## Kalemin ucu harfin u'daki noktasında, gövdesi yazanın eline (sağ alta, öne) yatık. kalk: ucun kâğıttan yüksekliği
func _kalem_koy(belge: Node3D, kl: Node3D, u: float, kalk: float) -> void:
	var y := belge.get_node("Yazi") as Node3D
	var uc := belge.transform * (y.transform * _t_yaz(belge, u))
	var d := Vector3(-0.5, 0.42, -0.75).normalized()      # uca doğru
	kl.transform = Transform3D(Basis.looking_at(d, Vector3.UP), uc - d * 0.088 + Vector3(0, 0, kalk))


## Red: Nihat nüshayı ikiye katlar, koynuna koyar, başını eğer (kâğıt ve kalem bir anda yok oluyordu)
func _katla(nusha: Node3D) -> void:
	if not is_instance_valid(nusha) or not nusha.is_inside_tree():
		nihat.release_item()
		return
	Audio.sfx("newspaper", -12.0, 1.2)
	var tw := nusha.create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(nusha, "scale:y", nusha.scale.y * 0.5, 0.45)
	tw.tween_property(nusha, "scale:x", nusha.scale.x * 0.55, 0.4)
	await tw.finished
	Stage.reach(nihat, nihat.global_transform * Vector3(0.06, 1.28, 0.16), 0.5)
	await _wait(0.42)
	nihat.release_item()
	await _wait(0.5)
	nihat.emote("bow")


## "(Muhafızlara) Frenk'i ordugâhta bir ateşin başına oturtun": yolun iki yanındaki iki mızraklı Tolga'nın yanına gelir
func _muhafizlar_gelsin() -> Array:
	var iki: Array = []
	for g in hall.get_children():
		if g is Soldier and absf(absf((g as Node3D).position.x) - 2.5) < 0.3 and (g as Node3D).position.z < 5.0 and (g as Node3D).position.z > 0.0:
			iki.append(g)
	for g: Soldier in iki:
		var s := signf(g.position.x)
		_muhafiz_gel(g, player.global_position + Vector3(s * 0.95, 0, -0.35))
	return iki


func _muhafiz_gel(g: Soldier, yer: Vector3) -> void:
	await _wait(1.0)
	await Stage.approach(g, yer, 0.0, 1.7)
	Stage.face(g, player.global_position)


func _kapiya_goturulur(iki: Array) -> void:
	var hedef := OTAG_OFFSET + OtagHall.ENTRY + Vector3(0, 0, -1.0)
	for g: Soldier in iki:
		await Stage.settle(g)
		Stage.approach(g, hedef + Vector3(signf(g.global_position.x - OTAG_OFFSET.x) * 0.95, 0, 0.6), 0.0, 1.9)
	await Stage.walk_player(player, hedef, 0.0, hedef + Vector3(0, 1.5, 3.0), 4.0)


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
		if id.begins_with("yerde_") and _el.size() < 2:
			for e: Dictionary in _yerde:
				if "yerde_%d" % int(e["no"]) == id:
					p = tr("UI_PROMPT10A_TOPLA") % _konu(int(e["dosya"]))
		elif id == "table" and _el.size() < 2 and _alinan < DOCS.size():
			p = tr("UI_PROMPT10A_TAKE" if _el.is_empty() else "UI_PROMPT10A_TAKE2")
		elif id == "raf_kaldir" and _raf_devrik:
			p = tr("UI_PROMPT10A_KALDIR")
		elif id.begins_with("shelf_") and not _el.is_empty() and not (_raf_devrik and id == "shelf_blue"):      # rafın rengini levhası söyler; eli boşken istem yok
			p = tr("UI_PROMPT10A_KOY")
	elif phase == "giris" and id == "table" and not _ip_cozuldu:
		p = tr("UI_PROMPT10A_IP")
	elif phase == "form" and id == "form":
		p = tr("UI_PROMPT10A_FORM")
	elif phase == "as" and id == "form":
		p = tr("UI_PROMPT10A_ASIL")
	hud.set_prompt(p)


func _on_interact(id: String) -> void:
	if phase == "form" and id == "form":
		phase = "form_bakti"
		hud.set_prompt("")
		_yakin_bak()
		return
	if phase == "giris" and id == "table":
		_ip_coz()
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
	elif id == "raf_kaldir":
		if _raf_devrik:
			await _raf_kaldir()
	elif id.begins_with("shelf_") and not (_raf_devrik and id == "shelf_blue"):
		await _place(id.trim_prefix("shelf_"))
	_on_focus(player.focus_id)


## Belgeye eğilip bakar: görüş iki saniye boş imza çizgisine yaklaşır
func _yakin_bak() -> void:
	player.frozen = true
	await Stage.walk_player(player, FORM_AT * Vector3(1, 0, 1) + Vector3(1.75, 0, 0.1), 0.0, FORM_AT + Vector3(0, -0.2, 0), 2.0)
	await Stage.oyuncu_don(player, FORM_AT + Vector3(0, -0.36, -0.06), 0.4)
	player._fov_to(0.42, 0.5)
	await _wait(2.1)
	player._fov_to(1.0, 0.4)
	player.frozen = false
	phase = "form_goruldu"


# ================================================================ yardımcılar

## Dolma kalem: siyah gövde, altın uç.
## W19 FX-C: imza nüshası (Handover.form_model) ön yüzünde dik yatan kalemle. Kalem ince (7 mm): yaprak 1,6 cm'yi aşmasın
## (GDeri._yaprak), ağlar formun doğrudan çocuğu (gösterme kart tutuşu: GDeri._goster_yaprak)
static func _nusha_model() -> Node3D:
	var n := _el_belgesi(true)      # Fatih az önce onayladı: mühürlü, imza çizgisi boş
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
		kl.position = Vector3(0.04, 0.0, 0.014)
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
	for id in _ortu:
		(_ortu[id] as Node3D).visible = false
	_placed = 2
	_el = [2]
	_kucak_kur()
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
