extends Node3D
## Bölüm 22 — Kule (Tolga · 18 Mayıs 1453, şafak ve gece, Mesoteichion). docs/SIEGE.md §3.
##
## Osmanlılar bir gecede hendeğin önüne, derisi ıslatılmış tahta bir kuşatma kulesi kurar; önündeki hendeği
## toprakla doldururlar. Savunucular gece barut fıçılarını aşağı yuvarlayıp kuleyi yakar (Barbaro, 18–19 Mayıs).
## Oynanış: dış surun tepesinde üç fıçı. Fıçıyı oluğa koy, fitili yak, doğru anda bırak:
##   erken bırakırsan fitil uzun kalır, aşağıdakiler fıçıyı hendeğe iter · geç bırakırsan yamaçta patlar ·
##   hiç bırakmazsan oluğun ağzında patlar (Tolga'nın kaşları gider).
##   22.1 Kule Tolga'nın fıçısıyla yandı · 22.2 Kule yandı, Tolga'nın kaşı da · 22.3 Tolga ıskaladı,
##   Giustiniani'nin adamları yaktı (tarih yine aynı)
## Kolonya çantadaysa fıçılara dökülebilir (bir şişe): erken bırakılan fıçı da kuleyi tutuşturur (22.1'e, oradan
## Uzun Bekleyiş'e bir yol daha).
## Dallanma v3: Blakherna'nın (30) izi. Sur yolu tutulduysa (30.1) fitilleri İmparator'un topçusu keser: yeşil bant geniş;
## sura çıkıldıysa (30.2) fitiller aceleyle kesilmiştir: bant dar.
##   --autotest[=brow|miss|cologne|early|blakh_ok|blakh_bad]   (varsayılan: 22.1; cologne/early: hep erken bırakır,
##   kolonyalı/kolonyasız; blakh_ok: 30.1, 0,39'da bırakır (geniş bantta isabet); blakh_bad: 30.2, 0,44'te (dar bantta erken))

##   --autotest=yuru|kare   (TAŞIMA-5) gerçek Player botu fıçı döngüsünü yürür / altı an kaydedilir (--dialogshots=<klasör>)
## Sur seti (docs/SUR_SOZLESME.md "Bölüm bağdaştırıcısı"): true → eski LandWalls seti; `--eskisur` ya da `--eskisur=22` de
## eskiyi seçer. Yeni sette (Mesoteikhion kesimi, onarım aşama 4) oluk ve fıçılar eski yerinde, gediğin üstündeki sur yolu
## tahtasında (aşama 4'ün tahtası; eskinin kalas köprüsü ve iskelesi yerine); sur yolu yeni dış surun yüksekliğinde ve
## ortasında. Kule hendeğin ötesinde (ovanın başı eski z 36 ↔ yeni hendeğin uzak yakası: SurSet.ova_ofs); hendeğin kule
## önündeki dolgusu setin kendi dolgusudur (gediğin önü, x 0, en 10). Fıçı oluktan moloz yamacına, teras ve dolgu üstünden
## kulenin dibine yuvarlanır (süreler aynı).
const SavasAlani := preload("res://scripts/level/savas_alani.gd")
const Ofis := preload("res://scripts/level/ofis.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Nisanci := preload("res://scripts/combat/nisanci.gd")
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
const ESKI_SUR := false
const TOWER_ESKI := Vector3(-3.0, 0.0, 40.0)
var sur: SurSet
var TOWER := TOWER_ESKI
var WALK_Y := LandWalls.OUTER_H
## Sur yolunda kişilerin durduğu z (eski 15,0: yolun ortası)
var YOL_Z := 15.0
const OLUK_EG := 28.0            # derece: ova ucu aşağıda
const FICI_R := 0.33
var CHUTE := Vector3(-2.5, LandWalls.OUTER_H, LandWalls.OUTER_Z1 - 0.2)
var BARRELS := Vector3(3.5, LandWalls.OUTER_H, 15.0)
## Şafakta oyuncunun sur yolundaki x'i (eski −8). Yeni dış surun dişleri insan boyu: kuleye bakan mazgal açıklığı
## (gediğin solundaki ilk açıklık; −8'de dişin tam arkasındaydı, kule görünmüyordu: kare c22_yeni ilk tur an_01)
var SAFAK_X := -8.0
const FUSE_TIME := 2.6
const WIN_A := 0.42
const WIN_B := 0.68
## 30.2: aceleyle kesilmiş fitiller, fıçı fıçı ("kimi kısa yanar, kimi uzun"); ortalaması aynı
const FUSE_ACELE := [2.6, 2.2, 3.0]

var walls: LandWalls
var player: Player
var hud: Hud
var giust: Person
var tower: Node3D
var fight: WallFight
var _fire: Array[Node3D] = []
var _fire_light: OmniLight3D
var phase := "intro"
var _outcome := ""
var barrels_left := 3
var hits := 0
var singed := false
var carrying := false
var _carry: Node3D
var _chute_barrel: Node3D
var _fuse := -1.0
var _soaked := false          # fıçılara kolonya döküldü (erken bırakılan da tutuşur)
var _win_a := WIN_A           # 30.1: geniş, 30.2: dar
var _win_b := WIN_B
var _acele := false           # 30.2: fitiller FUSE_ACELE
var _fuse_sure := FUSE_TIME
var _anlatim := false         # gece emri sürüyor: fıçı alınıp taşınır, fitil sözler bitince yakılır
var _gauge: Control
var _photo := ""
var cam: TespitCam
var _t := 0.0


func _ready() -> void:
	GameState.snapshot(22)
	if GameState.autotest and GameState.autotest_variant.begins_with("blakh_"):
		GameState.chapter_outcomes[30] = "30.1" if GameState.autotest_variant == "blakh_ok" else "30.2"
	hud = Hud.new()
	add_child(hud)
	player = Player.new()
	add_child(player)
	player.frozen = true
	player.focus_changed.connect(_on_focus)
	player.interacted.connect(_on_interact)
	hud.set_fez(false)
	hud.set_signal(0)
	sur = SurSet.sec("22", ESKI_SUR)
	if sur.eski_mi:
		walls = LandWalls.new()
	else:
		var ss := SurSetSahne.new()
		ss.sur = sur
		ss.kalas = false         # hendek doldu diye kaygılanılırken 15 m yanda düşmana açık sağlam bir köprü duruyordu (22o'daki gibi)
		walls = ss
		WALK_Y = sur.dis_yol_y()
		YOL_Z = sur.dis_yol_z()
		CHUTE = Vector3(CHUTE.x, WALK_Y, sur.dis_sur_z1() - 0.2)
		BARRELS = Vector3(BARRELS.x, WALK_Y, YOL_Z)
		TOWER = TOWER_ESKI + sur.ova_ofs()
		SAFAK_X = _mazgal_x(-6.9)
	add_child(walls)
	SavasAlani.hendek.call_deferred(walls)
	SavasAlani.rampa.call_deferred(walls)
	walls.set_repair(LandWalls.STAGES)       # yeni sette: aşama 4 (barikat tam, sur yolu tahtası gediğin üstünde)
	_build()
	if GameState.autotest and GameState.autotest_variant in ["yuru", "kare"]:
		_yuru()
		return
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


func _build() -> void:
	if sur.eski_mi:
		_build_eski_yol()
	else:
		_build_yeni_yol()
	# Oluk: mazgal aralığından ovaya, aşağı eğik tahta kanal (açı tersti: ova ucu havaya kalkıyor, kulenin dibini kapatıyordu;
	# fıçı tahtaların içinden geçiyordu)
	var chute := Node3D.new()
	chute.position = CHUTE
	add_child(chute)
	# (tek düz levha ve iki yan kutuydu: dört döşeme tahtası, iki yan tahta, altında üç kuşak)
	var ol: Array = []
	for k in 4:
		ol.append([Mutfak.kalas_xf(Vector3(0.245, 0.055, 3.4 + 0.07 * (k % 2)), Vector3(-0.375 + k * 0.25, -0.575, 1.4), Vector3(OLUK_EG, 0, 0)), Color("7a5634").darkened(0.07 * ((k * 3) % 4))])
	for sx: float in [-0.52, 0.52]:
		ol.append([Mutfak.kalas_xf(Vector3(0.055, 0.34, 3.42), Vector3(sx, -0.45, 1.4), Vector3(OLUK_EG, 0, 0)), Color("5a3e26")])
	var eg := Basis(Vector3.RIGHT, deg_to_rad(OLUK_EG))
	for z: float in [-1.3, 0.0, 1.3]:
		ol.append([Mutfak.kalas_xf(Vector3(1.2, 0.07, 0.12), Vector3(0, -0.6, 1.4) + eg * Vector3(0, -0.04, z), Vector3(OLUK_EG, 0, 0)), Color("4a3422")])
	Mutfak.kalaslar(chute, ol)
	Props.interactable(self, "chute", Vector3(1.4, 1.4, 1.2), CHUTE + Vector3(0, 0.7, -0.6))
	# Barut fıçıları (kara, üstünde fitil)
	for i in 3:
		var b := Node3D.new()
		b.name = "Powder%d" % i
		b.position = BARRELS + Vector3(i * 0.7, 0, -0.3)
		add_child(b)
		_powder_barrel(b)
	Props.interactable(self, "powder", Vector3(2.4, 1.2, 1.2), BARRELS + Vector3(0.7, 0.6, -0.3))
	giust = Person.new({"face": "giustiniani", "coat": Color("8a8e96"), "pants": Color("3a3a40"), "hat": "condottiero",
		"beard": true, "skin": Color("e0b08a")})
	giust.position = Vector3(SAFAK_X + 2.0, WALK_Y, YOL_Z)      # şafakta oyuncudan 2 m (eski −8 ↔ −6)
	giust.rotation.y = PI * 0.5
	add_child(giust)
	giust.look_target = player
	_build_tower()
	# Garnizon: yürüyüş yolunun iki ucunda nöbetçiler (oyuncunun alanı x -25..5 boş), kule tepelerinde gözcüler,
	# iç surda sıra; aşağıda peribolosta ateş başında dinlenen yedekler
	Garrison.land_walls(self, [Vector2(-25.8, -19.4), Vector2(-12.6, 6.0), Vector2(7.2, 10.8)], [Vector2(-40.0, 30.0)], [], 22, 47.0, true,
		false, false, null if sur.eski_mi else sur)
	# Engelin ötesinde kaynar yağ kazanı; aşağıda gedikte gece boyu kazık çakan onarım ekibi; kule yandıkça içindekiler
	# alevler içinde kaçar
	fight = WallFight.new()
	fight.sur = sur        # kazık ve tomruklar yeni setin molozuna oturur (eski eğriyle 20-25 cm gömülüyordu)
	add_child(fight)
	fight.add_cauldron(Vector3(9.0, WALK_Y, YOL_Z), 2240)
	if sur.eski_mi:
		fight.add_builders(LandWalls.BREACH + Vector3(0, 0, -2.6), 4, 2250)
		fight.add_carriers(LandWalls.DEPOT + Vector3(-2.6, 0, 2.6), LandWalls.BREACH + Vector3(0, 0, -3.4), 3, 2260)
	else:
		# Bölüm 20'nin yeni setteki yerleri (onarım ekibi gedik önünde, taşıyıcılar depodan teslim yerine)
		fight.add_builders(sur.gedik_onu() + Vector3(0, 0, 1.1), 4, 2250)
		fight.add_carriers(sur.depo() + Vector3(-2.6, 0, 2.6), sur.gedik_onu() + Vector3(0, 0, -0.4), 3, 2260)
	for k in 2:
		var okcu := Garrison.man(self, Vector3(-11.0 - k * 1.3, WALK_Y, (14.72 if sur.eski_mi else sur.dis_yol_ic_z()) + k * 0.1), 0.15 - k * 0.3, 2230 + k, "bow")   # kulenin dibinde okçular
		_okcular.append(okcu)
	for spec in [[Vector3(-14.0, 0, 7.5), 5], [Vector3(13.0, 0, 8.5), 5], [Vector3(-27.0, 0, 8.0), 4]]:
		var fp: Vector3 = spec[0]
		if not sur.eski_mi and sur.engelde(fp):
			fp = Vector3(fp.x, 0.0, FIRE_Z_YENI)
		walls.lights.append(Garrison.fire_ring(self, fp, spec[1], 2200 + int(spec[0].x)))
	# Hendeğin kule önündeki kısmı doldurulmuş: toprak rampası (yeni sette setin kendi dolgusu, SurSetSahne.dolgu 1)
	if sur.eski_mi:
		Props.box(self, Vector3(10.0, 3.2, 16.0), Vector3(TOWER.x, -1.4, 28.0), Color("5a4630"))
	_gauge = Control.new()
	_gauge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_gauge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gauge.draw.connect(_draw_gauge)
	hud.add_child(_gauge)


## Yeni sette sur yolunda verilen x'e en yakın dış mazgal açıklığının x'i (Bölüm 25 _mazgal_x)
func _mazgal_x(x: float) -> float:
	var best := sur.dis_yol_x(x)
	var bd := INF
	for m: Dictionary in sur.a.mazgallar("dis"):
		var mx: float = (m["ayak"]["yerel"] as Vector3).x + sur.ofs.x
		if absf(mx - x) < bd and sur.dis_yol_bos(mx):
			bd = absf(mx - x)
			best = mx
	return best


## Yeni sette peribolos ateşlerinden iç kulenin (ve eteğinin) içine düşen yerine konduğu z (dış surun dibi eteğinin önü)
const FIRE_Z_YENI := 10.6


## Yeni set: dış sur yolu aşama 4'ün tahtasıyla gediğin üstünden birleşir; mazgalları insan boyu. Gediğin üstündeki tahtanın
## ova kenarında mazgal yok: eskinin görünmez korkuluğu (düşülmesin) yalnız orada.
func _build_yeni_yol() -> void:
	var hw := sur.gedik_bosluk() + 0.6
	var b := Props.solid(self, Vector3(hw * 2.0, 1.1, 0.3), Vector3(0, WALK_Y + 0.55, sur.dis_sur_z1() + 0.12), Color("b8a888"))
	b.get_child(0).visible = false
	b.set_meta("no_climb", true)
	# Şehir kenarı da açıktı: geri adım atan 8,5 m aşağı düşüyor, dönüş yolu olmadığından bölüm bitmiyordu. Tahtanın dış
	# kirişine çakılı direkler, üstte sırık, ortada ip
	var z := sur.dis_sur_z0() + 0.16
	var ic := Props.solid(self, Vector3(hw * 2.0, 1.1, 0.3), Vector3(0, WALK_Y + 0.55, sur.dis_sur_z0() + 0.1), Color("b8a888"))
	ic.get_child(0).visible = false
	ic.set_meta("no_climb", true)
	var u := IstSurlar.GEDIK_W * 0.5
	var l: Array = []
	var ip: Array = []
	for i in 6:
		var x := lerpf(-u + 0.06, u - 0.06, i / 5.0)
		l.append([Vector3(x, WALK_Y - 0.36, z), Vector3(x, WALK_Y + 1.1, z), 0.05])
		if i == 5:
			break
		var x2 := lerpf(-u + 0.06, u - 0.06, (i + 1) / 5.0)
		l.append([Vector3(x - 0.14, WALK_Y + 0.97, z + 0.08), Vector3(x2 + 0.14, WALK_Y + 0.99, z + 0.08), 0.036])
		var p := Stage.sag_points(Vector3(x, WALK_Y + 0.56, z), Vector3(x2, WALK_Y + 0.56, z), 0.07, 6)
		ip.append_array(p if ip.is_empty() else p.slice(1))
	Mutfak.direkler(self, l, Color("7a5a3a"), 22)
	Stage.rope_to(Stage.rope(self, ip[0], ip[1], 0.0, 0.022), ip)


func _build_eski_yol() -> void:
	# Surun tepesi: yürüyüş yolunun dış kenarında mazgal boyu korkuluk (düşülmesin), iç kenarında alçak duvar
	var zc := (LandWalls.OUTER_Z0 + LandWalls.OUTER_Z1) * 0.5
	# (İç kenar ve iki uç açık: yürüyüş yolu boyunca gidilir, peribolosa atlanır)
	for spec in [[Vector3(30, 1.1, 0.3), Vector3(-10.0, WALK_Y + 0.55, LandWalls.OUTER_Z1 - 0.05)]]:
		var b := Props.solid(self, spec[0], spec[1], Color("b8a888"))
		b.get_child(0).visible = false
		b.set_meta("no_climb", true)
	# Gedik yürüyüş yolunu böler: iki ucu sağlam sura oturan kalas köprü, altında moloz tepesinden yükselen ahşap
	# iskele (dikmeler, kuşaklar, çaprazlar): köprü havada durmaz
	var span := LandWalls.BREACH_W + 2.0 * LandWalls.EDGE_W + 0.4
	Props.solid(self, Vector3(span, 0.2, 1.8), Vector3(0, WALK_Y - 0.07, zc), Color("8a6440"))   # sur üstünden 3 cm yüksek (yüzler çakışmasın)
	for k in 9:
		Props.box(self, Vector3(0.03, 0.02, 1.8), Vector3(-span * 0.5 + 0.8 + k * (span - 1.6) / 8.0, WALK_Y + 0.035, zc), Color("5a3e26"))
	var wood := Color("6a4a2c")
	for x: float in [-3.3, -1.1, 1.1, 3.3]:
		for dz: float in [-0.75, 0.75]:
			var gy := LandWalls.rubble_y(x, zc + dz)
			var h := WALK_Y - 0.2 - gy
			Props.box(self, Vector3(0.22, h, 0.22), Vector3(x, gy + h * 0.5, zc + dz), wood)
		Props.box(self, Vector3(0.16, 0.18, 1.8), Vector3(x, WALK_Y - 0.3, zc), wood.darkened(0.1))       # başlık kirişi
		Props.box(self, Vector3(0.12, 0.14, 1.7), Vector3(x, 4.8, zc), wood.darkened(0.1))
	for dz: float in [-0.75, 0.75]:
		for y: float in [4.8, WALK_Y - 0.3]:
			Props.box(self, Vector3(6.8, 0.14, 0.12), Vector3(0, y, zc + dz), wood.darkened(0.15))     # kuşak
		for i in 3:
			var x0: float = [-3.3, -1.1, 1.1][i]
			var ang := rad_to_deg(atan2(WALK_Y - 0.3 - 4.8, 2.2)) * (1.0 if i % 2 == 0 else -1.0)
			# Çapraz iki kuşağın ve iki dikmenin arasını tam kaplar (sabit 3 m'ydi: iki ucu dikmeye değmeden havadaydı)
			var brace := Vector2(2.2, WALK_Y - 0.3 - 4.8).length()
			Props.box(self, Vector3(brace, 0.1, 0.1), Vector3(x0 + 1.1, (4.8 + WALK_Y - 0.3) * 0.5, zc + dz), wood.darkened(0.2), Vector3(0, 0, ang))


func _powder_barrel(b: Node3D) -> void:
	Props.cyl(b, 0.32, 0.8, Vector3(0, 0.4, 0), Color("2e2a26"), Vector3.ZERO, 10)
	for y: float in [0.15, 0.65]:
		Props.cyl(b, 0.33, 0.05, Vector3(0, y, 0), Color("6a6a70"), Vector3.ZERO, 10)
	EsyaModel.k38(b, "esya_barut_fici", {"e": EsyaModel._DUZ_E, "k": Vector3(1, 1, 1), "kutu": AABB(Vector3(-0.33, 0, -0.33), Vector3(0.66, 0.8, 0.66))})      # G38
	var f := Node3D.new()      # tapadan çıkan fitil ipi (düz beyaz çubuktu)
	f.name = "Fitil"
	b.add_child(f)
	f.position = Vector3(-0.03 if b.has_node("GModel") else 0.1, 0.78, 0)
	_fitil_ipi(f, 0.24)


## Bükümlü, kıvrık fitil ipi: +Y boyunca
func _fitil_ipi(n: Node3D, boy: float) -> void:
	var o := Ofis.new()
	var on := Vector3.ZERO
	for i in range(1, 11):
		var t := i / 10.0
		var p := Vector3(0.035 * sin(t * 4.2), t * boy, 0.022 * sin(t * 6.5 + 0.6) - 0.012)
		o.boru(on, p, 0.0085 - 0.002 * t, Color("8c7448").darkened(0.18 * (i % 2)), "mat", 7)
		on = p
	o.kur(n)


## Yan yatmış fıçı: kok fıçının ortası; dönen parça (kendi ekseninde yuvarlanır) geri verilir. Olukta dik duruyordu
func _yatik_fici(kok: Node3D) -> Node3D:
	var don := Node3D.new()
	don.name = "Don"
	kok.add_child(don)
	var ic := Node3D.new()
	don.add_child(ic)
	ic.rotation.z = PI * 0.5
	ic.position = Vector3(0.4, 0, 0)
	_powder_barrel(ic)
	return don


## Oluğun tahtası üstünde, yarıçapı yari olan fıçının ortası (z: oluk ağzından ovaya, yerel)
func _oluk_nokta(z: float, yari: float) -> Vector3:
	var e := deg_to_rad(OLUK_EG)
	return CHUTE + Vector3(0, -0.575 - (z - 1.4) * tan(e) + (yari + 0.03) / cos(e), z)


## Yanan fitil: fıçının tapasından çıkan ip kısalır, ucunda kıvılcım ve ince duman (yandığı yalnız ekran çubuğundan belliydi)
const FITIL_BOY := 0.42
var _fitil: Node3D
var _fitil_uc: Node3D
var _fitil_t := 0.0

func _fitil_kur(kok: Node3D) -> void:
	_fitil = Node3D.new()
	kok.add_child(_fitil)
	_fitil.position = Vector3(-0.41, 0.02, 0)
	_fitil.rotation_degrees = Vector3(-24, 0, 38)
	_fitil_ipi(_fitil, FITIL_BOY)
	_fitil_uc = Node3D.new()
	kok.add_child(_fitil_uc)
	Flame.add(_fitil_uc, Vector3(0, -0.02, 0), 0.10, 0.17, 0.42)
	var l := OmniLight3D.new()
	l.light_color = Color("ffb050")
	l.light_energy = 1.3
	l.omni_range = 3.2
	_fitil_uc.add_child(l)
	Vfx.smoke_wisp(_fitil_uc, _fitil_uc.global_position, 1.2, Vector3(0.1, 0, -0.25)).amount = 10
	_fitil_yanar(0.0)


func _fitil_yanar(delta: float) -> void:
	if not is_instance_valid(_fitil):
		return
	var k := 1.0 - 0.93 * clampf(_fuse, 0.0, 1.0)
	_fitil.scale = Vector3(1, k, 1)
	_fitil_uc.position = _fitil.transform * Vector3(-0.03, FITIL_BOY, 0.004)
	_fitil_t -= delta
	if _fitil_t <= 0.0:
		_fitil_t = 0.09
		Vfx.sparks(self, _fitil_uc.global_position, 0.35)


## Kuşatma kulesi: SiegeTower.build (fragman da kullanır).
func _build_tower() -> void:
	tower = SiegeTower.build(self, TOWER)
	_fire_light = tower.get_node("FireLight") as OmniLight3D


## Kuleye ateş: her isabette alevler büyür.
var _fire_snd: AudioStreamPlayer3D

func _burn(level: int) -> void:
	_fire.append_array(SiegeTower.burn(tower, level))
	_disa_yansin(level)
	if _fire_snd == null:
		_fire_snd = Audio.loop_at("fire_crackle", tower, 0.0)     # kule sessiz yanıyordu


## Yangın derinin DIŞ yüzünde, oyuncuya bakan yanda görünür (SiegeTower.burn alevleri derinin ardında doğuyor: "yanan kule"
## karesinde kule sapasağlamdı). Deri aşağıdan yukarı kararır, kenarları közlenerek delik delik açılır, iskelet görünür
var _yangin_sv := 0
var _deri_m: ShaderMaterial
var _cephe := -3.0

const DERI_YANIK := """
shader_type spatial;
render_mode cull_disabled;
uniform sampler2D doku : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform float cephe = -3.0;
uniform float delik = 0.0;
uniform float kule_y = 0.0;
varying vec3 dp;
varying vec3 yp;
float h3(vec3 p) { p = fract(p * 0.3183099 + 0.1); p *= 17.0; return fract(p.x * p.y * p.z * (p.x + p.y + p.z)); }
float gr(vec3 x) {
	vec3 i = floor(x); vec3 f = fract(x); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(h3(i), h3(i + vec3(1, 0, 0)), f.x), mix(h3(i + vec3(0, 1, 0)), h3(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(h3(i + vec3(0, 0, 1)), h3(i + vec3(1, 0, 1)), f.x), mix(h3(i + vec3(0, 1, 1)), h3(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}
void vertex() { dp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; yp = VERTEX; }
void fragment() {
	float n = gr(dp * 1.15) * 0.62 + gr(dp * 3.1 + 7.0) * 0.28 + gr(dp * 9.0) * 0.10;
	float yan = smoothstep(cephe + 1.6, cephe - 2.6, dp.y - kule_y + (n - 0.5) * 3.4);
	float esik = yan * delik * 0.56;
	if (n < esik) { discard; }
	float kenar = (1.0 - smoothstep(0.0, 0.055, n - esik)) * step(0.02, esik);
	vec3 r = pow(COLOR.rgb, vec3(2.2)) * texture(doku, yp.xy * 0.55).rgb;
	ALBEDO = mix(r, vec3(0.012, 0.010, 0.009), clamp(yan * 1.25, 0.0, 1.0));
	ROUGHNESS = mix(0.55, 0.95, yan);
	EMISSION = vec3(1.0, 0.30, 0.05) * kenar * (1.6 + 0.7 * sin(TIME * 5.0 + n * 40.0)) + vec3(0.55, 0.10, 0.02) * yan * smoothstep(0.62, 0.75, gr(dp * 5.0 + vec3(0.0, -TIME * 0.25, 0.0))) * 0.8;
}
"""

func _disa_yansin(level: int) -> void:
	if level <= _yangin_sv or tower == null:
		return
	if _deri_m == null:
		var sh := Shader.new()
		sh.code = DERI_YANIK
		_deri_m = ShaderMaterial.new()
		_deri_m.shader = sh
		_deri_m.set_shader_parameter("doku", Dressing.siva_doku())
		_deri_m.set_shader_parameter("kule_y", tower.global_position.y)
		for m in tower.find_children("Deri_Kaplama*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = _deri_m
	var once := _cephe
	_cephe = 4.4 if level == 1 else 15.5
	var tw := create_tween().set_parallel(true)
	tw.tween_method(func(v: float) -> void: _deri_m.set_shader_parameter("cephe", v), once, _cephe, 2.2 if level == 1 else 4.5)
	tw.tween_method(func(v: float) -> void: _deri_m.set_shader_parameter("delik", v), 0.55 * _yangin_sv, 0.75 if level == 1 else 1.0, 3.5 if level == 1 else 6.0)
	# Alevler: önce dipte, sonra bütün katlarda ve tepede; önde z −2,7, yanlarda x ±2,7
	var yer: Array = []
	if _yangin_sv < 1:
		yer += [[-1.8, 0.7, 1.3, 2.4], [-0.7, 0.5, 1.6, 3.0], [0.6, 0.6, 1.4, 2.6], [1.7, 0.8, 1.2, 2.2], [-1.2, 2.6, 1.0, 1.9], [1.1, 2.9, 0.9, 1.7]]
	if level >= 2:
		yer += [[-0.1, 3.4, 1.5, 2.8], [-1.8, 4.6, 1.2, 2.4], [1.7, 5.0, 1.3, 2.6], [0.5, 6.4, 1.2, 2.5], [-1.0, 7.4, 1.3, 2.6], [1.6, 8.3, 1.1, 2.3],
			[-1.9, 9.6, 1.1, 2.4], [0.2, 10.2, 1.3, 2.7], [1.3, 11.6, 1.2, 2.6]]
	for q: Array in yer:
		_dis_alev(Vector3(q[0], q[1], -2.72), q[2], q[3], (float(q[1]) - 0.5) * (0.12 if level == 1 else 0.28))
	if level >= 2:
		for sx: float in [-1.0, 1.0]:
			for q: Array in [[-1.6, 1.2, 1.3, 2.6], [-1.5, 5.2, 1.2, 2.5], [0.9, 3.0, 1.2, 2.4], [-1.2, 9.4, 1.2, 2.5]]:
				_dis_alev(Vector3(sx * 2.72, q[1], q[0]), q[2], q[3], float(q[1]) * 0.28)
		for q: Array in [[-1.4, -1.0], [0.3, -1.6], [1.5, 0.4], [-0.4, 1.2]]:      # tepe döşemesi
			_dis_alev(Vector3(q[0], 13.7, q[1]), 1.7, 3.4, 3.8 + absf(q[0]) * 0.4)
	# Gövdeli ateş (kor, kıvılcım, is) dipte; ikinci isabette tepede de. Duman sütunu ordugâha doğru sürüklenir
	Vfx.fire(tower, Vector3(0.2, 0.4, -3.0), 1.3 if level == 1 else 1.9, Vector3(0.2, 0, 0.5))
	Vfx.smolder(tower, Vector3(0.4, 4.5 if level == 1 else 8.5, -2.9), 1.5 if level == 1 else 2.2, true, true)
	if level >= 2:
		get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
			if is_instance_valid(tower):
				Vfx.fire(tower, Vector3(0, 13.7, -0.6), 2.0, Vector3(0.2, 0, 0.5))
				Vfx.smolder(tower, Vector3(0, 16.0, 0), 2.4, true, true))
	_yangin_sv = level


func _dis_alev(p: Vector3, en: float, boy: float, gec: float) -> void:
	var f := Flame.add(tower, p, en, boy)
	f.scale = Vector3(0.05, 0.05, 0.05)
	var tw := f.create_tween()
	tw.tween_interval(maxf(gec, 0.01))
	tw.tween_property(f, "scale", Vector3.ONE, 1.1).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func() -> void: _fire.append(f))      # titremesi _process'te


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	await hud.card([[tr("UI_CH22_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH22_SUB"), 20, Color(1, 1, 1, 0.7)]], 2.8)
	hud.clear_card()
	walls.make_dawn(0.01)
	_safak_halk()
	# Oyuncu komutanın yanına, sur yolu boyunca bakarak başlar; kuleyi mazgala yürüyünce KENDİSİ görür (kare kuleye dönük
	# açılıyor, "mazgala yürü" işi başlamadan bitmiş oluyordu)
	player.global_position = Vector3(SAFAK_X - 2.7, WALK_Y + 0.05, dis_ic_z())
	player.face(giust.global_position + Vector3(0, 1.45, 0))
	player.show_remote(true)             # Tolga'nın eli açık, elde eşya (kuşatma bölümlerinde el hiç açılmıyordu)
	_capture_mouse()
	var mzg := Vector3(SAFAK_X, WALK_Y + 1.4, YOL_Z if sur.eski_mi else sur.dis_yol_on_z())
	hud.set_objective(tr("UI_OBJ22_GO"), mzg)
	player.frozen = GameState.autotest
	await hud.fade_to(0.0, 1.2)
	# "O... dün burada yoktu": kule gerçekten görüş alanına girince (bakmayan 9 sn sonra yine duyar)
	var t0 := 0.0
	while t0 < 9.0 and not GameState.autotest:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t0 += get_process_delta_time()
		if t0 > 0.6 and _kule_gorunur():
			break
	hud.set_objective(tr("UI_OBJ22_LOOK"), TOWER + Vector3(0, 7.0, 0))
	# Söz akarken kuleye, sonra komutanın sözünü ettiği doldurulmuş hendeğe bakılır
	hud.say_chain([["SPK_TOLGA", "D22_T_01"], ["SPK_GIUST", "D22_G_01", func() -> void:
		_dolguda = true
		hud.set_objective(tr("UI_OBJ22_FILL"), TOWER + Vector3(0, 0.4, -7.0))],
		["SPK_TOLGA", "D22_T_02"], ["SPK_GIUST", "D22_G_02"], ["SPK_NIHAT", "D22_N_01"]])
	var bakti := false
	_dolguda = false
	while hud.chain_busy():
		await get_tree().process_frame
		if _dolguda and not bakti and _kule_gorunur(17.0) and player.camera.global_rotation.x < deg_to_rad(-9.0) \
				and Vector2(player.global_position.x - mzg.x, player.global_position.z - mzg.z).length() < 1.8:
			bakti = true
			hud.set_objective("")
	player.frozen = true
	hud.set_objective("")
	await hud.fade_to(1.0, 0.8)
	await hud.card([[tr("UI_CH22_NIGHT"), 26, Color("f2e6c9")]], 2.0)
	hud.clear_card()
	_make_night()
	_safak_bitti()
	player.global_position = Vector3(-1.7, WALK_Y + 0.05, YOL_Z)
	# Gece emri yanında verir: 6 m öteden, sırtı dönük (rotation PI/2) konuşuyordu (sahneleme raporu)
	# Yeni sette yolun iç yanında (eskide oluğun 0,8 m gerisi; yeni yolun ortası oluğun önünü kapatıyordu: bot oluğa varamadı)
	# Oluktan 2,3 m batıda, yolun iç yanında: yarım metre yanında kolları sarkık durup atış yerinin görüşünü kapatıyordu
	giust.position = _giust_yeri()
	giust.face_toward(player.global_position)
	_ficici_koy()
	await hud.fade_to(0.0, 1.0)
	# Fıçı işi hemen açılır: sözler sürerken fıçı alınır, oluğa taşınır (istem ekrandayken E yalnız işi yapar: tus_sahibi.gd);
	# fitil, tarif bitince yakılır (_anlatim)
	# (Tarif G_03 ile G_04'tür; Tolga'nın sözü ve Blakherna haberi iş sürerken akar. Eskiden hepsi bitene dek fitil yakılmıyor,
	# fıçıyla oluğun başında 10-20 sn boş bekleniyordu)
	var lines: Array = [["SPK_GIUST", "D22_G_03"], ["SPK_GIUST", "D22_G_04"], ["SPK_TOLGA", "D22_T_03", _tarif_bitti]]
	# Blakherna (30): sur yolu tutulduysa İmparator fitilleri kendi topçusuna kestirir; sura çıkıldıysa fitil aceleyle kesilir
	match Siege.outcome(30):
		"30.1":
			_win_a = 0.36
			_win_b = 0.74
			lines.append(["SPK_GIUST", "D22_G_BLAKH_OK"])
		"30.2":
			_win_a = 0.46
			_win_b = 0.64
			_acele = true
			lines.append(["SPK_GIUST", "D22_G_BLAKH_BAD"])
	player.face(giust.global_position + Vector3(0, 1.5, 0))      # konuşan komutan kadrajda başlasın
	Lore.scatter(self, "22")
	_anlatim = true
	_dus_koru = true
	phase = "barrels"
	player.frozen = false
	_update_objective()
	_kule_okculari()
	if _nobetci.is_empty():
		_nobetci_koy()
	_bos_kur()
	hud.say_chain(lines)
	if GameState.autotest:
		_auto()
	while hud.chain_busy():
		await get_tree().process_frame
	if GameState.has_item("cologne"):
		while phase == "barrels" and (_fuse >= 0.0 or _yuvarlaniyor or player.frozen):      # fitil yanarken sorulmaz
			await get_tree().process_frame
		if phase == "barrels":
			await _kolonya()
	_tarif_bitti()
	_sorular_bitti = true
	while phase == "barrels":
		await get_tree().process_frame
	await _finale()
	await _end_chapter()


## Şafakta kule boş değil: dibinde iki nöbetçi, yanında hendeği doldurmayı sürdüren ırgatlar, tepesinde derileri ıslatan iki kişi.
## Kimse ok atmaz (ok işi geceye aittir)
var _irgatlar: EarthChain
var _sucular: Array[Soldier] = []

func _safak_halk() -> void:
	if sur.eski_mi or GameState.shots_dir != "":
		return
	_nobetci_koy()
	_sucu_koy(true)
	_irgatlar = EarthChain.new()
	_irgatlar.derinlik = func() -> float: return TOWER.y - sur.hendek_dip_y()
	add_child(_irgatlar)
	var ds: Array[Vector3] = []
	for x: float in [4.6, 5.7, 6.8]:
		ds.append(Vector3(TOWER.x + x, TOWER.y, sur.hendek_z1() + 1.1))
	_irgatlar.setup(TOWER + Vector3(9.5, 0, 8.0), ds, ds.size(), 2253)


func _safak_bitti() -> void:
	if is_instance_valid(_irgatlar):
		_irgatlar.queue_free()
	for s in _sucular:
		if is_instance_valid(s):
			s.queue_free()
	_sucular.clear()


## Kulenin tepesinde kovayla deri ıslatan iki kişi: gözcü köprüsünün iki yanından ön yüze su döker. Gece ilk isabetten sonra
## yangını söndürmeye çalışırlar (yalnız görüntü: kuleyi kurtaramazlar, süre işlemez)
func _sucu_koy(hemen: bool) -> void:
	if sur.eski_mi:
		return
	for k in 2:
		var s := Soldier.new(Color("8a6a4a") if k == 0 else Color("5a6a48"), "stand", "turban")
		s.set_meta("no_talk", true)
		s.set_meta("no_rally", true)
		var yer := Vector3(-1.95 + k * 3.9, 13.6, -1.75)
		s.position = yer if hemen else Vector3(yer.x * 0.4, 11.6, 1.5)
		s.rotation.y = PI
		tower.add_child(s)
		s.give_tool("bucket")
		_sucular.append(s)
		_su_doker(s, yer, hemen, k)


func _su_doker(s: Soldier, yer: Vector3, hemen: bool, k: int) -> void:
	if not hemen:
		var tw := s.create_tween()
		tw.tween_property(s, "position:y", 13.6, 0.8)
		tw.tween_property(s, "position", yer, 1.2)
		await tw.finished
	await get_tree().create_timer(0.6 + k * 1.5, false).timeout
	while is_instance_valid(s) and s in _sucular:
		s.emote("swing")
		await get_tree().create_timer(0.35, false).timeout
		if not is_instance_valid(s):
			return
		var p := Vfx._drop_particles(tower, 46, 0.045)
		p.position = Vector3(yer.x, 14.6, -2.75)
		p.one_shot = true
		p.explosiveness = 0.82
		p.lifetime = 1.5
		p.direction = Vector3(0, 0.15, -1)
		p.spread = 16.0
		p.initial_velocity_min = 0.7
		p.initial_velocity_max = 1.7
		p.gravity = Vector3(0, -9.8, 0)
		p.emitting = true
		Audio.sfx_at("splash", s, -10.0, 1.15)
		get_tree().create_timer(3.0, false).timeout.connect(p.queue_free)
		if _yangin_sv > 0:      # su közde buhar olur
			Vfx.steam(tower, Vector3(yer.x, 4.0, -2.9), true, 1.6)
		await get_tree().create_timer(randf_range(3.4, 5.0), false).timeout


func _sucu_kac() -> void:
	for s in _sucular:
		if is_instance_valid(s):
			var tw := s.create_tween()
			tw.tween_property(s, "rotation:y", 0.0, 0.2)
			tw.tween_property(s, "position", Vector3(s.position.x * 0.4, 13.6, 1.5), 0.9)
			tw.tween_property(s, "position:y", 11.6, 0.6)
			tw.tween_callback(s.queue_free)
	_sucular.clear()


var _dolguda := false            # komutan dolgudan söz etti, hedef orası

## Kule oyuncunun baktığı yerde mi (derece: görüşün ortasından)
func _kule_gorunur(derece := 34.0) -> bool:
	var v := TOWER + Vector3(0, 6.0, 0) - player.camera.global_position
	var on := -player.camera.global_basis.z
	return Vector2(v.x, v.z).normalized().dot(Vector2(on.x, on.z).normalized()) > cos(deg_to_rad(derece))


func dis_ic_z() -> float:
	return YOL_Z if sur.eski_mi else sur.dis_yol_ic_z()


func _giust_yeri() -> Vector3:
	return Vector3(CHUTE.x - 2.3, WALK_Y, dis_ic_z())


## Tarif bitti: fitil artık yakılabilir; hedef ve istem o an yenilenir
var _yuvarlaniyor := false
var _sorular_bitti := false

func _tarif_bitti() -> void:
	if not _anlatim:
		return
	_anlatim = false
	_update_objective()
	_on_focus(player.focus_id)


## Fıçıların başında bekleyen adam: oyuncu oyalanırsa önce komutan, sonra o seslenir; iş yarıda kalırsa yerdeki fıçıyı o götürür
## (75 sn kimse ses çıkarmıyor, sonra üç fıçı yerinde dururken bir asker dördüncüyü getiriyordu). Süre sınırları aynı
var _ficici: Person
var _isi: Node

func _ficici_koy() -> void:
	if sur.eski_mi:
		return
	_ficici = Garrison.man(self, Vector3(BARRELS.x + 2.45, WALK_Y, dis_ic_z()), -PI * 0.5, 2237, "")
	_ficici.look_target = player


func _bos_kur() -> void:
	if GameState.autotest or sur.eski_mi:
		return
	_isi = IsDurumu.tak(self, {"ad": "fici", "say": func() -> int: return 3 - barrels_left, "gerek": 99,
		"iz": func() -> Array: return [barrels_left, carrying, hits], "bitti": func() -> bool: return phase != "barrels",
		"canli": func() -> bool: return phase == "barrels" and not _anlatim and not player.frozen and _fuse < 0.0,
		"yuklu": func() -> bool: return carrying,
		"kademeler": [[16.0, func() -> void: IsDurumu.seslen([giust], player)], [36.0, func() -> void:
			IsDurumu.seslen([_ficici], player)
			_ficici.emote("point")], [56.0, func() -> void: IsDurumu.seslen([giust], player)]]})


## Kolonya çantadaysa fıçıların kapağına dökülür: ıslak deri ateş almaz ama seksen derece limon kolonyası alır.
## Erken bırakılan fıçıyı aşağıdakiler tekmeleyemez; yanarak yuvarlanır, kulenin dibindeki çalıyı tutuşturur.
## Fıçı elindeyse şişe için iki el boşalır: fıçı ayağının dibine iner, sonra yine kucağa alınır. Şişe fıçının üstüne eğilir, akar.
func _kolonya() -> void:
	while _dus_is or player.global_position.y < WALK_Y - 3.0:
		await get_tree().process_frame
	player.frozen = true
	hud.set_prompt("")
	var c := await hud.choose(["UI_C22_COLOGNE", "UI_C22_NOCOLOGNE"], 0.0, 0 if GameState.autotest_variant == "cologne" else 1)
	if c == 0 and GameState.spend("cologne", "tower_22"):
		_soaked = true
		var yerde: Node3D = null
		var kapak := BARRELS + Vector3((3 - barrels_left) * 0.7, 0.82, -0.3)
		if carrying:
			if _carry.has_meta("carry"):
				(_carry.get_meta("carry") as Carry).release()
			_carry.visible = false
			player.free_hold = Vector3.INF
			yerde = Node3D.new()
			var on := -player.global_basis.z
			var p := player.global_position + Vector3(on.x, 0, on.z).normalized() * 0.95
			yerde.position = Vector3(p.x, WALK_Y, clampf(p.z, YOL_Z - 0.45, YOL_Z + 0.45))
			add_child(yerde)
			_powder_barrel(yerde)
			yerde.scale = Vector3.ONE * 0.8
			kapak = yerde.position + Vector3(0, 0.66, 0)
			await Stage.oyuncu_don(player, kapak, 0.4, 2.0)
		else:
			await Stage.walk_player(player, kapak, 1.05, kapak, 4.0)
		player.show_prop("cologne", 3.6)
		_sise_dok(kapak)
		await hud.say("SPK_TOLGA", "D22_T_COLOGNE")
		await hud.say("SPK_GIUST", "D22_G_COLOGNE")
		if yerde:
			yerde.queue_free()
			_carry.visible = true
			_kucakla()
	player.frozen = false


## Elindeki şişe fıçının kapağına eğilir, kolonya akar
func _sise_dok(kapak: Vector3) -> void:
	await get_tree().create_timer(0.9, false).timeout
	var sise := player._prop_item as Node3D
	if not is_instance_valid(sise):
		return
	var tw := sise.create_tween().set_parallel(true)
	tw.tween_property(sise, "position", Vector3(0.05, -0.12, -0.46), 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(sise, "rotation_degrees", Vector3(-14, 10, 118), 0.45).set_trans(Tween.TRANS_SINE)
	await tw.finished
	Audio.sfx("splash", -20.0, 1.8)
	var p := Vfx._drop_particles(self, 40, 0.010)
	p.lifetime = 0.55
	p.direction = Vector3.DOWN
	p.spread = 4.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 0.6
	p.gravity = Vector3(0, -9.8, 0)
	p.global_position = sise.global_position + (kapak - sise.global_position) * 0.12
	p.emitting = true
	await get_tree().create_timer(1.7, false).timeout
	p.emitting = false
	if is_instance_valid(sise):
		sise.create_tween().tween_property(sise, "rotation_degrees", Vector3(-10, 10, 5), 0.3)
	await get_tree().create_timer(0.8, false).timeout
	p.queue_free()


## Kulenin tepesinde iki okçu: gece işi boyunca surdakilere ve açıkta fıçı taşıyan Tolga'ya nişan alır (kule boş duruyordu,
## tehdit yalnız sözdeydi). Mazgal dişinin ardı, sepet ve yana adım ıskalatır; fitil başında donukken atılmaz. Kule tutuşunca
## arkadaki merdivene çekilirler.
var _kule_ok: Array = []          # [[kişi, nişancı], …]
var _okcular: Array = []          # surdaki üç okçu (kuledekilerin öteki hedefi)
var _dost_ok: Array = []
var _bos_t := 0.0
const BOS_SN := 75.0              # hiç fıçı alınmazsa işi komutanın adamları bitirir (22.3)

func _kule_okculari() -> void:
	if sur.eski_mi:
		return
	for k in 2:
		var s := Soldier.new(Color("b3262d") if k == 0 else Color("2e4a7a"), "stand", "turban")
		s.position = Vector3(-1.95 + k * 3.9, 13.6, -1.75)
		s.rotation.y = PI
		tower.add_child(s)
		s.set_meta("no_rally", true)
		var n: Node = Nisanci.tak(s, player, {"silah": "yay", "dost": _okcular, "pay": 0.55, "hasar": 7.0, "bekle": Vector2(3.2, 5.6),
			"menzil": 60.0, "yurur": false})
		_kule_ok.append([s, n])
	# Surun okçuları da kulenin tepesine karşılık verir
	var kule := _kule_ok.map(func(e: Array) -> Node3D: return e[0])
	for o in _okcular:
		if is_instance_valid(o):
			_dost_ok.append(Nisanci.tak(o, player, {"silah": "yay", "dost": kule, "pay": 0.0, "bekle": Vector2(2.6, 4.4), "menzil": 60.0, "yurur": false}))


## Kulenin dibinde iki nöbetçi: gelen fıçıyı gözler. Fitil uzun kalırsa fıçıyı bunlar hendeğe iter; isabette kaçarlar, sonraki
## fıçıya kadar yerlerine iki kişi daha gelir. Oyuncu fıçıyı neden "vaktinde" bırakması gerektiğini görür.
var _nobetci: Array[Soldier] = []
var _nobetci_is := false

func _nobetci_yeri(k: int) -> Vector3:
	var p := TOWER + Vector3(-1.7 + k * 3.4, 0, -3.1 - (k % 2) * 0.4)
	p.y = _yer(p.x, p.z)
	return p


func _nobetci_koy(arkadan := false) -> void:
	if sur.eski_mi:
		return
	for k in 2:
		var s := Soldier.new([Color("8a6a4a"), Color("6a4a3a")][k], "stand", "turban")
		s.set_meta("no_talk", true)
		s.set_meta("no_rally", true)
		add_child(s)
		var yer := _nobetci_yeri(k)
		var bas := yer
		if arkadan:
			bas = TOWER + Vector3(-4.6 + k * 9.2, 0, 4.0)
			bas.y = _yer(bas.x, bas.z)
		s.global_position = bas
		s.face_toward(CHUTE)
		_nobetci.append(s)
	if arkadan:
		_nobetci_yerine()


func _nobetci_yerine() -> void:
	for k in _nobetci.size():
		if is_instance_valid(_nobetci[k]):
			_nobetci_yuru(_nobetci[k], _nobetci_yeri(k))


func _nobetci_yuru(s: Soldier, yer: Vector3) -> void:
	await Stage.approach(s, yer, 0.0, 2.2, Vector3.ZERO, _yer)
	if is_instance_valid(s):
		s.face_toward(CHUTE)


func _nobetci_kac() -> void:
	var giden := _nobetci.duplicate()
	_nobetci.clear()
	for k in giden.size():
		if is_instance_valid(giden[k]):
			_nobetci_kos(giden[k], k)
	await get_tree().create_timer(5.0, false).timeout
	if phase == "barrels" and barrels_left > 0 and hits < 2 and _nobetci.is_empty():
		_nobetci_koy(true)


func _nobetci_kos(s: Soldier, k: int) -> void:
	var h := TOWER + Vector3(-6.0 + k * 12.0, 0, 9.0)
	h.y = _yer(h.x, h.z)
	await Stage.approach(s, h, 0.0, 4.2, Vector3.ZERO, _yer)
	if is_instance_valid(s):
		s.queue_free()


func _kule_okcu_kac() -> void:
	for n in _dost_ok:
		if is_instance_valid(n):
			(n as Node).call("dur")
	_dost_ok.clear()
	for e: Array in _kule_ok:
		if is_instance_valid(e[1]):
			(e[1] as Node).call("dur")
		var s: Node3D = e[0]
		if not is_instance_valid(s):
			continue
		var tw := create_tween()
		tw.tween_property(s, "rotation:y", 0.0, 0.25)
		tw.tween_property(s, "position", Vector3(s.position.x * 0.4, 13.6, 1.5), 1.1)
		tw.tween_property(s, "position:y", 11.6, 0.7)
		tw.tween_callback(s.queue_free)
	_kule_ok.clear()


## Gece işi boyunca (fotoğrafa kadar) sur yolundan peribolosa düşen oyuncu tahtaya geri alınır, elindeki fıçı kalır: aşağıdan
## dönüş yolu yok (merdiven kazanın ötesinde), korkuluk da kule ve kapı üstlerinde kesik.
var _dus_koru := false
var _dus_is := false
var _dus_t := 0.0


func _dus_kurtar(delta: float) -> void:
	if not _dus_koru or _dus_is:
		return
	if player.frozen or player.global_position.y > WALK_Y - 3.0:
		_dus_t = 0.0
		return
	_dus_t += delta
	if _dus_t < 1.5:
		return
	_dus_is = true
	await hud.fade_to(1.0, 0.3)
	_tahtaya()
	await hud.fade_to(0.0, 0.3)
	_dus_t = 0.0
	_dus_is = false


func _tahtaya() -> void:
	player.velocity = Vector3.ZERO
	player.global_position = Vector3(0.0, WALK_Y + 0.05, YOL_Z)
	player.face(TOWER + Vector3(0, 6.0, 0) if phase != "barrels" else ((CHUTE if carrying else BARRELS) + Vector3(0, 0.6, 0)))


func _make_night() -> void:
	walls.stop_dawn()           # açılıştaki şafak tween'i fıçı gecesini pembeye çeviriyordu
	var e := walls.env.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	sm.sky_top_color = Color("0b1330")
	sm.sky_horizon_color = Color("2a3560")
	sm.ground_horizon_color = Color("1c2238")
	e.ambient_light_color = Color("6a7ab8")
	e.ambient_light_energy = 0.45
	e.fog_light_color = Color("1a2240")
	e.fog_density = 0.006
	walls.moon.light_color = Color("9fb4ff")
	walls.moon.light_energy = 0.55
	walls.moon.rotation_degrees = Vector3(-34, 160, 0)
	if walls.field:
		walls.field.set_mode("night")


func _update_objective() -> void:
	if phase != "barrels":
		hud.set_objective("")
	elif carrying and _anlatim:
		# Fitil daha yakılamaz: hedef oluğu gösterirken istem çıkmıyor, basılan E tarifi kesiyordu (komutan oluğun dibinde)
		hud.set_objective(tr("UI_OBJ22_CARRY"), CHUTE + Vector3(0, 0.8, 0))
	elif carrying:
		hud.set_objective(tr("UI_OBJ22_CHUTE2") % [hits, barrels_left], CHUTE + Vector3(0, 0.8, 0))
	else:
		hud.set_objective(tr("UI_OBJ22_TAKE3" if hits > 0 else "UI_OBJ22_TAKE2") % [hits, barrels_left], BARRELS + Vector3(0.7, 1.0, 0))


func _process(delta: float) -> void:
	_t += delta
	_dus_kurtar(delta)
	if phase == "barrels" and not _anlatim and not player.frozen and _fuse < 0.0 and not GameState.autotest:
		_bos_t += delta
		if _bos_t > BOS_SN * (1.6 if carrying else 1.0):
			phase = "done"          # oyuncu işi bıraktı: komutanın adamı kendi fıçısını getirir
	for i in _fire.size():
		var f := _fire[i]
		f.scale.y = 1.0 + sin(_t * 9.0 + i) * 0.25
	if _fire_light and _fire_light.light_energy > 0.0:
		_fire_light.light_energy = maxf(1.0, _fire_light.light_energy + sin(_t * 17.0) * 0.4)
	if _fuse >= 0.0 and not _fitil_dur:
		_fuse += delta / _fuse_sure
		_gauge.queue_redraw()
		_fitil_yanar(delta)
		var ist := "UI_PROMPT22_WAIT" if _fuse < _win_a else ("UI_PROMPT22_NOW" if _fuse <= _win_b else "UI_PROMPT22_LATE")
		if ist != _fitil_ist:      # "BIRAK!" yalnız yeşilde yazar (yandığı an çıkıyor, ilk oynayan hemen basıp fıçıyı harcıyordu)
			_fitil_ist = ist
			hud.set_prompt(tr(ist))
		if _fuse >= 1.0:
			_release()


var _fitil_ist := ""


func _draw_gauge() -> void:
	if _fuse < 0.0:
		return
	var vs := _gauge.size
	var r := Rect2(Vector2(vs.x * 0.5 - 200, vs.y * 0.62), Vector2(400, 18))
	_gauge.draw_rect(r.grow(3), Color(0, 0, 0, 0.5))
	_gauge.draw_rect(r, Color("2a2622"))
	_gauge.draw_rect(Rect2(r.position + Vector2(r.size.x * _win_a, 0), Vector2(r.size.x * (_win_b - _win_a), r.size.y)), Color("5fcf6a"))
	_gauge.draw_rect(Rect2(r.position + Vector2(r.size.x * 0.9, 0), Vector2(r.size.x * 0.1, r.size.y)), Color("ff5a4a"))
	var x := r.position.x + r.size.x * clampf(_fuse, 0.0, 1.0)
	_gauge.draw_rect(Rect2(Vector2(x - 3, r.position.y - 6), Vector2(6, r.size.y + 12)), Color("ffd070"))
	_gauge.draw_string(ThemeDB.fallback_font, r.position + Vector2(0, -12), tr("UI_CH22_FUSE"), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f2e6c9"))


func _take() -> void:
	if carrying or barrels_left <= 0 or phase != "barrels":
		return
	carrying = true
	_bos_t = 0.0
	var b := get_node_or_null("Powder%d" % (3 - barrels_left))
	if b:
		b.visible = false
	_carry = Node3D.new()
	_carry.position = Vector3(0.38, -0.78, -0.85)     # sağ altta: yürürken önü görünsün
	player.camera.add_child(_carry)
	_powder_barrel(_carry)
	_carry.scale = Vector3.ONE * 0.8
	Props.strip_outlines(_carry)
	player.speed_mult = 0.7
	_kucakla()
	_update_objective()
	_on_focus(player.focus_id)         # "[E] Barut fıçısını al" elde fıçı varken ekranda kalıyordu (odak kimliği değişmiyor)


func _kucakla() -> void:
	player.free_hold = Vector3(0.2, -0.52, -0.72)        # sol el fıçıyı tutar (havada süzülüyordu)
	if _carry.has_node("GModel"):
		player.sol_tut(Vector3(0.12, -0.24, -0.8), Vector3.UP)      # yumruk fıçının sol yanında, çemberin kenarında
	Carry.attach(player, _carry, {"weight": 0.85})


## Oluğa koy ve fitili yak: gösterge dolmaya başlar; ikinci E bırakır.
func _light() -> void:
	if not carrying or _fuse >= 0.0 or _anlatim:
		return
	player.frozen = true
	player.face(TOWER + Vector3(0, 1.0, 0))
	# Fıçı oluğa konur (elde kalsaydı ekranın ortasını, kuleyi ve göstergeyi örtüyordu)
	if _carry:
		_carry.visible = false
	player.free_hold = Vector3.INF        # fıçı olukta: sol el boşta havayı kavrayıp kalmasın
	_chute_barrel = Node3D.new()
	add_child(_chute_barrel)
	_yatik_fici(_chute_barrel)
	_chute_barrel.global_position = _oluk_nokta(OLUK_Z0, FICI_R)
	_fitil_kur(_chute_barrel)
	if _soaked:      # kolonyalı kapak fitilin kıvılcımıyla alev alır
		Flame.add(_chute_barrel, Vector3(-0.2, 0.2, 0), 0.55, 0.7, 1.6)
	player.hand_gesture("reach")
	_fuse_sure = float(FUSE_ACELE[3 - barrels_left]) if _acele else FUSE_TIME
	_fuse = 0.0
	Audio.sfx("fuse_burn", -4.0, FUSE_TIME / _fuse_sure)
	_fitil_ist = ""
	hud.set_objective("")


func _release() -> void:
	if _fuse < 0.0:
		return
	_yuvarlaniyor = true
	var f := _fuse
	_fuse = -1.0
	_gauge.queue_redraw()
	hud.set_prompt("")
	carrying = false
	player.free_hold = Vector3.INF
	if _carry:
		_carry.queue_free()
		_carry = null
	if _chute_barrel:
		_chute_barrel.queue_free()
		_chute_barrel = null
	player.speed_mult = 1.0
	barrels_left -= 1
	var result := "hit"
	if f >= 0.999:
		result = "chute"
	elif f < _win_a:
		result = "soaked" if _soaked else "early"
	elif f > _win_b:
		result = "late"
	hud.set_objective("")          # yuvarlanma ve söz boyunca "Oluğa götür, fitili yak" kalıyordu
	var soz: Array = await _roll(result)
	Lore.scatter(self, "22")
	player.frozen = false
	_yuvarlaniyor = false
	if barrels_left <= 0 or hits >= 2:
		phase = "done"
	_update_objective()
	_soyle(soz)


## Sonucun sözü oyuncu serbestken söylenir (sıradaki fıçıya yürürken); süren söz varsa ardına girer
func _soyle(soz: Array) -> void:
	while hud.chain_busy():
		await get_tree().process_frame
	if not soz.is_empty() and _outcome == "":
		hud.say_chain(soz)


## Fıçı oluktan yamaca, yamaçtan kulenin dibine yuvarlanır; sonuç fitile bağlıdır. "men": Giustiniani'nin adamının fıçısı
## (22.3; isabet Tolga'ya yazılmaz)
## Dönen değer: sonucun sözü ([[kişi, satır], …]); yuvarlanma biter bitmez oyuncu serbest kalır, sözü yürürken duyar
const OLUK_Z0 := 0.28

func _roll(result: String) -> Array:
	var b := Node3D.new()
	add_child(b)
	var yari := FICI_R * (MEN_FICI if result == "men" else 1.0)
	var don := _yatik_fici(b)
	don.scale = Vector3.ONE * (MEN_FICI if result == "men" else 1.0)
	b.global_position = _oluk_nokta(OLUK_Z0, yari)
	# Yanan fitil fıçıyla gider: karanlıkta nereye yuvarlandığı görünür. Kolonyalı fıçı alev alev yuvarlanır
	Flame.add(b, Vector3(-0.45, 0.05, 0), 0.16, 0.26, 0.9)
	var fl := OmniLight3D.new()
	fl.light_color = Color("ffa050")
	fl.light_energy = 3.2 if result == "soaked" else 1.5
	fl.omni_range = 9.0 if result == "soaked" else 5.0
	b.add_child(fl)
	if result == "soaked":
		Flame.add(b, Vector3(0, -0.25, 0), 1.25, 1.5, 3.4)
		Flame.add(b, Vector3(0.25, -0.2, 0.1), 0.8, 1.0, 2.0)
	if result == "chute":
		await get_tree().create_timer(0.2, false).timeout
		Vfx.explosion(self, _oluk_nokta(0.8, 0.3), 0.6)
		Audio.sfx("explosion_small", 0.0)
		player.shake(1.0)
		b.queue_free()
		_giust_irkil()
		# Kaşlar bir kez gider; son fıçıdan sonra "Sıradaki!" denmez
		var ilk := not singed
		singed = true
		hud.tolga_soot = true
		if ilk:
			await _bos_soz()
			await hud.say("SPK_TOLGA", "D22_T_SINGED")
		elif barrels_left <= 0:
			await get_tree().create_timer(1.0, false).timeout      # patlama görülsün
		return [["SPK_GIUST", "D22_G_SINGED"]] if barrels_left > 0 else []
	var mid := Vector3(TOWER.x + randf_range(-0.6, 0.6), 0.5, 26.0)
	var end := TOWER + Vector3(randf_range(-0.8, 0.8), 0.4, -2.8)
	if not sur.eski_mi:
		# Yeni set: oluğun ucundan moloz yamacının üstünden terasa düşer (mid: terasın ortası; geç bırakılan yamacın üstünde patlar),
		# sonra parapetin dolgu önündeki açıklığından dolgunun üstüne, dolgudan kulenin dibine yuvarlanır.
		mid = Vector3(mid.x, 0.0, YUV_MID_Z_YENI)
		mid.y = _yer(mid.x, mid.z) + yari
		end.y = _yer(end.x, end.z) + yari
	var uc := _oluk_nokta(2.95, yari)
	var iz_b := _yuvarlanma_izi(mid, end, yari)
	Audio.sfx_at("rumble", b, -9.0, 1.5)
	# Göz oluğu ve kulenin dibini birlikte görür: fıçı oluktan hızlanarak iner, ucundan fırlar. (Oluk çeyrek saniyede geçiliyor,
	# bakış da oluğun kapattığı yamacın dibine iniyordu: fıçı bırakıldığı an gözden siliniyordu)
	_bak(Vector3(CHUTE.x, player.global_position.y + player.eye_height - 9.1, player.global_position.z + 14.0), 0.35)
	var tw := create_tween()
	tw.tween_method(_yuvarla.bind(b, don, [b.global_position, uc], yari), 0.0, 1.0, OLUK_SN).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(_firla.bind(b, don, uc, mid, yari), 0.0, 0.5 if result == "late" else 1.0, UCUS_SN * (0.5 if result == "late" else 1.0))
	# Oluğun ucu düşen fıçıyı bir an örter: fitilin ışığı yamaca vurur, göz onu ışıktan izler
	var isik := create_tween().set_parallel(true)
	isik.tween_property(fl, "omni_range", 14.0, 0.3).set_delay(OLUK_SN - 0.1)
	isik.tween_property(fl, "light_energy", maxf(fl.light_energy, 3.4), 0.3).set_delay(OLUK_SN - 0.1)
	if result == "late":
		await tw.finished
		Vfx.explosion(self, b.global_position, 0.7)      # yamacın üstünde, oluğun hemen ötesinde: görülür
		Audio.sfx("explosion_small", -2.0)
		b.queue_free()
		await get_tree().create_timer(0.7, false).timeout
		return [["SPK_GIUST", "D22_G_LATE"]]
	tw.tween_callback(func() -> void:
		_bak(end + Vector3(0, 1.2, 0), 0.7)
		Vfx.dust(self, mid - Vector3(0, yari, 0), 0.8)
		Audio.sfx_at("land_thud", b, 2.0, 0.7))
	tw.tween_method(_yuvarla.bind(b, don, iz_b, yari, 0.55), 0.0, 1.0, 1.2)
	if tw.is_running():
		await tw.finished
	if result == "early" or result == "soaked":
		# Fitil uzun: kulenin dibindeki iki Osmanlı askeri fıçıyı hendeğe iter, sonra patlar
		var pushers: Array[Soldier] = []
		for s in _nobetci:
			if is_instance_valid(s):
				pushers.append(s)      # kulenin dibinde baştan beri görünen nöbetçiler (iki kişi hiçlikten beliriyordu)
		var hazir := not pushers.is_empty()
		if hazir:
			_nobetci_is = true
			var kos := create_tween().set_parallel(true)
			for k in pushers.size():
				var yan := Vector3(end.x - 0.9 + k * 1.1, 0, end.z + 0.9)
				if result == "soaked":
					yan = Vector3(end.x - 1.5 + k * 2.8, 0, end.z + 0.7)
				yan.y = _yer(yan.x, yan.z)
				pushers[k].face_toward(end)
				kos.tween_property(pushers[k], "global_position", yan, 0.45)
			await kos.finished
		if result == "soaked":
			# Tekmelemeye gelirler, alevden geri sıçrarlar; fıçı kulenin dibinde patlar ("tekmeleyemediler")
			if hazir:
				var geri := create_tween().set_parallel(true)
				for k in pushers.size():
					pushers[k].emote("surprise")
					var kac := pushers[k].global_position + Vector3(-1.5 + k * 3.0, 0, 0.5)
					kac.y = _yer(kac.x, kac.z)
					geri.tween_property(pushers[k], "global_position", kac, 0.4).set_ease(Tween.EASE_OUT)
				await geri.finished
				_nobetci_is = false
		else:
			for k in (0 if hazir else 2):
				var s := Soldier.new(Color("8a6a4a") if k == 0 else Color("6a4a3a"), "stand", "turban")
				s.position = Vector3(end.x - 1.6 + k * 1.0, TOWER.y, end.z + 1.2)     # zeminde (end ağzı kulenin 0,4 m üstünde)
				add_child(s)
				pushers.append(s)
			var tw2 := create_tween()
			# Eski: hendeğe (dolgunun yanı, 1,5 m aşağı). Yeni: dolgunun yanından 6 m'lik hendeğin dibine
			var itis := end + Vector3(4.0, -1.5, -2.0)
			var ayak := Vector3(end.x + 3.2, TOWER.y, end.z - 1.6)
			if not sur.eski_mi:
				itis = Vector3(ITIS_X_YENI, 0.0, sur.hendek_z1() - 2.2)
				itis.y = _yer(itis.x, itis.z) + yari
				ayak = Vector3(end.x - 2.4, TOWER.y, end.z - 0.4)
			tw2.tween_property(b, "global_position", itis, 0.8)
			tw2.parallel().tween_property(don, "rotation:x", don.rotation.x - 11.0, 0.8)
			for s in pushers:
				tw2.parallel().tween_property(s, "global_position", ayak + Vector3(0, 0, 0.9 * pushers.find(s)), 0.8)
			await tw2.finished
			if hazir:
				_nobetci_is = false
				_nobetci_yerine()
			else:
				for s in pushers:
					s.queue_free()
			Vfx.explosion(self, b.global_position, 0.5)
			Audio.sfx("explosion_small", -8.0)
			b.queue_free()
			await get_tree().create_timer(0.5, false).timeout
			return [["SPK_GIUST", "D22_G_EARLY"]]
	Vfx.explosion(self, end + Vector3(0, 0.5, 0), 1.3)
	Audio.sfx("explosion_big", -2.0)
	player.shake(0.5)
	b.queue_free()
	_nobetci_kac()
	if result == "men":
		_burn(1)
		_kule_okcu_kac()
		for k in 2:
			fight.burn(TOWER + Vector3(randf_range(0.8, 2.1) * (1.0 if randf() < 0.5 else -1.0), 0, randf_range(2.6, 3.6)))
		return []
	hits += 1
	_burn(hits)
	giust.emote("cheer")
	_kule_okcu_kac()
	if hits == 1:
		# Kule daha yıkılmadı: tepeye kovalı iki kişi çıkar, yangına su döker (bir fıçının daha neden gerektiği görünsün)
		get_tree().create_timer(3.2, false).timeout.connect(func() -> void:
			if phase == "barrels" and hits == 1:
				_sucu_koy(false))
	else:
		_sucu_kac()
	# Kulenin içindekiler alevler içinde dışarı (ordugâha doğru) kaçar
	for k in 2 + hits:
		fight.burn(TOWER + Vector3(randf_range(0.8, 2.1) * (1.0 if randf() < 0.5 else -1.0), 0, randf_range(2.6, 3.6)))
	_bak(TOWER + Vector3(0, 4.0 if hits == 1 else 7.0, 0), 0.9)
	await get_tree().create_timer(1.1, false).timeout      # isabet görülsün
	return [["SPK_GIUST", "D22_G_SOAKED" if result == "soaked" and hits < 2 else "D22_G_HIT_%d" % mini(hits, 2)]]


## Süren zincirin sırası bitsin (donuk söz onun üstüne binmesin)
func _bos_soz() -> void:
	if hud.chain_busy():
		hud.zincir_birak()
	while hud.chain_busy():
		await get_tree().process_frame


const OLUK_SN := 0.8        # oluğun içinde (hızlanarak)
const UCUS_SN := 0.85       # oluğun ucundan terasa

## İz boyunca gerçekten yuvarlanır: aldığı yol kadar döner. sek: izin başında bir kez bu kadar (m) seker
func _yuvarla(t: float, b: Node3D, don: Node3D, iz: Array, yari: float, sek := 0.0) -> void:
	if not is_instance_valid(b):
		return
	var p := _iz_noktasi(iz, t)
	if sek > 0.0 and t < 0.2:
		p.y += sek * sin(PI * t / 0.2)
	don.rotation.x += b.global_position.distance_to(p) / yari
	b.global_position = p


## Oluğun ucundan fırlayan fıçı kendi ağırlığıyla kavis çizip düşer; yamaca girmez
func _firla(t: float, b: Node3D, don: Node3D, a: Vector3, h: Vector3, yari: float) -> void:
	if not is_instance_valid(b):
		return
	var s := t * UCUS_SN
	var v := (h - a) / UCUS_SN + Vector3(0, 4.9 * UCUS_SN, 0)
	var p := a + v * s - Vector3(0, 4.9 * s * s, 0)
	p.y = maxf(p.y, _yer(p.x, p.z) + yari)
	don.rotation.x += b.global_position.distance_to(p) / yari
	b.global_position = p


## Dibinde fıçı patlayan komutan irkilir, bir adım geri çekilir, sonra yerine döner
func _giust_irkil() -> void:
	giust.emote("surprise")
	var yer := giust.global_position
	var tw := giust.create_tween()
	tw.tween_property(giust, "global_position", yer + Vector3(-0.7, 0, 0), 0.35).set_ease(Tween.EASE_OUT)
	await get_tree().create_timer(3.0, false).timeout
	if is_instance_valid(giust) and _outcome == "":
		Stage.approach(giust, yer, 0.0, 1.0)


## Yeni sette fıçının "yamaçta" patladığı/izin ortasındaki z (terasın ortası, molozun dili üstü)
const YUV_MID_Z_YENI := 24.6
## Yeni sette erken bırakılan fıçının itildiği x (kule x −3; dolgu x −5…5, şevi 2 m: dolgunun dışında hendeğin dibi)
const ITIS_X_YENI := -8.6


## Yuvarlanma izi (yeni set): a → b, ortası zeminin yarıçap kadar üstünden (SurSet.zemin_y: moloz, teras, parapet açıklığı, dolgu, ova).
func _yuvarlanma_izi(a: Vector3, b: Vector3, yari := FICI_R) -> Array:
	var iz: Array = [a]
	var n := maxi(2, ceili(Vector2(b.x - a.x, b.z - a.z).length() / 0.8))
	for i in range(1, n):
		var p := a.lerp(b, float(i) / n)
		iz.append(Vector3(p.x, _yer(p.x, p.z) + yari, p.z))
	iz.append(b)
	return iz


## Görünen zeminin yüksekliği (çarpışma ışını; SurSet.zemin_y yalnız yaklaşık: dolgunun gerçek yüzü 0,5 m aşağıda).
## Işın kesitin 1,5 m üstünden başlar: üstteki görünmez korkuluk/sınır gövdeleri araya girmez.
func _yer(x: float, z: float) -> float:
	var y0 := sur.zemin_y(x, z)
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y0 + 1.5, z), Vector3(x, y0 - 3.0, z), 1)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return y0 if h.is_empty() else (h["position"] as Vector3).y


## İzde t (0…1) oranındaki nokta: uzunluğa göre
func _iz_noktasi(iz: Array, t: float) -> Vector3:
	var top := 0.0
	for i in iz.size() - 1:
		top += (iz[i] as Vector3).distance_to(iz[i + 1])
	var hedef := clampf(t, 0.0, 1.0) * top
	for i in iz.size() - 1:
		var s := (iz[i] as Vector3).distance_to(iz[i + 1])
		if hedef <= s or i == iz.size() - 2:
			return (iz[i] as Vector3).lerp(iz[i + 1], clampf(hedef / maxf(s, 0.001), 0.0, 1.0))
		hedef -= s
	return iz[iz.size() - 1]


## 22.3: Giustiniani "bu işi adamlarım bilir" derken adamlarından biri sur yolundan kendi fıçısını kucağında getirir (eskiden
## ne adam ne fıçı görünüyordu, söz bitince kule kendi kendine patlıyordu).
const MEN_FICI := 0.62
var _adam_dogu := false          # adam fıçıların yanından (doğudan) gelir

func _adam_getir() -> Person:
	if barrels_left > 0 and is_instance_valid(_ficici):
		return _yerden_al()
	var a := Garrison.man(self, Vector3(-10.0, WALK_Y, YOL_Z), PI * 0.5, 2236, "")
	_kucagina(a)
	# Oluğun batı yanı; oyuncu orada duruyorsa onun gerisi
	var x := minf(CHUTE.x - 1.15, player.global_position.x - 0.95)
	Stage.walk_on_ground(a, Vector3(x, WALK_Y, YOL_Z + 0.35), func(_x: float, _z: float) -> float: return WALK_Y, 1.9, CHUTE)
	# Söz başlayınca baş gelene döner (Giustiniani dibindeyse konuşma kamerası dönmüyor: adam görülmeden geliyordu)
	_bak_tw = create_tween()
	_bak_tw.tween_interval(0.8)
	_bak_tw.tween_callback(func() -> void: _bak(_gelis(), 0.6))
	return a


## Oyuncu işi yarıda bıraktı: fıçıların başındaki adam yerde duran fıçıyı alıp oluğa götürür (dördüncü bir fıçı gelmez)
func _yerden_al() -> Person:
	_adam_dogu = true
	var a := _ficici
	var f := get_node_or_null("Powder%d" % (3 - barrels_left)) as Node3D
	if f and not f.visible:      # oyuncunun kucağındaydı: yanına, yere bırakılır
		f.global_position = Vector3(clampf(player.global_position.x + 0.8, CHUTE.x + 1.4, BARRELS.x), WALK_Y, YOL_Z)
		f.visible = true
	a.set_meta("fici_yolda", true)
	_yerden_al_is(a, f)
	Stage.walk_player(player, Vector3(CHUTE.x - 1.2, WALK_Y, YOL_Z - 0.3), 0.0, CHUTE + Vector3(0.6, 0.6, 0), 4.0)
	return a


func _yerden_al_is(a: Person, f: Node3D) -> void:
	a.look_target = null
	if f:
		await Stage.approach(a, f.global_position, 0.75, 2.0)
		a.emote("bow")
		await get_tree().create_timer(0.0 if Stage.fast() else 0.45, false).timeout
		f.visible = false
	_kucagina(a)
	await Stage.approach(a, Vector3(CHUTE.x + 1.15, WALK_Y, YOL_Z + 0.2), 0.0, 1.8)
	Stage.face(a, CHUTE)
	a.remove_meta("fici_yolda")


func _kucagina(a: Person) -> void:
	a.carry("barrel")
	if is_instance_valid(a._carried):
		for c in a._carried.get_children():
			if c is Node3D:
				(c as Node3D).visible = false
		var f := Node3D.new()              # barut fıçısı: oyuncununkinin küçüğü
		f.position.y = -0.4 * MEN_FICI
		a._carried.add_child(f)
		_powder_barrel(f)
		f.scale = Vector3.ONE * MEN_FICI


var _bak_tw: Tween

## Adamın geldiği yön (sur yolunun batısı)
func _gelis() -> Vector3:
	return Vector3(minf(CHUTE.x, player.global_position.x) - 3.2, WALK_Y + 1.2, YOL_Z + 0.15)


## Donuk oyuncunun başını yumuşakça çevirir
func _bak(p: Vector3, sure: float) -> void:
	if _bak_tw:
		_bak_tw.kill()
	if Stage.fast():
		player.face(p)
		return
	var to := p - player.global_position
	var yon := atan2(-to.x, -to.z)
	var egim := atan2(to.y - player.eye_height, Vector2(to.x, to.z).length())
	_bak_tw = create_tween().set_parallel(true)
	_bak_tw.tween_property(player, "rotation:y", player.rotation.y + wrapf(yon - player.rotation.y, -PI, PI), sure).set_trans(Tween.TRANS_SINE)
	_bak_tw.tween_property(player.camera, "rotation:x", egim, sure).set_trans(Tween.TRANS_SINE)


## Adam fıçıyı oluğa koyar, bırakır; kule bu kez onun fıçısıyla tutuşur.
func _adam_birak(a: Person) -> void:
	while a.has_meta("fici_yolda"):
		await get_tree().process_frame
	if a.get_meta("stage_walk", false):
		_bak(_gelis(), 0.4)
		await Stage.settle(a)
	_bak(TOWER + Vector3(0, 1.0, 0), 0.5)        # belirleyen atış görülsün
	var f := a.drop_carry()
	if f:
		var tw := create_tween()
		tw.tween_property(f, "global_position", _oluk_nokta(OLUK_Z0, FICI_R * MEN_FICI), 0.45).set_trans(Tween.TRANS_SINE)
		await tw.finished
		f.queue_free()
	Audio.sfx("fuse_burn", -8.0)
	Stage.face(a, TOWER)
	await _roll("men")


func _finale() -> void:
	player.frozen = true
	hud.set_objective("")
	hud.set_prompt("")
	hud.konusurken_is = false
	while hud.chain_busy():
		await get_tree().process_frame
	if carrying:          # oyalanan oyuncunun elindeki fıçı yanında, yerde kalır
		carrying = false
		player.free_hold = Vector3.INF
		if _carry:
			_carry.queue_free()
			_carry = null
		player.speed_mult = 1.0
	if hits == 0:
		player.face(TOWER + Vector3(0, 1.0, 0))
		var adam := _adam_getir()
		await hud.say("SPK_GIUST", "D22_G_MEN")
		await _adam_birak(adam)
	_burn(2)
	preload("res://scripts/ui/tutanak.gd").yaz("kule", 1.4)
	await get_tree().create_timer(0.6, false).timeout
	if GameState.autotest:
		await hud.say("SPK_TOLGA", "D22_T_BURN")
	else:
		hud.say_chain([["SPK_TOLGA", "D22_T_BURN"]])      # kule yanarken, kareyi ararken söyler
	# Tespit karesi: yanan kule
	Lore.scatter(self, "22")
	player.frozen = false
	hud.set_objective(tr("UI_OBJ22_PHOTO"), TOWER + Vector3(0, 7.0, 0))
	var target := Node3D.new()
	tower.add_child(target)
	target.position = Vector3(0, 6.0, 0)
	cam = TespitCam.new(player, hud, target, "siege22")
	hud.add_child(cam)
	cam.max_dist = 60.0
	cam.cone_deg = 12.0
	cam.taken.connect(func(path: String): _photo = path)
	cam.start()
	var t := 0.0
	while not cam.done and (cam._busy or t < (3.0 if GameState.autotest else INF)):      # basılmış deklanşör yarıda kesilmez
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	var cekildi := cam.done
	cam.stop()
	while hud.chain_busy():
		await get_tree().process_frame
	_dus_koru = false
	while _dus_is:
		await get_tree().process_frame
	player.frozen = true
	hud.set_objective("")
	if player.global_position.y < WALK_Y - 3.0:
		_tahtaya()
	await Stage.walk_player(player, giust.global_position, 2.0, giust.global_position + Vector3(0, 1.5, 0), 4.0)   # son söz yanında
	await hud.say("SPK_GIUST", "D22_G_END")
	if cekildi:      # iki söz de "dosyada ateşin fotoğrafı var" der: kare yoksa Nihat susar, dosya "fotoğraf yok" yazar
		await hud.say("SPK_NIHAT", "D22_N_END" if singed else "D22_N_END_PLAIN")      # kaş şakası yalnız alev yaladıysa
	_outcome = "22.3" if hits == 0 else ("22.2" if singed else "22.1")
	GameState.flags["tolga_singed"] = singed
	# 1B: isabet sayısını yazmaz ("iki fıçı" tek isabette yanlıştı)
	Siege.record(22, _photo, "SIEGE_NOTE_22_1B" if _outcome == "22.1" else "SIEGE_NOTE_22_%s" % _outcome.split(".")[1])


func _on_focus(id: String) -> void:
	# Fıçıyla oluğun başında basılan E "koy" demektir: fitil sırası gelmese de tarifi kesmesin (söz tık ve Enter ile geçilir)
	hud.konusurken_is = id == "chute" and carrying and _anlatim
	match id:
		"powder":
			hud.set_prompt(tr("UI_PROMPT22_TAKE") if not carrying and barrels_left > 0 and phase == "barrels" else "")
		"chute":
			if _fuse < 0.0:
				hud.set_prompt(tr("UI_PROMPT22_LIGHT") if carrying and not _anlatim else "")
		_:
			if _fuse < 0.0:
				hud.set_prompt("")


func _on_interact(id: String) -> void:
	if phase != "barrels":
		return
	match id:
		"powder":
			_take()
		"chute":
			_light()


func _unhandled_input(event: InputEvent) -> void:
	# Fitil yanarken oyuncu donuk: bırakma tuşu buradan gelir
	# Fitil yeni yakılmışken gelen ikinci basış sayılmaz: çift tık fıçıyı fitil 0'da bırakıp üç fıçıdan birini harcıyordu
	if _fuse >= 0.06 and event.is_action_pressed("interact"):
		_release()
		get_viewport().set_input_as_handled()


func _auto() -> void:
	var plan: Array = {"": [0.55, 0.55], "brow": [1.0, 0.55, 0.55], "miss": [0.2, 0.8, 0.2], "cologne": [0.2, 0.2],
		"early": [0.2, 0.2, 0.2], "blakh_ok": [0.39, 0.39], "blakh_bad": [0.44, 0.44, 0.44]}.get(GameState.autotest_variant, [0.55, 0.55])
	for f: float in plan:
		await get_tree().create_timer(0.3, false).timeout
		if phase != "barrels":
			break
		_take()
		while _anlatim or not _sorular_bitti:
			await get_tree().process_frame
		_light()
		while _fuse >= 0.0 and _fuse < f:
			await get_tree().process_frame
		if _fuse >= 0.0 and f < 1.0:
			# Planlanan anda bırakır: üç kat hızlı testte bir kare fitili ~0,02–0,06 ilerletiyordu; 0,44 planı dar bandın
			# (0,46) içine taşıp yanlış sonuç veriyordu
			_fuse = minf(_fuse, f)
			_release()
		while player.frozen and phase == "barrels":
			await get_tree().process_frame
	# Plan bitti ama fıçı aşaması sürüyor: bot başka bir şey yapmaz; test zaman aşımına kadar beklemesin, hemen düşsün
	await get_tree().create_timer(8.0, false).timeout
	if phase == "barrels" and _outcome == "":
		printerr("AUTOTEST: bot planı bitti, fıçı aşaması sonuçlanmadı (pencere %.2f-%.2f)" % [_win_a, _win_b])
		print("AUTOTEST FAIL chapter=22 variant=%s outcome=- hits=%d" % [GameState.autotest_variant, hits])
		get_tree().quit(1)


# ================================================================ bölüm sonu

func _end_chapter() -> void:
	player.frozen = true
	GameState.set_outcome(22, _outcome)
	await Siege.show_page(hud, 22)
	await hud.fade_to(1.0, 0.8)
	var result := await hud.show_flowchart(_make_chart(), true)
	Engine.time_scale = 1.0
	if GameState.autotest:
		_autotest_report()
		return
	match result:
		"next":
			var nxt := Siege.next_path(22)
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
	c.title_text = tr("UI_FLOW22_TITLE")
	c.nodes = [
		{"id": "tower", "key": "FLOW22_TOWER", "pos": Vector2(0.5, 0.14)},
		{"id": "barrels", "key": "FLOW22_BARRELS", "pos": Vector2(0.5, 0.32)},
		{"id": "22.1", "key": "FLOW_22_1", "pos": Vector2(0.2, 0.56), "outcome": true},
		{"id": "22.2", "key": "FLOW_22_2", "pos": Vector2(0.5, 0.56), "outcome": true},
		{"id": "22.3", "key": "FLOW_22_3", "pos": Vector2(0.8, 0.56), "outcome": true},
	]
	c.edges = [["tower", "barrels"], ["barrels", "22.1"], ["barrels", "22.2"], ["barrels", "22.3"]]
	c.taken["tower"] = true
	c.taken["barrels"] = true
	c.taken[_outcome] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH22_STATS") % [hits, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	return c


func _capture_mouse() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		preload("res://scripts/autoload/fare.gd").kilitle()


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "22.1", "brow": "22.2", "miss": "22.3", "cologne": "22.1", "early": "22.3", "blakh_ok": "22.1",
		"blakh_bad": "22.3"}.get(v, "22.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("22", {})
	var ok: bool = _outcome == expected and not page.is_empty() and cam != null and cam.done
	# cologne/early: aynı erken bırakışlar; kolonyalı fıçı kuleyi tutuşturur, kolonyasız hendeğe itilir
	ok = ok and _soaked == (v == "cologne")
	# Blakherna'nın izi: aynı bırakış geniş bantta isabet, dar bantta erken
	ok = ok and is_equal_approx(_win_a, {"blakh_ok": 0.36, "blakh_bad": 0.46}.get(v, WIN_A))
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (sayfa=%s)" % [expected, _outcome, not page.is_empty()])
	print("AUTOTEST %s chapter=22 variant=%s outcome=%s hits=%d singed=%s window=%.2f-%.2f" % ["PASS" if ok else "FAIL", v, _outcome, hits,
		singed, _win_a, _win_b])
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
	walls.make_dawn(0.01)
	player.global_position = Vector3(SAFAK_X, WALK_Y + 0.05, YOL_Z)
	await get_tree().create_timer(0.8, false).timeout
	player.face(TOWER + Vector3(0, 8.0, 0))
	hud.bark("SPK_TOLGA", "D22_T_01", 30.0)
	await _shot("c22_01_dawn.png")
	_make_night()
	player.global_position = CHUTE + Vector3(0.3, 0.05, -0.9)
	phase = "barrels"
	carrying = true
	_fuse = 0.5
	player.face(TOWER + Vector3(0, 1.0, 0))
	_gauge.queue_redraw()
	await _shot("c22_02_fuse.png")
	_fuse = -1.0
	_burn(1)
	_burn(2)
	player.face(TOWER + Vector3(0, 6.0, 0))
	await _shot("c22_03_burn.png")
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(6.0, WALK_Y + 1.8, YOL_Z - 0.4)
	cv.look_at(TOWER + Vector3(0, 6.0, 0), Vector3.UP)
	cv.fov = 55.0
	cv.make_current()
	await _shot("c22_cover.png")
	get_tree().quit()


# ================================================================ yürüyüş ve kare kanıtı (=yuru, =kare; TAŞIMA-5)

## Gerçek Player botu bölümün ana döngüsünü yürür (gece, fıçı işi): doğuş → fıçılar (GERÇEK etkileşim tuşuyla al) → oluk
## (tuşla yak) → fitil 0,55'te tuşla bırak → fıçının sonucu → ikinci fıçı. =kare: bacaklar ışınlanır, altı an kaydedilir
## (--dialogshots=<klasör>). Satır: TASIMA22YURU bacak=… sure=… yol=… takilma=… dusme=… ; son satır TASIMA22YURU OZET … ;
## =kare: TASIMA22KARE <dosya> cizim=… ilkel=…
var _yz := {"bacak": 0, "takilma": 0, "dusme": 0, "sure": 0.0, "yol": 0.0, "tus_yok": 0}
var _kare_n := 0
## =kare: çekim sürerken fitil durur (yazılımsal GL'de 20 kare saniyeler sürüyor; fitil dolup fıçı olukta patlıyordu)
var _fitil_dur := false


func _yuru() -> void:
	Engine.time_scale = 1.0
	var kare := GameState.autotest_variant == "kare"
	var set_ad := "eski" if sur.eski_mi else "yeni"
	hud.set_fade(0.0)
	player.show_remote(true)
	for i in 10:
		await get_tree().physics_frame
	print("TASIMA22YURU set=%s yol_y=%.2f yol_z=%.2f oluk=%s fici=%s kule=%s" % [set_ad, WALK_Y, YOL_Z, CHUTE, BARRELS, TOWER])
	if kare:
		walls.make_dawn(0.01)
		player.global_position = Vector3(SAFAK_X, WALK_Y + 0.05, YOL_Z)
		player.face(TOWER + Vector3(0, 8.0, 0))
		await _kare("safak_kule")
		player.face(giust.global_position + Vector3(0, 1.5, 0))
		await _kare("safak_giust")
	_make_night()
	player.global_position = Vector3(0.0, WALK_Y + 0.05, YOL_Z)
	giust.position = _giust_yeri()
	giust.face_toward(player.global_position)
	player.face(BARRELS + Vector3(0, 0.6, 0))
	phase = "barrels"
	player.frozen = false
	_update_objective()
	if kare:
		await _kare("gece_ficilar")
	var plan := [0.55, 0.55]
	for f: float in plan:
		if phase != "barrels":
			break
		var al := BARRELS + Vector3(0.7 * (3 - barrels_left), 0, -0.3)
		var yan := player.global_position - al
		yan.y = 0.0
		await _yb("fici_al", al + yan.normalized() * 1.0, al + Vector3(0, 0.5, 0))
		var once := carrying
		await _tus()
		if not carrying or once:
			_yz["tus_yok"] += 1
			_take()
		await _yb("oluk", CHUTE + Vector3(0, 0, -1.1), CHUTE + Vector3(0, 0.5, 0))
		await _tus()
		if _fuse < 0.0:
			_yz["tus_yok"] += 1
			_light()
		if kare and _kare_n < 5:
			_fuse = 0.5
			_fitil_dur = true
			_gauge.queue_redraw()
			await _kare("oluk_fitil")
			_fitil_dur = false
			_fuse = 0.0
		while _fuse >= 0.0 and _fuse < f:
			await get_tree().process_frame
		if _fuse >= 0.0:
			_fuse = minf(_fuse, f)
			await _tus()
		if kare and _kare_n < 6:
			await get_tree().create_timer(1.2, false).timeout
			await _kare("yuvarlanma")
		while player.frozen and phase == "barrels":
			await get_tree().process_frame
		await get_tree().process_frame
	if kare:
		_burn(2)
		player.face(TOWER + Vector3(0, 6.0, 0))
		await _kare("kule_yaniyor")
		print("TASIMA22KARE BITTI")
		get_tree().quit(0)
		return
	print("TASIMA22YURU OZET set=%s bacak=%d takilma=%d dusme=%d tus_yok=%d sure=%.1f yol=%.1f isabet=%d fici_kalan=%d" % [set_ad,
		_yz["bacak"], _yz["takilma"], _yz["dusme"], _yz["tus_yok"], _yz["sure"], _yz["yol"], hits, barrels_left])
	get_tree().quit(0)


## Gerçek etkileşim tuşu (bas, 3 kare, bırak)
func _tus() -> void:
	var ev := InputEventAction.new()
	ev.action = "interact"
	ev.pressed = true
	Input.parse_input_event(ev)
	for k in 3:
		await get_tree().physics_frame
	var ev2 := InputEventAction.new()
	ev2.action = "interact"
	ev2.pressed = false
	Input.parse_input_event(ev2)
	for k in 6:
		await get_tree().physics_frame


## Tek bacak: hedefe yürü (gerçek ileri tuşu), varınca bak. =kare: ışınlanır.
func _yb(ad: String, to: Vector3, bak: Vector3) -> void:
	var t := 0.0
	var yol := 0.0
	var son := player.global_position
	var takil := 0
	var dus := 0
	var best := 1e9
	var iz := 0.0
	if GameState.autotest_variant == "kare":
		player.global_position = Vector3(to.x, player.global_position.y, to.z)
	else:
		while t < 30.0:
			player.face(Vector3(to.x, player.global_position.y + 1.4, to.z))
			Input.action_press("move_forward")
			await get_tree().physics_frame
			t += get_physics_process_delta_time()
			var p := player.global_position
			yol += Vector2(p.x - son.x, p.z - son.z).length()
			son = p
			if player.velocity.y < -7.0:
				dus += 1
			var dd := Vector2(p.x - to.x, p.z - to.z).length()
			if dd < best - 0.2:
				best = dd
				iz = t
			if dd < 0.35:
				break
			if t - iz > 6.0:
				takil += 1
				break
		Input.action_release("move_forward")
	for k in 4:
		await get_tree().physics_frame
	player.face(bak)
	for k in 4:
		await get_tree().physics_frame
	_yz["bacak"] += 1
	_yz["takilma"] += takil
	_yz["dusme"] += dus
	_yz["sure"] += t
	_yz["yol"] += yol
	print("TASIMA22YURU bacak=%s sure=%.1f yol=%.1f takilma=%d dusme=%d son=%s odak=%s" % [ad, t, yol, takil, dus,
		player.global_position.snapped(Vector3.ONE * 0.1), player.focus_id])


func _kare(ad: String) -> void:
	var dir := GameState.dialog_shots_dir if GameState.dialog_shots_dir != "" else GameState.shots_dir
	if dir == "":
		return
	DirAccess.make_dir_recursive_absolute(dir)
	for k in 20:
		await get_tree().process_frame
	# bütçe: bu bakışta 4 karenin ortalama çizim çağrısı ve ilkel sayısı (eski ↔ yeni aynı kameradan)
	var dc := 0.0
	var pr := 0.0
	for k in 4:
		await RenderingServer.frame_post_draw
		dc += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		pr += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	_kare_n += 1
	var f := dir.path_join("an_%02d_%s.jpg" % [_kare_n, ad])
	get_viewport().get_texture().get_image().save_jpg(f, 0.85)
	print("TASIMA22KARE %s oyuncu=%s cizim=%.0f ilkel=%.0f sur=%s" % [f.get_file(), player.global_position.snapped(Vector3.ONE * 0.1),
		dc / 4.0, pr / 4.0, "eski" if sur.eski_mi else "yeni"])
