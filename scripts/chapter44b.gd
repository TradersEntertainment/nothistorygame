extends Node3D

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Cephe := preload("res://scripts/level/cephe.gd")
const KuyuAgzi := preload("res://scripts/level/kuyu_agzi.gd")
const SuYigini := preload("res://scripts/level/su_yigini.gd")
const Uzak := preload("res://scripts/npc/uzak_hedef.gd")
const IpElleri := preload("res://scripts/player/ip_elleri.gd")
const BakisYardimi := preload("res://scripts/player/bakis_yardimi.gd")
## Bölüm 44 (yalnız Bizans tarafı) — Sarnıç (Tolga · 26 Mayıs 1453, Ayasofya'nın batısı, toprağın altı).
## docs/BOLUM_YEREBATAN.md (araştırma ve tasarım).
##
## Iustinianus'un Bazilika Sarnıcı 1453'te unutulmuştur: üstündeki mahalleli evinin dibindeki "kuyu"dan su (ve balık)
## çeker, altında 336 sütunluk bir orman olduğunu bilmez (Gyllius, De Topographia II.20: "Ahali içine açılmış
## kuyulardan her gün su çektiği hâlde ondan en küçük bir şüphe duymuyordu"; 1540'larda bir evin içinden inip ev
## sahibinin kayığında meşale ışığında dolaşır, ev sahibi balık zıpkınlar). Medusa başları 1985–87'ye dek çamurdadır.
##   1 Avlu: Kyra Eudokia'nın kuyusu ("selden beri kuyumdan balık çıkıyor; kovamı biri aşağı çekti; cin var").
##     Tolga ipe tutunup iner, çürük ip kopar: karanlık su.
##   2 Karanlık: yalnız kuyu ağzından inen huzme. Fener (telefon; yoksa çakmak; o da yoksa kumandanın ekranı) açılınca
##     sütun ormanı (hayranlık anı; denetim oyuncuda). Pil %14'ten iner; çakmak 6 sn yanar, 2 sn soğur.
##   3 Kayık: sütun dibinde bağlı eski kayık. Kürek ritmi (RowMeter) + A/D dümen; sütuna çarpan durur. Uzaktaki meşaleye.
##   4 "Cin": meşale, zıpkınla balık tutan Yakovos'undur. Küreğe oturur, kovasına bakmaya gider; Tolga meşalenin peşinden
##     kürek çeker. Kuyudan sarkan kovayı nasıl çektiğini gösterir, Eudokia'nın kovasını Tolga'ya uzatır.
##   5 Sarsıntı (26 Mayıs bombardımanı): tonozdan düşen tuğlalar (önce toz ve halka, sonra taş), bir kemer çöker,
##     Yakovos'un meşalesi suya düşer: sıra değişir, Tolga ışığıyla önden gider. Süre: sarsıntılar sıklaşır.
##   6 Medusa köşesi: ışık suya tutulunca dipte iki taş yüz (biri yan, biri ters). Tespit karesi. Kuyudan yukarı.
##   7 Avlu: "Cin var mı?" — sırrı koru ya da ağzından kaçır.
##   44.1 Sırrı korudu · 44.2 Ağzından kaçırdı ("altınızda saray var"; kimse inanmaz, Paradoks +5)
##   Süre dolarsa (karanlıkta kalınır) Yakovos ipiyle çekip köşeye götürür: cistern_rescued.
## Dallanma: 24.1 (siege_kid) ise selden kurtarılan Venedikli Marco annesiyle bu avluda kalıyordur; tahta atı da kuyuya
##   düşmüştür. Sonuç Bölüm 25'teki son
##   ayinde (Eudokia mumluğun yanında) ve Bölüm 15'in akıbet sayfasında (Yakovos) okunur.
##   --autotest[=blab|dark|kid|nophone]   (varsayılan: 44.1)

const CisternLevel := preload("res://scripts/level/cistern.gd")
const YARD := Vector3(-8.0, 0.0, -52.0)
const WELL := YARD + Vector3(0.0, 0.0, 0.6)
const AVLU_KAPISI := YARD + Vector3(0.0, 0.0, 4.6)      # güney duvarındaki açıklığın (1,9 m) sokak yanı
const AVLU_ICI := YARD + Vector3(-0.2, 0.0, 2.7)          # açıklığın avlu yanı
const EUDOKIA_AT := YARD + Vector3(1.6, 0.0, 1.3)
const HOUSE_DOOR := YARD + Vector3(-3.0, 0.0, -2.6)
const AVLU_BAS := Vector3(0.1, 0.0, 6.6)      # oyuncu avlu kapısının dışındaki sokakta başlar

# ================================================================ AYAR (zorluk ve tempo: sahibin kararı; hepsi burada)
const BATTERY := 14.0              # telefonun pili (%)
const DRAIN := 1.0 / 6.5           # % / sn (fener açık ve oyuncu denetimdeyken; konuşmada akmaz): 14 % ≈ 90 sn
const LIGHTER_ON := 6.0            # çakmak bir yakışta kaç sn yanar
const LIGHTER_COOL := 2.0          # sonra kaç sn soğur
const QUAKE_TIME := 95.0           # sarsıntı evresinin süresi (dolarsa karanlıkta kalınır, Yakovos çeker: kayıp yok)
const YAKOVOS_BAY := Vector2i(9, 7)    # Yakovos'un meşalesi: kayıktan ~48 m (kürekle 20–40 sn; yoldaki üç olay sığsın)
const KAYIK_SUTUN := Vector2i(19, 7)   # kayığın bağlı olduğu sütun: düşüş kuyusundan ~11 m (yüzerek 7 sn)
const KOVA_IP := 2                     # Yakovos'un baktığı kova (cistern.ipler dizini): buluşmadan 20 m güneydeki kuyu
const IP_YERI := Vector3(0, 0.74, -1.72)      # kayığın bağlandığı pruva (kayığın yereli)
const ROW1_EVENTS := [0.2, 0.45, 0.7]  # ilk kürek evresinde olaylar yolun bu kesirlerinde: balık sürüsü, uzak top, şıpırtı
const SHOT_GAP_START := 8.0        # sarsıntı evresinde top atışları arası (sn): başta
const SHOT_GAP_END := 4.5          # … sonda (sıklaşır)
const WARN_SECS := 1.6             # düşüşten önce toz sütunu, gölge ve halka uyarısı (sn)
const FALL_SECS := 0.85            # tonozdan suya düşüş (sn)
const HIT_YAN := 0.95              # küçük parça kayığın ortasından yanlara bu kadar, …
const HIT_BOY := 2.1               # … pruvaya ya da kıça bu kadar yakın düşerse isabet (m): halkanın üstünde duran kayık
const HIT_DARK_SECS := 2.5         # isabette ışık elden kayar: karanlık panik anı (sn)
const HIT_SLOW := 0.45             # isabetten sonra kayık yalpalar: en yüksek hız bu kadar düşer, …
const HIT_SLOW_SECS := 5.0         # … bu sürede yavaş yavaş düzelir
const BIG_SIDE_MIN := 2.0          # büyük tonoz parçası kayığın yanına en az … (m; isabet etmez, kayığı sallar)
const BIG_SIDE_MAX := 3.0          # … en çok
const WAVE_PUSH := 0.8             # her atışta dalga kayığı yana iter (m/sn, sönerek)
const COLLAPSE_AHEAD := 3          # tonoz gözü kayığın kaç göz önünde çöker (rota üstünde)
const COLLAPSE_LATEST := 32.0      # en geç bu saniyede çöker
const COLLAPSE_PAY := 0.62         # köşeye yolun bu kadarı kalınca çöker
const GAP := 1.8                   # çöken gözün batı kemerinde kalan geçidin açıklığı (m; kayığın eni 1,24)
const CURRENT_SPEED := 0.4         # çöküşün ardından suyun dalgası kayığı çöküş yerinden uzağa iter (m/sn)
const CURRENT_SECS := 12.0         # … bu kadar sürer (sönerek)
const FLICKER_SECS := 1.6          # çöküş anında fener titrer
const SUN_PEAK := 5.0              # tonoz yarığından giren gün ışığının tepe parlaklığı (ışık enerjisi)
const SUN_PEAK_SECS := 3.5         # sütun ormanını boydan boya aydınlattığı süre (sn)
const SUN_REST := 1.3              # sonra yarıktan kalıcı huzme (ışık enerjisi)
const AMBIENT_DARK := 0.08         # gözler alışmadan ortam ışığı
const AMBIENT_LIT := 0.75          # gözler alışınca (fener konisinin dışı tam siyah olmasın)
const MEDUSA_STOP := 3.3           # kayık Medusa'lı iki sütunun kaç m güneyinde durur (iki yüz aynı kadrajda)
const MEDUSA_FOV := 36.0           # tespit karesi ve yakın bakış: telefonun kamerası yakınlaştırır (görüş açısı, derece)
const CLIMB_SECS := 6.5            # ip merdiven + demir basamaklar, sudan kilere (yalnız tempo ölçümü; oyuncu kendisi tırmanır)
const CIKIS_PAYI := 1.25           # kilerin döşemesine bu kadar kala tırmanan bileziği aşar

const SEAT := Vector3(0.0, 0.42, 0.35)
const BOAT_R := 0.62
const KOVA_YERI := Vector3(0.2, 0.81, -0.9)      # Eudokia'nın kovası Tolga'nın kayığında, öndeki oturakta (kulpunun tepesi)

var player: Player
var hud: Hud
var city: ByzCity
var cis: Node3D
var phase := "intro"
var _outcome := ""
var _photo := ""
var cam: TespitCam
var meter: RowMeter
var eudokia: Person
var kid: Person
var yakovos: Person
var neighbors: Array[Person] = []
var yard: Node3D
var boat: Node3D
var yboat: Node3D
var _yard_well: Node3D
var _torch_light: OmniLight3D
var _torch_flame: Node3D
var _spot: SpotLight3D
var _fill: OmniLight3D
var _lighter_l: OmniLight3D
var light_kind := "phone"          # phone | lighter | remote
var light_on := false
var battery := BATTERY
var _lighter_t := 0.0
var _lighter_cool := 0.0
var _boat_yaw := 0.0
var _boat_speed := 0.0
var _last_press := -9.0
var _t := 0.0
var _player_yaw_last := 0.0
var bumps := 0
var hits := 0
var _quake_left := QUAKE_TIME
var _bricks: Array[Dictionary] = []
var rescued := false
var _kid_on := false
var awe_seen := false
var _awe_t := 0.0
var _route: Array[Vector3] = []
var _bot_hold := 0.0
var _my_grip: OarGrip
var _oars: Array = []
var _yk_follow := false
var _yk_yol: Array[Vector3] = []    # Yakovos önden giderken: sıradaki noktalar (kürek çeker, oyuncuyu bekler)
var _yk_hiz := 0.0
var _yk_grip: OarGrip
var _yk_kurekler: Array = []
var _yk_kandil: Node3D
var _kova: Node3D                   # Eudokia'nın kovası: Yakovos'un kayığında, sonra Tolga'nınkinde, sonunda avluda
var _kova_alindi := false
var _bag: MeshInstance3D            # kayığı sütuna bağlayan ip
var _bag_uc := Vector3.ZERO
var _bag_yanasma := false
var _quake_d0 := 0.0                # sarsıntıda köşeye olan ilk uzaklık (çöküş yolun payına bağlı)
var _bat_label: Label
var _qt := 0.0                      # sarsıntı evresinde geçen süre
var _next_shot := 3.0
var _shot_n := 0
var _wave := Vector3.ZERO           # atışın dalgası (kayığı yana iter)
var _roll := 0.0                    # kayığın yalpası (atış, düşen parça)
var _current := Vector3.ZERO        # çöküşün suyu
var _current_t := 0.0
var _collapsed := false
var _collapse_at := Vector3.ZERO
var _gap_route: Array[Vector3] = []
var _flicker := 0.0
var _sun: Dictionary = {}
var _sun_light: OmniLight3D
var _dark_left := 0.0               # isabetten sonra ışık elden kaymış (sn)
var _agir_t := 0.0                  # isabetten sonra kayığın ağır kaldığı süre
var _bilge := 0                     # kayığın aldığı su (isabet sayısı, en çok 3)
var _bilge_mesh: MeshInstance3D
var _hen_seen := false
var _row1_done: Array[bool] = [false, false, false]
var events: Array[String] = []      # olay günlüğü (test raporu)
var _max_lights := 0                # test: sarnıçta aynı anda görünür Omni/Spot ışık sayısının en yükseği
var _max_lights_at := ""
var _light_probe := 0.0
var _look_seq := 0


func _ready() -> void:
	GameState.snapshot(44)
	var v := GameState.autotest_variant if GameState.autotest else ""
	if v == "kid":
		GameState.flags["siege_kid"] = true                # Bölüm 24: çocuk saçağa alındı
		GameState.chapter_outcomes[24] = "24.1"
	_kid_on = bool(GameState.flags.get("siege_kid", false))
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
	meter.stroke.connect(func(_good: bool): _last_press = _t)
	light_kind = "phone" if GameState.has_item("phone") else ("lighter" if GameState.has_item("lighter") else "remote")
	if v == "nophone":
		light_kind = "lighter" if GameState.has_item("lighter") else "remote"
	if GameState.autotest:
		Engine.time_scale = 3.0
	_run()


# ================================================================ avlu

func _build_city() -> void:
	if city:
		return
	city = ByzCity.new()
	city.part = "aya"
	add_child(city)
	if city.niko:
		city.niko.visible = false
	_build_yard()


func _free_city() -> void:
	if city:
		remove_child(city)
		city.queue_free()
		city = null
	if yard:
		yard.queue_free()
		yard = null
	for n in neighbors:
		if is_instance_valid(n):
			n.queue_free()
	neighbors.clear()


## Eudokia'nın avlusu: üç yanı alçak taş duvar, arkada evinin cephesi (kapı, kiremit saçak), ortada kuyu bileziği,
## üstünde ahşap çatkı ve makara; kopacak ip makaradan kuyuya iner. Yanda Yakovos'un evinin kapısı (kiler).
func _build_yard() -> void:
	yard = Node3D.new()
	yard.name = "Yard"
	add_child(yard)
	var stone := Color("b8aa90")
	for spec: Array in [[Vector3(-4.6, 1.0, 0.0), Vector3(0.5, 2.0, 7.4)], [Vector3(4.6, 1.0, 0.0), Vector3(0.5, 2.0, 7.4)],
			[Vector3(-2.9, 1.0, 3.7), Vector3(3.9, 2.0, 0.5)], [Vector3(2.9, 1.0, 3.7), Vector3(3.9, 2.0, 0.5)]]:
		Props.set_pattern(Props.solid(yard, spec[1], YARD + spec[0], Color.WHITE), stone, "rubble")
	# ASCI 44: avlu düz renk kutulardandı. Moloz taş duvar, kiremit harpuşta, sıvalı cephe (kapı, pencere, köşe taşı, saçak),
	# taş döşeme, ipte gerçek çamaşır. Çarpışma kutuları ve ölçüler aynı
	var r := RandomNumberGenerator.new()
	r.seed = 4402
	var cd := Dressing.new(4402)
	var tas := Color("a89a82")
	var agac := Color("5e422a")
	cd.at(YARD, 0.0)
	# Duvar üstü: iki yana eğimli kiremit sırası
	for w: Array in [[Vector3(-4.6, 2.0, 0.0), 7.4, 90.0], [Vector3(4.6, 2.0, 0.0), 7.4, 90.0], [Vector3(-2.9, 2.0, 3.7), 3.9, 0.0], [Vector3(2.9, 2.0, 3.7), 3.9, 0.0]]:
		var bn := Basis(Vector3.UP, deg_to_rad(float(w[2])))
		var n := int(float(w[1]) / 0.19)
		for k in n:
			var x: float = (k + 0.5) * float(w[1]) / n - float(w[1]) * 0.5
			for sz: float in [-1.0, 1.0]:
				var e := (bn * Basis(Vector3.RIGHT, sz * deg_to_rad(66.0))).get_euler() * (180.0 / PI)
				cd.cyl(0.075, 0.38, (w[0] as Vector3) + bn * Vector3(x, 0.09 + r.randf() * 0.012, sz * 0.15), Color("a5553a").darkened(r.randf() * 0.22), e, 8, 0.8)
		cd.box(Vector3(float(w[1]), 0.1, 0.6), (w[0] as Vector3) + Vector3(0, 0.02, 0), tas, Vector3(0, float(w[2]), 0))
		cd.cyl(0.085, float(w[1]), (w[0] as Vector3) + Vector3(0, 0.19, 0), Color("9a4c34"), Vector3(0, float(w[2]), 90), 8)
	# Ev cephesi (kuzey): iki katlı, sıvalı; kapı (Yakovos'un evi batıda, Eudokia'nınki doğuda)
	Props.set_pattern(Props.solid(yard, Vector3(9.7, 5.2, 0.6), YARD + Vector3(0, 2.6, -3.9), Color.WHITE), Color("d8c8a8"), "plaster")
	Props.set_pattern(Props.box(yard, Vector3(10.2, 0.12, 1.4), YARD + Vector3(0, 5.3, -3.4), Color.WHITE, Vector3(12, 0, 0)), Color("9a4a32"), "tiles")
	cd.at(YARD + Vector3(0, 0, -3.6), 0.0)
	Cephe.subasman(cd, r, -4.75, -3.75, 0.5, tas)
	Cephe.subasman(cd, r, -2.25, 1.85, 0.5, tas)
	Cephe.subasman(cd, r, 3.35, 4.75, 0.5, tas)
	Cephe.koseler(cd, r, 4.8, 0.52, 5.0, tas)
	Cephe.kusak(cd, r, -4.4, 4.4, 2.86, 2, Color("94593f"))
	Cephe.kusak(cd, r, -4.4, 4.4, 4.75, 2, Color("94593f"))
	Cephe.kapi(cd, r, -3.0, 1.1, 2.1, Color("5a3a22"), false, tas)
	Cephe.kapi(cd, r, 2.6, 1.1, 2.1, Color("3f5a64"), false, tas)
	Cephe.pencere(cd, r, -3.0, 3.75, 0.8, 1.0, agac, Color("5a3a22"), 24.0, tas, 0.03)
	Cephe.pencere(cd, r, -0.2, 3.75, 0.8, 1.0, agac, Color("5a3a22"), 0.0, tas, 0.03)
	Cephe.pencere(cd, r, 2.6, 3.75, 0.8, 1.0, agac, Color("3f5a64"), 32.0, tas, 0.03)
	Cephe.pencere(cd, r, -0.2, 1.65, 0.7, 0.8, agac, Color("5a3a22"), 14.0, tas, 0.03)
	for k in 17:                                  # saçak: mertek uçları, üstünde yuvarlak kiremit sıraları
		cd.box(Vector3(0.09, 0.11, 1.0), Vector3(-4.8 + k * 0.6, 5.12, 0.35), agac.darkened(r.randf() * 0.2), Vector3(12, 0, 0))
	for k in 50:
		cd.cyl(0.09, 1.42, Vector3(-5.0 + k * 0.204, 5.37, 0.2), Color("a5553a").darkened(r.randf() * 0.2), Vector3(102, 0, 0), 8, 0.8)
	# Yer: iri, düzensiz yassı taşlar (eski düz levhanın yerinde)
	Props.set_pattern(Props.box(yard, Vector3(9.0, 0.04, 7.2), YARD + Vector3(0, 0.02, 0), Color.WHITE), Color("a89a80"), "flagstone")
	# Çamaşır ipi, saksılar, küpler, istif
	cd.at(YARD, 0.0)
	cd.cyl(0.012, 6.6, Vector3(3.9, 2.1, 0.0), Color("c8b898"), Vector3(90, 0, 0), 4)
	for k in 3:
		Dressing.CAMASIR.asili(yard, YARD + Vector3(3.9, 2.09, -2.0 + k * 1.5), 0.78, 0.86, [Color("e8e0d0"), Color("7a8aa0"), Color("c8a070")][k], [0, 1, 2][k], 90.0)
	for p: Vector3 in [Vector3(3.6, 0, -3.0), Vector3(-3.8, 0, 2.9), Vector3(3.8, 0, 2.8)]:
		Props.cyl(yard, 0.22, 0.4, YARD + p + Vector3(0, 0.2, 0), Color("a0583a"), Vector3.ZERO, 14, 0.28)
		Props.cyl(yard, 0.26, 0.02, YARD + p + Vector3(0, 0.38, 0), Color("4a3626"), Vector3.ZERO, 14)
		Props.ball(yard, 0.3, YARD + p + Vector3(0, 0.62, 0), Color("4a6a34"), Vector3(1, 0.8, 1), 6)
	Mutfak.esya(yard, "esya_toprak_comlek", YARD + Vector3(-4.05, 0.03, -2.7), Vector3(0.6, 0.78, 0.6), 30.0)
	Mutfak.esya(yard, "esya_toprak_comlek", YARD + Vector3(-4.1, 0.03, -2.05), Vector3(0.46, 0.6, 0.46), 140.0)
	cd.build(yard)
	# Kuyu bileziği, çatkı, makara, ip (tepeden kuyuya)
	_yard_well = Node3D.new()
	_yard_well.position = WELL
	yard.add_child(_yard_well)
	# Ağız ortak parçadan: elle yontulmuş taş örgü, ip oluklu ağız taşları, dibinde yosun ve ıslaklık; içi gerçekten derin
	# (döşeme levhası ağzın içinden geçiyordu: eğilip bakınca 80 cm aşağıda avlu taşı görünüyordu)
	KuyuAgzi.kur(_yard_well, 4431, {"yer_y": 0.04, "dip": -9.0, "ip": Vector2(99, 99) if phase == "end" else Vector2(0.1, 0.0)})
	var curb := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.76
	cyl.height = 0.8
	cs.shape = cyl
	cs.position = Vector3(0, 0.4, 0)
	curb.add_child(cs)
	_yard_well.add_child(curb)
	KuyuAgzi.makara(_yard_well)      # ip, makaranın oluğundan (x 0,1) ağza iner; öteki ucu dikmeye bağlı
	_kuyu_ipi_kur(1.02 if phase == "end" else 0.08)      # dönüşte makarada kopuk, kısa bir uç kalmıştır ("ipin çürük")
	Props.interactable(yard, "well", Vector3(1.8, 1.6, 1.8), WELL + Vector3(0, 0.8, 0))
	eudokia = Person.new({"coat": Color("4a4a5a"), "pants": Color("3a3028"), "robe": Color("3a3a48"), "skirt": true,
		"hat": "scarf", "scarf": Color("2a2a30"), "hair": Color("b0aca4"), "skin": Color("e0b896")})
	eudokia.set_meta("spk", "SPK_EUDOKIA")
	eudokia.set_meta("gderi_model", "biz_kadin")      # başörtülü: avlu ikinci kez kurulunca başka kadına dönüşüyordu
	eudokia.position = EUDOKIA_AT
	add_child(eudokia)
	neighbors.append(eudokia)
	if _kid_on:
		kid = Person.new({"coat": Color("c8603a"), "pants": Color("3a3a5a"), "hair": Color("5a3a1e"), "skin": Color("f0c8a0"), "child": true})
		kid.scale = Vector3.ONE * 0.8      # gerçek çocuk modeli zaten küçük: 0,6 ile 90 cm'lik kişi çıkıyordu
		kid.set_meta("spk", "SPK_KID")        # Venedikli Marco (Bölüm 24)
		kid.position = EUDOKIA_AT + Vector3(0.9, 0, 0.4)
		add_child(kid)
		neighbors.append(kid)


# ================================================================ akış

func _run() -> void:
	await get_tree().process_frame
	Audio.music("byzantium_evening")
	Audio.ambience("amb_city_day")
	Audio.step_surface = "stone"
	Audio.voice_space("outdoor")
	_build_city()
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH44B_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH44B_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	await get_tree().process_frame
	# Avlu kapısının dışında başlar ve hemen yürür: Nihat'ın sözü yolda, Eudokia yanına varınca konuşur (eskiden kuyunun
	# başında 45 sn donuk duruyordu)
	phase = "gate"
	player.global_position = YARD + AVLU_BAS
	player.face(WELL + Vector3(0, 1.0, 0))
	eudokia.look_target = player
	if kid:
		kid.look_target = player
	await hud.fade_to(0.0, 1.0)
	player.frozen = false
	_capture_mouse()
	hud.set_objective(tr("UI_OBJ44_EUDOKIA"), eudokia, 1.9)
	hud.say_chain([["SPK_NIHAT", "D44B_N_01"], ["SPK_TOLGA", "D44B_T_01"]])
	await _yaklas(eudokia, 2.6)
	# Sözler sürerken eli iştedir: önce kuyuya eğilip dibine bakar (taş düşer, su sesi geç gelir), Eudokia anlatırken ipi
	# çekip dener; "Sağlamdır. Herhalde." o çekişin karşılığıdır (elli saniye hedefsiz dinleniyordu)
	_kuyu_is = "bak"
	hud.set_objective(tr("UI_OBJ44_LOOK"), WELL + Vector3(0, 1.0, 0))
	player.odak_yenile()
	if GameState.autotest:
		_on_interact("well")
	while hud.chain_busy() or _kuyu_mesgul:
		await get_tree().process_frame
	_kuyu_is = ""
	hud.set_prompt("")
	hud.set_objective("")      # bakmadıysa hedef de kalkar (iş kapalıyken "eğil" deyip duruyordu)
	eudokia.talking = true
	await hud.say("SPK_EUDOKIA", "D44B_E_01")
	# "İp boş geldi" anlatılırken ipin boş ucu yukarı çekilir; "İp sağlam mı?" sorusundan sonra ip tartılır (ip, neden
	# ineceği daha söylenmeden deneniyordu)
	_kuyu_is = "bos"
	hud.set_objective(tr("UI_OBJ44_BOSIP"), WELL + Vector3(0.1, 1.3, 0))
	player.odak_yenile()
	if GameState.autotest:
		_on_interact("well")
	await hud.say("SPK_EUDOKIA", "D44B_E_02")
	eudokia.talking = false
	while _kuyu_is == "bos" or _kuyu_mesgul:
		await get_tree().process_frame
	await hud.say("SPK_TOLGA", "D44B_T_02")
	_kuyu_is = "ip"
	hud.set_objective(tr("UI_OBJ44_ROPE"), WELL + Vector3(0.1, 1.3, 0))
	player.odak_yenile()
	if kid:
		await hud.say("SPK_KID", "D44B_K_01")
		await hud.say("SPK_TOLGA", "D44B_T_KID")
	if GameState.autotest and _kuyu_is == "ip":
		_on_interact("well")
	while _kuyu_is == "ip" or _kuyu_mesgul:
		await get_tree().process_frame
	hud.set_objective("")
	await hud.say("SPK_EUDOKIA", "D44B_E_03")
	phase = "yard"
	hud.set_objective(tr("UI_OBJ44_WELL"), WELL + Vector3(0, 1.2, 0))
	player.odak_yenile()
	if GameState.autotest:
		_on_interact("well")
	while phase == "yard":
		await get_tree().process_frame
	await _descend()
	await _dark()
	await _to_boat()
	await _row_to_torch()
	await _meet_yakovos()
	await _quake()
	await _medusa()
	await _climb()
	await _yard_end()
	await _end_chapter()


var _kuyu_is := ""             # "bak": eğilip bakılacak · "ip": ip denenecek
var _kuyu_mesgul := false


## Kuyuya eğilir: bakış dibe iner, ağızdan bir taş kopup düşer; suyun sesi geç ve boğuk gelir (altı boş, derin)
func _kuyuya_bak() -> void:
	_kuyu_is = ""
	_kuyu_mesgul = true
	hud.set_prompt("")
	hud.set_objective("")
	player.frozen = true
	var c := player.camera
	var to := WELL + Vector3(0, 0.2, 0) - c.global_position
	var y1 := player.rotation.y + angle_difference(player.rotation.y, atan2(-to.x, -to.z))
	var x0 := c.rotation.x
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "rotation:y", y1, 0.5)
	tw.tween_property(c, "rotation:x", -1.02, 0.7)
	tw.tween_property(c, "position:z", c.position.z - 0.28, 0.7)
	await tw.finished
	Audio.sfx("tas_kucuk", -18.5, 1.10)
	await get_tree().create_timer(1.25, false).timeout
	Audio.sfx("splash", -17.0, 0.7)
	await get_tree().create_timer(0.9, false).timeout
	var tw2 := create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	tw2.tween_property(c, "rotation:x", maxf(x0, -0.2), 0.6)
	tw2.tween_property(c, "position:z", c.position.z + 0.28, 0.6)
	await tw2.finished
	player.frozen = false
	_kuyu_mesgul = false


var _kuyu_ip: MeshInstance3D      # makaradan ağza inen ip (boyu değişir)
var _ip_uc: Node3D                # lifleri açılmış ucu
var _ip_alt := 0.08


## Makaranın ağza inen ipi ayrı parçadır: boş ucu yukarı çekilir, dönüşte kopuk ve kısadır (alt: ucun yüksekliği)
func _kuyu_ipi_kur(alt: float) -> void:
	var mak := _yard_well.get_node_or_null("Makara") as MeshInstance3D
	if mak == null:
		return
	var a := mak.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var kalan := PackedInt32Array()
	for i in range(0, ix.size() - 2, 3):
		var ipte := true
		for j in 3:
			var q := v[ix[i + j]]
			if q.y > 1.74 or absf(q.x - 0.1) > 0.02 or absf(q.z) > 0.02:
				ipte = false
				break
		if not ipte:
			for j in 3:
				kalan.append(ix[i + j])
	a[Mesh.ARRAY_INDEX] = kalan
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, mak.mesh.surface_get_material(0))
	mak.mesh = m
	_kuyu_ip = Stage.rope(mak, Vector3(0.1, 1.735, 0), Vector3(0.1, alt, 0), 0.0, 0.0125, Color("a48a60"), 6)
	_ip_uc = Node3D.new()
	mak.add_child(_ip_uc)
	for k in 6:      # açılmış lifler
		var y := TAU * k / 6.0
		Props.cyl(_ip_uc, 0.0035, 0.07 + 0.012 * (k % 3), Vector3(cos(y) * 0.011, -0.03, sin(y) * 0.011), Color("b79c70"), Vector3(sin(y) * 16.0, 0, -cos(y) * 16.0), 4)
	_ip_boyu(alt)


func _ip_boyu(alt: float) -> void:
	_ip_alt = alt
	if is_instance_valid(_kuyu_ip):
		Stage.rope_to(_kuyu_ip, Stage.sag_points(Vector3(0.1, 1.735, 0), Vector3(0.1, alt, 0), 0.0, 6))
	if is_instance_valid(_ip_uc):
		_ip_uc.position = Vector3(0.1, alt, 0)


## Boş ipi yukarı çeker: ucunda kova yok, lifleri açılmış; bakılır, geri bırakılır
func _bos_ipi_cek() -> void:
	_kuyu_is = ""
	_kuyu_mesgul = true
	hud.set_prompt("")
	hud.set_objective("")
	if GameState.autotest and not GameState.pace:
		_kuyu_mesgul = false
		return
	player.frozen = true
	player.face(WELL + Vector3(0.1, 1.15, 0))
	for i in 3:
		player.reach_grab(WELL + Vector3(0.1, 1.4, 0))
		Audio.sfx("ip_ger", -1.0, lerpf(1.0, 1.0 - 0.08 * i, 0.35))
		await get_tree().create_timer(0.55, false).timeout
		player.release_grab()
		if i == 2:
			var tw := create_tween()
			tw.tween_method(_ip_boyu, 0.08, 1.12, 0.8).set_trans(Tween.TRANS_SINE)
			await tw.finished
		else:
			await get_tree().create_timer(0.25, false).timeout
	player.frozen = false
	await get_tree().create_timer(2.6, false).timeout      # ucu göz hizasında: kova yok
	var tw2 := create_tween()
	tw2.tween_method(_ip_boyu, 1.12, 0.08, 0.7).set_ease(Tween.EASE_IN)
	Audio.sfx("ip_sur", -3.5, 0.93)
	await tw2.finished
	_kuyu_mesgul = false


## İpi kavrayıp iki kez asılır: makara gıcırdar, çatkı oynar
func _ipi_dene() -> void:
	_kuyu_is = ""
	_kuyu_mesgul = true
	hud.set_prompt("")
	hud.set_objective("")
	player.frozen = true
	player.face(WELL + Vector3(0.1, 1.25, 0))
	player.reach_grab(WELL + Vector3(0.1, 1.35, 0))
	var mak := _yard_well.get_node_or_null("Makara") as Node3D
	await get_tree().create_timer(0.35, false).timeout
	for i in 2:
		Audio.sfx("ip_ger", 0.5, lerpf(1.0, 0.85 - 0.12 * i, 0.35))
		player.shake(0.06)
		if mak != null:
			var tw := create_tween().set_trans(Tween.TRANS_SINE)
			tw.tween_property(mak, "position:y", -0.022, 0.16)
			tw.tween_property(mak, "position:y", 0.0, 0.3)
		await get_tree().create_timer(0.7, false).timeout
	player.release_grab()
	player.frozen = false
	_kuyu_mesgul = false


## Oyuncu kişinin yanına yürüyene dek bekler (test: yanına konur)
func _yaklas(kisi: Node3D, r: float) -> void:
	if GameState.autotest:
		player.global_position = kisi.global_position + (YARD + AVLU_BAS - kisi.global_position).normalized() * (r - 0.6)
		await get_tree().physics_frame
	while _flat(player.global_position - kisi.global_position) > r:
		await get_tree().process_frame


func _on_focus(id: String) -> void:
	if id == "well" and phase == "yard":
		hud.set_prompt(tr("UI_PROMPT44_WELL"))
	elif id == "well" and _kuyu_is == "bak":
		hud.set_prompt(tr("UI_PROMPT44_LOOK"))
	elif id == "well" and _kuyu_is in ["ip", "bos"] and not _kuyu_mesgul:
		hud.set_prompt(tr("UI_PROMPT44_ROPE"))
	elif id == "ip" and phase == "untie":
		hud.set_prompt(tr("UI_PROMPT44_UNTIE"))
	elif id == "kova" and phase == "kova":
		hud.set_prompt(tr("UI_PROMPT44_BUCKET"))
	elif id == "boat" and phase == "swim":
		hud.set_prompt(tr("UI_PROMPT44_BOAT"))
	elif id == "rungs" and phase == "exit":
		hud.set_prompt(tr("UI_PROMPT44_CLIMB"))
	else:
		hud.set_prompt("")


func _on_interact(id: String) -> void:
	if id == "well" and phase == "gate" and not _kuyu_mesgul:
		if _kuyu_is == "bak":
			_kuyuya_bak()
		elif _kuyu_is == "bos":
			_bos_ipi_cek()
		elif _kuyu_is == "ip":
			_ipi_dene()
	elif id == "well" and phase == "yard":
		phase = "descend"
		hud.set_prompt("")
		hud.set_objective("")
	elif id == "boat" and phase == "swim":
		phase = "board"
	elif id == "ip" and phase == "untie":
		phase = "untied"
	elif id == "kova" and phase == "kova":
		_kova_alindi = true
	elif id == "rungs" and phase == "exit":
		phase = "climb"


## İniş: Tolga kuyunun bileziğine çıkar, ipe tutunur. Kamera bacanın içinde: önce yukarı bakar (gün ışığı dairesi ve
## ip, indikçe küçülür), sonra aşağı döner (örme taş, ıslaklık, dipte genişleyen ağız ve altında açılan karanlık); ağız
## tonoza açılınca ip kopar, düşüş, karanlık su.
func _descend() -> void:
	player.frozen = true
	player.face(WELL + Vector3(0, 0.4, 0))
	var elle := not GameState.autotest      # ipten kendisi iner; sözler inerken sürer (on üç saniye donuk izleniyordu)
	if elle:
		hud.say_chain([["SPK_TOLGA", "D44B_T_ROPE"]])
	else:
		await hud.say("SPK_TOLGA", "D44B_T_ROPE")
	player.reach_grab(WELL + Vector3(0.1, 1.4, 0))
	await hud.fade_to(1.0, 0.6)
	player.release_grab()
	_free_city()
	_build_cistern()
	Audio.ambience("amb_tunnel")
	Audio.music("")
	Audio.voice_space("hall")
	var fw: Vector3 = cis.get("fall_well")
	var crown := CisternLevel.IMPOST_Y + CisternLevel.VAULT_H
	player.gravity_on = false
	player.global_position = Vector3(fw.x - 0.14, crown + 3.7 - player.eye_height, fw.z + 0.05)
	player.rotation.y = 0.0
	player.camera.rotation.x = deg_to_rad(68.0)
	_set_ambient(0.0)
	cis.call("well_mouth_light", true)
	var fw_well := Vector2i(CisternLevel.WELLS[0][0], CisternLevel.WELLS[0][1])
	cis.call("beam_visible", fw_well, false)
	# İp gözünün önünden iner, iki el onu tutar; kopunca alt parçası onunla düşer (el de ip de görünmüyor, kopuk uç
	# baştan duruyor, Tolga onun altında boşlukta iniyordu)
	var kopma := Vector3(fw.x - 0.04, crown + 0.5, fw.z - 0.3)
	var inis_ip := Stage.rope(cis, kopma, Vector3(kopma.x, CisternLevel.WATER_Y + 0.4, kopma.z), 0.0, 0.017, Color("8a7450"), 10)
	_ip_elde = true
	var ip_el := IpElleri.kur(player, kopma, Vector3(kopma.x, CisternLevel.WATER_Y + 0.4, kopma.z))
	await hud.fade_to(0.0, 0.5)
	Audio.sfx("ip_ger", -1.0, 0.93)
	if elle:
		await _ipten_in(crown + 3.7 - player.eye_height, crown - 1.1 - player.eye_height)
	elif GameState.pace:
		# Yukarı bakarak iner: ağzın ışığı küçülür
		var tw := create_tween()
		tw.tween_property(player, "global_position:y", crown + 1.3 - player.eye_height, 3.4).set_trans(Tween.TRANS_SINE)
		# Aşağı dönüş dik değil (-34°): ağzın altında sütun sıraları ve su çizgisi birlikte görünür; dik bakışta gövdeler
		# zeminsiz, boşlukta yatık çubuklar gibi okunuyordu (denetim 2, D4)
		tw.parallel().tween_property(player.camera, "rotation:x", deg_to_rad(-34.0), 2.2).set_delay(2.0).set_trans(Tween.TRANS_SINE)
		for k in 4:
			get_tree().create_timer(0.9 * k + 0.4, false).timeout.connect(Audio.sfx.bind("wood_creak", -14.0, 0.7 + 0.05 * k))
		await tw.finished
		# Aşağı bakarken ağız genişler, tonozun karanlığı açılır (replik bu sırada)
		var tw2 := create_tween()
		tw2.tween_property(player, "global_position:y", crown - 1.1 - player.eye_height, 5.0).set_trans(Tween.TRANS_SINE)
		# Ağzın altında karanlık açılırken kuyunun ışığı suya ve sütun diplerine biraz yayılır: sütunlar suyun üstünde
		# durur, boşlukta asılı gibi değil (denetim 2, D4). Suya düşünce gözler yeniden karanlıkta (hayranlık anı korunur).
		create_tween().tween_method(_set_ambient, 0.0, 0.38, 3.0).set_delay(1.0)
		# Ağız tonoza açılınca bakış ufka döner (-12°): sütunlar dik bakışta zeminsiz, yatık çubuklar gibiydi
		create_tween().tween_property(player.camera, "rotation:x", deg_to_rad(-12.0), 2.4).set_delay(1.6).set_trans(Tween.TRANS_SINE)
		await hud.say("SPK_TOLGA", "D44B_T_DOWN")
		if tw2.is_running():
			await tw2.finished
	else:
		await hud.say("SPK_TOLGA", "D44B_T_DOWN")
	Audio.sfx("ip_kop", 2.5, 0.82)          # ipin lifleri kopar
	_ip_elde = false
	if is_instance_valid(ip_el):
		ip_el.call("birak")
	var itw := inis_ip.create_tween()
	itw.tween_property(inis_ip, "position:y", inis_ip.position.y - 7.0, 0.05 if GameState.autotest else 0.85).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	itw.tween_callback(inis_ip.queue_free)
	player.shake(0.25)
	player.dusus_hissi(0.75, true)      # ortak düşüş hissi: kollar savrulur, rüzgâr, Bölüm 2'deki çığlık
	var fall := create_tween()
	fall.tween_property(player, "global_position:y", CisternLevel.WATER_Y - 1.25, 0.05 if GameState.autotest else 0.75).set_ease(Tween.EASE_IN)
	# Düşüşün itişiyle 1,4 m güneyde yüzeye çıkar: tonoz gözünün tam ortasında ön köşe sütunları ekranın iki kenarında
	# dev, bulanık levhalar gibi kalıyordu (denetim 3, k05/k07); şimdi 4,6 m ötede, gövde ve su çizgisi okunur
	fall.parallel().tween_property(player, "global_position:z", fw.z + 1.4, 0.05 if GameState.autotest else 0.75)
	await fall.finished
	Audio.sfx("dalis", 3.5, 0.93)
	_set_ambient(0.0)
	cis.call("beam_visible", fw_well, true)
	cis.call("ring", fw + Vector3(1.2, 0, 1.8), 1.6, 1.8)          # halkalar düşülen yerin (1,4 m güneyde) çevresinde
	cis.call("ring", fw + Vector3(-0.8, 0, 2.7), 1.2, 1.5)
	_soft_wet(2.6)
	player.camera.rotation.x = deg_to_rad(4.0)
	player.set("su_y", CisternLevel.WATER_Y)      # yüzme (player/yuzme.gd) kolları su yüzünde atsın
	player.floating = true
	if player.yuzme:
		player.yuzme.set("kuru_el", "phone")      # fener telefonun ışığı: yüzerken sağ el onu suyun üstünde tutar
	player.fall_guard = false


var _ip_elde := false
var _inis_u := 0.0

## Kuyuya iniş oyuncunun elinde: S basılıyken iner, bırakınca ip gıcırdayarak azar azar kayar. Bakış inişle döner: önce
## küçülen ağza, ortada aşağı (sütun sıraları ve su çizgisi), sonda ufka. Söz bitmeden ip kopmaz.
func _ipten_in(y0: float, y1: float) -> void:
	hud.set_objective(GameState.tr_pad("UI_OBJ44B_INIS"))
	var x0 := player.camera.rotation.x
	var hiz := 0.0
	var gicir := 0.4
	var genis := false
	_inis_u = 0.0
	var dipte := false
	while _inis_u < 1.0 or hud.chain_busy():
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		var basili := Input.is_action_pressed("move_back") or Input.is_action_pressed("move_forward")
		hiz = move_toward(hiz, 0.75 if basili else 0.16, dt * 1.6)
		var once := _inis_u
		_inis_u = minf(1.0, _inis_u + hiz * dt / (y0 - y1))
		if _inis_u >= 1.0 and not dipte:      # ipin ucu: "bu ip neden çıtırdıyor?" bitince kopar
			dipte = true
			hud.set_objective("")
		player.global_position.y = lerpf(y0, y1, _inis_u)
		var bak := lerpf(x0, deg_to_rad(-34.0), smoothstep(0.12, 0.55, _inis_u)) if _inis_u < 0.6 \
				else lerpf(deg_to_rad(-34.0), deg_to_rad(-12.0), smoothstep(0.6, 0.98, _inis_u))
		player.camera.rotation.x = lerpf(player.camera.rotation.x, bak, clampf(dt * 6.0, 0.0, 1.0))
		gicir -= dt * (1.0 if _inis_u > once and basili else 0.45)
		if gicir <= 0.0:
			gicir = 0.9
			Audio.sfx("ip_ger", -6.0, randf_range(0.88, 0.96))
		if _inis_u > 0.45 and not genis:      # ağız genişler, tonozun karanlığı açılır
			genis = true
			create_tween().tween_method(_set_ambient, 0.0, 0.38, 3.0)
			hud.say_chain([["SPK_TOLGA", "D44B_T_DOWN"]])
	hud.set_objective("")


## Suya düşüşün ıslaklığı: ekranın kenarlarında küçük, yumuşak (çerçevesiz) damlalar ve hafif mavi buğu. Ortak
## Hud.wet'in çerçeveli damlaları bu karanlık sahnede "balon" gibi okunuyordu (denetim K2).
func _soft_wet(secs: float) -> void:
	if GameState.autotest and not GameState.pace:
		return
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(layer)
	var fog := ColorRect.new()
	fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog.color = Color(0.6, 0.75, 0.85, 0.08)
	layer.add_child(fog)
	var g := Gradient.new()
	g.set_color(0, Color(0.85, 0.92, 1.0, 0.5))
	g.set_color(1, Color(0.85, 0.92, 1.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 32
	tex.height = 32
	var vp := get_viewport().get_visible_rect().size
	for i in 12:
		var d := TextureRect.new()
		d.texture = tex
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		var r := randf_range(5.0, 11.0)
		d.size = Vector2(r, r * 1.2)
		var edge := randf_range(0.02, 0.2) if i % 2 == 0 else randf_range(0.8, 0.98)
		d.position = Vector2(vp.x * edge, randf_range(0.0, vp.y * 0.5))
		layer.add_child(d)
		var tw := d.create_tween()
		tw.tween_interval(randf_range(0.0, secs * 0.3))
		tw.tween_property(d, "position:y", d.position.y + randf_range(80.0, 240.0), secs * randf_range(0.5, 0.9)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var fade := layer.create_tween()
	fade.tween_interval(secs * 0.6)
	fade.tween_property(layer, "modulate:a", 0.0, secs * 0.4)
	fade.tween_callback(layer.queue_free)


func _build_cistern() -> void:
	cis = CisternLevel.new()
	add_child(cis)
	# Fener (telefon): kameraya bağlı, gölgeli; dolgu ışığı (suyun ve sütunların geri yansıttığı) zayıf, gölgesiz
	_spot = SpotLight3D.new()
	_spot.light_color = Color("f4f0ff")
	_spot.spot_angle_attenuation = 1.6
	_spot.spot_attenuation = 0.8
	# Gölgesiz: ışık kameranın 22 cm altından çıktığı için başlık yapraklarının gölgesi gövdelerde "alev gibi" siyah
	# lekeler olarak uzuyordu (denetim: sütun gövdelerindeki leke deseni); fenerin gölgesi zaten bakışın arkasına düşer
	_spot.shadow_enabled = false
	_spot.position = Vector3(0.18, -0.22, -0.1)
	_spot.visible = false
	player.camera.add_child(_spot)
	_fill = OmniLight3D.new()
	_fill.light_color = Color("b8c8d8")
	_fill.omni_range = 16.0
	_fill.position = Vector3(0, 2.6, -4.0)
	_fill.visible = false
	player.camera.add_child(_fill)
	_lighter_l = OmniLight3D.new()
	_lighter_l.light_color = Color("ffb060")
	_lighter_l.light_energy = 1.6
	_lighter_l.omni_range = 7.0
	_lighter_l.position = Vector3(0.2, -0.2, -0.45)
	_lighter_l.visible = false
	player.camera.add_child(_lighter_l)
	_build_boats()
	_kart_isigi(true)


## Konuşma kartındaki yüz karanlıkta da seçilsin: yalnız kart kamerasının ortam ışığı (meşale arkasında kalınca
## Yakovos'un kartı simsiyah kare oluyordu). Sahnenin karanlığı değişmez.
func _kart_isigi(ac: bool) -> void:
	var lp: SubViewport = hud.get("_live")
	if lp == null:
		return
	var c := lp.get("_cam") as Camera3D
	if c == null:
		return
	var e: Environment = null
	if cis:
		for n in cis.get_children():
			if n is WorldEnvironment:
				e = (n as WorldEnvironment).environment
	if not ac or e == null:
		c.environment = null
		return
	var k := e.duplicate() as Environment
	k.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	k.ambient_light_color = Color("e8cfae")
	k.ambient_light_energy = 1.3
	c.environment = k


## Ortam ışığı: 0 karanlık (gözler alışmadı), 1 alışmış (uzak sıralar sönük sise gömülür, su uzakta parlar),
## 1'in üstü: tonoz yarığından gün ışığı
func _set_ambient(k: float) -> void:
	if cis:
		cis.call("set_light", lerpf(AMBIENT_DARK, AMBIENT_LIT, k), k)


## Karanlık: yalnız huzme. Fener açılınca hayranlık anı.
func _dark() -> void:
	phase = "karanlik"      # söz sürerken de bakabilir; ışık söz bitince
	player.frozen = false
	player.speed_mult = 0.0
	_capture_mouse()
	await hud.think("SPK_TOLGA", "D44B_T_DARK", true)
	phase = "dark"
	hud.set_objective(tr("UI_OBJ44_LIGHT_" + light_kind.to_upper()))
	var t := 0.0
	while not light_on:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()
		if GameState.autotest and t > 0.6:
			_toggle_light()
	hud.set_objective("")
	# Gözler alışır: ortam ışığı yavaşça açılır, fener tam güce çıkar
	var tw := create_tween()
	tw.tween_method(_set_ambient, 0.0, 1.0, 2.5)
	Audio.music("tender")
	_awe_t = 0.0
	phase = "awe"
	await get_tree().create_timer(1.6, false).timeout
	await hud.think("SPK_TOLGA", "D44B_T_AWE_" + light_kind.to_upper(), true)
	await hud.say("SPK_TOLGA", "D44B_T_AWE_2")
	awe_seen = true
	# Gerisi yüzerken ve kayığa çıkarken (eskiden 26 sn yerinden kıpırdayamıyordu)
	hud.say_chain([["SPK_NIHAT", "D44B_N_AWE"], ["SPK_TOLGA", "D44B_T_AWE_3"]])


## Sütunun dibinde bağlı kayık: yüzerek varılır
func _to_boat() -> void:
	phase = "swim"
	cis.call("well_mouth_light", false)          # yalnız iniş ve karanlık anı için (ışık bütçesi)
	player.speed_mult = 0.42
	hud.set_objective(tr("UI_OBJ44_BOAT"), boat.global_position + Vector3(0, 0.6, 0))
	if GameState.autotest:
		player.global_position = boat.global_position + Vector3(1.2, CisternLevel.WATER_Y - 1.25 - boat.global_position.y, 0)
		_on_interact("boat")
	var t := 0.0
	while phase == "swim":
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()
		# Uzun süre yaklaşamayan: kayık yüzerek gelmez ama ip yanına uzanır (yaklaşınca biner)
		if player.global_position.distance_to(boat.global_position) < 2.0 and t > 1.0:
			phase = "board"
	hud.set_objective("")
	hud.set_prompt("")
	player.floating = false
	player.speed_mult = 1.0
	# Kararma yok: kamera 0,3 sn'de kayıktaki oturağa süzülür, bakış kayığın burnuna döner (denetim 2, D5)
	var was := player.frozen
	player.frozen = true
	var yaw0 := player.rotation.y
	var bd := 0.3 if (not GameState.autotest or GameState.pace) else 0.05
	var btw := create_tween().set_parallel()
	btw.tween_property(player, "global_position", boat.to_global(SEAT), bd).set_trans(Tween.TRANS_SINE)
	btw.tween_property(player, "rotation:y", yaw0 + wrapf(_boat_yaw - yaw0, -PI, PI), bd).set_trans(Tween.TRANS_SINE)
	btw.tween_property(player, "eye_height", 1.12, bd)
	btw.tween_property(player.camera, "rotation:x", deg_to_rad(-6.0), bd)
	await btw.finished
	player.pinned = true
	if light_on and light_kind == "phone":
		_fener_eli(false)
		_tel_koy()
	player.eye_height = 1.12
	_seat_player()
	player.rotation.y = _boat_yaw
	_player_yaw_last = player.rotation.y
	player.frozen = was
	await _ipi_coz()


## Kayık sütuna bağlı: oturunca pruvadaki ip çözülür (E); el ipe uzanır, ip suya düşer, kayık serbest kalır
func _ipi_coz() -> void:
	(boat.get_node("Interact_boat") as CollisionObject3D).collision_layer = 0      # içinde oturulan kayık odağı kapmasın
	phase = "untie"
	_sonra_soyle([["SPK_TOLGA", "D44B_T_BOAT"]])      # kayık daha bağlıyken: ilk yolun olaylarına yer kalır
	var bag := Props.interactable(boat, "ip", Vector3(1.0, 1.0, 0.9), IP_YERI)
	hud.set_objective(tr("UI_OBJ44_UNTIE"), boat.to_global(IP_YERI))
	if GameState.autotest:
		_on_interact("ip")
	while phase == "untie":
		await get_tree().process_frame
	hud.set_prompt("")
	hud.set_objective("")
	bag.queue_free()
	player.reach_grab(boat.to_global(IP_YERI))
	Audio.sfx("ip_sur", 0.5, 0.93)
	if not GameState.autotest or GameState.pace:
		await get_tree().create_timer(0.7, false).timeout
	player.release_grab()
	_bag_yanasma = true
	var tw := create_tween()
	tw.tween_property(self, "_bag_uc", Vector3(_bag_uc.x - 0.5, CisternLevel.WATER_Y - 0.15, _bag_uc.z - 1.0), 0.7).set_ease(Tween.EASE_IN)
	Audio.sfx("splash", -20.0, 1.6)


## Hiçbir söz sürmüyor ve sırada beklemiyor
func _soz_bos() -> bool:
	return not hud.chain_busy() and not hud.line_open and not hud.is_talking()


## Sıradaki sözler öncekiler bitince, arka planda (iki zincir birbirinin arasına girmesin)
func _sonra_soyle(satirlar: Array) -> void:
	while hud.chain_busy() or hud.line_open:
		await get_tree().process_frame
	await hud.say_chain(satirlar)


## İlk kürek evresi: Yakovos'un meşalesi ~45 m ötede. Yolda üç küçük olay (yolun kesirlerine bağlı; kürek çeken her
## oyuncu görür): balık sürüsü kayığın altından geçer, uzaktan ilk top ve tonozdan toz, karanlıkta bir şıpırtı (Nihat).
func _row_to_torch() -> void:
	phase = "row"
	yboat.visible = true
	_torch_light.visible = true
	meter.enabled = true
	hud.set_objective(GameState.tr_pad("UI_OBJ44_ROW"), yboat.global_position + Vector3(0, 1.6, 0))
	_yk_avla()
	await get_tree().process_frame
	var target := yboat.global_position + Vector3(2.9, 0, 0)
	_route = _plan(boat.global_position, target)
	var d0 := _flat(boat.global_position - target)
	# Yakovos'un kayığının yanına (kürek boyu): konuşma yakın mesafede
	while _flat(boat.global_position - yboat.global_position) > 3.4:
		await get_tree().process_frame
		var prog := 1.0 - _flat(boat.global_position - target) / maxf(d0, 1.0)
		# Olaylar tek tek, söz boşken; ama yolun sekizde biri kadar beklenir: iyi kürek çeken Yakovos'a varınca topla
		# şıpırtı hiç olmuyordu. Sözleri tek sırada gider (_olay_sozu)
		var sira := _row1_done.find(false)
		if sira >= 0 and prog >= float(ROW1_EVENTS[sira]) and _t > _olay_bekle and (_soz_bos() or prog >= float(ROW1_EVENTS[sira]) + 0.12):
			_row1_done[sira] = true
			_olay_bekle = _t + [4.0, 1.6, 0.4][sira]      # görüntüsü sözünden önce başlar
			match sira:
				0: _ev_fish()
				1: _ev_far_shot()
				_: _ev_splash()
	meter.enabled = false
	hud.set_objective("")


var _olay_bekle := 0.0


## Yol olayının sözü: süren söz bitince söylenir; olayın üstünden çok geçtiyse söylenmez ("Bu gümbürtü ne?" bayat kalır)
func _olay_sozu(spk: String, key: String) -> void:
	var t0 := _t
	while not _soz_bos():
		await get_tree().process_frame
		if not is_inside_tree() or _t - t0 > 8.0:
			return
	hud.say_chain([[spk, key]])


var _carpma_t := -9.0


func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()


func _fwd() -> Vector3:
	return -Vector3(sin(_boat_yaw), 0, cos(_boat_yaw))


## Olay 1: bir sazan sürüsü pruvanın 3,5–4 m önünden soldan sağa geçer (sırtları suyu yarar, beşi sıçrar: fenerin
## konisinde gümüş gövdeler, halkalar, şıpırtı), sonra kayığa kıvrılıp altına dalar; Tolga'nın repliği geçtikten sonra.
## Balıklar yandan okunur gövdeli (yassı sazan: boyu 45 cm, eni 7 cm); eski düz üçgenler yatay bakışta ince çizgiydi
## (denetim 2, D9).
func _ev_fish() -> void:
	events.append("fish")
	var n := 14
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cis.call("carp_mesh")
	mm.instance_count = n
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = cis.call("carp_mat")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var f := _fwd()
	var side := Vector3(-f.z, 0, f.x)
	# Yol KAYIĞA GÖRE (her karede kayığın o anki yerinden): kayık 2–3 m/sn giderken dünyaya sabit yol sürüyü hemen
	# geride bırakıyordu. Soldan pruvanın 4 m önüne, ortada 3,6 m, sağda kayığa kıvrılıp altına.
	var pts := [f * 4.2 - side * 3.6, f * 3.8 - side * 0.6, f * 3.4 + side * 1.8, f * 0.6 + side * 0.6]
	var offs: Array[Vector3] = []
	for k in n:
		offs.append(Vector3(randf_range(-0.7, 0.7), 0.0, randf_range(-0.5, 0.5)))
	var leap_at := [0.18, 0.27, 0.36, 0.44, 0.52]          # yol kesri: sıçrayan beş balık
	var leap_k := [2, 7, 4, 11, 9]
	var dur := 4.2
	var t := 0.0
	var rang := 0.0
	var barked := false
	Audio.sfx("splash", -16.0, 1.9)
	while t < dur and is_instance_valid(mi):
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var k0 := t / dur
		var seg := minf(k0 * 3.0, 2.999)
		var si := int(seg)
		var c: Vector3 = boat.global_position + (pts[si] as Vector3).lerp(pts[si + 1], seg - si)
		var dir: Vector3 = ((pts[si + 1] as Vector3) - (pts[si] as Vector3)).normalized()
		var bs := Basis.looking_at(dir, Vector3.UP).rotated(Vector3.UP, PI)
		var dive := smoothstep(0.62, 1.0, k0)
		for k in n:
			var wob := side * sin(t * 6.0 + k) * 0.06
			var y := lerpf(-0.07, -0.55, dive) + sin(t * 4.0 + k * 1.7) * 0.03
			var b := bs.rotated(dir, sin(t * 11.0 + k) * 0.12)
			for q in leap_k.size():
				if leap_k[q] == k:
					var lk := (k0 - float(leap_at[q])) / 0.14
					if lk > 0.0 and lk < 1.0:
						y = 0.62 * 4.0 * lk * (1.0 - lk) - 0.05
						b = bs.rotated(bs.x, (0.5 - lk) * 1.6)
						if lk < dt / (0.14 * dur) * 1.5 or absf(lk - 1.0) < dt / (0.14 * dur) * 1.5:
							cis.call("ring", c + offs[k], 0.7, 1.1)
							Audio.sfx("splash", -14.0, 1.6 + randf() * 0.4)
			mm.set_instance_transform(k, Transform3D(b, Vector3(c.x, CisternLevel.WATER_Y + y, c.z) + offs[k] + wob))
		rang += dt
		if rang > 0.16 and dive < 0.5:
			rang = 0.0
			cis.call("ring", c + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.6, 0.6)), 0.45, 0.9)
		if not barked and k0 > 0.74:
			barked = true
			_roll = 0.05
			_olay_sozu("SPK_TOLGA", "D44B_T_FISH")
	if not barked:
		_olay_sozu("SPK_TOLGA", "D44B_T_FISH")
	mi.queue_free()


## Olay 2: uzaktan ilk top; tonoz inler, öndeki gözlerden toz süzülür, damlalar
func _ev_far_shot() -> void:
	events.append("far_shot")
	Audio.sfx("top_uzak", -17.5, 0.82)
	await get_tree().create_timer(0.6, false).timeout
	Audio.sfx("rumble", -12.0, 0.7)
	player.shake(0.07)
	var f := _fwd()
	for k in 3:
		var at := boat.global_position + f * (5.0 + 3.5 * k) + Vector3(-f.z, 0, f.x) * randf_range(-2.0, 2.0)
		_dust(at, 2.2, 30)
		cis.call("ring", at, 0.5, 1.4)
	await get_tree().create_timer(0.5, false).timeout
	_olay_sozu("SPK_TOLGA", "D44B_T_FAR")


## Olay 3: karanlıkta, solda bir şey suya girer (Yakovos'un zıpkını; henüz bilinmiyor); Nihat
func _ev_splash() -> void:
	events.append("splash")
	var f := _fwd()
	var at := boat.global_position + f * 6.0 - Vector3(-f.z, 0, f.x) * 4.2
	_sazan_sicra(at, f)      # "Balık deyip geçin": solda, ışığın kıyısında bir sazan sıçrar (şıpırtının görünen nedeni yoktu)
	Audio.sfx("splash", -7.0, 1.2)
	cis.call("ring", at, 1.4, 1.6)
	cis.call("ring", at + Vector3(0.2, 0, 0.1), 0.7, 1.2)
	_roll = 0.03
	_olay_sozu("SPK_NIHAT", "D44B_N_SPLASH")


func _sazan_sicra(at: Vector3, yon: Vector3) -> void:
	var b := MeshInstance3D.new()
	b.mesh = cis.call("carp_mesh")
	b.material_override = cis.call("carp_mat")
	add_child(b)
	var tw := b.create_tween()
	tw.tween_method(func(k: float) -> void:
		b.global_position = Vector3(at.x, CisternLevel.WATER_Y - 0.12 + 0.62 * 4.0 * k * (1.0 - k), at.z) + yon * (k - 1.0) * 1.1
		b.global_basis = Basis.looking_at((yon + Vector3(0, (0.5 - k) * 2.2, 0)).normalized(), Vector3.UP).rotated(Vector3.UP, PI).scaled(Vector3.ONE * 1.15), 0.0, 1.0, 0.7)
	tw.tween_callback(func() -> void:
		if cis != null:
			cis.call("ring", at, 1.0, 1.2)
		b.queue_free())


## Yakovos zıpkınla balık tutar: suya eğilir, zıpkını daldırır, doğrulur; oyuncu yaklaşınca ona döner
func _yk_avla() -> void:
	if GameState.autotest and not GameState.pace:
		return
	while phase == "row" and cis != null:
		await get_tree().create_timer(2.4, false).timeout
		if phase != "row" or _flat(boat.global_position - yboat.global_position) < 9.0:
			break
		yakovos.look_target = null
		yakovos.set_activity("crouch")
		await get_tree().create_timer(1.3, false).timeout
		if cis == null:
			return
		Audio.sfx_at("splash", yboat, -8.0, 1.3)
		cis.call("ring", yboat.to_global(Vector3(0.95, 0, -0.1)), 0.9, 1.2)
		await get_tree().create_timer(1.6, false).timeout
		yakovos.set_activity("")
	if phase == "row":
		yakovos.set_activity("")
		yakovos.look_target = player


func _meet_yakovos() -> void:
	phase = "yakovos"
	yakovos.set_activity("")
	yakovos.look_target = player
	var bk := 0.0
	while not _soz_bos() and bk < 8.0:      # yoldaki söz yarım kalmasın
		await get_tree().process_frame
		if not get_tree().paused:
			bk += get_process_delta_time()
	await _turn_to(yakovos.global_position + Vector3(0, 1.3, 0), 1.2)
	await hud.say("SPK_YAKOVOS", "D44B_Y_01")
	await hud.say("SPK_TOLGA", "D44B_T_Y_01")
	# Gerisi yolda (eskiden 52 sn yan yana donuk durulurdu): Yakovos küreğe oturur, kovasına bakmaya gider, oyuncu
	# meşalesinin peşinden kürek çeker; "kova iner, ben kovayı çekerim" derken gerçekten çeker
	_yk_otur(false)
	await get_tree().create_timer(0.5, false).timeout
	var ip: Dictionary = (cis.get("ipler") as Array)[KOVA_IP]
	var kv: Vector3 = (ip["bucket"] as Node3D).global_position
	var yanas := Vector3(kv.x - 0.86, 0, kv.z + 0.35)
	phase = "follow"
	# Yolda yalnız iki söz; "ben kovayı çekerim" kovanın altında, oyuncu bakarken söylenir (çekiş sözden on iki sn sonraydı)
	_yk_yol = [CisternLevel.bay(9, 8), CisternLevel.bay(9, 10), yanas]
	if GameState.autotest and not GameState.pace:
		_yk_yol = [CisternLevel.bay(9, 8), yanas]
	meter.enabled = true
	hud.set_objective(tr("UI_OBJ44_FOLLOW"), yboat, 2.2)
	_route = _plan(boat.global_position, Vector3(kv.x, 0, kv.z - 3.4))
	hud.say_chain([["SPK_YAKOVOS", "D44B_Y_02"], ["SPK_TOLGA", "D44B_T_Y_02"]])
	while not _yk_yol.is_empty():
		await get_tree().process_frame
	var bekle := 0.0
	while hud.chain_busy() or (_flat(boat.global_position - yboat.global_position) > 7.0 and bekle < 18.0):
		await get_tree().process_frame
		if not get_tree().paused:
			bekle += get_process_delta_time()
	hud.say_chain([["SPK_YAKOVOS", "D44B_Y_03"], ["SPK_TOLGA", "D44B_T_Y_03"]])
	await _kova_cek(ip)
	while _flat(boat.global_position - yboat.global_position) > 4.3:
		await get_tree().process_frame
	meter.enabled = false
	hud.set_objective("")
	await _yanas()
	while not _soz_bos():
		await get_tree().process_frame
	# Eudokia'nın kovası: Yakovos uzatır, oyuncu alır (E); sonra Tolga'nın kayığında durur
	hud.say_chain([["SPK_YAKOVOS", "D44B_Y_04_KID" if _kid_on else "D44B_Y_04"]])
	_yk_don(player.global_position)      # yüzü Tolga'ya (kovayı yana bakarak veriyordu)
	yakovos.look_target = player
	await get_tree().create_timer(2.5, false).timeout
	await ElEsya.al(yakovos, _kova)      # kayığın içinden uzanıp alır (elinde beliriyordu)
	phase = "kova"
	var kb := Props.is_kutusu(yboat, "kova", Vector3(1.5, 1.6, 1.5), yakovos.position + Vector3(0, 0.9, 0))
	hud.set_objective(tr("UI_OBJ44_BUCKET"), kb, 0.5)
	if GameState.autotest:
		_on_interact("kova")
	while not _kova_alindi:
		await get_tree().process_frame
	hud.set_prompt("")
	hud.set_objective("")
	kb.queue_free()
	await _kova_al()
	_yanasik = false
	# Köşeye doğru yine o önde: sözler kürek çekerken; sarsıntı yolda yakalar
	hud.say_chain([["SPK_TOLGA", "D44B_T_Y_04"], ["SPK_YAKOVOS", "D44B_Y_05"]])
	phase = "follow"
	_kurek_yatir(_oars, false)
	_yk_otur(false)
	_yk_yol = [CisternLevel.bay(8, 11), CisternLevel.bay(8, 8), CisternLevel.bay(6, 8)]
	_route = [CisternLevel.bay(8, 11), CisternLevel.bay(8, 8)]
	meter.enabled = true
	hud.set_objective(tr("UI_OBJ44_FOLLOW_2"), yboat, 2.2)
	var p0 := boat.global_position
	var u := 0.0
	while is_inside_tree():
		await get_tree().process_frame
		if get_tree().paused:
			continue
		u += get_process_delta_time()
		if not hud.chain_busy() and (_flat(boat.global_position - p0) > 5.0 or u > 16.0):
			break
	_yk_yol.clear()
	meter.enabled = false
	hud.set_objective("")


# ---------------------------------------------------------------- Yakovos'un kayığı, kürekleri ve kovası

## Yakovos küreğe oturur. ileri false: yüzü kıça (önden giderken peşindeki oyuncuya bakar, kürekçi gibi çeker);
## true: yüzü pruvaya (arkadan gelirken oyuncuyu görür, kürekleri iterek çeker). Zıpkını kayığa yatırır.
func _yk_otur(ileri: bool) -> void:
	_yk_kurek_birak()
	yakovos.release_item()
	yakovos.unequip("Spear")
	yakovos.unequip("Lamp")
	if yboat.get_node_or_null("YatanZipkin") == null:
		var z := Node3D.new()
		z.name = "YatanZipkin"
		yboat.add_child(z)
		Blades.mizrak(z, -1.3, 2.6, 0.022)
		z.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-86.0)) * Basis(Vector3.UP, 0.0), Vector3(-0.4, 0.5, 0.1))
	var ky := -0.14 if ileri else 0.84
	for sx: float in [-1.0, 1.0]:
		_yk_kurekler.append(OarGrip.make_oar(yboat, Vector3(sx * 0.6, 0.64, ky), sx, 0.52, 1.5, 0.03, Vector2(0.42, 0.15), 0.12))
	yakovos.look_target = null
	yakovos.position = Vector3(0, 0.145, 0.35)
	yakovos.rotation = Vector3(0, PI if ileri else 0.0, 0)
	if _yk_kandil:
		_yk_kandil.position.z = -0.9 if ileri else 1.42      # kandil baktığı yanda: arkasında kalınca kapkara bir gölgeydi
	yakovos.set_activity("row")
	if yakovos.rig:
		yakovos.rig.row_phase = Rig.ROW_REST
	_yk_grip = OarGrip.attach(yakovos, [[_yk_kurekler[0], "auto"], [_yk_kurekler[1], "auto"]], CisternLevel.WATER_Y)
	_yk_grip.push = ileri


func _yk_kurek_birak() -> void:
	if is_instance_valid(_yk_grip):
		_yk_grip.queue_free()
	_yk_grip = null
	for k: Node3D in _yk_kurekler:
		if is_instance_valid(k):
			k.queue_free()
	_yk_kurekler.clear()


## Ayağa kalkar (Medusa köşesi): kürekler içeride, elinde kandil
func _yk_kalk() -> void:
	_yk_kurek_birak()
	yakovos.release_item()
	yakovos.set_activity("")
	yakovos.position = Vector3(-0.1, 0.35, 0.6)
	yakovos.rotation = Vector3.ZERO
	yakovos.look_target = player
	if _yk_kandil:
		_yk_kandil.visible = false
	_yuz_isigi(Color.WHITE, 0.0)
	yakovos.equip("lamp")


## Yakovos'un kayığını bir noktaya götürür; varınca true. Kürekleri hızına göre çeker
func _yk_git(h: Vector3, hiz: float, delta: float) -> bool:
	var d := h - yboat.global_position
	d.y = 0.0
	_yk_hiz = move_toward(_yk_hiz, minf(hiz, maxf(0.5, d.length() * 1.2)) if hiz > 0.0 else 0.0, delta * 1.4)
	if yakovos.rig:
		if _yk_hiz > 0.25:
			_yk_faz = fmod(_yk_faz + delta * lerpf(0.4, 0.62, clampf(_yk_hiz / 2.4, 0.0, 1.0)), 1.0)
			yakovos.rig.row_phase = _yk_faz
		else:
			yakovos.rig.row_phase = Rig.ROW_REST
	if d.length() < 0.3:
		return true
	if _yk_hiz > 0.01:
		var yaw := atan2(-d.x, -d.z)
		yboat.rotation.y = lerp_angle(yboat.rotation.y, yaw, minf(1.0, delta * 1.6))
		# Burnu dönene dek yavaş: yan yan kaymaz
		var dogru := maxf(0.15, cos(angle_difference(yboat.rotation.y, yaw)))
		yboat.global_position += d.normalized() * minf(d.length(), _yk_hiz * dogru * delta)
	return false


var _yk_faz := 0.0
var _yanasik := false      # iki kayık borda bordaya: birbirini itmez


## Önden giderken: oyuncu geride kalınca bekler, burnunun dibine girince açılır
func _yk_onde(delta: float) -> void:
	if _yk_yol.is_empty():
		_yk_git(yboat.global_position, 0.0, delta)
		return
	var ara := _flat(boat.global_position - yboat.global_position)
	var hiz := 2.9 if ara < 5.0 else 2.3 * clampf((11.0 - ara) / 3.0, 0.0, 1.0)
	if _yk_git(_yk_yol[0], hiz, delta):
		_yk_yol.pop_front()


## İki kayık birbirinin içinden geçmez: üçer noktadan ölçülür (dönen: a'nın itilme payı)
func _kayik_itme(a: Vector3, a_on: Vector3, b: Vector3, b_on: Vector3) -> Vector3:
	var it := Vector3.ZERO
	for i: float in [-1.35, 0.0, 1.25]:
		for j: float in [-1.35, 0.0, 1.25]:
			var d := p_flat((a - a_on * i) - (b - b_on * j))
			if d.length() < 1.24 and d.length() > 0.001:
				var v := d.normalized() * (1.24 - d.length())
				if v.length() > it.length():
					it = v
	return it


## Kürekler içeri alınır (kayığın boyunca yatar) ya da yeniden suya uzanır
func _kurek_yatir(liste: Array, yat: bool) -> void:
	if liste == _oars and _my_grip:
		_my_grip.set_process(not yat)
	if not yat:
		return
	for o: Node3D in liste:
		var s: float = o.get_meta("side", 1.0)
		var x := Vector3(-s * 0.16, 0.05, -1.0).normalized() * s
		var y := (Vector3.UP - x * x.y).normalized()
		o.create_tween().tween_property(o, "quaternion", Quaternion(Basis(x, y, x.cross(y))), 0.05 if GameState.autotest else 0.7).set_trans(Tween.TRANS_SINE)


## Yakovos kayığını oyuncununkinin yanına çeker (bordalar bir karış arayla), iki kayığın da kürekleri içeride
func _yanas() -> void:
	var b := boat.global_transform.basis.orthonormalized()
	var en := INF
	var yer := Vector3.ZERO
	for s: float in [-1.0, 1.0]:
		var p := boat.global_position + b.x * s * 1.5
		var it: Vector3 = cis.call("push_out", p, BOAT_R)
		var puan := it.length() * 6.0 + _flat(p - yboat.global_position)
		if puan < en:
			en = puan
			yer = p
	_yanasik = true      # bu sırada kayıklar birbirini itmez (yaklaşan kayık oyuncununkini önüne katıp üstüne çıkıyordu)
	_boat_speed = 0.0
	if is_instance_valid(_yk_grip):
		_yk_grip.queue_free()      # elleri dizinde: kürekler artık içeride
	_yk_grip = null
	if yakovos.rig:
		yakovos.rig.row_phase = Rig.ROW_REST
	_kurek_yatir(_yk_kurekler, true)
	_kurek_yatir(_oars, true)
	var y0 := yboat.global_position
	var a0 := yboat.rotation.y
	var a1 := a0 + wrapf(_boat_yaw - a0, -PI, PI)
	# Önce yana açılır, sonra bordaya sürünür: düz çizgi oyuncunun pruvasının üstünden geçiyordu
	var yan := b.x * signf(b.x.dot(yer - boat.global_position))
	var kay := maxf(0.0, 1.5 - yan.dot(y0 - boat.global_position)) if absf(b.z.dot(y0 - boat.global_position)) > 0.6 else 0.0
	var tw := create_tween()
	tw.tween_method(func(k: float) -> void:
		var q := y0 + yan * kay * smoothstep(0.0, 0.45, k)
		q += (yer - y0 - yan * kay) * smoothstep(0.2, 1.0, k)
		yboat.global_position = Vector3(q.x, yboat.global_position.y, q.z)
		yboat.rotation.y = lerpf(a0, a1, minf(1.0, k * 1.3)), 0.0, 1.0, 0.05 if GameState.autotest else clampf(_flat(yer - y0) * 0.75, 1.2, 3.0)).set_trans(Tween.TRANS_SINE)
	await tw.finished
	Audio.sfx("tekne", -23.5, 1.18)      # bordalar değer


## Yakovos kuyudan sarkan kovayı ipinden çeker: kova suya dalar, içinde bir balıkla çıkar; balık onun kayığına
func _kova_cek(ip: Dictionary) -> void:
	var kv := ip["bucket"] as Node3D
	var tel := ip["rope"] as MeshInstance3D
	var tepe: float = ip["tepe"]
	var boy: float = (tel.mesh as CylinderMesh).height
	var y0 := kv.position.y
	if is_instance_valid(_yk_grip):
		_yk_grip.queue_free()
	_yk_grip = null
	if yakovos.rig:
		yakovos.rig.row_phase = Rig.ROW_REST
	_kurek_yatir(_yk_kurekler, true)
	Stage.grip_hold(yakovos, kv, [Vector3(0, 0.62, 0), Vector3(0, 0.92, 0)], -1.0, 0.12)
	var balik := MeshInstance3D.new()
	balik.mesh = cis.call("carp_mesh")
	balik.material_override = cis.call("carp_mat")
	kv.add_child(balik)
	balik.transform = Transform3D(Basis(Vector3.RIGHT, deg_to_rad(74.0)).scaled(Vector3.ONE * 0.85), Vector3(0, 0.08, 0.02))
	balik.visible = false
	var kaydir := func(y: float) -> void:
		kv.position.y = y
		var ust := y + 0.25
		tel.scale.y = (tepe - ust) / boy
		tel.position.y = (tepe + ust) * 0.5
	var hizli := GameState.autotest and not GameState.pace
	var tw := create_tween()
	tw.tween_interval(0.05 if hizli else 0.5)
	tw.tween_method(kaydir, y0, CisternLevel.WATER_Y - 0.2, 0.05 if hizli else 1.4).set_trans(Tween.TRANS_SINE)      # "Kova iner"
	tw.tween_callback(func() -> void:
		Audio.sfx("doldur", -6.5, 1.04)
		cis.call("ring", kv.global_position, 0.9, 1.4)
		balik.visible = true)
	tw.tween_interval(0.05 if hizli else 1.3)      # "balık kovaya girer"
	tw.tween_method(kaydir, CisternLevel.WATER_Y - 0.2, y0 + 0.2, 0.05 if hizli else 2.0).set_trans(Tween.TRANS_SINE)
	var cirp := balik.create_tween().set_loops()
	cirp.tween_property(balik, "rotation:z", 0.35, 0.09)
	cirp.tween_property(balik, "rotation:z", -0.35, 0.12)
	await tw.finished
	Audio.sfx("splash", -20.0, 1.8)
	cirp.kill()
	# Balık kayığın dibine
	var g0 := balik.global_transform
	kv.remove_child(balik)
	yboat.add_child(balik)
	balik.global_transform = g0
	var tb := balik.create_tween().set_parallel()
	tb.tween_property(balik, "position", Vector3(0.05, 0.14, -0.55), 0.05 if hizli else 0.5).set_trans(Tween.TRANS_SINE)
	tb.tween_property(balik, "quaternion", Quaternion(Basis.from_euler(Vector3(0, 0.5, PI * 0.5))), 0.05 if hizli else 0.5)
	create_tween().tween_method(kaydir, y0 + 0.2, y0, 0.05 if hizli else 0.9).set_trans(Tween.TRANS_SINE)
	await tb.finished
	Stage.grip_release(yakovos)


## Yakovos kayığında oturduğu yerde bir noktaya döner
func _yk_don(p: Vector3) -> void:
	var y := yboat.to_local(p) - yakovos.position
	create_tween().tween_property(yakovos, "rotation:y", yakovos.rotation.y + angle_difference(yakovos.rotation.y, atan2(y.x, y.z)), 0.05 if GameState.autotest else 0.6).set_trans(Tween.TRANS_SINE)


## Kova Yakovos'un elinden Tolga'nın kayığına geçer: el uzanır, kova öndeki oturağa konur
func _kova_al() -> void:
	player.hand_gesture("give")
	var g0 := _kova.global_transform
	_kova.get_parent().remove_child(_kova)
	yakovos.release_item()
	boat.add_child(_kova)
	_kova.global_transform = g0
	var hizli := GameState.autotest and not GameState.pace
	var tw := _kova.create_tween().set_parallel()
	tw.tween_property(_kova, "position", KOVA_YERI + Vector3(0, 0.3, 0.1), 0.05 if hizli else 0.55).set_trans(Tween.TRANS_SINE)
	tw.tween_property(_kova, "quaternion", Quaternion.IDENTITY, 0.05 if hizli else 0.4)
	tw.chain().tween_property(_kova, "position", KOVA_YERI, 0.05 if hizli else 0.25).set_ease(Tween.EASE_IN)
	await tw.finished
	Audio.sfx("land_thud", -16.0, 1.7)


## Eudokia'nın kovası: kulpundan tutulur (başlangıç noktası kulpun tepesi). Marco kurtulduysa içinde tahta atı
func _kova_kur(kok: Node3D, p: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "EudokiaKovasi"
	kok.add_child(n)
	n.position = p
	CisternLevel.kova(n, Vector3(0, -0.255, 0))
	n.set_meta("kavra", "bucket")      # kulpundan sarkar (açık avucun üstünde duruyordu)
	if _kid_on:
		var at := _tahta_at(n)
		at.name = "TahtaAt"
		at.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(-62.0), 0.4, 0)), Vector3(0.0, -0.27, 0.03))
	return n


## Marco'nun oyuncağı: tekerlekli tahta at (Roma ve Bizans çocuklarının ip bağlayıp çektiği türden), 20 cm
func _tahta_at(kok: Node3D) -> Node3D:
	var n := Node3D.new()
	kok.add_child(n)
	var b := Mutfak.Boya.new()
	var agac := func(t: float, a: float, g: float) -> Color: return Color("a8743f").darkened(clampf(0.12 + g * 0.5 + 0.06 * sin(a * 3.0 + t * 9.0), 0.0, 0.5))
	var koyu := func(_t: float, _a: float, g: float) -> Color: return Color("5a3620").darkened(clampf(g * 0.4, 0.0, 0.4))
	var kirmizi := func(_t: float, _a: float, g: float) -> Color: return Color("9a3a28").darkened(clampf(0.08 + g * 0.5, 0.0, 0.5))
	# gövde (yatık), boyun, baş, burun
	b.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3(0.8, 1, 1)), Vector3(0, 0.105, -0.07)), [Vector2(0, 0), Vector2(0.022, 0.003), Vector2(0.034, 0.02), Vector2(0.031, 0.07), Vector2(0.035, 0.115), Vector2(0.022, 0.138), Vector2(0, 0.142)], agac, 14)
	b.torna(Transform3D(Basis(Vector3.RIGHT, 0.55).scaled(Vector3(0.62, 1, 1)), Vector3(0, 0.115, 0.045)), [Vector2(0, 0), Vector2(0.032, 0.002), Vector2(0.027, 0.04), Vector2(0.021, 0.075), Vector2(0, 0.082)], agac, 12)
	b.torna(Transform3D(Basis(Vector3.RIGHT, 2.05).scaled(Vector3(0.7, 1, 1)), Vector3(0, 0.196, 0.075)), [Vector2(0, 0), Vector2(0.02, 0.002), Vector2(0.021, 0.02), Vector2(0.014, 0.048), Vector2(0.012, 0.06), Vector2(0, 0.063)], agac, 12)
	for sx: float in [-1.0, 1.0]:      # kulaklar, bacaklar, tekerlekler
		b.torna(Transform3D(Basis(Vector3.RIGHT, -0.1), Vector3(sx * 0.009, 0.198, 0.072)), [Vector2(0.006, 0), Vector2(0.004, 0.012), Vector2(0, 0.02)], agac, 6)
		for z: float in [-0.045, 0.045]:
			b.torna(Transform3D(Basis.IDENTITY, Vector3(sx * 0.018, 0.02, z)), [Vector2(0.008, 0), Vector2(0.007, 0.03), Vector2(0.012, 0.08), Vector2(0, 0.09)], agac, 8)
			b.torna(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(sx * 0.036 - 0.004, 0.012, z * 1.35)), [Vector2(0, 0), Vector2(0.019, 0.0), Vector2(0.02, 0.004), Vector2(0.019, 0.008), Vector2(0, 0.008)], kirmizi, 14)
	b.torna(Transform3D(Basis.IDENTITY.scaled(Vector3(0.36, 1, 1)), Vector3(0, 0.014, 0)), [Vector2(0, 0), Vector2(0.09, 0), Vector2(0.092, 0.005), Vector2(0.09, 0.01), Vector2(0, 0.01)], koyu, 18)
	for k in 5:      # yele
		b.torna(Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0, 0.135 + k * 0.014, 0.03 + k * 0.007)), [Vector2(0.006, 0), Vector2(0.008, 0.008), Vector2(0, 0.018)], koyu, 6)
	b.kur(n, "TahtaAt")
	return n


## Yüzüne vuran zayıf ışık: karanlıkta konuşanın yüzü sahnede de kartında da seçilsin (kişilerin derisi kart kamerasının
## ortam ışığını almıyor, kartı simsiyah kareydi). Önce sudan yansıyan soluk ışık, kandili yanınca onun sıcaklığı.
var _yk_yuz: OmniLight3D


func _yuz_isigi(renk: Color, guc: float) -> void:
	if _yk_yuz == null:
		_yk_yuz = OmniLight3D.new()
		_yk_yuz.omni_range = 1.9
		_yk_yuz.omni_attenuation = 1.0
		_yk_yuz.shadow_enabled = false
		yakovos.add_child(_yk_yuz)
		_yk_yuz.position = Vector3(0.18, 1.0, 0.85)
	_yk_yuz.light_color = renk
	_yk_yuz.light_energy = guc
	_yk_yuz.visible = guc > 0.0


## Yakovos'un küçük kandili, meşale sırığının dibinde (pruva): karanlıkta yalnız kendini gösterir
func _kandil_yak() -> void:
	if _yk_kandil == null:
		_yk_kandil = Node3D.new()
		_yk_kandil.name = "PruvaKandili"
		yboat.add_child(_yk_kandil)
		_yk_kandil.position = Vector3(0.0, 0.44, -0.9)
		var fl := Flame.tongue(_yk_kandil, Vector3(0, 0.004, -0.012), 0.055, 0.12)
		fl.material_override = Flame.mat("flame", 2.2, Color("fff6cc"), Color("ffa634"))
		fl.name = "Flame"
		if EsyaModel.k38(_yk_kandil, "esya_kandil", {"e": [Vector3(0, 0, -1), Vector3(0, 1, 0)], "k": Vector3(0, 0, 1), "keep": ["Flame"],
				"kutu": AABB(Vector3(-0.06, -0.022, -0.16), Vector3(0.12, 0.08, 0.16))}) != null:
			fl.scale = Vector3(0.036, 0.075, 0.036)
		_yk_kandil.scale = Vector3.ONE * 1.5
		var l := OmniLight3D.new()
		l.light_color = Color("ffb060")
		l.light_energy = 1.8
		l.omni_range = 5.5
		l.shadow_enabled = false
		l.position = Vector3(0, 0.3, 0.1)
		_yk_kandil.add_child(l)
	_yk_kandil.visible = true
	_yuz_isigi(Color("ffb870"), 0.85)
	Audio.sfx("tutus", -18.5, 1.14)


## Sarsıntı: yukarıda kuşatma; her top atışında tavan inler, dalga kayığı yana iter, tonozdan parçalar düşer (önce toz
## sütunu, sudaki gölge ve halka; sonra parça, sütun gibi sıçrayan su). Büyük parçalar kayığın 2–3 m yanına düşer ve
## sallar; küçükler önüne (kaçılmazsa isabet: kayık su alır, ışık elden kayar). Rotada öndeki tonoz gözü çöker: batı
## kemerinde dar bir geçit kalır, yarıktan giren gün ışığı sütun ormanını boydan boya aydınlatır. Kuzeybatı köşede
## Medusa kuyusu. Süre dolarsa karanlıkta kalınır: Yakovos ipiyle çeker (kayıp yok).
func _quake() -> void:
	phase = "quake"
	cis.set("damla_boy", 0.35)
	await _tremor(0.6)
	await hud.say("SPK_YAKOVOS", "D44B_Y_QUAKE")
	# Sarsıntı dinlenip geçince yola devam: Nihat'ın sözü kürek çekerken gelir (yirmi beş saniye hedefsiz, küreksiz beklenirdi).
	# "Önce toz, sonra taş, suda halka" derken gerçekten böyle bir taş düşer (kayığın yanına, uzağa)
	_ornek_tas()
	_yk_yol = [CisternLevel.bay(7, 8)]
	if yboat.global_position.z > 11.5:      # güneydeyse düz çizgi mermer sütunun içinden geçiyordu
		_yk_yol.push_front(CisternLevel.bay(8, 8))
	_onde_surer = true
	_route = _plan(boat.global_position, CisternLevel.bay(7, 8))
	var goal: Vector3 = cis.get("exit_well")
	meter.enabled = not GameState.autotest or GameState.pace
	hud.set_objective(tr("UI_OBJ44_FOLLOW_2"), yboat, 2.2)
	hud.say_chain([["SPK_NIHAT", "D44B_N_QUAKE"]])
	# Sözü beklemeden kürek çeken Yakovos'a yetişince ya da onu geçince asıl sarsıntı da başlar (beklenince iyi kürek
	# çeken köşeye varıyor; çöküş, gün ışığı ve sözleri atlanıyordu)
	var b0 := boat.global_position
	while hud.chain_busy():
		await get_tree().process_frame
		if _flat(boat.global_position - b0) > 6.0 and (_flat(boat.global_position - yboat.global_position) < 5.0
				or _flat(boat.global_position - goal) < _flat(yboat.global_position - goal)):
			break
	_onde_surer = false
	_yk_yol.clear()
	# Kemer çöker, meşale suya düşer (parça Yakovos'un pruvasının dibine; oyuncunun kayığının uzağındaki yana)
	var yb := yboat.global_transform.basis.orthonormalized()
	var yan := yb.x * (1.0 if yb.x.dot(yboat.global_position - boat.global_position) >= 0.0 else -1.0)
	_drop(yboat.global_position - yb.z * 1.5 + yan * 1.2, 8, true)
	await get_tree().create_timer(WARN_SECS + 0.8, false).timeout
	_mesale_dus(yan)
	hud.say_chain([["SPK_YAKOVOS", "D44B_Y_TORCH"]])
	_onden_git()
	meter.enabled = true
	hud.set_objective(GameState.tr_pad("UI_OBJ44_CORNER"), goal + Vector3(0, 1.0, 0))
	_route = _plan(boat.global_position, goal)
	_quake_d0 = maxf(_flat(boat.global_position - goal), 1.0)
	_quake_left = QUAKE_TIME
	_qt = 0.0
	_next_shot = 5.0
	_yk_follow = true
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		_quake_left -= dt
		hud.set_chase(tr("UI_CH44_QUAKE") % ceili(maxf(_quake_left, 0.0)), 1.0 - _quake_left / QUAKE_TIME)
		if _flat(boat.global_position - goal) < 1.8:
			break
		if _quake_left <= 0.0:
			rescued = true
			break
	hud.set_chase("", 0.0)
	meter.enabled = false
	hud.set_objective("")
	if rescued:
		await _rescue(goal)


## Nihat'ın anlattığı sıra gözün önünde: oyuncunun baktığı yöne, kayıklardan uzağa bir küçük taş
func _ornek_tas() -> void:
	if not GameState.autotest or GameState.pace:
		await get_tree().create_timer(2.6, false).timeout
	if cis == null or phase != "quake":
		return
	var b := -player.camera.global_transform.basis.z
	b.y = 0.0
	b = b.normalized() if b.length() > 0.1 else _fwd()
	# Kürek çekilen yolun üstüne değil, yanına (görüş alanının içinde)
	b = b.rotated(Vector3.UP, 0.62 if b.rotated(Vector3.UP, 0.62).dot(_fwd()) < b.rotated(Vector3.UP, -0.62).dot(_fwd()) else -0.62)
	var at := boat.global_position + b * 6.5
	for k in 8:      # kayıklardan uzakta
		if _flat(at - yboat.global_position) > 3.2 and _flat(at - boat.global_position) > 3.2:
			break
		b = b.rotated(Vector3.UP, 0.4)
		at = boat.global_position + b * 6.5
	at += cis.call("push_out", at, 0.6) as Vector3
	_drop(at, 4)


## Meşale sırığından kopar, dönerek suya düşer ve söner
func _mesale_dus(yan: Vector3) -> void:
	Audio.sfx("tahta_kir", 4.5, 1.10)
	var h := yboat.global_position + yan * 1.0 - yboat.global_transform.basis.z * 1.2
	var hizli := GameState.autotest and not GameState.pace
	var tw := create_tween()
	tw.tween_property(_torch_flame, "global_position", Vector3(h.x, CisternLevel.WATER_Y + 0.05, h.z), 0.05 if hizli else 0.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await tw.finished
	_torch_flame.visible = false
	_torch_light.visible = false
	_yuz_isigi(Color("a8bccc"), 0.45)
	if cis == null:
		return
	Audio.sfx("sondur", -1.0, 1.10)
	cis.call("ring", h, 1.0, 1.4)


## Sıra değişti: Tolga önden giderken sözler arkadan gelir; Yakovos pruvaya döner, kandilini yakar, peşine düşer
func _onden_git() -> void:
	_yk_otur(true)
	yakovos.look_target = player
	while hud.chain_busy() and cis != null and phase == "quake":
		await get_tree().process_frame
	if cis == null or phase != "quake" or rescued:
		return
	_kandil_yak()          # ancak kendini gösterir; Tolga'nın ışığı söndüğünde yön budur (söz beklemez)
	while (hud.chain_busy() or _cokus_soz) and cis != null and phase == "quake":
		await get_tree().process_frame
	# "Ben mi önden?" köşeye varmışken söylenmez
	if cis == null or phase != "quake" or rescued or _flat(boat.global_position - (cis.get("exit_well") as Vector3)) < 12.0:
		return
	await hud.say_chain([["SPK_TOLGA", "D44B_T_LEAD"]])
	if cis == null or phase != "quake":
		return
	_lamba_sozu = true
	# Çöküş yakınsa kandil sözü araya girmez: uyarı onun bitmesini beklerken tonoz uyarısız çöküyordu
	if not _collapsed and _flat(boat.global_position - (cis.get("exit_well") as Vector3)) <= _quake_d0 * COLLAPSE_PAY + LAMBA_YOL:
		while (not _collapsed or _cokus_soz or hud.chain_busy()) and cis != null and phase == "quake" and not rescued:
			await get_tree().process_frame
		if cis == null or phase != "quake" or rescued or _flat(boat.global_position - (cis.get("exit_well") as Vector3)) < 12.0:
			return
	await hud.say_chain([["SPK_YAKOVOS", "D44B_Y_LAMP"]])


var _lamba_sozu := false
var _onde_surer := false       # sarsıntının başında Yakovos hâlâ önde gider


## Sarsıntı evresinin kare işleri: atışlar, düşen parçalar, çöküş ve gün ışığı, akıntı, gözyaşı sütunu
func _quake_tick(delta: float) -> void:
	_qt += delta
	_next_shot -= delta
	if _next_shot <= 0.0 and phase == "quake" and _yk_follow:
		var k := clampf(_qt / QUAKE_TIME, 0.0, 1.0)
		_next_shot = lerpf(SHOT_GAP_START, SHOT_GAP_END, k)
		_shot_n += 1
		_cannon_shot()
	_bricks_tick(delta)
	if not _collapsed and _yk_follow and phase == "quake":
		_check_collapse()
	if _current_t > 0.0:
		_current_t -= delta
	if not _hen_seen and phase == "quake" and not rescued and not player.frozen:      # yedekte çekilirken sütun geride kalmıştı, sözü Medusa'nın yanında duyuluyordu
		var he := CisternLevel.column(CisternLevel.HEN_EYE[0], CisternLevel.HEN_EYE[1])
		if _flat(boat.global_position - he) < 8.5 and _soz_bos():
			_hen_seen = true
			events.append("hen_eye")
			hud.bark("SPK_TOLGA", "D44B_T_HENEYE", 4.0)
			_glance(he + Vector3(0, 3.6, 0), 0.7)


## Bakışı kısa bir an bir noktaya çevirir (denetim en çok secs alınır; kayık yoluna devam eder)
func _glance(point: Vector3, secs: float) -> void:
	if player.frozen:
		return
	var y0 := player.rotation.y - _boat_yaw
	var x0 := player.camera.rotation.x
	await _turn_to(point, secs)
	# Bakış kürek çekilen yöne geri döner (arkaya dönük kalıyordu: hedef oku ters yanda, burun görünmez). Oyuncu bu arada
	# kendi başka yere baktıysa karışılmaz.
	var y1 := player.rotation.y - _boat_yaw
	await get_tree().create_timer(1.2, false).timeout
	if player.frozen or not meter.enabled or boat == null or absf(angle_difference(player.rotation.y - _boat_yaw, y1)) > 0.06:
		return
	await _turn_to(player.camera.global_position + Basis.from_euler(Vector3(x0, y0 + _boat_yaw, 0)) * Vector3(0, 0, -10.0), secs)


## Top atışı: uzak gümbürtü, tavanın inlemesi, dalga (kayık yana itilir ve yalpalar), toz; bir parça düşer. Tek
## atışlar küçük parçayı kayığın önüne (kaçılmalı), çiftler büyük parçayı yanına (2–3 m; isabet etmez, sallar) atar.
func _cannon_shot() -> void:
	Audio.sfx("top_uzak", -9.5, 0.84)
	Audio.sfx("rumble", -7.0, 0.85)
	Audio.sfx("gumbur", 1.5, 0.81)      # tonozun inlemesi
	player.shake(0.16)
	var f := _fwd()
	var side := Vector3(-f.z, 0, f.x) * (1.0 if randf() < 0.5 else -1.0)
	_wave = side * WAVE_PUSH
	_roll = 0.07 * signf(side.x + side.z + 0.001)
	for k in 3:
		_dust(boat.global_position + f * randf_range(2.0, 9.0) + side * randf_range(-4.0, 4.0), 1.4, 24)
	var spd := maxf(_boat_speed, 0.6)
	# Test (hit): bot ilk küçük parçanın altında durur: isabet yolu (su alma, karanlık, ışığın bulunması) sınanır
	if GameState.autotest and GameState.autotest_variant == "hit" and hits == 0 and _shot_n % 2 == 1:
		_bot_hold = WARN_SECS + 1.5
		_boat_speed = 0.0              # süzülüp parçanın altından çıkmasın (PACE'te gerçek hızda)
		_wave = Vector3.ZERO
		_drop(boat.global_position, 4)
		return
	if _shot_n % 2 == 1:
		# Kayığın bu hızla varacağı yere düşer: dümdüz giden altında kalır, halkayı görüp dönen ya da küreği bırakan kurtulur
		# (kayık hep altından geçip gidiyordu, hiçbir taş hiçbir zaman değmiyordu)
		var lat := Vector3(-f.z, 0, f.x) * randf_range(-0.5, 0.5)
		_drop(boat.global_position + f * (spd * (WARN_SECS + FALL_SECS) + randf_range(0.4, 1.2)) + lat, 4 + randi() % 3)
	else:
		var at := boat.global_position + f * (1.2 + spd * WARN_SECS * 0.8) + side * randf_range(BIG_SIDE_MIN, BIG_SIDE_MAX) * 1.0
		at += cis.call("push_out", at, 0.6) as Vector3
		_drop(at, 6, true)


## Çöküş: yolun COLLAPSE_PAY'ı kalınca (ya da en geç COLLAPSE_LATEST'te) kayığın önündeki, köşeye giden yolun üstündeki
## tonoz gözü çöker: hangi yoldan giderse gitsin oyuncu görür (eskiden yalnız köşenin sırasına girene çöküyordu, dümdüz
## kürek çeken hiç görmüyordu). Gözün kuzey ve güney kemeri tümüyle, batı kemeri kuzey ucunda GAP'lik bir geçit bırakarak
## suya iner (kırık kemer, devrilen bir sütun kasnağı, moloz). Yarıktan gün ışığı girer.
## Söz bitmediyse beklenir ama köşeye COLLAPSE_SON kalınca söz sürse de çöker (söze bağlıyken iyi kürek çeken köşeye
## varıyor, doruğu hiç görmüyordu). Uyarı satır arasında araya girer; çatırtı onunla başlar.
const COLLAPSE_SON := 24.0      # köşeye bu kadar kala uyarı istenir
const LAMBA_YOL := 10.0         # kandil sözü sürerken alınan yol (m)
const COLLAPSE_DIP := 18.5      # uyarı sırasını bulamadıysa burada kendiliğinden (göz köşeden 8, kayıktan 7 m uzakta olmalı)
var _cokus_uyari := -1.0        # uyarı istendi: o andan beri geçen süre
var _cokus_soz := false         # uyarı ve "Gün ışığı" söylenirken zincir bekler
var _coken := Vector2i(-1, -1)  # uyarı istenirken seçilen göz: oyuncu sonra nereye çekerse çeksin o çöker


func _check_collapse() -> void:
	var goal: Vector3 = cis.get("exit_well")
	var gbx := int(floor((goal.x + CisternLevel.HALF_X) / CisternLevel.SX))
	var gbz := int(floor((goal.z + CisternLevel.HALF_Z) / CisternLevel.SZ))
	var p := boat.global_position
	var bx := int(floor((p.x + CisternLevel.HALF_X) / CisternLevel.SX))
	var bz := int(floor((p.z + CisternLevel.HALF_Z) / CisternLevel.SZ))
	var cbx := -1
	var cbz := gbz
	var kalan := _flat(p - goal)
	if _coken.x >= 0:
		_cokus_uyari += get_process_delta_time()
		if _uyari_duyuldu or kalan <= COLLAPSE_DIP or _cokus_uyari > 9.0 or _flat(CisternLevel.bay(_coken.x, _coken.y) - p) < 7.0:
			_collapsed = true
			_collapse(_coken.x, _coken.y)
		return
	var soz := (_lamba_sozu and kalan <= _quake_d0 * COLLAPSE_PAY) or _qt >= COLLAPSE_LATEST or kalan <= COLLAPSE_SON
	if soz and bz == gbz and bx - COLLAPSE_AHEAD >= gbx + 2:
		cbx = bx - COLLAPSE_AHEAD
	elif soz and bz != gbz:
		# Kayıkla köşe arasındaki göz: kayıktan 2-3, köşeden en az 2 göz ötede; kuyu bacası olan göz çökmez
		var yon := p_flat(goal - p).normalized()
		for uz: float in [13.0, 10.5, 15.5, 8.5]:
			var q := p + yon * uz
			var qx := clampi(int(floor((q.x + CisternLevel.HALF_X) / CisternLevel.SX)), 1, CisternLevel.NX - 2)
			var qz := clampi(int(floor((q.z + CisternLevel.HALF_Z) / CisternLevel.SZ)), 1, CisternLevel.NZ - 1)
			if _flat(CisternLevel.bay(qx, qz) - p) < 7.0 or _flat(CisternLevel.bay(qx, qz) - goal) < 8.0:
				continue
			if CisternLevel.WELLS.any(func(w: Array) -> bool: return w[0] == qx and w[1] == qz):
				continue
			cbx = qx
			cbz = qz
			break
	if cbx < 0:
		return
	# Önce uyarı: sözü başlayınca (ya da yol tükenirken) tonoz çatırdar
	_coken = Vector2i(cbx, cbz)
	_cokus_uyari = 0.0
	_cokus_soz = true
	hud.line_shown.connect(_uyari_basladi)
	hud.bark("SPK_NIHAT", "D44B_N_COLLAPSE", 3.5, true)


var _uyari_duyuldu := false


func _uyari_basladi(key: String) -> void:
	if key.begins_with("D44B_N_COLLAPSE"):
		_uyari_duyuldu = true
		hud.line_shown.disconnect(_uyari_basladi)


func _collapse(cbx: int, cbz: int) -> void:
	events.append("collapse")
	var c := CisternLevel.bay(cbx, cbz)
	_collapse_at = c
	var hx := CisternLevel.SX * 0.5
	var hz := CisternLevel.SZ * 0.5
	var sr := CisternLevel.SHAFT_R
	# Uyarı: tonoz çatırdar, gözün her yanından toz, fener titrer
	Audio.sfx("gumbur", 2.5, 0.77)
	Audio.sfx("rumble", -2.0, 0.6)
	player.shake(0.3)
	_flicker = FLICKER_SECS
	for k in 6:
		_dust(c + Vector3(randf_range(-hx, hx), 0, randf_range(-hz, hz)), 1.6, 40)
	await get_tree().create_timer(1.4, false).timeout
	if cis == null:
		return
	# Kemerler ve kasnak suya iner (engeller önce: kayık içine düşemez, itilir)
	var slab_r := 0.42
	var nw := Vector3(c.x - hx, 0, c.z - hz)
	var sw := Vector3(c.x - hx, 0, c.z + hz)
	var ne := Vector3(c.x + hx, 0, c.z - hz)
	var se := Vector3(c.x + hx, 0, c.z + hz)
	var west_end := nw + Vector3(0, 0, sr + GAP + slab_r)
	cis.call("add_obstacle", sw, west_end, slab_r)
	cis.call("add_obstacle", nw + Vector3(sr + slab_r, 0, 0), ne - Vector3(sr + slab_r, 0, 0), slab_r)
	cis.call("add_obstacle", sw + Vector3(sr + slab_r, 0, 0), se - Vector3(sr + slab_r, 0, 0), slab_r)
	_gap_route = [Vector3(c.x - 0.4, 0, nw.z + sr + GAP * 0.5), Vector3(nw.x, 0, nw.z + sr + GAP * 0.5),
		Vector3(nw.x - 2.0, 0, nw.z + sr + GAP * 0.5), CisternLevel.bay(cbx - 1, cbz)]
	if GameState.autotest and not _route.is_empty():
		var rest: Array[Vector3] = []
		rest.append_array(_gap_route)
		rest.append_array(_plan(CisternLevel.bay(cbx - 1, cbz), cis.get("exit_well")))
		_route = rest
	_fall_slab(sw, west_end, Color("8a5034"))
	_fall_slab(nw + Vector3(sr, 0, 0), ne - Vector3(sr, 0, 0), Color("7a4a30"))
	_fall_slab(sw + Vector3(sr, 0, 0), se - Vector3(sr, 0, 0), Color("8a5a3a"))
	_fall_drum(c + Vector3(-hx + 0.6, 0, hz * 0.2))
	Audio.sfx_at("cokme", c, 0.0, 0.85, 12.0, 160.0)
	Audio.sfx_at("sutun", c, 2.5, 0.86)
	player.shake(0.45)
	_roll = 0.12
	_current = (p_flat(boat.global_position) - Vector3(c.x, 0, c.z)).normalized() * CURRENT_SPEED
	_current_t = CURRENT_SECS
	await get_tree().create_timer(0.9, false).timeout
	if cis == null:
		return
	for k in 4:
		var at := c + Vector3(randf_range(-hx, hx), 0, randf_range(-hz, hz))
		cis.call("ring", at, 2.4, 1.8)
		_splash_column(at, 2.6)
	_sunburst(cbx, cbz)


func p_flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0, v.z)


## Kırık kemer: a–b boyunca suya inen örme kütle. Harçla tutmuş tuğla öbekleri kemer kavisinde dizilir (tek parça düz bir
## kirişti), araları kopuk; yanlarında suyun yüzünde takılı kalmış tek tuğlalar. Engelin yeri ve genişliği aynı
func _fall_slab(a: Vector3, b: Vector3, col: Color) -> void:
	var mid := (a + b) * 0.5
	var len := _flat(b - a)
	var slab := Node3D.new()
	cis.add_child(slab)
	slab.look_at_from_position(Vector3(mid.x, CisternLevel.IMPOST_Y + 1.6, mid.z), Vector3(b.x, CisternLevel.IMPOST_Y + 1.6, b.z), Vector3.UP)
	slab.rotate_object_local(Vector3.FORWARD, randf_range(-0.14, 0.14))
	slab.rotate_object_local(Vector3.RIGHT, randf_range(-0.05, 0.05))
	var obek: Array = []
	var tek: Array = []
	var ton: Array = []
	var ton2: Array = []
	var n := maxi(3, int(len / 0.52))
	for k in n:
		var t := (k + 0.5) / n
		var kavis := sin(PI * t) * 0.2 - 0.1
		for sx: float in [-1.0, 1.0]:
			var bs := Basis.from_euler(Vector3(_vis_rng.randf_range(-0.22, 0.22) + cos(PI * t) * 0.3, PI * 0.5 + _vis_rng.randf_range(-0.2, 0.2), _vis_rng.randf_range(-0.25, 0.25)))
			obek.append(Transform3D(bs.scaled(Vector3.ONE * _vis_rng.randf_range(0.9, 1.15)), Vector3(sx * 0.2, kavis - 0.02 * k * sx, (t - 0.5) * len)))
			ton.append(Color.WHITE.lerp(col, 0.25).darkened(_vis_rng.randf() * 0.18))
		for j in 2:
			tek.append(Transform3D(Basis.from_euler(Vector3(_vis_rng.randf() * 3.0, _vis_rng.randf() * 6.0, _vis_rng.randf() * 3.0)),
				Vector3(_vis_rng.randf_range(-0.34, 0.34), kavis + _vis_rng.randf_range(0.12, 0.2), (t - 0.5) * len + _vis_rng.randf_range(-0.25, 0.25))))
			ton2.append(Color.WHITE.darkened(_vis_rng.randf() * 0.2))
	Scenery.scatter(slab, _chunk_mesh(4), obek, ton, _chunk_mat())
	Scenery.scatter(slab, _chunk_mesh(0), tek, ton2, _chunk_mat())
	var tw := slab.create_tween()
	# Suya gömülür: yalnız sırtı (≈ 0,15 m) su üstünde kalır
	tw.tween_property(slab, "position:y", CisternLevel.WATER_Y - 0.06, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	# Altı dipten yükselen moloz: kemer parçası suyun yüzünde kalas gibi asılı duruyordu
	SuYigini.dok(cis, Vector3(a.x, CisternLevel.WATER_Y - 0.2, a.z), Vector3(b.x, CisternLevel.WATER_Y - 0.2, b.z), _chunk_mesh(4), _chunk_mat(),
		{"renk": Color.WHITE.lerp(col, 0.4), "tohum": int(absf(a.x) * 10.0 + absf(b.z)), "sn": 0.8})
	for k in 3:
		var bit := MeshInstance3D.new()
		bit.mesh = _chunk_mesh(4)
		bit.material_override = _chunk_mat()
		bit.position = a.lerp(b, randf()) + Vector3(randf_range(-0.6, 0.6), CisternLevel.WATER_Y - 0.02, randf_range(-0.6, 0.6))
		bit.rotation_degrees = Vector3(randf() * 40, randf() * 180, randf() * 40)
		cis.add_child(bit)
		bit.visible = false
		get_tree().create_timer(0.9, false).timeout.connect(func(): if is_instance_valid(bit): bit.visible = true)


## Devrilen sütun gövdesi: dibe iner, molozun üstüne eğik dayanır, kırık ucu suyun üstünde kalır (yatık hâlde suda yüzüyordu)
func _fall_drum(at: Vector3) -> void:
	var drum := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.36
	cm.bottom_radius = 0.38
	cm.height = 2.4
	cm.radial_segments = 12
	drum.mesh = cm
	drum.material_override = cis.call("marble_mat", Color("c8c2b4"))
	cis.add_child(drum)
	drum.global_position = Vector3(at.x, CisternLevel.WATER_Y + 2.6, at.z)
	var tw := drum.create_tween().set_parallel()
	tw.tween_property(drum, "rotation:x", deg_to_rad(24.0), 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(drum, "global_position:y", cm.height * 0.5 * cos(deg_to_rad(24.0)) + 0.15, 1.1).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


## Doruk: çöken gözün yarığından gün ışığı. Geniş huzme, tozlar; güçlü bir ışık sütun ormanını boydan boya aydınlatır,
## sonra yarıktan kalıcı bir huzme kalır. Tolga ve Nihat.
func _sunburst(cbx: int, cbz: int) -> void:
	events.append("sun")
	_sun = cis.call("breach", cbx, cbz)
	_sun_light = OmniLight3D.new()
	_sun_light.light_color = Color("fff0d8")
	_sun_light.light_energy = 0.0
	_sun_light.omni_range = 46.0
	_sun_light.omni_attenuation = 0.55
	_sun_light.shadow_enabled = false
	_sun_light.name = "SunBurst"
	cis.add_child(_sun_light)
	_sun_light.global_position = (_sun["pos"] as Vector3) + Vector3(0, 6.5, 0)
	var card_mat := (_sun["card"] as MeshInstance3D).material_override as StandardMaterial3D
	var tw := create_tween()
	tw.tween_property(_sun_light, "light_energy", SUN_PEAK, 0.5)
	tw.parallel().tween_property(card_mat, "albedo_color:a", 0.95, 0.5)
	tw.parallel().tween_method(_set_ambient, 1.0, 2.2, 0.5)
	tw.tween_interval(SUN_PEAK_SECS)
	tw.tween_property(_sun_light, "light_energy", SUN_REST, 3.0)
	tw.parallel().tween_property(card_mat, "albedo_color:a", 0.5, 3.0)
	tw.parallel().tween_method(_set_ambient, 2.2, 1.0, 3.0)
	_gunes_sozu()
	# Yarıktan arada bir parça düşmeye devam eder (geçidin yanında: geçerken de tetikte)
	for k in 3:
		get_tree().create_timer(5.0 + k * 6.0, false).timeout.connect(func():
			if cis and phase == "quake":
				_drop((_sun["pos"] as Vector3) + Vector3(randf_range(-1.2, 1.2), 0, randf_range(-1.2, 1.2)), 4, true))


## "Gün ışığı..." uyarının hemen ardından, ışık daha sönmeden (zincirin sonunu beklerse on beş saniye geç kalıyordu)
func _gunes_sozu() -> void:
	var u := 0.0
	while hud.is_talking() and not hud.line_open and u < 6.0:      # Nihat'ın sözü kesilmesin
		await get_tree().process_frame
		if not get_tree().paused:
			u += get_process_delta_time()
	await get_tree().process_frame
	await hud.bark("SPK_TOLGA", "D44B_T_SUN", 4.5, true)
	# Nihat'ın yanıtı hemen ardından, bekleyen zincirden önce. Köşeye varan oyuncuda bilerek atlanır: orada taş düşmüyor,
	# "üstünüze düşüyor" yanlış kalır (hızlı kürek çekende iki söz varıştan önce süre olarak sığmıyor)
	if cis != null and phase == "quake" and not rescued:
		await hud.bark("SPK_NIHAT", "D44B_N_SUN", 4.0, true)
	_cokus_soz = false


## Süre doldu: son büyük sarsıntı, fener de sönmüş; karanlıkta Yakovos'un sesi. İpini Tolga'nın kayığına bağlar,
## kendi kayığıyla sütunların arasından köşeye çeker (sayarak: "dokuz, on...").
func _rescue(goal: Vector3) -> void:
	player.frozen = true
	await _tremor(1.0)
	_roll = 0.14
	if light_on and light_kind == "phone":
		_tel_dus()
		_tel_dipte = true
		if not GameState.autotest or GameState.pace:
			await get_tree().create_timer(0.45, false).timeout
	_light_off()
	_dark_left = 999.0          # telefon dipte: bulunana dek fener yanmaz, "ışık lazım" sözü araya girmez
	cis.set("daylight", 0.25)
	if GameState.autotest and not GameState.pace:
		await hud.say("SPK_TOLGA", "D44B_T_LOST")
		await hud.say("SPK_YAKOVOS", "D44B_Y_RESCUE")
	else:
		await _yedekte(goal)
	await hud.fade_to(1.0, 0.8)
	if is_instance_valid(_yedek_ip):
		_yedek_ip.queue_free()
	player.frozen = true
	_boat_place(goal, _boat_yaw)
	yboat.global_position = goal + Vector3(-2.4, 0, 0.3)
	cis.set("daylight", 1.0)
	await _turn_to(yakovos.global_position + Vector3(0, 1.3, 0), 0.1)
	await hud.fade_to(0.0, 0.8)
	await hud.say("SPK_YAKOVOS", "D44B_Y_RESCUE_2")


var _yedek_ip: MeshInstance3D
var _tel_dipte := false


## Telefon kayığın dibinden alınır: ışık geri gelir (köşede kendiliğinden yanıyordu)
func _tel_bul() -> void:
	_tel_dipte = false
	_dark_left = 0.0
	if is_instance_valid(_tel):
		player.reach_grab(boat.to_global(Vector3(0.1, 0.25, -0.42)))
		if not GameState.autotest or GameState.pace:
			await get_tree().create_timer(0.6, false).timeout
		player.release_grab()
	if not light_on:
		_toggle_light()
	hud.bark("SPK_TOLGA", "D44B_T_FOUND", 2.5)


## Yakovos öne geçer, ipini bağlar, "dokuz, on, on bir" diye sayarak karanlıkta çeker (eskiden söz bitince ekran kararıyordu)
func _yedekte(goal: Vector3) -> void:
	_yk_follow = false
	_yk_otur(false)
	var yol := _plan(boat.global_position, goal)
	while yol.size() > 1 and _flat(yol[0] - boat.global_position) < 3.0:
		yol.pop_front()
	var ileri := yol[0] - boat.global_position
	ileri.y = 0.0
	ileri = ileri.normalized()
	var yan := Vector3(-ileri.z, 0, ileri.x) * 2.3
	var sag := CisternLevel.nearest_column(boat.global_position + yan)
	var sol := CisternLevel.nearest_column(boat.global_position - yan)
	if float(sol[1]) > float(sag[1]):
		yan = -yan
	_yk_yol = [boat.global_position + yan, boat.global_position + ileri * 4.2]
	_onde_surer = true
	await hud.say("SPK_TOLGA", "D44B_T_LOST")
	await _turn_to(yakovos.global_position + Vector3(0, 1.2, 0), 1.0)
	var u := 0.0
	while not _yk_yol.is_empty() and u < 4.0:
		await get_tree().process_frame
		if not get_tree().paused:
			u += get_process_delta_time()
	_onde_surer = false
	_yk_yol.clear()
	Audio.sfx("wood_creak", -9.0, 1.1)
	_yedek_ip = Stage.rope(cis, yboat.to_global(Vector3(0, 0.74, 1.72)), boat.to_global(IP_YERI), 0.1, 0.016, Color("9a835e"))
	hud.say_chain([["SPK_YAKOVOS", "D44B_Y_RESCUE"]])
	player.frozen = false      # çekilirken çevresine bakabilir (kürek ve E zaten kapalı)
	await get_tree().process_frame
	while hud.chain_busy() and _flat(boat.global_position - goal) > 3.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		if _yk_git(yol[0], 1.7, dt) and yol.size() > 1:
			yol.pop_front()
		var d := yboat.global_position - boat.global_position
		d.y = 0.0
		var p := boat.global_position + d.normalized() * maxf(0.0, d.length() - 4.3) * minf(1.0, dt * 4.0)
		p += cis.call("push_out", p, BOAT_R) as Vector3
		var yaw_e := _boat_yaw
		_boat_place(p, lerp_angle(_boat_yaw, atan2(-d.x, -d.z), minf(1.0, dt * 1.4)))
		player.rotation.y += angle_difference(yaw_e, _boat_yaw)      # bakış kayıkla döner, gerisi oyuncunun
		Stage.rope_to(_yedek_ip, Stage.sag_points(yboat.to_global(Vector3(0, 0.74, 1.72)), boat.to_global(IP_YERI), 0.1, 8))


## Medusa köşesi: kayık iki sütunun MEDUSA_STOP m güneyine yan yanaşır (kürekler içeride; iki taş yüz aynı kadrajda).
## Sarsıntı dipteki çamuru silkelemiştir; Yakovos kandilini suya eğer: yüzleri ilk kez o görür (denetim K6). Taş yüzü
## kayda geçir (tespit karesi).
func _medusa() -> void:
	phase = "medusa"
	player.frozen = true
	_bricks.clear()          # yarım kalan uyarının taşı bu sessiz anda kayığa düşmesin
	cis.set("damla_boy", 1.0)
	var heads: Array = cis.get("medusa")
	var head: Node3D = heads[0]
	var aim := head.get_node("Aim") as Node3D
	if _tel_dipte:
		_tel_bul()
	elif not light_on:
		_toggle_light()
	_dark_left = 0.0
	_yk_follow = false
	for o: Node3D in _oars:
		o.visible = false
	var h2: Node3D = heads[1]
	var mid := (head.global_position + h2.global_position) * 0.5
	var stop := Vector3(mid.x, boat.global_position.y, mid.z + MEDUSA_STOP)
	var yaw1 := _boat_yaw + wrapf(-PI * 0.5 - _boat_yaw, -PI, PI)
	var d := 0.3 if GameState.autotest else 2.0
	var tw := create_tween().set_parallel()
	tw.tween_method(func(k: float):
		var y := lerpf(_boat_yaw, yaw1, k)
		player.rotation.y += y - _boat_yaw
		_boat_yaw = y
		boat.global_position = boat.global_position.lerp(stop, k), 0.0, 1.0, d)
	_yk_koseye(mid)
	await tw.finished
	# Yakovos'un kandili suya eğilir: ışık iki yüzün ARASINDA ve hemen önünde, yüzlere yandan (sıyırarak) vurur:
	# kaş, göz çukuru, burun ve dudak gölge verir (önden düz ışıkta yüz "yumurta" gibi okunuyordu: denetim 2, K4)
	var glow := OmniLight3D.new()
	glow.light_color = Color("ffbe78")
	glow.light_energy = 0.0
	glow.omni_range = 5.5
	glow.omni_attenuation = 1.3
	glow.shadow_enabled = false
	glow.name = "MedusaLamp"
	cis.add_child(glow)
	glow.global_position = Vector3(mid.x, CisternLevel.WATER_Y + 0.12, mid.z + 1.05)
	var look_mid := Vector3(mid.x, CisternLevel.MEDUSA_Y - 0.1, mid.z + 0.4)
	var fov0 := player.camera.fov
	await _turn_to(Vector3(mid.x, CisternLevel.WATER_Y + 0.5, mid.z + 0.6), 1.2)
	# "İşte köşe, kuyum şurada": iki sütunun arasına, karşına gelir; "Dur, kandili suya eğeyim" derken çömelip kandili
	# suya uzatır, çamur dağılır, yüzler açılır; "Bu ne?" ona denk gelir (kandil sahipsizdi, yüzler baştan görünüyordu)
	hud.soz_akisi([["SPK_YAKOVOS", "D44B_Y_STONE"]], {"is": true})      # E fotoğrafındır, sözü geçmez
	# Kayıkta oturan oyuncu bu arada serbest; hedef kandiliyle gelen Yakovos'u gösterir (on dört saniye donuk ve hedefsizdi)
	hud.set_objective(tr("UI_OBJ_LISTEN_TO") % tr("SPK_YAKOVOS"), yakovos, 1.9)
	player.frozen = false
	var yb := 0.0
	while not _yk_kosede and yb < 9.0:
		await get_tree().process_frame
		if not get_tree().paused:
			yb += get_process_delta_time()
	player.frozen = true
	player.free_look = true
	hud.set_objective(tr("UI_OBJ_LISTEN_TO") % tr("SPK_YAKOVOS"))
	_yk_kandil_eg()
	var hizli := GameState.autotest and not GameState.pace
	create_tween().tween_property(glow, "light_energy", 3.0, 0.05 if hizli else 1.2).set_delay(0.0 if hizli else 0.5)
	if not hizli:
		await get_tree().create_timer(1.0, false).timeout
	cis.call("clear_water", mid + Vector3(0, 0, 0.4), 4.4)
	cis.call("silt_clear", 0.05 if hizli else 2.2)
	Audio.sfx("kurek", -15.0, 0.86)
	player.free_look = false
	await _turn_to(look_mid, 1.6)
	while GameState.autotest and hud.chain_busy():
		await get_tree().process_frame
	if not hizli:      # çamur dağılınca iş başlar, Yakovos'un sözü sürer (on altı saniye donuk dinleniyordu)
		await get_tree().create_timer(0.7, false).timeout
	hud.set_objective(GameState.tr_pad("UI_OBJ44_MEDUSA_B"), aim.global_position)
	if not hizli:      # yakınlaşan kamera iki taşın arasındaki kayığa değil yüze bakar; son düzeltmeyi oyuncu yapar
		await _turn_to(aim.global_position.lerp(look_mid, 0.25), 0.9)
	player.frozen = false
	# Tespit: telefonun kamerası yakınlaştırır (yüz kadrajın beşte biri kadar: göz, burun, ağız seçilir)
	_zoom(MEDUSA_FOV, 0.6)
	cam = TespitCam.new(player, hud, aim, "siege44")
	hud.add_child(cam)
	cam.max_dist = 14.0
	cam.cone_deg = 14.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	if GameState.autotest:
		await _turn_to(aim.global_position, 0.6)
	var t := 0.0
	while not cam.done and t < (3.0 if GameState.autotest else INF):      # kare çekilene dek beklenir (süre dolunca görev kendiliğinden kapanıyordu)
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
	cam.stop()
	player.frozen = true          # konuşma boyunca; tırmanma hedefi gelince yeniden serbest
	hud.set_objective("")
	# "Biri yan, biri ters": bakış önce yan yatık başa, sonra ters başa (yakın); ikinci replikte ikisi birden
	var face1 := head.to_global(Vector3(0, 0, 0.3))
	var face2 := h2.to_global(Vector3(0, 0, 0.3))
	await _turn_to(face1, 0.8)
	if not GameState.autotest:
		# İki yüze sırayla bakar, sonra serbesttir: Tolga'nın ve ötekilerin sözü merdiven inerken sürer (kareden sonra
		# yirmi beş saniye donuk dinleniyordu)
		hud.say_chain([["SPK_TOLGA", "D44B_T_MEDUSA_1"], ["SPK_TOLGA", "D44B_T_MEDUSA_2"], ["SPK_YAKOVOS", "D44B_Y_MEDUSA"]])
		await get_tree().create_timer(1.8, false).timeout
		await _turn_to(face2, 0.9)
		await get_tree().create_timer(1.6, false).timeout
		_zoom(fov0, 0.8)
		await _turn_to(look_mid, 0.8)
		player.camera.fov = fov0
		Stage.grip_release(yakovos)
		yakovos.set_activity("")
		yakovos.look_target = player
		_isik = glow
		return
	_look_seq += 1
	_turn_later(face2, 2.4, 0.9, _look_seq)
	await hud.say("SPK_TOLGA", "D44B_T_MEDUSA_1")
	_look_seq += 1
	_zoom(fov0, 0.8)
	await _turn_to(look_mid, 0.8)
	await hud.say("SPK_TOLGA", "D44B_T_MEDUSA_2")
	player.camera.fov = fov0
	Stage.grip_release(yakovos)
	yakovos.set_activity("")
	yakovos.look_target = player
	# Yakovos'un ve Nihat'ın sözleri sürerken merdiven iner, oyuncu bakar ya da tırmanır
	hud.say_chain([["SPK_YAKOVOS", "D44B_Y_MEDUSA"]])
	_isik = glow


var _isik: OmniLight3D
var _yk_kosede := false
var _kuyu_cekme: MeshInstance3D      # merdiveni tutan ip: Yakovos'un kuyusundan önüne sarkar


## Yakovos sağdaki sütunun ardından dolaşıp iki taşın arasına, oyuncunun karşısına yanaşır (burnu ona dönük)
func _yk_koseye(mid: Vector3) -> void:
	_yk_kosede = false
	var son := Vector3(mid.x, 0, mid.z - 0.35)
	var goal: Vector3 = cis.get("exit_well")
	_kuyu_cekme = Stage.rope(cis, Vector3(mid.x + 0.3, CisternLevel.IMPOST_Y + CisternLevel.VAULT_H + 0.6, goal.z - 0.6), Vector3(mid.x + 0.3, CisternLevel.WATER_Y + 1.25, goal.z - 0.6), 0.0, 0.014, Color("8a7450"), 6)
	if GameState.autotest and not GameState.pace:
		yboat.global_position = Vector3(son.x, yboat.global_position.y, son.z)
	else:
		var u := 0.0
		for h: Vector3 in [Vector3(mid.x + 4.75, 0, mid.z + 2.3), Vector3(mid.x + 4.75, 0, mid.z - 2.5), Vector3(mid.x + 0.3, 0, mid.z - 2.7), son]:
			while cis != null and u < 8.5 and not _yk_git(h, 3.6, get_process_delta_time()):
				await get_tree().process_frame
				if not get_tree().paused:
					u += get_process_delta_time()
		if cis == null:
			return
		var y0 := yboat.global_position
		var a0 := yboat.rotation.y
		var tw := create_tween()
		tw.tween_method(func(k: float) -> void:
			yboat.global_position = Vector3(lerpf(y0.x, son.x, k), yboat.global_position.y, lerpf(y0.z, son.z, k))
			yboat.rotation.y = lerp_angle(a0, PI, k), 0.0, 1.0, 0.7).set_trans(Tween.TRANS_SINE)
		await tw.finished
	yboat.rotation.y = PI
	_yk_kalk()
	# Öndeki oturağa oturur: ayakları ağın üstünde, dizleri küpeştenin altında (pruvaya çömelince ayakları kayığın
	# dibinden, dizleri bordadan dışarı çıkıyordu: gövde orada daralır)
	# Yarı yan: kolu öne, küpeştenin üstüne uzanır (yana açılan kol pelerinin ucunu bez gibi kayığın dışına çekiyordu)
	yakovos.position = Vector3(0.1, 0.2, -0.76)
	yakovos.rotation = Vector3(0, PI + 0.55, 0)
	yakovos.set_activity("sit")
	_yk_kosede = true


## Oturduğu yerden eğilir, kandili tutan kolunu küpeştenin üstünden suya uzatır (boş eli uzanıyor, kandil kucağında kalıyordu)
func _yk_kandil_eg() -> void:
	yakovos.look_target = null
	Stage.grip_hold(yakovos, yboat, [Vector3(-0.62, 0.66, -1.16)], -1.0, 0.36)


## Gecikmeli bakış (replik sürerken ikinci başa döner); arada başka bir bakış başladıysa (seq değişti) yapılmaz
func _turn_later(point: Vector3, delay: float, secs: float, seq: int) -> void:
	await get_tree().create_timer(delay, false).timeout
	if seq == _look_seq and phase == "medusa":
		await _turn_to(point, secs)


## Görüş açısını yumuşakça değiştirir (Medusa'da telefonun yakınlaştırması)
func _zoom(fov: float, secs: float) -> void:
	var tw := create_tween()
	tw.tween_property(player.camera, "fov", fov, 0.05 if GameState.autotest and not GameState.pace else secs).set_trans(Tween.TRANS_SINE)


## Bakışı yumuşakça bir noktaya çevirir (ani dönüş yok; denetim en çok secs saniye alınır)
func _turn_to(point: Vector3, secs: float) -> void:
	var was := player.frozen
	player.frozen = true
	var to := point - player.camera.global_position
	var yaw := atan2(-to.x, -to.z)
	var pitch := atan2(to.y, Vector2(to.x, to.z).length())
	var y0 := player.rotation.y
	var yaw1 := y0 + wrapf(yaw - y0, -PI, PI)
	var tw := create_tween().set_parallel()
	var d := 0.05 if GameState.autotest else secs
	tw.tween_property(player, "rotation:y", yaw1, d).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player.camera, "rotation:x", pitch, d).set_trans(Tween.TRANS_SINE)
	await tw.finished
	player.frozen = was


## Çıkış: Medusa sütunlarının güneyindeki tonoz gözünde Yakovos'un kuyusu. Sudan tonoza ip merdiven, bacada demir
## basamaklar; yukarıda kilerin ışığı ve açık kapıdan gün ışığı. Tırmanış görünür (kararma yok), kilerde replik, sonra
## kısa kararma ile avlu.
func _climb() -> void:
	phase = "exit"
	var goal: Vector3 = cis.get("exit_well")
	cis.call("cellar_on", true, false)
	var cabuk := GameState.autotest and not GameState.pace
	player.frozen = false
	# Yakovos kuyudan sarkan ipi çeker, merdiven açılır (yukarıda kimse yokken kendiliğinden iniyordu)
	if is_instance_valid(_kuyu_cekme) and not cabuk:
		var ucu := _kuyu_cekme.position
		Stage.grip_hold(yakovos, null, [Vector3(goal.x + 0.3, CisternLevel.WATER_Y + 1.45, goal.z - 0.68)], 1.7, 0.22)
		await get_tree().create_timer(0.7, false).timeout
		create_tween().tween_property(_kuyu_cekme, "position", ucu - Vector3(0, 0.3, 0), 0.25)
		Audio.sfx("ip_ger", -1.5, 1.04)
	cis.call("ladder_down", 0.0 if cabuk else 1.2)
	if not cabuk:
		await get_tree().create_timer(1.2, false).timeout
	var rungs := Props.interactable(cis, "rungs", Vector3(1.4, 2.4, 1.4), goal + Vector3(0, 1.2, 0))
	rungs.name = "Rungs"
	if _sun_light:
		_sun_light.visible = false          # ışık bütçesi: kilerin ışığı yanar, yarığın ışığı söner (uzakta kaldı)
	hud.set_objective(tr("UI_OBJ44_MERDIVEN"), goal + Vector3(0, 2.0, 0))
	player.odak_yenile()
	player.frozen = false
	if GameState.autotest:
		_on_interact("rungs")
	while phase == "exit":
		await get_tree().process_frame
	phase = "climb"
	rungs.queue_free()
	if is_instance_valid(_isik):
		_isik.visible = false
	hud.set_objective("")
	hud.set_prompt("")
	meter.enabled = false
	player.pinned = false
	player.frozen = true
	var crown := CisternLevel.IMPOST_Y + CisternLevel.VAULT_H
	var floor_y := crown + 4.6
	player.eye_height = Player.EYE
	player.global_position = Vector3(goal.x, CisternLevel.WATER_Y + 0.25, goal.z + 0.12)
	player.rotation.y = 0.0            # merdiven kuzey yüzde: ona dönük
	player.camera.rotation.x = deg_to_rad(52.0)
	if is_instance_valid(_tel):
		_tel.visible = false
	# Fener cebe: bacanın taşına 0,5 m'den vuran spot ekranda dev bir "yumurta" ışık lekesi yapıyordu (denetim 2, D3).
	# Bacayı yukarıdaki kilerin ışığı ve tavandaki ağızdan inen ışık kartı aydınlatır; basamaklar paslı demir, açık renk.
	_light_off()
	# Kilerde durulacak yer ve bakış: kuzeydoğudan güneybatıya; sağda raflar ve turşu küpleri, ortada kuyu bileziği ve
	# fıçı, solda içeri açılmış kapıdan avlunun ışığı (denetim 2, D2: eskiden düz duvara ve beyaz kapıya bakılıyordu)
	var stand := Vector3(goal.x + 1.3, floor_y, goal.z - 0.9)
	var look_dir := Vector3(-0.78, 0.0, 0.63).normalized()
	var stand_yaw := atan2(-look_dir.x, -look_dir.z)
	if not GameState.autotest:
		await _kuyudan_cik(floor_y, stand_yaw)
	elif GameState.pace:
		var tw := create_tween()
		tw.tween_property(player, "global_position:y", floor_y + 0.05, CLIMB_SECS).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(player.camera, "rotation:x", deg_to_rad(20.0), CLIMB_SECS * 0.3).set_delay(CLIMB_SECS * 0.5)
		# Ağızdan çıkarken bakış kilerin içine açılır (raflar, fıçı, kapı: denetim 3 k22 kadrajı); bileziğin içine ve
		# tavana değil
		tw.parallel().tween_property(player.camera, "rotation:x", deg_to_rad(-8.0), CLIMB_SECS * 0.2).set_delay(CLIMB_SECS * 0.8).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(player, "rotation:y", stand_yaw, CLIMB_SECS * 0.25).set_delay(CLIMB_SECS * 0.75).set_trans(Tween.TRANS_SINE)
		for k in int(CLIMB_SECS / 0.45):
			get_tree().create_timer(0.45 * k, false).timeout.connect(Audio.sfx.bind("footstep_stone_%d" % (k % 4 + 1), -10.0, 0.8))
		get_tree().create_timer(CLIMB_SECS * 0.6, false).timeout.connect(cis.call.bind("cellar_on", true, true))
		await tw.finished
	if not cabuk:
		# Kilerin ağzından çıkar, bileziğin yanına basar, kileri görür
		var tw2 := create_tween().set_parallel()
		tw2.tween_property(player, "global_position", stand, 1.0).set_trans(Tween.TRANS_SINE)
		tw2.tween_property(player, "rotation:y", stand_yaw, 1.0).set_trans(Tween.TRANS_SINE)
		tw2.tween_property(player.camera, "rotation:x", deg_to_rad(-13.0), 1.0)
		await tw2.finished
	else:
		cis.call("cellar_on", true, true)
		player.global_position = stand
		player.rotation.y = stand_yaw
		player.camera.rotation.x = deg_to_rad(-13.0)
	# Kilerden kendi çıkar: söz sürerken açık kapıya yürür
	phase = "kiler"
	player.gravity_on = true
	player.fall_guard = false
	player.speed_mult = 0.75
	var kapi := Vector3(goal.x, floor_y, goal.z + 1.55)
	hud.set_objective(tr("UI_OBJ44_DOOR"), kapi + Vector3(0, 1.4, 0))
	player.frozen = false
	# Nihat'ın sözü telsizden, avluya çıkarken (kilerin açık kapısında on beş saniye bekleniyordu)
	hud.say_chain([["SPK_TOLGA", "D44B_T_CLIMB"], ["SPK_NIHAT", "D44B_N_MEDUSA"]])
	if GameState.autotest:
		player.global_position = kapi + Vector3(0, 0.05, -0.3)
	# Söz sürerken kilerde serbesttir, kapının ağzından avluya bakar (kapıya varınca donup rafa bakarak on beş saniye dinliyordu)
	# Son söz başlayınca kapı geçilir, söz yolda sürer (kapının ağzında on saniye bekleniyordu). Sınır, yer işaretinin
	# gizlendiği 1,2 m'den büyüktür: kapının ağzında duran oyuncu işaretsiz ve sonuçsuz kalmasın
	while _flat(player.global_position - kapi) > 1.25 or (hud.chain_busy() and not str(hud.simdiki.get("anahtar", "")) in ["D44B_T_CLIMB", "D44B_N_MEDUSA"]):
		await get_tree().process_frame
		if player.global_position.y < floor_y - 0.7:      # kuyunun ağzına atladıysa
			player.global_position = stand + Vector3(0, 0.05, 0)
			player.velocity = Vector3.ZERO
	hud.set_objective("")
	player.frozen = true
	player.speed_mult = 1.0
	await hud.fade_to(1.0, 0.5)


## Kuyuyu oyuncu tırmanır (W; eller sırayla basamakta), söz bu sırada sürer. Kendi kendine altı saniyede yükseliyor, sonra kilerin
## kapısında sözün bitmesi bekleniyordu. Ağza bir adım kala bileziği aşar, bakış kilere açılır
func _kuyudan_cik(floor_y: float, yaw: float) -> void:
	var bitis := floor_y - CIKIS_PAYI - CisternLevel.MERDIVEN_DIP
	var m: Ladder = cis.call("kuyu_merdiveni", bitis + 1.0)
	player.gravity_on = true
	player.floating = false
	player.camera.rotation.x = deg_to_rad(38.0)
	player._ladder_t = 0.0
	player.ladder = m
	player.frozen = false
	hud.set_objective(GameState.tr_pad("UI_OBJ44B_CIK"))
	var t := 0.0
	var isikli := false
	while t < bitis:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if get_tree().paused:
			continue
		if player.ladder != m:      # Boşluk'la ya da dipte S ile bırakan suya düşmez, basamağında kalır
			player.ladder = m
			player._ladder_t = t
		t = player._ladder_t
		if not isikli and t > bitis * 0.45:      # kilerin ışığı bacaya iner
			isikli = true
			cis.call("cellar_on", true, true)
	hud.set_objective("")
	player.frozen = true
	player.ladder = null
	player.gravity_on = false
	m.queue_free()
	var tw := create_tween().set_parallel()
	tw.tween_property(player, "global_position:y", floor_y + 0.05, 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player.camera, "rotation:x", deg_to_rad(-8.0), 0.9).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "rotation:y", player.rotation.y + angle_difference(player.rotation.y, yaw), 0.9).set_trans(Tween.TRANS_SINE)
	await tw.finished


## Avluya dönüş: Yakovos'un kilerinden çıkılır; Eudokia, komşular. Seçim: sırrı koru ya da ağzından kaçır.
func _yard_end() -> void:
	phase = "end"
	_light_off()
	_kart_isigi(false)
	if cis:
		remove_child(cis)
		cis.queue_free()
		cis = null
		for n: Variant in [boat, yboat]:      # Variant: silinmiş düğüm türlü diziye girmez, bütün diziyi düşürür
			if n and is_instance_valid(n):
				n.queue_free()
		boat = null
		yboat = null
		_sun_light = null
	player.gravity_on = true
	player.floating = false
	player.fall_guard = true
	player.eye_height = Player.EYE
	Audio.ambience("amb_city_day")
	Audio.voice_space("outdoor")
	Audio.music("byzantium_evening")
	_build_city()
	await get_tree().process_frame
	# Yakovos'un evi iki sokak ötede: sokaktan, avlu kapısından birlikte girerler (eskiden 100 m ötedeki kilerin kapısından
	# çıkıp Eudokia'nın evinin eşiğinde beliriyordu). Yakovos kovayı taşır, önden Eudokia'ya yürür; oyuncu ardından
	player.global_position = YARD + Vector3(0.45, 0, 5.4)
	player.face(WELL + Vector3(-1.6, 1.2, -0.4))
	# Doğal küme: Eudokia kuyunun solunda, komşular geride duvar dibinde ve kuyunun ardında; kuyunun çatkısı kimseyi örtmez
	eudokia.position = YARD + Vector3(-1.9, 0, 0.5)
	eudokia.look_target = player
	if kid:
		kid.position = YARD + Vector3(-2.85, 0, 0.1)
		kid.look_target = player
	yakovos = _make_yakovos()
	yakovos.position = YARD + Vector3(-0.35, 0, 4.3)
	yakovos.look_target = eudokia
	add_child(yakovos)
	neighbors.append(yakovos)
	_kova = _kova_kur(self, yakovos.position + Vector3(0, 1.0, 0))
	var kova := _kova
	(func() -> void: yakovos.hold_item(kova, false, false)).call_deferred()
	# İkinci komşu suya gelmiştir: testisi kucağında, Eudokia'nın ardında sırasını bekler (duvar dibinde boş duruyordu)
	var tw_spots := [YARD + Vector3(1.75, 0, -0.9), YARD + Vector3(-1.3, 0, -0.8)]
	for k in 2:
		var n := Person.new({"coat": [Color("6a5040"), Color("5a6a7a")][k], "pants": Color("3a3028"), "hat": "none" if k == 0 else "hood",
			"beard": k == 0, "mustache": true, "hair": Color("3a2a1e")})
		n.set_meta("spk", "SPK_TOWNSMAN")
		n.position = tw_spots[k]
		n.look_target = eudokia
		add_child(n)
		neighbors.append(n)
		_yard_tw.append(n)
	var testi := Node3D.new()
	add_child(testi)
	Mutfak.esya(testi, "esya/el/esya_testi", Vector3(0, -0.2, 0), Vector3(0.24, 0.4, 0.24))
	(func() -> void: _yard_tw[1].hold_item(testi, false, false)).call_deferred()
	Mutfak.esya(yard, "esya/el/esya_testi", YARD + Vector3(-0.95, 0.04, -1.0), Vector3(0.24, 0.4, 0.24), 50.0)
	await hud.card([[tr("UI_CH44_PLACE"), 30, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	await hud.fade_to(0.0, 0.8)
	player.frozen = false
	_capture_mouse()
	_olu_telefon_cebe()
	var vardi := [false]      # işaret sokakta avlu kapısını, içeride Eudokia'yı gösterir (duvarın içinden geçiriyordu)
	Uzak.yolla(hud, player, eudokia, tr("UI_OBJ44_RETURN"), [AVLU_KAPISI, AVLU_ICI], func() -> bool: return not vardi[0])
	# Eudokia'nın soluna geçer: oyuncunun önünde durup onu sırtıyla örtüyordu
	Stage.walk_on_ground(yakovos, YARD + Vector3(-2.95, 0, 1.55), func(_x: float, _z: float) -> float: return 0.0, 1.3, eudokia.position)
	await _yaklas(eudokia, 3.1)
	vardi[0] = true
	hud.set_objective("")
	while hud.chain_busy():      # kilerde başlayan söz bitsin
		await get_tree().process_frame
	_olu_telefon_cebe()
	_bakis = BakisYardimi.kur(self, player)      # serbest dinleyen oyuncunun bakışı konuşana kayar (konuşan kadrajın dışındaydı)
	# Konuşma boyunca bakış konuşana döner (seçim gelene dek)
	player.frozen = GameState.autotest      # seçime dek avluda serbest dinler (on sekiz saniye donuktu)
	eudokia.talking = true
	_heed(eudokia)
	var yanda := {"konusan": eudokia, "menzil": 8.0}
	Uzak.izle(hud, player, eudokia, tr("UI_OBJ44_EUDOKIA"), 8.0, func() -> bool: return not player.frozen)
	await hud.soz_akisi([["SPK_EUDOKIA", "D44B_E_BACK"]], yanda)
	eudokia.talking = false
	_heed(yakovos)
	# "Kovan, Eudokia": kova elden ele geçer
	var devir := func() -> void:
		await get_tree().create_timer(0.8, false).timeout
		if is_instance_valid(kova) and is_instance_valid(eudokia) and is_instance_valid(yakovos):
			var g := kova.global_position
			kova.get_parent().remove_child(kova)
			yakovos.release_item()
			eudokia.receive_item(kova, g, false, false)
	devir.call()
	await hud.soz_akisi([["SPK_YAKOVOS", "D44B_Y_BUCKET_KID" if _kid_on else "D44B_Y_BUCKET"]], yanda)
	if _kid_on:
		_heed(kid)
		var at := kova.get_node_or_null("TahtaAt") as Node3D
		if at:      # atı kovadan alır, göğsüne basar
			at.get_parent().remove_child(at)
			at.transform = Transform3D.IDENTITY
			var tut := Node3D.new()
			add_child(tut)
			tut.add_child(at)
			at.position = Vector3(0, -0.06, 0.02)
			at.rotation.y = PI * 0.5
			kid.hold_item(tut, false, false)
		await hud.soz_akisi([["SPK_KID", "D44B_K_HORSE"]], yanda)
	_heed(_yard_tw[0])
	await hud.soz_akisi([["SPK_TOWNSMAN", "D44B_TW_DJINN"]], yanda)
	player.frozen = true
	_bakis.queue_free()
	_bakis = null
	_heed(player)
	var pick := 1 if GameState.autotest and GameState.autotest_variant == "blab" else 0
	var c := await hud.choose(["UI_CH44_KEEP", "UI_CH44_BLAB"], 0.0, pick)
	if c == 1:
		_outcome = "44.2"
		GameState.paradox += 5
		await hud.say("SPK_TOLGA", "D44B_T_BLAB")
		player.frozen = false      # gerisini avluda iş görürken dinler
		_ipi_coz_isi()
		await hud.soz_akisi([["SPK_TOWNSMAN", "D44B_TW_LAUGH"], ["SPK_EUDOKIA", "D44B_E_BLAB"], ["SPK_YAKOVOS", "D44B_Y_BLAB"], ["SPK_NIHAT", "D44B_N_BLAB"]], {"is": true})
	else:
		_outcome = "44.1"
		await hud.say("SPK_TOLGA", "D44B_T_KEEP")
		player.frozen = false
		_ipi_coz_isi()
		await hud.soz_akisi([["SPK_EUDOKIA", "D44B_E_KEEP"], ["SPK_YAKOVOS", "D44B_Y_KEEP"], ["SPK_NIHAT", "D44B_N_KEEP"]], {"is": true})
	await hud.soz_akisi([["SPK_TOLGA", "D44B_T_END"]], {"is": true})
	while not _ip_verildi:
		await get_tree().process_frame
	hud.set_prompt("")
	hud.set_objective("")
	GameState.flags["cistern_rescued"] = rescued
	Siege.record(44, _photo, "SIEGE_NOTE_44_%s" % _outcome.split(".")[1])


var _yard_tw: Array[Person] = []
var _ip_verildi := false


## Son iş: çürük ipin makaradaki ucunu çözer, örnek olsun diye Yakovos'a verir ("yeni ipi Yakovos örecek"). Sözler bu
## sırada akar (kapanışta yarım dakika ayakta söz dinleniyordu)
func _ipi_coz_isi() -> void:
	var bag := WELL + Vector3(-0.68, 1.12, 0.08)      # ipin dikmeye dolanan ucu (KuyuAgzi.makara)
	hud.set_objective(tr("UI_OBJ44_IPCOZ"), bag)
	await Uzak.e_bekle(hud, player, func() -> Vector3: return bag, 1.35, tr("UI_PROMPT44_IPCOZ"))
	hud.set_objective("")
	var hizli := GameState.autotest and not GameState.pace
	player.frozen = true
	Stage.oyuncu_don(player, bag, 0.3, 0.3)
	player.reach_grab(bag)
	for i in 2:
		Audio.sfx("ip_sur", -1.0, lerpf(1.0, 1.1 + 0.15 * i, 0.35))
		await get_tree().create_timer(0.05 if hizli else 0.45, false).timeout
	_makara_ipsiz()
	player.release_grab()
	player.show_prop("ip_kangali", 600.0)
	var el := player._prop_item as Node3D
	if is_instance_valid(el):
		_kangal(el)
		el.set_meta("tutus_sap", [Vector3(-0.09, 0.01, 0), Vector3.UP])
	player.hand_tuck = true      # boş sağ el kadrajdan iner
	player.frozen = GameState.autotest
	yakovos.look_target = player
	hud.set_objective(tr("UI_OBJ44_IPVER"), yakovos, 1.9)
	await Uzak.e_bekle(hud, player, func() -> Vector3: return yakovos.global_position, 1.9, tr("UI_PROMPT44_IPVER"))
	hud.set_objective("")
	player.hand_tuck = false
	var ip := Node3D.new()
	_kangal(ip)
	await Handover.pass_to(self, player, yakovos, ip)
	yakovos.emote("nod")
	_ip_verildi = true


## Makaradan ip tümden alınır: ip, ağın en son örülen parçasıdır ve ağza dek indiği için ilk alçak noktası onun başıdır
func _makara_ipsiz() -> void:
	for n: Variant in [_kuyu_ip, _ip_uc]:      # Variant: silinmiş düğüm türlü diziye girmez, bütün diziyi düşürür
		if is_instance_valid(n):
			n.visible = false
	var mak := _yard_well.get_node_or_null("Makara") as MeshInstance3D
	if mak == null:
		return
	var a := mak.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var bas := v.size()
	for i in v.size():
		if v[i].y < 1.0:
			bas = i
			break
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var kalan := PackedInt32Array()
	for i in range(0, ix.size() - 2, 3):
		if ix[i] < bas and ix[i + 1] < bas and ix[i + 2] < bas:
			for j in 3:
				kalan.append(ix[i + j])
	a[Mesh.ARRAY_INDEX] = kalan
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, mak.mesh.surface_get_material(0))
	mak.mesh = m


## Küçük ip kangalı (elde dik durur): oyunun halat modeli, kuyu ipi boyunda
func _kangal(kok: Node3D) -> void:
	var m := Node3D.new()
	kok.add_child(m)
	m.scale = Vector3.ONE * 0.5
	if EsyaModel.k38_el(m, "halat_kangali") != null:
		return
	m.free()
	for k in 3:
		Stage.rope_wrap(kok, Vector3(0, 0, -0.012 + 0.012 * k), 0.075 - 0.004 * k, -0.012, 0.012, 2.0, 0.0125, Color("a48a60"), k * 1.9).rotation_degrees.x = 90.0


## Pili biten telefon konuşurken elde durmaz: cebe iner (oyuncu isterse yine çıkarır, camı kapkaradır)
func _olu_telefon_cebe() -> void:
	if battery <= 0.0 and player.held_item() == "phone" and player._hand_shown:
		player.select_item(0, false)
		player.show_remote(false)


var _bakis: Node      # avluda söz sürerken konuşana bakış (BakisYardimi)

## Avluda dinleyenler konuşana döner (konuşan Tolga'ya bakar)
func _heed(who: Node3D) -> void:
	if _bakis != null and who != player:
		_bakis.call("bak", who, {"cerceve": yakovos if who == eudokia else eudokia})
	for n in neighbors:
		if is_instance_valid(n) and n is Person:
			(n as Person).look_target = player if n == who else who


# ================================================================ kayıklar

func _build_boats() -> void:
	var fw: Vector3 = cis.get("fall_well")
	boat = _skiff(Color("4a3422"))
	add_child(boat)
	# Düşüş kuyusunun ~11 m batısında, burnundan sütuna bağlı: ip sütunun gövdesine dolanır, pruvaya iner (eskiden pruvadan
	# boşluğa uzanan düz bir çubuktu ve kayık çözülmeden yola çıkıyordu)
	var tie := CisternLevel.column(KAYIK_SUTUN.x, KAYIK_SUTUN.y)
	_boat_yaw = PI * 0.5
	_boat_place(Vector3(tie.x + 1.9, 0, tie.z + 1.15), _boat_yaw)
	var sarim := Stage.rope_wrap(cis, Vector3(tie.x, 0, tie.z), CisternLevel.SHAFT_R + 0.02, CisternLevel.WATER_Y + 0.62, CisternLevel.WATER_Y + 0.78, 3.0, 0.016, Color("9a835e"), PI * 0.5)
	_bag_uc = boat.to_global(IP_YERI)
	_bag = Stage.rope(cis, sarim.get_meta("end"), _bag_uc, 0.1, 0.016, Color("9a835e"))
	Props.interactable(boat, "boat", Vector3(1.6, 1.4, 3.6), Vector3(0, 0.5, 0))
	var l := OarGrip.make_oar(boat, Vector3(-0.62, 0.62, 0.05), -1.0, 0.55, 1.5, 0.03, Vector2(0.42, 0.15), 0.12)
	var r := OarGrip.make_oar(boat, Vector3(0.62, 0.62, 0.05), 1.0, 0.55, 1.5, 0.03, Vector2(0.42, 0.15), 0.12)
	_oars = [l, r]
	_bilge_mesh = boat.get_node("Bilge") as MeshInstance3D
	_my_grip = OarGrip.phantom(boat, Transform3D(Basis(), SEAT + Vector3(0, 0, 0.0)), [[l, "auto"], [r, "auto"]], CisternLevel.WATER_Y, true)
	# Yakovos: batıda, uzakta, kayığında meşale ve zıpkın
	yboat = _skiff(Color("3a2a1c"))
	add_child(yboat)
	var yat := CisternLevel.bay(YAKOVOS_BAY.x, YAKOVOS_BAY.y)
	yboat.global_position = Vector3(yat.x, CisternLevel.WATER_Y - 0.12, yat.z)
	yboat.rotation.y = -PI * 0.3
	yboat.visible = false
	_torch_flame = Node3D.new()
	yboat.add_child(_torch_flame)
	_torch_flame.position = Vector3(0.35, 1.7, -1.2)
	_mesale_sirik(yboat, Vector3(0.35, 0.35, -1.2), 1.4)
	# Alev sarılı başın ortasından çıkar, sırığın dibinden değil (iki dil sırığın yanından aşağı sarkıyordu)
	Mutfak.ates_kume(_torch_flame, -0.06, 0.085, 0.46, 1.5)
	Flame.glow(_torch_flame, Vector3(0, 0.2, 0), 1.3, 0.5, Color("ffd890"), Color("ff7a20"))
	_torch_light = OmniLight3D.new()
	_torch_light.light_color = Color("ff9a40")
	_torch_light.light_energy = 2.4
	_torch_light.omni_range = 13.0
	_torch_light.shadow_enabled = false
	_torch_light.position = Vector3(0, 0.2, 0)
	_torch_light.visible = false
	_torch_flame.add_child(_torch_light)
	yakovos = _make_yakovos()
	yboat.add_child(yakovos)
	_place_yakovos()
	yakovos.equip("spear")
	# Eudokia'nın kovası baştan beri onun kayığında, kıç oturağında (Marco'nun atı içinde)
	_kova = _kova_kur(yboat, Vector3(-0.12, 0.81, 1.2))


## Kayık meşalesi: yontma sırık, başında demir kollar arasında ziftli bez sargı (ucu yanık), dibi oturağa bağlı
func _mesale_sirik(kok: Node3D, dip: Vector3, boy: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_hcyl(st, dip, 0.032, boy, Color("5a3a22"), 10, 0.027)
	var bas := dip + Vector3(0, boy, 0)
	for k in 7:      # sargı: üst üste binen kalın bez halkaları, yukarı doğru kömürleşir
		var t := k / 6.0
		_hcyl(st, bas + Vector3(sin(k * 2.4) * 0.006, -0.16 + k * 0.036, cos(k * 2.4) * 0.006), 0.062 + 0.012 * sin(PI * (t * 0.8 + 0.15)), 0.044, Color("6a5236").lerp(Color("16100c"), smoothstep(0.1, 0.75, t)), 12, 0.056 + 0.012 * sin(PI * (t * 0.8 + 0.2)))
	for k in 3:
		var a := TAU * k / 3.0
		_hbox(st, bas + Vector3(cos(a) * 0.076, -0.08, sin(a) * 0.076), Vector3(0.012, 0.24, 0.012), Color("26211d"))
	_hcyl(st, bas + Vector3(0, -0.19, 0), 0.05, 0.03, Color("26211d"), 12)
	for k in 3:      # oturağa kendir bağ
		_hcyl(st, dip + Vector3(0, 0.03 + k * 0.022, 0), 0.043, 0.02, Color("9a835e"), 10)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.9
	mi.material_override = m
	mi.name = "MesaleSirik"
	kok.add_child(mi)


func _make_yakovos() -> Person:
	var y := Person.new({"coat": Color("5a4a38"), "pants": Color("3a3028"), "hat": "hood", "beard": true, "mustache": true,
		"hair": Color("8a8478"), "skin": Color("d8a888")})
	y.set_meta("spk", "SPK_YAKOVOS")
	return y


func _place_yakovos() -> void:
	if yakovos.get_parent() != yboat:
		return
	yakovos.position = Vector3(-0.1, 0.35, 0.6)
	yakovos.set_meta("no_ground", true)
	yakovos.set_meta("no_yield", true)


## Küçük sandal: bordası kavisli, iki ucu sivri gövde (bindirme kaplama: her sıra tahta ayrı tonda), içinde eğri
## kaburgalar, küpeşte, üç oturak, küpeştede ıskarmozlar, kıçta kova ve pruvada yığılı ağ (denetim 3: düz yüzeyli kama).
## Tek ağ (köşe rengi) + dipteki su. Ölçüler eski gövdeyle aynı (kürek yuvaları, oturak, meşale yerinde kalır).
func _skiff(col: Color) -> Node3D:
	var g := Node3D.new()
	var mi := MeshInstance3D.new()
	mi.mesh = _hull_mesh(col)
	if _govde_sh == null:
		_govde_sh = Shader.new()
		_govde_sh.code = GOVDE_KOD % CisternLevel.WATER_Y
	var m := ShaderMaterial.new()
	m.shader = _govde_sh
	mi.material_override = m
	mi.name = "Hull"
	g.add_child(mi)
	g.add_child(_su_izi())
	# Dipteki su: gövdenin dibine uyan yassı elips (isabette yükselir)
	var bilge := MeshInstance3D.new()
	var bst := SurfaceTool.new()
	bst.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in 16:
		var a0 := TAU * s / 16.0
		var a1 := TAU * (s + 1) / 16.0
		var p0 := Vector3(sin(a0) * 0.31, 0.01, cos(a0) * 1.2)
		var p1 := Vector3(sin(a1) * 0.31, 0.01, cos(a1) * 1.2)
		for v: Vector3 in [Vector3(0, 0.01, 0), p0, p1, p0, p1, p1 - Vector3(0, 0.02, 0), p0, p1 - Vector3(0, 0.02, 0), p0 - Vector3(0, 0.02, 0)]:
			bst.add_vertex(v)
	bst.generate_normals()
	bilge.mesh = bst.commit()
	bilge.position = Vector3(0, 0.08, 0)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color("2a3028")
	bm.roughness = 0.2
	bm.cull_mode = BaseMaterial3D.CULL_DISABLED
	bilge.material_override = bm
	bilge.name = "Bilge"
	g.add_child(bilge)
	return g


## Gövde tahtası: su çizgisinin üstü ıslak ve koyu, altı bulanık yeşile gömülür (duru suda omurga da aynı parlaklıkta
## görünüyor, kayık havada asılı duruyordu)
const GOVDE_KOD := """
shader_type spatial;
render_mode cull_disabled;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = %f - wp.y;
	vec3 c = COLOR.rgb;
	float islak = 1.0 - smoothstep(0.0, 0.07, -d);
	c *= 1.0 - 0.5 * islak;
	if (d > 0.0) { c = mix(c * vec3(0.5, 0.62, 0.55), vec3(0.018, 0.04, 0.034), smoothstep(0.0, 0.13, d)); }
	ALBEDO = c;
	ROUGHNESS = mix(0.85, 0.35, islak);
	SPECULAR = 0.3;
}
"""
static var _govde_sh: Shader
static var _su_izi_sh: Shader
static var _su_izi_mesh: ArrayMesh
const SU_BOY := 0.12           # su yüzünün kayık yerelindeki yüksekliği


## Kayığın su çizgisi: gövdeyi saran, dışa doğru sönen küçük halkalar; dibinde koyu temas gölgesi
static func _su_izi() -> MeshInstance3D:
	if _su_izi_sh == null:
		_su_izi_sh = Shader.new()
		_su_izi_sh.code = """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
void fragment() {
	float v = UV.y;
	float dal = sin(v * 26.0 - TIME * 1.7 + sin(UV.x * 9.0 + TIME * 0.6) * 0.9);
	float halka = smoothstep(0.55, 1.0, dal) * (1.0 - v) * (1.0 - v);
	float kenar = 1.0 - smoothstep(0.0, 0.05, abs(v - 0.05));
	float golge = 1.0 - smoothstep(0.0, 0.3, v);
	float acik = clamp(halka * 0.75 + kenar * 0.8, 0.0, 1.0);
	ALBEDO = mix(vec3(0.0, 0.01, 0.015), vec3(0.5, 0.58, 0.58), acik);      // halkalarla aynı ton
	ALPHA = clamp(max(acik * 0.55, golge * 0.6), 0.0, 0.8);
}
"""
		# Çevre: gövdenin su yüzündeki kesiti (pruvadan kıça sancak, kıçtan pruvaya iskele)
		var cev: Array[Vector2] = []
		for i in 25:
			var z := lerpf(-1.46, 1.31, i / 24.0)
			cev.append(Vector2(_kesit_yari(z, SU_BOY), z))
		for i in range(23, 0, -1):
			cev.append(Vector2(-cev[i].x, cev[i].y))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var n := cev.size()
		for i in n + 1:
			var c := cev[i % n]
			var tg := (cev[(i + 1) % n] - cev[(i + n - 1) % n]).normalized()
			var dis := Vector2(-tg.y, tg.x)
			if dis.dot(c - Vector2(0, clampf(c.y, -1.0, 0.9))) < 0.0:
				dis = -dis
			for k in 2:
				var q := c - dis * 0.02 if k == 0 else c + dis * 0.42
				st.set_uv(Vector2(float(i) / n * 6.0, float(k)))
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(q.x, 0.0, q.y))
		for i in n:
			for v: int in [i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 2, i * 2 + 1, i * 2 + 3]:
				st.add_index(v)
		_su_izi_mesh = st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "SuIzi"
	mi.mesh = _su_izi_mesh
	var m := ShaderMaterial.new()
	m.shader = _su_izi_sh
	m.render_priority = 1
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = Vector3(0, SU_BOY + 0.012, 0)
	return mi


## Gövdenin z kesitinde, y yüksekliğindeki yarı genişliği (_hull_mesh'in kesiti)
static func _kesit_yari(z: float, y: float) -> float:
	var u := (z + 0.075) / 1.825
	var w := 0.66 * pow(maxf(0.0, 1.0 - u * u), 0.55) + 0.03
	var top := 0.6 + 0.14 * u * u
	var bot := -0.05 + 0.42 * pow(absf(u), 3.0)
	var c := 1.0 - (y - bot) / (top - bot)
	return 0.0 if c >= 1.0 else w * sqrt(maxf(0.0, 1.0 - c * c))


## Kayık baş kıç vurup yükselirken su çizgisi su yüzünde kalır
func _su_izleri() -> void:
	for b: Variant in [boat, yboat]:      # Variant: silinmiş düğüm türlü diziye girmez, bütün diziyi düşürür
		if is_instance_valid(b) and b.has_node("SuIzi"):
			(b.get_node("SuIzi") as Node3D).global_transform = Transform3D(Basis(Vector3.UP, b.global_rotation.y),
				Vector3(b.global_position.x, CisternLevel.WATER_Y + 0.012, b.global_position.z))


static var _hulls := {}


static func _hull_mesh(col: Color) -> Mesh:
	var key := col.to_html()
	if _hulls.has(key):
		return _hulls[key]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ns := 16          # boy istasyonları
	var nr := 10          # kesit dilimleri (sancak küpeşteden iskele küpeşteye)
	var z0 := -1.9
	var z1 := 1.75
	var sec := func(z: float, s: float, inset: float) -> Vector3:
		var u := (z - (z0 + z1) * 0.5) / ((z1 - z0) * 0.5)
		var w := 0.66 * pow(maxf(0.0, 1.0 - u * u), 0.55) + 0.03
		var top := 0.6 + 0.14 * u * u
		var bot := -0.05 + 0.42 * pow(absf(u), 3.0)
		var a := s * PI * 0.5
		var x := (w - inset) * sin(a)
		var y := bot + inset + (top - bot - inset) * (1.0 - cos(a))
		return Vector3(x, minf(y, top), z)
	var strake := [col, col.lightened(0.08), col.darkened(0.06), col.lightened(0.03), col.darkened(0.1)]
	# Dış ve iç kaplama
	for side in 2:
		var inset := 0.0 if side == 0 else 0.035
		for i in ns:
			var za := lerpf(z0, z1, float(i) / ns)
			var zb := lerpf(z0, z1, float(i + 1) / ns)
			for j in nr:
				var sa := float(j) / nr * 2.0 - 1.0
				var sb := float(j + 1) / nr * 2.0 - 1.0
				var q := [sec.call(za, sa, inset), sec.call(zb, sa, inset), sec.call(zb, sb, inset), sec.call(za, sb, inset)]
				var cc: Color = strake[absi(j - nr / 2) % strake.size()]
				if side == 1:
					cc = cc.darkened(0.18)
				# Bindirme: her tahta sırasının alt kenarı hafif koyu
				for k: int in ([0, 2, 1, 0, 3, 2] if side == 0 else [0, 1, 2, 0, 2, 3]):
					var edge := (k == 0 or k == 1)
					st.set_color(cc.darkened(0.12) if edge and side == 0 else cc)
					st.add_vertex(q[k])
	# Küpeşte: dış ve iç kaplamanın üst kenarını kapatan kalın kenar
	var rail := col.lightened(0.18)
	for sgn: float in [-1.0, 1.0]:
		for i in ns:
			var za := lerpf(z0, z1, float(i) / ns)
			var zb := lerpf(z0, z1, float(i + 1) / ns)
			var oa: Vector3 = sec.call(za, sgn, 0.0)
			var ob: Vector3 = sec.call(zb, sgn, 0.0)
			var ia: Vector3 = sec.call(za, sgn, 0.05)
			var ib: Vector3 = sec.call(zb, sgn, 0.05)
			var up := Vector3(0, 0.035, 0)
			for tri: Array in [[oa + up, ob + up, ib + up], [oa + up, ib + up, ia + up], [oa, ob, ob + up], [oa, ob + up, oa + up]]:
				for v: Vector3 in tri:
					st.set_color(rail)
					st.add_vertex(v)
	# Kaburgalar: içte, her iki istasyonda bir eğri şerit
	var rib := col.darkened(0.3)
	for i in range(2, ns - 1, 2):
		var z := lerpf(z0, z1, float(i) / ns)
		for j in nr:
			var sa := float(j) / nr * 2.0 - 1.0
			var sb := float(j + 1) / nr * 2.0 - 1.0
			var a: Vector3 = sec.call(z, sa, 0.06)
			var b: Vector3 = sec.call(z, sb, 0.06)
			var d := Vector3(0, 0, 0.025)
			for tri: Array in [[a - d, b - d, b + d], [a - d, b + d, a + d]]:
				for v: Vector3 in tri:
					st.set_color(rib)
					st.add_vertex(v)
	# Farş tahtaları: su yüzünün az üstünde (dipten sarnıcın suyu görünüyordu, sandal dipsiz duruyordu)
	var fy := 0.165
	var yari := func(z: float) -> float:
		var u := (z - (z0 + z1) * 0.5) / ((z1 - z0) * 0.5)
		var w := 0.66 * pow(maxf(0.0, 1.0 - u * u), 0.55) + 0.03
		var top := 0.6 + 0.14 * u * u
		var bot := -0.05 + 0.42 * pow(absf(u), 3.0)
		var c := 1.0 - (fy - bot - 0.035) / (top - bot - 0.035)
		return -1.0 if c >= 1.0 else (w - 0.035) * sqrt(1.0 - c * c)
	for i in ns:
		var za := lerpf(z0, z1, float(i) / ns)
		var zb := lerpf(z0, z1, float(i + 1) / ns)
		var ha: float = maxf(0.0, yari.call(za))
		var hb: float = maxf(0.0, yari.call(zb))
		if ha <= 0.0 and hb <= 0.0:
			continue
		for k in 5:
			var xa := (float(k) / 5.0 * 2.0 - 1.0)
			var xb := (float(k + 1) / 5.0 * 2.0 - 1.0)
			var bosluk := 0.012 if k < 4 else 0.0
			var tc := Color("7a5c3c").lerp(Color("5e452c"), fposmod(float(k) * 0.37, 1.0))
			for v: Vector3 in [Vector3(xa * ha, fy, za), Vector3(xa * hb, fy, zb), Vector3(xb * hb - bosluk, fy, zb),
					Vector3(xa * ha, fy, za), Vector3(xb * hb - bosluk, fy, zb), Vector3(xb * ha - bosluk, fy, za)]:
				st.set_color(tc)
				st.add_vertex(v)
	# Oturaklar (tahta), ıskarmozlar (küpeştede kürek yuvası: iki ahşap çivi), kova, ağ yığını
	var wood := Color("8a6a44")
	for z: float in [-0.9, 0.35, 1.2]:
		var hw: float = (sec.call(z, 1.0, 0.05) as Vector3).x
		_hbox(st, Vector3(0, 0.38, z), Vector3(hw * 2.0, 0.05, 0.24), wood)
	for sx: float in [-1.0, 1.0]:
		var rp: Vector3 = sec.call(0.05, sx, 0.0)
		for dz: float in [-0.07, 0.07]:
			_hcyl(st, Vector3(rp.x, rp.y + 0.03, dz + 0.05), 0.018, 0.14, Color("5a4028"), 6)
	# Kova ve ağ kaplamanın içinde: uçlarda gövde daralır, ikisi de dipten ve yandan dışarı çıkıyordu
	_hcyl(st, Vector3(0.23, fy, 0.63), 0.1, 0.22, Color("6a4a2c"), 10, 0.125)          # kova
	_hcyl(st, Vector3(0.23, fy + 0.22, 0.63), 0.13, 0.022, Color("3a3a3a"), 10)
	# Ağ: pruvada yumru yığın (koyu kahve, düğüm lekeli)
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	var nc := Vector3(0.0, fy + 0.005, -1.13)
	for b in 7:
		var o := nc + Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(0.0, 0.04), rng.randf_range(-0.09, 0.09))
		_hcyl(st, o, rng.randf_range(0.09, 0.13), rng.randf_range(0.06, 0.1), Color("4a4030").lerp(Color("6a5a40"), rng.randf()), 8, 0.05)
	st.generate_normals()
	var mesh := st.commit()
	_hulls[key] = mesh
	return mesh


static func _hbox(st: SurfaceTool, c: Vector3, s: Vector3, col: Color) -> void:
	var h := s * 0.5
	var v := [Vector3(-h.x, -h.y, -h.z), Vector3(h.x, -h.y, -h.z), Vector3(h.x, h.y, -h.z), Vector3(-h.x, h.y, -h.z),
		Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)]
	for f: Array in [[0, 3, 2, 1], [4, 5, 6, 7], [0, 4, 7, 3], [1, 2, 6, 5], [3, 7, 6, 2], [0, 1, 5, 4]]:
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_color(col)
			st.add_vertex(c + v[f[k]])


## Dik silindir / kesik koni (r alt, r2 üst; r2 < 0: aynı), üst kapaklı
static func _hcyl(st: SurfaceTool, c: Vector3, r: float, hgt: float, col: Color, n: int, r2 := -1.0) -> void:
	var rt := r if r2 < 0.0 else r2
	for s in n:
		var a0 := TAU * s / n
		var a1 := TAU * (s + 1) / n
		var p00 := c + Vector3(sin(a0) * r, 0, cos(a0) * r)
		var p01 := c + Vector3(sin(a1) * r, 0, cos(a1) * r)
		var p10 := c + Vector3(sin(a0) * rt, hgt, cos(a0) * rt)
		var p11 := c + Vector3(sin(a1) * rt, hgt, cos(a1) * rt)
		var top := c + Vector3(0, hgt, 0)
		for v: Vector3 in [p00, p01, p11, p00, p11, p10, p10, p11, top]:
			st.set_color(col)
			st.add_vertex(v)


func _boat_place(p: Vector3, yaw: float) -> void:
	_boat_yaw = yaw
	boat.global_position = Vector3(p.x, CisternLevel.WATER_Y - 0.12 + sin(_t * 1.3) * 0.02 - 0.03 * _bilge + _roll * 0.9 * sin(_t * 4.2), p.z)
	# Yalpa: atışın dalgası, düşen parça (sönümlü salınım). Yan yatma (z) küçük tutulur: kürekler (ortak OarGrip)
	# dünya ekseninde durur, kayık 2°'den çok yan yatınca kürek mili borda tahtasının içinden geçiyor ve borda kameranın
	# önüne dev bir levha gibi kalkıyordu (denetim 2, D7). Sarsıntı baş-kıç salınımı ve dikey çalkantı olarak verilir.
	boat.rotation = Vector3(sin(_t * 0.9) * 0.01 + _roll * 0.7 * sin(_t * 5.0), yaw, sin(_t * 1.1) * 0.008 + minf(_roll, 0.02) * sin(_t * 4.2))


func _seat_player() -> void:
	player.global_position = boat.to_global(SEAT) - Vector3(0, 0.0, 0)


## Yol: tonoz gözlerinin ortasından geçen koridorlar (sütunlar köşelerde). Önce z koridorunda hedefin satırına, sonra x.
func _plan(from: Vector3, to: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var bx0 := clampi(int(floor((from.x + CisternLevel.HALF_X) / CisternLevel.SX)), 0, CisternLevel.NX)
	var bz0 := clampi(int(floor((from.z + CisternLevel.HALF_Z) / CisternLevel.SZ)), 0, CisternLevel.NZ)
	var bx1 := clampi(int(floor((to.x + CisternLevel.HALF_X) / CisternLevel.SX)), 0, CisternLevel.NX)
	var bz1 := clampi(int(floor((to.z + CisternLevel.HALF_Z) / CisternLevel.SZ)), 0, CisternLevel.NZ)
	out.append(CisternLevel.bay(bx0, bz0))
	out.append(CisternLevel.bay(bx0, bz1))
	out.append(CisternLevel.bay(bx1, bz1))
	out.append(Vector3(to.x, CisternLevel.WATER_Y, to.z))
	return out


# ================================================================ kare kare

func _process(delta: float) -> void:
	_t += delta
	_roll = move_toward(_roll, 0.0, delta * 0.05)
	if GameState.autotest and cis:
		_light_probe -= delta
		if _light_probe <= 0.0:
			_light_probe = 0.25
			var n := 0
			for l: Node in find_children("*", "Light3D", true, false):
				# HUD'un SubViewport'larındaki ışıklar ayrı dünyada: sahneyi aydınlatmaz, sayılmaz
				if (l is OmniLight3D or l is SpotLight3D) and (l as Light3D).is_visible_in_tree() and l.get_viewport() == get_viewport():
					n += 1
			if n > _max_lights:
				_max_lights = n
				_max_lights_at = phase
				var names: Array[String] = []
				for l: Node in find_children("*", "Light3D", true, false):
					if (l is OmniLight3D or l is SpotLight3D) and (l as Light3D).is_visible_in_tree() and l.get_viewport() == get_viewport():
						names.append(String(l.get_path()).get_slice("/", String(l.get_path()).get_slice_count("/") - 2) + "/" + l.name)
				print("LIGHTS44 %d %s %s" % [n, phase, ",".join(names)])
	if cis:
		cis.set("focus", player.global_position)
		_su_izleri()
		if phase == "medusa" and fmod(_t, 1.7) < delta:      # duran kayıkların dibinden yayılan küçük halkalar
			var hk: Node3D = yboat if fmod(_t, 3.4) < 1.7 else boat
			cis.call("ring", hk.to_global(Vector3(0, 0, -1.2)), 1.5, 2.6)
	_light_tick(delta)
	if boat == null or not is_instance_valid(boat):
		return
	if phase in ["row", "follow", "quake"] and meter.enabled:
		_row_tick(delta)
	elif phase in ["row", "follow", "quake", "yakovos", "kova", "medusa", "exit", "board", "untie", "untied", "awe", "swim", "dark", "karanlik"]:
		# Kürek bırakılınca kayık olduğu yerde donmaz, süzülüp durur
		_boat_speed = move_toward(_boat_speed, 0.0, delta * 1.5)
		var sz := boat.global_position + _fwd() * _boat_speed * delta
		if _boat_speed > 0.0 and phase != "medusa":
			for off: float in [-1.6, 0.0, 1.5]:
				sz += cis.call("push_out", sz - _fwd() * off, BOAT_R) as Vector3
			sz += _yk_carp(sz)
		_boat_place(sz, _boat_yaw)
	if _bag and _bag.visible:
		if not _bag_yanasma:
			_bag_uc = boat.to_global(IP_YERI)
		elif phase == "quake":
			_bag.visible = false
		if player.global_position.distance_squared_to(_bag_uc) < 900.0:
			Stage.rope_to(_bag, Stage.sag_points(_bag_kok(), _bag_uc, 0.1, 8))
	if player.pinned:
		_seat_player()
	if yboat and is_instance_valid(yboat):
		_yk_tick(delta)
	if phase == "quake":
		_quake_tick(delta)
	elif _bricks.size() > 0:
		_bricks_tick(delta)
	_animate_oars()


func _bag_kok() -> Vector3:
	var tie := CisternLevel.column(KAYIK_SUTUN.x, KAYIK_SUTUN.y)
	return Vector3(tie.x, CisternLevel.WATER_Y + 0.7, tie.z + CisternLevel.SHAFT_R + 0.02)


## Yakovos'un kayığı: suda salınır; önden giderken yolunu, sarsıntıda oyuncunun ardını izler, küreğini gerçekten çeker
func _yk_tick(delta: float) -> void:
	if not yboat.visible:
		return
	yboat.global_position.y = CisternLevel.WATER_Y - 0.12 + sin(_t * 1.1 + 1.7) * 0.02
	yboat.rotation.x = sin(_t * 0.8 + 0.6) * 0.01
	yboat.rotation.z = sin(_t * 1.0 + 2.0) * 0.01
	if phase == "follow" or _onde_surer:
		_yk_onde(delta)
	elif _yk_follow:
		var goal: Vector3 = cis.get("exit_well")
		var ara := _flat(boat.global_position - yboat.global_position)
		# Oyuncu önüne geçene dek yerinde bekler
		if ara < 4.4 and _flat(boat.global_position - goal) > _flat(yboat.global_position - goal) - 2.0:
			_yk_git(yboat.global_position, 0.0, delta)
		else:
			_yk_git(boat.global_position + boat.global_transform.basis.z * 4.2, clampf(ara * 0.5, 1.2, 4.0), delta)
			# Çok geride kaldıysa (çöküşün ardında) karanlıkta kendi yolunu bilir: engele takılmaz
			if ara < 9.0:
				var yf := -yboat.global_transform.basis.z
				for off: float in [-1.5, 0.0, 1.5]:
					yboat.global_position += cis.call("push_out", yboat.global_position - yf * off, BOAT_R) as Vector3


## Oyuncunun kayığı Yakovos'unkine çarparsa ikisi de itilir (dönen: oyuncunun payı)
func _yk_carp(p: Vector3) -> Vector3:
	if yboat == null or not yboat.visible or _yanasik:
		return Vector3.ZERO
	var it := _kayik_itme(p, _fwd(), yboat.global_position, -yboat.global_transform.basis.z)
	it.y = 0.0
	yboat.global_position -= it * 0.4
	return it * 0.6


func _animate_oars() -> void:
	if phase in ["medusa", "exit", "climb", "end"]:
		player.oar_hold(null)          # kürekler içeri alındı: taş yüzlere bakarken kadrajı kapatmasın
		return
	var rowing := meter.enabled and _t - _last_press < RowMeter.PERIOD * 1.3
	if _my_grip:
		_my_grip.phase = OarGrip.meter(meter.phase) if rowing else Rig.ROW_REST
	player.oar_hold(_my_grip if player.pinned else null)


## Kayık: kürek ritmi hız verir, A/D burnu çevirir; sütuna ya da duvara değen kayık durur (tok ses), oyuncunun bakışı
## kayıkla birlikte döner.
func _row_tick(delta: float) -> void:
	var bot := GameState.autotest
	var steer := 0.0
	var rowing := meter.enabled and _t - _last_press < RowMeter.PERIOD * 1.3
	if bot:
		steer = _bot_steer(delta)
		# dark: sarsıntıda bot kürek çekmez, süre dolar (Yakovos çeker)
		if GameState.autotest_variant == "dark" and phase == "quake":
			_bot_hold = 1.0
		if _bot_hold <= 0.0 and meter.enabled:
			_last_press = _t
			rowing = true
		else:
			rowing = false
	else:
		if not player.frozen and Input.is_action_just_pressed("jump") and meter.enabled:
			meter.press()
			_last_press = _t
		steer = Input.get_axis("move_right", "move_left") if meter.enabled and not player.frozen else 0.0
	_bot_hold = maxf(0.0, _bot_hold - delta)
	var target := (0.8 + 2.4 * meter.speed_factor()) if rowing else 0.0
	if bot and rowing:
		target = 2.6
	_agir_t = maxf(0.0, _agir_t - delta)
	target *= 1.0 - HIT_SLOW * _agir_t / HIT_SLOW_SECS
	_boat_speed = move_toward(_boat_speed, target, delta * (1.2 if rowing else 0.6))
	var turn := steer * delta * (0.9 + 0.25 * _boat_speed)
	_boat_yaw += turn
	if player.pinned:
		player.rotation.y += turn
	var fwd := -Vector3(sin(_boat_yaw), 0, cos(_boat_yaw))
	var p := boat.global_position + fwd * _boat_speed * delta
	# Dalga (atış) ve çöküşün suyu kayığı sürükler
	p += _wave * delta
	_wave = _wave.move_toward(Vector3.ZERO, delta * WAVE_PUSH * 0.6)
	if _current_t > 0.0:
		p += _current * delta * clampf(_current_t / CURRENT_SECS, 0.0, 1.0)
	# Çarpışma: pruva ve kıç noktaları
	var push := Vector3.ZERO
	var sag := Vector3(-fwd.z, 0, fwd.x)
	var don := 0.0
	for off: float in [-1.6, 0.0, 1.5]:
		var it := cis.call("push_out", p - fwd * off, BOAT_R) as Vector3
		push += it
		don += it.dot(sag) * signf(off) / 1.6      # sütuna değen burun yana savrulur, kayık sıyırıp geçer
	if push.length() > 0.001:
		p += push
		don = clampf(don, -1.1 * delta, 1.1 * delta)
		_boat_yaw += don
		if player.pinned:
			player.rotation.y += don
		if _boat_speed > 0.6 and _t - _carpma_t > 0.9:
			_carpma_t = _t
			bumps += 1
			Audio.sfx("tekne", -14.0, 1.14)
			cis.call("ring", p + fwd * 1.6, 0.6, 1.0)
			player.shake(0.08)
		# Kafadan çarpan durur, sıyıran yavaşlar (her değişte beşte bire iniyordu: kayık sütuna yapışıp kalıyordu)
		_boat_speed *= pow(0.2, delta * 7.0 * clampf(absf(push.normalized().dot(fwd)) + 0.12, 0.0, 1.0))
	p += _yk_carp(p)
	_boat_place(p, _boat_yaw)
	if rowing and fmod(_t, 1.5) < delta:
		cis.call("ring", p - fwd * 0.2 + Vector3(-fwd.z, 0, fwd.x) * 1.4, 0.5, 1.2)
		cis.call("ring", p - fwd * 0.2 - Vector3(-fwd.z, 0, fwd.x) * 1.4, 0.5, 1.2)


## Test botu: koridor yolunu izler (burnu sıradaki noktaya döndürür); düşen taşın uyarısı önündeyse durur
func _bot_steer(delta: float) -> float:
	if _route.is_empty():
		return 0.0
	var p := boat.global_position
	var to: Vector3 = _route[0]
	if Vector2(to.x - p.x, to.z - p.z).length() < 1.2 and _route.size() > 1:
		_route.pop_front()
		to = _route[0]
	var want := atan2(-(to.x - p.x), -(to.z - p.z))
	var diff := wrapf(want - _boat_yaw, -PI, PI)
	if absf(diff) > 0.5:
		_boat_speed = minf(_boat_speed, 0.5)
	for b: Dictionary in _bricks:
		if not b["fell"] and (b["at"] as Vector3).distance_to(p + (to - p).normalized() * 2.5) < 2.4 and GameState.autotest_variant != "hit":
			_bot_hold = 0.4
	return clampf(diff * 3.0, -1.0, 1.0)


# ================================================================ ışık

func _toggle_light() -> void:
	if light_on:
		_light_off()
		return
	match light_kind:
		"phone":
			if battery <= 0.0:
				light_kind = "lighter" if GameState.has_item("lighter") else "remote"
				hud.bark("SPK_TOLGA", "D44B_T_BATTERY_0", 3.0)
				return
			light_on = true
			if player.pinned:
				_tel_koy()                    # iki eli kürekte: telefon öndeki oturakta durur, ışığı oradan gelir
			else:
				_fener_eli(true)                  # fener elde: telefon görünür
			_spot.visible = true
			_spot.light_energy = 6.0
			_spot.spot_range = 45.0
			_spot.spot_angle = 36.0
			_fill.visible = true
			_fill.light_energy = 0.5
			Audio.sfx("ui_select", -14.0, 1.6)
		"lighter":
			if _lighter_cool > 0.0:
				return
			light_on = true
			player.hold_now("lighter")
			player.cakmak_yak(LIGHTER_ON, false)
			_lighter_t = LIGHTER_ON
			_lighter_l.visible = true
			_fill.visible = true
			_fill.light_energy = 0.18
			Audio.sfx("tutus", -15.0, 1.21)
		_:
			# Kumandanın ekranı: soluk mavi, kısa menzil
			light_on = true
			_spot.visible = true
			_spot.light_energy = 1.4
			_spot.spot_range = 12.0
			_spot.spot_angle = 50.0
			_spot.light_color = Color("a8c8ff")
			_fill.visible = true
			_fill.light_energy = 0.12


const TEL_YERI := Vector3(-0.16, 0.405, -0.88)      # öndeki oturağın solunda, sırtı pruvaya
var _tel: Node3D


## Telefon öndeki oturakta, sarılı bir beze yaslı: arkasındaki ışık pruvaya bakar, ekranı oyuncuya
func _tel_koy() -> void:
	if boat == null or not is_instance_valid(boat):
		return
	if not is_instance_valid(_tel):
		_tel = Node3D.new()
		_tel.name = "KayikTelefonu"
		boat.add_child(_tel)
		var ic := Items.build("phone")
		_tel.add_child(ic)
		var kutu := AABB()
		var ilk := true
		for mi: Node in ic.find_children("*", "MeshInstance3D", true, false):
			var g := (mi as MeshInstance3D)
			var kb := ic.global_transform.affine_inverse() * g.global_transform * g.get_aabb()
			kutu = kb if ilk else kutu.merge(kb)
			ilk = false
		var boy := maxf(0.01, kutu.get_longest_axis_size())
		ic.scale = Vector3.ONE * (0.16 / boy)
		ic.position = -kutu.get_center() * (0.16 / boy)
	if _tel.has_meta("tw"):
		var et: Variant = _tel.get_meta("tw")
		if et is Tween and (et as Tween).is_valid():
			(et as Tween).kill()
	_tel.visible = true
	_tel.position = TEL_YERI + Vector3(0, 0.08, 0)
	_tel.rotation = Vector3(deg_to_rad(74.0), 0, 0)


## Kayık sarsılır, telefon oturaktan kayıp dibe düşer: ışığın neden gittiği görünür
func _tel_dus() -> void:
	if not is_instance_valid(_tel) or not _tel.visible:
		return
	Audio.sfx("land_thud", -12.0, 1.9)
	var hizli := GameState.autotest and not GameState.pace
	var tw := _tel.create_tween().set_parallel()
	_tel.set_meta("tw", tw)
	tw.tween_property(_tel, "position", Vector3(0.1, 0.19, -0.42), 0.05 if hizli else 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(_tel, "rotation", Vector3(PI, 0.7, 0.1), 0.05 if hizli else 0.5)


## Bu bölümde sağ el baştan inik (kumanda cepte): inik ele verilen telefon 2 sn görünüp kayboluyordu, ışık ise yanıyordu
func _fener_eli(ac: bool) -> void:
	set_meta("telefon_fener", ac)
	if ac:
		player.show_remote(true)
		player.hold_now("phone")
	else:
		player.show_remote(false)


func _light_off() -> void:
	if light_on and player and player.held_item() == "phone" and get_meta("telefon_fener", false):
		_fener_eli(false)
	elif light_on and player and player.held_item() in ["phone", "lighter"]:
		player.hold_default()
	light_on = false
	if _spot:
		_spot.visible = false
	if _fill:
		_fill.visible = false
	if _lighter_l:
		_lighter_l.visible = false


func _light_tick(delta: float) -> void:
	if _spot == null:
		return
	# Pil yazısı HUD'un sağ alt köşesinde (telsizin üstünde), yalnız kürek ve sarsıntı evrelerinde; ekranın ortasında
	# nişangâhla ve konuşan kişiyle üst üste geliyordu (denetim K8)
	var show := phase in ["row", "follow", "kova", "yakovos", "quake"] and (light_kind == "phone" or not light_on)
	_battery_label(show)
	if phase in ["dark", "awe", "swim", "board", "untie", "untied", "row", "follow", "kova", "yakovos", "quake", "medusa", "exit"]:
		var want := Input.is_action_just_pressed("kick") and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not player.frozen
		if want and phase != "medusa" and _dark_left <= 0.0:
			_toggle_light()
	if not light_on:
		_lighter_cool = maxf(0.0, _lighter_cool - delta)
		if phase in ["row", "follow", "quake", "swim"] and not GameState.autotest and not player.frozen and _dark_left <= 0.0 and int(_t) % 20 == 0 and fmod(_t, 1.0) < delta:
			hud.bark("SPK_TOLGA", "D44B_T_DARK_HINT", 2.5)
		return
	# Kritik anda (çöküş) fener titrer
	if _flicker > 0.0:
		_flicker -= delta
		var on := fmod(_t * 7.3, 1.0) > 0.35 or _flicker <= 0.0
		_spot.light_energy = (6.0 if light_kind == "phone" else 1.4) * (1.0 if on else 0.08)
		_lighter_l.light_energy = 1.6 * (1.0 if on else 0.15)
	match light_kind:
		"phone":
			# Konuşmada ve hayranlık anında pil akmaz (söz artık kürek çekerken sürüyor: ölçü sözün kendisi)
			if not player.frozen and not hud.chain_busy() and not hud.line_open and phase in ["swim", "row", "follow", "quake"]:
				battery = maxf(0.0, battery - DRAIN * delta)
				set_meta("telefon_pil", battery)      # ekrandaki pil de iner; bitince cam kapkara
			# %3'ün altında titrer
			if battery < 3.0 and _flicker <= 0.0:
				_spot.light_energy = 6.0 * (0.6 + 0.4 * absf(sin(_t * 23.0)))
			if battery <= 0.0:
				_light_off()
				hud.bark("SPK_TOLGA", "D44B_T_BATTERY_0", 3.5)
				light_kind = "lighter" if GameState.has_item("lighter") else "remote"
		"lighter":
			_lighter_t -= delta
			_lighter_l.light_energy = 1.6 * (0.85 + 0.15 * sin(_t * 31.0) * sin(_t * 7.0))
			if _lighter_t <= 0.0:
				_light_off()
				_lighter_cool = LIGHTER_COOL
				hud.bark("SPK_TOLGA", "D44B_T_THUMB", 2.0)


## Pil göstergesi: sağ alt köşe, telsiz çubuklarının üstünde; %5'in altında sarı, %3'ün altında kırmızı
func _battery_label(show: bool) -> void:
	if _bat_label == null:
		if not show:
			return
		_bat_label = Label.new()
		_bat_label.add_theme_font_size_override("font_size", 22)
		_bat_label.add_theme_constant_override("outline_size", 6)
		_bat_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		_bat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_bat_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_bat_label.name = "Battery44"
		hud.add_child(_bat_label)
	_bat_label.visible = show and not hud.is_choosing() and (light_on or not player.frozen)
	if not _bat_label.visible:
		return
	var vp := get_viewport().get_visible_rect().size
	_bat_label.size = Vector2(220, 30)
	_bat_label.position = Vector2(vp.x - 244, vp.y - 92)
	if not light_on:      # ışık sönükken nasıl yakılacağı yazar (hedef kürek çekmeyi anlatıyor)
		_bat_label.text = GameState.pad_text(tr("UI_OBJ44_LIGHT_" + light_kind.to_upper()))
		# Ortada, nişangâhın altında: sağ altta konuşma kartının üstüne biniyordu
		_bat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_bat_label.size.x = 520
		_bat_label.position = Vector2(vp.x * 0.5 - 260.0, vp.y * 0.565)
		_bat_label.add_theme_color_override("font_color", Color("ffd36a"))
		return
	_bat_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_bat_label.text = tr("UI_CH44_BATTERY") % ceili(battery)
	_bat_label.add_theme_color_override("font_color", Color("ff6a5a") if battery < 3.0 else (Color("ffd36a") if battery < 5.0 else Color("e8f0f0")))


# ================================================================ sarsıntı ve düşen tuğlalar

## Top atışının sarsıntısı: uzak gümbürtü, kamera sarsılır, tavandan toz ve damla
func _tremor(power: float) -> void:
	Audio.sfx("top_uzak", -9.0, 0.86)
	await get_tree().create_timer(0.35, false).timeout
	Audio.sfx("rumble", -6.0 + power * 4.0, 0.9)
	player.shake(0.12 + 0.25 * power)
	for k in int(4 + power * 6):
		var p := player.global_position + Vector3(randf_range(-7, 7), 0, randf_range(-7, 7))
		cis.call("ring", p, randf_range(0.3, 0.6), 1.2)
		_dust(p, 1.2)
	await get_tree().create_timer(0.6, false).timeout


## Tavandan süzülen toz sütunu (yumuşak zerreler; uyarı ve sarsıntı)
func _dust(at: Vector3, secs: float, amount := 40) -> void:
	if cis == null:
		return
	var d := CPUParticles3D.new()
	d.amount = amount
	d.lifetime = 1.6
	d.one_shot = false
	d.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	d.emission_sphere_radius = 0.35
	d.direction = Vector3.DOWN
	d.spread = 10.0
	d.gravity = Vector3(0, -5.0, 0)
	d.initial_velocity_min = 0.5
	d.initial_velocity_max = 1.5
	d.scale_amount_min = 1.0
	d.scale_amount_max = 2.0
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.05)
	q.material = cis.call("dust_material")
	d.mesh = q
	d.position = Vector3(at.x, CisternLevel.IMPOST_Y + CisternLevel.VAULT_H - 0.6, at.z)
	d.visibility_aabb = AABB(Vector3(-1, -10, -1), Vector3(2, 11, 2))
	add_child(d)
	get_tree().create_timer(secs, false).timeout.connect(func():
		if is_instance_valid(d):
			d.emitting = false
			get_tree().create_timer(1.8, false).timeout.connect(d.queue_free))


## Uyarılı düşüş: önce toz sütunu süzülür, suda koyu bir gölge büyür ve halkalar belirir (WARN_SECS), sonra parça düşer
func _drop(at: Vector3, n: int, big := false) -> void:
	var b := {"at": Vector3(at.x, CisternLevel.WATER_Y, at.z), "t": WARN_SECS, "fell": false, "n": n, "big": big}
	_bricks.append(b)
	_dust(at, WARN_SECS + 0.4, 60 if big else 40)
	cis.call("ring", at, 0.4, 1.0)
	# Gölge: suyun üstünde koyu, yumuşak kenarlı leke (düşecek yerin uyarısı)
	var sh := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2.ONE * (2.2 if big else 1.4)
	sh.mesh = qm
	sh.rotation_degrees = Vector3(-90, 0, 0)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.7))
	g.set_color(1, Color(0, 0, 0, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = gt
	m.albedo_color = Color(1, 1, 1, 0.0)
	sh.material_override = m
	sh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sh)
	sh.global_position = Vector3(at.x, CisternLevel.WATER_Y + 0.03, at.z)
	sh.scale = Vector3.ONE * 0.4
	var tw := sh.create_tween().set_parallel()
	tw.tween_property(m, "albedo_color:a", 1.0, WARN_SECS)
	tw.tween_property(sh, "scale", Vector3.ONE, WARN_SECS)
	tw.chain().tween_property(m, "albedo_color:a", 0.0, 0.4)
	tw.chain().tween_callback(sh.queue_free)


func _bricks_tick(delta: float) -> void:
	for b: Dictionary in _bricks:
		if b["fell"]:
			continue
		b["t"] = float(b["t"]) - delta
		if fmod(float(b["t"]), 0.45) < delta:      # iç içe iki halka: damlanın tek, küçük halkasıyla karışmaz
			cis.call("ring", b["at"], 0.95, 0.9)
			cis.call("ring", b["at"], 0.5, 0.9)
		if float(b["t"]) <= 0.0:
			b["fell"] = true
			_brick_fall(b)
	_bricks = _bricks.filter(func(x: Dictionary) -> bool: return not x["fell"])


## Düşüş: tuğla ve harç parçaları tonozdan suya (büyükte iri tonoz parçası), suya çarpınca sütun gibi sıçrayan su,
## iç içe halkalar, kayık sallanır; küçük parça kayığın üstüne düşerse isabet (HIT_YAN, HIT_BOY).
## Parçalar hacimli: köşesi kırık tuğla parçaları (3 boy), harç topakları, büyükte harçlı tuğla öbeği; dönerek düşer,
## yanında kırıntı yağar; suya çarpınca damlalar sıçrar (denetim 3: kâğıt gibi ince levhalar).
func _brick_fall(b: Dictionary) -> void:
	var at: Vector3 = b["at"]
	var big: bool = b["big"]
	var top := CisternLevel.IMPOST_Y + CisternLevel.VAULT_H - 0.5
	var dur := FALL_SECS
	for k in int(b["n"]):
		var kind := k % 4
		if big and k < 3:
			kind = 4
		var piece := MeshInstance3D.new()
		piece.mesh = _chunk_mesh(kind)
		piece.material_override = _chunk_mat()
		piece.position = Vector3(at.x + randf_range(-0.5, 0.5), top + k * 0.25, at.z + randf_range(-0.5, 0.5))
		piece.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		piece.scale = Vector3.ONE * _vis_rng.randf_range(0.85, 1.2)
		add_child(piece)
		var spin := Vector3(_vis_rng.randf_range(4.0, 8.0), _vis_rng.randf_range(2.0, 5.0), _vis_rng.randf_range(3.0, 7.0))
		if _vis_rng.randf() < 0.5:
			spin.x = -spin.x
		var tw := piece.create_tween()
		tw.tween_property(piece, "position:y", CisternLevel.WATER_Y - 0.6, dur).set_delay(k * 0.05).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(piece, "rotation", piece.rotation + spin * (1.6 if kind == 4 else 1.0), dur)
		tw.tween_callback(piece.queue_free)
	_crumbs(Vector3(at.x, top, at.z), dur, big)
	get_tree().create_timer(dur - 0.05, false).timeout.connect(func():
		if cis == null:
			return
		Audio.sfx_at("sutun" if big else "sicrama", at, 2.5 if big else -3.0)
		cis.call("ring", at, 2.6 if big else 1.4, 1.7)
		_splash_column(at, 2.4 if big else 1.3)
		_droplets(at, big)
		get_tree().create_timer(0.25, false).timeout.connect(func():
			if cis:
				cis.call("ring", at + Vector3(0.3, 0, -0.2), 1.3 if big else 0.7, 1.4))
		if boat == null or not is_instance_valid(boat):
			return
		var dist := _flat(boat.global_position - at)
		if big and dist < 4.0:
			_roll = 0.11
			_wave = p_flat(boat.global_position - at).normalized() * WAVE_PUSH * 1.2
			player.shake(0.3)
		var yer := boat.to_local(Vector3(at.x, boat.global_position.y, at.z))
		if not big and phase == "quake" and absf(yer.x) < HIT_YAN and absf(yer.z) < HIT_BOY:
			_hit()
			_kayikta_tas(yer))


## Kayığa düşen parça içinde kalır: isabetin izi görünür
func _kayikta_tas(yer: Vector3) -> void:
	var z := clampf(yer.z, -1.0, 1.0)
	var y := 0.2
	for oturak: float in [-0.9, 0.35, 1.2]:      # oturağın üstüne denk gelen ondan kayıp önüne iner
		if absf(z - oturak) < 0.24:
			z = oturak - 0.34
	var mi := MeshInstance3D.new()
	mi.mesh = _chunk_mesh(hits % 3)
	mi.material_override = _chunk_mat()
	mi.rotation = Vector3(0.0, _vis_rng.randf() * TAU, 0.0)
	boat.add_child(mi)
	mi.position = Vector3(clampf(yer.x, -0.25, 0.25), y + 0.35, z)
	var tw := mi.create_tween()
	tw.tween_property(mi, "position:y", y + 0.03, 0.14).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)


var _vis_rng := RandomNumberGenerator.new()          # yalnız görsel çeşitlilik (oyun akışının rastgeleliğine dokunmaz)
static var _chunks := {}
static var _chunk_m: StandardMaterial3D
static var _drop_m: StandardMaterial3D


func _chunk_mat() -> StandardMaterial3D:
	if _chunk_m == null:
		_chunk_m = StandardMaterial3D.new()
		_chunk_m.vertex_color_use_as_albedo = true
		_chunk_m.roughness = 0.92
	return _chunk_m


## Düşen parçanın ağı (önbellekli). kind 0–2: tuğla parçası (üç boy; ince değil, 7–12 cm kalın, bir iki köşesi
## kırık: köşe düzlemle kesilir), 3: harç topağı (yumru, yuvarlak), 4: harçla tutturulmuş tuğla öbeği (tonoz parçası).
## Düz gölgelendirme: her yüz ayrı tonda, hacim okunur.
static func _chunk_mesh(kind: int) -> Mesh:
	if _chunks.has(kind):
		return _chunks[kind]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4401 + kind * 17
	var half: Vector3 = [Vector3(0.17, 0.05, 0.11), Vector3(0.12, 0.045, 0.09), Vector3(0.21, 0.06, 0.13), Vector3(0.09, 0.07, 0.08), Vector3(0.34, 0.2, 0.24)][kind]
	var n := 2 if kind != 4 else 3
	# Kesme düzlemleri (kırık köşeler): köşeye yakın, içe dönük
	var cuts: Array = []
	if kind != 3:
		for k in (2 if kind != 4 else 3):
			var cn := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).sign()
			if cn.x == 0.0: cn.x = 1.0
			if cn.y == 0.0: cn.y = 1.0
			if cn.z == 0.0: cn.z = 1.0
			var nn := (cn * Vector3(1.0 / half.x, 1.0 / half.y, 1.0 / half.z)).normalized()
			cuts.append([nn, (cn * half).dot(nn) * rng.randf_range(0.55, 0.75)])
	var faces := [[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0)], [Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0)],
		[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0)], [Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0)],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)], [Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1)]]
	var brick := Color("9a5636").lerp(Color("b06a44"), rng.randf())
	var mortar := Color("bdb4a0")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var memo := {}
	for f: Array in faces:
		var nrm: Vector3 = f[0]
		var au: Vector3 = f[1]
		var av: Vector3 = f[2]
		var grid: Array = []
		for j in n + 1:
			var row: Array = []
			for i in n + 1:
				var s := nrm + au * (float(i) / n * 2.0 - 1.0) + av * (float(j) / n * 2.0 - 1.0)
				var key := Vector3i(roundi(s.x * 8), roundi(s.y * 8), roundi(s.z * 8))
				if not memo.has(key):
					var p: Vector3
					if kind == 3:
						p = s.normalized() * half * rng.randf_range(0.75, 1.15)
					else:
						p = s * half + Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)) * half.y * 0.18
						for cu: Array in cuts:
							var d: float = p.dot(cu[0]) - float(cu[1])
							if d > 0.0:
								p -= (cu[0] as Vector3) * d
					memo[key] = p
				row.append(memo[key])
			grid.append(row)
		for j in n:
			for i in n:
				for tri: Array in [[grid[j][i], grid[j + 1][i + 1], grid[j][i + 1]], [grid[j][i], grid[j + 1][i], grid[j + 1][i + 1]]]:
					var fn := ((tri[2] as Vector3) - (tri[0] as Vector3)).cross((tri[1] as Vector3) - (tri[0] as Vector3))
					var mid: Vector3 = ((tri[0] as Vector3) + (tri[1] as Vector3) + (tri[2] as Vector3)) / 3.0
					var col := brick
					if kind == 3:
						col = mortar.darkened(rng.randf_range(0.0, 0.15))
					elif kind == 4:
						# Öbek: üç sıra tuğla, aralarında harç bantları
						var band := fposmod(mid.y + half.y, half.y * 2.0 / 3.0) / (half.y * 2.0 / 3.0)
						col = mortar if band < 0.22 else brick.darkened(rng.randf_range(0.0, 0.12))
					elif fn.normalized().y > 0.7 and nrm.y > 0.5:
						col = brick.lerp(mortar, 0.55)           # üstte yapışık harç kabuğu
					col = col.darkened(rng.randf_range(0.0, 0.1))
					for v: Vector3 in tri:
						st.set_color(col)
						st.add_vertex(v)
	st.generate_normals()
	var m := st.commit()
	_chunks[kind] = m
	return m


## Düşen parçanın yanında yağan kırıntı (küçük yumru parçacıklar)
func _crumbs(at: Vector3, dur: float, big: bool) -> void:
	var p := CPUParticles3D.new()
	p.amount = 18 if big else 10
	p.lifetime = dur + 0.3
	p.one_shot = true
	p.explosiveness = 0.55
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.6
	p.direction = Vector3.DOWN
	p.spread = 12.0
	p.gravity = Vector3(0, -11.0, 0)
	p.initial_velocity_min = 0.2
	p.initial_velocity_max = 1.2
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.scale_amount_min = 0.25
	p.scale_amount_max = 0.55
	p.mesh = _chunk_mesh(3)
	p.material_override = _chunk_mat()
	p.visibility_aabb = AABB(Vector3(-2, -10, -2), Vector3(4, 11, 4))
	p.emitting = false      # yeri verilmeden ilk patlama (0,0,0)'dan çıkmasın
	add_child(p)
	p.global_position = at
	p.emitting = true
	get_tree().create_timer(dur + 1.0, false).timeout.connect(p.queue_free)


## Suya çarpışta sıçrayan damlalar (yumuşak yuvarlak zerreler, yukarı ve yanlara)
func _droplets(at: Vector3, big: bool) -> void:
	if _drop_m == null:
		_drop_m = StandardMaterial3D.new()
		_drop_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_drop_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_drop_m.albedo_color = Color(0.78, 0.86, 0.9, 0.7)
		_drop_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		var g := Gradient.new()
		g.set_color(0, Color(1, 1, 1, 1))
		g.set_color(1, Color(1, 1, 1, 0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill = GradientTexture2D.FILL_RADIAL
		gt.fill_from = Vector2(0.5, 0.5)
		gt.fill_to = Vector2(0.5, 0.0)
		gt.width = 16
		gt.height = 16
		_drop_m.albedo_texture = gt
		_drop_m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
		_drop_m.distance_fade_min_distance = 0.4
		_drop_m.distance_fade_max_distance = 1.2
	var p := CPUParticles3D.new()
	p.amount = 40 if big else 22
	p.lifetime = 1.0
	p.one_shot = true
	p.explosiveness = 0.9
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.3 if big else 0.18
	p.direction = Vector3.UP
	p.spread = 38.0
	p.gravity = Vector3(0, -9.8, 0)
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 5.0 if big else 3.6
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	var q := QuadMesh.new()
	q.size = Vector2(0.07, 0.07)
	q.material = _drop_m
	p.mesh = q
	p.visibility_aabb = AABB(Vector3(-3, -1, -3), Vector3(6, 5, 6))
	p.emitting = false      # yeri verilmeden ilk patlama (0,0,0)'dan çıkmasın
	add_child(p)
	p.global_position = Vector3(at.x, CisternLevel.WATER_Y + 0.05, at.z)
	p.emitting = true
	get_tree().create_timer(1.6, false).timeout.connect(p.queue_free)


## Suya çarpan parçanın sıçrattığı su sütunu: dikine, yukarıda incelen parlak bir kart; yükselir, çöker.
## Kenarları her yönde yumuşak (yatay degrade yalnız yanları siliyordu: suda sert kenarlı parlak dikdörtgen kalıyordu)
func _splash_column(at: Vector3, h: float) -> void:
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 1.0)
	mi.mesh = q
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	gt.width = 32
	gt.height = 32
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = gt
	m.albedo_color = Color(0.8, 0.88, 0.92, 0.6)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = Vector3(at.x, CisternLevel.WATER_Y, at.z)
	mi.scale = Vector3(0.5, 0.05, 1)
	var tw := mi.create_tween()
	tw.tween_method(func(k: float):
		mi.scale = Vector3(0.5 + 0.7 * k, maxf(0.05, h * sin(k * PI)), 1)
		mi.global_position.y = CisternLevel.WATER_Y + mi.scale.y * 0.35
		m.albedo_color.a = 0.6 * (1.0 - k * k), 0.0, 1.0, 0.9)
	tw.tween_callback(mi.queue_free)


## İsabet: kayık sarsılır, su alır (kısa süre yavaşlar), ışık elden kayar: kısa karanlık panik; bakış Yakovos'un kandiline döner; sonra
## ışık kayığın dibinde bulunur. Kayıp yok.
func _hit() -> void:
	hits += 1
	events.append("hit")
	_boat_speed *= 0.25
	_agir_t = HIT_SLOW_SECS
	_roll = 0.14
	player.shake(0.4)
	Audio.sfx("tekne", -8.0, 0.96)
	Audio.sfx("splash", -6.0, 1.4)
	_bilge = mini(_bilge + 1, 3)
	if _bilge_mesh:
		_bilge_mesh.position.y = 0.08 + 0.07 * _bilge
		_bilge_mesh.scale = Vector3(1.0, 1.0 + 3.0 * _bilge, 1.0)
	hud.bark("SPK_TOLGA", "D44B_T_HIT_%d" % mini(hits, 3), 2.5)
	if _dark_left > 0.0:
		return
	if yakovos and is_instance_valid(yakovos):
		_glance(yakovos.global_position + Vector3(0, 1.2, 0), 0.6)
	if not light_on:      # elinde yanan ışık yoktu: düşecek, sönecek bir şey de yok ("Elimden kaydı! Işık gitti" deniyordu)
		return
	if light_kind == "phone":
		_tel_dus()
	_light_off()
	_dark_left = HIT_DARK_SECS
	hud.bark("SPK_TOLGA", "D44B_T_DROP", 2.5)
	await get_tree().create_timer(HIT_DARK_SECS, false).timeout
	_dark_left = 0.0
	if phase == "quake" and not light_on:
		_toggle_light()
		events.append("found")
		hud.bark("SPK_TOLGA", "D44B_T_FOUND", 2.5)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(44, _outcome)
	await Siege.show_page(hud, 44)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(44)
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
	c.title_text = tr("UI_FLOW44_TITLE")
	c.nodes = [
		{"id": "well", "key": "FLOW44_WELL", "pos": Vector2(0.5, 0.1)},
		{"id": "forest", "key": "FLOW44_FOREST", "pos": Vector2(0.5, 0.25)},
		{"id": "rescued", "key": "FLOW44_RESCUED", "pos": Vector2(0.75, 0.4)},
		{"id": "medusa", "key": "FLOW44_MEDUSA", "pos": Vector2(0.4, 0.4)},
		{"id": "44.1", "key": "FLOW_44_1", "pos": Vector2(0.3, 0.6), "outcome": true},
		{"id": "44.2", "key": "FLOW_44_2", "pos": Vector2(0.7, 0.6), "outcome": true},
	]
	c.edges = [["well", "forest"], ["forest", "medusa"], ["forest", "rescued"], ["rescued", "medusa"], ["medusa", "44.1"], ["medusa", "44.2"]]
	c.taken["well"] = true
	c.taken["forest"] = true
	c.taken["medusa"] = true
	if rescued:
		c.taken["rescued"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH44_STATS_B") % [bumps, hits, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"blab": "44.2"}.get(v, "44.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("44", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done and awe_seen and _ip_verildi
	ok = ok and rescued == (v == "dark")
	ok = ok and _kid_on == (v == "kid")
	if v == "nophone":
		ok = ok and light_kind != "phone"
	# Heyecan olayları gerçekten oldu mu: ilk kürekte üç olay, sarsıntıda çöküş + gün ışığı; rota gözyaşı sütunundan geçer
	for e: String in ["fish", "far_shot", "splash", "collapse", "sun"]:
		ok = ok and events.has(e)
	if v != "dark":
		ok = ok and events.has("hen_eye")
	if v == "hit":
		ok = ok and hits >= 1 and events.has("hit") and _bilge >= 1 and events.has("found")
	print("CISTERN44 events=%s qt=%.1f max_lights=%d (%s)" % [",".join(events), _qt, _max_lights, _max_lights_at])
	ok = ok and _max_lights <= 8
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s, foto=%s, hayranlık=%s, kurtarıldı=%s)" % [expected, _outcome,
			not page.is_empty(), cam != null and cam.done, awe_seen, rescued])
	print("AUTOTEST %s chapter=44 variant=%s outcome=%s light=%s battery=%.1f bumps=%d hits=%d rescued=%s kid=%s" % [
		"PASS" if ok else "FAIL", v, _outcome, light_kind, battery, bumps, hits, rescued, _kid_on])
	get_tree().quit(0 if ok else 1)
