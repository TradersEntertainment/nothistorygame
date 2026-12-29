extends Node3D

const Mutfak := preload("res://scripts/level/mutfak.gd")
const NISANCI := preload("res://scripts/combat/nisanci.gd")
const DOST := preload("res://scripts/combat/dost_tepki.gd")
const SokakDevriye := preload("res://scripts/acikdunya/sokak_devriye.gd")
const YerKurali := preload("res://scripts/acikdunya/yer_kurali.gd")
const Yer := preload("res://scripts/acikdunya/yer_bolgeleri.gd")
const Sakla := preload("res://scripts/acikdunya/saklanma.gd")
const YolRehberi := preload("res://scripts/acikdunya/yol_rehberi.gd")
## Bölüm 38 (yalnız Osmanlı tarafı) — Haliç Surları (Tolga · 29 Mayıs 1453, gece 01.30 → öğle). docs/OTTOMAN_NEW_B.md §2.
##
## Son hücumda Haliç'e karadan aşırılan gemiler de surlara merdiven dayadı; Haliç suru kara surları düşene kadar dayandı.
## Sabah şehir düşünce tayfa karaya dağıldı, Petrion teslim oldu; öğlen Hristiyan gemileri zinciri kesip kaçtı.
## Tolga 19o'nun devriye reisinin fustasında.
##   1. Kürek: Haliç'i surlara geç (RowMeter). Ok yaylımında C basılı: küpeşte kalkanının dibine çömel.
##   2. Merdiven: ayağını tut (BalanceMeter); çatal gelince Space ile bastır; güvertede ateş çömleği: kum kovası (8 sn);
##      sonra tırman: taş ve kaynar yağ (OilHazard, A/D ile yana sark). Reis geri çağırır.
##   3. Şafak: burçlarda sancak, tayfa karaya. Halatı rıhtımdaki babaya sar (E basılı, kırmızıda bırak); tekne ile rıhtım
##      arasına düşeni çek (E basılı, tekne vurunca bırak). Petrion'un ihtiyarları: çeviri seçimi.
##   4. Öğle: zincire inen gemilerin peşinden kürek; kıç topu: halka nerede, A/D. Tespit: kaçan gemiler.
##   38O.1 Merdiven tuttu, düşeni sen çektin · 38O.2 Düşeni yaşlı tayfa çekti
##   Dallanma v3: 20 Nisan'da (29o) yaşlı tayfa da Baltaoğlu'nun kadırgasındaydı. Kancası tutan kâtibe (29O.1)
##   merdivenin öbür ayağını o tutar (dalga ibreyi yarı yarıya iter); tutmayana (29O.2) "bu sefer tutsun" der.
##   --autotest[=lose|hooks_ok|hooks_bad]   (varsayılan: 38O.1; hooks_ok: 29O.1, hooks_bad: 29O.2)

const WALL_Z := 62.0
const WALK_Y := 9.6
const DECK := SeaBattle.GALLEY_DECK
const ROW_FROM := Vector3(-6.0, 0.0, -30.0)
const ROW_SOZ := 40.0            # açılış sözleri boyunca alınan yol (m): sonrası eskisi gibi 36 m, iki yaylım
const ROW_TO := Vector3(-6.0, 0.0, 46.0)
const HOLD_TIME := 45.0
const QUAY := Rect2(6.0, 57.4, 18.0, 2.8)      # x, z, w, d (üstü y 1.2)
const QUAY_Y := 1.2
const BOLLARD := Vector3(13.0, QUAY_Y, 58.4)
const GATE_X := 15.0
const GATE_HW := 1.6        # kapı açıklığının yarı genişliği
const GATE_H := 4.2         # rıhtımdan kapının üst kenarı

var player: Player
var hud: Hud
var meter: RowMeter
var balance: BalanceMeter
var galley: Node3D
var ladder: Ladder
var fight: WallFight
var oil: OilHazard
var cam: TespitCam
var reis: Person
var old_sailor: Person
var sailor: Person
var swimmer: Person
var elders: Array[Person] = []
var gate_l: Node3D
var gate_r: Node3D
var ships: Array[Node3D] = []
var env: Environment
var moon: DirectionalLight3D
var phase := "intro"
var _outcome := ""
var _photo := ""
var beats_good := 0
var beats_done := 0
var arrows := 0
var forks_braced := 0
var forks := 0
var fire_ok := false
var sail_burnt := false
var oil_hit := false
var tolga_pulled := false
var snaps := 0
var splashes := 0
var petrion_word := ""
var _strokes: Array = []
var _bal := 0.0
var _swell_k := 1.0             # 29O.1: yaşlı tayfa merdivenin öbür ayağında (dalga yarı yarıya)
var _helper := false
var ladder_slips := 0           # merdiven kaç kez kaydı
const OLD_POST := Vector3(1.0, 0.0, -4.6)        # yaşlı tayfanın direk dibindeki yeri (y: DECK). x 0,5 iken pruvadaki
                                                 # oyuncuyla kıçtaki reisin arasındaki çizgiye 0,3 m kalıyordu (20 FPS'te
                                                 # "Yukarı!" repliğinde reisi kapattı, personhidden)
var _t := 0.0
var guards: Array[WallGuard] = []
var _guard_spots: Array[Transform3D] = []
## Mazgallardaki dört okçu (Nisanci) ve merdivenin yanındaki çatalcı: ok, çatal, ateş çömleği ve taş bu adamların elinden
## çıkar (eskiden hepsi boş havadan geliyordu)
var _okcular: Array = []
var _catalci: Soldier
var _surdakiler: Array = []     # sura çıkan iki tayfa: oyuncu yukarıdayken de orada, kılıç elde
var _comelik := false
var _vurus_firsat := 0          # kürekte kaç kez yeşil alan geldi (çömelirken gelen sayılmaz): son tablodaki payda
var explored := 0.0            # surdan şehir tarafına en çok kaç metre gidildi
const EXPLORE_TIME := 240.0     # serbest gezinti: boru en geç 4 dk sonra (Enter ile erken)
const AYA_NEAR := 120.0         # Ayasofya'ya bu kadar yaklaşınca "gördün" sayılır
const FORK_WINDOW := 2.0        # çatal geldiğinde Space için süre
const FIRE_TIME := 10.0         # güvertedeki ateşi söndürme süresi
var world: SiegeField           # dünyanın şehri (Ayasofya'nın sahnedeki yeri buradan)
var aya_seen := false
var _banner: Control
var _banner_right := false


func _ready() -> void:
	GameState.snapshot(38)
	if GameState.autotest and GameState.autotest_variant.begins_with("hooks"):
		GameState.chapter_outcomes[29] = "29O.1" if GameState.autotest_variant == "hooks_ok" else "29O.2"
	hud = Hud.new()
	add_child(hud)
	hud.chase_music = "tension"
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(GameState.flags.get("fez", true))
	hud.set_signal(0)
	meter = RowMeter.new()
	hud.add_child(meter)
	meter.stroke.connect(func(good: bool): _strokes.append(good))
	meter.beat.connect(func():
		if phase == "row" and not _comelik:
			_vurus_firsat += 1)
	balance = BalanceMeter.new()
	balance.label_text = GameState.tr_pad("UI_BAL38O")
	balance.visible = false
	hud.add_child(balance)
	balance.place_bottom(372.0)      # tırmanan tayfanın ve ÇATAL uyarısının (ortanın 120–180 altı) altında; ibre uyarının yazısını örtüyordu
	moon = Night.environment(self, 0.004)
	moon.rotation_degrees = Vector3(-30, 150, 0)
	for c in get_children():
		if c is WorldEnvironment:
			env = (c as WorldEnvironment).environment
	Horn.build(self, WALL_Z, Rect2(), Vector2(-24.0, 24.0), 3801, true, false, false)
	# Oynanış alanı surun iç yüzünde biter: arkası dünyanın şehri (yürünür; surdan inilip gezilir)
	world = World1453.build(self, "horn_wall_o", [Rect2(-Horn.WORLD_E, -12.0, Horn.WORLD_E * 2.0, WALL_Z + 14.0)], true)
	_build_wall()
	_build_boat()
	Vfx.wake(galley, 0.0, {"stern": Vector3(0, 0, 9.4), "bow": Vector3(0, 0, -10.6), "width": 3.2, "far": 60.0})      # fusta suda iz bırakmıyordu
	_build_ships()
	_build_paths()
	guards = WallGuard.spawn_all(self, _guard_spots, player)
	for g in guards:
		g.active = false
	_build_savunanlar()
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


# ================================================================ yerleşim

## TAŞIMA 11: Haliç surunun bu kesiminin yeni görünüşü (deniz suru kalemi, scripts/world/ist/deniz_set.gd). Ölçüler eski
## kutuların: gövde x −24…24, z 60–64 (dış yüz 60,00), tepe 9,6; deniz kapısı x 15 ± 1,6, eşik 1,18, lento altı 5,4;
## yol taşı z 59,6–63,98, y 9,32–9,62 (0,4 m konsol, kademeli bingiler); korkuluk + dişler yolun dış kenarında (eski diş
## dizisi −22,5 + 2,5 k; dişler eskisi gibi çarpışmasız); MERDİVEN: x −6 ± 0,65 dişsiz ve korkuluksuz (−6,9…−5,1 açık;
## TAŞIMA-8D'nin eşik tuzağı: kalın korkuluk/eşik yok, çıkış MerdivenCikis ile yolun üstüne); kazanın önü açık; kuleler
## x ±21 (6,2 × 6,2, tepe 14,6); rıhtım x 6…24, z 57,4–60,2, üst 1,2.
const LADDER_GAP := Vector2(-6.9, -5.1)

func _yeni_sur(gizli: Array, esik: StaticBody3D, yol: StaticBody3D, kule_kutu: Array, rihtim: StaticBody3D) -> void:
	var D := load("res://scripts/world/ist/deniz_set.gd")
	for b: StaticBody3D in gizli:
		D.gizle(b)
	D.gizle(esik, true)
	D.gizle(yol, true)
	D.gizle(rihtim, true)
	for kb: StaticBody3D in kule_kutu:
		D.gizle(kb)
	var gor := Node3D.new()
	gor.name = "DenizSetGorunus"
	add_child(gor)
	var yt := WALK_Y + 0.02
	var zf := WALL_Z - 2.0
	var g := {"zf": zf, "s": -1.0, "T": 4.0, "H": WALK_Y, "dip": -3.0, "su": 0.0, "lod": 0, "tohum": 3811, "ust": false,
		"kz": WALL_Z - 2.4, "PT": 0.5, "PH": 0.5, "yol": yt}
	var lt := QUAY_Y + GATE_H
	D.govde(gor, -24.0, 24.0, g, [{"a": GATE_X - GATE_HW, "b": GATE_X + GATE_HW, "y0": QUAY_Y - 0.02, "y1": lt}])
	preload("res://scripts/level/kiyi.gd").deniz_ayagi(self, -24.0, GATE_X - GATE_HW, g)
	preload("res://scripts/level/kiyi.gd").deniz_ayagi(self, GATE_X + GATE_HW, 24.0, g)
	var bos: Array = [Vector2(-24.2, -17.9), Vector2(17.9, 24.2), Vector2(-6.65, -5.35)]
	var xs: Array = D.dis_dizisi(-22.5, 2.5, 22.5, 1.2, bos)
	var bingi: Array = []
	for x: float in xs:
		if absf(x) < 17.2:
			bingi.append(x)
	D.konsol(gor, -17.9, 17.9, {"s": -1.0, "zf": zf, "zk": WALL_Z - 2.4, "zy": WALL_Z + 1.98, "yk": WALK_Y - 0.28, "yt": yt}, bingi)
	D.korkuluk(gor, -17.9, 17.9, g, [LADDER_GAP])
	D.disler(gor, xs, 1.2, 0.6, g, 3812)
	for i in 2:
		var sx := -1.0 if i == 0 else 1.0
		var ku := {"cx": sx * 21.0, "w": 6.2, "zi": WALL_Z + 3.1, "zo": WALL_Z - 3.1, "HT": WALK_Y + 5.0, "yb": yt, "pah": 0.45,
			"bat": 0.2, "tohum": 3813 + i * 11}
		D.kule(gor, ku, g)
		preload("res://scripts/level/kiyi.gd").deniz_kaidesi(self, ku, g)      # suya taşan görünen ayak da katı (yüzerek dayanan içine giriyordu)
	# rıhtım (batı ucu suya açık; doğu ucu kulenin dibinde)
	D.rihtim(gor, QUAY.position.x, QUAY.end.x, QUAY.position.y, zf, QUAY_Y, -2.6, {"lod": 0, "tohum": 3814}, [true, false])
	# deniz kapısı: mermer söve ve lento, boşaltma kemeri (kanatlar eskisi gibi önde)
	D.kapi_kemer(gor, GATE_X, GATE_HW, QUAY_Y - 0.02, lt - QUAY_Y + 0.02, g)
	var nb: int = D.bitir(gor, "DenizBirlesik")
	print("DENIZSET birlestir=%d" % nb)


## TAŞIMA 11 (TAŞIMA-8D "başka dosyaya istek" 4, 26o'daki SurMerdiveni gibi): merdivenin tepesinden çıkış noktası sur
## yolunun üstü (ladder.gd'nin top_exit'i tepeden 0,7 m geriye, y ≈ 10,2'ye bırakıyordu: yol 9,62; oyuncu 0,6 m düşüyordu).
## Bütün çağrılar (Player tepe çıkışı, tayfa aşması, 40 sn yedeği, boru dönüşü, kare çekimi) aynı noktayı alır.
class MerdivenCikis extends Ladder:
	var cikis := Vector3.INF

	func _init(p_height := 6.0, p_tilt := 15.0, p_color := Color("6a4a2c")) -> void:
		super(p_height, p_tilt, p_color)

	func top_exit() -> Vector3:
		return cikis if cikis != Vector3.INF else super()


var _t11_yedek := 0


## TAŞIMA 11 sondası (=esik_dur, =dis_dur; 26o'daki TAŞIMA-8D sondasının karşılığı): merdivenden çıkan oyuncu mazgal
## açıklığının kenarındaki korkuluğun (eşik) ya da en yakın dişin TEPESİNE konur, giriş bırakılır; 3 sn sonra yolda mı
## (y ≈ 9,62), merdivene yeniden tutundu mu (sonsuz döngü), kaç kez tutundu. Korkuluk ve dişler çarpışmasız: düşer.
func _t11_esik() -> void:
	var yer := Vector3(LADDER_GAP.x - 0.3, WALK_Y + 0.02 + 0.5 + 0.05, WALL_Z - 2.15)
	if GameState.autotest_variant == "dis_dur":
		yer = Vector3(-7.5, WALK_Y + 0.02 + 0.5 + 0.6 + 0.1, WALL_Z - 2.15)
	player.frozen = false
	player.velocity = Vector3.ZERO
	player.global_position = yer
	var tutundu := 0
	var t := 0.0
	while t < 3.0:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		t += get_process_delta_time()
		if player.ladder != null:
			tutundu += 1
			player.ladder = null
	var p := player.global_position
	var yolda := absf(p.y - (WALK_Y + 0.02)) < 0.2 and p.z > WALL_Z - 2.45 and p.z < WALL_Z + 2.0
	print("T11ESIK sonda=%s yer=%s son=%s yolda=%s tutundu=%d" % [GameState.autotest_variant, yer.snapped(Vector3.ONE * 0.01),
		p.snapped(Vector3.ONE * 0.01), yolda, tutundu])
	player.global_position = ladder.top_exit()
	player.frozen = true


func _merdiven(boy: float, egim: float, foot: Vector3) -> Ladder:
	var m := MerdivenCikis.new(boy, egim, Color("b8925c"))      # yeni kesilmiş açık ağaç: karanlık surun önünde seçilmiyordu
	# yol yüzü 9,62; tepe (−6; 10,0; 59,7): çıkış mazgalın ardında, kazanın yanında yolun üstü
	m.cikis = Vector3(foot.x, WALK_Y + 0.1, WALL_Z - 1.4)
	return m

## Haliç surunun bu kesimi (18b'nin parçası gibi): gövde, yürüyüş yolu, mazgallar, kuleler; deniz kapısı ve rıhtım
func _build_wall() -> void:
	var c := Color("cdbd9e")
	# Sur gövdesi deniz kapısında açık (GATE_X ± GATE_HW, rıhtımdan GATE_H yükseğe): iki yan gövde, lento, eşik
	var gl := GATE_X - GATE_HW
	var gr := GATE_X + GATE_HW
	# TAŞIMA 11: çarpışma kutuları aynı; yeni kipte görünüş deniz suru kalemiyle (_yeni_sur), `--eskisur` eskisi
	var eski := SurSet.eski_istendi("38o")
	print("DENIZSET bolum=38o set=%s" % ("eski" if eski else "yeni"))
	var gizli: Array = []
	gizli.append(Props.solid(self, Vector3(gl + 24.0, WALK_Y, 4.0), Vector3((gl - 24.0) * 0.5, WALK_Y * 0.5, WALL_Z), Color.WHITE))
	gizli.append(Props.solid(self, Vector3(24.0 - gr, WALK_Y, 4.0), Vector3((gr + 24.0) * 0.5, WALK_Y * 0.5, WALL_Z), Color.WHITE))
	var lt := QUAY_Y + GATE_H
	gizli.append(Props.solid(self, Vector3(gr - gl, WALK_Y - lt, 4.0), Vector3(GATE_X, (WALK_Y + lt) * 0.5, WALL_Z), Color.WHITE))
	for b: StaticBody3D in gizli:
		Props.set_pattern(b, c, "ashlar")
	var esik := Props.solid(self, Vector3(gr - gl, QUAY_Y - 0.02, 4.0), Vector3(GATE_X, (QUAY_Y - 0.02) * 0.5, WALL_Z), Color.WHITE)
	Props.set_pattern(esik, Color("b8a888"), "cobble")   # rıhtımla aynı düzlemde titreşmesin
	# Surun ve kulelerin taş ayağı suyun dibine iner: duvarın altından yüzülmez
	for r: Rect2 in [Rect2(-24.0, WALL_Z - 2.0, 48.0, 4.0), Rect2(-24.1, WALL_Z - 3.1, 6.2, 6.2), Rect2(17.9, WALL_Z - 3.1, 6.2, 6.2)]:
		(load("res://scripts/level/kiyi.gd") as GDScript).call("temel", self, r, -4.0, 0.0)
	# Kapalı kapı: görünmez engel (şafakta kanatlar açılınca kalkar; EXITCHECK'te hiç konmaz)
	if not GameState.exitcheck:
		_gate_block = Props.solid(self, Vector3(gr - gl, GATE_H, 0.4), Vector3(GATE_X, QUAY_Y + GATE_H * 0.5, WALL_Z - 1.9), Color.WHITE)
		_gate_block.visible = false
	var yol := Props.solid(self, Vector3(48, 0.3, 4.38), Vector3(0, WALK_Y - 0.13, WALL_Z - 0.21), Color.WHITE)
	Props.set_pattern(yol, Color("b8a888"), "cobble")
	if eski:
		for i in 19:
			Props.set_pattern(Props.box(self, Vector3(1.2, 1.1, 0.5), Vector3(-22.5 + i * 2.5, WALK_Y + 0.55, WALL_Z - 2.15), Color.WHITE), Color("a89878"), "ashlar")
	var kule_kutu: Array = []
	for sx: float in [-1.0, 1.0]:
		var kb := Props.solid(self, Vector3(6.2, WALK_Y + 5.0, 6.2), Vector3(sx * 21.0, (WALK_Y + 5.0) * 0.5, WALL_Z), Color.WHITE)
		Props.set_pattern(kb, Color("c8b898"), "ashlar")
		kule_kutu.append(kb)
	# Mazgallarda savunanlar (Venedikli ve Rum)
	for k in 7:
		var x := -16.0 + k * 4.4
		if absf(x - GATE_X) < 1.5:
			continue
		if absf(x - ROW_TO.x) < 2.6:
			continue          # merdivenin ağzı boş (oyuncu buraya çıkar)
		# Askerin yeri en yakın mazgal boşluğunun ortasına çekilir (en çok 0,85 m): merlonlar (1,2 m, 2,5 m aralık) alttan
		# bakınca 1,1 m'lik siper gibi askeri arkasına alıyordu; boşluktaki asker ayaktan merdivenin dibinden de görünür
		var gap_x := roundf((x + 21.25) / 2.5) * 2.5 - 21.25
		_guard_spots.append(Transform3D(Basis(Vector3.UP, PI), Vector3(gap_x, WALK_Y, WALL_Z - 1.4)))
	# Deniz kapısı ve önündeki dar taş rıhtım (üstü y 1,2), iki demir baba
	var rihtim := Props.solid(self, QUAY.size.x * Vector3(1, 0, 0) + Vector3(0, QUAY_Y + 1.0, QUAY.size.y),
		Vector3(QUAY.get_center().x, QUAY_Y * 0.5 - 0.5, QUAY.get_center().y), Color.WHITE)
	Props.set_pattern(rihtim, Color("b8a888"), "ashlar")
	if not eski:
		_yeni_sur(gizli, esik, yol, kule_kutu, rihtim)
	for bx: float in [BOLLARD.x, BOLLARD.x + 7.0]:
		var bb := Props.cyl(self, 0.18, 0.7, Vector3(bx, QUAY_Y + 0.35, BOLLARD.z), Color("3a3a40"), Vector3.ZERO, 8)
		Props.make_solid(bb)
		bb.visible = false
		preload("res://scripts/level/donanma.gd").baba(self, Vector3(bx, QUAY_Y, BOLLARD.z), 0.19, 0.72)
	gate_l = Node3D.new()
	gate_l.position = Vector3(GATE_X - 1.5, QUAY_Y, WALL_Z - 2.25)
	add_child(gate_l)
	if eski:
		Props.box(gate_l, Vector3(1.5, 4.0, 0.12), Vector3(0.75, 2.0, 0), Color("5a3e26"))
	gate_r = Node3D.new()
	gate_r.position = Vector3(GATE_X + 1.5, QUAY_Y, WALL_Z - 2.25)
	add_child(gate_r)
	if eski:
		Props.box(gate_r, Vector3(1.5, 4.0, 0.12), Vector3(-0.75, 2.0, 0), Color("4a3220"))
	if not eski:
		# TAŞIMA 11: kanatlarda demir kuşaklar ve çiviler (SeaWalls kapısıyla aynı dil; düz tahta levha okunuyordu)
		for kn: Array in [[gate_l, 1.0], [gate_r, -1.0]]:
			var lf: Node3D = kn[0]
			var sx: float = kn[1]
			preload("res://scripts/level/donanma.gd").kapi_kanadi(lf, 1.5, 4.0, sx)
	Props.interactable(self, "bollard", Vector3(1.0, 1.0, 1.0), BOLLARD + Vector3(0, 0.5, 0))      # rıhtım yolunu kapatmasın
	# Kazan: yürüyüş yolunun deniz kenarında, merdivenin yanında; denize döndürülür
	fight = WallFight.new()
	add_child(fight)
	var cd := fight.add_cauldron(Vector3(ROW_TO.x - 0.6, WALK_Y, WALL_Z - 1.3), 3802)
	(cd["node"] as Node3D).rotation.y = PI
	_cauldron = cd


var _cauldron: Dictionary
var _gate_block: StaticBody3D


## Rıhtımdan şehre yol. Kapının ardındaki yamaç dik (surun dibinden ~26 m'de 17 m yükselir; yürünmez), o yüzden:
## eşiğin ardında bir sahanlık, surun iç yüzü boyunca batıya yürüyüş yoluna çıkan rampa (eğim ~0,28) ve yürüyüş
## yolundan şehrin düzlüğüne (yamaç düzleşince) çıkan rampa (CITY_RAMP_X). Düzlüğün yüksekliği ışınla bulunur; dünya
## kareler halinde katılaştığı için bulunana kadar beklenir.
const CITY_RAMP_X := -3.4
const INNER_RAMP_END := -17.0      # batı kulesinin (x −17,9) hemen önü
var city_ramp_top := Vector3.ZERO  # yürüyüş yolundaki ağzı (gezinti işareti)
var city_ramp_end := Vector3.ZERO  # şehrin düzlüğündeki ucu


func _build_paths() -> void:
	var stone := Color("b8a888")
	# Sahanlık: eşikle aynı yükseklikte (kapıdan çıkınca durulacak yer)
	Props.set_pattern(Props.solid(self, Vector3(GATE_HW * 2.0 + 1.4, QUAY_Y, 2.0), Vector3(GATE_X - 0.7, QUAY_Y * 0.5, WALL_Z + 3.0), Color.WHITE), stone, "cobble")
	# Surun iç yüzünde yürüyüş yoluna rampa (z WALL_Z+2..+4)
	var r1 := Props.ramp(self, Vector3(GATE_X - GATE_HW - 0.4, QUAY_Y, WALL_Z + 3.0), Vector3(INNER_RAMP_END, WALK_Y + 0.02, WALL_Z + 3.0), 2.0, Color.WHITE)
	Props.set_pattern(r1, stone, "cobble")
	# Yürüyüş yolundan şehrin düzlüğüne rampa: yamacın düzleştiği yeri ışınla bul
	var space := get_world_3d().direct_space_state
	var end := Vector3.ZERO
	for i in 120:
		await get_tree().create_timer(0.25, false).timeout
		var ys := []
		for zz: float in [WALL_Z + 26.0, WALL_Z + 30.0, WALL_Z + 34.0, WALL_Z + 38.0]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(CITY_RAMP_X, WALK_Y + 60.0, zz), Vector3(CITY_RAMP_X, -20.0, zz))
			if player:
				q.exclude = [player.get_rid()]
			var hit := space.intersect_ray(q)
			ys.append((hit["position"] as Vector3).y if not hit.is_empty() else NAN)
		if is_nan(ys[0]):
			continue
		# Eğimi 0,28'i geçmeyen ilk uç
		for k in ys.size():
			var zz: float = WALL_Z + 26.0 + k * 4.0
			if not is_nan(ys[k]) and (ys[k] - WALK_Y) / (zz - WALL_Z - 2.0) <= 0.28:
				end = Vector3(CITY_RAMP_X, ys[k], zz)
				break
		if end == Vector3.ZERO and not is_nan(ys[3]):
			end = Vector3(CITY_RAMP_X, ys[3], WALL_Z + 38.0)
		break
	# Ayağı sahanlığın içinde: yamaç eşiğin bir adım ardında başlıyor, ilk basamaklar toprağın altında kalıyordu
	sokak = SOKAK.kur(self, Transform3D(Basis(), Vector3(GATE_X, QUAY_Y, WALL_Z + 2.5)),
		{"tohum": 3838, "boy": 12.3, "ev_kay": 1.5, "kisiler": KENTLI, "haric": [player.get_rid()] if player else []})
	if end == Vector3.ZERO:
		return
	var r2 := Props.ramp(self, Vector3(CITY_RAMP_X, WALK_Y + 0.02, WALL_Z + 1.6), end + Vector3(0, 0.05, 0.5), 2.4, Color.WHITE)
	Props.set_pattern(r2, stone, "cobble")
	city_ramp_top = Vector3(CITY_RAMP_X, WALK_Y + 0.8, WALL_Z + 2.6)
	city_ramp_end = end


## Deniz kapısının ardındaki sokak (Petrion yamacı gerçekte de merdivenli dar sokaktı): açılan kapıdan çıplak toprak görünüyordu
const KENTLI := [
	{"coat": Color("5a4a3a"), "pants": Color("3a3028"), "beard": true, "hat": "none", "hair": Color("3a2c20")},
	{"coat": Color("7a4438"), "pants": Color("4a3a34"), "skirt": true, "hat": "scarf", "scarf": Color("d8ccb0")},
	{"coat": Color("4a5a48"), "pants": Color("302a26"), "hat": "none", "hair": Color("8a8078"), "mustache": true},
	{"coat": Color("3e4a62"), "pants": Color("34303a"), "skirt": true, "hat": "scarf", "scarf": Color("a89a84")}]
const SOKAK := preload("res://scripts/level/basamakli_sokak.gd")
var sokak: Node3D


const REIS_DUMEN := Vector3(0.9, DECK, 7.4)       # reisin yeri: dümenin yanı, ekseninin sancağı (pruvadakiyle arasına direk girmesin)
const REIS_KUREK := Vector3(0.15, DECK, -0.4)     # kürekte: sıraların arasında, Tolga'nın ve bütün kürekçilerin gözü önünde
const KUREKCI := preload("res://scripts/player/kurekci.gd")
const KurekYeri := preload("res://scripts/player/kurek_yeri.gd")
const KOVALA_INIS := 0.25      # öğlen: kaçan gemilerin yelkeni üstte, kürek tutan eller altta (rad)
const VIEW_BENCH := -1.5       # oturulan yerin bakış yönündeki ilk sıra (teknenin yerelinde)


func _build_boat() -> void:
	galley = SeaBattle.war_galley(self, ROW_FROM, PI, true, true, false)      # baş ıstralyası yok: merdivenin ortasından geçiyordu
	# Oyuncunun oturduğu yerin çevresindeki kürekçi çıkarılır
	var seat := Vector3(1.0, DECK, 4.0)
	var keep: Array = []
	for r: Person in galley.get_meta("rowers"):
		# Sancağın börklü kürekçileri kalkar (uzun börk, oyuncunun durduğu yerden konuşan tayfayı kapatıyordu); yerlerine
		# aşağıda sarıklılar oturur. (Eskiden yerlerine kimse oturmuyordu: o taraftaki kürekler kürekçisiz duruyor, yalnız
		# iskele tarafı çekiyordu.)
		if (r.position - seat).length() < 1.6 or r.position.x > 0.0:
			r.queue_free()
		else:
			keep.append(r)
	galley.set_meta("rowers", keep)
	for o: Node3D in galley.get_meta("oars", []):
		var oz := o.position.z - 0.5
		if o.position.x > 0.0 or Vector2(o.position.x - seat.x, oz - seat.z).length() < 1.6:
			o.remove_meta("manned")
	# İki tarafın tek sıraları da dolar (kürekçisiz kürek dinlenir, havada sallanmaz); Tolga'nın küreğini
	# onun yerinden hayalet kürekçi çeker
	SeaBattle.add_rowers(galley, -1.0, true)
	# Sancağın kürekçileri sarıklı (alçak); oturulan yerin yanı ve bakış yönündeki ilk sıra boş kalır
	# Tayfa (sancakta, z -5,6) oyuncuyla konuşurken aradaki sıralar boş kalır (oturan kürekçi yüzünü kapatıyordu)
	var avoid := [seat, seat + Vector3(0, 0, VIEW_BENCH)]
	for z: float in [-5.5, -4.0, -2.5, -1.0]:
		avoid.append(Vector3(1.0, 0.0, z))
	for odd in [true, false]:
		SeaBattle.add_rowers(galley, 1.0, odd, avoid, "turban")
	SeaBattle.player_oar(galley, Vector3(1.0, DECK, 4.0))
	for g: OarGrip in galley.get_meta("phantoms", []):
		KurekYeri.cevir(g, true)      # sap oturanın önünden geçer, ıskarmozun dikmesi küpeştede
	SeaBattle.bos_kurekleri_bagla(galley)
	# Güvertenin ışığı: direğe asılı kafesli fener ve kıçta reisin feneri (yüzler kaynaksız, dümdüz aydınlıktı). Gölgesiz;
	# gün ağarınca söner (_dawn)
	const DON := preload("res://scripts/level/donanma.gd")
	DON.fener(galley, Vector3(0.0, DECK + 1.5, -2.6), 0.1)
	DON.fener(galley, Vector3(0, 3.35, 6.95), 0.17)
	DON.fener(galley, Vector3(1.0, DECK + 0.02, -8.6), 0.1)      # pruvada: kalkan merdiven ve tırmanan tayfa karanlık surun önünde seçilmiyordu
	for y: Array in [[Vector3(0.0, DECK + 1.6, -2.2), 0.9, 5.5], [Vector3(0.0, 2.9, 6.1), 1.5, 9.0], [Vector3(0.95, DECK + 0.7, -8.0), 1.7, 9.5]]:
		var l := OmniLight3D.new()
		l.light_color = Color("ffa856")
		l.light_energy = y[1]
		l.omni_range = y[2]
		l.omni_attenuation = 1.3
		l.shadow_enabled = false
		l.position = y[0]
		galley.add_child(l)
		_fener_isigi.append(l)
	# Küpeşte kalkanları (siper), direk dibinde kum kovası
	for z: float in [-4.0, 0.0, 4.0]:
		# ASCI 44: düz tahta diskti; bordaya asılı gerçek hasır kalkan
		var kn := Node3D.new()
		galley.add_child(kn)
		kn.position = Vector3(1.86, DECK + 0.62, z)
		kn.rotation_degrees.y = 90.0
		kn.scale = Vector3.ONE * 1.3
		load("res://scripts/npc/kavrama.gd").model_tak(preload("res://scripts/level/battle_extras.gd").kalkan(kn, Color("8a2b22")), "shield_osm")
	_sand = Node3D.new()
	_sand.position = Vector3(0.45, DECK, -7.0)      # ateşle (z −3) merdivenin arasında: kovaya alevin içinden gidiliyordu (iskelede merdiven yatıyor)
	galley.add_child(_sand)
	_yatik_merdiven()
	if Mutfak.esya(_sand, "esya_kova", Vector3.ZERO, Vector3(0.42, 0.5, 0.42), 25.0) == null:
		Props.cyl(_sand, 0.18, 0.36, Vector3(0, 0.18, 0), Color("6a4a2c"), Vector3.ZERO, 12, 0.21)
	# Kova modelinin içi suydu: kum, suyun üstünü örten bombeli dolgu
	preload("res://scripts/level/moloz.gd").dolgu(_sand, Vector3(0, 0.395, 0), 0.165, 0.045, Color("b89a66"), 6)
	Props.interactable(_sand, "sand", Vector3(1.0, 1.2, 1.0), Vector3(0, 0.6, 0))
	reis = Person.new({"coat": Color("3a5a78"), "pants": Color("e8e0d0"), "hat": "turban", "mustache": true, "beard": true, "skin": Color("c89070")})
	reis.set_meta("spk", "SPK_PATROL")
	reis.position = REIS_DUMEN
	galley.add_child(reis)
	reis.look_target = player
	old_sailor = Person.new({"coat": Color("6a5040"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "beard": true,
		"hair": Color("b0b0a8"), "skin": Color("c08868")})
	old_sailor.set_meta("spk", "SPK_SAILOR2")
	old_sailor.set_meta("gderi_tip", "osm_deveci")      # yıpranmış, kaytan sarıklı ihtiyar (genç tayfanın ikizi olmasın)
	# Direğin (z −3) sancak önünde: oturulan yerden (x 1, z 4) bakınca direğin arkasında kalmasın; iskele küreğinin
	# sapından (x −0,8, z −5) da uzak
	old_sailor.position = OLD_POST + Vector3(0, DECK, 0)
	galley.add_child(old_sailor)
	sailor = Person.new({"coat": Color("7a4a3a"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "skin": Color("d9a07a")})
	sailor.set_meta("spk", "SPK_SAILOR")
	sailor.position = Vector3(1.4, DECK, -5.6)        # oyuncunun arkasında, sancakta (merdivene de kovaya da bakarken görüşü kapatmasın)
	galley.add_child(sailor)


## Baskın merdiveni yol boyunca güvertede, iskele yanında yatar; iki tayfa başında çömelir ve surun dibinde onu kaldırır
## (merdiven pruvada yoktan belirip kendi kendine doğruluyordu)
const YATIK := 2.0              # güvertede yatarken dönüşü (radyan)
const YATIK_X := 0.5             # direğin (x 0) yanından geçsin diye iskeleye kayıklığı
var _yatan: Node3D
var _merdivenci: Array[Person] = []


func _merdiven_olcu() -> Array:
	var foot := ROW_TO + Vector3(0, DECK, 9.4)
	var d := Vector3(foot.x, WALK_Y + 0.4, WALL_Z - 2.3) - foot
	return [d.length(), rad_to_deg(atan2(d.z, d.y)), foot]


func _yatik_merdiven() -> void:
	var o := _merdiven_olcu()
	_yatan = Node3D.new()
	galley.add_child(_yatan)
	_yatan.position = Vector3(-YATIK_X, DECK + 0.1, -9.4)
	_yatan.rotation.x = YATIK - deg_to_rad(float(o[1]))
	Ladder.agac(_yatan, float(o[0]), Color("b8925c"))
	for k in 2:
		var cl := Person.new({"coat": [Color("7a4a3a"), Color("5a6a7a")][k], "pants": Color("e8e0d0"), "hat": "azap", "mustache": true})
		cl.set_meta("climber", true)
		cl.set_meta("no_talk", true)
		cl.position = [Vector3(-0.55, DECK, -10.1), Vector3(0.35, DECK, -8.5)][k]
		cl.rotation.y = [0.0, -PI * 0.5][k]
		galley.add_child(cl)
		cl.set_activity("crouch")
		_merdivenci.append(cl)


## Kaldırış: biri ayağa basar, öteki uçtan tutup merdivenin altında pruvaya yürüyerek diker; iki el hep dikmelerde
func _merdiveni_kaldir(sure: float) -> void:
	var a := _merdivenci[0]
	var b := _merdivenci[1]
	for c: Person in _merdivenci:
		c.reparent(self)
		c.set_activity("")
	var x0 := ladder.position.x
	var egim := deg_to_rad(float(_merdiven_olcu()[1]))
	a.global_position = Vector3(a.global_position.x, galley.position.y + DECK, a.global_position.z)
	a.rotation.y = PI                  # tekneye (kıça) dönük, ayağı ayağıyla tutar
	b.rotation.y = PI
	var yer := galley.to_global(Vector3(-YATIK_X, DECK, -3.4))
	var yt := b.create_tween()
	yt.tween_property(b, "global_position", yer, 1.0)
	yt.parallel().tween_property(a, "global_position", ladder.position + Vector3(0, 0, 0.55), 0.6)
	await yt.finished
	b.rotation.y = 0.0                 # merdivene, sura döner
	for c: Person in _merdivenci:
		c.rig.lock += 1
	Audio.sfx("wood_creak", -4.0, 0.8)
	var t := 0.0
	while t < sure and is_instance_valid(ladder):
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t = minf(sure, t + get_process_delta_time())
		var k := t / sure
		k = k * k * (3.0 - 2.0 * k)
		ladder.rotation.x = lerpf(YATIK, 0.0, k)
		ladder.position.x = lerpf(x0, ROW_TO.x, smoothstep(0.62, 0.95, k))      # direği geçince ortaya kayar
		var aci := PI * 0.5 - (ladder.rotation.x - egim)      # merdivenin güverteyle açısı
		var uz := clampf(1.95 / maxf(tan(maxf(aci, 0.05)), 0.05), 0.6, 6.0)
		b.global_position = Vector3(ladder.position.x, galley.position.y + DECK, ladder.position.z - uz)
		a.global_position.x = ladder.position.x
		var sag := ladder.global_transform.basis.x.normalized() * (Ladder.WIDTH * 0.5)
		for q: Array in [[b, clampf(uz / maxf(cos(aci), 0.3), 1.6, 6.2)], [a, 0.75]]:
			var kim: Person = q[0]
			var m := ladder.point_at(float(q[1]))
			var sagda := kim.global_transform.basis.x.dot(sag) > 0.0
			Rig.reach(kim.rig.arm_l, kim.rig.elbow_l, m + sag * (1.0 if sagda else -1.0), Vector3.DOWN)
			Rig.reach(kim.rig.arm_r, kim.rig.elbow_r, m - sag * (1.0 if sagda else -1.0), Vector3.DOWN)
	for c: Person in _merdivenci:
		c.rig.lock = maxi(0, c.rig.lock - 1)


var _sand: Node3D
var _fener_isigi: Array = []


func _build_ships() -> void:
	# Kaçan Hristiyan gemileri (öğlene kadar Haliç'in doğusunda, zincire yakın): iki Ceneviz gemisi, üç Venedik kadırgası
	for i in 2:
		var s := SeaBattle.carrack(self, Vector3(70.0 + i * 16.0, 0, 34.0 + i * 6.0), -PI * 0.5, 6, 3810 + i)
		ships.append(s)
	for i in 3:
		var g := SeaBattle.war_galley(self, Vector3(60.0 + i * 12.0, 0, 22.0 + (i % 2) * 6.0), -PI * 0.5, false, false)
		preload("res://scripts/level/donanma.gd").venedik_sancagi(g, Vector3(0, DECK + 9.9, -3.0), Vector3.BACK)
		SeaBattle.tayfa_kalabalik(g, [g], true)
		ships.append(g)
	for s in ships:
		s.visible = false
		preload("res://scripts/level/donanma.gd").gizli_tayfa_uyut(s)


# ---------------------------------------------------------------- surdaki savunanlar

const OKCU_X := [-13.75, -1.25, 3.75, 8.75]      # mazgal boşluklarının ortası (mızraklı nöbetçilerin arasındakiler)
const CATALCI_AT := Vector3(-8.9, WALK_Y, WALL_Z - 1.45)      # merdivenin solundaki mazgal


func _build_savunanlar() -> void:
	for i in OKCU_X.size():
		var a := _savunan(Vector3(OKCU_X[i], WALK_Y, WALL_Z - 1.45), [Color("2e4a6a"), Color("5a6a7a"), Color("5a2a6a"), Color("6a5a3a")][i])
		# Venedikli tayfa arbaletli, Rum savunan yaylı. Oyuncuya kendi başlarına atmazlar (pay 0): yaylımı bölüm verir
		var n: Node = NISANCI.tak(a, player, {"silah": "arbalet" if i % 2 == 0 else "yay", "pay": 0.0, "hasar": 0.0,
			"bekle": Vector2(3.5, 7.0), "menzil": 70.0, "yurur": false, "nisan": 1.35 + i * 0.17})
		n.connect("atti", _ok_cikti.bind(n))
		_okcular.append(n)
	_catalci = _savunan(CATALCI_AT, Color("7a2a24"))
	# Ardlarında iki meşale: karanlık surda nişan alanlar denizden seçilsin (ok boş karanlıktan geliyor sanılıyordu)
	for x: float in [-12.2, 6.2]:
		Night.torch(self, Vector3(x, WALK_Y, WALL_Z - 0.2), 2.1)
	DOST.tak(reis, player, {"is": true, "izle": false})
	DOST.tak(old_sailor, player, {"is": true, "izle": false})
	DOST.tak(sailor, player, {"izle": false})


func _savunan(at: Vector3, ceket: Color) -> Soldier:
	var a := Soldier.new(ceket, "stand", "helm")
	a.set_meta("no_talk", true)
	a.set_meta("climber", true)
	add_child(a)
	a.global_position = at
	a.rotation.y = PI
	return a


## Merdiven evresinde okçular bizim tayfaya atar (oyuncuya değil: elleri merdivende); false: susar
func _okcu_ates(on: bool) -> void:
	for n: Node in _okcular:
		n.set("dost", [reis, sailor, old_sailor] if on else [])
		if on:
			n.call("surdur")
		else:
			n.call("dur")


var _yay_hedef := {}             # okçu (Nisanci) -> teknenin yerelinde nişan noktası
var _yay_ana: Node               # oyuncuya nişan alan
var _yay_in := INF               # oyuncuya gelen okun inişine kalan süre (INF: daha yaydan çıkmadı)
var _yay_yer := Vector3.INF


## Yaylım: dört okçu birden nişan alır (gözle görülür); en yakını oyuncuya, öbürleri güverteye ve yana
func _yaylim() -> void:
	_yay_hedef.clear()
	_yay_ana = null
	_yay_in = INF
	var sira := _okcular.duplicate()
	sira.sort_custom(func(a: Node, b: Node) -> bool:
		return absf((a.get("kisi") as Node3D).global_position.x - galley.position.x) < absf((b.get("kisi") as Node3D).global_position.x - galley.position.x))
	var yan := [Vector3(0.1, DECK, -6.6), Vector3(-2.9, -0.2, 1.5), Vector3(0.0, DECK, 0.8)]
	var k := 0
	for n: Node in sira:
		n.call("surdur")
		if not bool(n.call("at_simdi", galley.to_global(Vector3(1.0, DECK + 1.05, 4.0)))):
			continue
		if _yay_ana == null:
			_yay_ana = n
			_yay_yer = (n.get("kisi") as Node3D).global_position + Vector3(0, 1.4, 0)
			_yay_hedef[n] = Vector3(1.0, DECK + 1.05, 4.0)
		else:
			_yay_hedef[n] = yan[k % yan.size()]
			k += 1


## Nişan tekneyle gider (tekne yürüyor); çömelene gelen ok küpeştedeki kalkana, çömelmeyene gelen göğse
func _yay_nisan(crouch: bool) -> void:
	for n: Node in _yay_hedef:
		if not is_instance_valid(n) or str(n.get("durum")) != "nisan":
			continue
		var l: Vector3 = _yay_hedef[n]
		if n == _yay_ana:
			l = Vector3(1.74, DECK + 0.68, 3.7) if crouch else Vector3(1.0, DECK + 1.05, 4.0)
		var g := galley.to_global(l)
		var u: float = n.call("_ucus", n.call("_el_yeri"), g)
		n.set("_nokta", g + Vector3(0, 0, _row_speed * u))


## Okçunun oku elinden çıktı: inişte güvertedeyse tekneye saplanır (tekneyle gider), denizdeyse sıçratıp batar
func _ok_cikti(_yer: Vector3, n: Node) -> void:
	var kok: Node = get_tree().current_scene if get_tree().current_scene else get_tree().root
	var u := kok.get_child(kok.get_child_count() - 1)
	if not ("omur" in u and "model" in u):
		return
	var sure: float = u.get("omur")
	if n == _yay_ana and _yay_in == INF and phase == "row":
		_yay_in = sure
	get_tree().create_timer(sure, false).timeout.connect(_ok_indi.bind(u.get_instance_id(), n == _yay_ana and phase == "row"))


func _ok_indi(id: int, bana: bool) -> void:
	var u := instance_from_id(id) as Node3D
	if u == null or not is_instance_valid(galley) or not is_instance_valid(u.get("model")):
		return
	if bana and not _comelik:
		u.queue_free()              # göğse geldi: havada asılı ok kalmaz
		return
	var l := galley.to_local(u.global_position)
	if absf(l.x) < 1.95 and l.z > -11.0 and l.z < 10.0:
		(u.get("model") as Node3D).reparent(galley)
		if not bool(u.get("_bitti")):
			u.call("_sil", 14.0)
		NISANCI.ses_at(galley, "ok_tahta", -5.5)
	else:
		var at := Vector3(u.global_position.x, 0.0, u.global_position.z)
		Vfx.water_ring(self, at, 0.0, 0.05, 0.5, 0.8, 0.5)
		Vfx.water_drops(self, at, 0.0, 3, 0.8, 0.014)
		u.queue_free()


## Savunan sur yolunda koşarak çekilir, kulenin ardında kaybolur
func _kac(kim: Node3D, yol: Array) -> void:
	if not is_instance_valid(kim) or kim.has_meta("kacti"):
		return
	kim.set_meta("kacti", true)
	Stage.grip_release(kim)
	if kim is Person:
		(kim as Person).set_activity("")
	elif kim.get("rig"):
		kim.get("rig").activity = ""
	var tw := kim.create_tween()
	var once := kim.global_position
	for q: Vector3 in yol:
		tw.tween_property(kim, "global_position", q, maxf(0.2, once.distance_to(q) / 3.2))
		once = q
	tw.tween_callback(kim.hide)


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	reis.position = REIS_KUREK      # kıçta, oyuncunun arkasında duruyordu: ona dönünce ne kürek ne kürekçiler ne sur görünüyordu
	await hud.card([[tr("UI_CH38O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH38O_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	player.pinned = true
	# Kürekte iki el kürekte (sağ eldeki eşya cepte); ayakta el açık (29O ile aynı kural, _process)
	_seat()
	_kurege_bak(galley.to_global(REIS_KUREK), 0.34)      # iki eli sapta, reis karşısında, sur arkada
	_capture_mouse()
	await hud.fade_to(0.0, 1.0)
	await hud.say("SPK_NIHAT", "D38O_N_01")
	# Kalan açılış sözleri kürek çekilirken söylenir (kırk saniye yalnız "Dinle" yazıyordu); tekne sözler bitene dek ağır gider
	_phase_banner("UI_B38O_ROW_T", "UI_B38O_ROW")
	await _row([["SPK_TOLGA", "D38O_T_01"],
		["SPK_PATROL", "D38O_R_01_TOLD" if str(GameState.chapter_outcomes.get(19, "")) == "19O.1" else "D38O_R_01"],
		["SPK_TOLGA", "D38O_T_R1"], ["SPK_NIHAT", "D38O_N_BRIEF"]])
	await _ladder_phase()
	await _climb()
	await _dawn()
	await _rope_phase()
	await _rescue()
	await _petrion()
	await _chase()
	await _end_text()
	await _end_chapter()


## Bakış küreğin sapına ve ötesindeki hedefe iner; inis: ufkun altına kaç rad
func _kurege_bak(hedef: Vector3, inis: float, sn := 0.0) -> void:
	for g: OarGrip in galley.get_meta("phantoms", []):
		KurekYeri.bak(player, g, hedef, sn, inis)


func _seat(goz := true) -> void:
	if goz:
		player.eye_height = 1.15
	player.global_position = galley.to_global(Vector3(1.0, DECK + 0.05, 4.0))


func _stand(local: Vector3) -> void:
	player.pinned = false
	player.eye_height = Player.EYE
	player.global_position = galley.to_global(local + Vector3(0, DECK + 0.05, 0))


## Her evrenin başında üstte kısa bir pano: kaçıncı iş, ne (başlık) ve neden (tek satır). Birkaç saniye sonra söner.
## right: pano sağ üste yerleşir (merdiven evresi: ortadaki pano merdivendeki tayfaları kapatıyordu)
func _phase_banner(title_key: String, why_key: String, secs := 6.0, right := false) -> void:
	_banner_right = right
	if is_instance_valid(_banner):
		_banner.queue_free()
	var p := hud._panel()
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 4)
	p.add_child(box)
	var tl := hud._label(tr(title_key), 26, Color("ffd24a"))
	tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(tl)
	var wl := hud._label(tr(why_key), 19, Color(1, 1, 1, 0.92))
	wl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wl.custom_minimum_size.x = 640.0
	box.add_child(wl)
	hud.add_child(p)
	_banner = p
	p.modulate.a = 0.0
	p.reset_size()
	_place_banner()
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.35)
	tw.tween_interval(secs)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)


## Pano ekranın ortasında, hedef kutusunun altında (hedef iki-üç satır olunca üstüne binmesin); _process her karede çağırır
func _place_banner() -> void:
	if not is_instance_valid(_banner):
		return
	var vs := get_viewport().get_visible_rect().size
	var y := 186.0
	var ob: Control = hud._objective_box
	if ob and ob.visible:
		y = maxf(y, ob.get_global_rect().end.y + 14.0)
	_banner.position = Vector2((vs.x - _banner.size.x) * 0.5, y)
	if _banner_right:
		_banner.position = Vector2(vs.x - _banner.size.x - 24.0, 112.0)
	_banner.visible = not hud._qte.visible        # ani uyarı (QTE) aynı yerde: o sırada pano çekilir


## Ayasofya'nın kubbesinin sahnedeki yeri (dünya koordinatından, şehrin düğümüyle çevrilir)
func _aya_pos() -> Vector3:
	var w: Vector3 = World1453.LANDMARKS["ayasofya"]
	return world.to_global(Vector3(w.x, World1453.ground_h(w.x, w.z) + 34.0, w.z))


## tr(key) % args; anahtar henüz çevrilmemişse (biçim yeri yok) çökmeden anahtarı ve değerleri yazar
static func _fmt(key: String, args: Variant) -> String:
	var t: String = GameState.tr_pad(key)          # kol oyuncusu tuş yerine düğme görür
	if t == key or not t.contains("%"):
		return "%s %s" % [t, str(args)]
	return t % args


static func _mmss(sec: float) -> String:
	var s := maxi(0, ceili(sec))
	return "%d:%02d" % [s / 60, s % 60]


# ---------------------------------------------------------------- 1. kürek

var _row_d := 0.0
var _row_speed := 0.0


var _giris_soz := false          # açılış sözleri sürüyor: reis "sessiz" derken tekne ağır ağır süzülür

func _kurek_sozu(giris: Array) -> void:
	_giris_soz = not GameState.autotest
	await hud.say_chain(giris)
	_giris_soz = false
	await hud.say_chain([["SPK_PATROL", "D38O_R_02"]])


func _row(giris: Array) -> void:
	phase = "row"
	_strokes.clear()
	meter.enabled = true
	player.frozen = false
	hud.set_objective(_fmt("UI_OBJ38O_ROW2", beats_good), Vector3(-6.0, 6.0, WALL_Z))
	var warn := -1.0
	var next_volley := 8.0
	var yaylim := 0
	var crouch_pen := 0
	# Reisin kürek sözü kürek çekilirken söylenir (eskiden bir dakikalık açılışın sonundaydı)
	_kurek_sozu(giris)
	var t := 0.0
	var total := ROW_FROM.distance_to(ROW_TO)
	while _row_d < total - 0.05 and (t < 210.0 or not GameState.autotest):      # oyuncu yalnız varınca çıkar (merdiven açık suda kalkabiliyordu)
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		var crouch := Input.is_action_pressed("dive") or (GameState.autotest and warn >= 0.0)
		_comelik = crouch
		_kurek_cek(crouch, dt)
		player.eye_height = lerpf(player.eye_height, 0.7 if crouch else 1.15, minf(1.0, dt * 10.0))
		if Input.is_action_just_pressed("jump") and not crouch:
			meter.press()
		while _strokes.size() > 0:
			var good: bool = _strokes.pop_front()
			if crouch:
				crouch_pen += 1
				continue        # çömelirken kürek bırakılır: vuruş sayılmaz
			beats_done += 1
			if good:
				beats_good += 1
				if beats_good % 6 == 0:
					hud.bark("SPK_PATROL", "D38O_R_ROW_OK", 2.0)
			else:
				Audio.sfx("tahta_kilic", -13.5, 0.90)       # kürekler çarpışır
				galley.rotation.z = 0.05
				hud.bark("SPK_PATROL", "D38O_R_ROW_BAD", 2.0)
			hud.set_objective(_fmt("UI_OBJ38O_ROW2", beats_good), Vector3(-6.0, 6.0, WALL_Z))
		var target := (1.0 + 1.6 * meter.speed_factor()) if not crouch else 0.3
		if hud.chain_busy():
			# Reis konuşurken ağır ağır, ama hız yine vuruşa bağlı: iyi çeken belirgin hızlanır
			var iyi := clampf((meter.speed_factor() - 0.35) / 0.65, 0.0, 1.0)
			target = minf(target, (lerpf(0.4, 0.85, iyi) if _row_d < ROW_SOZ else lerpf(0.08, 0.2, iyi)) if _giris_soz and t < 120.0 else 1.3)
		_row_speed = move_toward(_row_speed, target, dt * 1.2)
		_row_d = minf(_row_d + _row_speed * dt, total)
		galley.position = ROW_FROM.lerp(ROW_TO, _row_d / total) + Vector3(0, sin(_t * 1.3) * 0.05, 0)
		galley.rotation.z = lerpf(galley.rotation.z, 0.0, dt * 2.0)
		SeaBattle.row_oars(galley, meter.phase, true)
		_seat(false)      # göz yukarıda yürüyor: burada 1,15'e yazılınca çömelme görünmüyordu
		# İki ok yaylımı: biri yolun ortasında, biri sura yakın. Okçular mazgalda görünür biçimde nişan alır
		if warn < 0.0:
			next_volley -= dt
			if next_volley <= 0.0 and not hud.chain_busy() and _row_d < total - 7.0 and (yaylim == 0 or (yaylim == 1 and _row_d > ROW_SOZ + (total - ROW_SOZ) * 0.6)):
				yaylim += 1
				warn = 0.0
				_yaylim()
				reis.set_activity("crouch")      # o da küpeştenin dibine iner
				hud.set_qte(GameState.tr_pad("UI_QTE38O_COVER"))
				hud.bark("SPK_SAILOR", "D38O_S_ARROW", 2.0, true)
		else:
			warn += dt
			_yay_nisan(crouch)
			_yay_in -= dt
			if _yay_in <= 0.0 or warn > 6.0:
				var geldi := _yay_in <= 0.0
				warn = -1.0
				reis.set_activity("")
				_yay_in = INF
				next_volley = 3.0
				hud.set_qte("")
				if geldi and not crouch:
					arrows += 1
					player.hurt(25.0 if yaylim == 1 else 15.0, _yay_yer)
					hud.bark("SPK_TOLGA", "D38O_T_ARROW_HIT", 2.5)
				elif geldi:
					hud.bark("SPK_SAILOR", "D38O_S_ARROW_OK", 2.0)
	meter.enabled = false
	hud.set_qte("")
	hud.set_objective("")
	SeaBattle.row_oars(galley, 0.0, false)
	_reis_dumene()
	player.frozen = true
	player.eye_height = 1.15
	_comelik = false
	while hud.chain_busy():
		await get_tree().process_frame


## Yanaşınca reis sıraların arasından dümenine yürür (Tolga'nın oturağının iskelesinden geçer)
func _reis_dumene() -> void:
	reis.set_activity("")
	for y: Vector3 in [Vector3(-0.1, DECK, 5.8), REIS_DUMEN]:
		await Stage.approach(reis, galley.to_global(y), 0.0, 1.5)
	if is_instance_valid(reis):
		reis.look_target = player


## Çömelen Tolga küreği bırakır: sap küpeşteden dışarı kayar (göz hizasına kalkan sap görüşü kapatıyordu)
var _kurek_kay := 0.0


func _kurek_cek(on: bool, dt: float) -> void:
	var phs: Array = galley.get_meta("phantoms", [])
	if phs.is_empty() or not is_instance_valid(phs[0]) or (phs[0] as OarGrip).oars.is_empty():
		return
	var ku := (phs[0] as OarGrip).oars[0]["node"] as Node3D
	var once := _kurek_kay
	_kurek_kay = move_toward(_kurek_kay, 1.0 if on else 0.0, dt * 5.0)
	ku.position.x += (_kurek_kay - once) * 0.85 * signf(ku.position.x)


# ---------------------------------------------------------------- 2. merdiven

var _fork_window := -1.0
var _fire_t := -1.0
var _pot_thrown := false
var _fires: Array = []
var _has_sand := false
var _holding := true
var _hold_left := HOLD_TIME


## Merdivenin ayağını tutuş (yayma P3): Tolga ayağın dibine çömelir, iki eli bir basamakta (eskiden 1,6 m geride
## duruyordu; sol el havada, sağ elde makine). Bakış girişte bir kez, yumuşakça merdivenin yukarısına çevrilir (tırmanan
## tayfa ve çatalın geldiği mazgal kadrajda); sonra oyuncu serbestçe bakar (eller merdivende kalır).
const BRACE_AT := Vector3(0.0, 0.0, -9.35)     # galley yereli: ayağın (z −9,4) dibi (22 cm gerideyken kol yetişmiyor, eller hiç görünmüyordu)
const BRACE_EYE := 1.0                          # çömelmiş göz yüksekliği
const BRACE_LOOK := 1.95                        # girişte bakılan nokta: merdiven boyunca (m); 39° yukarı
const KALDIR := 0.55                            # merdiven kaldırılırken tekneye doğru yatıklığı (radyan)
## Eller dikmeyi değil basamağı tutar: yukarı bakınca yatık dikme ön kola koşut uzanıyor, yumruk onu saramıyordu (30o ile aynı).
## Sıra: önce gözün hemen üstündeki; bakış inince alttakiler
const BRACE_BASAMAK: Array[int] = [3, 2, 1]
const BRACE_ARA := 0.24                         # ellerin merdivenin ortasından uzaklığı (m)
const BRACE_EL_Y := Vector2(-0.42, 0.0)         # basamağın kameradaki yüksekliği: dışına çıkınca eller öbür basamağa geçer (m)
const BRACE_SALIN := 0.25                       # merdiven yatınca, baş dönünce gövdenin merdivenin ortasına kayması (en çok, m)
## Tırmanan iki tayfanın merdivendeki yeri (m): 3,5 ve 7,0 m (merdiven 10 m). Ayağın dibinden (kamera 2 m'de, merdiven 25°
## yaslı) bakınca ikisi de 58-71° yükseklik açısında; bakış 42°'ye çevrilince baştan ayağa kadrajın üst üçte birinde, mazgalla
## birlikte görünür (4,4 ve 7,4 m'de ikincisi öndekinin arkasında kapalı kalıyordu). Basamaktaki iki el kadrajın alt yarısında.
const CLIMB_AT := 3.5
const CLIMB_GAP := 3.5
const CLIMB := preload("res://scripts/npc/climb_anim.gd")
## Tırmanan tayfa: {"ca": tırmanma animasyonu, "next": bir sonraki hamlenin zamanı, "over": mazgala geçti mi}
var _crew: Array = []


## Tayfa tutma süresi boyunca canlıdır: üstteki merdivenin tepesine (çatalın geldiği mazgalın dibine) kadar basamak
## basamak çıkar, alttaki onun 2,9 m altına kadar izler. Merdiven sallanınca (ibre kenarda), çatal tepeyi iterken ve
## ateş sırasında (merdiven boşta) iki elle tutunup gövdesini merdivene yapıştırır, başını eğer; sakinleşince yeniden çıkar.
func _crew_tick(t: float, dt: float) -> void:
	var shaky := absf(_bal) > 0.45 or _fork_window >= 0.0 or not _holding
	for i in _crew.size():
		var c: Dictionary = _crew[i]
		var ca: Node = c["ca"]
		if not is_instance_valid(ca) or ca.state != "climb":
			continue
		ca.brace = move_toward(ca.brace, 1.0 if shaky else 0.0, dt * 3.0)
		if shaky:
			ca.goal = floorf(ca.s + 0.999) if ca.s - floorf(ca.s) > 0.5 else floorf(ca.s)     # adımı bitirir ya da geri yerleşir
			c["next"] = maxf(float(c["next"]), t + 1.2)
			continue
		if t < float(c["next"]):
			continue
		# Hamle: 1-2 basamak çıkar, sonra soluklanır: alttaki 3,5 m'den tutma süresi boyunca yavaş yavaş yükselir, üstteki
		# çatalın geldiği tepenin iki basamak altında bekler, son çeyrekte en üst basamaklara çıkar (mazgala geçişe hazır)
		var lim: float = ca.max_step()
		if i == 1 and t < HOLD_TIME * 0.75:
			lim -= 2.0
		if i == 0 and _crew.size() > 1:
			var up: Node = (_crew[1] as Dictionary)["ca"]
			if is_instance_valid(up) and up.state == "climb":
				lim = minf(lim, up.s - roundf(2.9 / Ladder.RUNG))
		ca.goal = clampf(floorf(ca.s) + float(randi_range(1, 2)), 0.0, maxf(floorf(ca.s), lim))
		c["next"] = t + 3.4 + randf() * 1.6


## Kayıştan sonra: güvertede doğrulup merdivene yeniden tutunur (oyuncunun başının üstünden; eski yerinden merdivene geçer)
func _crew_remount(climbers: Array) -> void:
	for k in climbers.size():
		var cl: Person = climbers[k]
		if not is_instance_valid(cl) or not is_instance_valid(ladder):
			continue
		var ca := CLIMB.attach(cl, ladder, 2.3 + k * 1.1, "38o")
		ca.side = 0.12 if k == 0 else -0.12
		ca.speed = 1.1
		ca.blend_from(cl.global_position, 0.7)
		if k < _crew.size():
			_crew[k]["ca"] = ca
			_crew[k]["next"] = _t + 1.5


## Tutma bitince: tayfa tepeden mazgala geçer (bacağını atar, içeri çekilir) ve sur yolunda merdivenin ağzından
## ayrılır; sonra oyuncu tırmanır (yolu açık). Üstteki önce, alttaki tepeye varınca.
func _crew_over(climbers: Array) -> void:
	for k in [1, 0]:
		if k >= climbers.size():
			continue
		var cl: Person = climbers[k]
		var ca: Node = CLIMB.of(cl)
		if not is_instance_valid(cl) or ca == null:
			continue
		ca.brace = 0.0
		ca.speed = 1.6
		ca.goal = ca.max_step()
		_crew_mantle.call_deferred(cl, ca, k)


func _crew_mantle(cl: Person, ca: Node, k: int) -> void:
	var limit := 12.0
	while is_instance_valid(ca) and is_instance_valid(ladder) and not ca.at_top() and limit > 0.0:
		await get_tree().process_frame
		while is_inside_tree() and get_tree().paused:      # menüde süre işlemez
			await get_tree().process_frame
		limit -= get_process_delta_time()
	if not is_instance_valid(cl) or not is_instance_valid(ladder):
		return
	var to := ladder.top_exit() + Vector3(0, -0.1, 0)
	if is_instance_valid(ca):
		ca.mantle(to, -ladder.front_dir(), 1.7)
		await get_tree().create_timer(1.8, false).timeout
	if not is_instance_valid(cl):
		return
	# Sur yolunda mazgalın ağzını tutarlar: biri doğudaki nöbetçiyi geri sürer, biri şehir yanını kollar (eskiden yukarı
	# çıkan tayfa yok oluyordu, oyuncu surda düşmanların arasında tek başına kalıyordu)
	cl.set_activity("")
	_kilic(cl)
	_surdakiler.append(cl)
	# İki mızraklı nöbetçi onları kazandan beş metre doğuda karşılar: kazancı bu yüzden boşta kalır, yağ merdivene iner
	if k == 1:
		_kac((_cauldron["men"] as Array)[0], [Vector3(-8.6, WALK_Y, WALL_Z + 0.9), Vector3(-17.0, WALK_Y, WALL_Z + 0.9)])
		if _okcular.size() > 1 and is_instance_valid(_okcular[1]):
			_okcular[1].call("dur")
			var ok: Node3D = _okcular[1].get("kisi")
			ok.create_tween().tween_property(ok, "global_position", Vector3(2.5, WALK_Y, WALL_Z - 1.45), 1.1)
	var z := WALL_Z - 0.25 if k == 1 else WALL_Z + 1.15
	var g: WallGuard = guards[2 if k == 1 else 3] if guards.size() > 3 else null
	if is_instance_valid(g):
		g.player = null                 # gözü karşısındaki tayfada (oyuncuya dönüp duruyordu)
		g.create_tween().tween_property(g, "global_position", Vector3(0.75, WALK_Y, z), 1.2)
	var aside := Vector3(-1.15, WALK_Y, z)
	cl.face_toward(aside + Vector3(0, 1.5, 0))
	var tw := cl.create_tween()
	tw.tween_property(cl, "global_position", aside, cl.global_position.distance_to(aside) / 3.4)
	await tw.finished
	if is_instance_valid(g):
		_carpis(cl, g)


## Yalın kılıç sağ ön kolda (Duelist ile aynı bağ): Person.equip'te kılıç yok, eli boş dikiliyorlardı
func _kilic(cl: Person) -> void:
	var er: Node3D = cl.rig.elbow_r if cl.rig else null
	if er == null:
		return
	var m := Node3D.new()
	m.position = Vector3(0, -0.26, 0.02)
	m.rotation_degrees = Vector3(90, 0, 0)
	er.add_child(m)
	var kl := preload("res://scripts/combat/blades.gd").kilij(m)
	kl.scale = Vector3.ONE * 1.25
	m.set_meta("esya_tur", "sword")
	m.set_meta("esya_kok", kl)
	cl.set_meta("armed", true)


## Tayfa kılıçla, nöbetçi mızrakla: sırayla hamle, çelik sesi; biri çekilene dek
func _carpis(cl: Person, g: WallGuard) -> void:
	while is_instance_valid(cl) and is_instance_valid(g) and not g.has_meta("cekildi") and not cl.has_meta("kovala"):
		cl.face_toward(g.global_position + Vector3(0, 1.5, 0))
		var yon := cl.global_position - g.global_position
		g.rotation.y = atan2(yon.x, yon.z)
		if randf() < 0.55:
			cl.emote("swing")
		elif g.soldier and g.soldier._arm_r:
			g.soldier._arm_r.rotation.x = -1.5
			var it := g.soldier.create_tween()
			it.tween_property(g.soldier, "position", Vector3(0, 0, 0.3), 0.14)
			it.tween_interval(0.12)
			it.tween_property(g.soldier, "position", Vector3.ZERO, 0.35)
			it.tween_callback(func(): g.soldier._arm_r.rotation.x = 0.0)
		await get_tree().create_timer(0.4, false).timeout
		if is_instance_valid(cl):
			Audio.sfx_at("kilic", cl, 4.0)
		await get_tree().create_timer(randf_range(0.9, 1.9), false).timeout


## Tırmananlar iki dikmeye yakın, biri solda biri sağda (±0,3 m; dikme ±0,4): alttaki, üsttekini ayaktan bakınca
## kapatmasın; iki gövde (omuz ≈ 0,5 m) birbirine ve merdivene girmez, yan yana aralık 0,6 m
func _climb_side(k: int) -> Vector3:
	return ladder.global_transform.basis.x.normalized() * (0.3 if k == 0 else -0.3)
var _both_on := false
var _braced := false
var _look_tw: Tween


## Oyuncu göz önünde birkaç adımda yerine geçer (ışınlanma yok)
func _kay(local: Vector3, eye: float, dur: float) -> void:
	player.pinned = false
	player.frozen = true
	var to := galley.to_global(local + Vector3(0, DECK + 0.05, 0))
	if Stage.fast() or GameState.autotest:
		player.eye_height = eye
		player.global_position = to
		return
	var tw := create_tween().set_parallel(true)
	tw.tween_property(player, "global_position", to, dur).set_trans(Tween.TRANS_SINE)
	tw.tween_property(player, "eye_height", eye, dur)
	await tw.finished


## Reis "ayağını tut" deyince oyuncu oturağından kalkar, pruvaya kendi yürür
func _ayaga_yuru() -> void:
	await _kay(Vector3(0.35, 0, 3.4), Player.EYE, 0.6)
	if GameState.autotest:
		return
	var at := galley.to_global(BRACE_AT + Vector3(0, DECK, 0))
	hud.set_objective(tr("UI_OBJ38O_FOOT"), at + Vector3(0, 1.3, 0))
	player.frozen = false
	var t := 0.0
	while t < 16.0 and Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() > 1.1:
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	player.frozen = true
	hud.set_objective("")
	if t >= 16.0:
		await Stage.walk_player(player, at, 0.4, Vector3.INF, 6.0)      # oyalanan oyuncu


func _brace() -> void:
	var uzak := player.global_position.distance_to(galley.to_global(BRACE_AT + Vector3(0, DECK, 0)))
	await _kay(BRACE_AT, BRACE_EYE, clampf(uzak / 6.0, 0.3, 1.0))
	_braced = true                   # _process: eller basamağa (bir sonraki karede)
	_look_soft(ladder.point_at(BRACE_LOOK), 0.8)


## Bakışı yumuşakça bir noktaya çevirir (≤ 1 sn); sonra bakış yine oyuncunundur.
func _look_soft(point: Vector3, dur := 0.8) -> void:
	if _look_tw and _look_tw.is_valid():
		_look_tw.kill()
	var to := point - player.global_position
	var yaw := atan2(-to.x, -to.z)
	var pitch := atan2(to.y - player.eye_height, Vector2(to.x, to.z).length())
	var y0 := player.rotation.y
	yaw = y0 + wrapf(yaw - y0, -PI, PI)
	_look_tw = create_tween()
	_look_tw.tween_property(player, "rotation:y", yaw, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_look_tw.parallel().tween_property(player.camera, "rotation:x", pitch, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


var _el_basamak := BRACE_BASAMAK[0]


## İki el bir basamakta (her kare: merdiven dalgayla yatar, oyuncu başını çevirebilir); false: bırakır. Kolun erişiminden
## çıkan el kadrajın altına iner (havada, kameraya yapışık durmaz); öbürü basamakta kalır.
func _ladder_grip(on: bool) -> void:
	if not on or not is_instance_valid(ladder):
		if _both_on:
			_both_on = false
			player.release_both()
			player.stow_hands(false)
			player.free_look = false
		return
	if not _both_on:
		player.stow_hands(true)          # tutuş boyunca el eşyası ve kumanda cepte (eller inince telsiz belirmez)
		player.free_look = true          # donmuşken de başını çevirir (A/D ibreyi tutar)
	_both_on = true
	var right := ladder.global_transform.basis.x.normalized()
	var c := player.camera
	var basamak := func(k: int) -> Vector3: return ladder.point_at(0.3 + k * ladder.aralik)
	var y: float = c.to_local(basamak.call(_el_basamak)).y
	if y < BRACE_EL_Y.x or y > BRACE_EL_Y.y:
		var hedef := (BRACE_EL_Y.x + BRACE_EL_Y.y) * 0.5
		for k in BRACE_BASAMAK:
			var yk: float = c.to_local(basamak.call(k)).y
			if absf(yk - hedef) < absf(y - hedef):
				y = yk
				_el_basamak = k
	var mid: Vector3 = basamak.call(_el_basamak)
	# Merdiven yana yatınca, baş dönünce gövde de merdivenin ortasına gelir: 7 cm kayan merdivene bir el yetişemiyor, yanında
	# boşluğu tutuyordu
	var taban := galley.to_global(BRACE_AT + Vector3(0, DECK + 0.05, 0))
	var yana := player.global_basis.x
	player.global_position = taban + yana * clampf((mid - taban).dot(yana), -BRACE_SALIN, BRACE_SALIN)
	var eller := [c.to_local(mid - right * BRACE_ARA), c.to_local(mid + right * BRACE_ARA)]
	for i in 2:
		var q: Vector3 = eller[i]
		if q.y < -0.47 or q.y > 0.03 or q.z > -0.28 or q.z < -0.84 or absf(q.x) > 0.47:
			eller[i] = Vector3(-0.2 if i == 0 else 0.2, -0.42, -0.3)        # görüşün altında (FOV 72'de bu derinlikte kadraj ±0,22)
	var ek := c.global_basis.inverse() * right
	player.iki_tut(eller[0], ek, eller[1], -ek, Ladder.BASAMAK_R)      # parmaklar basamağı sarar, başparmaklar içe


func _ladder_phase() -> void:
	phase = "ladder"
	var foot := galley.to_global(Vector3(0, DECK, -9.4))
	var olcu := _merdiven_olcu()
	ladder = _merdiven(float(olcu[0]), float(olcu[1]), foot)
	ladder.position = foot + Vector3(YATIK_X, 0.1, 0)
	ladder.rotation.y = PI
	add_child(ladder)
	# Güvertede yatan merdiven iki tayfanın ellerinde doğrulur ve mazgala yaslanır
	ladder.rotation.x = YATIK
	if is_instance_valid(_yatan):
		_yatan.queue_free()
	_look_soft(galley.to_global(Vector3(-0.2, DECK + 2.6, -7.5)), 0.6)
	hud.say_chain([["SPK_PATROL", "D38O_R_03"]])
	await _merdiveni_kaldir(3.0 if not GameState.autotest else 1.2)
	ladder.rotation.x = 0.0
	ladder.position = foot
	Audio.sfx("merdiven", -6.5, 0.93)
	Fx.trauma(0.25)
	# Ayak halatı: merdivenin sol dikmesinin dibinden güvertedeki halkaya (yayma P3: havada duran çubuktu)
	Stage.rope(galley, Vector3(-0.38, DECK + 0.28, -9.42), Vector3(-0.75, DECK + 0.04, -8.5), 0.04, 0.022)
	Props.ring(galley, 0.05, 0.07, Vector3(-0.75, DECK + 0.03, -8.5), Color("3a3a40"), Vector3(90, 0, 0))
	# Merdiveni diken iki tayfa güverteden tırmanır: önce uçtaki, ardından ayağa basan. Merdivenin ÜSTÜNDE (ortak
	# tırmanma animasyonu): gövde yatık merdivene paralel, eller ve ayaklar gerçek basamaklarda; yüzü sura dönük
	var climbers: Array[Person] = [_merdivenci[0], _merdivenci[1]]
	for k: int in [1, 0]:
		var cl := climbers[k]
		var once := cl.global_position
		var ca := CLIMB.attach(cl, ladder, 0.3, "38o")
		ca.side = 0.12 if k == 0 else -0.12
		ca.blend_from(once, 0.7)
		ca.go_to(CLIMB_AT + k * CLIMB_GAP, 1.2)
		_crew.push_front({"ca": ca, "next": 1.5 + k * 1.1, "over": false})
		if k == 1:
			await get_tree().create_timer(2.0, false).timeout
	while hud.chain_busy():
		await get_tree().process_frame
	await _ayaga_yuru()
	await _brace()
	_okcu_ates(true)
	await hud.say("SPK_TOLGA", "D38O_T_02")
	for c: Dictionary in _crew:
		if is_instance_valid(c["ca"]):
			c["ca"].speed = 1.1
	await _hooks_memory()
	_phase_banner("UI_B38O_LADDER_T", "UI_B38O_LADDER", 6.0, true)
	balance.visible = true
	player.frozen = true
	var t := 0.0
	var fork_at := [8.0, 17.0, 38.0]      # ateş (24 → en geç 35) çatalla çakışmasın
	var pot_at := 24.0
	var lose := GameState.autotest_variant == "lose"
	var shown := -1
	while t < HOLD_TIME:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		# Hedef: kalan süre (tayfa tırmanıyor); ateş sırasında hedef kovayı/ateşi gösterir
		_hold_left = HOLD_TIME - t
		if _holding and ceili(HOLD_TIME - t) != shown:
			shown = ceili(HOLD_TIME - t)
			hud.set_objective(_fmt("UI_OBJ38O_HOLD2", shown))
		# Dalga merdiveni sallar; A/D ile ibre ortada tutulur. Ateşe koşulurken ibre serbest kalır.
		var swell := sin(t * 1.1) * 0.35 + sin(t * 2.7 + 1.0) * 0.18
		var input := Input.get_axis("move_left", "move_right") if _holding else 0.0
		if GameState.autotest and _holding:
			input = -signf(_bal) * 0.9 if absf(_bal) > 0.1 else 0.0
		# Tutulan merdiven eğildikçe ağırlaşır (tuşa hiç basmadan ibre ortada kalıyordu); yaşlı tayfa yardımdaysa yarısı kadar.
		# Ateşe koşarken merdiveni mürettebat tutar: kaçış payı yok
		_bal = BalanceMeter.adim(_bal, swell * 0.4 * _swell_k + (0.0 if _holding else randf_range(-0.6, 0.6) * _swell_k),
			input, dt, 0.4 * _swell_k if _holding else 0.0)
		balance.value = _bal
		ladder.rotation.z = _bal * 0.05
		# Tayfa merdivende basamak basamak çıkar; sallantıda ve çatalda tutunup bekler (kayıştan sonra güverteden
		# yeniden tırmanır, yerine ışınlanmaz)
		_crew_tick(t, dt)
		if absf(_bal) >= 1.0:
			# Merdiven kayar: tırmanan iki tayfa güverteye düşer
			ladder_slips += 1
			_bal = 0.0
			Audio.sfx("inis", -6.5, 0.90)
			hud.bark("SPK_SAILOR", "D38O_S_BRACE_BAD", 2.5)
			Fx.trauma(0.4)
			# Düşüş göz önünde: merdivenden güverteye kayarlar (eskiden güverteye ışınlanıyorlardı)
			for cl in climbers:
				var cca := CLIMB.of(cl)
				if cca:
					cca.release(true, "fall")
				var ftw := cl.create_tween()
				ftw.tween_property(cl, "global_position", galley.to_global(Vector3(randf_range(-1, 1), DECK, -7.0)), 0.45) \
					.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
				ftw.tween_callback(cl.set_activity.bind(""))
			Audio.sfx_at("fall_scream", galley.to_global(Vector3(0, DECK, -7.0)), -5.0, 1.1)
			await get_tree().create_timer(1.2, false).timeout
			_crew_remount(climbers)
		# Çatal: mazgaldan uzanır, merdivenin tepesini iter; 1,5 sn içinde Space = bastır
		if fork_at.size() > 0 and t >= fork_at[0]:
			fork_at.pop_front()
			forks += 1
			_fork_window = 0.0
			hud.set_qte(GameState.tr_pad("UI_QTE38O_FORK"))
			hud.bark("SPK_SAILOR", "D38O_S_FORK", 1.6, true)
			Audio.sfx("wood_creak", -4.0, 1.2)
			_fork_visual(true)
		if _fork_window >= 0.0:
			_fork_window += dt
			var press := Input.is_action_just_pressed("jump") or (GameState.autotest and not lose and _fork_window > 0.4)
			if press and _fork_window <= FORK_WINDOW:
				forks_braced += 1
				_fork_window = -1.0
				hud.set_qte("")
				hud.bark("SPK_SAILOR", "D38O_S_BRACE_OK", 2.0)
				Fx.trauma(0.2)
				_fork_visual(false)
			elif _fork_window > FORK_WINDOW:
				_fork_window = -1.0
				hud.set_qte("")
				_bal += 0.7 * signf(_bal if _bal != 0.0 else 1.0)
				ladder.rotation.x = deg_to_rad(-5.0)
				create_tween().tween_property(ladder, "rotation:x", 0.0, 0.8)
				hud.bark("SPK_SAILOR", "D38O_S_BRACE_BAD", 2.0)
				_fork_visual(false)
		# Ateş çömleği güverteye
		if t >= pot_at and not _pot_thrown:
			_pot_thrown = true
			_start_deck_fire()
		if _fire_t >= 0.0:
			_fire_t += dt
			hud.set_qte(_fmt("UI_QTE38O_FIRE", ceili(FIRE_TIME - _fire_t)))
			if GameState.autotest:
				if lose and _fire_t < FIRE_TIME + 0.5:
					pass
				elif not _has_sand:
					_on_interact("sand")
				else:
					_throw_sand()
			if _fire_t > FIRE_TIME and not fire_ok:
				_fire_t = -1.0
				sail_burnt = true
				hud.set_qte("")
				hud.bark("SPK_SAILOR", "D38O_S_SAIL", 3.0)
				_end_deck_fire(false)
	balance.visible = false
	hud.set_qte("")
	# İkisi de mazgala geçene dek ayak tutulur; "İkisi de yukarıda" ancak ikincisi çıkınca denir
	var son := create_tween()
	son.tween_property(ladder, "rotation:z", 0.0, 0.8)
	_crew_over(climbers)
	var ust := 0.0
	while _surdakiler.size() < 2 and ust < 11.0:
		await get_tree().process_frame
		if not get_tree().paused:
			ust += get_process_delta_time()
	hud.set_objective("")
	_holding = true
	player.frozen = true
	_braced = false
	_ladder_grip(false)
	if Siege.outcome(29) == "29O.2":
		hud.bark("SPK_SAILOR2", "D38O_S2_HOOKS_EVEN" if ladder_slips == 0 else "D38O_S2_HOOKS_AGAIN", 3.0)
	else:
		hud.bark("SPK_SAILOR", "D38O_S_HOLD_DONE" if ladder_slips == 0 else "D38O_S_HOLD_SOSO", 2.0)
	await get_tree().create_timer(1.9, false).timeout      # "Sen de çık, kâtip!" oyuncu daha dipteyken söylensin
	if _helper:
		_old_sailor_to(OLD_POST, "")


## 20 Nisan (29o): yaşlı tayfa Baltaoğlu'nun kadırgasındaydı; kancaları kimin tutturduğunu hatırlar.
func _hooks_memory() -> void:
	var o := Siege.outcome(29)
	if o == "":
		return
	# Yaşlı tayfa direğin dibinden Tolga'nın yanına gelir (uzakta kalınca öndeki kürekçi kafaları onu kapatıyordu):
	# Tolga döner, sonra yine merdivenin ayağına bakar
	await _old_sailor_to(Vector3(0.3, 0.0, -6.5), "")
	old_sailor.look_target = player
	_look_soft(old_sailor.global_position + Vector3(0, 1.5, 0), 0.6)
	match o:
		"29O.1":
			await hud.say("SPK_SAILOR2", "D38O_S2_HOOKS_OK")
			_helper = true
			_swell_k = 0.5
			# Merdivenin ayağının sancak yanı: oyuncunun (x 0, z −7,8) önünde değil, yanında
			_old_sailor_to(Vector3(0.85, 0.0, -9.2), "carry")
		"29O.2":
			old_sailor.emote("skeptic")
			await hud.say("SPK_SAILOR2", "D38O_S2_HOOKS_BAD")
			_old_sailor_to(OLD_POST, "")
	old_sailor.look_target = null
	_look_soft(ladder.point_at(BRACE_LOOK), 0.8)


func _old_sailor_to(local: Vector3, act: String) -> void:
	old_sailor.set_activity("")
	var tw := create_tween()
	tw.tween_property(old_sailor, "position", local + Vector3(0, DECK, 0), 1.1)
	await tw.finished
	if act == "carry":
		old_sailor.face_toward(galley.to_global(Vector3(0, DECK + 1.0, -9.4)))
	old_sailor.set_activity(act)


func _fork_visual(on: bool) -> void:
	if on:
		# Çatal siperin üstünden yan çapraz iner, iki dişi sağ dikmenin ucunu kavrar (yayma P3: dişler merdivenin önünde
		# havadaydı; mazgalın içinden gelince siperin ve tırmanan tayfanın gövdesinin ardında kalıyordu)
		_fork = Node3D.new()
		add_child(_fork)
		var rx := ladder.global_transform.basis.x.normalized()
		var tip := ladder.point_at(ladder.height - 0.2) + rx * (Ladder.WIDTH * 0.5)
		# Yandan, siperin üstünden uzanır (2,4 m yanda, 1,9 m yukarıda): ayaktan bakınca çatal gökyüzüne karşı yatay bir sırık
		# olarak seçilir (eskiden 2,1 m yukarıdan inince sırık bakış çizgisine paralel kalıp bir noktaya düşüyordu)
		_fork.global_position = tip + rx * 2.4 + Vector3(0, 1.9, 0.6)
		_fork.look_at(tip, Vector3.UP)          # −z yerel: dişlerin yönü
		var reach := (_fork.global_position - tip).length()
		Props.cyl(_fork, 0.055, 3.2, Vector3(0, 0, -reach + 1.75), Color("c8a878"), Vector3(90, 0, 0), 9)
		Props.cyl(_fork, 0.025, 0.24, Vector3(0, 0, -reach + 0.16), Color("e8ecf0"), Vector3(0, 0, 90), 4)      # çatalın kolu
		for sx: float in [-0.1, 0.1]:
			Props.cyl(_fork, 0.035, 0.3, Vector3(sx, 0, -reach + 0.02), Color("e8ecf0"), Vector3(90, 0, 0), 4)
		var back := _fork.global_transform.basis.z * 0.9
		_fork.global_position += back       # siperin ardından uzanarak gelir
		# Sırığı merdivenin solundaki mazgalda duran savunan iki eliyle başının üstünden iter
		if is_instance_valid(_catalci) and _catalci.visible:
			var yon := tip - _catalci.global_position
			_catalci.create_tween().tween_property(_catalci, "rotation:y", _catalci.rotation.y + wrapf(atan2(yon.x, yon.z) - _catalci.rotation.y, -PI, PI), 0.3)
			if _catalci.rig:
				_catalci.rig.activity = "throw_up"
			Stage.grip_hold(_catalci, _fork, [Vector3(0, 0, 0.12), Vector3(0, 0, -0.42)], -1.0, 0.0, {"eksen": Vector3.BACK, "r": 0.055})
			NISANCI.ses_at(_catalci, "zorlan", 3.0)
		var tw := _fork.create_tween()
		tw.tween_property(_fork, "global_position", _fork.global_position - back, 1.0).set_trans(Tween.TRANS_SINE)
	elif is_instance_valid(_fork):
		var f := _fork
		var tw := f.create_tween()
		tw.tween_property(f, "global_position", f.global_position + f.global_transform.basis.z * 0.9, 0.35)
		tw.tween_callback(func():
			if is_instance_valid(_catalci):
				Stage.grip_release(_catalci)
				if _catalci.rig:
					_catalci.rig.activity = "lean_down"
			f.queue_free())


var _fork: Node3D


## Çatalcı ağzı tutuşmuş çömleği başının üstüne kaldırır (merdivenin ayağından görülür), güverteye savurur. Ateş ve 10 sn
## çömlek yere değince başlar; oyuncu o ana kadar merdiveni tutar.
func _start_deck_fire() -> void:
	var kap := Node3D.new()
	add_child(kap)
	if Mutfak.esya(kap, "esya_toprak_comlek", Vector3(0, -0.16, 0), Vector3(0.34, 0.34, 0.34), 0.0) == null:
		Props.ball(kap, 0.17, Vector3.ZERO, Color("8a5a3a"), Vector3.ONE, 14)
	Vfx.fire(kap, Vector3(0, 0.18, 0), 0.3)
	var el := CATALCI_AT + Vector3(0.25, 2.08, -0.15)
	kap.global_position = el
	if is_instance_valid(_catalci):
		if _catalci.rig:
			_catalci.rig.activity = "throw_up"
		Stage.grip_hold(_catalci, kap, [Vector3(-0.17, 0, 0), Vector3(0.17, 0, 0)], -1.0, 0.0, {"top": true})
		NISANCI.ses_at(_catalci, "bagir", 4.5)
	NISANCI.ses_at(kap, "fitil", 2.5)
	await get_tree().create_timer(1.1, false).timeout
	if is_instance_valid(_catalci):
		Stage.grip_release(_catalci)
		if _catalci.rig:
			_catalci.rig.activity = "throw_down"
	Audio.sfx("whoosh_fly", -6.0, 0.7)
	var at := galley.to_global(Vector3(0.0, DECK + 0.2, -3.0))
	var ftw := kap.create_tween()
	ftw.tween_method(func(k: float):
		kap.global_position = el.lerp(at, k) + Vector3(0, sin(k * PI) * 1.6, 0)
		kap.rotation.x = k * 5.0, 0.0, 1.0, 1.0)
	await ftw.finished
	kap.queue_free()
	if is_instance_valid(_catalci) and _catalci.rig:
		_catalci.rig.activity = "lean_down"
	Audio.sfx_at("tutus", at, 0.0, 0.9, 6.0, 60.0)
	Fx.trauma(0.3)
	for k in 3:
		_fires.append(Vfx.fire(galley, Vector3(-0.6 + k * 0.6, DECK, -3.0 + randf_range(-0.4, 0.4)), 0.7))
	DOST.tehdit(get_tree(), at, "tas")
	_atesten_cekil(true)
	_fire_t = 0.0
	_holding = false
	_braced = false
	_ladder_grip(false)                # merdiveni bırakır, kovaya koşar
	balance.visible = false            # merdiveni bırakınca ibre de kalkar: gözler ateşte
	hud.bark("SPK_SAILOR", "D38O_S_POT", 3.0, true)
	await _kay(BRACE_AT + Vector3(0, 0, 0.35), Player.EYE, 0.3)      # doğrulur, ayaktan geri çekilir (gövdesi merdivene takılmasın)
	if _fire_t >= 0.0:
		player.frozen = false
	_look_soft(_sand.global_position + Vector3(0, 0.3, 0), 0.4)
	hud.set_objective(GameState.tr_pad("UI_OBJ38O_SAND"), _sand.global_position + Vector3(0, 0.9, 0))


## Kum ateşe yetişir mi: "[E] kumu ateşe at" istemi de yalnız o zaman çıkar (uzakta yazıyor, E bir şey yapmıyordu)
func _kum_yeter() -> bool:
	var at := galley.to_global(Vector3(0.0, DECK, -3.0))
	return Vector2(player.global_position.x - at.x, player.global_position.z - at.z).length() < 3.4


var _kum_istem := false


func _throw_sand() -> void:
	if not _has_sand:
		return
	var at := galley.to_global(Vector3(0.0, DECK, -3.0))
	if not _kum_yeter() and not GameState.autotest:
		hud.bark("SPK_SAILOR", "D38O_S_CLOSER", 1.5)
		return
	_has_sand = false
	if is_instance_valid(_carry):
		_carry.queue_free()
		player.free_hold = Vector3.INF
	Vfx.dust(self, at + Vector3(0, 0.3, 0), 1.0)
	Vfx.steam(self, at + Vector3(0, 0.4, 0), false, 2.5)
	fire_ok = true
	_fire_t = -1.0
	hud.set_qte("")
	hud.bark("SPK_TOLGA", "D38O_T_POT_OK", 3.0)
	_end_deck_fire(true)


## Aleve iki metreden yakın kürekçiler küreği bırakıp çekilir; ateş sönünce yerlerine döner
func _atesten_cekil(on: bool) -> void:
	for r: Person in galley.get_meta("rowers", []):
		if not is_instance_valid(r):
			continue
		if on:
			var ara := r.position.z + 3.0
			if absf(ara) > 2.1:
				continue
			r.set_meta("ates_yer", r.position)
			for c in r.get_children():
				if c is OarGrip:
					c.process_mode = Node.PROCESS_MODE_DISABLED
			r.set_activity("")
			r.create_tween().tween_property(r, "position:z", r.position.z + (1.5 if ara >= 0.0 else -1.5), 0.5)
			r.face_toward(galley.to_global(Vector3(0, DECK + 1.0, -3.0)))
		elif r.has_meta("ates_yer"):
			var yer: Vector3 = r.get_meta("ates_yer")
			r.remove_meta("ates_yer")
			var tw := r.create_tween()
			tw.tween_property(r, "position", yer, 0.6)
			tw.tween_callback(func():
				r.rotation = Vector3.ZERO
				r.set_activity("row")
				r.rig.row_phase = Rig.ROW_REST
				for c in r.get_children():
					if c is OarGrip:
						c.process_mode = Node.PROCESS_MODE_INHERIT)


## Oyuncu yetişemedi: genç ve yaşlı tayfa kovayla koşar, alev onların suyuyla söner (kendi kendine sönüyordu)
func _kovayla_sondur(yanan: Array) -> void:
	var at := galley.to_global(Vector3(0.0, DECK, -3.0))
	var i := 0
	for kim: Person in [sailor, old_sailor]:
		if not is_instance_valid(kim):
			continue
		var don := kim.position
		var kova := Node3D.new()
		add_child(kova)
		if Mutfak.esya(kova, "esya_kova", Vector3(0, -0.16, 0), Vector3(0.32, 0.34, 0.32)) == null:
			Props.cyl(kova, 0.15, 0.3, Vector3.ZERO, Color("6a4a2c"), Vector3.ZERO, 12, 0.18)
		kova.global_position = kim.global_position + Vector3(0, 1.0, 0.3)
		kim.set_activity("")
		if kim.rig:
			kim.rig.activity = "throw_up"
		Stage.grip_hold(kim, kova, [Vector3(-0.17, 0, 0), Vector3(0.17, 0, 0)], -1.0, 0.0, {"top": true})
		var tw := kim.create_tween()
		tw.tween_property(kim, "position", Vector3(0.75, DECK, -4.5 - i * 0.3) if i == 0 else Vector3(0.75, DECK, -1.4), 0.9)
		await tw.finished
		kim.face_toward(at + Vector3(0, 1.0, 0))
		if kim.rig:
			kim.rig.activity = "throw_down"
		Audio.sfx_at("sondur", kim, 5.0, 1.10)
		Vfx.water_drops(self, at + Vector3(0, 0.6, 0), 0.0, 10, 1.6, 0.03)
		Vfx.steam(self, at + Vector3(0, 0.4, 0), false, 2.5)
		await get_tree().create_timer(0.6, false).timeout
		for f in yanan:
			if is_instance_valid(f):
				(f as Node3D).queue_free()
				if i == 0:
					break
		Stage.grip_release(kim)
		kova.queue_free()
		if kim.rig:
			kim.rig.activity = ""
		if not (_helper and kim == old_sailor):
			kim.create_tween().tween_property(kim, "position", don, 1.0)
		i += 1
	for f in yanan:
		if is_instance_valid(f):
			(f as Node3D).queue_free()
	_atesten_cekil(false)


func _end_deck_fire(out: bool) -> void:
	# Söndürülemeden biten yangında elde kalan kum kovası bırakılır (merdiveni tutarken ve bölüm sonuna dek elde kalıyordu)
	_has_sand = false
	if is_instance_valid(_carry):
		_carry.queue_free()
		player.free_hold = Vector3.INF
	hud.set_prompt("")      # "[E] kumu ateşe at" bölüm sonuna dek ekranda kalıyordu
	var yanan := _fires.duplicate()
	for f in yanan:
		if is_instance_valid(f):
			if out:
				(f as Node3D).queue_free()
	if not out:
		# Yelken tutuşur, iki tayfa kovayla söndürür: yelken kararır
		Vfx.smolder(galley, Vector3(0, DECK + 6.0, -2.0), 1.2, true)
		_kovayla_sondur(yanan)
	else:
		_atesten_cekil(false)
	_fires.clear()
	player.frozen = true
	await _brace()
	_holding = true
	balance.visible = true
	hud.set_objective(_fmt("UI_OBJ38O_HOLD2", ceili(_hold_left)))


var _carry: Node3D


# ---------------------------------------------------------------- 2d. tırman

var _stone_falling := false


func _climb() -> void:
	phase = "climb"
	player.frozen = false      # Reis bağırırken merdivene yürünür
	hud.say_chain([["SPK_PATROL", "D38O_R_UP"]])
	# Merdivenin ayağında çömelmişti: doğrulur, bir adım geri çekilir
	await _kay(galley.to_local(ladder.global_position + Vector3(0, 0, -1.0)) * Vector3(1, 0, 1), Player.EYE, 0.45)
	player.face(ladder.point_at(2.5))
	player.frozen = false
	if is_instance_valid(_catalci):
		_catalci.look_target = player
	_phase_banner("UI_B38O_CLIMB_T", "UI_B38O_CLIMB")
	hud.set_objective(GameState.tr_pad("UI_OBJ38O_CLIMB2"), ladder.point_at(ladder.height))
	oil = OilHazard.make(self, fight, _cauldron, ladder, player, hud)
	oil.hasar = 20.0
	var t := 0.0
	var stone_done := false
	var oil_was := false
	while not (player.ladder == null and player.global_position.y > WALK_Y - 0.6) and (t < 60.0 or not GameState.autotest):      # süre sınırı yok: işaret merdivende durur
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		# Yağın sonucu: yandın mı, yanından mı aktı
		if oil_was and not oil.active:
			if oil.hits > 0:
				hud.bark("SPK_TOLGA", "D38O_T_OIL_HIT", 2.5)
			elif player.ladder == ladder and not hud.chain_busy():      # surun üstünde "Çık, çık!" kalıyordu
				hud.bark("SPK_SAILOR", "D38O_S_OIL_OK", 2.0)
		oil_was = oil.active
		if player.ladder == ladder:
			if not stone_done and player._ladder_t > ladder.height * 0.25 and not oil.active:
				stone_done = true
				_drop_stone()
			# Yarıda tetiklenince koşan oyuncu yağ inmeden tepeye varıyordu
			if stone_done and not _stone_falling and player._ladder_t > ladder.height * 0.4:
				if oil.trigger():      # reisin sözü sürüyorsa bağırış onu keser: uyarı anında duyulur (hızlı tırmanan hiç duymuyordu)
					hud.zincir_birak()
					hud.bark("SPK_SAILOR", "D38O_S_OIL", 2.0, true)
			player.ladder_no_top = _stone_falling or oil.active
			# Tepeye varırken çatalcı ile kazancı sur yolundan kaçar
			if oil.budget <= 0 and not oil.active and player._ladder_t > ladder.height - 2.6:
				_sur_bosalt()
		if GameState.autotest:
			if _stone_falling or oil.active:
				Input.action_release("move_forward")
			else:
				Input.action_press("move_forward")
			player.face(ladder.point_at(clampf(player._ladder_t + 2.0, 0.0, ladder.height)))
			if t > 40.0:
				player.ladder = null
				player.global_position = ladder.top_exit()
				_t11_yedek += 1
	if GameState.autotest:
		Input.action_release("move_forward")
		print("T11CIKIS y=%.2f z=%.2f x=%.2f t=%.1f yedek=%d" % [player.global_position.y, player.global_position.z, player.global_position.x, t, _t11_yedek])
		if GameState.autotest_variant in ["esik_dur", "dis_dur"]:
			await _t11_esik()
	oil_hit = oil.hits > 0
	player.frozen = true
	player.ladder_no_top = false
	hud.set_objective("")
	hud.set_qte("")
	if player.ladder != null or player.global_position.y <= WALK_Y - 0.6:
		# Bir dakikada çıkamayan oyuncuyu tayfa yukarı çeker (eskiden güvertedeyken "Yukarıdayım" deniyordu)
		await hud.fade_to(1.0, 0.3)
		player.ladder = null
		player.global_position = ladder.top_exit()
		await hud.fade_to(0.0, 0.3)
	_sur_bosalt()
	_okcu_ates(false)
	await _explore()
	player.frozen = false
	await hud.say_chain([["SPK_TOLGA", "D38O_T_UP"], ["SPK_PATROL", "D38O_R_BACK"]])
	player.frozen = true
	await hud.fade_to(1.0, 0.4)
	player.ladder = null
	for cl: Person in _surdakiler:
		if is_instance_valid(cl):
			cl.queue_free()
	_stand(Vector3(0.6, 0, -6.0))
	ladder.queue_free()
	await hud.fade_to(0.0, 0.4)


## Bot, şehirdeki devriye: ışığa giren kovalanır, samana saklanan kurtulur, duran yakalanıp birkaç adım götürülür (kararma yok);
## boru çalınca tayfa rampadan iner, oyuncu merdivene yürüyerek döner
func _bot_devriye(top: Vector3) -> void:
	while _sehir_kural == null or _devriyeler.is_empty():
		await get_tree().process_frame
		if _t > 400.0:
			break
	await get_tree().create_timer(1.0, false).timeout
	var bekle := func(kosul: Callable, sn: float) -> bool:
		var t := 0.0
		while t < sn and not kosul.call():
			await get_tree().process_frame
			t += get_process_delta_time()
		return kosul.call()
	var karardi := [false]
	var izle := func() -> void: karardi[0] = karardi[0] or hud.is_faded()
	get_tree().process_frame.connect(izle)
	var ok := not _devriyeler.is_empty()
	if ok:
		var d: Node = _devriyeler[0]
		var g: Person = d.d.kisi[0]
		var onune := func() -> void:
			var y := g.global_position + g.global_basis.z * 5.0
			var r := PhysicsRayQueryParameters3D.create(g.global_position + Vector3(0, 1.0, 0), y + Vector3(0, 1.0, 0), 1, [player.get_rid()])
			var hr := player.get_world_3d().direct_space_state.intersect_ray(r)
			if not hr.is_empty():      # önü duvar: ışığın içinde, duvarın beri yanında durulur
				y = g.global_position + g.global_basis.z * maxf(1.6, g.global_position.distance_to(hr["position"] as Vector3) - 0.9)
			var fy := Unclip.floor_y(player, y, 2.0, 3.0)
			player.global_position = Vector3(y.x, g.global_position.y if is_nan(fy) else fy, y.z) + Vector3(0, 0.05, 0)
			player.face(g.global_position + Vector3(0, 1.5, 0))
		onune.call()
		var kov: bool = await bekle.call(func() -> bool: return d.kovaliyor(), 12.0)
		var yer: Dictionary = _sehir_kural._yerler[0] if not _sehir_kural._yerler.is_empty() else {}
		var kac := false
		if not yer.is_empty():
			player.global_position = (yer["giris"] as Vector3) + Vector3(0, 0.05, 0)
			_sehir_kural._gir(yer)
			kac = await bekle.call(func() -> bool: return not d.kovaliyor(), 12.0)
			_sehir_kural._cik(true)
		await get_tree().create_timer(4.0, false).timeout
		for deneme in 4:
			onune.call()
			if await bekle.call(func() -> bool: return d.kovaliyor() or d.kez > 0, 5.0):
				break
		var tut: bool = await bekle.call(func() -> bool: return d.kez > 0, 25.0)
		var p0 := player.global_position
		await get_tree().create_timer(6.0, false).timeout
		var kay := player.global_position.distance_to(p0)
		print("DEVRIYE kovaladi=%s saklaninca_kurtuldu=%s yakaladi=%s goturdu=%.1f kararma=%s kovalama=%d uzaklik=%.1f" % [kov, kac, tut, kay, karardi[0], d.kovalama, g.global_position.distance_to(player.global_position)])
		ok = kov and kac and tut and not karardi[0]
	for d: Node in _devriyeler:
		d.birak()
	Audio.sfx("horn", -3.0)
	player.global_position = city_ramp_end + Vector3(0, 0.1, 8.0)
	_boruya_don(top)
	Input.action_press("move_forward")
	var t := 0.0
	while t < 60.0 and player.global_position.distance_to(top) > 1.7:
		var p := player.global_position
		player.face((city_ramp_end if p.z > city_ramp_end.z + 1.0 and absf(p.x - city_ramp_end.x) > 0.6 else (Vector3(city_ramp_top.x, 0, WALL_Z + 0.9) if p.z > WALL_Z + 1.6 else top)) * Vector3(1, 0, 1) + Vector3(0, p.y + 1.5, 0))
		await get_tree().process_frame
		t += get_process_delta_time()
	Input.action_release("move_forward")
	get_tree().process_frame.disconnect(izle)
	var k: Person = _surdakiler[1] if _surdakiler.size() > 1 else null
	print("BORU dondu=%s sn=%.1f rehber=%s kararma=%s" % [t < 60.0, t, k.global_position if is_instance_valid(k) else null, karardi[0]])
	_devriye_ok = ok and t < 60.0 and not karardi[0]
	explored = maxf(explored, 9.0)
	await get_tree().create_timer(1.0, false).timeout


var _devriye_ok := false


func _sur_bosalt() -> void:
	# Yağı döken kazancının peşine tayfadan biri düşer, batı yanını tutar; karşısındaki nöbetçi geri çekilir
	if _surdakiler.size() > 1 and is_instance_valid(_surdakiler[1]) and not _surdakiler[1].has_meta("kovala"):
		var cl: Person = _surdakiler[1]
		cl.set_meta("kovala", true)
		cl.face_toward(Vector3(-12.0, WALK_Y + 1.5, WALL_Z + 0.9))
		var kt := cl.create_tween()
		kt.tween_property(cl, "global_position", Vector3(-4.4, WALK_Y, WALL_Z + 1.1), 1.0)
		kt.tween_property(cl, "global_position", Vector3(-10.0, WALK_Y, WALL_Z + 0.9), 1.8)
		if guards.size() > 3 and is_instance_valid(guards[3]):
			guards[3].create_tween().tween_property(guards[3], "global_position:x", 3.6, 1.4)
	_kac(_catalci, [Vector3(-10.0, WALK_Y, WALL_Z + 1.2), Vector3(-17.0, WALK_Y, WALL_Z + 1.2)])
	_kac((_cauldron["men"] as Array)[1], [Vector3(-8.6, WALK_Y, WALL_Z + 0.9), Vector3(-17.0, WALK_Y, WALL_Z + 0.9)])


## Boru çalınca oyuncu merdivenin ağzına kendi ayağıyla döner: yukarıdaki tayfa rampadan şehre iner, el eder, önünden yürür.
## Uzaktakine yetecek süre tanınır; ancak hiç dönmeyen kararmayla alınır
func _boruya_don(top: Vector3) -> void:
	var uzak := player.global_position.distance_to(top)
	hud.say_chain([["SPK_PATROL", "D38O_R_HORN"]])
	player.frozen = false
	_rehber_insin(top)
	var hedef := Vector3.INF
	var sure := 45.0 + uzak / 1.6
	var t := 0.0
	while t < sure and player.global_position.distance_to(top) > 1.7:
		var p := player.global_position
		var h := city_ramp_end if city_ramp_end != Vector3.ZERO and p.z > city_ramp_end.z + 1.0 else (city_ramp_top if p.z > city_ramp_top.z + 1.5 else top)
		if h != hedef:
			hedef = h
			hud.set_objective(tr("UI_OBJ38O_BACK"), h + Vector3(0, 1.0, 0))
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	player.frozen = true
	hud.set_objective("")
	while hud.chain_busy():
		await get_tree().process_frame


func _rehber_insin(top: Vector3) -> void:
	if city_ramp_end == Vector3.ZERO or _surdakiler.size() < 2 or not is_instance_valid(_surdakiler[1]) or player.global_position.z < WALL_Z + 6.0:
		return
	var k: Person = _surdakiler[1]
	k.look_target = null
	await Stage.approach(k, Vector3(city_ramp_top.x, WALK_Y, WALL_Z + 1.4), 0.0, 3.4)
	var yer := city_ramp_end + Vector3(0.6, 0, 1.6)
	if is_instance_valid(k) and player.global_position.z > city_ramp_end.z - 4.0:
		await Stage.approach(k, yer, 0.0, 3.4, Vector3.ZERO, _zemin_of(k))
	while is_instance_valid(k) and player.frozen == false and player.global_position.z > city_ramp_end.z - 4.0 and k.global_position.distance_to(player.global_position) > 9.0:
		k.look_target = player
		k.emote("wave")
		await get_tree().create_timer(2.2, false).timeout
	if is_instance_valid(k) and not player.frozen:
		k.look_target = null
		YolRehberi.gotur(k, player, [Vector3(city_ramp_top.x, WALK_Y, WALL_Z + 1.4), top + Vector3(1.3, 0, 0.9)], {"hiz": 3.0})


## Yürüyenin ayağının altındaki zemin (damın üstü değil)
func _zemin_of(k: Node3D) -> Callable:
	return func(x: float, z: float) -> float:
		var y := k.global_position.y
		var fy := Unclip.floor_y(player, Vector3(x, y, z), 1.6, 3.5)
		return y if is_nan(fy) else fy


# ---------------------------------------------------------------- şehirdeki devriye

var _devriyeler: Array = []
var _sehir_kural: Node

## Ayasofya'ya giden yolu iki yerde fenerli devriye keser; yakında içine girilen saman arabası vardır
func _sehir_yollari(uc: Vector3, yon: Vector3) -> void:
	if city_ramp_end == Vector3.ZERO or (GameState.autotest and GameState.autotest_variant != "devriye"):
		return
	var yan := yon.cross(Vector3.UP).normalized()
	var s0 := [Yer.SERBEST, Yer.SERBEST]
	_sehir_kural = YerKurali.kur(self, player, hud, {"taraf": "O", "donem": "kusatma", "bolgeler": [Yer.yap("sehir", "sehir",
		func(p: Vector3) -> bool: return p.z > WALL_Z + 4.0, 10, {"kural": {"sahip": "B", "O": s0, "B": s0, "": s0, "kagit": [], "kilik": false}})]})
	var p := uc
	var araba := false
	var ara := 22.0
	var m := 0.0
	while m < 110.0 and _devriyeler.size() < 2:
		var q := p + yon * 2.0
		var fy := Unclip.floor_y(player, q, 2.5, 4.0)
		m += 2.0
		if is_nan(fy):
			p = Vector3(q.x, p.y, q.z)
			continue
		p = Vector3(q.x, fy, q.z)
		if not araba and m >= 10.0:
			for s: float in [5.0, -5.0, 7.0, -7.0]:
				var c := p + yan * s
				var cy := Unclip.floor_y(player, c, 2.0, 3.0)
				if not is_nan(cy) and absf(cy - p.y) < 0.6 and not Unclip.in_solid(player, Vector3(c.x, cy + 1.0, c.z), 1.3):
					araba = true
					_sehir_kural.gizle_ekle(Sakla.saman_arabasi(self, Vector3(c.x, cy, c.z), rad_to_deg(atan2(yon.x, yon.z)) + 90.0))
					break
		if m >= ara:
			var h := SokakDevriye.hat(self, player, p, yan, 13.0)
			if not h.is_empty():
				var d := SokakDevriye.kur(self, player, hud, h, {"geri": uc, "gizli": _sehir_kural.gizli})
				d.a["zemin"] = _zemin_of(d.d.kisi[0])
				_devriyeler.append(d)
				ara = m + 46.0
			await get_tree().process_frame
	print("SEHIR38O devriye=%d araba=%s uzunluk=%.0f" % [_devriyeler.size(), araba, m])


## 2e. Surun üstü (serbest): mazgallar ele geçmedi ama oyuncu yukarıda. Arkada şehir (dünyanın şehri, yürünür):
## taş merdivenle inilir, Ayasofya'ya doğru yürünür (altın işaret, uzaklık). Sert süre yok: boru en geç 4 dk sonra
## çalar; Enter'la erken çalar. Boru çalınca oyuncu (karartmayla) merdivenin ağzına döner.
## Sur yolundaki savunanlar canlı (yaklaşanı mızrakla dürter).
func _explore() -> void:
	phase = "explore"
	var aya0 := _aya_pos()
	player.face(Vector3(CITY_RAMP_X, WALK_Y + 1.2, WALL_Z + 12.0))      # şehre (rampaya) dönük konuşur
	player.frozen = false
	hud.say_chain([["SPK_TOLGA", "D38O_T_TOP"]])      # hedef hemen görünür, söz yürürken
	for g in guards:
		g.active = true
	var stair := city_ramp_top
	var aya := aya0
	var top := ladder.top_exit()
	player.frozen = false
	# Tarih Defteri: biri sur yolunda, biri şehre inen rampanın ucunda, biri Ayasofya'ya giden yolda (kendi hâline
	# bırakılınca biri su kıyısına, surun dibine düşüyordu)
	var uc := city_ramp_end if city_ramp_end != Vector3.ZERO else Vector3(CITY_RAMP_X, WALK_Y, WALL_Z + 30.0)
	var yon := Vector3(aya0.x - uc.x, 0, aya0.z - uc.z).normalized()
	Lore.scatter(self, "38o", [], [Vector3(-13.0, WALK_Y, WALL_Z + 0.5), uc + Vector3(2.4, 0, 3.0), uc + yon * 34.0])
	_phase_banner("UI_B38O_EXPLORE_T", "UI_B38O_EXPLORE", 7.0)
	hud.bark("SPK_NIHAT", "D38O_N_AYA", 6.0)
	_sehir_yollari(uc, yon)
	var t := 0.0
	var limit := 6.0 if GameState.autotest else EXPLORE_TIME
	if GameState.autotest_variant == "devriye":
		await _bot_devriye(top)
		return
	var street_said := false
	var last_obj := ""
	var yolu := 0.0                    # merdivene yürüyüş (sn): uzaktakine boru o kadar erken çalar
	while t < limit - yolu:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		var pp := player.global_position
		if not GameState.autotest and pp.distance_to(top) > 25.0:
			yolu = pp.distance_to(top) / 3.4
		explored = maxf(explored, pp.z - WALL_Z)
		var down := pp.y < WALK_Y - 1.5 or pp.z > WALL_Z + 3.0
		var flat := Vector2(pp.x - aya.x, pp.z - aya.z).length()
		if not aya_seen and flat < AYA_NEAR:
			aya_seen = true
			hud.bark("SPK_TOLGA", "D38O_T_AYA", 6.0)
		if down and not street_said and explored > 12.0:
			street_said = true
			hud.bark("SPK_TOLGA", "D38O_T_STREET", 4.0)
		# Hedef: önce merdiven (inilecek yer), sonra Ayasofya; altında dönüş tuşu ve boruya kalan süre
		var key := "UI_OBJ38O_AYA_DONE" if aya_seen else ("UI_OBJ38O_AYA" if down or stair == Vector3.ZERO else "UI_OBJ38O_STAIR")
		var txt := _fmt(key, _mmss(limit - yolu - t))
		if GameState.pad:
			txt = txt.replace("Start:", "B:")      # Start duraklatma menüsünü açar, A zıplatır: boru kolda B'de
		if txt != last_obj:
			last_obj = txt
			hud.set_objective(txt, aya if key != "UI_OBJ38O_STAIR" else stair)
		if t > 1.0 and hud._pressed("red_button" if GameState.pad else "continue"):
			break        # oyuncu döndü: boru erken
		if GameState.autotest:
			# Bot: rampanın ağzına, oradan rampadan şehrin düzlüğüne yürür
			if stair != Vector3.ZERO and pp.z < WALL_Z + 2.4:
				player.face(Vector3(stair.x, pp.y + 1.5, stair.z))
			else:
				player.face(Vector3(CITY_RAMP_X if stair != Vector3.ZERO else pp.x, pp.y + 1.5, pp.z + 10.0))
			Input.action_press("move_forward")
		elif t > 8.0 and pp.distance_to(top) < 1.6 and explored > 3.0:
			break        # şehirden merdivenin ağzına yürüyerek döndü
	if GameState.autotest:
		Input.action_release("move_forward")
	hud.set_objective("")
	if is_instance_valid(_banner):
		_banner.queue_free()
	for g in guards:
		g.active = false
	player.frozen = true
	Audio.sfx("horn", -3.0)          # reisin borusu ("Boru çaldı!"; eskiden davul ve tıkırtı çalıyordu)
	for d: Node in _devriyeler:      # devriye de boruya, sura döner
		d.birak()
	# Boru: yürüyerek döner; yalnız hiç dönmeyen kısa karartmayla
	var yakin := player.global_position.distance_to(top)
	if yakin > 2.0 and not GameState.autotest:
		await _boruya_don(top)
		if player.global_position.distance_to(top) <= 2.0:
			return
		await hud.fade_to(1.0, 0.5)
		player.global_position = top + Vector3(0, 0.05, 0)
		await hud.fade_to(0.0, 0.5)
		return
	if yakin > 2.0:
		await hud.fade_to(1.0, 0.5)
		player.ladder = null
		player.global_position = top + Vector3(0, 0.05, 0)
		player.face(ladder.point_at(ladder.height * 0.3))
		await hud.fade_to(0.0, 0.5)
	await hud.say("SPK_PATROL", "D38O_R_HORN")


const TAS_PAY := 0.30          # taş elden çıktıktan sonra durma payı (sn); 30o ile aynı
const TIRMAN_HIZ := 2.2        # merdiven hızı (Player._ladder_physics)


## Taşı soldaki mazgaldaki çatalcı başının üstüne kaldırır (uyarı), sonra oyuncunun o an olduğu yerin az üstüne atar:
## duran kurtulur, çıkmayı sürdüren taşın altına girer. (Eskiden taş boş havadan düşüyordu; yeri uyarı anında
## hesaplandığından koşan kurtulup duran vuruluyordu.)
func _drop_stone() -> void:
	_stone_falling = true
	player.ladder_no_top = true
	hud.set_qte(GameState.tr_pad("UI_QTE38O_STONE"))
	var top := CATALCI_AT + Vector3(0.35, 2.08, -0.2)
	var stone := EsyaModel.tas(self, 0.24, top)
	var man := _catalci if is_instance_valid(_catalci) and not _catalci.has_meta("kacti") else null
	if man:
		var yon := ladder.global_position - man.global_position
		man.rotation.y = atan2(yon.x, yon.z)
		if man.rig:
			man.rig.activity = "throw_up"
		Stage.grip_hold(man, stone, [Vector3(-0.2, -0.05, 0), Vector3(0.2, -0.05, 0)], -1.0, 0.0, {"top": true})
		NISANCI.ses_at(man, "zorlan", 4.0)
	await get_tree().create_timer(0.75, false).timeout
	if man:
		Stage.grip_release(man)
		if man.rig:
			man.rig.activity = "throw_down"
	Audio.sfx("whoosh_fly", -6.0, 0.7)
	if not is_instance_valid(stone):
		_stone_falling = false
		return
	top = stone.global_position
	var y1: float = player._ladder_t
	var at := ladder.point_at(minf(y1 + 2.3, ladder.height - 0.2)) + ladder.front_dir() * 0.4
	var tw := stone.create_tween()
	tw.tween_method(func(k: float):
		stone.global_position = Vector3(lerpf(top.x, at.x, k), lerpf(top.y, at.y, k * k), lerpf(top.z, at.z, k))
		stone.rotation.x = k * 4.0, 0.0, 1.0, 0.8)
	await tw.finished
	if man and man.rig and not man.has_meta("kacti"):
		man.rig.activity = "lean_down"
	if is_instance_valid(stone) and player.ladder == ladder and player._ladder_t - y1 > TAS_PAY * TIRMAN_HIZ:
		player.hurt(30.0, top)
		hud.bark("SPK_TOLGA", "D38O_T_STONE_HIT", 2.5)
	else:
		if not hud.chain_busy():      # reisin sözünü bekleyip surun üstünde bayat söyleniyordu
			hud.bark("SPK_SAILOR", "D38O_S_STONE_OK", 2.0)
	_stone_falling = false
	hud.set_qte("")
	if is_instance_valid(stone):
		var su := Vector3(at.x + 1.1, 0.0, at.z + 0.7)      # merdivenden seker, surun dibinde suya düşer
		var tw2 := stone.create_tween()
		tw2.tween_property(stone, "global_position", su, 0.55).set_ease(Tween.EASE_IN)
		tw2.tween_callback(func():
			Vfx.water_entry(self, su, 0.0, 0.8)
			Audio.sfx_at("sutun", su, 2.5, 0.93)
			stone.queue_free())


# ---------------------------------------------------------------- 3. şafak, halat, kurtarma

## Şafakta fusta Haliç'in ortasından süzülür: sancaklar surun üstünden ancak buradan görünür (rıhtımda taş duvara
## bakılıyordu). Pruva, mahmuz (15,6 m) rıhtıma değmeyecek kadar döner; sonunda sancak küpeştesi rıhtımda
const SAFAK_BAS := Vector3(-16.0, 0.0, 16.0)
var _yanas_k := 0.0


func _yanasma(k: float) -> void:
	_yanas_k = k
	var son := Vector3(GATE_X - 1.0, 0.0, QUAY.position.y - SeaBattle.GALLEY_RAIL_X - 0.5)
	var u := clampf(k / 0.9, 0.0, 1.0)
	var z := lerpf(SAFAK_BAS.z, son.z, u * u * (3.0 - 2.0 * u))
	galley.global_position = Vector3(lerpf(SAFAK_BAS.x, son.x, k), sin(_t * 1.3) * 0.04, z)
	var egim := (son.z - SAFAK_BAS.z) * 6.0 * u * (1.0 - u) / 0.9 / (son.x - SAFAK_BAS.x)
	var don := minf(atan(egim), asin(clampf((QUAY.position.y - 0.6 - z) / 16.5, 0.0, 0.95)))
	galley.rotation = Vector3(0, -PI * 0.5 - don, 0)
	if player.pinned:
		player.global_position = galley.to_global(Vector3(1.1, DECK + 0.05, 0.0))


func _dawn() -> void:
	phase = "dawn"
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH38O_DAWN"), 26, Color("f2e6c9")]], 1.6)
	hud.clear_card()
	_daylight(0.01, 0.55)
	for l: OmniLight3D in _fener_isigi:
		l.visible = false
	Night.mesaleler(galley, false)
	Audio.ambience("amb_shore_day")       # şafak: gece denizinin yerine rıhtım ve uzak şehir
	Audio.music("conquest_aftermath")     # şafak: şehir düştü
	# Uzakta batıda kara surlarının burçlarında sancaklar
	for k in 3:
		# Sisin içinde kalmasın (200 m'de kare dışında/puslu kalıyordu): kara surlarının Haliç ucundaki kulelere
		var p := Vector3(-70.0 - k * 16.0, 20.0 + k * 3.0, WALL_Z + 24.0 + k * 8.0)
		# 160-200 m ötede seçilsin diye büyük (eskiden 2 m'lik bayrak kadrajda nokta kadardı)
		Props.cyl(self, 0.22, 16.0, p, Color("4a3420"), Vector3.ZERO, 9)
		preload("res://scripts/world/ist/kumas.gd").bayrak(self, p + Vector3(0, 7.8, 0), Vector3.BACK, 9.0, 5.6, Color("b3262d"), [], 16, "BurcSancagi", 0.0, true)      # dalgalanan bez (kutu levhaydı)
	# Fusta kapının önündeki rıhtıma yanaşır (sancak tarafı rıhtıma)
	_yanasma(0.0)
	_oars(false)          # yanaşınca kürekler içeri alınır (rıhtımın üstüne uzanmasın)
	# Oyuncunun duracağı yerdeki (sancak, z ≈ 0) kürekçi kalkar: oturup kafasının içinde kalmasın (ekranı kapatıyordu)
	var stand_at := Vector3(1.1, 0, 0.0)
	var keep_r: Array = []
	for r: Person in (galley.get_meta("rowers", []) as Array):
		# Kadrajın kenarında kalanlar da (sağ kenarda sarıklı kürekçi şafak repliklerini kapatıyordu) karartmada kalkar;
		# öğlen kovalamasında sıralarına dönerler
		if is_instance_valid(r) and (r.position - stand_at).length() < 2.6:
			r.set_meta("seat_pos", r.position)
			_kurekci_sakla(r)
			_ashore.append(r)
		else:
			keep_r.append(r)
	galley.set_meta("rowers", keep_r)
	_stand(stand_at)
	# Yaşlı tayfa direk dibindeyse (OLD_POST) karartmada direğin iskele yanına geçer: oyuncunun durduğu yerden kıçtaki
	# tayfaya (D38O_S_03) bakış çizgisinin 0,3 m yanındaydı, "kuşkulu" dönüşünde (hooks_bad) başı çizgiye giriyordu
	# (VISAUDIT personhidden; e551de84'te de 10 koşuda 1 kez)
	if is_instance_valid(old_sailor) and old_sailor.position.distance_to(OLD_POST + Vector3(0, DECK, 0)) < 0.3:
		old_sailor.position = OLD_POST + Vector3(-0.7, DECK, 0)
	player.face(Vector3(-86.0, 26.0, WALL_Z + 32.0))       # sancakların olduğu yöne (batı)
	await hud.fade_to(0.0, 0.8)
	player.pinned = true      # güvertede durur ama çevresine bakar (yarım dakika donuk bekleniyordu)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ38O_SANCAK"), Vector3(-86.0, 26.0, WALL_Z + 32.0))
	if is_instance_valid(old_sailor):
		old_sailor.face_toward(Vector3(-86.0, 3.0, WALL_Z + 32.0))
		old_sailor.emote("point")
	# Sancak sözleri açıkta söylenir (yaklaşınca sur örter), "Hasan..." derken rıhtıma kürek kesilir: surdakilerin kaçışı
	# da tekne daha açıktayken, mazgalların üstünden görülür
	await hud.say_chain([["SPK_SAILOR2", "D38O_S2_02"], ["SPK_NIHAT", "D38O_N_02"]])
	var yol := create_tween()
	yol.tween_method(_yanasma, 0.0, 1.0, 13.0 if not GameState.autotest else 4.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	await hud.say_chain([["SPK_TOLGA", "D38O_T_03"]])
	hud.set_objective("")
	# "Surdakiler kaçıyor!": tekne daha 15 m açıktayken (dipten bakınca siper herkesi örtüyordu); mazgalların arasından
	# iki kuleye doğru koştukları görülür. "Kapı açıldı!": bakış kapıya
	_look_soft(Vector3(4.0, WALK_Y + 0.8, WALL_Z - 1.6), 0.7)
	hud.say_chain([["SPK_SAILOR", "D38O_S_03"]])
	if is_instance_valid(sailor):
		sailor.face_toward(Vector3(4.0, 3.0, WALL_Z))      # bağıran tayfa sura gösterir (kolları yanda duruyordu)
		sailor.emote("point")
	await get_tree().create_timer(0.5, false).timeout
	var kac := 0
	for n in get_children():
		if (n is Person or n is WallGuard or n is Soldier) and n.global_position.y > WALK_Y - 0.5:
			if n is WallGuard:
				(n as WallGuard).player = null      # oyuncuya dönük geri geri gidiyordu
			var dogu: bool = n.global_position.x > 2.0
			var yer := Vector3(17.2 if dogu else -17.2, WALK_Y, WALL_Z - 0.9 + (kac % 3) * 0.8)
			kac += 1
			var tw := n.create_tween()
			tw.tween_interval(0.12 * (kac % 4))
			tw.tween_property(n, "rotation:y", n.rotation.y + wrapf(PI * (0.5 if dogu else -0.5) - n.rotation.y, -PI, PI), 0.25)
			tw.tween_property(n, "global_position", yer, n.global_position.distance_to(yer) / 3.6)
			tw.tween_callback(n.hide)
	await get_tree().create_timer(1.9, false).timeout
	_look_soft(Vector3(GATE_X, QUAY_Y + 1.6, WALL_Z - 1.5), 0.8)
	if is_instance_valid(sokak):
		sokak.goster()      # kapının ardında, basamaklarda; tekne yanaşınca kaçarlar
	var gt := create_tween().set_parallel()
	gt.tween_property(gate_l, "rotation:y", deg_to_rad(-80.0), 1.4)      # içeri (şehre) açılır: rıhtımdaki görüşü kapatmasın
	gt.tween_property(gate_r, "rotation:y", deg_to_rad(80.0), 1.4)
	if is_instance_valid(_gate_block):
		_gate_block.queue_free()
	Audio.sfx("door_open", -4.0, 0.7)
	while hud.chain_busy():
		await get_tree().process_frame
	if yol.is_running():
		await yol.finished
	_yanasma(1.0)
	if is_instance_valid(sokak):
		sokak.kac()
	# Kapıya en yakın olan önce kalkar, her biri bir öncekinden 0,6 sn sonra: aynı şeritte aynı hızla yürüdüklerinden
	# aralık korunur (rastgele gecikmeyle uzaktan gelen yakındakine yetişip içine giriyordu, VISAUDIT)
	var leaving: Array = (galley.get_meta("rowers", []) as Array).filter(func(r): return is_instance_valid(r))
	leaving.sort_custom(func(a: Person, b: Person) -> bool:
		return absf(a.global_position.x - GATE_X) < absf(b.global_position.x - GATE_X))
	for i in leaving.size():
		var r: Person = leaving[i]
		var from := r.global_position
		r.set_meta("seat_pos", r.position)   # öğlen kovalamasında aynı sıraya döner
		_ashore.append(r)
		r.set_activity("")                   # kürekten kalkar (oturur gibi kayarak yürümesin)
		r.reparent(self)
		var tw := r.create_tween()
		# Rıhtıma atlar, rıhtımın ortasından kapının önüne yürür, kapıdan içeri girer. Eskiden kapıya çapraz yürüyüp kapının
		# yanındaki suru ve kuleyi deliyorlardı (WALKTHRU). Şerit: babadan (z 58,4) ve kulenin yüzünden (z 58,9) uzakta;
		# kapıdan geçiş açık kanatların arasında.
		var lane := QUAY.position.y + 0.5
		var gx := GATE_X + clampf(from.x - GATE_X, -0.7, 0.7)
		# Sıçrayış havada geçer: denetçi onu havada duran saymasın (iniş anında işaret kalkar)
		tw.tween_callback(r.set_meta.bind("climber", true)).set_delay(0.6 * i)
		tw.tween_property(r, "global_position", Vector3(from.x, QUAY_Y + 0.6, lane), 0.45)
		tw.tween_property(r, "global_position:y", QUAY_Y, 0.15)
		tw.tween_callback(r.remove_meta.bind("climber"))
		tw.tween_property(r, "global_position", Vector3(gx, QUAY_Y, lane), absf(from.x - gx) / 2.2 + 0.1)
		tw.tween_property(r, "global_position", Vector3(gx, QUAY_Y, WALL_Z), (WALL_Z - lane) / 2.2)
		# Sokağı çıkar, köşede gözden kaybolur (kapının altında birden yok oluyordu)
		var bas := Vector3(gx, QUAY_Y, WALL_Z)
		for q: Vector3 in (sokak.yol((gx - GATE_X) + (0.01 if i % 2 == 0 else -0.01)) if is_instance_valid(sokak) else []):
			tw.tween_property(r, "global_position", q, maxf(0.1, bas.distance_to(q) / 2.2))
			bas = q
		tw.tween_callback(_kurekci_sakla.bind(r))
		r.set_meta("karaya", tw)
	galley.set_meta("rowers", [])
	await hud.say_chain([["SPK_PATROL", "D38O_R_04"]])
	player.frozen = true
	player.pinned = false


var _ashore: Array = []
var _broken := 0
var chase_good := 0


## Su sütunu yakından geçince bir kürek kırılır ("Kürek kırıldı!"): o yanın kürekçisinin küreği kaybolur, kürekçi
## kürekten kalkar, tekne yavaşlar (her kırık kürek hızı %10 düşürür). Eskiden replik vardı, kırılan kürek yoktu.
func _break_oar(side: int) -> void:
	var rws: Array = (galley.get_meta("rowers", []) as Array).filter(func(r): return is_instance_valid(r))
	if rws.size() <= 1:
		return
	rws.sort_custom(func(a: Person, b: Person) -> bool:
		return galley.to_global(a.position).z * side > galley.to_global(b.position).z * side)      # sütunun geçtiği yan (tekne yoldan kayınca hep aynı yan seçiliyordu)
	var r: Person = rws.pop_front()
	for c in r.get_children():
		if c is OarGrip:
			for it: Dictionary in (c as OarGrip).oars:
				var o: Node3D = it["node"]
				Vfx.dust(self, o.global_position, 0.5)
				o.visible = false
			c.queue_free()
	r.set_activity("sit")
	galley.set_meta("rowers", rws)
	_broken += 1
	Audio.sfx("tahta_kir", -3.5, 0.93)          # kürek çatırdar


## HIZ: gizlenen kürekçi öğlene (_crew_back) dek işlenmez
func _kurekci_sakla(r: Person) -> void:
	r.hide()
	r.process_mode = Node.PROCESS_MODE_DISABLED


## Öğlen kovalaması: karaya çıkan tayfadan beşi sıralarına döner (Tolga'yla altı kürek; reis "Altı" diyor, eskiden
## tekne kürekçisizdi). Kürek kavrayışları (OarGrip) kürekçinin üstünde kaldığından aynı küreği çekerler.
func _crew_back(n: int) -> void:
	var back: Array = []
	for r: Person in _ashore:
		if back.size() >= n:
			break
		if not is_instance_valid(r):
			continue
		# Oturulan yerle yaşlı tayfanın arasındaki sancak sıraları boş kalır (konuşanı kapatıyordu, VISAUDIT)
		var sp: Vector3 = r.get_meta("seat_pos", r.position)
		if sp.x > 0.0 and sp.z > OLD_POST.z - 1.0 and sp.z < 4.5:
			continue
		var yt: Variant = r.get_meta("karaya") if r.has_meta("karaya") else null      # daha sokağı çıkıyorsa yürüyüşü biter
		if yt is Tween and (yt as Tween).is_valid():
			(yt as Tween).kill()
		r.reparent(galley)
		r.position = r.get_meta("seat_pos", r.position)
		r.rotation = Vector3.ZERO
		r.show()
		r.process_mode = Node.PROCESS_MODE_INHERIT
		r.set_activity("row")
		r.rig.row_phase = Rig.ROW_REST
		back.append(r)
	galley.set_meta("rowers", back)


func _oars(out: bool) -> void:
	for o: Node3D in galley.get_meta("oars", []):
		o.visible = out


func _daylight(t: float, k: float) -> void:
	if env == null:
		return
	var sm := env.sky.sky_material as ProceduralSkyMaterial
	var tw := create_tween().set_parallel()
	tw.tween_property(sm, "sky_top_color", Color("0b1330").lerp(Color("4a86c8"), k), t)
	tw.tween_property(sm, "sky_horizon_color", Color("2a3560").lerp(Color("f0b080") if k < 0.9 else Color("c8dcec"), k), t)
	tw.tween_property(sm, "ground_horizon_color", Color("1c2238").lerp(Color("a89878"), k), t)
	tw.tween_property(env, "ambient_light_energy", lerpf(env.ambient_light_energy, 0.8, k), t)
	# Sisin rengi de gecenin lacivertinden sabah pusuna döner (yoksa uzaktaki kıyılar gündüz lacivert kütle kalır)
	tw.tween_property(env, "fog_light_color", Color("1a2240").lerp(Color("d8c8b8") if k < 0.9 else Color("c8d4dc"), k), t)
	# Gecenin sis yoğunluğu gündüz de kalıyordu: karşı kıyı süt beyazı tek tondu, sur yamaçtan ayrılmıyordu
	var pus := lerpf(0.0034, 0.0013, clampf((k - 0.4) / 0.6, 0.0, 1.0))
	for c in get_children():
		if c is WorldEnvironment:
			c.set_meta("fog_cap", pus)
	tw.tween_property(env, "fog_density", minf(env.fog_density, pus), t)
	tw.tween_property(moon, "light_color", Color("fff4e0"), t)
	tw.tween_property(moon, "light_energy", lerpf(0.3, 1.2, k), t)
	tw.tween_property(moon, "rotation_degrees", Vector3(-10.0 - 38.0 * k, 120, 0), t)


## Halat: E basılı sarılır; gerilim kırmızıya girerken basılı tutulursa kopar (tekne sura vurur)
var _rope_hold := false
var _wraps := 0
var _rope: MeshInstance3D


func _rope_phase() -> void:
	phase = "rope"
	# Oyuncu rıhtıma atlar: babanın yanında, tekne arkasında (görüş açık)
	await hud.fade_to(1.0, 0.3)
	if is_instance_valid(sailor):
		sailor.visible = false         # o da karaya atladı: fustada reis, yaşlı tayfa ve Tolga kaldı
	player.global_position = BOLLARD + Vector3(-1.9, 0.05, 1.2)
	player.face(BOLLARD + Vector3(0.3, 0.2, -0.6))
	await hud.fade_to(0.0, 0.3)
	player.frozen = true
	_phase_banner("UI_B38O_ROPE_T", "UI_B38O_ROPE", 6.0, true)
	# Halat (yayma P3): tekneden babaya burgulu halat; oyuncunun elindeki ucu babadan iki yumruğa, oradan ayağının
	# dibindeki kangala. Elden çıkan parça yuvarlak kesitli, dış çizgisiz ağ (yakın planda düz silindir/çubuktu).
	_rope = MeshInstance3D.new()
	_rope.set_meta("no_walk", true)
	_rope.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rope.material_override = ThraceRoad.tube_material()
	add_child(_rope)
	var deck_pt := galley.to_global(Vector3(1.6, DECK + 0.5, 0.0))
	var bt := BOLLARD + Vector3(0, 0.4, 0)
	_line = Stage.rope(self, deck_pt, bt, 0.12, 0.025)
	var coil_at := player.global_position + Vector3(0.35, 0.0, -0.45)
	coil_at.y = QUAY_Y
	_coil = MeshInstance3D.new()
	_coil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_coil.material_override = ThraceRoad.tube_material()
	_coil.mesh = ThraceRoad.tube_mesh(ThraceRoad.coil_points(0.24, 3.0, 0.018), 0.017, Color("c8a878"))
	add_child(_coil)
	_coil.global_position = coil_at
	var t := 0.0
	var tension := 0.0
	var prog := 0.0
	var last_obj := ""
	while _wraps < 3 and t < 40.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		var txt := _fmt("UI_OBJ38O_ROPE2", [_wraps, int(prog * 100.0)])
		if txt != last_obj:
			last_obj = txt
			hud.set_objective(txt, BOLLARD + Vector3(0, 1.0, 0))
		var hold := Input.is_action_pressed("interact")
		if GameState.autotest:
			hold = tension < 0.62
		var drift := 0.25 + 0.2 * sin(t * 1.7)
		if hold:
			tension += (0.35 + drift) * dt
			prog += dt / 2.2
		else:
			tension = maxf(0.0, tension - 0.6 * dt)
		hud.set_chase(tr("UI_CH38O_TENSION"), clampf(tension, 0.0, 1.0), true, false)
		hud.set_prompt(GameState.tr_pad("UI_PROMPT38O_ROPE"))
		hud.set_qte(GameState.tr_pad("UI_QTE38O_LETGO") if tension >= 0.65 and hold else "")
		if tension >= 0.9 and hold:
			# Kopma: tekne sura vurur, küpeşte çatırdar
			snaps += 1
			tension = 0.0
			prog = 0.0
			Audio.sfx("ip_kop", 2.5, 0.86)
			Audio.sfx("agir_otur", -1.5, 0.86)
			Fx.trauma(0.5)
			hud.bark("SPK_PATROL", "D38O_R_SNAP", 3.0)
			var tw := galley.create_tween()
			tw.tween_property(galley, "position:z", galley.position.z + 0.4, 0.2)
			tw.tween_property(galley, "position:z", galley.position.z, 0.6)
		if prog >= 1.0:
			prog = 0.0
			_wraps += 1
			# Halat babanın beline sarılır (dik duran üç halkaydı: babanın içinden geçiyorlardı)
			Stage.rope_wrap(self, BOLLARD, 0.2, 0.24 + _wraps * 0.066, 0.24 + (_wraps + 1) * 0.066, 1.15, 0.026, Color("b89a6a"), _wraps * 0.9)
			Audio.sfx("ip_sur", 2.5, 0.93)
			if _wraps < 3:
				hud.bark("SPK_SAILOR2", "D38O_S2_WRAP", 1.8)
		# İp babadan iki yumruğa: gergin olunca düz, gevşekken sarkık; çekince eller geri gelir
		_rope_hands(tension, hold)
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	hud.set_qte("")
	hud.set_objective("")
	# Oyalanan oyuncunun yerine yaşlı tayfa sarar (eksik halkalar babada görünür)
	while _wraps < 3:
		_wraps += 1
		Stage.rope_wrap(self, BOLLARD, 0.2, 0.24 + _wraps * 0.066, 0.24 + (_wraps + 1) * 0.066, 1.15, 0.026, Color("b89a6a"), _wraps * 0.9)
		Audio.sfx("ip_sur", 2.5, 0.93)
		await get_tree().create_timer(0.4, false).timeout
	# Sarıldı: eller bırakır, elden kalan uç babanın dibinden kangala
	player.release_both()
	var g0 := BOLLARD + Vector3(-0.25, 0.04, 0.2)
	g0.y = QUAY_Y + 0.03
	_rope.mesh = ThraceRoad.tube_mesh([BOLLARD + Vector3(-0.2, 0.15, 0.05), g0, _coil.global_position + Vector3(0, 0.05, 0)], 0.016, Color("c8a878"))
	player.frozen = true


## Bağ halatı teknenin yeni yerine göre yeniden gerilir (tekne açılınca ucu havada kalmasın)
func _halat_yenile() -> void:
	var a := galley.to_global(Vector3(1.6, DECK + 0.5, 0.0))
	var b := BOLLARD + Vector3(0, 0.4, 0)
	if is_instance_valid(_line):
		Stage.rope_to(_line, Stage.sag_points(a, b, 0.12 if a.distance_to(b) < 2.6 else 0.03, 8))      # açılınca gergin
	else:
		_line = Stage.rope(self, a, b, 0.12, 0.025)


## Tekne halatının ucunda salınır: rıhtımdan açılır, sonra gelip vurur (halat her karede ucundan bağlı)
func _tekne_z(z: float) -> void:
	galley.position.z = z
	_halat_yenile()


var _line: MeshInstance3D
var _coil: MeshInstance3D


## Bağ halatını tutan iki yumruk (kameranın yereli): sağ el önde ve üstte, sol el altında; çekince ikisi birden geri gelir
const HALAT_R := 0.016
const HALAT_SAG := Vector3(0.0, -0.145, -0.58)
const HALAT_SOL := Vector3(-0.04, -0.30, -0.53)
const HALAT_CEK := Vector3(0.0, 0.0, 0.05)
const HALAT_EKSEN := Vector3(0.0, 0.94, -0.33)      # başparmaklar yukarı, babaya doğru


## İp babadan gelir, üstteki yumruğun başparmak yanından girip iki yumruğun içinden geçer, alttakinden kangala sarkar
## (eskiden ip babaya koştu, yumruklar kola dik: ikisi de ipin yanında boş duruyordu)
func _rope_hands(tension: float, pulling: bool) -> void:
	var cek := HALAT_CEK if pulling else Vector3.ZERO
	player.iki_tut(HALAT_SOL + cek, HALAT_EKSEN, HALAT_SAG + cek, HALAT_EKSEN, HALAT_R)
	var l := player.yumruk_yeri(true)
	var r := player.yumruk_yeri(false)
	var el := player.free_hand.global_basis.x.normalized()      # yumruğun içindeki oyuğun yönü (başparmak ucuna)
	var er := -player.hand.global_basis.x.normalized()
	const YARI := 0.04                                          # yumruğun yarı eni: bu boyda ip düz
	var b := BOLLARD + Vector3(0, 0.4, 0)
	var yol := Curve3D.new()
	yol.add_point(b, Vector3.ZERO, (r - b) / 3.0 + Vector3.DOWN * (1.0 - clampf(tension, 0.0, 1.0)) * 0.3)
	yol.add_point(r + er * YARI, er * 0.09, er * -0.02)
	yol.add_point(r - er * YARI, er * 0.02, er * -0.04)
	yol.add_point(l + el * YARI, el * 0.04, el * -0.02)
	yol.add_point(l - el * YARI, el * 0.02, el * -0.1)
	yol.add_point(_coil.global_position + Vector3(0, 0.05, 0), Vector3.UP * 0.4)
	var pts: Array = Array(yol.tessellate(4, 5.0))
	# Uçlar 5 mm'den az oynadıysa ağ yeniden kurulmaz
	var last: Array = _rope.get_meta("tube_pts", [])
	if last.size() == pts.size():
		var same := true
		for i in pts.size():
			if (last[i] as Vector3).distance_squared_to(pts[i]) > 0.000025:
				same = false
				break
		if same:
			return
	_rope.set_meta("tube_pts", pts.duplicate())
	_rope.mesh = ThraceRoad.tube_mesh(pts, 0.016, Color("c8a878"))


const CEK := preload("res://scripts/npc/bilekten_cek.gd")

func _rescue() -> void:
	phase = "rescue"
	# Suya düşen tayfa: tekne ile rıhtım arasında
	# Düşen, teknedeki tayfanın kendisi (aynı kılık, aynı SPK_SAILOR): teknedeki bedeni gizlenir, iki bedende aynı ses olmasın
	swimmer = Person.new({"coat": Color("7a4a3a"), "pants": Color("e8e0d0"), "hat": "azap", "mustache": true, "skin": Color("d9a07a")})
	swimmer.set_meta("spk", "SPK_SAILOR")
	if is_instance_valid(sailor):
		sailor.visible = false
	swimmer.set_meta("climber", true)
	add_child(swimmer)
	const ACIK := 1.7
	const DEGER := 0.42            # bağlı yerinden bu kadar daha gelince küpeşte rıhtıma değer
	var kiyi_z := galley.position.z
	var water_at := Vector3(BOLLARD.x - 3.5, -1.0, QUAY.position.y - 1.65)      # kapıdan uzakta (kanatlar görüşü kesmesin)
	player.frozen = true
	# Geride kalan tayfa kıçtan rıhtıma atlamış, kenardan kapıya koşar; ayağı kayar, tekneyle rıhtımın arasına düşer
	# (karaya çıktığı söylenen adam yeniden küpeştede belirip suya atlıyordu)
	swimmer.global_position = Vector3(QUAY.position.x + 0.5, QUAY_Y, QUAY.position.y + 0.32)
	swimmer.rotation.y = PI * 0.5
	var acil := create_tween()
	acil.tween_method(_tekne_z, kiyi_z, kiyi_z - ACIK, 1.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	Audio.sfx("wood_creak", -8.0, 0.9)
	_look_soft(Vector3(water_at.x - 0.6, QUAY_Y + 1.0, QUAY.position.y + 0.2), 0.5)
	await get_tree().create_timer(0.45, false).timeout
	var ftw := swimmer.create_tween()
	ftw.tween_property(swimmer, "global_position:x", water_at.x - 0.2, 0.85)
	ftw.tween_property(swimmer, "global_position", Vector3(water_at.x + 0.1, QUAY_Y + 0.12, QUAY.position.y - 0.45), 0.22)
	ftw.parallel().tween_property(swimmer, "rotation:x", -0.5, 0.22)
	ftw.tween_property(swimmer, "global_position", water_at, 0.36).set_ease(Tween.EASE_IN)
	await ftw.finished
	swimmer.rotation = Vector3.ZERO      # rıhtıma (+z) dönük: oyuncuya bakar
	swimmer.set_activity("swim")
	Audio.sfx("dalis", 3.5, 0.96)
	Vfx.water_entry(self, water_at, 0.0, 1.0)      # sıçrama, halka, damla (toz bulutu çıkıyordu; yayma P3)
	# Tolga kenara koşup diz çöker: iki metre geride ayaktayken adam rıhtım kenarının ardında kalıyordu
	var diz := create_tween().set_parallel(true)
	diz.tween_property(player, "global_position", Vector3(water_at.x - 0.25, QUAY_Y + 0.05, QUAY.position.y + 0.3), 0.9).set_trans(Tween.TRANS_SINE)
	diz.tween_property(player, "eye_height", 0.9, 0.9)
	diz.chain().tween_callback(func(): _look_soft(water_at + Vector3(0.1, 1.45, 0.5), 0.4))
	var cek = CEK.kur(player, swimmer, Transform3D(Basis(), Vector3(water_at.x, QUAY_Y, QUAY.position.y)), {"cikis": Vector3(1.1, 0.0, 0.6)})
	# Bağırış düşüşten sonra: adam suda görünürken (eskiden suda kimse yokken söyleniyordu)
	await hud.say("SPK_SAILOR2", "D38O_S2_FALL")
	var t := 0.0
	var prog := 0.0
	var bump := 5.0
	var lose := GameState.autotest_variant == "lose"
	_phase_banner("UI_B38O_RESCUE_T", "UI_B38O_RESCUE", 6.0, true)
	hud.set_objective(GameState.tr_pad("UI_OBJ38O_PULL2"), water_at + Vector3(0, 1.0, 0))
	var warned := false
	var ring_t := 0.0
	var vur := 9.0                  # son vuruştan beri geçen süre
	var soyledi := false
	while prog < 1.0 and t < 30.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		bump -= dt
		var warn := bump < 1.2
		if warn and not warned:
			warned = true
			Audio.sfx("wood_creak", -6.0, 0.8)        # vuruştan önce gıcırtı: uyarı
		var hold := Input.is_action_pressed("interact")
		if GameState.autotest:
			hold = not lose and not warn
		hud.set_prompt("" if cek.tuttu else GameState.tr_pad("UI_PROMPT38O_HAND"))      # tutunca yazı ellerin üstünden kalkar
		hud.set_qte(GameState.tr_pad("UI_QTE38O_BUMP2") if warn else "")
		if hold:
			prog = minf(1.0, prog + dt / 5.0)
		# Çırpınan adamın çevresinde su kıpırdar (yayma P3)
		ring_t -= dt
		if ring_t <= 0.0:
			ring_t = randf_range(0.6, 1.0)
			var wp := Vector3(swimmer.global_position.x, 0.0, swimmer.global_position.z)
			Vfx.water_ring(self, wp, 0.0, 0.3, 1.2, 1.2, 0.4)
			if randf() < 0.5:
				Vfx.water_drops(self, wp + Vector3(randf_range(-0.3, 0.3), 0, randf_range(-0.2, 0.2)), 0.0, 4)
		# Tekne: açıkta bekler, uyarıda yaklaşır, vurunca küpeştesi rıhtıma değer; aradaki adam suyun altına itilir
		vur += dt
		var ayri := lerpf(DEGER, -ACIK, smoothstep(0.1, 1.7, vur))
		if warn:
			var yk := clampf((1.2 - bump) / 1.2, 0.0, 1.0)
			ayri = lerpf(-ACIK, DEGER, yk * yk)
		_tekne_z(kiyi_z + ayri)
		var sik := clampf((ayri + 0.9) / 1.3, 0.0, 1.0)
		# Bilek bileğe tutar; adam çekildikçe rıhtımın kenarına yanaşır, tekne vurunca suya bastırılır
		cek.sur(dt, hold, prog, sik)
		if cek.tuttu and prog > 0.74 and not soyledi and bump > 2.2 and not GameState.autotest:
			soyledi = true
			hud.say_chain([["SPK_TOLGA", "D38O_T_PULL"]])      # "Tuttum! Elini ver!": çekerken; "Tamam" rıhtımda
		hud.set_chase(tr("UI_CH38O_PULL"), prog, false, false)
		if bump <= 0.0:
			bump = 5.0
			# Tekne rıhtıma vurur: gıcırtı, toz, sarsıntı; o an tutuyorsan el kayar
			Audio.sfx("wood_creak", -2.0, 0.5)
			Fx.trauma(0.4)
			Vfx.dust(self, Vector3(water_at.x, QUAY_Y, QUAY.position.y), 0.6)
			vur = 0.0
			warned = false
			if hold:
				prog *= 0.5
				Audio.sfx("splash", -6.0, 1.2)
				hud.bark("SPK_SAILOR2", "D38O_S2_SLIP", 2.5)
			elif prog > 0.0:
				hud.bark("SPK_SAILOR2", "D38O_S2_BUMP_OK", 1.8)
	hud.set_chase("", 0.0)
	hud.set_prompt("")
	hud.set_qte("")
	hud.set_objective("")
	tolga_pulled = prog >= 1.0
	if tolga_pulled:
		if not soyledi:
			hud.say_chain([["SPK_TOLGA", "D38O_T_PULL"]])
	else:
		await hud.say("SPK_SAILOR2", "D38O_S2_HOOK")
		# Yaşlı tayfa kancayla uzanır (eskiden yüzücü suyun içinden rıhtıma ışınlanıyordu)
		if is_instance_valid(old_sailor):
			old_sailor.reach_to(water_at + Vector3(0, 0.8, 0), 0.8)
	# Tolga geri asıldıkça adam yükselir, boş elini taşa dayar, dizini atıp çıkar; tekne açıkta kalır
	var ac := create_tween()
	ac.tween_method(_tekne_z, galley.position.z, kiyi_z - ACIK, 0.8)
	await cek.cikar(tolga_pulled)
	swimmer.set_activity("sit_ground")      # "sit" sandalye boyudur: havada oturuyordu
	swimmer.look_target = player
	_look_soft(swimmer.global_position + Vector3(0, 0.55, 0), 0.7)      # çöken adama bakar: teşekkürü karenin altında, kutunun ardında kalıyordu
	Vfx.water_exit(swimmer, func(_x: float, _z: float) -> float: return QUAY_Y, 5.0)      # sırılsıklam: damlar, birikinti
	while hud.chain_busy():
		await get_tree().process_frame
	await get_tree().create_timer(0.7, false).timeout      # oturup soluklanır; kart kamerası da yüzüne iner (kartta deniz görünüyordu)
	var don := create_tween().set_parallel(true)
	don.tween_method(_tekne_z, galley.position.z, kiyi_z, 1.6).set_trans(Tween.TRANS_SINE)
	don.tween_property(player, "eye_height", Player.EYE, 0.7)
	_look_soft(swimmer.global_position + Vector3(0, 0.55 - (Player.EYE - player.eye_height), 0), 0.7)
	await hud.say("SPK_SAILOR", "D38O_S_SAVED")
	if don.is_running():
		await don.finished
	_halat_yenile()
	player.eye_height = Player.EYE


func _petrion() -> void:
	phase = "petrion"
	# Tolga kapının önüne yürür (kurtarma yeri kapıdan uzakta): ihtiyarlar karşısında, yakında
	# (iki üç adım: karartmaya değmez; kurtarılan tayfa rıhtımın kenarında oturur kalır)
	await Stage.walk_player(player, Vector3(GATE_X - 3.6, QUAY_Y, QUAY.position.y + 1.85), 0.05, Vector3(GATE_X - 0.6, QUAY_Y + 1.4, QUAY.position.y + 1.7))      # kapıdan çıkanlara bakar (duvara bakıyordu)
	player.frozen = true
	# Petrion'un ihtiyarları kapının ardından rıhtıma iner, ellerinde anahtar
	for k in 3:
		var e := Person.new({"coat": [Color("4a4a58"), Color("5a4a3a"), Color("3a3a48")][k], "pants": Color("2a2a30"), "beard": true,
			"hair": Color("c8c8c0"), "robe": Color("3a3a40"), "skin": Color("d8b090")})
		e.set_meta("spk", "SPK_TOWNSMAN")
		add_child(e)
		e.global_position = Vector3(GATE_X - 1.0 + k * 1.0, QUAY_Y, WALL_Z + 1.0)
		var tw := e.create_tween()
		# Testte de konuşmadan önce rıhtıma varırlar (eskiden test 0,9 sn bekliyordu, ihtiyar kapı kanadının ardında konuşuyordu)
		tw.tween_property(e, "global_position", Vector3(GATE_X - 1.4 + k * 1.2, QUAY_Y, QUAY.position.y + 1.7), 2.4 if not GameState.autotest else 0.8)
		e.look_target = player
		elders.append(e)
	Props.cyl(elders[1], 0.02, 0.2, Vector3(0.3, 1.1, 0.25), Color("c8a040"), Vector3(0, 0, 90), 5)       # anahtar
	await get_tree().create_timer(2.4 if not GameState.autotest else 0.9, false).timeout
	player.face(elders[1].global_position + Vector3(0, 1.5, 0))
	_phase_banner("UI_B38O_PETRION_T", "UI_B38O_PETRION")
	hud.set_objective(tr("UI_OBJ38O_PETRION"), elders[1])
	player.pinned = true
	player.frozen = false
	await hud.say_chain([["SPK_TOWNSMAN", "D38O_TW_01"], ["SPK_PATROL", "D38O_R_05"]])
	player.frozen = true
	player.pinned = false
	hud.set_objective("")
	var pick := await hud.choose(["UI_C38O_EXACT", "UI_C38O_ADD"], 0.0, 0)
	petrion_word = "exact" if pick == 0 else "add"
	GameState.flags["petrion_word"] = petrion_word
	await hud.say("SPK_TOLGA", "D38O_T_TR" if pick == 0 else "D38O_T_TR_ADD")
	await hud.say("SPK_PATROL", "D38O_R_06")


# ---------------------------------------------------------------- 4. kovalamaca

## Kovalamacanın yolu: surun önünden sonra Haliç'in güney kıyısı (dünyanın rıhtımı) kuzeye çıkar; düz gidince tekne ve
## kaçan gemiler rıhtımın içinden geçiyordu. x ilerledikçe suyun ortasına açılan kayma ve eğimi.
func _yol_kay(x: float) -> float:
	return -44.0 * smoothstep(70.0, 230.0, x)


func _yol_don(x: float) -> float:
	return -PI * 0.5 - atan((_yol_kay(x + 4.0) - _yol_kay(x - 4.0)) / 8.0)


## Fustanın kendi yolu gemilerin 18 m solundan: oturulan yerden (x 1, z 4) direk 8° soldadır, kaçan gemiler onun sağında,
## açık suda kalır (aynı çizgide gidilince fotoğraflanacak gemi direğin arkasındaydı)
const KOVALA_Z := 12.0


func _fusta_z(x: float) -> float:
	return KOVALA_Z - 26.0 * smoothstep(60.0, 260.0, x)


func _fusta_don(x: float) -> float:
	return -PI * 0.5 - atan((_fusta_z(x + 4.0) - _fusta_z(x - 4.0)) / 8.0)


var _filo_z: Array = []
var _kovala_son := false          # iş bitti: gemiler uzaklaşır, fusta yavaşlayarak gider (son sözlerde deniz donuyordu)
var _son_hiz := 3.0


func _filo_yurut(dt: float, k := 1.0) -> void:
	for i in ships.size():
		if not is_instance_valid(ships[i]) or i >= _filo_z.size():
			continue
		var gx: float = ships[i].global_position.x + (8.5 if i < 2 else 7.5) * k * dt
		ships[i].global_position.x = gx
		ships[i].global_position.z = float(_filo_z[i]) + _yol_kay(gx)
		ships[i].rotation.y = _yol_don(gx)


## Genç ve yaşlı tayfa da iskelede öndeki iki boş küreğe oturur (sancak sıraları görüş için boş kalır; ikisi pruvada
## eli boş dikilip gemileri kapatıyordu)
func _ikisi_kurege() -> void:
	var bos: Array = _ashore.filter(func(r): return is_instance_valid(r) and not r.visible and (r.get_meta("seat_pos", Vector3.ZERO) as Vector3).x < 0.0)
	bos.sort_custom(func(a: Person, b: Person) -> bool: return (a.get_meta("seat_pos") as Vector3).z < (b.get_meta("seat_pos") as Vector3).z)
	var rws: Array = galley.get_meta("rowers", [])
	var k := 0
	for kim: Person in [old_sailor, sailor]:
		if k >= bos.size() or not is_instance_valid(kim):
			break
		var r: Person = bos[k]
		k += 1
		kim.look_target = null
		kim.set_activity("")
		kim.position = r.get_meta("seat_pos")
		kim.rotation = Vector3.ZERO
		kim.set_activity("row")
		kim.rig.row_phase = Rig.ROW_REST
		for c in r.get_children():
			if c is OarGrip and not (c as OarGrip).oars.is_empty():
				OarGrip.attach(kim, [[(c as OarGrip).oars[0]["node"], "both"]])
		rws.append(kim)
	galley.set_meta("rowers", rws)


func _chase() -> void:
	phase = "chase"
	_filo_z.clear()
	for s in ships:
		_filo_z.append(s.global_position.z)
	if is_instance_valid(_banner):
		_banner.queue_free()          # Petrion panosu kovalamada ekranda kalıyordu
	_oars(true)
	await hud.fade_to(1.0, 0.6)
	await hud.card([[tr("UI_CH38O_NOON"), 26, Color("f2e6c9")]], 1.4)
	hud.clear_card()
	_daylight(0.01, 1.0)
	for e in elders:
		e.queue_free()
	if is_instance_valid(_rope):
		_rope.queue_free()
	if is_instance_valid(_line):
		_line.queue_free()            # tekne kovalamaya çıktı: rıhtımdaki halat çözüldü (eskiden havada kalıyordu)
	if is_instance_valid(_coil):
		_coil.queue_free()
	if is_instance_valid(swimmer):
		swimmer.queue_free()
	if is_instance_valid(sailor):
		sailor.visible = true          # kurtarılan tayfa öğlen yine teknede
	_crew_back(3)
	_ikisi_kurege()
	galley.global_position = Vector3(20.0, 0.0, _fusta_z(20.0))
	galley.rotation = Vector3(0, -PI * 0.5, 0)        # pruva doğuya (+x)
	for s in ships:
		s.visible = true
		SeaBattle.fill_sails(s, 1.0)
	player.pinned = true
	_seat()
	_kurege_bak(ships[0].global_position.lerp(galley.to_global(Vector3(0, 0, -80.0)), 0.6), KOVALA_INIS)      # göğe bakıyordu: elindeki kürek kadrajın altında kalıyordu
	await hud.fade_to(0.0, 0.6)
	player.frozen = false      # kürek başında; kaçan gemilere bakarken dinler
	await hud.say_chain([["SPK_SAILOR2", "D38O_S2_03"]])
	hud.say_chain([["SPK_PATROL", "D38O_R_07"]])      # "Kürek!" denince kürek başlar, hedef görünür
	_phase_banner("UI_B38O_CHASE_T", "UI_B38O_CHASE", 4.0)
	_strokes.clear()
	meter.enabled = true
	player.frozen = false
	var target := Node3D.new()
	ships[1].add_child(target)
	target.position = Vector3(0, 9.0, 0)      # kaçan büyük geminin yelkenleri (6 m'de işaret öndeki kadırganın tentesine düşüyordu)
	# İşler sırayla: önce kürekle yetiş, sonra küreği bırakıp fotoğrafla, sonra yine kürek (ikisi aynı anda isteniyor, vizör
	# kürek göstergesinin ve hedef yazısının üstüne biniyordu)
	var isler: PackedStringArray = GameState.tr_pad("UI_OBJ38O_CHASE2").split("\n")
	hud.set_objective(isler[0], target, 0.0)      # işaret gemiyle gider
	cam = TespitCam.new(player, hud, target, "siege38o")
	hud.add_child(cam)
	cam.max_dist = 220.0       # hedef gemi tam kürekte ~38 sn'de 160 m'yi aşıyordu (pencere 40 sn)
	cam.cone_deg = 14.0
	cam.taken.connect(func(path: String):
		_photo = path
		if not _kovala_son:      # son saniyede çekilen fotoğraf biten işin yazısını geri getirmesin
			meter.enabled = true
			hud.set_objective(GameState.tr_pad("UI_OBJ38O_CHASE3"))
			if not GameState.autotest:
				_kurege_bak(target.global_position, KOVALA_INIS, 0.8)      # makineden küreğe döner
		hud.bark("SPK_NIHAT", "D38O_N_PHOTO_OK", 3.0))
	var foto := false                # fotoğraf sırası geldi
	var foto_t := 0.0
	var cekis := 0.0                 # Tolga küreği bırakınca tayfa aynı tempoda çeker
	var t := 0.0
	var gun_t := 6.0
	var ring_t := -1.0
	var ring_side := 0
	var ring: Node3D
	var gulle: Node3D
	var agiz := Vector3.ZERO
	var lose := GameState.autotest_variant == "lose"
	var dodges := 0
	var shots := 0
	var lane := 0.0
	var serit := 0.0
	while t < 42.0:
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		var emir: bool = hud.chain_busy() and gun_t >= 6.0      # reis bağırırken gemiler daha yol alıyor, süre işlemez
		if not emir:
			t += dt
		if not foto and t > 9.0 and ring_t < 0.0 and gun_t > 1.0:
			foto = true
			meter.enabled = false
			cam.start()
			hud.set_objective(isler[isler.size() - 1], target, 0.0)
			hud.bark("SPK_NIHAT", "D38O_N_PHOTO", 5.0)
		if foto and not cam.done and not emir:
			foto_t += dt
			if foto_t < 7.0:
				gun_t = maxf(gun_t, 1.5)      # nişan alana kadar top susar
			if not GameState.autotest:      # gemiler uzaklaşıyor: kalan süre hedefin yanında sayılır (kovalama habersizce bitiyordu)
				cam.sure = cam._gecen + maxf(0.05, 42.0 - t)
		cekis = meter.phase if meter.enabled else fmod(cekis + dt / RowMeter.PERIOD, 1.0)
		if Input.is_action_just_pressed("jump"):
			meter.press()
		while _strokes.size() > 0:
			if _strokes.pop_front():
				chase_good += 1       # son tablodaki "Kürek x/20" yalnız gece kürek bölümünü sayar
		var speed := (3.0 + 3.0 * meter.speed_factor()) * (1.0 - 0.1 * _broken)
		galley.global_position.x += speed * dt
		serit = lerpf(serit, lane, dt * 2.0)
		galley.global_position.z = _fusta_z(galley.global_position.x) + serit
		galley.rotation.y = _fusta_don(galley.global_position.x)
		_filo_yurut(dt, speed / 8.5 if emir else 1.0)
		_son_hiz = speed
		SeaBattle.row_oars(galley, cekis, true)
		_seat()
		if GameState.autotest and not cam.done and t > 4.0:
			player.face(target.global_position)
		# Kıç topu: ağız alevi, 2 sn sonra suda halka (sol ya da sağ); A/D ile reise yön söyle
		if not emir:
			gun_t -= dt
		if gun_t <= 0.0 and ring_t < 0.0 and shots < 4:
			gun_t = randf_range(7.0, 9.0)
			shots += 1
			var muzzle := ships[1].to_global(Vector3(0, SeaBattle.CARRACK_DECK + 1.0, 9.0))
			Vfx.gun_blast(self, muzzle, 1.0, Vector3.INF, true)      # öğle vakti: gecenin kara dumanı çıkıyordu
			Audio.sfx_at("top", muzzle, -2.0)
			# Pruva +x'e bakar: sağ +z, sol −z. Halka teknenin önündeki yolda (z sabit), sola/sağa kırınca tekne ondan ayrılır.
			ring_side = -1 if randf() < 0.5 else 1
			ring_t = 0.0
			ring = Props.ring(self, 1.2, 1.6, Vector3(galley.global_position.x + 6.0, 0.05, _fusta_z(galley.global_position.x + 6.0) + ring_side * 2.2), Color("f4f1ea"), Vector3.ZERO)
			hud.set_qte(GameState.tr_pad("UI_QTE38O_RING_R" if ring_side > 0 else "UI_QTE38O_RING_L"))
			# Taş gülle kıç topundan halkaya kadar gözle izlenir
			agiz = muzzle
			gulle = EsyaModel.tas(self, 0.17, muzzle, Vector3.ONE, Color("8a857c"))
		if foto and not cam.done:
			cam.active = ring_t < 0.0 and not is_instance_valid(_banner)      # kart okunurken ve gülle gelirken makine iner: vizör, uyarı ve kürek göstergesi üst üste biniyordu
		if ring_t >= 0.0:
			ring_t += dt
			if is_instance_valid(ring):
				ring.global_position = Vector3(galley.global_position.x + 6.0, 0.05, _fusta_z(galley.global_position.x + 6.0) + ring_side * 2.2)
				ring.scale = Vector3.ONE * (1.0 + ring_t * 0.4)
				if is_instance_valid(gulle):
					var gk := clampf(ring_t / 2.0, 0.0, 1.0)
					gulle.global_position = agiz.lerp(ring.global_position, gk) + Vector3(0, sin(gk * PI) * agiz.distance_to(ring.global_position) * 0.16, 0)
			var choice := 0
			if Input.is_action_just_pressed("move_left"):
				choice = -1       # sola (−z)
			elif Input.is_action_just_pressed("move_right"):
				choice = 1        # sağa (+z)
			if GameState.autotest and ring_t > 0.6 and not lose:
				choice = -ring_side
			if choice != 0 and ring_t < 2.0 and lane == 0.0:
				lane = choice * 4.0
				hud.bark("SPK_PATROL", "D38O_R_LEFT" if choice < 0 else "D38O_R_RIGHT", 1.6)
			if ring_t >= 2.0:
				# Su sütunu: halkanın yerinde; tekne o yana kırdıysa (ya da kırmadıysa) yakından geçer
				var hit := (lane == 0.0) or signf(lane) == float(ring_side)
				var at := Vector3(galley.global_position.x + 6.0, 0.0, _fusta_z(galley.global_position.x + 6.0) + ring_side * 2.2)
				# Gülle suya: sıçrama, iki halka, damla (yayma P3: ateş topu ve toz bulutuydu)
				Vfx.water_entry(self, at, 0.0, 1.6)
				Vfx.water_drops(self, at, 0.0, 10, 4.0, 0.04)
				Audio.sfx_at("sutun", at, 2.5, 0.86)
				if hit:
					splashes += 1
					_break_oar(ring_side)
					player.hurt(15.0, at)
					Fx.trauma(0.5)
					hud.bark("SPK_SAILOR", "D38O_S_SPLASH", 2.0)
				else:
					dodges += 1
					hud.bark("SPK_SAILOR", "D38O_S_DODGE", 2.0)
				if is_instance_valid(ring):
					ring.queue_free()
				if is_instance_valid(gulle):
					gulle.queue_free()
				ring_t = -1.0
				lane = 0.0
				hud.set_qte("")
	meter.enabled = false
	cam.stop()
	hud.set_qte("")
	hud.set_objective("")
	player.frozen = true
	if _photo.is_empty() and GameState.autotest:
		_photo = ""
	_kovala_son = true


func _end_text() -> void:
	player.pinned = true      # kürek başında oturur, çevresine bakar
	player.frozen = false
	await hud.say_chain([["SPK_NIHAT", "D38O_N_BOOM"], ["SPK_NIHAT", "D38O_N_CRETE"], ["SPK_PATROL", "D38O_R_END"],
	# Tolga'nın kendi çektiği dalda "sudan çektim"; kancayla yaşlı tayfanın çektiği dalda yalnız seyretmiştir
		["SPK_TOLGA", "D38O_T_END" if tolga_pulled else "D38O_T_END_ALT"], ["SPK_NIHAT", "D38O_N_END"]])
	player.frozen = true
	var ok := forks_braced >= 2 and fire_ok and tolga_pulled
	_outcome = "38O.1" if ok else "38O.2"
	GameState.flags["pulled_38o"] = tolga_pulled     # 39o: suya düşen tayfa onu Tolga'nın çekip çekmediğini hatırlar
	# Tutanak olanı yazar: çatal ya da ateş kaçtı ama adamı Tolga çekti (2B); adamı yaşlı tayfa çekti, fotoğraf da yok (2C)
	var ek := ""
	if not ok:
		ek = "B" if tolga_pulled else ("C" if _photo.is_empty() else "")
	Siege.record(38, _photo, "SIEGE_NOTE_38O_%s%s" % [_outcome.split(".")[1], ek])


func _on_focus(id: String) -> void:
	var k := ""
	match id:
		"sand":
			if phase == "ladder" and _fire_t >= 0.0 and not _has_sand:
				k = "UI_PROMPT38O_SAND"
	if phase == "ladder" and _has_sand and _kum_yeter():
		k = "UI_PROMPT38O_THROW"
	hud.set_prompt(GameState.tr_pad(k) if k != "" else "")


func _on_interact(id: String) -> void:
	match id:
		"sand":
			if phase == "ladder" and _fire_t >= 0.0 and not _has_sand:
				_has_sand = true
				_sand_t = _t
				_carry = Node3D.new()
				_carry.position = Vector3(-0.3, -0.62, -0.8)
				player.camera.add_child(_carry)
				player.free_hold = Vector3(-0.3, -0.32, -0.8)       # sol el kovanın kulpunda
				hud.set_prompt("")      # kova eldeyken "kum kovasını al" kalıyordu
				_sand.visible = false                                # güvertedeki kova alındı (iki kez görünmesin)
				Props.cyl(_carry, 0.17, 0.3, Vector3.ZERO, Color("6a4a2c"), Vector3.ZERO, 10, 0.19)
				Props.cyl(_carry, 0.15, 0.02, Vector3(0, 0.14, 0), Color("d8c08a"), Vector3.ZERO, 10)
				Props.strip_outlines(_carry)
				EsyaModel.kova_as(player, _carry, "kum_kovasi")      # G38 (eskisi 1,7 m'ye açılan ters koniydi)
				Carry.attach(player, _carry, {"weight": 0.55, "balance": true})
				hud.set_objective(GameState.tr_pad("UI_OBJ38O_THROW"), galley.to_global(Vector3(0.0, DECK + 0.8, -3.0)))
				return
	if phase == "ladder" and _has_sand and _t > _sand_t + 0.25:
		_throw_sand()


func _kurek_tut(kavrama: OarGrip) -> void:
	if kavrama == null or kavrama.oars.is_empty():
		if is_instance_valid(_kurek_el):
			_kurek_el.birak()
			player.free_hold = Vector3.INF
		_kurek_el = null
		return
	kavrama._cam_clear_on = false      # sap gözün altında: kameradan kaçmasına gerek yok (Kurekci ile aynı)
	kavrama._cam_clear = 0.0
	if not is_instance_valid(_kurek_el):
		_kurek_el = KUREKCI.el_kur(player)
		_kurek_el.kurekler.append(kavrama.oars[0]["node"])


var _sand_t := -10.0      # kovanın alındığı an: aynı E basışı kumu da atmasın
var _kurek_el: Node             # iki el kürekte (ortak parça: player/kurekci.gd)
var _ladder_hand := false


func _process(delta: float) -> void:
	_t += delta
	if _kovala_son and is_instance_valid(galley) and player.pinned:
		_son_hiz = move_toward(_son_hiz, 1.4, delta * 0.7)
		galley.global_position.x += _son_hiz * delta
		galley.global_position.z = lerpf(galley.global_position.z, _fusta_z(galley.global_position.x), minf(1.0, delta))
		galley.rotation.y = _fusta_don(galley.global_position.x)
		_filo_yurut(delta)
		SeaBattle.row_oars(galley, fposmod(_t * 0.4, 1.0), true)
		_seat()
	_place_banner()
	# Kürek başında iki el sapta: çömelince, kalkınca bırakır
	var phs: Array = galley.get_meta("phantoms", []) if is_instance_valid(galley) else []
	var rowing := phase in ["intro", "row", "chase"] and player.pinned and not phs.is_empty()
	if rowing == player._hand_shown:
		player.show_remote(not rowing)
	_kurek_tut(phs[0] if rowing and not _comelik else null)
	# Merdivenin ayağını tutarken sol el sol sırıkta (26O ile aynı); ateşe koşarken bırakır, kova alınca kovada
	if phase == "ladder" and not _has_sand:
		# İki el basamakta (yayma P3; sol el havadaydı). Bakış oyuncunun: girişte merdivenin yukarısına çevrildi,
		# çatal merdivenin tepesine iner (kadrajda)
		_ladder_grip(_holding and _braced)
	elif phase == "climb" and _ladder_hand:
		_ladder_hand = false
		player.free_hold = Vector3.INF
	if phase == "ladder":
		_ladder_hand = true
	if phase == "ladder" and _has_sand and _kum_yeter() != _kum_istem:
		_kum_istem = _kum_yeter()
		_on_focus(player.focus_id)
	if phase == "ladder" and _has_sand and _t > _sand_t + 0.25 and Input.is_action_just_pressed("interact"):
		_throw_sand()


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	player.pinned = false
	GameState.set_outcome(38, _outcome)
	await Siege.show_page(hud, 38)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(38)
			GameState.change_scene(nxt if nxt != "" else Siege.return_path())
		"replay":
			GameState.replay_scene()
		_:
			get_tree().quit()


func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW38O_TITLE")
	c.nodes = [
		{"id": "row", "key": "FLOW38O_ROW", "pos": Vector2(0.5, 0.1)},
		{"id": "ladder", "key": "FLOW38O_LADDER", "pos": Vector2(0.5, 0.22)},
		{"id": "news", "key": "FLOW38O_NEWS", "pos": Vector2(0.5, 0.34)},
		{"id": "petrion", "key": "FLOW38O_PETRION", "pos": Vector2(0.5, 0.46)},
		{"id": "chase", "key": "FLOW38O_CHASE", "pos": Vector2(0.5, 0.58)},
		{"id": "38O.1", "key": "FLOW_38O_1", "pos": Vector2(0.3, 0.72), "outcome": true},
		{"id": "38O.2", "key": "FLOW_38O_2", "pos": Vector2(0.7, 0.72), "outcome": true},
	]
	c.edges = [["row", "ladder"], ["ladder", "news"], ["news", "petrion"], ["petrion", "chase"], ["chase", "38O.1"], ["chase", "38O.2"]]
	for k in ["row", "ladder", "news", "petrion", "chase"]:
		c.taken[k] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		Grade.finish("38o"),
		tr("UI_CH38O_STATS") % [beats_good, maxi(beats_good, _vurus_firsat), forks_braced, 1 if oil_hit else 0, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "38O.1", "lose": "38O.2"}.get(v, "38O.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("38", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and forks == 3 and _wraps == 3
	ok = ok and GameState.flags.get("petrion_word", "") == "exact"
	if v != "lose":
		ok = ok and explored > 4.0
		ok = ok and beats_good + chase_good >= 10 and arrows == 0 and forks_braced == 3 and fire_ok and tolga_pulled and not oil_hit and cam.done
	else:
		ok = ok and forks_braced == 0 and not fire_ok and not tolga_pulled
	# 20 Nisan'ın izi: kancası tutana yaşlı tayfa merdivende yardım eder, sonra yerine döner
	if _t11_yedek > 0 or _row_d < ROW_FROM.distance_to(ROW_TO) - 0.1:      # oyuncu orada kalırdı
		printerr("AUTOTEST: merdiven yedek=%d kürek yolu=%.1f/%.1f" % [_t11_yedek, _row_d, ROW_FROM.distance_to(ROW_TO)])
		ok = false
	ok = ok and _helper == (v == "hooks_ok") and is_equal_approx(_swell_k, 0.5 if v == "hooks_ok" else 1.0)
	if _helper:
		ok = ok and old_sailor.activity != "carry"
	if v == "devriye" and not _devriye_ok:
		printerr("AUTOTEST: şehirdeki devriye denemesi kaldı")
		ok = false
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s kürek=%d ok=%d çatal=%d/%d ateş=%s çekti=%s yağ=%s sarım=%d foto=%s)" % [expected, _outcome,
			not page.is_empty(), beats_good, arrows, forks_braced, forks, fire_ok, tolga_pulled, oil_hit, _wraps, cam != null and cam.done])
	print("AUTOTEST %s chapter=38o variant=%s outcome=%s oars=%d arrows=%d forks=%d/%d fire=%s pulled=%s oil=%s snaps=%d splashes=%d explored=%.1f helper=%s slips=%d" % [
		"PASS" if ok else "FAIL", v, _outcome, beats_good, arrows, forks_braced, forks, fire_ok, tolga_pulled, oil_hit, snaps, splashes, explored, _helper,
		ladder_slips])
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
	# Kürek: gece, sur ve mazgallar
	galley.position = Vector3(ROW_TO.x, 0.0, 31.6)
	player.pinned = true
	_seat()
	player.face(Vector3(-6.0, 7.0, WALL_Z))
	SeaBattle.row_oars(galley, 0.3, true)
	meter.enabled = true
	await get_tree().create_timer(0.8, false).timeout
	await _shot_png("c38o_01_row.png")
	meter.enabled = false
	# Merdiven pruvadan sura
	galley.position = ROW_TO
	var foot := galley.to_global(Vector3(0, DECK, -9.4))
	var top := Vector3(foot.x, WALK_Y + 0.4, WALL_Z - 2.3)
	ladder = _merdiven((top - foot).length(), rad_to_deg(atan2((top - foot).z, (top - foot).y)), foot)
	ladder.position = foot
	ladder.rotation.y = PI
	add_child(ladder)
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(-16.0, 4.0, 40.0)
	cv.look_at(Vector3(-5.0, 4.5, 58.0), Vector3.UP)
	cv.fov = 60.0
	cv.make_current()
	await get_tree().create_timer(0.5, false).timeout
	await _shot_png("c38o_cover.png")
	# Öğle: kaçan gemiler
	_daylight(0.01, 1.0)
	for s in ships:
		s.visible = true
		SeaBattle.fill_sails(s, 1.0)
	cv.global_position = Vector3(30.0, 4.0, 26.0)
	cv.look_at(Vector3(80.0, 6.0, 32.0), Vector3.UP)
	await get_tree().create_timer(0.5, false).timeout
	await _shot_png("c38o_02_chase.png")
	# Surun üstünden şehre (içeri) bakış
	cv.global_position = Vector3(-6.0, WALK_Y + 1.7, WALL_Z - 0.5)
	cv.look_at(Vector3(-6.0, 4.0, WALL_Z + 60.0), Vector3.UP)
	await get_tree().create_timer(0.5, false).timeout
	await _shot_png("c38o_03_city.png")
	# Surun üstünden Ayasofya'ya (serbest gezintinin hedefi) ve rıhtımdan açık deniz kapısına
	var aya := _aya_pos()
	cv.global_position = Vector3(-6.0, WALK_Y + 1.7, WALL_Z + 1.0)
	cv.look_at(aya, Vector3.UP)
	await get_tree().create_timer(1.0, false).timeout
	await _shot_png("c38o_04_aya.png")
	print("aya scene pos ", aya, " dist ", aya.distance_to(cv.global_position))
	if is_instance_valid(_gate_block):
		_gate_block.queue_free()
	gate_l.rotation.y = deg_to_rad(-80.0)
	gate_r.rotation.y = deg_to_rad(80.0)
	cv.global_position = Vector3(GATE_X, QUAY_Y + 1.6, QUAY.position.y + 0.2)
	cv.look_at(Vector3(GATE_X, QUAY_Y + 1.0, WALL_Z + 8.0), Vector3.UP)
	await get_tree().create_timer(3.0, false).timeout
	await _shot_png("c38o_05_gate.png")
	get_tree().quit()
