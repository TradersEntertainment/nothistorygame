extends "res://scripts/chapter26.gd"
## Bölüm 26 (Osmanlı tarafı) — Şafak (Tolga · 29 Mayıs 1453, hendeğin önü).
##
## Son hücumun dışarıdan görünüşü. Tolga sakadır (sucu): hendek kıyısında bekleyen askerlere su taşır.
##   1. dalga (azaplar): fıçıdan kıyıdaki üç bölüğe su · 2. dalga (Anadolu askeri): merdiven yığınından kıyıya üç merdiven;
##   surdan ok yağarken "Siper!" · 3. dalga (yeniçeriler, şafak): Hasan'a su verilir; Hasan sancakla gediğe koşar.
##   Tespit: burçtaki sancak. Öğleden sonra Ayasofya ve kapanış Bölüm 26 ile ortaktır (sonuçlar 26.1 / 26.2).
## Dallanma v3: 18 Nisan'ın (37o) izi merdivende: Turgut ve adamları (37O.1: taş bir eksik, 37O.2: yalnız anar).
##   --autotest[=nophoto|lose|turgut|turgut_bad]   (varsayılan: 26.1; turgut: 37O.1, turgut_bad: 37O.2)

## TAŞIMA-8: 26o yeni Mesoteikhion surunda (26 ile aynı set, aynı gedik, aynı kuleler; karar 4-A). Geri dönüş: `--eskisur`
## ya da `--eskisur=26o`, ya da ESKI_SUR_O = true. Ovadaki bütün yerler eski ova koordinatındadır ve yeni sette
## SurSet.ova_ofs ile kayar (ovanın başı eski z 36 ↔ yeni hendeğin uzak yakası; düzlem eski y 0 ↔ yeni ova): iç mesafeler aynı.
const ESKI_SUR_O := false
const OndenKisi := preload("res://scripts/veri/onden_kisi.gd")
const IsDurumu := preload("res://scripts/level/is_durumu.gd")
## Ovadaki yerler (eski değerler; yeni sette _yeni_yerler_o bunları ova_ofs ile kaydırır). Eskiden sabitti.
var EDGE_Z := 37.4
var O_WATER := Vector3(9.0, 0.0, 50.0)
var O_LADDERS := Vector3(-11.0, 0.0, 51.0)
var SQUADS := [Vector3(-8.0, 0.0, 39.0), Vector3(0.0, 0.0, 39.0), Vector3(8.0, 0.0, 39.0)]
var O_COVERS := [Vector3(-5.0, 0.0, 44.0), Vector3(4.0, 0.0, 44.0), Vector3(9.0, 0.0, 50.0), Vector3(-11.0, 0.0, 51.0)]
## Ova kaydırması (eski: 0) ve ova yüksekliği
var OO := Vector3.ZERO
const VOLLEY_EVERY := 20.0
const VOLLEY_WARN := 4.0     # uyarı (3,97 sn) oklar düşmeden biter

var hasan: Person
var squads: Array = []
var kadri: Person              # dost Kadri (Siege.kadri_ally): birinci bölüğü yamağı sular
var o_ladders := 0
var _yigin: Array[Node3D] = []      # yığındaki merdivenler
var arrows := 0
var _volley := VOLLEY_EVERY
var _vwarn := -1.0
var hasan_water := false
var banner_photo := ""
var banner_done := false
## Sancak direği (m, derece). Direk önce kulenin dişine yaslı durur, dibi yerindedir; Hasan kaldırır, Tolga karşısına geçip iki
## eliyle sarar, direk birlikte doğrulur. "r" hem ağın hem parmakların yarıçapıdır. alt/ust: ellerin dipten uzaklığı; uzak: duranın
## direğe uzaklığı; bak: bakışın ellerden yüksekliği
const SANCAK := {"r": 0.028, "boy": 4.0, "yasli": 48.8, "kalkik": 38.0, "son": 4.0, "kaldir_sn": 1.8,
	"alt": 1.4, "ust": 1.64, "uzak": 0.56, "bak": 0.12, "hiz": 2.4,
	"h_yasli": Vector2(1.5, 1.74), "h_kalkik": Vector2(1.0, 1.23), "h_uzak": 0.5, "h_yan": 0.22}
var _direkte := false                  # Tolga'nın iki eli direkte
var _hasan_el := [Vector3.ZERO, Vector3.ZERO]      # Hasan'ın ellerinin direkteki yeri (Stage.grip_hold her karede okur)
var _hasan_adim := 0.0                 # direkle yana yürürken adımın evresi (rad)
const YAN_ADIM := 0.24                 # bir yan adımın boyu (m)
var _sancak_k := 0.0                   # kaldırmanın ilerlemesi (0…1)
## Hücum merdiveni (dış sur, sancak kulesinin batısı) ve tırmanırken yukarıdan atılan taşlar
var CLIMB_X := 9.0
const CLIMB_TILT := 8.0
var climb_ladder: Ladder
var stone_hits := 0
var stones := 0
## Tüfekle vurulan savunucular kadar taş eksilir (en az bir taş yine atılır)
var stone_budget := 4
var _stone_falling := false
var climbed := false
var _ihlal: Trespass
var oil: OilHazard
var _ditch_bar: Node3D        # ova ile hendek arasındaki görünmez sınır: tırmanışta kalkar (hendekten merdivene yürünür)
## Dallanma v3: 18 Nisan'ın (37o) izi. Azap bölükbaşı Turgut merdivenin dibinde: barikat söküldüyse (37O.1) adamları
## kalkanları merdivenin başına tutar (taş bir eksik); çizik almadıysa (37O.2) bölükten kalan azdır, yalnız anar.
var turgut: Person
var _turgut_help := false
## TAŞIMA-8D sondası (=dis_in, =dis_dur, =esik_dur): merdivenden çıkınca oyuncu bir dişin (ya da mazgal eşiğinin)
## üstüne konur; gerçek oyuncu gibi yürüyerek iner (dis_in) ya da orada dikilir (dur). Tırmanış döngüsü bitmeli.
var _t8d_sonda := ""
var _t8d_kondu := false
var _t8d_ustten := 0


func _ready() -> void:
	GameState.snapshot(26)
	if GameState.autotest and GameState.autotest_variant.begins_with("turgut"):
		GameState.chapter_outcomes[37] = "37O.2" if GameState.autotest_variant == "turgut_bad" else "37O.1"
	if GameState.autotest and GameState.autotest_variant in ["dis_in", "dis_dur", "esik_dur"]:
		_t8d_sonda = GameState.autotest_variant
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
	sur = SurSet.sec("26o", ESKI_SUR_O)
	if sur.eski_mi:
		LandWalls.ditch_filled = true      # 29 Mayıs: hendek demet ve toprakla dolmuş, yamaçları yürünür
		walls = LandWalls.new()
	else:
		# 29 Mayıs: gediğin önündeki hendek dolgusu tam (SurSetSahne.dolgu 1, 26 ile aynı); iç kapı Romanos'ta (giriş 26'dan)
		var ss := SurSetSahne.new()
		ss.sur = sur
		ss.dolgu = 1.0
		ss.romanos_kanat = true
		ss.govde_gorunur = true         # sur yolunun korkuluğu düellocu için görünür duvar (kenardan düşüş)
		walls = ss
		_yeni_yerler_o()
	walls.assault_mode = true
	add_child(walls)
	SavasAlani.hendek.call_deferred(walls)
	SavasAlani.rampa.call_deferred(walls)
	walls.set_repair(LandWalls.STAGES - 3)
	_build_walls_scene()
	# Merdiven yerine gedikten içeri dalan: savunanlar üstüne yürür, dövüşür; yenilirse geri atılır (Trespass.savas). Sura çıkınca hikâyenin dövüşü
	_ihlal = Trespass.attach(self, player, hud, func(p: Vector3) -> bool: return p.y > -1.5 and p.z < (LandWalls.OUTER_Z0 if sur.eski_mi else sur.dis_sur_z0()) - 0.3) \
		.savas(func() -> bool: return not climbed)
	SavasAlani.siper_onu.call_deferred(self, OO)      # Hasan'ın ateşinden kovayla gelinen yolun iki yanı
	if not sur.eski_mi:      # surun dibindeki yangınların ışığı: sur düz lacivert bir şeritti
		var sz := sur.dis_sur_z1() + 0.12
		var sy := sur.teras_y()
		SavasAlani.sur_isi(self, [[Vector3(-31, sy + 1.0, sz), 9.0, 0.5], [Vector3(-15, sy + 0.4, sz), 7.5, 0.62], [Vector3(-3.5, sy + 1.4, sz), 6.5, 0.45],
			[Vector3(10.5, sy + 0.6, sz), 8.0, 0.6], [Vector3(25, sy + 1.2, sz), 7.0, 0.5], [Vector3(39, sy + 0.5, sz), 9.0, 0.55]], sy, sur.dis_yol_y() + 1.6)
	EsyaModel.on_yukle(["esya/el/esya_bos_kova", "esya/el/esya_kova"])      # iş parçacığında: ele alındığı karede açılıyordu (20 ms)
	# Hücum ovası temiz çayır gibiydi: çamur yollar, çukurlar, kırık kalaslar (bölüklerin, siperlerin ve yolun üstü boş)
	SavasAlani.hucum.call_deferred(self, _ova(Vector3.ZERO).y, Rect2(-30.0, 38.2 + OO.z, 60.0, 34.0), 26, func(p: Vector3) -> bool:
		for q: Vector3 in SQUADS + O_COVERS + [O_WATER, O_LADDERS]:
			if Vector2(q.x - p.x, q.z - p.z).length() < 3.4:
				return true
		return false)
	if GameState.autotest and GameState.autotest_variant in ["yuru", "kare"]:
		_t8o_yuru()
		return
	if GameState.autotest:
		Engine.time_scale = 3.0
	if GameState.shots_dir != "":
		_run_shots()
	else:
		_run()


## TAŞIMA-8: yeni setin yerleri. Ova: eski + ova_ofs. Tırmanış merdiveni: gediğin +x yanında (eski x 9), dayama kuralıyla
## terastan (dolgunun üstünden geçilip teras boyunca yürünür); tepe dış sur yolunun dayama payı üstü. Sancak: 26 ile aynı
## kule (gediğe en yakın kurulu dış kule, x ≈ 35,4).
func _yeni_yerler_o() -> void:
	_yeni_yerler()
	OO = sur.ova_ofs()
	EDGE_Z = 37.4 + OO.z
	O_WATER = O_WATER + OO
	O_LADDERS = O_LADDERS + OO
	for i in SQUADS.size():
		SQUADS[i] = (SQUADS[i] as Vector3) + OO
	for i in O_COVERS.size():
		O_COVERS[i] = (O_COVERS[i] as Vector3) + OO
	# Merdivenin tepesi bir mazgal AÇIKLIĞINA dayanır (x 9 yeni sette bir dişin önüne düşüyordu: oyuncu dişin tepesine
	# çıkıp sur yolunun 1,4 m üstünde kalıyordu); 8,6'daki kazanın (yarı yolda devrilen) yanındaki açıklık değil, bir sonraki
	CLIMB_X = _mazgal_x(10.0)


## Ovadaki eski bir nokta (z ≥ 36, y 0) bu setin ovasına
func _ova(p: Vector3) -> Vector3:
	return p + OO


func _build_walls_scene() -> void:
	# Hendeğin dışı: yürünebilir zemin ve alan sınırları (LandWalls'ın ovası yalnız görüntüdür; yeni setin ovası katı)
	if sur.eski_mi:
		Props.solid(self, Vector3(64, 1.2, 42), Vector3(0, -0.6, 57.0), Color("3a3e2a")).get_child(0).visible = false
	# Yalnız hendeğin kenarı (tırmanışta kalkar); yanlar ve arka açık: ötesi dünyanın ovası (WorldWalk)
	var kiyi := sur.kiyi_x()      # kesimin iki ucuna dek (x ±32'de bitiyordu: yanından dolaşan hendeğe düşüyordu)
	for spec in [[Vector3(kiyi.y - kiyi.x, 6, 0.4), Vector3((kiyi.x + kiyi.y) * 0.5, 3, 36.4) + OO]]:
		var b := Props.solid(self, spec[0], spec[1], Color.WHITE)
		b.get_child(0).visible = false
		b.set_meta("no_climb", true)
		# (eskiden `spec[1].z == 36.4` ile seçiliyordu: Vector3 bileşeni 32 bit, eşitlik hiç tutmuyor, engel tırmanışta
		# kalkmıyordu — TAŞIMA-8 =yuru hendek geçişinde takıldı)
		_ditch_bar = b
	# Hendek boyunca yürünür (kenarlarda rampalar var, dünyanın hendeği devam eder)
	# Surda kaynar yağ kazanları: dalgalarda sur dibine, merdiven diplerine dökülür (yoldaşlar tutuşur, geri kaçar)
	fight = WallFight.new()
	if not sur.eski_mi:
		fight.sur = sur
	add_child(fight)
	var kx: Array = [-20.6, -8.6, 8.6, 21.0]
	if not sur.eski_mi:
		# Yeni sette sancak kulesi x 35,4: x 21'deki kazan sur yolunu merdivenle kule arasında kapatıyordu (oyuncu sancağa
		# yardım için kuleye yaklaşamazdı; =yuru takıldı) → kulenin öbür yanına. Sıra aynı (cauldrons[2] = 8,6: yağ tehlikesi)
		kx[3] = sur.dis_yol_x(46.5)
	for x: float in kx:      # kulelerin (x ±13.5..18.5) dışında: kazancı kulenin içine girmesin
		fight.add_cauldron(Vector3(x, sur.dis_yol_y(), sur.dis_yol_z()) if not sur.eski_mi else Vector3(x, LandWalls.OUTER_H, 15.0), 2690 + int(x))
	# Su fıçıları ve merdiven yığını
	for k in 2:
		preload("res://scripts/level/mutfak.gd").su_ficisi(self, O_WATER + Vector3(k * 1.2, 0, 0))
	Props.interactable(self, "o_water", Vector3(2.8, 1.6, 1.8), O_WATER + Vector3(0.6, 0.8, 0))
	# ASCI 44: merdiven yığını dört düz kalastı; üst üste yatan gerçek merdivenler (alındıkça eksilir)
	Props.solid(self, Vector3(0.9, 0.5, 6.4), O_LADDERS + Vector3(0, 0.25, 0), Color.WHITE).get_child(0).visible = false
	for k in 4:
		var yl := Node3D.new()
		yl.position = O_LADDERS + Vector3([0.0, 0.12, -0.08, 0.05][k], 0.06 + k * 0.125, [0.0, 0.15, -0.1, 0.2][k])
		yl.rotation_degrees.y = [0.0, 5.0, -4.0, 9.0][k]
		add_child(yl)
		Ladder.yatik(yl, 6.4, Color("6a4a2c").darkened(0.05 * (k % 3)))
		_yigin.append(yl)
	Props.interactable(self, "o_ladder", Vector3(2.0, 1.4, 7.0), O_LADDERS + Vector3(0, 0.7, 0))
	for i in SQUADS.size():
		var g: Array = []
		for k in 3:
			var s := Soldier.new([Color("8a6a4a"), Color("6a4a3a"), Color("b3262d")][(i + k) % 3], "stand", "turban" if k % 2 == 0 else "bork")
			s.position = (SQUADS[i] as Vector3) + Vector3(-1.2 + k * 1.2, 0, 0.4 * (k % 2))
			s.rotation.y = PI
			add_child(s)
			s.equip(["spear", "sword_shield", "axe"][k])
			if k == 0:
				s.set_meta("spk", "SPK_SOLDIER")      # bölüğün sözcüsü: dalgaları haber verir, suya teşekkür eder
			g.append(s)
		squads.append(g)
		Props.is_kutusu(self, "squad_%d" % i, Vector3(4.0, 2.0, 2.0), (SQUADS[i] as Vector3) + Vector3(0, 1.0, 0))
	# Kıyıya dayanmayı bekleyen merdivenler (2. dalgada görünür)
	for i in 3:
		var l := Node3D.new()
		l.position = (SQUADS[i] as Vector3) + Vector3(0, 0, -1.6)
		l.rotation.x = deg_to_rad(88)
		l.visible = false
		add_child(l)
		Ladder.agac(l, 7.0, Color("6a4a2c"))
		ladders.append(l)
	for x: float in [-14.0, -2.0, 12.0]:
		walls.lights.append(Night.torch(self, _ova(Vector3(x, 0, 47.0))))
	# Siperler: ok yağmurunda arkasına saklanılan büyük ahşap kalkanlar (pavez), yay şeklinde üçer tane
	for cp: Vector3 in [O_COVERS[0], O_COVERS[1]]:
		for k in 3:
			var a := -0.5 + k * 0.5
			var pv := Node3D.new()
			pv.position = cp + Vector3(sin(a) * 1.6, 0, -cos(a) * 1.6)
			pv.rotation = Vector3(deg_to_rad(-12), a, 0)
			add_child(pv)
			# TUR-13: görünüş pavez_ag (kalın tahtalar, kavisli, pahlı, boyalı yüz, kuşaklı arka, dayanak ayağı; kutu değil).
			# Çarpışma kutusu aynı; kutunun görünen ağı yerine pavez ağı gövdenin çocuğu (gövde "görünür" kalır: Unclip).
			var pc := Props.solid(pv, Vector3(1.3, 2.1, 0.12), Vector3(0, 1.05, 0), Color("6a4a2c"))
			pc.set_meta("no_climb", true)
			var eski := pc.get_child(0)
			pc.remove_child(eski)
			eski.queue_free()
			var pm := MeshInstance3D.new()
			pm.name = "Ahsap_Pavez"
			pm.mesh = Assault.pavez_ag(1.3, 2.1, 0.12, Color("8a3a2e"), -12.0)
			pm.material_override = Dressing._material()
			pm.position = Vector3(0, -1.05, 0)
			pc.add_child(pm)
	# Gerçek hücum: arkada ve yanlarda sancaklı ordu, sura koşan dalgalar, merdivenlerde tırmananlar,
	# ateş eden bataryalar, surda savunanlar, görünen ok yağmuru
	assault = Assault.new()
	if not sur.eski_mi:
		assault.sur = sur
		# dekor merdivenleri tırmanış merdiveninin ve dibindeki Turgut'un (x + 1,5) yanına düşmesin (VISAUDIT overlap)
		assault.merdiven_kacin = [CLIMB_X, CLIMB_X + 1.5]
	assault.keep = Rect2(-32.0, 36.4 + OO.z, 64.0, 41.6)
	# Koşanlar bekleyen bölüklerin iki yanından: uzak geçitlerden gelenler hendek kıyısından, yakındakiler iki bölüğün arasından (hepsi kıyıda tek
	# sıraya diziliyor, 3 sn'den çok önü kapalı kalan 45 saniyede 242 kişiydi)
	assault.yollar = {"sag": [[Vector2(30.5, 38.8), Vector2(13, 37.6), Vector2(6.0, 37.1)], [Vector2(29.5, 41.0), Vector2(13, 41.2), Vector2(4.1, 40.6)]],
		"sol": [[Vector2(-30.5, 38.2), Vector2(-13, 37.6), Vector2(-6.0, 37.1)], [Vector2(-30.0, 45.6), Vector2(-19, 44.0), Vector2(-12.5, 41.4), Vector2(-4.1, 40.6)]]}
	assault.intensity = 1.4        # son hücum: ova baştan başa asker (Bölüm 26 ile aynı yoğunluk)
	add_child(assault)
	assault.build()
	hucum = HucumAni.kur(self, {"ordu": assault, "oyuncu": player, "zemin": _zemin_o, "muzik": "walls_night", "duzey": 2, "dalga": [3, 3, 7]})
	hucum.bekle()      # dalga başlayana dek ova saf saf bekler
	# Hendekte hasır kalkanını başına kaldırıp ilerleyen azaplar, yay ve mızrakla yeniçeri ve sipahiler; surdan inen
	# oklarla devrilenler; hendekte ve sur dibinde yatanlar (azaplar hücumun ilk dalgasıydı, kayıpları ağırdı)
	var serit: Array = [[Vector3(-26.0, 0, 27.5), Vector3(26.0, 0, 27.5), 5.0, 12, 8], [Vector3(-24.0, 0, 17.9), Vector3(24.0, 0, 17.9), 0.6, 0, 6]]
	if not sur.eski_mi:
		# hendeğin ortası (dibi) ve sur dibi (teras); y BattleExtras'ın zemininden (Assault.ground_y → SurSet.zemin_y)
		# hendekteki şerit dolgunun (x 0 ± 5, iki yanda 2 m şev) iki yanında: şevde zemin formülü görünen yüzden 0,4 m
		# sapıyordu (VISAUDIT float, lose)
		serit = [[Vector3(-26.0, 0, sur.hendek_z(0.47)), Vector3(-9.5, 0, sur.hendek_z(0.47)), 5.0, 6, 4],
			[Vector3(9.5, 0, sur.hendek_z(0.47)), Vector3(26.0, 0, sur.hendek_z(0.47)), 5.0, 6, 4],
			[Vector3(-24.0, 0, sur.dis_sur_z1() + 1.3), Vector3(24.0, 0, sur.dis_sur_z1() + 1.3), 0.6, 0, 6]]
	for lane: Array in serit:
		var bx := BattleExtras.new()
		bx.side = "osm"
		add_child(bx)
		bx.assault = assault
		bx.hit_every = 2.0
		bx.populate(lane[0], lane[1], lane[2], lane[3], lane[4], 0, 2700 + int(lane[0].z))
	# Çiğnenmiş çayır: ot öbekleri, taşlar
	var ovy := 0.0 if sur.eski_mi else sur.ova_y()
	Scenery.ground_detail(self, Rect2(-32.0, 36.5 + OO.z, 64.0, 41.0), 420, func(_x: float, _z: float) -> float: return ovy, Color("3a4a2a"), 2651)
	# Bekleyen birlikler: silahlı, saf saf (yürünen alanın arkasında, geçitler açık)
	var kinds := ["spear", "sword_shield", "spear", "bow", "axe"]
	var coats := [Color("b3262d"), Color("2f5fa8"), Color("3a6b3a"), Color("8a6a4a"), Color("6a4a3a")]
	for blk: Vector3 in [Vector3(-22, 0, 66), Vector3(-8, 0, 69), Vector3(8, 0, 69), Vector3(22, 0, 66), Vector3(-26, 0, 42), Vector3(26, 0, 44)]:
		for i in 4:
			for j in 3:
				var sd := Soldier.new(coats[(i + j) % coats.size()], "stand", "bork" if (i + j) % 2 == 0 else "turban")
				sd.set_meta("no_talk", true)
				sd.position = blk + OO + Vector3(-2.4 + i * 1.6 + randf_range(-0.15, 0.15), 0, -1.4 + j * 1.4)
				sd.rotation.y = PI + randf_range(-0.2, 0.2)
				add_child(sd)
				sd.equip(kinds[(i * 3 + j) % kinds.size()], coats[(i + 2) % coats.size()])
	hasan = Person.new({"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "skin": Color("d9a07a")})
	hasan.set_meta("spk", "SPK_HASAN")
	hasan.position = _ova(Vector3(4.5, 0, 46.0))
	hasan.visible = false
	add_child(hasan)
	hasan.look_target = player
	Props.is_kutusu(hasan, "hasan", Vector3(1.4, 2.0, 1.4), Vector3(0, 1.0, 0))
	banner = Node3D.new()
	banner.position = BANNER_TOWER + Vector3(0, -4.0, 0)
	banner.visible = false
	add_child(banner)
	Props.cyl(banner, SANCAK["r"], SANCAK["boy"], Vector3(0, float(SANCAK["boy"]) * 0.5, 0), Color("5a3e26"), Vector3.ZERO, 12)
	for i in 3:      # direğin dibini sıkıştıran taşlar (döşemenin üstünde bağsız duruyordu); yattığı yan boş
		var a := deg_to_rad(95.0 + i * 85.0)
		var tas := EsyaModel.tas(self, 0.085 - i * 0.008, BANNER_TOWER + Vector3(cos(a) * _sancak_yon() * 0.095, 0.045, sin(a) * 0.095))
		tas.rotation.y = i * 1.9
		for ag: MeshInstance3D in tas.find_children("*", "MeshInstance3D", true, false):      # sur taşının rengi (kırık taş modeli bembeyaz)
			var mt := ag.get_active_material(0)
			if mt is StandardMaterial3D:
				mt = mt.duplicate()
				(mt as StandardMaterial3D).albedo_color = (mt as StandardMaterial3D).albedo_color * Color(0.56, 0.5, 0.43)
				ag.material_override = mt
	# TUR-13: setin kumaş bayrağı (ince çift yüzlü, direk kenarı sabit, rüzgârda dalgalanır; eski: 4 cm'lik düz kutu levha).
	# Aynı ölçü (1,8 × 1,2 m, üst kenar direğin 3,9 m'sinde), aynı renk; yükselişi banner düğümüyle (tween) aynı.
	preload("res://scripts/world/ist/kumas.gd").bayrak(banner, Vector3(0, 3.9, 0.03), Vector3.BACK, 1.8, 1.2, Color("b3262d"), [], 8, "Sancak").set_meta("flag", true)
	# Hücum merdiveni: dış surun ova yüzüne yaslı, sancak kulesinin yanında (oyuncu buradan sura çıkar)
	var lh := LandWalls.OUTER_H + 0.6
	if sur.eski_mi:
		climb_ladder = Ladder.new(lh, CLIMB_TILT, Color("6a4a2c"))
		climb_ladder.position = Vector3(CLIMB_X, 0.0, LandWalls.OUTER_Z1 + lh * sin(deg_to_rad(CLIMB_TILT)) + 0.12)
	else:
		# Dayama kuralı (SurSet.merdiven_dayama): ayak terasta, tepe dış sur yolunun dayama payı üstünde
		var dm := sur.merdiven_dayama(CLIMB_X)
		var ay: Vector3 = dm["ayak"]
		var tp: Vector3 = dm["tepe"]
		var boy := ay.distance_to(tp)
		# TAŞIMA-8D: tepe çıkışı sur yolunun ZEMİNİNE (mazgal açıklığının ardı). Ladder.top_exit tepeden 0,7 m geriye
		# veriyordu: merdivenin tepesi korkuluğun 1,5 m üstünde, o nokta mazgal eşiğinin (korkuluğun) üstüne, sur yolunun
		# 1,4 m yukarısına düşüyordu (8D tanı satırı: çıkış y 10,03, sur yolu 8,62). Oyuncu eşikte kalabiliyordu; bot merdivene
		# geri yürüyüp yeniden tutunuyor, tırmanış döngüsü hiç bitmiyordu.
		var sm := SurMerdiveni.new(boy, rad_to_deg(asin((ay.z - tp.z) / boy)), Color("6a4a2c"))
		sm.cikis = Vector3(ay.x, sur.dis_yol_y() + 0.05, sur.dis_yol_on_z())
		climb_ladder = sm
		climb_ladder.position = ay
	climb_ladder.visible = false
	add_child(climb_ladder)


# ================================================================ akış

func _run() -> void:
	hud.set_fade(1.0)
	_basa_koy()      # yükleme perdesi altında: oyun nereden açılıyorsa orada ne görünecekse perde kalkmadan hazırlanır
	_dalga_hazirla(_dalga_sayisi(1), 1)
	_onden_kisiler()
	await hud.card([[tr("UI_CH26O_TITLE"), 44, Color("f2e6c9")], [tr("UI_CH26O_SUB"), 20, Color(1, 1, 1, 0.7)]], 3.0)
	hud.clear_card()
	_basa_koy()
	player.show_remote(true)             # Tolga'nın eli açık (kova ve merdiven elsiz havada duruyordu)
	Audio.step_surface = "grass"         # hendeğin önü çayır (taş adımı çalıyordu)
	_empty_bucket()                      # "Şimdi elimde bir kova var": boş kova sol elde (başta kova yoktu)
	_capture_mouse()
	_mehter()
	await hud.fade_to(0.0, 1.2)
	await hud.say("SPK_NIHAT", "D26O_N_01")
	player.frozen = false      # yalnız Nihat'ın sözü donuk dinlenir; Tolga'nınki ve ilk dalganın haberi yürürken
	hud.set_objective(tr("UI_OBJ26O_WATER") % [water, 3], O_WATER + Vector3(0.6, 1.2, 0))
	await _zincir([["SPK_TOLGA", "D26O_T_01"]])
	await _o_wave1()
	await _o_wave2()
	await _o_wave3()
	await _aya()
	if _outcome == "26.2" and banner_photo != "":
		Siege.record(26, banner_photo, "SIEGE_NOTE_26O_2")
	elif _outcome == "26.1":
		Siege.record(26, _photo, "SIEGE_NOTE_26O_1")
	else:
		# Sancak karesi yok: Bizans'ın fotoğrafsız notu (26 "Su taşındı, barikat örüldü...") bu tanığa ait değil
		Siege.record(26, "", "SIEGE_NOTE_26O_1")
	await _end_chapter()


func _basa_koy() -> void:
	player.global_position = _ova(Vector3(6.0, 0.05, 52.0))
	player.face(Vector3(0, 6.0 + OO.y, sur.dis_sur_z1()))


func _o_wave_start(n: int) -> void:
	# Gece ilerledikçe doğu ağarır (Bölüm 26 ile aynı): şafak üçüncü dalgada bir anda gelmesin
	if n < 3 and walls:
		walls.dawn_to([0.0, 0.12, 0.38][n], 110.0)
	Audio.sfx("crowd_camp", 0.0, 0.8 + n * 0.1)
	hucum.basla()      # her dalgada hücum marşı (dalga arasında bekleyiş: wave_runner); ova da, dalga da marşın kırıldığı vuruşta kopar
	_dalga_geri()
	_spawn_attackers(_dalga_sayisi(n), n)
	# Önceden kurulanın yerine o arada biri gelmiş olabilir
	var kume := get_tree().get_nodes_in_group("soldiers")
	for a in attackers:
		_bos_yere(a, kume)
		if _gozde(a):      # oyuncu ovaya bakıyor: 30 m önünde belirmesinler, geriden gelsinler
			a.position.z += 26.0
	_hucum_kur(n)
	for i in attackers.size():
		_dalga_ileri(attackers[i], i)
	hud.bark("SPK_SOLDIER", "D26O_L_WAVE_%d" % n, 3.5)
	_pour_loop("o%d" % n)


func _dalga_sayisi(n: int) -> int:
	return 4 + n * 3


## "Azaplar ileri!": dalganın askerleri ovanın gerisinden gelir, bölüklerin arasından geçip dolgudan gediğin önüne koşar
## (üç dalga boyunca oyuncunun arkasında çakılı duruyorlardı)
func _dalga_ileri(a: Node3D, i: int) -> void:
	if sur.eski_mi:
		return
	var ev := phase
	if hucum.evre == HucumAni.NEFES and not Stage.fast():
		await hucum.koptu
	await get_tree().create_timer(0.3 + i * 0.4, false).timeout
	if not is_instance_valid(a) or not a in attackers:
		return
	var serit := _serit(a.position.x)
	var yan := ((i % 5) - 2) * 0.9
	var hz := sur.hendek_z0()
	a.set_meta("no_yield", true)
	var okcu := a.has_meta("dalga_yay")
	var yer := _okcu_yeri(i) if okcu else _teras_yeri(i)
	var yol: Array = [Vector3(serit, 0, (SQUADS[0] as Vector3).z + 2.4), Vector3(serit * 0.9, 0, (SQUADS[0] as Vector3).z - 1.2),
		Vector3(yan, 0, sur.hendek_z1() + 1.0), Vector3(yan, 0, hz - 0.8), yer]
	var hiz := randf_range(3.2, 3.9)
	for p: Vector3 in yol:
		if not is_instance_valid(a) or a.has_meta("donuyor") or phase != ev:
			return
		await Stage.walk_on_ground(a, p, _zemin_o, hiz)
	if not is_instance_valid(a) or a.has_meta("donuyor") or phase != ev or Stage.fast():
		return
	# Varan boş durmaz (gediğin önünde sıra sıra dikiliyorlardı): okçu gediğin iki yanındaki mazgallara atar, ötekiler sırayla
	# molozdan gediğe yüklenir, surdan atılan taşla geri iner ya da yuvarlanır; bekleyen kalkanının ardında siner
	if okcu:
		var sag := signf(yer.x)
		var ust := sur.dis_yol_y() + 0.9
		VarisIsi.ver(a, "ok", {"oyuncu": player, "zemin": _zemin_o, "bak": Vector3(sag * 7.0, ust, sur.dis_sur_z1()),
			"hedefler": [Vector3(_mazgal_x(sag * 6.4), ust, sur.dis_sur_z1()), Vector3(_mazgal_x(sag * 9.0), ust, sur.dis_sur_z1())]})
	elif is_instance_valid(_hucum):
		_hucum.call("ekle", a, "kalkan" if a.has_meta("dalga_kalkan") else "siper")


## Gediğin önünde, molozun dibinde kendi yeri (üst üste yığılmasınlar)
func _teras_yeri(i: int) -> Vector3:
	return Vector3((float(i % 5) - 2.0) * 1.7 + 0.45 * (i / 5), 0, sur.dis_sur_z1() + 6.0 + (i / 5) * 1.35)


## Dalganın okçuları molozun iki yanında, terasın gerisinde
func _okcu_yeri(i: int) -> Vector3:
	var yan := -1.0 if (i / 5) % 2 == 0 else 1.0
	return Vector3(yan * (5.9 + (i / 10) * 1.5), 0, sur.hendek_z0() - 2.0)


const YokusHucum := preload("res://scripts/combat/yokus_hucum.gd")
const VarisIsi := preload("res://scripts/combat/varis_isi.gd")
## Dalganın silahları sırayla (eli boş koşuyorlardı)
const DALGA_SILAH := ["sword_shield", "spear", "bow", "spear_shield", "axe"]
var _hucum: Node                    # gediğe yüklenenler (YokusHucum)
var _tascilar: Array = []           # gediğin başından taş atan savunucular
var _silah_no := 0


## HIZ: birinci dalgayla sahneye girecek altı kişi bölüm kartının ardında, gizli kurulur (dalga başlarken ikisi aynı karede kuruluyordu, kare 50-100 ms
## uzuyordu; 31. saniyede Kadri, yamağı ve okçular da öyle)
func _onden_kisiler() -> void:
	if Siege.kadri_ally():
		load("res://scripts/npc/g_deri.gd").on_yukle(["kadri"])      # perde altında: modelin 8 MB'lık dokusu giydiği karede açılıyordu
	while _hazir_dalga == 1 and _hazir.size() < _dalga_sayisi(1):      # dalganın askerleriyle aynı karelere binmesin
		await get_tree().process_frame
	_tasci_hazirla(1)
	if Siege.kadri_ally():
		OndenKisi.hazirla(self, "kadri", _kadri_yap)
		OndenKisi.hazirla(self, "yamak", _yamak_yap)
	if not sur.eski_mi:
		for x: float in OKCU_X:
			OndenKisi.hazirla(self, "okcu%d" % int(x), _okcu_yap.bind(x))


func _tascilar_x(n: int) -> Array:
	return [-6.4, 6.4] if n < 3 else [-6.4]


func _tasci_hazirla(n: int) -> void:
	if sur.eski_mi or Stage.fast():
		return
	for x: float in _tascilar_x(n):
		OndenKisi.hazirla(self, "tasci%d" % int(x), _tasci_yap.bind(x))


func _tasci_yap(x: float) -> Soldier:
	var s := Soldier.new(Color("6a5a3a") if x < 0.0 else Color("8a8e96"), "stand", "helm")
	s.set_meta("no_talk", true)
	s.set_meta("no_rally", true)
	s.position = Vector3(_mazgal_x(x), sur.dis_yol_y(), sur.dis_yol_on_z())
	add_child(s)
	s.face_toward(Vector3(0, sur.dis_yol_y(), sur.dis_sur_z1() + 4.0))
	return s


## Dalganın gediğe yüklenişi: yokuş hücumu ve gediğin iki başından taş atanlar. Son dalgada tüfeğin nişan aldığı yan (x > 0) boş
func _hucum_kur(n: int) -> void:
	_hucum_bitir()
	if sur.eski_mi or Stage.fast():
		return
	var atan: Array = []
	for x: float in _tascilar_x(n):
		var s: Soldier = OndenKisi.al(self, "tasci%d" % int(x), _tasci_yap.bind(x))
		var t: Node = Nisanci.tak(s, player, {"silah": "tas", "pay": 0.0, "hasar": 0.0, "yurur": false, "bekle": Vector2(2.5, 4.5)})
		_tascilar += [t, s]
		atan.append(t)
	_hucum = YokusHucum.kur(self, [], {"dip": Vector3(0, 0, sur.dis_sur_z1() + 4.8), "tepe": Vector3(0, 0, sur.moloz_sirti().z - 0.4), "zemin": _zemin_o,
		"oyuncu": player, "atanlar": atan, "en": 3.4, "kadar": Vector2(0.45, 0.8), "ayni_anda": 1 + n, "ara": Vector2(0.7, 1.8)})


func _hucum_bitir() -> void:
	if is_instance_valid(_hucum):
		_hucum.call("dur")
	_hucum = null
	for n in _tascilar:
		if is_instance_valid(n):
			if n.has_method("dur"):
				n.call("dur")
			n.queue_free()
	_tascilar.clear()


## Askeri işinden alır: tırmanan adımını, yuvarlanan doğrulmasını bitirir; sonra başka yere yürütülür
func _isten_al(a: Node3D) -> void:
	if is_instance_valid(_hucum):
		await _hucum.call("birak", a)
	if not is_instance_valid(a):
		return
	var v := a.get_node_or_null(^"VarisIsi")
	if v != null:
		await v.call("dur")


## Bölüklerin (x -8, 0, 8) arasındaki boş şeritlerden en yakını
func _serit(x: float) -> float:
	var en := 4.0
	for s: float in [-13.0, -4.0, 4.0, 13.0]:
		if absf(s - x) < absf(en - x):
			en = s
	return en


## "Azaplar geri çekiliyor!": gedikten ovaya geri koşarlar, uzakta gözden çıkınca silinirler (yeni dalga başlarken tek
## karede yok oluyorlardı)
func _dalga_geri() -> void:
	if sur.eski_mi:
		return
	for i in attackers.size():
		var a: Node3D = attackers[i]
		if is_instance_valid(a) and a.visible:
			_geri_kos(a, i)
		elif is_instance_valid(a):
			a.queue_free()
	attackers.clear()
	_hucum_bitir()


func _geri_kos(a: Node3D, i: int) -> void:
	a.set_meta("donuyor", true)
	await get_tree().create_timer(0.1 + i * 0.25, false).timeout
	if not is_instance_valid(a):
		return
	await _isten_al(a)
	if not is_instance_valid(a):
		return
	if a is Soldier and (a as Soldier).rig:
		(a as Soldier).rig.activity = "stand"
	var yan := ((i % 5) - 2) * 0.9
	var serit := _serit(((i * 5) % 26) - 13.0)
	var yol: Array = [Vector3(serit, 0, (SQUADS[0] as Vector3).z + 2.4), Vector3(serit * 1.4, 0, 74.0 + OO.z)]
	if a.global_position.z < sur.hendek_z1():
		yol = [Vector3(yan, 0, sur.hendek_z0() - 0.8), Vector3(yan, 0, sur.hendek_z1() + 1.0)] + yol
	for p: Vector3 in yol:
		if not is_instance_valid(a):
			return
		await Stage.walk_on_ground(a, p, _zemin_o, randf_range(3.4, 4.0))
	if is_instance_valid(a) and _gozde(a):
		await Stage.walk_on_ground(a, Vector3(serit * 1.4, 0, 104.0 + OO.z), _zemin_o, 3.6)
	if is_instance_valid(a):
		a.queue_free()


## Oyuncunun gözü önünde, yakında mı
func _gozde(a: Node3D) -> bool:
	return not Stage.fast() and not hud.is_faded() and player.camera.is_position_in_frustum(a.global_position + Vector3(0, 1.0, 0)) \
		and a.global_position.distance_to(player.global_position) < 42.0


func _saldiran_yeri(s: Soldier) -> void:
	var silah: String = DALGA_SILAH[_silah_no % DALGA_SILAH.size()]
	_silah_no += 1
	s.equip(silah, [Color("8a2b22"), Color("2f5fa8"), Color("7a5a34")][_silah_no % 3])
	if silah == "bow":
		s.set_meta("dalga_yay", true)
	elif silah.ends_with("shield"):
		s.set_meta("dalga_kalkan", true)
	s.position.z = randf_range(66.0, 80.0) + OO.z
	_bos_yere(s, get_tree().get_nodes_in_group("soldiers"))


## Merdiven bölüklerinin (SQUADS), bekleyen safların ve birbirlerinin içinde durmasın: kalabalık yere düşerse başka bir z
func _bos_yere(a: Node3D, kume: Array[Node]) -> void:
	for tries in 12:
		if _yer_bos(a, kume):
			break
		a.position.z = randf_range(66.0, 80.0) + OO.z


func _yer_bos(a: Node3D, kume: Array[Node]) -> bool:
	for g: Array in squads:
		for sq: Node3D in g:
			if Vector2(sq.position.x - a.position.x, sq.position.z - a.position.z).length() < 1.0:
				return false
	for n in kume:
		var o := n as Node3D
		if o != a and SiraylaAc.var_mi(o) and Vector2(o.global_position.x - a.position.x, o.global_position.z - a.position.z).length() < 0.9:
			return false
	return not Unclip.crowded(a, a.position, 0.9)


func _o_wave1() -> void:
	phase = "o1"
	if String(GameState.chapter_outcomes.get(32, "")) == "32O.2":
		hud.bark("SPK_AZAP", "D26O_AZ_LATE", 4.0)      # hendek dün yarım kalmıştı: gece azaplar bitirdi
		await hud._wait_bark_voice(6.0)               # dalga bağırışı "Bas geç!"i kesmesin
	_o_wave_start(1)
	_update_objective()
	_on_focus(player.focus_id)      # bakılan bölük artık suyu alır
	await _zincir([["SPK_SOLDIER", "D26O_S_WAVE1"]])
	if Siege.kadri_ally():
		await _kadri_water()
	_kiyi_okculari()
	player.frozen = false
	Lore.scatter(self, "26o")
	_update_objective()
	if GameState.autotest:
		for i in 3:
			_on_interact("o_water")
			_on_interact("squad_%d" % i)
			await get_tree().process_frame
	var isi: Node = null if GameState.autotest else IsDurumu.tak(self, {"ad": "su26o", "say": func() -> int: return water, "gerek": 3,
		"iz": func() -> Array: return [carrying, water], "yer": _is_yeri, "yuklu": func() -> bool: return carrying != "",
		"kademeler": [[16.0, func(): IsDurumu.seslen(_bekleyenler(), player)], [30.0, _susuz_coker]], "tekrar": 18.0})
	while water < 3:
		await get_tree().process_frame
	if is_instance_valid(isi):
		isi.queue_free()
	_drop()
	hud.set_objective("")
	_dalga_hazirla(_dalga_sayisi(2), 2, 4)
	_tasci_hazirla(2)
	_dalga_geri()
	hucum.sondur()
	await _zincir([["SPK_SOLDIER", "D26O_S_BACK1"]])


func _kadri_yap() -> Person:
	var k := Person.new({"face": "kadri", "coat": Color("f3efe4"), "pants": Color("6a5a48"), "hat": "cook", "mustache": true,
		"hair": Color("2a1e14"), "apron": Color("e8e2d4"), "skin": Color("d9a07a")})
	k.set_meta("spk", "SPK_KADRI")
	k.set_meta("no_talk", true)
	k.position = O_WATER + Vector3(2.6, 0, 0.6)
	add_child(k)
	return k


func _yamak_yap() -> Person:
	var boy := Person.new({"coat": Color("e8e2d4"), "pants": Color("6a5a48"), "hat": "none", "apron": Color("d8d0c0"),
		"hair": Color("3a2a1e"), "n": 172})
	boy.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
	boy.set_meta("no_talk", true)
	boy.position = (SQUADS[0] as Vector3) + Vector3(0, 0, 1.6)
	boy.rotation.y = PI
	add_child(boy)
	boy.carry("barrel")
	return boy


## Kadri'nin mutfağına iyilik edildiyse (Siege.kadri_ally: 17o'daki kova zinciriyle aynı dostluk) şafakta da sucuların
## başındadır: yamağı birinci bölüğü sular, Tolga'ya iki bölük kalır.
func _kadri_water() -> void:
	kadri = OndenKisi.al(self, "kadri", _kadri_yap)
	kadri.look_target = player
	OndenKisi.al(self, "yamak", _yamak_yap)
	squads[0][0].set_meta("served1", true)
	water += 1
	# Kadri yanına gelir (6 m öteden konuşurken dalganın askerleri aradan geçiyordu; CI'da görüşü kapattı)
	await Stage.approach(kadri, player.global_position, 1.7, 1.8)
	player.face(kadri.global_position + Vector3(0, 1.5, 0))
	# Dalganın askerleri oyuncunun dibinden geçerken Kadri'nin yüzünü kapatmasın (kartta asker sırtı)
	Unclip.clear_line(self, player.camera.global_position, [kadri], [player])
	kadri.talking = true
	await hud.say("SPK_KADRI", "D26O_K_WATER")
	kadri.talking = false
	_update_objective()


## İki savunucu okçusu mazgaldan kıyıdaki bölüklere, ara sıra da su taşıyan Tolga'ya nişan alır: ok görünen kişiden gelir
## (birinci dalgada su taşırken hiçbir şey olmuyordu). Bölükler eğilir, bakar. Şafak kararmasında çekilirler.
func _kiyi_okculari() -> void:
	if sur.eski_mi:
		return
	var dostlar: Array = []
	for g: Array in squads:
		for s: Soldier in g:
			dostlar.append(s)
			_kiyi.append(DostTepki.tak(s, player, {}))
	for x: float in OKCU_X:
		var s: Soldier = OndenKisi.al(self, "okcu%d" % int(x), _okcu_yap.bind(x))
		_kiyi.append(Nisanci.tak(s, player, {"silah": "yay", "dost": dostlar, "pay": 0.3, "hasar": 7.0, "yurur": false, "bekle": Vector2(3.0, 5.5)}))
		_kiyi.append(s)


const OKCU_X := [-12.4, 13.4]

func _okcu_yap(x: float) -> Soldier:
	var s := Soldier.new(Color("5a6a7a") if x < 0.0 else Color("7a2a24"), "stand", "helm")
	s.set_meta("no_talk", true)
	s.set_meta("no_rally", true)
	s.position = Vector3(_mazgal_x(x), sur.dis_yol_y(), sur.dis_yol_on_z())
	add_child(s)
	s.face_toward(Vector3(s.position.x, sur.dis_yol_y(), sur.hendek_z0()))
	return s


## Suyu ya da merdiveni gelmemiş bölüklerin askerleri (boş duran oyuncuya bunlar seslenir)
func _bekleyenler() -> Array:
	var l: Array = []
	for i in squads.size():
		if (phase == "o1" and not squads[i][0].has_meta("served1")) or (phase == "o2" and not ladders[i].visible):
			l += squads[i]
	return l


func _is_yeri() -> Vector3:
	if carrying == "":
		return O_WATER if phase == "o1" else O_LADDERS
	var b := IsDurumu.yakindan(_bekleyenler(), player)
	return (b[0] as Node3D).global_position if not b.is_empty() else player.global_position


## Su gecikirse bekleyen bölükten biri susuzluktan yere çöker; suyu gelince kalkar
func _susuz_coker() -> void:
	IsDurumu.seslen(_bekleyenler(), player)
	for i in squads.size():
		var s: Soldier = squads[i][2]
		if not squads[i][0].has_meta("served1") and not s.has_meta("coktu") and s.rig:
			s.set_meta("coktu", true)
			s.rig.activity = "crouch"
			while phase == "o1" and not squads[i][0].has_meta("served1"):
				await get_tree().process_frame
			if is_instance_valid(s):
				s.remove_meta("coktu")
				s.rig.activity = "stand"
			return


func _kiyi_bitir() -> void:
	for n in _kiyi:
		if is_instance_valid(n):
			if n.has_method("dur"):
				n.call("dur")
			n.queue_free()
	_kiyi.clear()


func _o_wave2() -> void:
	phase = "o2"
	_o_wave_start(2)
	walls.fire_flash()
	Audio.sfx_at("sahi", walls.to_global(walls.CANNON), 2.5)
	await get_tree().create_timer(1.1, false).timeout
	walls.impact(sur.gedik() + Vector3(0, 2.0, 0.6))
	Audio.sfx_at("gulle_duvar", sur.gedik() + Vector3(0, 2.0, 0.6), -0.5)
	walls.set_repair(LandWalls.STAGES - 6)
	player.frozen = false
	_volley = 12.0
	_update_objective()
	await _zincir([["SPK_SOLDIER", "D26O_S_WAVE2"]])
	if GameState.autotest:
		for i in 3:
			_on_interact("o_ladder")
			_on_interact("squad_%d" % i)
			await get_tree().process_frame
	var isi: Node = null if GameState.autotest else IsDurumu.tak(self, {"ad": "merdiven26o", "say": func() -> int: return o_ladders, "gerek": 3,
		"iz": func() -> Array: return [carrying, o_ladders], "yer": _is_yeri, "yuklu": func() -> bool: return carrying != "",
		"kademeler": [[16.0, func(): IsDurumu.seslen(_bekleyenler(), player)], [32.0, _merdiven_yardim]], "tekrar": 30.0})
	while o_ladders < 3:
		await get_tree().process_frame
	if is_instance_valid(isi):
		isi.queue_free()
	_vwarn = -1.0
	_volley = INF      # iş bitti: son söz söylenirken yeni yaylım başlayıp "OK YAĞMURU" yazısı şafak kartında kalıyordu
	hud.set_qte("")      # ok uyarısı sürerken biterse yazı ekranda takılıyordu
	_drop()
	hud.set_objective("")
	_dalga_geri()
	hucum.sondur()
	await _zincir([["SPK_SOLDIER", "D26O_S_BACK2"]])


## Hücum merdiveni: Hasan "Merdivene!" der; oyuncu merdivenin dibine geçer ve W ile tırmanır. Tırmanırken surdan
## taş atılır: taş gelirken durursan (W'yi bırak) önünden geçer; tırmanmaya devam edersen başına iner (−30 can).
## Tepede sur yolunda iki Cenevizli, ardından burçtan inen üç savunucu (aynı anda ikisi).
## Hasan bir yeniçeri tüfeği uzatır: hendeği dolduran toprağın üstünden, merdivenin tepesindeki dört savunucuya.
## Savunucular mazgal aralarında görünüp siperin ardına çöker; görünürken vurulmalı.
func _gun_wall() -> void:
	var y := sur.dis_yol_y()
	var zp := 15.25 if sur.eski_mi else sur.dis_yol_on_z()
	var peek: Array = []
	# Gediğin kırık kenar kuşağı (x < 6,5) ve x 16'daki kule dışında (eskiden biri kırık kenarın üstünde, biri kulenin içindeydi)
	var xs := [7.4, 9.0, 10.8, 12.5]
	for i in 4:
		var px := LandWalls.walk_x(xs[i]) if sur.eski_mi else _mazgal_x(xs[i])
		peek.append({"coat": [Color("7a2a24"), Color("5a6a7a"), Color("8a8e96"), Color("6a5a3a")][i], "hat": "helm",
			"pos": Vector3(px, y, zp), "face": Vector3(px, y, 40.0 + OO.z), "phase": i * 0.9})
	var cb := AABB(Vector3(CLIMB_X - 32.0, LandWalls.OUTER_H - 1.5, LandWalls.INNER_Z0 - 3.0), Vector3(64.0, 11.5, 25.0))
	if not sur.eski_mi:
		cb = AABB(Vector3(CLIMB_X - 32.0, y - 1.5, sur.romanos()["ic_z0"] - 3.0), Vector3(64.0, 11.5, sur.dis_sur_z1() + 3.0 - (float(sur.romanos()["ic_z0"]) - 3.0)))
	var atis := {"peek": peek, "mesale": true, "limit": 28.0,
		"crowd_box": cb,
		"objective": tr("UI_OBJ26O_GUN_K") % 4, "look": Vector3(CLIMB_X, y + 1.2, sur.dis_yol_z() if not sur.eski_mi else 15.3),
		"son_soz": func(isabet: int) -> void: await hud.say_chain([["SPK_TOLGA", "D26O_T_GUN_GOOD" if isabet >= 2 else "D26O_T_GUN_BAD"]])}
	# Su içen Hasan mevziye koşar, Tolga peşinden; sözler yolda söylenir (10 sn yerinde donuk dinleniyordu), tüfek orada verilir
	var mevzi := _ova(Vector3(CLIMB_X - 1.0, 0.05, 44.0))
	var sura := Vector3(CLIMB_X, y + 1.2, sur.dis_yol_z() if not sur.eski_mi else 15.3)
	hud.say_chain([["SPK_HASAN", "D26O_H_02"], ["SPK_TOLGA", "D26O_T_03"]])
	get_tree().create_timer(0.1 if GameState.autotest else 3.2, false).timeout.connect(func(): _mevziye(mevzi + Vector3(-1.6, 0, -0.9), sura))
	atis["hazir"] = await GunRange.hazirla(self, player, atis)
	if GameState.autotest:
		while hud.chain_busy():
			await get_tree().process_frame
		player.global_position = mevzi
	else:
		player.frozen = false
		hud.set_objective(tr("UI_OBJ26O_MEVZI"), mevzi + Vector3(0, 1.2, 0))
		# Mevziye oyuncu kendi gelir, süresi yok; oyalanana Hasan seslenir (25 sn sonra yanına ışınlanıyordu)
		var mt := 0.0
		while hud.chain_busy() or Vector2(player.global_position.x - mevzi.x, player.global_position.z - mevzi.z).length() > 1.8:
			await get_tree().process_frame
			if get_tree().paused:
				continue
			mt += get_process_delta_time()
			if mt > 14.0 and not hud.chain_busy():
				mt = 0.0
				IsDurumu.seslen([hasan], player)
	player.frozen = true
	hud.set_objective("")
	hasan.set_activity("stand")      # ayakta, sur tarafında: tüfek gözün önünde elden ele geçer (çömelikken başının üstünde kalıyordu)
	hasan.face_toward(player.global_position)
	player.face(hasan.global_position + Vector3(0, 1.45, 0))
	var tufek := Handover.tufek_goster(hasan)
	await hud.say("SPK_HASAN", "D26O_H_GUN")
	await Handover.hand_rifle(self, player, hasan, tufek)      # "Al şunu": Hasan yanında, uzatır (6 m öteden veriyordu)
	hasan.face_toward(sura)
	hasan.set_activity("crouch")
	player.face(sura)
	var res: Dictionary = await GunRange.run(self, hud, player, atis)
	gun_shots = res["shots"]
	gun_hits = res["hits"]
	_gun_missed = res["missed"]
	stone_budget = maxi(1, 4 - gun_hits)
	hasan.set_activity("stand")


func _wall_climb() -> void:
	hud.say_chain([["SPK_HASAN", "D26O_H_LADDER"]])      # koşarken duyulur
	climb_ladder.visible = true
	_ekip_kur()
	await _merdivene_kos()
	Audio.step_surface = "stone"
	player.face(climb_ladder.point_at(4.0))
	# Ok altındayken merdivenin dibinde 12 sn donuk dinlenmez: tırmanırken duyulur
	var soz: Array = [["SPK_TOLGA", "D26O_T_CLIMB"]]
	if Mentor.current() == "hizir":
		soz.append(["SPK_AZAP", "D26O_HZ_CLIMB"])    # talimin öğüdü tırmanmadan önce (sur yolunda, tırmanıştan sonra geliyordu)
	soz += _turgut_at_ladder()
	while hud.chain_busy():
		await get_tree().process_frame
	hud.say_chain(soz)
	hud.set_objective(tr("UI_OBJ26O_CLIMB"), climb_ladder.point_at(climb_ladder.height))
	# Merdivenin başındaki kazan (x 8,6): yarı yolda devrilir
	oil = OilHazard.make(self, fight, fight.cauldrons[2], climb_ladder, player, hud)
	player.frozen = false
	var hz := 1.0
	var t := 0.0
	var yedek := false          # bot 40 sn'de çıkamazsa tek sefer tepeye konur
	var ustte := 0.0            # merdivenden çıkıp sur yolunun üstünde (korkuluk eşiği, diş) duruş süresi
	while not _tirmandi():
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		var dt := get_process_delta_time()
		t += dt
		# Merdivenden düşüp uzaklaşan (hendeğe, ovaya) ya da kaybolan: işaret merdiveni gösterir; çok uzaksa dibine
		if player.ladder == null and not player.frozen and player.is_on_floor():
			var off := Vector2(player.global_position.x - CLIMB_X, player.global_position.z - climb_ladder.global_position.z).length()
			if off > 30.0 or player.global_position.y < (-4.0 if sur.eski_mi else sur.hendek_dip_y() - 1.0):
				await hud.fade_to(1.0, 0.3)
				player.global_position = climb_ladder.global_position + Vector3(0, 0.05, 1.0)
				player.face(climb_ladder.point_at(2.5))
				await hud.fade_to(0.0, 0.3)
		# Sur yolunun üstünde (korkuluk eşiği, diş tepesi) yerde duran: 1,5 sn içinde kendisi inmezse bir kez merdivenin
		# sur yolu çıkışına konur (gerçek oyuncu dişe çıkıp orada dikilebilir; her çıkış biçimi biter, döngü takılmaz)
		if not sur.eski_mi and _sur_ustunde():
			ustte += dt
			if ustte > 1.5:
				print("CLIMB ustten at=%s" % player.global_position.snapped(Vector3.ONE * 0.1))
				_t8d_ustten += 1
				player.global_position = climb_ladder.top_exit()
				player.velocity = Vector3.ZERO
				ustte = 0.0
		else:
			ustte = 0.0
		if player.ladder == climb_ladder and not _stone_falling and player._ladder_t > climb_ladder.height * 0.4:
			oil.trigger()
		if player.ladder == climb_ladder and not oil.active:
			hz -= dt
			if hz <= 0.0:
				hz = randf_range(1.4, 2.0)
				_drop_stone()
		if GameState.autotest:
			if _t8d_sonda != "" and player.ladder == null and not _t8d_kondu and player.global_position.y > sur.dis_yol_y() - 0.3:
				_t8d_koy()
			if _t8d_kondu and _t8d_sonda == "dis_in":
				# gerçek oyuncu: dişin üstünden sur içine doğru yürür, sur yoluna atlar
				player.face(player.global_position + Vector3(0, 1.5, -4.0))
				Input.action_press("move_forward")
			elif player.ladder == null and player.global_position.y > sur.dis_yol_y() - 0.3:
				# Tepede: merdivene geri bakıp yürümez (eskiden tepeye bakıp merdivene geri dönüyordu)
				Input.action_release("move_forward")
			else:
				# Bot: taş düşerken durur, sonra tırmanır (kaçınma ritmi gerçekten denenir)
				if _stone_falling or oil.active:
					Input.action_release("move_forward")
				else:
					Input.action_press("move_forward")
				player.face(climb_ladder.point_at(clampf(player._ladder_t + 2.0, 0.0, climb_ladder.height)))
			if t > 40.0 and not yedek:
				yedek = true
				print("CLIMB yedek t=%.1f at=%s lad=%s" % [t, player.global_position.snapped(Vector3.ONE * 0.1), player.ladder != null])
				player.ladder = null
				player.velocity = Vector3.ZERO
				player.global_position = climb_ladder.top_exit()
	if GameState.autotest:
		Input.action_release("move_forward")
		if _t8d_sonda != "":
			print("T8D sonda=%s kondu=%s ustten=%d bitti_t=%.1f at=%s" % [_t8d_sonda, _t8d_kondu, _t8d_ustten, t,
				player.global_position.snapped(Vector3.ONE * 0.01)])
	hud.set_qte("")
	hud.set_objective("")
	# Hasan sur yolunda, Tolga'nın yanında (sırtını ona verecek): "Arkadan daha da geliyorlar!" görünmez birinden
	# gelmesin (eskiden hasan.visible=false idi; yenilgide "Hasan çoktan yukarıda" diyordu)
	# (sur yolunun zemininde, iç korkuluk yanında: korkuluğun dışında, 1,5 m havada, elleri kavuşuk duruyordu)
	_okcular_cekil()
	_hasan_yukari()
	player.frozen = true
	climbed = player.global_position.y > sur.dis_yol_y() - 0.3 and player.global_position.z < sur.dis_sur_z1()
	_ihlal.enabled = false
	if GameState.autotest:
		print("CLIMB t=%.1f stones=%d hits=%d at=%s" % [t, stones, stone_hits, player.global_position.snapped(Vector3.ONE * 0.1)])
	# Sur yolu: oyuncunun iki yanı; Cenevizliler kuleden (doğudan) iner
	var y := sur.dis_yol_y()
	var zc := sur.dis_yol_z()
	# (yeni sette ikincisi korkuluktan uzak, sur yolunun iç yarısında: zc + 0,4 dış korkuluğun içine değiyordu)
	var east := [Vector3(CLIMB_X + 3.8, y, zc), Vector3(CLIMB_X + 2.6, y, zc + (0.4 if sur.eski_mi else -0.3))]
	var specs := []
	for k in 2:
		specs.append({"pos": east[k], "blade": "spathion", "shield": true,
			"name": "SPK_GENOESE", "look": {"coat": Color("8a8e96"), "pants": Color("3a2a22"), "hat": "helm",
			"mustache": true, "beard": k == 0}})
	player.face(east[0] + Vector3(0, 1.5, 0))
	# "Gedikten çıktılar!": dalganın üçüncüsü (rally_foes) gedik yanından, Hasan'ın üstüne gelir (üçü de kuleden geliyordu)
	var gedikten: Soldier = null
	if not sur.eski_mi:
		gedikten = Soldier.new(Color("8a8e96"), "stand", "helm")
		gedikten.set_meta("no_talk", true)
		gedikten.position = Vector3(CLIMB_X - 4.4, y, sur.dis_yol_ic_z() + 0.3)
		add_child(gedikten)
		gedikten.equip("sword_shield", Color("7a2a24"))
		gedikten.face_toward(Vector3(CLIMB_X, y, zc))
	while hud.chain_busy():
		await get_tree().process_frame
	# "Kuleden iki Cenevizli iniyor" biter, Hasan'ın "yerdeki kılıcı al" sözüyle kılıcın işareti birlikte çıkar (kılıç çoktan
	# alınmışken "al" deniyordu)
	player.frozen = false
	await _zincir([["SPK_TOLGA", "D26O_T_WALL"]])
	await _kilic_al(Vector3(CLIMB_X + 0.9, y, zc - 0.35))
	player.frozen = false
	var more := _foe_specs(3 + (1 if _gun_missed >= 2 else 0), "defender", east)
	# Gedik ağzında bir tüfekçi: nişan alınca yer değiştir ya da siper al
	# Yenilgi testinde bot ~5 sn'de düşer (iki rakip artık iç içe girip birbirini kapatmıyor): tüfekçi daha önce ateş etsin
	var first := 3.5 if GameState.autotest and GameState.autotest_variant.ends_with("lose") else 6.0
	# Eski: x 16'daki kulenin tepesinde (atış çizgisi sur yolunun dışından). Yeni sette o aralıkta kule yok (kule x 35,4);
	# sur yolunda koyunca atış sur yolu boyunca geliyordu, bot yana kaçamıyordu (nophoto: gunner 0/2): peribolosun öbür
	# yanında, iç surun yolunda (çizgi sur yoluna dik)
	var gpos := Vector3(14.4, LandWalls.OUTER_H + 3.0, LandWalls.OUTER_Z1 - 0.6) if sur.eski_mi \
		else Vector3(CLIMB_X + 4.0, sur.ic_yol_y(), sur.ic_yol_z())
	var gn := Gunner.spawn(self, gpos, player, hud, first)
	# Arkadan azaplar aynı merdivenden çıkıp yanına atlar; sur yolundaki nöbetçi de kılıca davranır
	var al := _ally_ladder(climb_ladder)
	# Talimin hocası Hızır (41o) 37o'da kurtarıldıysa arkadan aynı merdivenle çıkan azaplardan biri odur
	var w1 := {"specs": specs, "max_active": 2, "skill": 0.45, "limit": 60.0, "allies": 2, "ally_ladder": al, "rally_foes": 1, "katinda": true}
	w1["intro"] = func(): _hasan_dovus()
	hucum.carp()
	# Sur yolundan düşen dayalı merdivenden geri çıkar (sancak dikilene dek)
	_kat_yolu = preload("res://scripts/level/kat_yolu.gd").kur(self, player, hud, {"y": y, "yazi": tr("UI_OBJ26_CLIMB"), "hedef": climb_ladder.point_at(climb_ladder.height) + Vector3(0, 1.0, 0)})
	var r: Dictionary = await WaveRunner.run(self, hud, player, [
		w1,
		{"specs": more, "max_active": 2, "skill": 0.45, "limit": 60.0, "allies": 2, "ally_ladder": al, "katinda": true,
		"intro": func(): hud.bark("SPK_HASAN", "D26O_H_MORE", 3.5)}], "kilij")
	await gn.settle_test()
	gunner_shots += gn.shots
	gunner_dodged += gn.dodged
	gn.stop()
	_duel_won = r["won"]
	if is_instance_valid(gedikten) and gedikten.visible:
		gedikten.queue_free()
	player.frozen = true
	await _hasan_birak()
	if not _duel_won:      # "Hasan çoktan yukarıda": gerçekten kulenin tepesinde
		hasan.global_position = _direk_yeri()
	player.frozen = not _duel_won
	var son: Array = [["SPK_TOLGA", "D26O_T_DUEL" if _duel_won else "D26O_T_LOST"]]
	if Mentor.current() == "hizir" and _duel_won:
		son.append(["SPK_AZAP", "D26O_HZ_TOP"])
	await _zincir(son)
	player.frozen = true


var _kat_yolu: Node


## Surdan atılan taş: oyuncunun 1,1 m üstüne iner. Yere inerken oyuncu o yükseklikteyse başına gelir.
func _turgut_at_ladder() -> Array:
	var o := Siege.outcome(37)
	if o == "":
		return []
	turgut = Person.new({"coat": Color("b3262d"), "pants": Color("e8e0d0"), "hat": "bork", "mustache": true, "beard": true,
		"skin": Color("c89070")})
	turgut.set_meta("spk", "SPK_AZAPBASI")
	add_child(turgut)
	var foot := climb_ladder.global_position
	turgut.global_position = Person.clear_spot(get_tree(), Vector3(foot.x + 1.5, foot.y, foot.z + 1.3), turgut, 0.5,
		player.camera.global_position)
	turgut.look_target = player
	turgut.set_meta("afar", true)      # merdivenin dibinden, tırmanana bağırır
	if o == "37O.1":
		_turgut_help = true
		stone_budget = maxi(1, stone_budget - 1)
		for a in _ekip:
			BattleExtras.kalkan_kaldir(a)      # "kalkanlar yukarı!"
		turgut.emote("nod")
		return [["SPK_AZAPBASI", "D26O_AB_LADDER_OK"]]
	return [["SPK_AZAPBASI", "D26O_AB_LADDER_BAD"]]


func _drop_stone() -> void:
	var l := climb_ladder
	if player._ladder_t + 1.1 > l.height - 0.3 or stones >= stone_budget:
		return
	stones += 1
	_stone_falling = true
	hud.set_qte(tr("UI_QTE26O_STONE"))
	# Taşı surda duran savunucu atar: önce başının üstüne kaldırır (görülür uyarı), sonra bırakır
	var atan: Soldier = _surdaki[0] if not _surdaki.is_empty() and is_instance_valid(_surdaki[0]) else null
	var top := l.point_at(l.height) + l.front_dir() * 0.5 + Vector3(0, 1.2, 0)
	if atan:
		top = atan.global_position + Vector3(0, 1.95, 0.25)
		if atan.rig:
			atan.rig.activity = "throw_up"
	var stone := EsyaModel.tas(self, 0.24, top)
	# KARAR: tepki payı 0,30 sn. Sayılan yükseklik uyarıdan 0,30 sn sonrakidir
	await get_tree().create_timer(0.3, false).timeout
	if atan and is_instance_valid(atan) and atan.rig:
		atan.rig.activity = "throw_down"
	Audio.sfx("whoosh_fly", -6.0, 0.7)
	var t0: float = player._ladder_t
	# Taş tırmananın önüne iner; koşarak altından geçilmez (Shift'e basılı tutmak durmak kadar güvenliydi)
	var tw := stone.create_tween()
	tw.tween_method(func(k: float) -> void:
		var at := l.point_at(clampf(maxf(t0, player._ladder_t) + 1.1, 0.0, l.height)) + l.front_dir() * 0.4
		stone.global_position = Vector3(lerpf(top.x, at.x, k), lerpf(top.y, at.y, k * k), lerpf(top.z, at.z, minf(1.0, k * 1.6))), 0.0, 1.0, 0.8)
	await tw.finished
	if atan and is_instance_valid(atan) and atan.rig:
		atan.rig.activity = "stand"
	var vurdu := player.ladder == l and player._ladder_t - t0 > 0.35
	if is_instance_valid(stone) and vurdu:
		stone_hits += 1
		player.hurt(30.0, top)
		Audio.sfx("tas", -6.5, 1.04)
	_stone_falling = false
	hud.set_qte("")
	if is_instance_valid(stone):
		var tw2 := stone.create_tween()
		tw2.tween_property(stone, "global_position", l.global_position + l.front_dir() * 1.4 + Vector3(0.9, 0.2, 0), 0.5).set_ease(Tween.EASE_IN)      # yanından düşer
		tw2.tween_callback(stone.queue_free)


## Direğin yaslandığı yan: merdivenden gelene uzak olan korkuluk
func _sancak_yon() -> float:
	return signf(BANNER_TOWER.x - CLIMB_X)


## Direk dibinin çevresinde döner: 0 dik, + korkuluğa doğru yatık
func _sancak_egim(derece: float) -> void:
	banner.position = BANNER_TOWER
	banner.rotation = Vector3(0, 0, -deg_to_rad(derece) * _sancak_yon())


## Direğe yaslıyken Hasan'ın durduğu yer
func _direk_yeri() -> Vector3:
	var h: Vector2 = SANCAK["h_yasli"]
	var x := sin(deg_to_rad(SANCAK["yasli"])) * (h.x + h.y) * 0.5 - float(SANCAK["h_yan"])
	return BANNER_TOWER + Vector3(x * _sancak_yon(), 0, -float(SANCAK["h_uzak"]))


## Hasan direğin öbür yanında, iki eliyle sarar; eğim değiştikçe elinin altındaki yerle birlikte yürür. el: dipten uzaklıklar (alt, üst)
func _hasan_direkte(el: Vector2) -> void:
	if not is_instance_valid(hasan):
		return
	_hasan_el[0] = Vector3(0, el.x, 0)
	_hasan_el[1] = Vector3(0, el.y, 0)
	var m := banner.to_global(Vector3(0, (el.x + el.y) * 0.5, 0))
	var x0 := hasan.global_position.x
	hasan.global_position = Vector3(m.x - _sancak_yon() * float(SANCAK["h_yan"]), BANNER_TOWER.y, BANNER_TOWER.z - float(SANCAK["h_uzak"]))
	hasan.rotation.y = atan2(m.x - hasan.global_position.x, m.z - hasan.global_position.z)
	# Elleri dolu kişinin bacağını rig oynatmaz (kilit): yana küçük adımlar, yoksa donuk bacakla kayıyordu
	var yol := hasan.global_position.x - x0
	var rg: Rig = hasan.rig
	if not hasan.has_meta("grip_tw") or rg == null or rg.leg_l == null or rg.leg_r == null or absf(yol) > 0.3:
		return
	_hasan_adim += absf(yol) / YAN_ADIM * PI
	var ev := sin(_hasan_adim)
	for b: Array in [[rg.leg_l, rg.knee_l, maxf(ev, 0.0)], [rg.leg_r, rg.knee_r, maxf(-ev, 0.0)]]:
		(b[0] as Node3D).rotation = Vector3(-0.14 * float(b[2]), 0.0, 0.12 * float(b[2]) * signf(yol))
		if b[1] != null:
			(b[1] as Node3D).rotation.x = 0.3 * float(b[2])


## Tolga direğin karşısına geçer, elleri direkle birlikte gider, bakışı ellerini izler. Dönüş: yerinde mi
func _tolga_direkte(dt: float) -> bool:
	var m := banner.to_global(Vector3(0, (float(SANCAK["alt"]) + float(SANCAK["ust"])) * 0.5, 0))
	var yer := Vector3(m.x, BANNER_TOWER.y, BANNER_TOWER.z + float(SANCAK["uzak"]))
	player.frozen = true
	player.velocity = Vector3.ZERO
	player.global_position = player.global_position.move_toward(yer, float(SANCAK["hiz"]) * dt)
	_yumusak_bak(m + Vector3(0, float(SANCAK["bak"]), 0), dt)
	return player.global_position.distance_to(yer) < 0.08


func _yumusak_bak(p: Vector3, dt: float) -> void:
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	player.face(p)
	var w := 1.0 - exp(-8.0 * dt)
	player.rotation.y = lerp_angle(y0, player.rotation.y, w)
	player.camera.rotation.x = lerpf(x0, player.camera.rotation.x, w)


func _direk_tut(on: bool) -> void:
	if on == _direkte:
		return
	_direkte = on
	if on:      # direk yatarken üstte kalan yandaki el yukarıyı tutar; ikisi de direğin yerelinde: birlikte kalkar
		var alt := Vector3(0, SANCAK["alt"], 0)
		var ust := Vector3(0, SANCAK["ust"], 0)
		var sagda := _sancak_yon() > 0.0
		player.hold_both(alt if sagda else ust, ust if sagda else alt, banner, Vector3.UP, Vector3.UP, SANCAK["r"])
	else:
		player.release_both()


## Sancak: Hasan burçta yaslı direği kaldırır; Tolga yakında E'yi basılı tutup yardım eder (ilerleme çubuğu).
## (Direk döşemenin içinden yukarı kayıyordu: çubuk üçte ikiye gelene dek tutulacak yerde direk yoktu, iki el boşluğu tutuyordu.)
func _raise_banner() -> void:
	var direk := _direk_yeri()
	hasan.visible = true
	_sancak_egim(SANCAK["yasli"])
	banner.visible = true
	# Kazandıysa Hasan sur yolundan kuleye koşar, Tolga peşinden gider (kuleye ışınlanıyor, E sur dibinden de yetiyordu)
	if _duel_won and not GameState.autotest and not sur.eski_mi:
		await _kuleye(direk)
		await get_tree().create_timer(0.4, false).timeout      # Hasan durur, bacakları toplanır (koşu adımında donuyordu)
	hasan.global_position = direk
	# Dövüşten sonra yerine dönen nöbetçi (ya da geri çekilmekte olan rakip) oyuncunun dibinde, Hasan'la arasında
	# kalabiliyordu (yenilgide görüldü): görüş çizgisindeki ayaktakiler sur yolundan çekilmiş olur (Bölüm 30'daki gibi)
	var eye := player.camera.global_position
	var head := hasan.global_position + Vector3(0, 1.6, 0)
	for d in find_children("*", "Duelist", true, false):
		var n := d as Node3D
		if not n.visible or n.global_position.distance_to(player.global_position) > 8.0:
			continue
		for h: float in [1.0, 1.6]:
			var c := n.global_position + Vector3(0, h, 0)
			if Geometry3D.get_closest_point_to_segment(c, eye, head).distance_to(c) < 0.75:
				n.visible = false
				break
	# Hasan yaslı direği alır, elleri dibe doğru kayarak doğrultur (sözünü söylerken)
	_hasan_adim = 0.0
	_hasan_direkte(SANCAK["h_yasli"])
	Stage.grip_hold(hasan, banner, _hasan_el, -1.0, 0.0, {"eksen": Vector3.UP, "r": SANCAK["r"], "bak": player})
	var kaldir := create_tween()
	kaldir.tween_method(func(q: float) -> void:
		_sancak_egim(lerpf(SANCAK["yasli"], SANCAK["kalkik"], q))
		_hasan_direkte((SANCAK["h_yasli"] as Vector2).lerp(SANCAK["h_kalkik"], q)), 0.0, 1.0, SANCAK["kaldir_sn"])
	# Düello kaybedildiyse Hasan direği tek başına diker, Tolga izler (yenilgide de "Direği tut" deniyordu)
	var helps := _duel_won
	if helps:
		await hud.say("SPK_HASAN", "D26O_H_RAISE")
	if kaldir.is_running():
		await kaldir.finished
	if helps:
		hud.set_objective(tr("UI_OBJ26O_RAISE"), BANNER_TOWER + Vector3(0, 1.0, 0))
		player.frozen = false
	_sancak_k = 0.0
	var geliyor := false
	var elde := 0.0      # eller direği saralı geçen süre: parmaklar kapanmadan direk kalkmaz
	while _sancak_k < 1.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		var p := player.global_position
		var near := Vector2(p.x - BANNER_TOWER.x, p.z - BANNER_TOWER.z).length() < 3.0 and absf(p.y - BANNER_TOWER.y) < 1.5
		if helps and not GameState.autotest:
			if near and Input.is_action_pressed("interact"):
				geliyor = true
				if _tolga_direkte(dt) or _direkte:
					_direk_tut(true)
					elde += dt
			elif geliyor:      # bırakınca Hasan direği olduğu yerde tutar
				geliyor = false
				elde = 0.0
				_direk_tut(false)
				player.frozen = false
			_dusen_geri()
		if GameState.autotest or not helps or elde > 0.35:
			_sancak_k = minf(1.0, _sancak_k + dt / (2.5 if helps else 4.0))
		if helps:
			hud.set_chase(GameState.pad_text(tr("UI_OBJ26O_RAISE")), _sancak_k, false, false)
		_sancak_egim(lerpf(SANCAK["kalkik"], SANCAK["son"], _sancak_k))
		_hasan_direkte(SANCAK["h_kalkik"])
	hud.set_chase("", 0.0)
	hud.set_objective("")
	player.frozen = true


## Son yüklenme: direk dikilir, eller o an direktedir; sonra ikisi birer adım çekilir, Tolga başını kaldırıp sancağa bakar
func _sancak_dik() -> void:
	var up := create_tween()
	up.tween_method(func(a: float) -> void:
		_sancak_egim(a)
		if _direkte:
			_tolga_direkte(get_process_delta_time())
			player.tutan_el()      # tween kare sonunda yürür: eller aynı karede direkle gider
		_hasan_direkte(SANCAK["h_kalkik"]), SANCAK["son"], 0.0, 1.4).set_trans(Tween.TRANS_SINE)
	await up.finished
	var tuttu := _direkte
	_direk_tut(false)
	Stage.grip_release(hasan)
	var yon := _sancak_yon()
	var ac := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	ac.tween_property(hasan, "global_position", BANNER_TOWER + Vector3(yon * 0.65, 0, -0.55), 0.9)
	if not tuttu:
		return
	var p0 := player.global_position
	ac.parallel().tween_method(func(q: float) -> void:
		player.global_position = p0.lerp(BANNER_TOWER + Vector3(-yon * 0.6, 0, 1.3), q)
		_yumusak_bak(BANNER_TOWER + Vector3(0, 2.7, 0), get_process_delta_time() * 0.6), 0.0, 1.0, 0.9)
	await ac.finished


## Hasan sur yolundan kulenin basamaklarına, oradan direğin dibine koşar; oyuncu yanına varınca döner. Surdan düşen
## merdivenin tepesine konur.
func _kuleye(direk: Vector3) -> void:
	hud.set_objective(tr("UI_OBJ26O_TOWER"), BANNER_TOWER + Vector3(0, 1.6, 0))
	player.frozen = false
	var yon := signf(BANNER_TOWER.x - CLIMB_X)
	var vardi := [false]      # oyuncu önden koşarsa Hasan'ı bekler: koşusu sürerken direğin başına konunca yarı yola geri dönüyordu
	var kos := func() -> void:
		await _kos(hasan, [Vector3(BANNER_TOWER.x - yon * 10.2, 0, sur.dis_yol_z()), Vector3(BANNER_TOWER.x - yon * 2.4, 0, sur.dis_yol_z()), direk], 3.8, Vector3(direk.x + yon * float(SANCAK["h_yan"]), direk.y, BANNER_TOWER.z))
		vardi[0] = true
	kos.call()
	var t := 0.0
	while t < 60.0:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		_dusen_geri()
		var p := player.global_position
		if vardi[0] and Vector2(p.x - BANNER_TOWER.x, p.z - BANNER_TOWER.z).length() < 4.5 and absf(p.y - BANNER_TOWER.y) < 1.8:
			break
	player.frozen = true
	hud.set_objective("")


## Surdan aşağı düşen (hendeğe, sur dibine): merdivenin tepesine geri konur, kilitlenmez
func _dusen_geri() -> void:
	if not sur.eski_mi and player.is_on_floor() and player.global_position.y < sur.dis_yol_y() - 3.0:
		player.global_position = climb_ladder.top_exit()
		player.velocity = Vector3.ZERO
		player.face(BANNER_TOWER + Vector3(0, 1.6, 0))


# ================================================================ merdivene koşu

var _surdaki: Array = []           # tüfekten kurtulan savunucular: koşarken ok, tırmanırken taş atar
var _o_nisancilar: Array = []
var _ekip: Array[Person] = []      # merdivenin başını tutan azaplar (Turgut'un bölüğü, Hızır)
var _hucum_m: Array[Ladder] = []   # getirdiğin merdivenler, sura dayalı
var _kiyi: Array = []              # surdaki iki okçu, nişancıları ve bölüklerin tepkisi
var _kilic_alindi := false


## Zemin (dolgu, teras, sur yolu, kule basamağı): görünen katı, yoksa setin formülü
func _zemin_o(x: float, z: float) -> float:
	var y := Assault.ground_y(x, z)
	if z > sur.dis_sur_z0() - 0.5 and z < sur.dis_sur_z1() and not sur.eski_mi:
		y = maxf(y, sur.dis_yol_y())
		if absf(x - BANNER_TOWER.x) < 4.5:
			y = BANNER_TOWER.y
	var g := _visible_floor(Vector3(x, y + 0.6, z))
	return y if is_nan(g) else g


## Kişi verilen noktalardan sırayla koşar, ayağı zemine basar; sonunda bak'a döner
func _kos(kim: Node3D, yol: Array, hiz: float, bak := Vector3.INF) -> void:
	for i in yol.size():
		if not is_instance_valid(kim) or not kim.is_inside_tree():
			return
		await Stage.walk_on_ground(kim, yol[i], _zemin_o, hiz, bak if i == yol.size() - 1 else Vector3.INF)


func _mevziye(yer: Vector3, bak: Vector3) -> void:
	await _kos(hasan, [yer], 2.4, bak)
	if phase == "o3":
		hasan.set_activity("crouch")


## Getirilen üç merdiven şafakta sura dayalıdır (kıyıda yatıp kalıyorlardı): bölükler bunlardan tırmanacak
func _boluk_merdivenleri() -> void:
	if sur.eski_mi:
		return
	for i in ladders.size():
		(ladders[i] as Node3D).visible = false
		var dm := sur.merdiven_dayama(_mazgal_x([15.0, 20.0, 25.0][i]))
		var ay: Vector3 = dm["ayak"]
		var tp: Vector3 = dm["tepe"]
		var boy := ay.distance_to(tp)
		var l := Ladder.new(boy, rad_to_deg(asin((ay.z - tp.z) / boy)), Color("6a4a2c"))
		l.position = ay
		add_child(l)
		l.remove_from_group("ladder")      # oyuncunun merdiveni tek: bunlar bölüklerin
		_hucum_m.append(l)


## Merdivenin dibinde kalkan tutan azaplar: Turgut varsa bölüğü (37O.2'de tek kişi kalmış), Hızır yanımızdaysa o
func _ekip_kur() -> void:
	var o := Siege.outcome(37)
	var n := 3 if o == "37O.1" else (1 if o != "" else 2)
	var foot := climb_ladder.global_position
	for i in n:
		var p := Person.new({"coat": [Color("8a6a4a"), Color("6a4a3a"), Color("7a5a3a")][i], "pants": Color("5a4a3a"), "hat": "turban",
			"mustache": true, "beard": i == 1})
		p.set_meta("no_talk", true)
		p.set_meta("no_rally", true)
		if i == 0 and Mentor.current() == "hizir":
			p.set_meta("spk", "SPK_AZAP")
		add_child(p)
		p.global_position = Person.clear_spot(get_tree(), foot + [Vector3(-1.5, 0, 0.7), Vector3(-1.9, 0, 2.1), Vector3(2.6, 0, 0.4)][i], p, 0.5)
		p.global_position.y = _zemin_o(p.global_position.x, p.global_position.z)
		p.face_toward(Vector3(p.global_position.x, foot.y + 1.5, foot.z - 6.0))
		BattleExtras.arm_shield(p, Color("7a5a34"), true)
		if o != "37O.1":
			BattleExtras.kalkan_kaldir(p)
		_ekip.append(p)


## Hasan "Merdivene!" deyince kararmaz: hendek dolgusunun üstünden sur dibine oyuncu koşar; Hasan önden, bölükler iki
## yandan koşar. Tüfekle düşüremediğin savunucular mazgaldan nişan alıp ok atar (en az biri kalır).
func _merdivene_kos() -> void:
	var dip := climb_ladder.global_position + Vector3(0, 0.05, 1.0)
	if is_instance_valid(_ditch_bar):
		_ditch_bar.queue_free()
	_surdakileri_kur()
	var hz: float = 0.0 if sur.eski_mi else sur.hendek_z0()
	if GameState.autotest or sur.eski_mi:
		hasan.global_position = dip + Vector3(-1.0, 0, 1.6)
		player.global_position = dip
		player.face(climb_ladder.point_at(2.5))
		return
	var dostlar: Array = []
	for i in squads.size():
		for k in 3:
			var s: Soldier = squads[i][k]
			dostlar.append(s)
			_bolugu_kostur(s, i, k)
	for i in _surdaki.size():
		_o_nisancilar.append(Nisanci.tak(_surdaki[i], player, {"silah": "yay", "dost": dostlar, "pay": 0.45, "hasar": 9.0, "yurur": false,
			"bekle": Vector2(1.6, 3.0)}))
	# Hasan hasır kalkanını Tolga'ya verir (C: başın üstüne): okların altından koşulur; merdivende iki el gerekir, geri alınır
	var kalkan: Node = player.get("kalkan")
	if is_instance_valid(kalkan):
		kalkan.call("ver", "osm")
	_kos(hasan, [Vector3(1.0, 0, sur.hendek_z1() + 1.0), Vector3(1.0, 0, hz - 1.0), Vector3(2.6, 0, hz - 2.8), dip + Vector3(-1.0, 0, 1.6)], 4.2, climb_ladder.point_at(3.0))
	player.frozen = false
	var t := 0.0
	var isaret := -1
	var cagri := 16.0
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		var p := player.global_position
		if Vector2(p.x - dip.x, p.z - dip.z).length() < 2.4 and absf(p.y - dip.y) < 1.5:
			break
		if t > 80.0 and p.y < dip.y - 1.5:      # hendeğin dibinden çıkamayan: aşağıda kısa kararmayla merdivene çekilir
			break
		if t > cagri:      # oyalanana Hasan merdivenin dibinden seslenir (80 sn dolunca oraya ışınlanıyordu)
			cagri = t + 14.0
			IsDurumu.seslen([hasan], player)
		# İşaret önce dolgunun iki ucunu, sonra merdiveni gösterir (düz gidilirse hendeğe inilir)
		var n := 0 if p.z > sur.hendek_z1() + 1.6 else (1 if p.z > hz - 0.6 else 2)
		if n != isaret:
			isaret = n
			hud.set_objective(tr("UI_OBJ26O_KOS"), [Vector3(0, sur.ova_y() + 1.4, sur.hendek_z1() + 0.6), Vector3(1.0, sur.ova_y() + 1.4, hz - 1.6), dip + Vector3(0, 1.6, 0)][n])
	player.frozen = true
	hud.set_objective("")
	if is_instance_valid(kalkan):
		kalkan.call("al")
	for n in _o_nisancilar:
		if is_instance_valid(n):
			n.set("pay", 0.0)      # artık yalnız bölüklere atarlar; oyuncuya taş gelecek
	var p := player.global_position
	if Vector2(p.x - dip.x, p.z - dip.z).length() > 2.6 or absf(p.y - dip.y) > 1.5:
		await hud.fade_to(1.0, 0.4)
		player.global_position = dip
		await hud.fade_to(0.0, 0.4)


## Bölüğün askeri kendi merdivenine koşar: ilk ikisi tırmanır, üçüncüsü dibinde siner
func _bolugu_kostur(s: Soldier, i: int, k: int) -> void:
	var l := _hucum_m[i]
	var yan := (i - 1) * 1.6 + (k - 1) * 0.7
	await get_tree().create_timer(0.3 + i * 0.5 + k * 0.45, false).timeout
	var hz := sur.hendek_z0()
	await _kos(s, [Vector3(yan, 0, sur.hendek_z1() + 1.0), Vector3(yan, 0, hz - 0.8), Vector3(2.4 + absf(yan) * 0.4, 0, hz - 2.6),
		l.global_position + Vector3(-0.9 + k * 0.9, 0, 1.5 + k * 0.5)], randf_range(3.6, 4.3), l.point_at(3.0))
	if not is_instance_valid(s) or phase != "o3":
		return
	if k == 2:
		if s.rig:
			s.rig.activity = "crouch"
		return
	s.set_meta("climber", true)
	var ca: Node = preload("res://scripts/npc/climb_anim.gd").attach(s, l, 0.0, "")
	ca.blend_from(s.global_position, 0.6)
	var tw := s.create_tween()
	tw.tween_method(func(f: float) -> void:
		if is_instance_valid(ca):
			ca.follow_frac(f), 0.0, 0.78 if k == 0 else 0.42, 14.0 if k == 0 else 9.0).set_trans(Tween.TRANS_SINE)


## Tüfekten kurtulan savunucular mazgalda: sayısı düşüremediklerin kadar (en az bir)
func _surdakileri_kur() -> void:
	if sur.eski_mi:
		return
	var yerler: Array[float] = []
	for x: float in [12.6, 14.8, 17.2, 19.4]:
		var m := _mazgal_x(x)
		if absf(m - CLIMB_X) > 1.2 and not yerler.has(m):
			yerler.append(m)
	for i in mini(clampi(_gun_missed, 1, 3), yerler.size()):
		var s := Soldier.new([Color("7a2a24"), Color("5a6a7a"), Color("6a5a3a")][i], "stand", "helm")
		s.set_meta("no_talk", true)
		s.set_meta("no_rally", true)
		s.position = Vector3(yerler[i], sur.dis_yol_y(), sur.dis_yol_on_z())
		add_child(s)
		s.face_toward(Vector3(yerler[i], sur.dis_yol_y(), sur.hendek_z0()))
		_surdaki.append(s)


## Oyuncu sura çıkınca mazgaldakiler kuleye doğru kaçar (sonra oradan "daha da geliyorlar")
func _okcular_cekil() -> void:
	for n in _o_nisancilar:
		if is_instance_valid(n):
			n.call("dur")
	_o_nisancilar.clear()
	for i in _surdaki.size():
		var s: Node3D = _surdaki[i]
		if is_instance_valid(s):
			_kac(s, i * 0.35)
	_surdaki.clear()


func _kac(s: Node3D, gec: float) -> void:
	await get_tree().create_timer(0.2 + gec, false).timeout
	await _kos(s, [Vector3(BANNER_TOWER.x - 10.5, 0, sur.dis_yol_ic_z() + 0.1), Vector3(BANNER_TOWER.x - 2.0, 0, sur.dis_yol_z())], 4.4)
	if is_instance_valid(s):
		s.queue_free()


## Hasan oyuncunun ardından aynı merdivenden çıkar, sur yolunda yanında durur; kazanın iki adamı yere siner
func _hasan_yukari() -> void:
	var y := sur.dis_yol_y()
	if fight and fight.cauldrons.size() > 2:
		for m in fight.cauldrons[2]["men"]:
			if is_instance_valid(m) and m is Person:
				(m as Person).set_activity("crouch")
		# Başındakiler sindi, altına odun atan yok: alev iner, kor kalır (1,4 m ötedeki alev dövüşte kadrajın yarısını örtüyordu)
		var ocak: Node3D = fight.cauldrons[2]["node"]
		for n in ocak.get_children():
			if n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh.mesh == Flame.flame_mesh():
				create_tween().tween_property(n, "scale", Vector3(0.6, 0.3, 0.6), 1.5)
		create_tween().tween_property(fight.cauldrons[2]["light"], "light_energy", 0.7, 1.5)
	hasan.set_activity("stand")
	# Bir adım geride, iç korkulukta: önde dururken yüzü ekranı doldurup gelen Cenevizlileri kapatıyordu. "Sırtımı kolla":
	# dövüş başlayınca yanına geçer
	hasan.global_position = Person.clear_spot(get_tree(), Vector3(CLIMB_X - 1.1, y, sur.dis_yol_ic_z() + 0.15), hasan, 0.55)
	hasan.global_position.y = y
	hasan.visible = true
	_hasan_kilic()
	hasan.equip("shield", Color("b3262d"))
	hasan.face_toward(Vector3(CLIMB_X + 6.0, y, sur.dis_yol_z()))


## Hasan'ın eline kılıç: Person.equip kılıç bilmiyor ("sword_shield" yalnız Soldier'da var), eli boş duruyordu
func _hasan_kilic() -> void:
	var er: Node3D = hasan._elbow_r
	if er == null or er.has_node("Kilic"):
		return
	hasan.set_meta("armed", true)
	var m := Node3D.new()
	m.name = "Kilic"
	m.set_meta("esya_tur", "sword")
	er.add_child(m)
	m.position = Vector3(0, -0.28, 0.02)
	m.rotation_degrees = Vector3(60, 0, 0)
	Blades.kilij(m)


## "Yerdeki kılıcı al": kılıç gerçekten sur yolunda yatar, oyuncu E ile alır (elinde zaten vardı, yerde yoktu)
func _kilic_al(yer: Vector3) -> void:
	var kok := Node3D.new()
	kok.position = yer + Vector3(0, 0.03, 0)
	add_child(kok)
	Blades.yerde(kok, "kilij", yer, -55.0)
	hud.bark("SPK_HASAN", "D26O_H_DUEL", 3.5)
	if GameState.autotest:
		kok.queue_free()
		return
	Props.interactable(kok, "kilic_yer", Vector3(1.2, 0.8, 1.2), Vector3(0, 0.3, 0))
	_kilic_alindi = false
	player.frozen = false
	hud.set_objective(tr("UI_OBJ26O_SWORD"), yer + Vector3(0, 0.3, 0))
	var t := 0.0
	while not _kilic_alindi and t < 7.0:      # rakipler geliyor: almazsa dövüş yine başlar
		await get_tree().process_frame
		if not get_tree().paused:
			t += get_process_delta_time()
	hud.set_objective("")
	hud.set_prompt("")
	kok.queue_free()


## Hasan sırt sırta gerçekten dövüşür (iki dalga boyunca kollarını kavuşturup bakıyordu). Adı olan kişi: bu dövüşte düşmez.
func _hasan_dovus() -> void:
	hasan.set_meta("dovus_spk", "SPK_HASAN")      # dövüşçüsü kendi giysisi ve yüzüyle (Melee)
	hasan.remove_meta("spk")
	var t := 0.0
	while t < 6.0 and is_instance_valid(hasan) and _ayaklanan(hasan) == null:
		await get_tree().process_frame
		if get_tree().paused:      # menüde süre işlemez
			continue
		t += get_process_delta_time()
	if not is_instance_valid(hasan):
		return
	hasan.set_meta("spk", "SPK_HASAN")
	var d := _ayaklanan(hasan)
	if d:
		d.max_hp = 99999.0
		d.hp = d.max_hp


## Dövüş bitince Hasan kendi yerine döner (dövüşçüsü geri koşar, sonra kendisi görünür); dönmezse beklenmez
func _hasan_birak() -> void:
	var t := 0.0
	while t < 3.0 and not hasan.visible:
		await get_tree().process_frame
		if get_tree().paused:      # menüde süre işlemez
			continue
		t += get_process_delta_time()
	var d := _ayaklanan(hasan)
	if not hasan.visible and d:
		hasan.global_position = d.global_position
		d.queue_free()
	hasan.visible = true
	hasan.process_mode = Node.PROCESS_MODE_INHERIT
	hasan.set_meta("spk", "SPK_HASAN")


## ASCI 44: sancak dikilince sözsüz bir an. Hasan direğin dibinde Tolga'ya döner, bakışırlar, başını eğer ve önüne döner
## ("yaz ki bir yeniçeri su içti, sonra gitti"). Yeni replik yok; davul ve kalabalık bir an çekilir.
func _hasan_bakis() -> void:
	if not is_instance_valid(hasan) or not hasan.visible:
		return
	Audio.duck(-14.0, 3.2)
	hasan.face_toward(player.global_position)
	var bas := hasan.global_position + Vector3(0, 1.55, 0)
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	player.face(bas)
	var y1 := player.rotation.y
	var x1 := player.camera.rotation.x
	player.rotation.y = y0
	player.camera.rotation.x = x0
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(func(k: float) -> void:
		player.rotation.y = lerp_angle(y0, y1, k)
		player.camera.rotation.x = lerpf(x0, x1, k), 0.0, 1.0, 0.9)
	await tw.finished      # sancağın geniş açı vuruşu (1,6 sn) bu arada söner
	var f0 := player.camera.fov
	var yk := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	yk.tween_property(player.camera, "fov", f0 * 0.82, 0.9)
	yk.tween_interval(1.1)
	yk.tween_property(player.camera, "fov", f0, 0.7)
	await get_tree().create_timer(0.9, false).timeout
	hasan.emote("nod")
	await yk.finished
	hasan.face_toward(BANNER_TOWER + Vector3(0, 0, -20.0))


## Selamdan sonra kılıcını çeker, sur yolunun öbür ucuna, dumana yürür ("yaz ki bir yeniçeri su içti, sonra gitti"). Düştüğü
## gösterilmez; sancak kalır. "Kaynaklar orada düştüğünü yazar" denirken direğin dibinde sapasağlam duruyordu.
func _hasan_gider() -> void:
	if sur.eski_mi or not is_instance_valid(hasan):
		return
	_hasan_kilic()
	hasan.set_meta("no_yield", true)
	var yon := signf(BANNER_TOWER.x - CLIMB_X)
	var z := sur.dis_yol_z()
	var son := Vector3(BANNER_TOWER.x + yon * 19.0, 0, z)
	Vfx.dust(self, Vector3(BANNER_TOWER.x + yon * 15.0, sur.dis_yol_y() + 1.0, z), 2.2)
	await _kos(hasan, [Vector3(BANNER_TOWER.x + yon * 2.4, 0, z), Vector3(BANNER_TOWER.x + yon * 10.2, 0, z)], 1.7)
	if not is_instance_valid(hasan):
		return
	Vfx.dust(self, Vector3(BANNER_TOWER.x + yon * 15.0, sur.dis_yol_y() + 1.0, z), 2.6)
	await _kos(hasan, [son], 2.4)
	if is_instance_valid(hasan):
		hasan.visible = false


func _o_wave3() -> void:
	phase = "o3"
	await hud.fade_to(1.0, 0.6)
	_dalga_hazirla(_dalga_sayisi(3), 3)
	_tasci_hazirla(3)
	walls.make_dawn(0.01)
	await hud.card([[tr("UI_CH26_DAWN"), 26, Color("f2e6c9")]], 1.8)
	hud.clear_card()
	hasan.visible = true
	player.global_position = hasan.global_position + Vector3(2.0, 0.05, 3.0)
	player.face(hasan.global_position + Vector3(0, 1.5, 0))
	if not is_instance_valid(_empty):
		_empty_bucket()      # "Kâtip! Kova elinde": Tolga'nın eli boştu
	climb_ladder.visible = true
	_kiyi_bitir()
	_boluk_merdivenleri()
	await hud.fade_to(0.0, 0.8)
	_o_wave_start(3)
	await hud._wait_bark_voice(5.0)       # "Son dalga!" Hasan'ın ilk sözüyle kesiliyordu
	# Dün gece (32o) ateş başında ne olduysa Hasan onu hatırlar
	var night := String(GameState.flags.get("hasan_night", ""))
	# Bütün sözler (≈14-25 sn) kova doldurulurken söylenir: şafakta yerinde donuk dinleniyordu
	var safak: Array = []
	safak.append(["SPK_HASAN", {"water": "D26O_H_01_WATER", "leb": "D26O_H_01_LEB", "sit": "D26O_H_01_SIT"}.get(night, "D26O_H_01")])
	# Kule gecesi (22o) nasıl bittiyse Hasan onu hatırlar
	match String(GameState.chapter_outcomes.get(22, "")):
		"22O.1":
			# Son ustayı Hüseyin indirdiyse Hasan onu da anar ("indirdiğin üç marangoz" deniyordu)
			safak.append(["SPK_HASAN", "D26O_H_CREW_HUS" if GameState.flags.get("huseyin_carried", false) else "D26O_H_CREW"])
		"22O.2" when GameState.flags.get("hasan_carried", true):      # "Sırtımda indirdiğim marangoz": indirdiyse
			safak.append(["SPK_HASAN", "D26O_H_BACK"])
	safak.append(["SPK_TOLGA", "D26O_T_02"])
	# Perde II'de Bizans'a yardım ettiyse: gediğin ağzında kendi bandını görür. Bu taraftan onu kimse uyarmaz.
	if Siege.has_claim() and GameState.flags.get("breach_taped", false):
		safak += [["SPK_TOLGA", "D26O_T_TAPE"], ["SPK_NIHAT", "D26O_N_TAPE"]]
	player.frozen = false
	hud.say_chain(safak)
	_update_objective()        # kova boşken "Hasan'a su ver" deniyor, işaret Hasan'da duruyordu: önce su fıçısı
	if GameState.autotest:
		_on_interact("o_water")
		_on_interact("hasan")
	while not hasan_water:
		await get_tree().process_frame
	hud.set_objective("")
	_leave_bucket(hasan)      # Hasan içer, kova ayağının dibinde kalır (kova yok oluyordu)
	while hud.chain_busy():
		await get_tree().process_frame
	# Tırmanmadan önce: Hasan'ın verdiği yeniçeri tüfeğiyle mazgaldaki savunucular (vurulan her biri bir taş eksik)
	await _gun_wall()
	# Merdivenle sura: yukarıdan taş atılır; tepede sur yolunda göğüs göğüse (Cenevizliler sona kadar surdaydı)
	await _wall_climb()
	# Sancak: Hasan burca çıkar, Tolga direği kaldırmasına yardım eder
	player.face(BANNER_TOWER + Vector3(0, 2.0, 0))
	await _raise_banner()
	if is_instance_valid(_kat_yolu):
		_kat_yolu.queue_free()
	Audio.sfx("crowd_gasp", -2.0)
	# Sancak burca dikilir: zaman ağırlaşır, davul ve kalabalığın sesi, müzik bir an kısılır
	Fx.slowmo(0.35, 2.2, 0.6)
	Audio.stinger("banner", -10.0)
	Fx.fov_punch(5.0, 1.6)
	await _sancak_dik()
	await _hasan_bakis()
	_hasan_gider()
	await hud.say("SPK_SOLDIER", "D26O_L_BANNER")
	# Tespit: burçtaki sancak
	var target := Node3D.new()
	banner.add_child(target)
	target.position = Vector3(0, 3.0, 0.9)
	player.frozen = false
	hud.set_objective(tr("UI_OBJ26O_PHOTO"), target.global_position)
	var bcam := TespitCam.new(player, hud, target, "siege26o")
	hud.add_child(bcam)
	bcam.max_dist = 60.0
	bcam.cone_deg = 12.0
	bcam.taken.connect(func(path: String): banner_photo = path)
	bcam.start()
	var t := 0.0
	while not bcam.done and t < (3.0 if GameState.autotest else INF):
		await get_tree().process_frame
		if get_tree().paused:      # duraklatmada sayaç akmaz
			continue
		t += get_process_delta_time()
	bcam.stop()
	banner_done = bcam.done
	player.frozen = true
	hud.set_objective("")
	player.frozen = false      # şehir ayağının altında: son sözleri kuleden bakarak dinler
	if not sur.eski_mi:
		for i in attackers.size():
			_iceri(attackers[i], i)
	await _zincir([["SPK_NIHAT", "D26_N_BANNER"], ["SPK_TOLGA", "D26O_T_BANNER"]])
	# Yeniçeriler gedikten içeri
	# Gedikten sıra sıra girerler: her biri kendi yerine (aynı rastgele noktaya yığılıp iç içe giriyorlardı)
	for i in (attackers.size() if sur.eski_mi else 0):
		var a: Node3D = attackers[i]
		var tw := create_tween()
		var hz := Vector3(-3.0 + (i % 5) * 1.5, 0, LandWalls.OUTER_Z1 + 2.0 + (i / 5) * 1.3)
		tw.tween_property(a, "position", hz, 5.0)
	await _zincir([["SPK_NIHAT", "D26O_N_IN"]])
	player.frozen = true
	await hud.fade_to(1.0, 1.5, Color.WHITE)


## Sancağı gören son dalga kalkar: dolgudan terasa, moloz yamacından gediğin tepesine, oradan iki sur arasına koşar; içeri
## giren peribolosun ucunda gözden çıkar (13 asker dik duruşta surun önüne kayıyor, kimse içeri girmiyordu)
func _iceri(a: Node3D, i: int) -> void:
	await get_tree().create_timer(0.4 + i * 0.55, false).timeout
	if not is_instance_valid(a):
		return
	a.set_meta("donuyor", true)
	await _isten_al(a)
	if not is_instance_valid(a):
		return
	if i == attackers.size() - 1:
		_hucum_bitir()
	if a is Soldier and (a as Soldier).rig:
		(a as Soldier).rig.activity = "stand"
	var hiz := randf_range(3.2, 3.8)
	var x := ((i % 3) - 1) * 0.8
	if a.global_position.z > sur.hendek_z1():
		await _kos(a, [Vector3(x, 0, sur.hendek_z1() + 1.0)], hiz)
	if is_instance_valid(a) and a.global_position.z > sur.hendek_z0():
		await _kos(a, [Vector3(x, 0, sur.hendek_z0() - 1.0)], hiz)
	var yan := -1.0 if i % 2 == 0 else 1.0
	for p: Vector3 in [Vector3(x, 0, sur.moloz_sirti().z), Vector3(x * 0.6, 0, sur.dis_sur_z0() - 0.6),
			Vector3(yan * (2.0 + (i % 4) * 0.7), 0, sur.dis_sur_z0() - 5.6), Vector3(yan * 24.0, 0, sur.dis_sur_z0() - 7.4)]:
		if not is_instance_valid(a):
			return
		await Stage.walk_on_ground(a, p, _rubble_y, hiz)
	if is_instance_valid(a):
		a.visible = false


func _update_objective() -> void:
	match phase:
		"o1", "intro":
			if carrying == "water":
				for i in 3:
					if not squads[i][0].has_meta("served1"):
						hud.set_objective(tr("UI_OBJ26O_GIVE") % [water, 3], (SQUADS[i] as Vector3) + Vector3(0, 1.8, 0))
						return
			hud.set_objective(tr("UI_OBJ26O_WATER") % [water, 3], O_WATER + Vector3(0.6, 1.2, 0))
		"o2":
			if carrying == "ladder":
				for i in 3:
					if not ladders[i].visible:
						hud.set_objective(tr("UI_OBJ26O_LADDER_PUT") % [o_ladders, 3], (SQUADS[i] as Vector3) + Vector3(0, 1.8, 0))
						return
			hud.set_objective(tr("UI_OBJ26O_LADDER") % [o_ladders, 3], O_LADDERS + Vector3(0, 1.2, 0))
		"o3":
			if carrying == "water":
				hud.set_objective(tr("UI_OBJ26O_HASAN"), hasan.global_position + Vector3(0, 1.8, 0))
			else:
				hud.set_objective(tr("UI_OBJ26O_WATER1"), O_WATER + Vector3(0.6, 1.2, 0))


func _covered() -> bool:
	var p := player.global_position
	for c: Vector3 in O_COVERS:
		if Vector2(p.x - c.x, p.z - c.z).length() < 3.0:
			return true
	return false


func _process(delta: float) -> void:
	super._process(delta)
	if walls == null or not phase in ["o1", "o2", "o3"]:
		return
	_fx_t -= delta
	if _fx_t <= 0.0:
		_fx_t = randf_range(0.8, 2.0)
		Gecit.gulle_duser(walls, sur, -14.0, 18.0, randf_range(0.4, 0.7))
	if phase == "o2" and Trespass.SurNobeti.mesgul(self):      # sura girmiş, dövüşüyor: "sipere gir" uyarısı ve yaylım bekler
		if _vwarn >= 0.0:
			_vwarn = -1.0
			hud.set_qte("")
			_update_objective()
		_volley = maxf(_volley, 5.0)
	elif phase == "o2" and not player.frozen and not GameState.autotest:
		if _vwarn >= 0.0:
			var before := _vwarn
			_vwarn += delta
			if before < VOLLEY_WARN - Assault.VOLLEY_FLIGHT and _vwarn >= VOLLEY_WARN - Assault.VOLLEY_FLIGHT and assault:
				# Oklar surdan kalkar: tam uyarı bitince oyuncunun çevresine yağar
				assault.volley(Vector3(player.global_position.x, 0.0 if sur.eski_mi else player.global_position.y, player.global_position.z), 7.0, 45)
			if _vwarn >= VOLLEY_WARN:
				_vwarn = -1.0
				_volley = VOLLEY_EVERY
				hud.set_qte("")
				_update_objective()
				Audio.sfx("ok_gec", -1.0)
				if not _covered():
					arrows += 1
					player.stagger(0.8)
					player.hurt(30.0, Vector3(player.global_position.x, sur.dis_yol_y(), sur.dis_sur_z1()))
					# Fes başta değilken fesi anan söz söylenmez
					hud.bark("SPK_TOLGA", "D22O_T_ARROW_%d" % (mini(arrows, 3) if hud.tolga_wears_fez() else 3), 3.0)
		else:
			_volley -= delta
			if _volley <= 0.0:
				_vwarn = 0.0
				hud.bark("SPK_SOLDIER", "D26O_S_VOLLEY", VOLLEY_WARN, true)
				# Yaylım uyarısı ekranda da yazar ve açıktaki oyuncuya en yakın siper işaretlenir (yalnız bir söz vardı)
				hud.set_qte(tr("UI_OBJ22O_COVER"))
				if not _covered():
					var best: Vector3 = O_COVERS[0]
					for c: Vector3 in O_COVERS:
						if player.global_position.distance_to(c) < player.global_position.distance_to(best):
							best = c
					hud.set_objective(tr("UI_OBJ22O_COVER"), best + Vector3(0, 1.4, 0))


## Saka: elde su kovası (Bölüm 26'daki "water" taşıma Bizans tarafında ok demetidir; burada gerçekten su)
func _pick(kind: String) -> void:
	if kind != "water":
		super(kind)
		return
	if carrying != "":
		return
	carrying = kind
	if is_instance_valid(_empty):
		_empty.queue_free()        # boş kova fıçıdan dolar
	_carry = Node3D.new()
	_carry.position = Vector3(-0.3, -0.62, -0.8)
	player.camera.add_child(_carry)
	player.free_hold = Vector3(-0.3, -0.32, -0.8)       # sol el kovanın kulpunda
	Props.cyl(_carry, 0.17, 0.32, Vector3.ZERO, Color("6a4a2c"), Vector3.ZERO, 10, 0.2)
	for y: float in [-0.1, 0.1]:
		Props.cyl(_carry, 0.185, 0.03, Vector3(0, y, 0), Color("3a3a40"), Vector3.ZERO, 10)
	Props.cyl(_carry, 0.17, 0.02, Vector3(0, 0.15, 0), Color("4a7aa8"), Vector3.ZERO, 10)
	Props.ring(_carry, 0.14, 0.17, Vector3(0, 0.3, 0), Color("3a3a40"), Vector3(0, 0, 90))
	Props.strip_outlines(_carry)
	EsyaModel.kova_as(player, _carry, "kova")
	Carry.attach(player, _carry, {"weight": 0.6, "balance": true})
	player.speed_mult = 0.85
	Audio.sfx("doldur", -7.0, 1.14)
	_update_objective()


func _pick_ladder() -> void:
	if carrying != "":
		return
	carrying = "ladder"
	if _yigin.size() > 1:
		_yigin.pop_back().queue_free()
	_carry = Node3D.new()
	_carry.position = Vector3(0.1, -0.6, -1.4)
	player.camera.add_child(_carry)
	player.free_hold = Vector3(-0.2, -0.6, -0.5)        # sol el merdivenin sol sırığında
	for sx: float in [-0.3, 0.3]:
		Props.cyl(_carry, 0.04, 3.0, Vector3(sx, 0, 0), Color("6a4a2c"), Vector3(90, 0, 0), 5)
	Props.strip_outlines(_carry)
	# G38: basamaklı merdiven (modelde yana yaslı durur: boyu (-0,37; 0,93; 0), eni Z)
	if EsyaModel.k38(_carry, "seri/merdiven", {"e": [Vector3(0, 0, 1), Vector3(-0.93, -0.37, 0)], "k": Vector3(1, 0, 1), "y": "merkez"}) != null:
		# Eksen verilmez: sırık kolun doğrultusunda, _sol_q'nun 0,2 eşiği yük salındıkça geçilip el ~110° dönüyordu
		player.sol_tut(Vector3(-0.2, -0.55, -0.88))
	Carry.attach(player, _carry, {"weight": 0.95})
	player.speed_mult = 0.7
	Audio.sfx("kalas", -3.5, 0.90)
	_update_objective()


## Başta elde boş kova (fıçıdan dolunca dolu kova olur).
var _empty: Node3D


func _empty_bucket() -> void:
	_empty = Node3D.new()
	_empty.position = Vector3(-0.3, -0.62, -0.8)
	player.camera.add_child(_empty)
	Props.cyl(_empty, 0.17, 0.32, Vector3.ZERO, Color("6a4a2c"), Vector3.ZERO, 10, 0.2)
	for y: float in [-0.1, 0.1]:
		Props.cyl(_empty, 0.185, 0.03, Vector3(0, y, 0), Color("3a3a40"), Vector3.ZERO, 10)
	Props.ring(_empty, 0.14, 0.17, Vector3(0, 0.3, 0), Color("3a3a40"), Vector3(0, 0, 90))
	Props.strip_outlines(_empty)
	player.free_hold = Vector3(-0.3, -0.32, -0.8)
	EsyaModel.kova_as(player, _empty, "bos_kova")


## Verilen kova alanın ayağının dibinde kalır (eskiden elden silinip yok oluyordu).
func _leave_bucket(at: Node3D) -> void:
	if _carry and is_instance_valid(at):
		var b := _carry
		_carry = null
		b.reparent(self)      # dünyadaki yeri korunur: yoksa kameradaki yeri bölüm köküne göre okunup başlangıç noktasından uçuyordu
		var to := player.global_position.lerp(at.global_position, 0.7)
		# Elden yere süzülerek iner (tek karede ileri ışınlanıyordu); gerçek kovanın dibi kökün 5 mm altında, ilkelin 16 cm
		var dip := 0.005 if b.has_node("GModel") else 0.16
		var tw := create_tween()
		tw.tween_property(b, "global_position", Vector3(to.x, at.global_position.y + dip, to.z), 0.05 if Stage.fast() else 0.45).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(b, "rotation", Vector3(0, b.rotation.y, 0), 0.05 if Stage.fast() else 0.45)      # doğrulur, dönmez
	_drop()


## Mehter: hücum boyunca uzaktan davul ve nakkare (lore "hiç susmadı" diyordu, bölümde hiç çalmıyordu).
func _mehter() -> void:
	var tm := Timer.new()
	tm.wait_time = 0.62
	add_child(tm)
	var beat := [0]
	tm.timeout.connect(func():
		beat[0] += 1
		if phase.begins_with("o") and beat[0] % 4 != 3:
			Audio.sfx("drum_boom", -24.0 if beat[0] % 4 else -20.0, 0.9 if beat[0] % 4 else 0.7))
	tm.start()


## "Fıçıdan su al" hedefi verildiği an fıçı çalışır (Tolga'nın ilk sözü bitene dek 8 sn boş duruyordu); bölükler suyu ilk dalgada alır
func _su_alinir() -> bool:
	return carrying == "" and ((phase == "intro" and not player.frozen) or (phase == "o1" and water < 3) or (phase == "o3" and not hasan_water))


func _on_focus(id: String) -> void:
	var k := ""
	match id:
		"kilic_yer":
			k = "UI_PROMPT26O_SWORD"
		"o_water":
			if _su_alinir():
				k = "UI_PROMPT26O_WATER"
		"o_ladder":
			if phase == "o2" and carrying == "":
				k = "UI_PROMPT26O_LADDER"
		"hasan":
			if phase == "o3" and carrying == "water":
				k = "UI_PROMPT26O_HASAN"
		_:
			# Yalnız o an gerçekten verilebilene: suyunu ya da merdivenini almış bölükte istem çıkıyor, E bir şey yapmıyordu
			if id.begins_with("squad_"):
				var i := int(id.trim_prefix("squad_"))
				if phase == "o1" and carrying == "water" and not squads[i][0].has_meta("served1"):
					k = "UI_PROMPT26O_GIVE"
				elif phase == "o2" and carrying == "ladder" and not ladders[i].visible:
					k = "UI_PROMPT26O_PUT"
	hud.set_prompt(tr(k) if k != "" else "")


func _on_interact(id: String) -> void:
	match id:
		"kilic_yer":
			_kilic_alindi = true
		"o_water":
			if _su_alinir():
				_pick("water")
				_on_focus(player.focus_id)
		"o_ladder":
			if phase == "o2":
				_pick_ladder()
				_on_focus(player.focus_id)
		"hasan":
			if phase == "o3" and carrying == "water":
				hasan_water = true
				player.hand_gesture("show")
				Stage.reach(hasan, Stage.player_arm(player), 0.4)    # kepçeyi alır, içer (yalnız ses vardı)
				hasan.emote("sip_su")
				Audio.sfx("tea_sip", -8.0, 0.8)           # Hasan içer
				Audio.sfx("doldur", -9.0, 1.10)
		_:
			if not id.begins_with("squad_"):
				return
			var i := int(id.trim_prefix("squad_"))
			if phase == "o1" and carrying == "water" and not squads[i][0].has_meta("served1"):
				squads[i][0].set_meta("served1", true)
				Audio.sfx("doldur", -6.5, 1.04)              # su taslara dökülür
				player.hand_gesture("show")
				Stage.reach(squads[i][0], Stage.player_arm(player), 0.5)     # asker kovaya uzanır
				_leave_bucket(squads[i][0])                 # kova bölükte kalır (yok oluyordu)
				water += 1
				hud.bark("SPK_SOLDIER", "D26O_S_WATER_%d" % water, 2.2)
			elif phase == "o2" and carrying == "ladder" and not ladders[i].visible:
				_drop()
				ladders[i].visible = true
				o_ladders += 1
				Audio.sfx("merdiven", -11.0)
				if o_ladders == 2:
					_merdiven_yardim()
			_update_objective()
			_on_focus(player.focus_id)      # verince istem ekranda kalmasın


## Tempo (ASCI 44): aynı yoldan üç merdiven taşınıyordu. İkincisinden sonra bekleyen bölük kendi merdivenini kendi getirir.
func _merdiven_yardim() -> void:
	await get_tree().create_timer(1.0, false).timeout
	if phase != "o2" or o_ladders >= 3 or carrying == "ladder":      # sonuncuyu oyuncu omuzladıysa o koyar
		return
	for i in ladders.size():
		var l: Node3D = ladders[i]
		if l.visible:
			continue
		# İki asker yığına koşar, merdiveni aralarında taşıyıp kıyıya bırakır (havadan düşüyordu)
		var on: Soldier = squads[i][1]
		var arka: Soldier = squads[i][2]
		var ev_on := on.global_position
		var ev_arka := arka.global_position
		if GameState.autotest:
			l.visible = true
			o_ladders += 1
			_drop()
			_update_objective()
			return
		_kos(on, [O_LADDERS + Vector3(1.5, 0, -2.4)], 3.2)
		await _kos(arka, [O_LADDERS + Vector3(1.5, 0, 2.4)], 3.2)
		if phase != "o2" or o_ladders >= 3 or l.visible or carrying == "ladder":
			_kos(on, [ev_on], 2.6)
			_kos(arka, [ev_arka], 2.6)
			return
		if _yigin.size() > 1:
			_yigin.pop_back().queue_free()
		var yuk := Node3D.new()
		add_child(yuk)
		Ladder.yatik(yuk, 6.4, Color("6a4a2c"))
		var hedef := l.global_position
		var yon := hedef - (O_LADDERS + Vector3(1.5, 0, 0))
		yon.y = 0.0
		var u := yon.length()
		yon = yon.normalized()
		var bas := O_LADDERS + Vector3(1.5, 0, 0)
		var sure := u / 1.9
		var t := 0.0
		while t < sure and phase == "o2":
			await get_tree().process_frame
			if get_tree().paused:
				continue
			t += get_process_delta_time()
			var orta := bas + yon * u * minf(1.0, t / sure)
			for k in 2:
				var a: Soldier = [on, arka][k]
				var p := orta + yon * (2.3 if k == 0 else -2.3) + yon.cross(Vector3.UP) * 0.34
				a.global_position = Vector3(p.x, _zemin_o(p.x, p.z), p.z)
				a.face_toward(a.global_position + yon * 3.0)
			yuk.global_position = Vector3(orta.x, _zemin_o(orta.x, orta.z) + 1.12, orta.z)
			yuk.look_at(yuk.global_position + yon, Vector3.UP)
		yuk.queue_free()
		if not l.visible:
			l.visible = true
			o_ladders += 1
			Audio.sfx("merdiven", -11.0)
			Vfx.dust(self, l.global_position, 0.6)
			_update_objective()
			_on_focus(player.focus_id)
		for k in 2:
			var a: Soldier = [on, arka][k]
			if a.rig:
				a.rig.activity = "stand"
			_kos(a, [[ev_on, ev_arka][k]], 1.8, [ev_on, ev_arka][k] + Vector3(0, 1.5, -6.0))
		return


# ================================================================ bölüm sonu

func _make_chart() -> Flowchart:
	var c := Flowchart.new()
	c.title_text = tr("UI_FLOW26O_TITLE")
	c.nodes = [
		{"id": "waves", "key": "FLOW26O_WAVES", "pos": Vector2(0.5, 0.12)},
		{"id": "banner", "key": "FLOW26O_BANNER", "pos": Vector2(0.5, 0.28)},
		{"id": "aya", "key": "FLOW26_AYA", "pos": Vector2(0.5, 0.44)},
		{"id": "26.1", "key": "FLOW_26_1", "pos": Vector2(0.3, 0.62), "outcome": true},
		{"id": "26.2", "key": "FLOW_26_2", "pos": Vector2(0.7, 0.62), "outcome": true},
	]
	c.edges = [["waves", "banner"], ["banner", "aya"], ["aya", "26.1"], ["aya", "26.2"]]
	for k in ["waves", "banner", "aya", _outcome]:
		c.taken[k] = true
	for n in c.nodes:
		if n.get("outcome", false) and GameState.has_seen(n["id"]):
			c.seen[n["id"]] = true
	c.footer_lines = [
		tr("UI_CH26O_STATS") % [water, o_ladders, arrows, Siege.page_count(), Siege.page_total()],
		tr("UI_FLOW_LEGEND"),
		GameState.tr_pad("UI_FLOW_CONTINUE"),
	]
	c.footer_lines.insert(0, Grade.finish("26o"))
	return c


func _autotest_report() -> void:
	var v := GameState.autotest_variant
	var expected: String = {"": "26.1", "nophoto": "26.2", "lose": "26.2"}.get(v, "26.1")
	var page: Dictionary = (GameState.flags.get("dossier", {}) as Dictionary).get("26", {})
	var ok: bool = _outcome == expected and not page.is_empty() and water == 3 and o_ladders == 3 and hasan_water \
		and banner_done
	# Merdiven: bot gerçekten tırmanıp sura çıkmış, taş atılmış, taştan kaçınılmış olmalı
	ok = ok and stones >= 1 and climbed and stone_hits == 0 and oil != null \
		and oil.dodged + oil.hits == 1 and oil.hits == (1 if v.ends_with("lose") else 0)
	# Tüfek: en az üç atış, bir isabet; taş sayısı vurulmayan savunucu kadar
	ok = ok and gun_shots >= 3 and gun_hits >= 1 and stones <= stone_budget
	# Düşman tüfekçisi: en az bir atış; bot kaçar (=lose'da kaçmaz, yine de ateş edilmiş olmalı)
	ok = ok and gunner_shots >= 1 and (gunner_dodged >= 1 or v.ends_with("lose"))
	if stones < 1 or stone_hits > 0:
		printerr("AUTOTEST: merdiven taşları=%d isabet=%d" % [stones, stone_hits])
	# Yenilgi testi: oyuncu düelloda yere düşmüş ve düello kaybedilmiş olmalı
	if v.ends_with("lose"):
		ok = ok and player.downs >= 1 and not _duel_won
	# 18 Nisan'ın izi: Turgut yalnız 37o oynandıysa merdivende; barikat söküldüyse bir taş eksik
	ok = ok and (turgut != null) == v.begins_with("turgut") and _turgut_help == (v == "turgut")
	if v == "turgut":
		ok = ok and stone_budget == maxi(1, maxi(1, 4 - gun_hits) - 1)
	if not ok:
		printerr("AUTOTEST: beklenen %s, gelen %s (su=%d merdiven=%d sancak=%s turgut=%s)" % [expected, _outcome, water, o_ladders,
			banner_done, _turgut_help])
	print("AUTOTEST %s chapter=26o variant=%s outcome=%s water=%d ladders=%d gun=%d/%d stones=%d/%d gunner=%d/%d oil=%d/%d turgut=%s" % [
		"PASS" if ok else "FAIL", v, _outcome, water, o_ladders, gun_hits, gun_shots, stones, stone_budget, gunner_dodged, gunner_shots,
		oil.dodged if oil else 0, (oil.dodged + oil.hits) if oil else 0, "help" if _turgut_help else ("yes" if turgut else "no")])
	get_tree().quit(0 if ok else 1)


func _run_shots() -> void:
	DirAccess.make_dir_recursive_absolute(GameState.shots_dir)
	hud.set_fade(0.0)
	player.show_remote(false)
	phase = "o2"
	_o_wave_start(2)
	ladders[0].visible = true
	player.global_position = Vector3(2.0, 0.05, 45.0)
	await get_tree().create_timer(1.0, false).timeout
	player.face(Vector3(0, 4.0, LandWalls.OUTER_Z1))
	_update_objective()
	await _shot("c26o_01_ladders.png")
	walls.make_dawn(0.01)
	banner.visible = true
	banner.position = BANNER_TOWER
	hud.visible = false
	var cv := Camera3D.new()
	add_child(cv)
	cv.global_position = Vector3(8.0, 2.0, 44.0)
	cv.look_at(BANNER_TOWER + Vector3(-3.0, -2.0, 0), Vector3.UP)
	cv.fov = 55.0
	cv.make_current()
	await get_tree().create_timer(0.4, false).timeout
	await _shot("c26o_cover.png")
	get_tree().quit()


## Sultan'ın alayının yolundaki zemin: kulenin önündeki toprak dolgunun üstü (y 0.2) de sayılır (atı ve yol
## boyundaki yeniçeriler dolguya 0,2 m gömülüyordu).
func _entry_ground(p: Vector3) -> float:
	var g := super(p)
	if sur.dolgu_ust().has_point(Vector2(p.x, p.z)):
		g = maxf(g, sur.dolgu_y(p.x, p.z))
	return g


## Yeni sette sur yolunda x'e en yakın mazgal açıklığı (savunucu dişlerin arasında görünür; gedik, kule dışında)
func _mazgal_x(x: float) -> float:
	var best := sur.dis_yol_x(x)
	var bd := 3.0
	for m: Dictionary in sur.a.mazgallar("dis"):
		var mx: float = (m["ayak"]["yerel"] as Vector3).x + sur.ofs.x
		if absf(mx - x) < bd and sur.dis_yol_bos(mx):
			bd = absf(mx - x)
			best = mx
	return best


## TAŞIMA-8 =yuru / =kare (26o): gerçek bot ana yolu yürür (bölüm gibi yalnız merdivenin tepesine çıkış ışınlama):
## başlangıç → su fıçısı → orta bölük → merdiven yığını → kıyı (1. bölük) → hendek dolgusu → teras → hücum merdiveninin
## dibi → [sur yolu] → sancak kulesinin basamağı. =kare: ışınlanır, 6 kare.
func _t8o_yuru() -> void:
	Engine.time_scale = 1.0
	var kare := GameState.autotest_variant == "kare"
	var set_ad := "eski" if sur.eski_mi else "yeni"
	hud.set_fade(0.0)
	player.show_remote(true)
	for i in 10:
		await get_tree().physics_frame
	print("TASIMA8YER set=%s su=%s yigin=%s boluk=%s merdiven=%s sancak=%s" % [set_ad, O_WATER, O_LADDERS, SQUADS,
		climb_ladder.global_position, BANNER_TOWER])
	player.global_position = _ova(Vector3(6.0, 0.05, 52.0))
	player.frozen = false
	await _t8_bekle(0.5)
	player.face(Vector3(0, 6.0 + OO.y, sur.dis_sur_z1()))
	if kare:
		await _t8_kare("acilis")
	phase = "o1"
	_o_wave_start(1)
	await _t8_yb("su", O_WATER + Vector3(0.6, 0, -1.6), O_WATER + Vector3(0.6, 0.8, 0))
	if kare:
		await _t8_kare("su_ficisi")
	await _t8_yb("boluk", (SQUADS[1] as Vector3) + Vector3(0, 0, 2.0), (SQUADS[1] as Vector3) + Vector3(0, 1.5, 0))
	await _t8_yb("yigin", O_LADDERS + Vector3(2.0, 0, 0), O_LADDERS + Vector3(0, 0.6, 0))
	await _t8_yb("kiyi", (SQUADS[0] as Vector3) + Vector3(0, 0, 2.0), (SQUADS[0] as Vector3) + Vector3(0, 1.5, -3.0))
	if kare:
		ladders[0].visible = true
		await _t8_kare("kiyi_merdiven")
	# hendek: tırmanışta olduğu gibi kenar engeli kalkar; dolgunun üstünden geçilir
	if is_instance_valid(_ditch_bar):
		_ditch_bar.queue_free()
	var foot := climb_ladder.global_position
	if sur.eski_mi:
		await _t8_yb("dolgu", Vector3(-3.0, 0, 28.0), Vector3(-3.0, 1.0, 20.0))
		if kare:
			await _t8_kare("dolgu")
	else:
		await _t8_yb("dolgu_uzak", Vector3(0.0, 0, sur.hendek_z1() + 1.0), Vector3(0, sur.ova_y() + 1.0, sur.hendek_z0()))
		await _t8_yb("dolgu", Vector3(0.0, 0, sur.hendek_z(0.5)), Vector3(0, sur.ova_y() + 1.0, sur.hendek_z0()))
		if kare:
			await _t8_kare("dolgu")
		# dolgunun yakın ucu → teras (parateikhion geçidi dolgunun önünde açık)
		await _t8_yb("teras", Vector3(1.6, 0, sur.hendek_z0() - 2.6), Vector3(foot.x, foot.y + 1.0, foot.z))
	climb_ladder.visible = true
	# eski sette merdiven dibi sur dibi korkuluğunun (z 18,8–19,6) arkasında: eski oyunda da oraya yürünmez (tırmanışa
	# ışınlanılır); karşılaştırma yolu korkuluğun önünde biter
	var dib := foot + Vector3(-0.6, 0, 1.2) if not sur.eski_mi else Vector3(foot.x - 0.6, 0.0, 20.3)
	await _t8_yb("merdiven_dibi", dib, climb_ladder.point_at(3.0))
	if kare:
		player.face(climb_ladder.point_at(climb_ladder.height))
		await _t8_kare("tirmanis")
	# merdivenin tepesi (bölüm W ile tırmandırır; yürüyüş ölçüsünde ışınlanır), sur yolunda sancak kulesine
	player.global_position = climb_ladder.top_exit() + Vector3(0, 0.05, 0)
	await _t8_bekle(0.5)
	var bx := BANNER_TOWER.x - 6.0 * signf(BANNER_TOWER.x - CLIMB_X)      # kule tepesi basamağında (sancağa 8 m içinde)
	if sur.eski_mi:
		bx = BANNER_TOWER.x - 3.6
	await _t8_yb("sur_yolu", Vector3(bx, 0, sur.dis_yol_z()), BANNER_TOWER + Vector3(0, 1.5, 0))
	if kare:
		banner.visible = true
		banner.position = BANNER_TOWER
		walls.make_dawn(0.01)
		await _t8_kare("sancak")
	print("TASIMA8YURU OZET set=%s bacak=%d takilma=%d dusme=%d sure=%.1f yol=%.1f" % [set_ad, _yz["bacak"], _yz["takilma"],
		_yz["dusme"], _yz["sure"], _yz["yol"]])
	var ok := int(_yz["takilma"]) == 0 and int(_yz["dusme"]) == 0
	print("AUTOTEST %s chapter=26o variant=%s set=%s takilma=%d dusme=%d" % ["PASS" if ok else "FAIL", GameState.autotest_variant,
		set_ad, _yz["takilma"], _yz["dusme"]])
	get_tree().quit()


## Oyuncunun tırmandığı merdiven: arkasından gelen azaplar bundan çıkar (Melee.reinforce_climb)
func _ally_ladder(l: Ladder) -> Dictionary:
	var land := l.top_exit() - Vector3(0, 0.1, 0)
	if not sur.eski_mi:
		# merdivenin tepesi korkuluğun 1,5 m üstünde: top_exit dış korkuluğun içine düşüyordu (VISAUDIT insolid)
		land = Vector3(l.global_position.x, sur.dis_yol_y(), sur.dis_yol_z())
	return {"base": l.point_at(0.0) + l.front_dir() * 0.35, "top": l.point_at(l.height - 0.3) + l.front_dir() * 0.3,
		"land": land}


## Girişin sahnesi (yayma P6): yol boyunca dizilen yeniçeriler aynı pozda donup dikiliyordu. Tören sürerken (phase
## "entry") her biri kendi zamanında kıpırdar (kısa jest) ve Sultan'ı birkaç saniyelik gecikmelerle döner izler;
## 40 sn sonra bakış serbest kalır, jest döngüsü giriş evresi bitince kendiliğinden durur.
func _entry_stage() -> Dictionary:
	var st: Dictionary = super()
	var men: Array = []
	for n in st["line"]:
		if n is Soldier:
			men.append(n)
	Crowd.look_at_event(men, st["sultan"], 40.0, 4.0)
	_entry_vary(men)
	return st


func _entry_vary(men: Array) -> void:
	get_tree().create_timer(randf_range(0.8, 2.0), false).timeout.connect(func():
		if phase != "entry" or men.is_empty():
			return
		var s = men[randi() % men.size()]
		if is_instance_valid(s) and (s as Node3D).is_visible_in_tree() and s.rig and s.rig.lock == 0:
			s.rig.emote(["nod", "shrug", "arms_cross", "nod", "whisper"][randi() % 5])
		_entry_vary(men))


## Tırmanış bitti mi: merdivende değil, yerde, dış surun içinde ve sur yolunun üstünde (yeni sette sur yolu zemininde;
## korkuluğun/dişin üstünde duran _sur_ustunde ile bir kez sur yoluna indirilir)
func _tirmandi() -> bool:
	var p := player.global_position
	if player.ladder != null or p.y <= sur.dis_yol_y() - 0.3 or p.z >= sur.dis_sur_z1() - 0.1:
		return false
	return sur.eski_mi or (player.is_on_floor() and p.y < sur.dis_yol_y() + 0.5)


func _sur_ustunde() -> bool:
	var p := player.global_position
	return player.ladder == null and player.is_on_floor() and p.y >= sur.dis_yol_y() + 0.5 and p.y < sur.dis_yol_y() + 4.0 \
		and p.z > sur.dis_sur_z0() - 0.5 and p.z < sur.dis_sur_z1() + 0.3 and absf(p.x - CLIMB_X) < 6.0


## Hücum merdiveni (yeni set): tepe çıkışı sur yolunun zemini (Ladder.top_exit tepenin 0,7 m gerisini, burada mazgal
## eşiğinin üstünü verirdi). Player merdivenin tepesinde top_exit()'i çağırır.
class SurMerdiveni extends Ladder:
	var cikis := Vector3.INF

	func _init(p_height := 6.0, p_tilt := 15.0, p_color := Color("6a4a2c")) -> void:
		super(p_height, p_tilt, p_color)

	func top_exit() -> Vector3:
		return cikis if cikis != Vector3.INF else super()


## TAŞIMA-8D sondası: merdivenin yanındaki dişin (dis_*) ya da merdivenin mazgal eşiğinin (esik_*) üstüne koy
func _t8d_koy() -> void:
	_t8d_kondu = true
	var zk := sur.dis_sur_z1() - IstSurlar.PARAPET_T * 0.5
	var space := get_world_3d().direct_space_state
	var en := Vector3.INF
	var dxs: Array = [0.0] if _t8d_sonda.begins_with("esik") else [0.6, -0.6, 0.8, -0.8, 1.0, -1.0, 1.2, -1.2, 1.4, -1.4]
	for dx: float in dxs:
		var a := Vector3(CLIMB_X + dx, sur.dis_yol_y() + 6.0, zk)
		var q := PhysicsRayQueryParameters3D.create(a, a + Vector3.DOWN * 8.0)
		q.exclude = [player.get_rid()]
		var h := space.intersect_ray(q)
		if h.is_empty():
			continue
		var y: float = (h["position"] as Vector3).y
		if y > sur.dis_yol_y() + 0.6 and (en == Vector3.INF or y > en.y + 0.1):
			en = h["position"]       # eşik (korkuluk üstü) ya da en yüksek diş tepesi
	print("T8D koy sonda=%s yer=%s" % [_t8d_sonda, en.snapped(Vector3.ONE * 0.01) if en != Vector3.INF else "yok"])
	if en != Vector3.INF:
		player.velocity = Vector3.ZERO
		player.global_position = en + Vector3(0, 0.05, 0)
		Input.action_release("move_forward")
