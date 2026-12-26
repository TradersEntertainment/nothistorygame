class_name Bogaz
extends Node3D
## Boğazkesen (Rumelihisarı), 1452 (Bölüm 33o). Boğaz'ın en dar yeri, Rumeli kıyısı.
## Koordinatlar: su y 0; Rumeli kıyısı z < 0 (yamaç yukarı −z), Boğaz +z, karşı kıyı (Anadoluhisarı) z ~ 520;
## akıntı güneye, +x yönünde.
##   · Halil Paşa'nın deniz kulesi (silindir, gövde y 1 → TOP_Y), önünde iki katlı iskele ve üstte altı kalaslı yürüme
##     yolu; kulenin tepesinde çıkrık (kol, makara, ip) ve ön mazgalda dört taşlık yuva
##   · kıyıda taş rıhtım (y 1), çıkrığın tamburu ve çeviren işçiler; rıhtımın doğusunda batarya (küçük top, Urban'ın
##     büyük topu); yamaçta Zağanos ve Saruca Paşa'nın kuleleri ve kuleleri bağlayan perde duvarlar
##   · karşı kıyıda tepeler ve Anadoluhisarı'nın siluet

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const Kit := preload("res://scripts/level/karadan_kit.gd")
const BitkiKit := preload("res://scripts/level/bitki_kit.gd")
const TahtaKurek := preload("res://scripts/level/tahta_kurek.gd")
const QUAY_Y := 1.0
const OCAK := Vector3(-18.6, QUAY_Y, -9.4)      # işçilerin ateşi (mola verenler başında oturur)
const QUAY_HALF := 255.0        # rıhtımın yarı uzunluğu (x): arazinin bütün genişliği
const TOWER := Vector3(0.0, 0.0, -32.0)
const TEPE_KULE := [Vector3(-32.0, 0.0, -91.0), Vector3(34.0, 0.0, -94.0)]      # tepedeki surun köşe kuleleri
const TOWER_R := 9.0
const TOP_Y := 14.5
const DECK2_Y := 6.0
const WALK_Y := 14.3
const WALK_Z := -22.6           # yürüme yolunun ortası (kulenin ön yüzüne yaslı)
const WALK_X0 := -10.0          # yürüme yolu x −10 → +2 (altı kalas)
const CLIMB_X := -9.0           # serbest tırmanılan dikme demeti
const DRUM := Vector3(4.0, QUAY_Y, -14.5)
const ARM_PIVOT := Vector3(0.0, TOP_Y + 4.0, -26.0)
const ARM_TIP := Vector3(0.0, TOP_Y + 4.0, -16.5)
const SOCKETS := [Vector3(-2.4, TOP_Y + 0.2, -23.4), Vector3(-0.8, TOP_Y + 0.2, -23.2), Vector3(0.8, TOP_Y + 0.2, -23.2), Vector3(2.4, TOP_Y + 0.2, -23.4)]
const SMALL_GUN := Vector3(18.0, QUAY_Y, -4.0)
const BIG_GUN := Vector3(32.0, QUAY_Y, -5.0)
const C_STONE := Color("c8b898")
const C_WOOD := Color("8a6440")

var planks: Array[Node3D] = []          # yürüme yolunun kalasları (x sırasıyla)
var ladder1: Ladder
var ladder2: Node3D                     # kırılan merdiven
var shouter: Person                     # iskelede merdivene en yakın işçi: merdiven kırılınca bağırır
var arm: Node3D
var sun: DirectionalLight3D
var env: WorldEnvironment
var rival_stones: Array = []            # [taş, alt, üst, faz, halat, makaranın yüksekliği]
var _t := 0.0


static func ground_y(x: float, z: float) -> float:
	if z > -0.5:
		return -3.0
	if z > -16.0 and x > -60.0 and x < 70.0:
		return QUAY_Y
	var h := QUAY_Y + smoothstep(-16.0, -110.0, z) * (26.0 + 6.0 * sin(x * 0.02 + 0.8))
	return h


func _ready() -> void:
	_env()
	_ground()
	_water()
	_tower()
	var once := get_child_count()
	_scaffold()
	_crane()
	for i in range(once, get_child_count()):
		santiye.append(get_child(i))
	_rivals()
	_battery()
	_far_shore()


func _process(delta: float) -> void:
	_t += delta
	# Rakip kulelerin çıkrıkları: taşlar yükselir, iner (yalnız görüntü)
	for r: Array in rival_stones:
		var st: Node3D = r[0]
		var k := 0.5 - 0.5 * cos(_t * 0.4 + float(r[3]))
		st.position.y = lerpf(float(r[1]), float(r[2]), k)
		var boy := maxf(0.5, float(r[5]) - st.position.y)
		(r[4] as Node3D).position.y = boy * 0.5
		(r[4] as Node3D).scale.y = boy


func _env() -> void:
	sun = Night.environment(self, 0.0)
	sun.rotation_degrees = Vector3(-40, 140, 0)
	sun.light_color = Color("fff0d8")
	sun.light_energy = 1.25
	for c in get_children():
		if c is WorldEnvironment:
			env = c
	if env:
		var e := env.environment
		var sm := e.sky.sky_material as ProceduralSkyMaterial
		if sm:
			sm.sky_top_color = Color("4a86c8")
			sm.sky_horizon_color = Color("d8e4ec")
			sm.ground_horizon_color = Color("8a9a7a")
		e.ambient_light_color = Color("c8ccd4")
		e.ambient_light_energy = 0.65
		e.tonemap_exposure = 0.92          # gece ortamının 1.1 pozlaması gündüz güneşinde taşları bembeyaz yakıyordu
		e.fog_density = 0.0004
		e.fog_light_color = Color("c8d6e0")      # gündüz pusu (Night ortamının lacivert sisi karşı kıyıyı kara bir kütle yapıyordu)
		env.set_meta("fog_cap", 0.0004)          # Look'un gündüz pusu 520 m ötedeki Anadolu yakasını süt beyazına boğuyordu


## Kasım öğleden sonrası: soğuk, alçak güneş
## Ağustosta biten işin iskelesi, çıkrığı, kağnısı, harcı: kasımda kalkar
var santiye: Array[Node] = []
var _bitmis: Array[Node3D] = []      # bitmiş sıralar ve mazgallar: gizli kurulur, kasımda açılır (hisar ağustos sonunda bitti)


## once'den beri eklenen çocuklar şantiyenindir
func _santiyeye(once: int) -> void:
	for i in range(once, get_child_count()):
		santiye.append(get_child(i))


func _santiye_kaldir() -> void:
	for n in _bitmis:
		n.visible = true
	rival_stones.clear()
	for n in santiye:
		if not is_instance_valid(n):
			continue
		if n is Person:
			n.queue_free()
			continue
		if n is Node3D:
			(n as Node3D).visible = false
		n.process_mode = Node.PROCESS_MODE_DISABLED
		for c in n.find_children("*", "CollisionObject3D", true, false) + ([n] if n is CollisionObject3D else []):
			(c as CollisionObject3D).collision_layer = 0
	# Hisar erleri: ateş başında iki, kulenin dibinde iki, topların ardında bir
	var er: Array = []
	for t: Array in [[OCAK + Vector3(-1.42, 0, -0.3), 90.0, "sit_ground", "b3262d", "bork"], [OCAK + Vector3(-0.66, 0, -1.3), 18.0, "sit_ground", "6a4a3a", "turban"],
			[Vector3(-3.4, QUAY_Y, -14.0), 70.0, "sohbet_el", "2f5fa8", "bork"], [Vector3(-2.2, QUAY_Y, -13.6), 250.0, "dinle", "b3262d", "bork"], [Vector3(24.6, QUAY_Y, -9.4), 20.0, "goge_bak", "6a4a3a", "turban"]]:
		er.append([Transform3D(Basis(Vector3.UP, deg_to_rad(t[1])), t[0]), {"side": "O", "coat": Color(t[3]), "hat": t[4], "arm": "", "pose": t[2]}])
	Crowd.idle_vary(Crowd.place(self, er, false, false), {"max_mm": 2, "turn": 0.25})
	Crowd.yumusak(self, er)


func make_november() -> void:
	_santiye_kaldir()
	if env == null:
		return
	var e := env.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	if sm:
		sm.sky_top_color = Color("6a84a0")
		sm.sky_horizon_color = Color("c8ccd0")
	e.ambient_light_color = Color("b8bcc8")
	e.fog_density = 0.0007             # kasım pusu: karşı kıyı ve Anadoluhisarı seçilsin (0.004'te tümden kayboluyordu)
	e.fog_light_color = Color("b4bec8")
	sun.rotation_degrees = Vector3(-18, 200, 0)
	sun.light_color = Color("ffe8c8")
	sun.light_energy = 0.95


func _ground() -> void:
	# Rıhtım (katı taş) ve yamaç (LowPoly arazi)
	# Rıhtım kıyı boyunca uzanır (eskiden x −60 → 70 arasıydı: uçlarından boşluğa düşülüyordu)
	Props.set_pattern(Props.solid(self, Vector3(QUAY_HALF * 2.0, QUAY_Y + 3.0, 16.0), Vector3(0.0, (QUAY_Y - 3.0) * 0.5, -8.5), Color.WHITE), Color("a89a80"), "cobble")
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		return Color("6a7a44").lerp(Color("8a7a58"), clampf(0.5 + 0.5 * sin(x * 0.05 + z * 0.03), 0.0, 1.0) * 0.5).darkened(clampf(steep * 0.5, 0.0, 0.25))
	var hf := func(x: float, z: float) -> float:
		return ground_y(x, minf(z, -16.2))
	# Yamaç katıdır: iskeleden, kuleden ya da rıhtımın arkasından düşen yamaca basar (eskiden yalnız görüntüydü,
	# içinden geçilip haritanın altına düşülüyordu)
	load("res://scripts/level/zemin.gd").yore("kiyi", self, {"su_y": 0.0, "cakil_carpan": 0.4, "yamac": 1.0,
		"ciceksiz": 1.0, "kuruluk": 0.5, "c_ot": Color("656f3c"), "c_ot2": Color("515c30")})      # ZEMİN: yöre paleti, kıyı bantları; Ağustos ve Kasım: yanmış ot, çiçek yok
	var slope := LowPoly.terrain(-260.0, 260.0, -260.0, -15.0, 52, 30, hf, cf, 1.0)
	add_child(slope)
	LowPoly.solid(slope)
	# Rıhtımın önünde deniz tabanı (görünmez, 3 m derinde): denize düşen bölümün kuralıyla rıhtıma çıkarılır; kural
	# çalışmasa bile suyun içinden haritanın altına düşülmez
	var bed := Props.solid(self, Vector3(QUAY_HALF * 2.0, 1.0, 80.0), Vector3(0.0, -3.5, 39.5), Color.WHITE)
	bed.get_child(0).visible = false
	# Arazinin dış kenarında görünmez sınır (ötesi boşluk): yamacın tepesinden aşağı düşülmez
	for spec: Array in [[Vector3(4.0, 60.0, 520.0), Vector3(-258.0, 30.0, -137.0)], [Vector3(4.0, 60.0, 520.0), Vector3(258.0, 30.0, -137.0)],
			[Vector3(520.0, 60.0, 4.0), Vector3(0.0, 30.0, -258.0)]]:
		var edge := Props.solid(self, spec[0], spec[1], Color.WHITE)
		edge.get_child(0).visible = false
		edge.set_meta("no_climb", true)
	# Rıhtım kenarında babalar, harç teknesi, taş yığınları
	# ASCI 44: babalar sekiz kenarlı kara silindirdi; meşe kazık, boynunda halat
	var baba: Array = []
	for k in 6:
		var bp := Vector3(-40.0 + k * 18.0, QUAY_Y, -1.2)
		baba.append([bp - Vector3(0, 0.1, 0), bp + Vector3(0.02, 0.72, 0.01), 0.17])
		Mutfak.kati(self, Vector3(0.34, 0.7, 0.34), bp + Vector3(0, 0.35, 0))
		for t in 3:
			var hm := TorusMesh.new()
			hm.inner_radius = 0.165
			hm.outer_radius = 0.215
			hm.rings = 18
			hm.ring_segments = 7
			var h := MeshInstance3D.new()
			h.mesh = hm
			h.material_override = Props.mat(Color("a48a5e").darkened(0.06 * t))
			h.position = bp + Vector3(0, 0.36 + t * 0.045, 0)
			h.rotation = Vector3(0.05 * (t - 1), 0, 0.06)
			add_child(h)
	Mutfak.direkler(self, baba, Color("54422f"), 33)
	var once_b := get_child_count()
	var bloklar: Array = []
	for k in 5:
		var p := Vector3(-14.0 + k * 3.2, QUAY_Y, -12.0 + (k % 2) * 1.6)
		# ASCI 44: üst üste üç eş kutuydu; yontulmuş bloklar altta iki, üstte bir, biraz kaymış
		for j in 3 + k % 2:
			var bo := Vector3(1.05, 0.52, 0.72) * (1.0 - 0.05 * ((j + k) % 3))
			var bq := p + Vector3((j % 2 - 0.5) * 0.06, 0.0, (j - 0.5) * 0.76) if j < 2 else p + Vector3(0.05 * (k - 2), 0.52 * (j - 1), 0.03 * (k % 3))
			bloklar.append([bq, bo, sin(k * 2.7 + j * 1.9) * 7.0, C_STONE.darkened(0.16 + 0.05 * ((j * 2 + k) % 4))])
		Mutfak.kati(self, Vector3(1.1, 1.05, 1.5), p + Vector3(0, 0.52, 0))
		if k % 2 == 1:
			Mutfak.kati(self, Vector3(1.0, 0.5, 0.7), p + Vector3(0, 1.3, 0))
	# Yarısı ocaktan geldiği gibi kaba, yarısı yontulmuş; dipte döküntü (iki düz kutu gibi duruyorlardı)
	var kaba_l: Array = []
	var ince_l: Array = []
	var dokuntu: Array = []
	var kr := RandomNumberGenerator.new()
	kr.seed = 3370
	for i in bloklar.size():
		var b: Array = bloklar[i]
		if i % 5 == 2:
			ince_l.append(b)
			continue
		b[1] = (b[1] as Vector3) * Vector3(kr.randf_range(0.86, 1.08), 1.0, kr.randf_range(0.9, 1.1))
		b[2] = float(b[2]) + kr.randf_range(-9.0, 9.0)
		b[3] = (b[3] as Color).lerp([Color("b9a98a"), Color("9a9484"), Color("a08a6a")][kr.randi() % 3], 0.5)
		kaba_l.append(b)
	for k in 5:
		var p := Vector3(-14.0 + k * 3.2, QUAY_Y, -12.0 + (k % 2) * 1.6)
		for i in 7:
			var a := kr.randf() * TAU
			dokuntu.append([p + Vector3(cos(a) * kr.randf_range(0.7, 1.15), -0.02, sin(a) * kr.randf_range(0.9, 1.3)), kr.randf_range(0.08, 0.24), false])
	Kit.kaba(self, kaba_l)
	Kit.yontma(self, ince_l)
	Moloz.serp(self, dokuntu, kr, "BlokDokuntu")
	Mutfak.yalak(self, Transform3D(Basis.IDENTITY, Vector3(-6.0, QUAY_Y, -8.0)), false, Vector3(2.2, 0.48, 1.1))      # harç teknesi
	Mutfak.kati(self, Vector3(2.2, 0.48, 1.1), Vector3(-6.0, QUAY_Y + 0.24, -8.0))
	# Şantiyenin zemini (yayma P3: düz petek taş): taş yığınlarının, iskelenin ve harç teknesinin çevresinde yontu kırığı,
	# iskele dibinde talaş; seyrek ve düzensiz (yığınlardan uzaklaştıkça azalır)
	var qy := func(_x: float, _z: float) -> float: return QUAY_Y
	var near_work := func(x: float, z: float) -> bool:
		var d := minf(Vector2(x + 6.0, z + 11.0).length() * 0.7, Vector2(x + 4.0, z + 15.5).length())
		return fposmod(sin(x * 12.9898 + z * 78.233) * 43758.5453, 1.0) < clampf(1.25 - d / 9.0, 0.0, 1.0)
	Nature.ground_detail(self, Rect2(-20.0, -16.0, 30.0, 13.0), "rubble", 0.32, 3311, qy, near_work)
	Nature.ground_detail(self, Rect2(-12.0, -16.0, 16.0, 6.0), "chips", 0.22, 3312, qy, near_work)
	var harc := MeshInstance3D.new()
	var hp := PlaneMesh.new()
	hp.size = Vector2(1.98, 0.86)
	harc.mesh = hp
	harc.material_override = Moloz.toprak_mat(Color("b8b0a0"))
	harc.position = Vector3(-6.0, QUAY_Y + 0.41, -8.0)
	add_child(harc)
	_santiyeye(once_b)
	_rihtim_dolgu()
	_rihtim_ucu()


## Rıhtımın kenarı ve işi (kör tur: bomboş taş düzlük, düz desenli yüz, çimle taş cetvelle ayrılmış): kapak taşları, suya inen
## yosunlu örgü, usturmaça kazıkları; kireç öbeği, kereste yeri, gemiden inmiş yük, işçi ocağı, taş kırığı yığını
func _rihtim_dolgu() -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 3350
	# Kapak taşları: boyları ayrı, denize altı santim taşar
	var kapak: Array = []
	var x := -126.0
	while x < 126.0:
		var u := rn.randf_range(0.95, 1.75)
		kapak.append([Vector3(x + u * 0.5, QUAY_Y - 0.36, -0.84 + rn.randf_range(-0.02, 0.02)), Vector3(u - 0.015, 0.385 + rn.randf() * 0.016, 0.8), rn.randf_range(-0.5, 0.5),
				C_STONE.darkened(0.2 + rn.randf() * 0.14)])
		x += u
	Kit.yontma(self, kapak, false, "RihtimKapak")
	# Suya inen yüz: üç sıra yontma taş, su çizgisine doğru yosunlu ve koyu
	var yuz: Array = []
	for s in 3:
		x = -126.0 - s * 0.4
		while x < 126.0:
			var u := rn.randf_range(0.65, 1.35)
			var ton := C_STONE.darkened(0.26 + rn.randf() * 0.16).lerp(Color("3f4630"), [0.16, 0.62, 0.86][s])
			yuz.append([Vector3(x + u * 0.5, 0.215 - s * 0.42, -0.63 + rn.randf_range(-0.03, 0.03)), Vector3(u - 0.02, 0.41, 0.32), rn.randf_range(-1.0, 1.0), ton])
			x += u
	var once := get_child_count()
	Kit.yontma(self, yuz, false, "RihtimYuz")
	for i in range(once, get_child_count()):
		(get_child(i) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Usturmaça kazıkları (yanaşan kayık taşa sürtmesin), boyunlarında halat
	var kz: Array = []
	for k in 30:
		var fx := -114.4 + k * 7.6 + rn.randf_range(-0.8, 0.8)
		if fx > 9.5 and fx < 14.5:      # kayığın yanaştığı yer
			continue
		kz.append([Vector3(fx, -1.7, -0.27), Vector3(fx + rn.randf_range(-0.07, 0.07), QUAY_Y + rn.randf_range(0.14, 0.4), -0.31), rn.randf_range(0.1, 0.14)])
		if absf(fx) < 34.0:
			Stage.rope_wrap(self, Vector3(fx, QUAY_Y - 0.12, -0.3), 0.15, 0.0, 0.08, 3.0, 0.016)
	Mutfak.direkler(self, kz, Color("4b3b2a"), 3351)
	# Taş döşemeyle yamaç arasında çiğnenmiş toprak dili (sınır düz bir çizgiydi)
	var nz := FastNoiseLite.new()
	nz.seed = 3352
	nz.frequency = 0.16
	nz.fractal_octaves = 3
	var h := func(px: float, pz: float) -> float:
		var sinir := -14.9 + nz.get_noise_2d(px, 0.0) * 2.6
		var k := smoothstep(sinir + 0.8, sinir - 0.7, pz)
		return ground_y(px, minf(pz, -16.2)) - 0.09 + (0.14 + nz.get_noise_2d(px * 6.0, pz * 6.0) * 0.05) * k * smoothstep(-18.9, -17.8, pz)
	var c := func(px: float, pz: float, _y: float, _s: float) -> Color:
		var t := Color("7d6a4c").lerp(Color("63523a"), clampf(0.5 + nz.get_noise_2d(px * 4.0, pz * 4.0), 0.0, 1.0))
		return t.lerp(Color("6a7a44"), smoothstep(-16.0, -18.2, pz + nz.get_noise_2d(px * 3.0 + 50.0, pz * 3.0) * 2.0) * 0.8)
	var dil := LowPoly.terrain(-128.0, 128.0, -19.0, -12.4, 320, 12, h, c, 1.0)
	var ortu := dil.get_node_or_null("ZeminOrtu")      # kıyı bitkisi (saz, süsen) taş rıhtımın kenarında sıra sıra bitiyordu
	if ortu != null:
		dil.remove_child(ortu)
		ortu.free()
	dil.remove_from_group("lp_terrain")
	dil.set_meta("no_walk", true)
	dil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(dil)
	var qy := func(_x: float, _z: float) -> float: return QUAY_Y
	var kenar := func(px: float, pz: float) -> float: return maxf(QUAY_Y, float(h.call(px, pz)))
	Nature.ground_detail(self, Rect2(-110.0, -18.4, 220.0, 4.2), "grass", 0.9, 3353, kenar, func(px: float, pz: float) -> bool: return pz < -15.0 + nz.get_noise_2d(px, 0.0) * 2.6 and not (px > -11.0 and px < 5.6))
	Nature.ground_detail(self, Rect2(-110.0, -18.4, 220.0, 5.5), "pebble", 0.7, 3354, kenar)
	Nature.ground_detail(self, Rect2(-24.0, -13.0, 52.0, 11.5), "pebble", 0.28, 3355, qy)
	# Döşemede işin izi: dökülmüş kireç ve harç, çamurlu ayak yolu, fıçı ve kova çevresinde ıslaklık (taş tertemizdi)
	var izler: Array = []
	for t: Array in [[-6.4, -6.9, 3.4, 1.5, 0], [-2.6, -8.3, 2.6, 1.8, 0], [1.0, -8.2, 4.4, 3.2, 0], [-4.6, -12.6, 2.4, 3.6, 1], [-3.6, -15.2, 3.4, 3.0, 1], [4.0, -12.2, 4.6, 2.4, 1],
			[9.4, -12.6, 3.6, 2.6, 1], [15.2, -10.6, 6.0, 3.0, 1], [-15.0, -6.2, 3.4, 2.6, 1], [-18.4, -9.2, 4.4, 3.6, 1], [-2.4, -6.3, 1.9, 1.5, 2], [3.4, -2.4, 3.0, 1.3, 2], [12.0, -1.9, 3.6, 1.4, 2],
			[-10.6, -9.4, 2.6, 2.0, 0], [20.8, -12.2, 5.0, 3.4, 0], [8.8, -7.4, 1.6, 3.6, 1]]:
		izler.append([Vector3(t[0], QUAY_Y + 0.006 + 0.001 * (int(absf(t[0]) * 3.0) % 5), t[1]), Vector2(t[2], t[3]), LEKE_RENK[t[4]], t[0] * 1.7])
	_uzak_rihtim(izler)
	_rihtim_yolu(izler)
	Kit.lekeler(self, izler)
	# Dikmelerin dibinde sıkıştırma taşları (sırıklar toprağa saplanmış gibi durmuyordu)
	var dip: Array = []
	for px: float in [-10.0, -6.0, -2.0, 2.0]:
		for pz: float in [-23.2, -19.4]:
			for i in 6:
				var a := TAU * i / 6.0 + rn.randf_range(-0.3, 0.3)
				var q := Vector3(px + cos(a) * 0.24, 0, pz + sin(a) * 0.24)
				# Görünen yamaç 8,17 m'lik gözlü ağ (_ground): taş gerçek yüzeye konur
				var sz := (q.z + 15.0) / -8.1667
				q.y = lerpf(ground_y(q.x, minf(-15.0 - floorf(sz) * 8.1667, -16.2)), ground_y(q.x, -15.0 - ceilf(sz) * 8.1667), sz - floorf(sz))
				dip.append([q - Vector3(0, 0.03, 0), rn.randf_range(0.13, 0.24), false])
	var once_k := get_child_count()
	Moloz.serp(self, dip, rn, "DikmeDibi")
	# Kireç öbeği: harç karanın yanında; küreği saplı, yanında dolu çuval ve kireç fıçıları, su fıçısı
	var kp := Vector3(1.3, QUAY_Y, -8.6)
	Kit.kum_yigini(self, kp, 1.35, 0.52, Color("cfc8b6"), 3356)
	TahtaKurek.kur(self, kp + Vector3(-0.3, 0.14, 0.45), -25.0, Vector3(-15, 0, -8), 1.42)
	Kit.lekeler(self, [[kp + Vector3(0.15, 0.014, 0.1), Vector2(4.2, 3.6), Color(0.8, 0.77, 0.69, 0.7), 0.6]])
	Mutfak.kati(self, Vector3(1.6, 0.4, 1.6), kp + Vector3(0, 0.2, 0))
	Mutfak.fici(self, kp + Vector3(1.75, 0, -0.55), 20.0)
	Mutfak.fici(self, kp + Vector3(2.3, 0, 0.25), 95.0)
	Mutfak.cuval(self, kp + Vector3(-1.35, 0, -1.0), Vector3(0.62, 0.4, 0.44), 25.0)
	Mutfak.cuval(self, kp + Vector3(-0.75, 0, -1.4), Vector3(0.6, 0.42, 0.42), -40.0)
	Mutfak.su_ficisi(self, Vector3(-2.3, QUAY_Y, -6.7), 0.44, 0.98)
	Mutfak.kova(self, Vector3(-2.85, QUAY_Y, -6.1), 0.17, 0.3, Color("4a5a5c"))
	# Kereste yeri: iskele sırıkları istifte, sehpada yontulan kiriş, dibinde yonga
	var iy := Vector3(15.4, QUAY_Y, -12.0)
	var ist: Array = []
	for i in 9:
		var kat := 0 if i < 4 else (1 if i < 7 else 2)
		var oz: float = (float(i - int([0, 4, 7][kat])) - (3 - kat) * 0.5) * 0.33
		ist.append([iy + Vector3(-2.2 + rn.randf_range(-0.25, 0.2), 0.15 + kat * 0.27, oz), iy + Vector3(2.2 + rn.randf_range(-0.2, 0.3), 0.15 + kat * 0.27, oz + rn.randf_range(-0.03, 0.03)), rn.randf_range(0.135, 0.16)])
	for sx: float in [-1.4, 1.4]:
		for sz: float in [-1.0, 1.0]:
			ist.append([iy + Vector3(sx, -0.05, sz * 0.72), iy + Vector3(sx, 0.85, sz * 0.75), 0.045])
	Mutfak.direkler(self, ist, Color("7b603f"), 3357)
	Mutfak.kati(self, Vector3(4.5, 0.85, 1.5), iy + Vector3(0, 0.42, 0))
	var sh := Vector3(15.0, QUAY_Y, -9.5)
	var ay: Array = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			ay.append([sh + Vector3(sx, 0.0, sz * 0.4), sh + Vector3(sx, 0.76, -sz * 0.15), 0.045])
	Mutfak.direkler(self, ay, Color("6a5236"), 3358)
	Mutfak.kalaslar(self, [[Vector3(3.6, 0.22, 0.26), sh + Vector3(0.1, 0.8, 0), Color("a08256")]])
	Mutfak.kati(self, Vector3(3.6, 1.0, 0.7), sh + Vector3(0, 0.5, 0))
	Mutfak.esya(self, "esya/esya_balta", sh + Vector3(-0.7, 0.92, 0.0), Vector3(0.24, 0.1, 0.72), 75.0)
	Nature.ground_detail(self, Rect2(sh.x - 2.6, sh.z - 1.5, 5.2, 3.0), "chips", 2.4, 3359, qy)
	_santiyeye(once_k)
	# Kayıktan inmiş yük: fıçılar, çuvallar, sandık, halat
	var yk := Vector3(3.7, QUAY_Y, -3.0)
	Mutfak.fici(self, yk, 0.0)
	Mutfak.fici(self, yk + Vector3(0.75, 0, 0.12), 70.0)
	Mutfak.fici(self, yk + Vector3(0.3, 0, -0.68), 140.0)
	Mutfak.sandik(self, yk + Vector3(-1.35, 0, -0.25), Vector3(1.0, 0.52, 0.6), 9.0)
	Mutfak.cuval(self, yk + Vector3(-1.4, 0.52, -0.22), Vector3(0.62, 0.34, 0.44), 14.0)
	Mutfak.cuval(self, yk + Vector3(-2.35, 0, -0.1), Vector3(0.64, 0.42, 0.46), -20.0)
	Stage.rope_coil(self, yk + Vector3(-1.5, 0.03, 0.85), 0.4, 4.0, 0.03)
	Mutfak.esya(self, "esya/el/esya_testi", yk + Vector3(-0.45, 0, 0.35), Vector3(0.24, 0.4, 0.24), 60.0)
	# İşçilerin ocağı: üç taş üstünde kazan, çevresinde kütük, kilim, kâse
	var oc := OCAK
	Mutfak.ates_basi(self, oc, PI * 0.2, 3, 0)
	var at := Node3D.new()
	add_child(at)
	at.position = oc
	Mutfak.yer_ocagi(at, 0.4, 3360)
	# Kuleden artan taş kırığı
	var yer: Array = []
	for i in 26:
		var a := rn.randf() * TAU
		var r := sqrt(rn.randf()) * 1.7
		yer.append([Vector3(20.8 + cos(a) * r * 1.3, QUAY_Y - 0.03 + maxf(0.0, 1.0 - r / 1.5) * 0.42 * rn.randf(), -12.4 + sin(a) * r), rn.randf_range(0.16, 0.42), rn.randf() < 0.4])
	once_k = get_child_count()
	Moloz.serp(self, yer, rn, "TasKirigi")
	Mutfak.kati(self, Vector3(3.0, 0.7, 2.2), Vector3(20.8, QUAY_Y + 0.35, -12.4))
	_santiyeye(once_k)


## Rıhtımın iki ucu (x ±126 ile ±254 arası çıplak kutuydu): iri kapak taşları, yosunlu yüz, toprak dili, ot. Az parçalı.
func _rihtim_ucu() -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 3440
	var kapak: Array = []
	var yuz: Array = []
	for yan: float in [-1.0, 1.0]:
		var x := 126.0
		while x < 254.0:
			var u := rn.randf_range(1.9, 3.2)
			kapak.append([Vector3(yan * (x + u * 0.5), QUAY_Y - 0.36, -0.84 + rn.randf_range(-0.03, 0.03)), Vector3(u - 0.02, 0.385 + rn.randf() * 0.02, 0.8), rn.randf_range(-0.6, 0.6), C_STONE.darkened(0.2 + rn.randf() * 0.16)])
			x += u
		for s in 3:
			x = 126.0 + s * 0.5
			while x < 254.0:
				var u := rn.randf_range(1.5, 2.8)
				yuz.append([Vector3(yan * (x + u * 0.5), 0.215 - s * 0.42, -0.63 + rn.randf_range(-0.04, 0.04)), Vector3(u - 0.025, 0.41, 0.32), rn.randf_range(-0.8, 0.8),
						C_STONE.darkened(0.26 + rn.randf() * 0.16).lerp(Color("3f4630"), [0.16, 0.62, 0.86][s])])
				x += u
	var once := get_child_count()
	Kit.yontma(self, kapak, false, "RihtimKapakUc")
	Kit.yontma(self, yuz, false, "RihtimYuzUc")
	for i in range(once, get_child_count()):
		(get_child(i) as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var nz := FastNoiseLite.new()
	nz.seed = 3352
	nz.frequency = 0.16
	nz.fractal_octaves = 3
	var h := func(px: float, pz: float) -> float:
		var sinir := -14.9 + nz.get_noise_2d(px, 0.0) * 2.6
		var k := smoothstep(sinir + 0.8, sinir - 0.7, pz)
		return ground_y(px, minf(pz, -16.2)) - 0.09 + (0.14 + nz.get_noise_2d(px * 6.0, pz * 6.0) * 0.05) * k * smoothstep(-18.9, -17.8, pz)
	var c := func(px: float, pz: float, _y: float, _s: float) -> Color:
		var t := Color("7d6a4c").lerp(Color("63523a"), clampf(0.5 + nz.get_noise_2d(px * 4.0, pz * 4.0), 0.0, 1.0))
		return t.lerp(Color("6a7a44"), smoothstep(-16.0, -18.2, pz + nz.get_noise_2d(px * 3.0 + 50.0, pz * 3.0) * 2.0) * 0.8)
	var kenar := func(px: float, pz: float) -> float: return maxf(QUAY_Y, float(h.call(px, pz)))
	for yan: float in [-1.0, 1.0]:
		var dil := LowPoly.terrain(minf(yan * 126.0, yan * 256.0), maxf(yan * 126.0, yan * 256.0), -19.0, -12.4, 104, 10, h, c, 1.0)
		var ortu := dil.get_node_or_null("ZeminOrtu")
		if ortu != null:
			dil.remove_child(ortu)
			ortu.free()
		dil.remove_from_group("lp_terrain")
		dil.set_meta("no_walk", true)
		dil.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(dil)
		Nature.ground_detail(self, Rect2(110.0 if yan > 0.0 else -254.0, -18.4, 144.0, 4.2), "grass", 0.55, 3441 + int(yan), kenar, func(px: float, pz: float) -> bool: return pz < -15.0 + nz.get_noise_2d(px, 0.0) * 2.6)
		Nature.ground_detail(self, Rect2(110.0 if yan > 0.0 else -254.0, -18.4, 144.0, 16.0), "pebble", 0.16, 3444 + int(yan), kenar)


func _water() -> void:
	var m := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(1400.0, 1200.0)
	pm.subdivide_width = 160
	pm.subdivide_depth = 140
	m.mesh = pm
	m.name = "Deniz"
	m.position = Vector3(0, 0.0, 560.0)
	# Boğaz suyu: akıntılı, kırışık, rıhtım taşında köpük (eskiden dümdüz mavi bir boya tabakasıydı)
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/shaders/water.gdshader")
	sh.set_shader_parameter("shallow_color", Color(0.15, 0.30, 0.36))
	sh.set_shader_parameter("deep_color", Color(0.06, 0.16, 0.24))
	sh.set_shader_parameter("foam_color", Color(0.78, 0.83, 0.84))
	sh.set_shader_parameter("under_color", Color(0.07, 0.20, 0.25))
	sh.set_shader_parameter("sky_tint", Color(0.62, 0.72, 0.80))
	sh.set_shader_parameter("fresnel_strength", 0.45)
	sh.set_shader_parameter("wave_height", 0.12)
	sh.set_shader_parameter("shore_z", -0.4)
	sh.set_shader_parameter("foam_width", 0.9)
	sh.set_shader_parameter("ripple", 0.19)
	sh.set_shader_parameter("glint", 0.6)
	sh.set_shader_parameter("flow", Vector2(0.9, 0.0))
	sh.set_shader_parameter("streaks", 0.06)
	m.material_override = sh
	add_child(m)
	# Boğaz iki yanda sürer (deniz ±700'de, karşı kıyıdan önce kesiliyordu); gölgelendirici dünya koordinatlı, ek yeri görünmez
	for yan: float in [-1.0, 1.0]:
		var um := MeshInstance3D.new()
		var up := PlaneMesh.new()
		up.size = Vector2(1500.0, 1200.0)
		up.subdivide_width = 24
		up.subdivide_depth = 20
		um.mesh = up
		um.name = "DenizUc"
		um.position = Vector3(yan * 1450.0, 0.0, 560.0)
		um.material_override = sh
		um.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		um.set_meta("no_walk", true)
		add_child(um)
	_rumeli_uclari()
	# Akıntıburnu kayaları (güneyde, +x)
	var kaya: Array = []
	for k in 6:
		var p := Vector3(120.0 + k * 9.0, -0.4, 40.0 + (k % 3) * 14.0)
		kaya.append([p + Vector3(0, -1.6, 0), 3.6 + (k % 2) * 1.2, false])
		kaya.append([p + Vector3(2.6, -1.5, 1.4), 2.2, false])
		Kit.kopuk(self, Vector3(p.x + 4.0, 0.07, p.z), Vector2(20.0, 11.0), 0.7)      # akıntı kayada köpürür (düz beyaz diskti)
	var kr := RandomNumberGenerator.new()
	kr.seed = 120
	Moloz.serp(self, kaya, kr, "Kaya")


## Rıhtımın ötesinde Rumeli kıyısının yüksekliği (|x| > 255): 255'te yamaçla aynı, uzaklaştıkça koy, burun ve sırt
static func rumeli_y(x: float, z: float) -> float:
	var d := maxf(absf(x) - 255.0, 0.0)
	var ac := smoothstep(0.0, 140.0, d)
	var kiyi := -5.0 + ac * (17.0 * sin(x * 0.0075 + 0.9) + 7.0 * sin(x * 0.021) - 4.0)      # su çizgisinin z'si
	var ic := z - (kiyi + 5.0) * smoothstep(-200.0, -40.0, z)      # yamaç kıyıyla birlikte girip çıkar, tepede düzelir
	var h := ground_y(x, minf(ic, -16.2))
	h += ac * smoothstep(-40.0, -230.0, z) * (16.0 + 13.0 * sin(x * 0.0065 + 2.0))
	h *= 1.0 - 0.45 * ac * exp(-pow((absf(x) - 620.0) / 70.0, 2.0))      # dere ağzı
	return lerpf(-2.6, h, smoothstep(kiyi + 5.0, kiyi - 7.0, z))


## Rumeli kıyısı rıhtımın iki ucundan öteye uzanır: yamaç x ±260'ta bıçakla kesilmiş gibi bitiyordu. Oyuncu ±256'dan öteye geçemez
func _rumeli_uclari() -> void:
	var hf := func(x: float, z: float) -> float: return rumeli_y(x, z)
	var cf := func(x: float, z: float, y: float, steep: float) -> Color:
		var c := Color("6a7a44").lerp(Color("8a7a58"), clampf(0.5 + 0.5 * sin(x * 0.05 + z * 0.03), 0.0, 1.0) * 0.5)
		c = c.lerp(Color("8f8062"), smoothstep(1.3, 0.5, y))      # çakıllı kıyı
		return c.darkened(clampf(steep * 0.5, 0.0, 0.25))
	var adim := 245.0 / 30.0      # yamacın ızgara satırları: ek yerinde basamak kalmaz
	var rn := RandomNumberGenerator.new()
	rn.seed = 3460
	var tur := {"mese_a": Vector2(0.65, 1.1), "mese_b": Vector2(0.7, 1.2), "mese_c": Vector2(0.6, 1.0), "fistik_cami": Vector2(0.6, 0.95), "ihlamur": Vector2(0.5, 0.9), "servi": Vector2(0.55, 1.0), "defne": Vector2(0.8, 1.3), "cali": Vector2(0.8, 1.9)}
	var xf := {}
	var rk := {}
	for t: String in tur:
		xf[t] = []
		rk[t] = []
	var uz := {"tac": [], "servi": []}
	var ur := {"tac": [], "servi": []}
	for yan: float in [-1.0, 1.0]:
		var uc := LowPoly.terrain(minf(yan * 254.0, yan * 1400.0), maxf(yan * 254.0, yan * 1400.0), -260.0, -260.0 + 36.0 * adim, 84, 36, hf, cf, 1.0)
		uc.name = "RumeliUc"
		var ortu := uc.get_node_or_null("ZeminOrtu")
		if ortu != null:
			uc.remove_child(ortu)
			ortu.free()
		uc.remove_from_group("lp_terrain")
		uc.set_meta("no_walk", true)
		add_child(uc)
		# Yakında gerçek ağaçlar, 170 m'den ötede karşı yakanın hafif ağaçları; koru koru
		var yer: Array[Vector2] = []
		for i in 1300:
			var yakin := i < 280
			var x := yan * (rn.randf_range(262.0, 430.0) if yakin else rn.randf_range(430.0, 1390.0))
			var z := -14.0 - pow(rn.randf(), 1.2) * 235.0
			var y := rumeli_y(x, z)
			if y < 1.6 or sin(x * 0.031 + z * 0.017) + sin(x * 0.013 - z * 0.041) < (0.1 if yakin else -0.1):
				continue
			var ara := 5.5 if yakin else 8.0
			var bos := true
			for o in yer:
				if o.distance_squared_to(Vector2(x, z)) < ara * ara:
					bos = false
					break
			if not bos:
				continue
			yer.append(Vector2(x, z))
			var ton := rn.randf_range(0.92, 1.12)
			if yakin:
				var t: String = ["mese_a", "mese_b", "mese_c", "fistik_cami", "ihlamur", "servi", "defne", "cali", "cali"][rn.randi() % 9]
				var s := rn.randf_range((tur[t] as Vector2).x, (tur[t] as Vector2).y)
				(xf[t] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU) * Basis.from_scale(Vector3.ONE * s), Vector3(x, y - 0.12, z)))
				(rk[t] as Array).append(_koru_ton(t, ton, rn.randf(), 1.0))
			elif rn.randf() < 0.25:
				var s := rn.randf_range(0.7, 1.2)
				(uz["servi"] as Array).append(Transform3D(Basis.from_scale(Vector3(3.0 * s, 12.0 * s, 3.0 * s)), Vector3(x, y - 0.5, z)))
				(ur["servi"] as Array).append(Color("2c4028").lerp(Color("3c5030"), rn.randf()))
			else:
				var s := rn.randf_range(5.0, 9.5)
				(uz["tac"] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU) * Basis.from_scale(Vector3(s * 1.1, s * rn.randf_range(0.75, 1.0), s)), Vector3(x, y - 0.6, z)))
				(ur["tac"] as Array).append(([Color("4a5a30"), Color("5c6236"), Color("41522d")][rn.randi() % 3] as Color).darkened(rn.randf() * 0.18))
	for t: String in tur:
		if not (xf[t] as Array).is_empty():
			Scenery.scatter(self, _koru_agaci(t), xf[t], rk[t], null, -1.0).set_meta("no_walk", true)      # oraya varılmaz: gövdeler katı değil
	for t: String in uz:
		var mm := Scenery.scatter(self, _uzak_agac(t == "servi"), uz[t], ur[t], LowPoly.vertex_color_material())
		mm.set_meta("no_walk", true)
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Uzak rıhtımın harç yerleri: tekne ve yanında kum yığını (karıcı ve kum hamalı: karadan_hamal.gd)
const HARC := [Vector3(-31.9, QUAY_Y, -9.5), Vector3(37.4, QUAY_Y, -9.7)]
const KUM := [Vector3(-29.4, QUAY_Y, -9.3), Vector3(40.0, QUAY_Y, -9.5)]
const KAGNI := Vector3(-41.6, QUAY_Y, -6.7)


## Rıhtımın ortası boş, kaldırımı tek düzeydi: araba izi, sonradan döşenmiş iri kapak taşları, sökülmüş yerler, kum ve harç yeri,
## taş yüklü kağnı. Hareketli hamallar karadan_hamal.gd'de.
func _rihtim_yolu(izler: Array) -> void:
	const Iz := preload("res://scripts/level/zemin_iz.gd")
	var rn := RandomNumberGenerator.new()
	rn.seed = 3410
	var duz := func(_x: float, _z: float) -> float: return QUAY_Y
	var g: Vector3 = Iz.gunes(self)
	Iz.teker(self, [Vector3(-124, 0, -7.6), Vector3(-104, 0, -7.0), Vector3(-86, 0, -7.7), Vector3(-66, 0, -6.6), Vector3(-50, 0, -6.9), Vector3(-36, 0, -6.6), Vector3(-26, 0, -7.4)], g, duz)
	Iz.teker(self, [Vector3(-80, 0, -6.4), Vector3(-66, 0, -7.4), Vector3(-54, 0, -6.2), Vector3(-45, 0, -6.8)], g, duz, 1.2)
	Iz.teker(self, [Vector3(39, 0, -7.0), Vector3(52, 0, -7.6), Vector3(68, 0, -6.8), Vector3(86, 0, -7.6), Vector3(104, 0, -6.9), Vector3(124, 0, -7.4)], g, duz)
	Iz.teker(self, [Vector3(56, 0, -6.2), Vector3(66, 0, -7.5), Vector3(78, 0, -6.4), Vector3(92, 0, -7.0)], g, duz, 1.2)
	# İri kapak taşlarıyla onarılmış yerler: sıra sıra, kenarı girintili, bir iki santim yüksek
	var kap: Array = []
	var x := -120.0
	while x < 120.0:
		x += rn.randf_range(4.0, 8.5)
		if absf(x) < 23.0 or (x > 26.0 and x < 37.0):
			continue
		var o := Vector3(x, QUAY_Y - 0.1, rn.randf_range(-12.6, -3.0))
		var don := rn.randf_range(-7.0, 7.0) + (90.0 if rn.randf() < 0.35 else 0.0)
		var ek := Basis(Vector3.UP, deg_to_rad(don))
		var ton := rn.randf_range(0.24, 0.42)
		var sicak := rn.randf()
		var z := 0.0
		for s in rn.randi_range(2, 5):
			var en := rn.randf_range(0.42, 0.7)
			var px := -rn.randf_range(0.9, 2.3)
			var son := rn.randf_range(0.9, 2.3)
			while px < son:
				var u := rn.randf_range(0.5, 1.05)
				if rn.randf() > 0.1:
					kap.append([o + ek * Vector3(px + u * 0.5, 0, z), Vector3(u - 0.03, 0.1 + rn.randf_range(0.006, 0.03), en - 0.03), don + rn.randf_range(-1.2, 1.2),
							C_STONE.darkened(ton + rn.randf_range(-0.06, 0.08)).lerp(Color("6f6a60") if sicak < 0.5 else Color("8a7350"), 0.3)])
				px += u
			z += en
	Kit.yontma(self, kap, false, "RihtimKapakYama")
	# Kaldırımı sökülmüş yerler: altındaki toprak, kenara yığılmış yuvarlak taşlar
	var sok: Array = []
	for t: Array in [[-45.0, -3.7], [-73.0, -8.9], [-98.0, -6.2], [54.6, -3.9], [84.0, -8.8]]:
		var o := Vector3(t[0], QUAY_Y + 0.004, t[1])
		Kit.taze_toprak(self, o, Vector2(rn.randf_range(2.2, 3.4), rn.randf_range(1.1, 1.7)), Color("6e5a3e"), 3411 + int(absf(o.x)))
		for i in 22:
			var a := rn.randf() * TAU
			var r := sqrt(rn.randf()) * 0.62
			sok.append([o + Vector3(1.9 + cos(a) * r, maxf(0.0, 0.62 - r) * 0.5 * rn.randf() - 0.02, 0.6 + sin(a) * r), rn.randf_range(0.14, 0.27), false])
	Moloz.serp(self, sok, rn, "SokulmusTas")
	# Toz ve kum: araba yolunda geniş açık bant, dökülen kum
	x = -122.0
	while x < 124.0:
		var u := rn.randf_range(7.0, 15.0)
		if absf(x) > 26.0:
			izler.append([Vector3(x, QUAY_Y + 0.004, -7.0 + rn.randf_range(-1.6, 1.6)), Vector2(u, rn.randf_range(2.2, 4.6)), Color(0.60, 0.51, 0.37, rn.randf_range(0.3, 0.55)), rn.randf_range(-0.12, 0.12)])
		if rn.randf() < 0.6 and absf(x) > 26.0:
			izler.append([Vector3(x + 3.0, QUAY_Y + 0.013, rn.randf_range(-12.5, -3.5)), Vector2(rn.randf_range(2.0, 5.0), rn.randf_range(1.2, 3.0)), Color(0.17, 0.15, 0.12, 0.4), rn.randf() * TAU])
		x += u * 0.62
	var sn := Node3D.new()      # inşaat eşyası ayrı düğümde: kasımda kalkar
	sn.name = "SantiyeYeri"
	add_child(sn)
	santiye.append(sn)
	var tah: Array = []
	for k in 2:
		var h: Vector3 = HARC[k]
		var q: Vector3 = KUM[k]
		Kit.kum_yigini(sn, q, 1.5, 0.68, Color("bfa676"), 3420 + k)
		TahtaKurek.kur(sn, q + Vector3(0.42, 0.20, 0.42), 35.0, Vector3(-17, 0, 9), 1.45)      # yığına saplı kürek
		Mutfak.kati(sn, Vector3(1.6, 0.5, 1.6), q + Vector3(0, 0.25, 0))
		izler.append([q + Vector3(0.1, 0.015, 0.4), Vector2(4.4, 3.6), Color(0.66, 0.56, 0.38, 0.75), 0.4])
		izler.append([h + Vector3(0.0, 0.016, 0.3), Vector2(3.0, 2.2), Color(0.74, 0.71, 0.64, 0.6), 0.0])
		# Harç teknesi: dört tahta, içinde yer yer ıslak harç
		tah.append([Vector3(1.6, 0.3, 0.04), h + Vector3(0, 0.15, 0.4), Color("7a6040"), Vector3(6, 0, 0)])
		tah.append([Vector3(1.6, 0.3, 0.04), h + Vector3(0, 0.15, -0.4), Color("6e5638"), Vector3(-6, 0, 0)])
		tah.append([Vector3(0.04, 0.3, 0.84), h + Vector3(0.78, 0.15, 0), Color("745a3a"), Vector3.ZERO])
		tah.append([Vector3(0.04, 0.3, 0.84), h + Vector3(-0.78, 0.15, 0), Color("6a5236"), Vector3.ZERO])
		var hr := Moloz.dolgu(sn, h + Vector3(0, 0.1, 0), 0.5, 0.12, Color("a59f92"), 0, 3430 + k)
		hr.scale = Vector3(1.45, 1.0, 0.72)
		Mutfak.kati(sn, Vector3(1.6, 0.35, 0.85), h + Vector3(0, 0.17, 0))
		Mutfak.kova(sn, h + Vector3(-1.15, 0, 0.35), 0.17, 0.3, Color("4a5a5c"))
		Mutfak.fici(sn, h + Vector3(-1.35, 0, -0.65), 40.0 * k)
		Mutfak.cuval(sn, h + Vector3(-0.3, 0, -1.05), Vector3(0.62, 0.4, 0.44), 12.0 + 50.0 * k)
	Mutfak.kalaslar(sn, tah)
	# Taş yüklü kağnı kuleye dönük (+x), iki öküzü koşulu
	var fr := Transform3D(Basis(Vector3.UP, deg_to_rad(-92.0)), KAGNI)
	if HayvanModel.var_mi("okuz") and GModel.koy(sn, "kagni2", fr * Vector3(0, 0, -0.85), 88.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.85})) != null:
		load("res://scripts/level/thrace_road.gd").gulle_arabasi_kos(sn, [fr])
		Kit.yontma(sn, [[fr * Vector3(-0.3, 0.8, 0.5), Vector3(0.5, 0.42, 0.84), -90.0, C_STONE.darkened(0.12)], [fr * Vector3(0.31, 0.8, 0.44), Vector3(0.54, 0.46, 0.76), -86.0, C_STONE.darkened(0.2)],
				[fr * Vector3(0.0, 0.8, -0.42), Vector3(1.05, 0.4, 0.6), -91.0, C_STONE.darkened(0.08)], [fr * Vector3(0.05, 1.24, 0.42), Vector3(0.7, 0.36, 0.5), -80.0, C_STONE.darkened(0.16)]])
		Mutfak.kati(sn, Vector3(3.2, 1.4, 1.9), fr * Vector3(0, 0.7, 0))
		Mutfak.kati(sn, Vector3(2.2, 1.5, 2.3), fr * Vector3(0, 0.75, -4.6))
		Crowd.idle_vary(Crowd.place(sn, [[Transform3D(Basis(Vector3.UP, -2.11), fr * Vector3(-1.75, 0, -3.4)), {"side": "C", "coat": Color("6a5040"), "hat": "turban", "tip": "osm_azap", "pose": "dinle"}],
				[Transform3D(Basis(Vector3.UP, 1.03), fr * Vector3(-2.35, 0, -2.4)), {"side": "C", "coat": Color("7a6a50"), "hat": "turban", "tip": "osm_esnaf", "pose": "sohbet_el"}]], false, false), {"max_mm": 2, "turn": 0.25})
	# Kağnının ardında indirilmiş taşlar (sırık hamalları buraya getirir)
	Kit.yontma(sn, [[Vector3(-46.6, QUAY_Y, -9.7), Vector3(0.68, 0.4, 0.44), 8.0, C_STONE.darkened(0.14)], [Vector3(-47.4, QUAY_Y, -9.75), Vector3(0.7, 0.42, 0.46), -5.0, C_STONE.darkened(0.2)],
			[Vector3(-47.0, QUAY_Y + 0.41, -9.7), Vector3(0.66, 0.38, 0.44), 3.0, C_STONE.darkened(0.08)]])


const LEKE_RENK := [Color(0.80, 0.77, 0.69, 0.42), Color(0.27, 0.21, 0.14, 0.5), Color(0.13, 0.12, 0.10, 0.42)]      # kireç, çamur, ıslaklık


## Rıhtımın iki ucu (30–115 m; düz kahverengi bir şeritti): bağlı kayıklar, indirilmiş yük, taş ve kereste istifi, iş başında ya da
## konuşan işçiler, ıslak taş. Yükler çoklu ağda: her cins tek çizim. izler: leke listesine eklenir
func _uzak_rihtim(izler: Array) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 3395
	var fc: Array = []
	var cv: Array = []
	var sn: Array = []
	var tas: Array = []
	var tom: Array = []
	var kisi: Array = []
	var yt := Node3D.new()      # hisarın taşları: kasımda kalkar
	yt.name = "SantiyeTasi"
	add_child(yt)
	santiye.append(yt)
	var koy := func(l: Array, p: Vector3, boy: Vector3, yaw: float) -> void:
		l.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(boy), p + Vector3(0, boy.y * 0.5, 0)))
	var xs := [-29.0, -39.5, -50.0, -62.0, -75.0, -90.0, -107.0, 40.5, 50.0, 61.5, 74.0, 90.0, 108.0, -131.0, -158.0, -192.0, -226.0, 133.0, 161.0, 194.0, 229.0]
	for k in xs.size():
		for sira in 2:
			var o := Vector3(float(xs[k]) + rn.randf_range(-1.5, 1.5) + sira * 4.6, QUAY_Y, -3.4 - rn.randf() * 1.4 if sira == 0 else -10.6 - rn.randf() * 1.6)
			match (k + sira * 2) % 4:
				0:
					for i in 6:
						var b := rn.randf_range(0.9, 1.05)
						var fp := o + Vector3((i % 3 - 1) * 0.8 + 0.3 * (i / 3) + rn.randf_range(-0.05, 0.05), 0, (i / 3) * 0.76)
						var fy := rn.randf() * TAU
						if i == 5:      # sonuncusu yan yatmış (altısı da aynı boyda dimdik duruyordu)
							fc.append(Transform3D(Basis(Vector3.UP, 0.25 * sin(fy)) * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(0.66, 0.92, 0.66)), fp + Vector3(0.1, 0.325, 0.2)))
							continue
						koy.call(fc, fp, Vector3(0.7, 0.95 * [1.0, 0.86, 1.06, 0.93, 1.0][i], 0.7) * b * [1.0, 0.9, 1.04, 0.96, 1.06][i], fy)
					koy.call(cv, o + Vector3(-1.5, 0, 0.5), Vector3(0.66, 0.44, 0.46), rn.randf() * TAU)
					Mutfak.kati(self, Vector3(2.6, 0.95, 1.5), o + Vector3(0.1, 0.47, 0.38))
				1:
					for i in 7:
						var kat := 0 if i < 4 else (1 if i < 6 else 2)
						tas.append([o + Vector3((i % 2 - 0.5) * 1.12 if kat < 2 else 0.1, kat * 0.5, ([-0.4, -0.4, 0.42, 0.42, 0.0, 0.05, 0.02][i])), Vector3(rn.randf_range(0.9, 1.08), 0.5, rn.randf_range(0.66, 0.78)),
								rn.randf_range(-9.0, 9.0), C_STONE.darkened(0.08 + rn.randf() * 0.2)])
					Mutfak.kati(yt, Vector3(2.2, 1.1, 1.6), o + Vector3(0, 0.55, 0))
				2:
					for i in 9:
						var kat := 0 if i < 4 else (1 if i < 7 else 2)
						var oz: float = (float(i - int([0, 4, 7][kat])) - (3 - kat) * 0.5) * 0.33
						tom.append([o + Vector3(-2.1 + rn.randf_range(-0.3, 0.2), 0.15 + kat * 0.27, oz), o + Vector3(2.1 + rn.randf_range(-0.2, 0.3), 0.15 + kat * 0.27, oz + rn.randf_range(-0.04, 0.04)), rn.randf_range(0.13, 0.165)])
					Mutfak.kati(self, Vector3(4.3, 0.85, 1.5), o + Vector3(0, 0.42, 0))
				3:
					koy.call(sn, o, Vector3(1.05, 0.56, 0.62), rn.randf_range(-0.2, 0.2))
					koy.call(sn, o + Vector3(1.2, 0, 0.15), Vector3(0.92, 0.5, 0.58), rn.randf_range(-0.3, 0.3))
					koy.call(sn, o + Vector3(0.45, 0.55, 0.02), Vector3(0.9, 0.46, 0.55), rn.randf_range(-0.2, 0.2))
					for i in 4:
						koy.call(cv, o + Vector3(-0.95 - 0.5 * (i % 2), 0.36 * (i / 3), -0.35 + 0.42 * (i % 3)), Vector3(0.66, 0.4, 0.46), rn.randf() * TAU)
					Mutfak.kati(self, Vector3(3.2, 0.9, 1.1), o + Vector3(0, 0.45, 0))
			izler.append([o + Vector3(rn.randf_range(-1.0, 1.0), 0.004 + 0.002 * sira, 0.8), Vector2(rn.randf_range(4.0, 7.0), rn.randf_range(2.4, 3.6)), LEKE_RENK[1], rn.randf_range(-0.3, 0.3)])
			# İşçiler: yükün yanında ikişer (biri anlatır, biri dinler), birkaçı oturmuş
			if (k + sira) % 2 == 0:
				var kp := o + Vector3(rn.randf_range(2.2, 2.8), 0, rn.randf_range(0.6, 1.3))
				var yon := rn.randf() * TAU
				var tip: Array = [["osm_isci", "osm_azap"], ["osm_esnaf", "osm_isci"], ["osm_esnaf", "osm_azap"]][k % 3]      # kareli sarıklı usta harç teknesinin başında: aynı yüz iki adım ötede olmasın
				var poz: Array = [["sohbet_iki_el", "dinle"], ["sohbet_el", "goge_bak"], ["sit_ground", "sit_ground"]][(k + sira * 2) % 3]
				for i in 2:
					var d := Vector3(sin(yon), 0, cos(yon)) * (0.55 if i == 0 else -0.55)
					kisi.append([Transform3D(Basis(Vector3.UP, atan2(-d.x, -d.z) + rn.randf_range(-0.25, 0.25)), kp + d), {"side": "C", "coat": [Color("8a6a4a"), Color("6a5040"), Color("7a6a50"), Color("4a5a6a")][(k + i) % 4], "hat": "turban", "tip": tip[i], "pose": poz[i]}])
		# Kenarda ıslak taş: kayıktan inen, kovadan dökülen su
		izler.append([Vector3(float(xs[k]) + rn.randf_range(-2.0, 3.0), QUAY_Y + 0.009, -1.9), Vector2(rn.randf_range(5.0, 9.0), 2.0), LEKE_RENK[2], 0.0])
		izler.append([Vector3(float(xs[k]) + rn.randf_range(1.0, 5.0), QUAY_Y + 0.011, -7.4), Vector2(rn.randf_range(6.0, 11.0), rn.randf_range(1.4, 2.4)), LEKE_RENK[1], rn.randf_range(-0.12, 0.12)])
	Mutfak.coklu(self, "esya_fici", fc)
	Mutfak.coklu(self, "esya_barut_torbasi", cv, {"duz": true, "doygunluk": 0.45, "ton": Color(0.95, 0.88, 0.74)})
	Mutfak.coklu(self, "seri/sandik", sn, {"duz": true, "doygunluk": 0.25, "ton": Color(0.74, 0.66, 0.56)})
	Kit.kaba(yt, tas, "UzakTas")
	Mutfak.direkler(self, tom, Color("7b603f"), 3396)
	Crowd.idle_vary(Crowd.place(self, kisi, false, false), {"max_mm": 4, "turn": 0.25})
	Crowd.yumusak(self, kisi)
	# Rıhtıma bağlı yük kayıkları: oturakları, yatık kürekleri, içinde yük; baştan ve kıçtan halatla kazığa
	var ks := [{"z": -3.4, "w": 0.1, "top": 0.95, "bottom": 0.4}, {"z": -1.0, "w": 1.0, "top": 0.75, "bottom": -0.1}, {"z": 1.4, "w": 0.95, "top": 0.75, "bottom": -0.1},
			{"z": 3.4, "w": 0.1, "top": 1.0, "bottom": 0.5}]
	var govde := LowPoly.hull(ks, Color("4a3422"), Color("6a4a2c"), 0.6)
	var otur: Array = []
	var kurek: Array = []
	var kazik: Array = []
	var yuk: Array = []
	for i in 12:
		var bx: float = [-27.0, -37.5, -55.0, -71.0, -99.0, 42.0, 56.0, 84.0, -138.0, -199.0, 141.0, 188.0][i]
		var t := Transform3D(Basis(Vector3.UP, PI * 0.5 + rn.randf_range(-0.05, 0.05)), Vector3(bx, -0.15, 1.05 + rn.randf() * 0.2))
		var g := govde.duplicate() as Node3D
		add_child(g)
		g.transform = t
		g.set_meta("no_walk", true)
		for oz: float in [-1.5, 0.1, 1.6]:
			otur.append([Vector3(1.7, 0.05, 0.24), t * Vector3(0, 0.5, oz), Color("8a6a46").darkened(rn.randf() * 0.2), Vector3(0, rad_to_deg(t.basis.get_euler().y), 0)])
		otur.append_array(Kit.kayik_tahta(ks, 0.31, [], t))
		for s: float in [-1.0, 1.0]:
			kurek.append([t * Vector3(s * 0.42, 0.57, -2.0), t * Vector3(s * 0.5, 0.6, 1.9), 0.03])
		if i % 2 == 0:
			yuk.append(Transform3D(t.basis * Basis.from_scale(Vector3(0.62, 0.42, 0.46)), t * Vector3(0.1, 0.32, 0.85)))
			yuk.append(Transform3D(t.basis * Basis.from_scale(Vector3(0.6, 0.4, 0.44)), t * Vector3(-0.2, 0.31, -0.7)))
		for s: float in [-1.0, 1.0]:
			var kz := Vector3(bx + s * 4.3, QUAY_Y, -1.25)
			kazik.append([kz - Vector3(0, 0.1, 0), kz + Vector3(0.02, 0.62, 0), 0.15])
			Stage.rope(self, t * Vector3(0, 0.86, s * 3.1), kz + Vector3(0, 0.42, 0.1), 0.12, 0.024)
	govde.free()
	Mutfak.kalaslar(self, otur)
	Mutfak.direkler(self, kurek, Color("9a7a52"), 3397)
	Mutfak.direkler(self, kazik, Color("54422f"), 3398)
	Mutfak.coklu(self, "esya_barut_torbasi", yuk, {"duz": true, "doygunluk": 0.45, "ton": Color(0.9, 0.82, 0.68)})


## Halil Paşa'nın kulesi: dolu silindir gövde (katı), tepede döşeme ve mazgal halkası; ön mazgalda dört taşlık yuva
func _tower() -> void:
	var body := Props.cyl(self, TOWER_R, TOP_Y - QUAY_Y, TOWER + Vector3(0, (TOP_Y + QUAY_Y) * 0.5, 0), Color.WHITE, Vector3.ZERO, 24)
	# Hisar moloz taş örgüdür (kesme taş ve tuğla hatılı Bizans surunun işi)
	Props.set_pattern(body, C_STONE.lightened(0.3), "rubble")
	body.visible = false      # çarpışması kalır; görünen: şevli, lekeli, hatıl delikli örgü (düz boru gibiydi)
	Kit.orgu_kule(self, TOWER, TOWER_R, QUAY_Y - 0.1, TOP_Y, C_STONE.lightened(0.3), 3371, 0.16)
	_mazgal_pencere(TOWER, TOWER_R, [[-2.2, 9.2], [-0.75, 5.4], [0.55, 10.6], [0.95, 6.2], [2.1, 9.6]])
	Props.make_solid(body)
	body.set_meta("no_climb", true)
	# Mazgallar (ön yüzde yuva boşluğu)
	var dis_t: Array = []      # tek ağ: kenarı kırık yontma dişler (düz kutuydu)
	for i in 24:
		var a := TAU * i / 24.0
		var p := TOWER + Vector3(sin(a) * (TOWER_R - 0.5), TOP_Y + 0.6, cos(a) * (TOWER_R - 0.5))
		if p.z > TOWER.z + TOWER_R - 2.5 and absf(p.x) < 3.6:
			continue
		var mb := Props.box(self, Vector3(1.3, 1.2, 0.9), p, C_STONE.darkened(0.08), Vector3(0, rad_to_deg(a), 0))
		Props.make_solid(mb)
		mb.visible = false
		for k in 2:
			dis_t.append([p + Vector3(0, -0.6 + k * 0.62, 0), Vector3(1.3 - 0.06 * k, 0.62 - 0.04 * (i % 2) * k, 0.9), rad_to_deg(a) + (i % 3 - 1) * 1.2, C_STONE.darkened(0.12 + 0.05 * ((i + k) % 3))])
	Kit.yontma(self, dis_t, false, "KuleDis")
	dis_t = []
	# Kasımda biter: üstüne daha dar bir gövde yükselir, üç kulenin en yükseği Halil Paşa'nınkidir (sahibinin kararı; gerçekte de
	# kıyıdaki kule en yüksektir). Ağustosta oyuncu daha bu katın dibinde çalışır.
	var ust := Node3D.new()
	ust.name = "KuleUstKat"
	ust.visible = false
	add_child(ust)
	_bitmis.append(ust)
	const UST_R := 6.4
	const UST_Y := 24.5
	Kit.orgu_kule(ust, TOWER, UST_R, TOP_Y - 0.3, UST_Y, C_STONE.lightened(0.28), 3377, 0.12)
	var ud: Array = []
	for i in 16:
		var a := TAU * i / 16.0
		for k in 2:
			ud.append([TOWER + Vector3(sin(a) * (UST_R - 0.45), UST_Y - 0.1 + k * 0.6, cos(a) * (UST_R - 0.45)), Vector3(1.3 - 0.06 * k, 0.62, 0.85), rad_to_deg(a) + (i % 3 - 1) * 1.2, C_STONE.darkened(0.1 + 0.05 * ((i + k) % 3))])
	Kit.yontma(ust, ud, false, "UstDis")
	# Yuvanın altındaki taş sırası (yuvalar bu sıranın üstünde)
	Props.box(self, Vector3(7.0, 0.3, 1.0), Vector3(0, TOP_Y + 0.0, TOWER.z + TOWER_R - 0.6), C_STONE.darkened(0.15))
	# Perde duvar: kuleden yamaca (doğu ucu Zağanos kulesinin içine kadar: arada iki buçuk metre açıklık kalıyordu)
	var yarim_t: Array = []      # örülmekte olan sıralar
	var bitmis_t: Array = []     # kasımdaki mazgallar
	# Sonraki üç parça hisarın tepedeki suru: iki yamaç kulesini arkadan bağlar (hisarın arkası açıktı); örgüsü bitmiş
	for spec in [[Vector3(TOWER_R, 0, -2.0), Vector3(72.6, 0, -62.0)], [Vector3(-TOWER_R, 0, -2.0), Vector3(-70.0, 0, -58.0)],
			[Vector3(-74.0, 0, -65.0) - TOWER, TEPE_KULE[0], true], [(TEPE_KULE[0] as Vector3) - TOWER, TEPE_KULE[1], true], [(TEPE_KULE[1] as Vector3) - TOWER, Vector3(76.0, 0, -71.5), true]]:
		var a: Vector3 = TOWER + (spec[0] as Vector3)
		var b: Vector3 = spec[1]
		# Yamaca basamak basamak tırmanan parçalar: her parça kendi en alçak zeminine kadar iner, üstte mazgallar
		var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
		var n := 10
		var perde: Array = []
		var eksik := RandomNumberGenerator.new()
		eksik.seed = 3372 + int(b.x)
		for k in n:
			var p0 := a.lerp(b, float(k) / n)
			var p1 := a.lerp(b, float(k + 1) / n)
			var mid := (p0 + p1) * 0.5
			var seg := Vector2(p1.x - p0.x, p1.z - p0.z).length() + 0.3
			var lo := minf(ground_y(p0.x, minf(p0.z, -16.2)), ground_y(p1.x, minf(p1.z, -16.2))) - 2.0
			var top := maxf(ground_y(p0.x, minf(p0.z, -16.2)), ground_y(p1.x, minf(p1.z, -16.2))) + 9.0
			var w := Props.box(self, Vector3(3.0, top - lo, seg), Vector3(mid.x, (top + lo) * 0.5, mid.z), Color.WHITE, Vector3(0, yaw, 0))
			Props.set_pattern(w, C_STONE.lightened(0.22), "rubble")
			Props.make_solid(w)          # perde duvarın içinden yürünmez
			w.visible = false
			perde.append([mid, yaw, 3.0, seg, lo, top, lo + 2.0])
			if k >= 6 and (spec as Array).size() < 3:      # uçta örgü sürüyor: diş yok, sıralar yarım, taşlar üstünde bekliyor (sur çizgisi cetvel gibiydi)
				for j in 7:
					if eksik.randf() < 0.3:
						continue
					var mq := p0.lerp(p1, (j + 0.5) / 7.0)
					for s in 1 + eksik.randi() % 3:
						yarim_t.append([Vector3(mq.x, top - 0.02 + s * 0.42, mq.z), Vector3(eksik.randf_range(1.6, 2.8), 0.42, seg / 7.0 * eksik.randf_range(0.8, 1.0)), yaw + eksik.randf_range(-3.0, 3.0), C_STONE.darkened(0.06 + eksik.randf() * 0.2)])
				for j in 3:
					var mp := p0.lerp(p1, (j + 0.5) / 3.0)
					bitmis_t.append([Vector3(mp.x, top - 0.02, mp.z), Vector3(3.2, 1.0 + 0.12 * ((j + k) % 3), 1.0), yaw, C_STONE.darkened(0.06 + 0.05 * ((j * 2 + k) % 3))])
				continue
			for j in 3:
				var mp := p0.lerp(p1, (j + 0.5) / 3.0)
				dis_t.append([Vector3(mp.x, top - 0.02, mp.z), Vector3(3.2, 1.0 + 0.12 * ((j + k) % 3), 1.0), yaw, C_STONE.darkened(0.1 + 0.05 * ((j * 2 + k) % 3))])
		Kit.orgu_duvar(self, perde, C_STONE.lightened(0.24), 3373 + int(b.x))
	# Tepe surunun iki köşesinde küçük yuvarlak kule (duvarın köşede açılan ağzını da örter)
	for c: Vector3 in TEPE_KULE:
		var ky := ground_y(c.x, c.z)
		var kg := Props.cyl(self, 3.6, 15.0, Vector3(c.x, ky + 5.0, c.z), Color.WHITE, Vector3.ZERO, 16)
		kg.visible = false
		Props.make_solid(kg)
		kg.set_meta("no_climb", true)
		Kit.orgu_kule(self, Vector3(c.x, 0, c.z), 3.6, ky - 2.0, ky + 12.5, C_STONE.lightened(0.26), 3420 + int(c.x), 0.2)
		_mazgal_pencere(Vector3(c.x, ky, c.z), 3.6, [[0.0, 7.4], [PI, 7.4], [PI + 0.9, 4.6]])
		for i in 9:
			var a := TAU * i / 9.0
			dis_t.append([Vector3(c.x + sin(a) * 3.15, ky + 12.48, c.z + cos(a) * 3.15), Vector3(1.3, 1.05 + 0.1 * (i % 3), 0.8), rad_to_deg(a), C_STONE.darkened(0.08 + 0.05 * (i % 3))])
	Kit.yontma(self, dis_t, false, "SurDis")
	_iki_hal(yarim_t, bitmis_t, "SurUst")
	var ka := TOWER + Vector3(-TOWER_R, 0, -2.0)
	_hisar_kapisi(ka.lerp(Vector3(-70.0, 0, -58.0), 0.25), Vector3(-70.0, 0, -58.0) - ka)
	_hisar_kapisi((TEPE_KULE[0] as Vector3).lerp(TEPE_KULE[1], 0.45), (TEPE_KULE[1] as Vector3) - (TEPE_KULE[0] as Vector3), true)      # dağ kapısı


## Hisarın rıhtıma bakan kapısı (surda hiç kapı yoktu): kapalı iki kanat, dövme demir kuşak ve kabara, taş söve, üstünde iri atkı
## ve boşaltma taşları, önünde basamaklı eşik. o: surun ekseninde kapının ortası, yon: surun yönü, dag: yüzü tepeye bakar
func _hisar_kapisi(o: Vector3, yon: Vector3, dag := false) -> void:
	var u := Vector3(yon.x, 0, yon.z).normalized()
	var n := Vector3(-u.z, 0, u.x)
	if (n.z < 0.0) != dag:
		n = -n
	u = Vector3.UP.cross(n)
	var yd := rad_to_deg(atan2(n.x, n.z))
	var yer := Vector3(o.x, 0, o.z) + n * 1.74      # sur yüzü dibe doğru dışa eğik: 1,5'te kanatların alt üçte biri duvarın içindeydi
	var tb := -INF      # eşik: önündeki yamacın en yüksek yeri
	for s: float in [-1.6, 0.0, 1.6]:
		var q := yer + u * s + n * 0.5
		tb = maxf(tb, ground_y(q.x, q.z))
	yer.y = tb + 0.06
	var tas: Array = []
	for s: float in [-1.0, 1.0]:
		for j in 5:
			var en := 0.62 if j % 2 == 0 else 0.44
			tas.append([yer + u * s * (1.25 + en * 0.5) + Vector3(0, j * 0.56, 0) + n * 0.02, Vector3(en, 0.55, 1.1), yd, C_STONE.darkened(0.1 + 0.09 * ((j * 2 + int(s) + 1) % 3))])
	tas.append([yer + Vector3(0, 2.8, 0) + n * 0.04, Vector3(3.5, 0.5, 1.18), yd, C_STONE.darkened(0.08)])
	for j in 5:
		tas.append([yer + u * (j - 2) * 0.62 + Vector3(0, 3.31, 0) + n * 0.02, Vector3(0.6, 0.42 + 0.1 * (2 - absi(j - 2)), 1.04), yd, C_STONE.darkened(0.12 + 0.1 * (j % 2))])
	for k in 3:      # eşik ve iki basamak
		tas.append([yer + n * (0.55 + k * 0.42) - Vector3(0, 0.62 + k * 0.2, 0), Vector3(3.3 + k * 0.5, 0.62, 0.5 + (0.5 if k == 0 else 0.0)), yd, C_STONE.darkened(0.16 + 0.04 * k)])
	Kit.yontma(self, tas, false, "HisarKapi")
	var tah: Array = []
	for i in 8:
		tah.append([Vector3(0.302, 2.8, 0.1), yer + u * (i - 3.5) * 0.312 + Vector3(0, 1.4, 0) + n * (0.09 + 0.006 * (i % 3)), Color("5a4129").darkened(0.05 * ((i * 5) % 4)), Vector3(0, yd, 0)])
	for y: float in [0.42, 1.4, 2.38]:
		for s: float in [-1.0, 1.0]:
			tah.append([Vector3(1.18, 0.11, 0.03), yer + u * s * 0.625 + Vector3(0, y, 0) + n * 0.165, Color("2b2826"), Vector3(0, yd, 0)])
	tah.append([Vector3(0.05, 2.8, 0.05), yer + Vector3(0, 1.4, 0) + n * 0.16, Color("33241a"), Vector3(0, yd, 0)])
	Mutfak.kalaslar(self, tah)
	var kb: Array = []
	for y: float in [0.42, 1.4, 2.38]:
		for i in 8:
			kb.append([yer + u * (i - 3.5) * 0.312 + Vector3(0, y, 0) + n * 0.17, yer + u * (i - 3.5) * 0.312 + Vector3(0, y, 0) + n * 0.205, 0.028])
	Mutfak.direkler(self, kb, Color("3a3632"), 3450)
	Mutfak.kati(self, Vector3(3.6, 0.62, 1.4), yer + n * 0.7 - Vector3(0, 0.31, 0), yd)


## Ağustosta örülen, kasımda bitmiş taş sıraları: ilki şantiyeyle kalkar, ikincisi o zaman görünür
func _iki_hal(yarim: Array, bitmis: Array, ad: String) -> void:
	var y := Node3D.new()
	y.name = ad + "Yarim"
	add_child(y)
	santiye.append(y)
	Kit.yontma(y, yarim, false, "Sira")
	var b := Node3D.new()
	b.name = ad + "Bitmis"
	add_child(b)
	b.visible = false
	_bitmis.append(b)
	Kit.yontma(b, bitmis, false, "Dis")


## Kulenin ok yarıkları: karanlık yarık, taş söveler, üstte lento (düz silindir gövdede ölçek duygusu yoktu). l: [[açı, y], …]
func _mazgal_pencere(c: Vector3, r: float, l: Array) -> void:
	var tas: Array = []
	for i in l.size():
		var a: float = l[i][0]
		var p := c + Vector3(sin(a) * r, float(l[i][1]), cos(a) * r)
		var dis := Vector3(sin(a), 0, cos(a))
		var yan := Vector3(cos(a), 0, -sin(a))
		var yd := rad_to_deg(a)
		Props.box(self, Vector3(0.3, 1.3, 0.12), p + Vector3(0, 0.65, 0), Color("14110e"), Vector3(0, yd, 0))
		for s: float in [-1.0, 1.0]:
			for k in 3:
				tas.append([p + yan * s * (0.29 + 0.03 * ((k + i) % 2)) + Vector3(0, k * 0.44, 0) - dis * 0.02, Vector3(0.3 + 0.08 * ((k + i) % 2), 0.43, 0.22), yd, C_STONE.darkened(0.12 + 0.05 * ((k * 2 + i) % 3))])
		tas.append([p + Vector3(0, 1.3, 0), Vector3(1.05, 0.3, 0.26), yd, C_STONE.darkened(0.1)])
		tas.append([p - Vector3(0, 0.2, 0), Vector3(1.0, 0.2, 0.28), yd, C_STONE.darkened(0.18)])
	Kit.yontma(self, tas, false, "Sove")


## İskele: kulenin ön yüzünde, dikmeler ve kirişler; 2. kat döşemesi (merdivenle), üstte altı kalaslı yürüme yolu.
## Serbest tırmanış dikme demetinde (x CLIMB_X): görünmez katı bir yüzey, önünde dikme ve kirişler.
func _scaffold() -> void:
	var z0 := -23.4
	var z1 := -19.4
	# Dikmeler ve yatay kirişler
	var dik: Array = []      # ASCI 44: dikmeler altı kenarlı düz borularıydı; yontulmuş ağaç
	for x: float in [-10.0, -6.0, -2.0, 2.0]:
		for z: float in [z0 + 0.2, z1]:
			dik.append([Vector3(x, QUAY_Y - 0.05, z), Vector3(x, WALK_Y + 1.2, z), 0.1])
			Mutfak.kati(self, Vector3(0.18, WALK_Y - QUAY_Y + 1.2, 0.18), Vector3(x, (WALK_Y + QUAY_Y) * 0.5 + 0.6, z)).remove_meta("no_climb")
	# Yatay kirişler tek ağda (yayma P3: ~40 ayrı çizimdi; şantiyeye eklenen aletlerin ve zemin ayrıntısının çizimini karşılar)
	# Kirişler yuvarlak sırık (cetvel gibi düz çıtaydı): uçları taşar, hafif eğri; dikmeye urganla bağlı
	var kir: Array = []
	var y := QUAY_Y + 1.2
	var ks := 0
	while y < WALK_Y:
		kir.append([Vector3(-10.35 - 0.12 * (ks % 3), y + 0.03 * (ks % 2), z1 + 0.13), Vector3(2.3 + 0.1 * (ks % 2), y - 0.03 * (ks % 3 - 1), z1 + 0.13), 0.052])
		kir.append([Vector3(CLIMB_X - 1.0, y, z0 - 0.05), Vector3(CLIMB_X - 1.0, y + 0.04 * (ks % 2), z1 + 0.3), 0.05])
		if ks < 4:      # oyuncunun göz hizasındaki düğümler
			for x: float in [-10.0, -6.0, -2.0, 2.0]:
				Stage.rope_wrap(self, Vector3(x, y, z1 + 0.05), 0.135, -0.07, 0.08, 3.0, 0.014)
		y += 1.2
		ks += 1
	Mutfak.direkler(self, kir, Color("7a5634"), 23)
	# 2. kat döşemesi
	var deck := Props.solid(self, Vector3(12.4, 0.2, z1 - z0), Vector3(-4.0, DECK2_Y - 0.1, (z0 + z1) * 0.5), Color.WHITE)
	(deck.get_child(0) as Node3D).visible = false
	deck.set_meta("adim", "wood")
	deck.set_meta("ground", true)      # görünen döşemeyle aynı yükseklik (Unclip.standable)
	# Döşeme: yan yana dizilmiş, uçları denk gelmeyen kalaslar; altında üç taşıyıcı sırık (tek parça turuncu levhaydı)
	var dos: Array = []
	for k in 48:
		var kr := fposmod(sin(k * 12.99) * 43758.5, 1.0)
		dos.append([Vector3(z1 - z0 + 0.1 + 0.25 * kr, 0.055, 0.245), Vector3(-10.2 + (k + 0.5) * 12.4 / 48.0, DECK2_Y - 0.0275 - 0.006 * (k % 2), (z0 + z1) * 0.5 + 0.1 * (kr - 0.3)),
			C_WOOD.darkened(0.08 + 0.22 * kr), Vector3(0, 90, 0)])
	Mutfak.kalaslar(self, dos)
	Mutfak.direkler(self, [[Vector3(-10.4, DECK2_Y - 0.13, z0 + 0.5), Vector3(2.4, DECK2_Y - 0.12, z0 + 0.5), 0.075],
		[Vector3(-10.5, DECK2_Y - 0.12, (z0 + z1) * 0.5), Vector3(2.3, DECK2_Y - 0.13, (z0 + z1) * 0.5), 0.07],
		[Vector3(-10.4, DECK2_Y - 0.13, z1 - 0.18), Vector3(2.45, DECK2_Y - 0.12, z1 - 0.18), 0.075]], Color("5e4630"), 24)
	# Merdiven 1 (rıhtım → 2. kat)
	ladder1 = Ladder.new(DECK2_Y - QUAY_Y + 0.6, 12.0, Color("6a4a2c"))
	ladder1.position = Vector3(-4.0, QUAY_Y, z1 + (DECK2_Y - QUAY_Y + 0.6) * sin(deg_to_rad(12.0)) + 0.1)
	add_child(ladder1)
	# Merdiven 2 (2. kat → yürüme yolu): bölümde kırılır
	ladder2 = Node3D.new()
	add_child(ladder2)
	ladder2.position = Vector3(-6.5, DECK2_Y, z1 - 0.6)
	for sx: float in [-0.35, 0.35]:
		# Sırıklar basamakların eğiminde (8° yatıktı: basamaklar dipte sırıkların yarım metre önünde havada kalıyordu)
		_mer_parca(Ladder.DIKME_R, 8.4, Vector3(sx, 4.2, -0.252), Color("6a4a2c"), Vector3(-3.43, 0, 0))
	for k in 20:
		_mer_parca(Ladder.BASAMAK_R, 0.84, Vector3(0, 0.3 + k * 0.4, -0.06 * k * 0.4), Color("7a5634"), Vector3(0, 0, 90))
	# Serbest tırmanış yüzü: dikme demeti (görünmez katı panel, önde dikmeler)
	var face := Props.solid(self, Vector3(1.6, WALK_Y - DECK2_Y, 0.3), Vector3(CLIMB_X, (WALK_Y + DECK2_Y) * 0.5, z0 + 0.15), Color.WHITE)
	face.get_child(0).visible = false
	for k in 3:
		dik.append([Vector3(CLIMB_X - 0.6 + k * 0.6, DECK2_Y, z0 + 0.4), Vector3(CLIMB_X - 0.6 + k * 0.6, WALK_Y, z0 + 0.4), 0.075])
	Mutfak.direkler(self, dik, Color("6a4a2c"), 21)
	# Yürüme yolu: altı kalas (x −10 → +2), her biri ayrı (çatırdayıp düşer)
	for i in 6:
		var p := Node3D.new()
		add_child(p)
		p.position = Vector3(WALK_X0 + 1.0 + i * 2.0, WALK_Y - 0.08, WALK_Z)
		var pl := Props.solid(p, Vector3(1.96, 0.16, 1.3), Vector3.ZERO, Color.WHITE)
		(pl.get_child(0) as Node3D).visible = false
		pl.set_meta("ground", true)
		var yk: Array = []
		for k in 5:
			var yr := fposmod(sin((i * 5 + k) * 7.31) * 9173.7, 1.0)
			yk.append([Vector3(1.94 + 0.08 * yr, 0.07, 0.25), Vector3(0.02 * (yr - 0.5), 0.045 - 0.008 * (k % 2), -0.52 + k * 0.26), C_WOOD.darkened(0.06 + 0.2 * yr)])
		yk.append([Vector3(1.24, 0.06, 0.12), Vector3(-0.7, -0.03, 0), C_WOOD.darkened(0.3), Vector3(0, 90, 0)])
		yk.append([Vector3(1.24, 0.06, 0.12), Vector3(0.7, -0.03, 0), C_WOOD.darkened(0.3), Vector3(0, 90, 0)])
		Mutfak.kalaslar(p, yk)
		planks.append(p)
	# Kalasların altındaki taşıyıcı kiriş (görüntü)
	Mutfak.direkler(self, [[Vector3(-10.2, WALK_Y - 0.26, WALK_Z + 0.55), Vector3(2.2, WALK_Y - 0.24, WALK_Z + 0.55), 0.08], [Vector3(-10.1, WALK_Y - 0.25, WALK_Z - 0.5), Vector3(2.25, WALK_Y - 0.25, WALK_Z - 0.5), 0.075]], Color("6a4a2c"), 25)
	# İskelede çalışan işçiler (komşu dikmede: taş uzatır, mala, çekiç)
	for i in 3:
		var w := Person.new({"coat": [Color("8a6a4a"), Color("6a5040"), Color("7a6a50")][i], "pants": Color("e8e0d0"), "hat": "turban" if i % 2 == 0 else "bork",
			"mustache": true, "beard": i == 1, "skin": Color("c89070")})
		w.set_meta("gderi_tip", ["osm_isci", "osm_azap", "osm_deveci"][i])      # üçü üç ayrı kişi (aynı model yan yanaydı)
		w.set_meta("no_talk", true)
		if i == 0:
			w.set_meta("spk", "SPK_SOLDIER")      # merdivene en yakın işçi: "Merdiven gitti! Adam düştü!"
			shouter = w
		add_child(w)
		w.position = Vector3([-1.0, 0.5, 1.95][i], DECK2_Y, z0 + [1.0, 1.55, 0.95][i])
		w.rotation.y = PI + [0.0, 0.75, -0.3][i]
		w.set_activity(["hammer", "stir", "hammer"][i])
		# Elde alet (yayma P3: aletsiz havaya vuruyorlardı): ikisi çekiçle kulenin yüzündeki taşı düzeltir, biri yanındaki
		# teknede harç karıştırır
		if i == 1:
			var tub := w.position + w.basis * Vector3(-0.55, 0.0, 0.35)       # kişinin sol önü
			Mutfak.kova(self, tub, 0.27, 0.62, Color("b8b0a0"))
			w.give_tool("paddle", {"aim": Vector3(-0.55, 0.62, 0.35)})
		else:
			w.give_tool("hammer")


## Çıkrık: kulenin tepesinde dikme ve dışarı uzanan kol (ucunda makara); tambur rıhtımda, iki işçi çevirir
## Kırılan merdivenin bir parçası (33o parçaları tek tek uçurur): ortak ahşap dili, kendi düğümünde
func _mer_parca(r: float, uz: float, at: Vector3, renk: Color, rot: Vector3) -> void:
	var n := Node3D.new()
	ladder2.add_child(n)
	n.position = at
	n.rotation_degrees = rot
	if Slipway.kutuk_xf(n, r, uz, Transform3D(), renk) == null:
		Props.cyl(n, r, uz, Vector3.ZERO, renk, Vector3.ZERO, 5)


func _crane() -> void:
	Mutfak.direkler(self, [[Vector3(ARM_PIVOT.x, TOP_Y, ARM_PIVOT.z), ARM_PIVOT + Vector3(0, 0.35, 0), 0.21],
		[Vector3(ARM_PIVOT.x - 1.5, TOP_Y, ARM_PIVOT.z), ARM_PIVOT - Vector3(0.05, 1.4, 0), 0.1], [Vector3(ARM_PIVOT.x + 1.5, TOP_Y, ARM_PIVOT.z), ARM_PIVOT - Vector3(-0.05, 1.4, 0), 0.1],
		[Vector3(ARM_PIVOT.x, TOP_Y, ARM_PIVOT.z - 1.6), ARM_PIVOT - Vector3(0, 1.4, 0.05), 0.1]], Color("6a4a2c"), 5)
	arm = Node3D.new()
	add_child(arm)
	arm.position = ARM_PIVOT
	var len := ARM_PIVOT.distance_to(ARM_TIP)
	Mutfak.direkler(arm, [[Vector3(0, 0, -1.2), Vector3(0, 0, len + 0.05), 0.15], [Vector3(0, -0.1, 0), Vector3(0, 1.95, 0.03), 0.1]], Color("6a4a2c"), 6)
	Props.cyl(arm, 0.32, 0.2, Vector3(0, -0.3, len), Color("4a3a2a"), Vector3(0, 0, 90), 12)
	# Gergi: dikmenin başından kolun ucuna ve kuyruğuna (ters yöne eğik bir çubuktu, kolun ucundan göğe uzanıyordu)
	Stage.rope(arm, Vector3(0, 1.85, 0.03), Vector3(0, 0.17, len - 0.35), 0.06, 0.03)
	Stage.rope(arm, Vector3(0, 1.85, 0.03), Vector3(0, 0.15, -1.05), 0.02, 0.03)
	# Tambur ve kollar
	var drum := Node3D.new()
	drum.name = "Drum"
	add_child(drum)
	drum.position = DRUM + Vector3(0, 0.9, 0)
	# ASCI 44: tambur ve ayakları kutu/silindirdi; kütük tambur, üstüne sarılı halat, çatal ayaklar
	var tk: Array = [[Vector3(-0.98, 0, 0), Vector3(0.98, 0, 0), 0.2], [Vector3(-0.72, 0, 0), Vector3(0.72, 0, 0), 0.46]]
	for k in 4:
		var kol := Vector3(0, cos(k * PI / 4.0), sin(k * PI / 4.0))
		tk.append([Vector3(0.9, 0, 0) - kol, Vector3(0.9, 0, 0) + kol, 0.045])
	Mutfak.direkler(drum, tk, Color("6a4a2c"), 7)
	Mutfak.kati(drum, Vector3(1.6, 0.9, 0.9), Vector3.ZERO)
	for k in 9:
		var hm := TorusMesh.new()
		hm.inner_radius = 0.455
		hm.outer_radius = 0.515
		hm.rings = 26
		hm.ring_segments = 6
		var h := MeshInstance3D.new()
		h.mesh = hm
		h.material_override = Props.mat(Color("a48a5e").darkened(0.05 * (k % 3)))
		h.position = Vector3(-0.3 + k * 0.058, 0, 0)
		h.rotation = Vector3(0, 0, PI * 0.5 + 0.03)
		drum.add_child(h)
	var ay: Array = []
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			ay.append([DRUM + Vector3(sx * 1.06, 0, sz * 0.55), DRUM + Vector3(sx * 1.02, 1.28, -sz * 0.18), 0.075])
		ay.append([DRUM + Vector3(sx * 1.06, 0.07, -0.75), DRUM + Vector3(sx * 1.06, 0.07, 0.75), 0.08])
		Mutfak.kati(self, Vector3(0.25, 1.3, 1.0), DRUM + Vector3(sx * 1.02, 0.65, 0))
	Mutfak.direkler(self, ay, Color("5a3e26"), 8)


## Zağanos ve Saruca Paşa'nın kuleleri (yamaçta): iskeleleri ve çıkrıkları, yükselen-inen taşlar
func _rivals() -> void:
	# İskele dikmeleri, kat kalasları ve çıkrık kolu tek ağda (yayma P3: şantiye ayrıntısının çizim çağrısını karşılar;
	# 80 m ötede ayrı ayrı ~40 çizimdi)
	var d := Dressing.new(285)
	for spec in [[Vector3(78.0, 0, -66.0), 7.5, 22.0], [Vector3(-76.0, 0, -60.0), 7.0, 20.0]]:
		var c: Vector3 = spec[0]
		var r: float = spec[1]
		var h: float = spec[2]
		var gy := ground_y(c.x, c.z)
		var b := Props.cyl(self, r, h, Vector3(c.x, gy + h * 0.5 - 1.0, c.z), Color.WHITE, Vector3.ZERO, 20)
		Props.set_pattern(b, C_STONE.lightened(0.24), "rubble")
		b.visible = false
		Kit.orgu_kule(self, c, r, gy - 1.0, gy + h - 1.0, C_STONE.lightened(0.26), 3380 + int(c.x), 0.7, 4.5)
		# Tepesi örülüyor: sıralar dönerek yükselir, kenarda bekleyen taş (kapağı cetvelle kesilmiş silindirdi)
		var sira: Array = []
		var or_ := RandomNumberGenerator.new()
		or_.seed = 3385 + int(c.x)
		for i in 26:
			var a := TAU * i / 26.0
			for s in clampi(int(4.2 * fposmod(a + 0.9, TAU) / TAU + or_.randf_range(-0.4, 0.6)), 0, 4):
				sira.append([Vector3(c.x + sin(a) * (r - 0.62), gy + h - 1.02 + s * 0.45, c.z + cos(a) * (r - 0.62)), Vector3(TAU * r / 26.0 * or_.randf_range(0.86, 0.98), 0.45, or_.randf_range(0.95, 1.2)), rad_to_deg(a) + or_.randf_range(-2.0, 2.0), C_STONE.darkened(0.04 + or_.randf() * 0.18)])
		var tam: Array = []      # bitince: bir tam sıra, üstünde mazgal dişleri
		for i in 26:
			var a := TAU * i / 26.0
			tam.append([Vector3(c.x + sin(a) * (r - 0.62), gy + h - 1.02, c.z + cos(a) * (r - 0.62)), Vector3(TAU * r / 26.0 * 0.97, 0.45, 1.1), rad_to_deg(a), C_STONE.darkened(0.06 + 0.04 * (i % 4))])
		var ds := int(TAU * r / 2.5)
		for i in ds:
			var a := TAU * (i + 0.5) / ds
			for s in 2:
				tam.append([Vector3(c.x + sin(a) * (r - 0.55), gy + h - 0.57 + s * 0.56, c.z + cos(a) * (r - 0.55)), Vector3(1.32 - 0.05 * s, 0.56, 0.85), rad_to_deg(a) + (i % 3 - 1) * 1.1, C_STONE.darkened(0.08 + 0.05 * ((i + s) % 3))])
		_iki_hal(sira, tam, "KuleUst%d" % int(absf(c.x)))
		_mazgal_pencere(Vector3(c.x, gy, c.z), r, [[-0.8, h * 0.62], [0.35, h * 0.38], [0.9, h * 0.66]])
		Props.make_solid(b)
		var once := get_child_count()
		for x: float in [-4.0, 0.0, 4.0]:
			# Dikme yamaçta kendi zeminine iner (kulenin ortasının yüksekliğinden başlıyor, altı metrelerce havada kalıyordu)
			var alt := ground_y(c.x + x, c.z + r + 1.0) - 0.4
			d.cyl(0.09, gy + h * 0.8 - alt, Vector3(c.x + x, (gy + h * 0.8 + alt) * 0.5, c.z + r + 1.0), Color("6a4a2c"), Vector3.ZERO, 6)
			Mutfak.kati(self, Vector3(0.24, 3.2, 0.24), Vector3(c.x + x, alt + 1.6, c.z + r + 1.0))
		for y in range(3, int(h * 0.8), 3):
			d.box(Vector3(9.0, 0.12, 1.2), Vector3(c.x, gy + y, c.z + r + 1.0), C_WOOD)
			if y == 3:
				Mutfak.kati(self, Vector3(9.0, 0.12, 1.2), Vector3(c.x, gy + y, c.z + r + 1.0))
		# Vinç kolu: kulenin döşemesine basan iki çatal ayak taşır, arkadan halatla gergilenir (kol tepede havada duruyordu)
		var ust := gy + h - 1.0
		var kol := gy + h + 2.5
		var vinc: Array = [[Vector3(c.x, kol - 0.35, c.z + r - 5.0), Vector3(c.x, kol + 0.25, c.z + r + 2.15), 0.13]]
		for a: Array in [[r - 1.5, kol - 0.05], [r - 4.4, kol - 0.3]]:
			for s: float in [-1.0, 1.0]:
				vinc.append([Vector3(c.x + s * 1.35, ust - 0.2, c.z + a[0]), Vector3(c.x - s * 0.12, float(a[1]) + 0.35, c.z + a[0]), 0.1])
			vinc.append([Vector3(c.x - 0.95, ust + 1.2, c.z + a[0]), Vector3(c.x + 0.95, ust + 1.2, c.z + a[0]), 0.07])
		Mutfak.direkler(self, vinc, Color("6a4a2c"), 3388)
		Stage.rope(self, Vector3(c.x, kol - 0.35, c.z + r - 4.9), Vector3(c.x, ust + 0.1, c.z - r + 1.6), 0.05, 0.03)
		Props.cyl(self, 0.2, 0.12, Vector3(c.x, kol + 0.02, c.z + r + 2.0), Color("54422f"), Vector3(0, 0, 90), 12)      # makara
		var st := Node3D.new()
		add_child(st)
		st.position = Vector3(c.x, gy + 2.0, c.z + r + 2.0)
		Kit.yontma(st, [[Vector3(0, -0.3, 0), Vector3(1.0, 0.6, 0.7), 0.0, C_STONE.darkened(0.1)]])
		# Halat taştan makaraya kadar; taş çıktıkça kısalır (dört metrelik ucu boşta bir sırıktı)
		var ip := Props.cyl(st, 0.03, 1.0, Vector3.ZERO, Color("b89a6a"), Vector3.ZERO, 6)
		ip.name = "Ip"
		rival_stones.append([st, gy + 2.0, gy + h - 2.0, randf() * TAU, ip, kol + 0.02])
		for i in range(once, get_child_count()):
			santiye.append(get_child(i))
	var once_d := get_child_count()
	d.build(self)
	for i in range(once_d, get_child_count()):
		santiye.append(get_child(i))


## Batarya: küçük top (uyarı) ve Urban'ın büyük topu; ikisi de "Pivot/Muzzle" düğümlü (CannonCrew)
var small_gun: Node3D
var big_gun: Node3D


func _battery() -> void:
	small_gun = _gun(SMALL_GUN, 0.22, 2.0, Color("7a5020"))
	big_gun = _gun(BIG_GUN, 0.55, 4.2, Color("8a6428"))
	# ASCI 44: büyük top yarı yarıya düz bir kum kutusuna gömülüydü. Rıhtımın taşına kalın kalas döşeme (top döşemesi), denize bakan
	# yanlarında toprak dolu küfeler; gülleler altta altı üstte iki, barut gerçek fıçılarda
	var ks: Array = []
	for k in 22:
		ks.append([Vector3(0.31, 0.07, 6.7 + 0.25 * sin(k * 2.3)), BIG_GUN + Vector3(-3.4 + k * 0.324, 0.035, 0.75 + 0.1 * sin(k * 1.7)), Color("6e5236").darkened(0.05 * (k % 4)), Vector3(0, 0.4 * sin(k * 3.1), 0)])
	Mutfak.kalaslar(self, ks)
	var sp: Array = []
	for k in 5:
		var sq := BIG_GUN + Vector3([-4.7, -3.6, 3.6, 4.7, 5.8][k], 0, 3.6 + 0.12 * sin(k * 2.0))
		sp.append(Transform3D(Basis(Vector3.UP, k * 0.9) * Basis.from_scale(Vector3(0.5, 1.0 + 0.06 * (k % 3), 0.5)), sq))
		Mutfak.kati(self, Vector3(0.9, 1.05, 0.9), sq + Vector3(0, 0.52, 0))
	Mutfak.sepetler(self, sp)
	for k in 8:
		var gp := Vector3(-4.4 + (k % 3) * 0.66, 0.32, 1.4 + (k / 3) * 0.66) if k < 6 else Vector3(-4.07 + (k - 6) * 0.66, 0.78, 1.73)
		EsyaModel.gulle(Props.ball(self, 0.32, BIG_GUN + gp, Color("8a8478"), Vector3.ONE, 14))
	for k in 3:
		Mutfak.fici(self, SMALL_GUN + Vector3(-3.0 - 0.08 * (k % 2), 0, 1.0 + k * 0.82), k * 50.0)


func _gun(at: Vector3, r: float, length: float, col: Color) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	g.position = at
	Props.make_solid(Props.box(g, Vector3(r * 4.0, r * 1.6, length * 0.9), Vector3(0, r * 0.8, length * 0.15), Color("5a3e26")))
	for sx: float in [-1.0, 1.0]:
		Props.cyl(g, r * 1.3, 0.12, Vector3(sx * r * 2.1, r * 1.3, length * 0.3), Color("3a2a1c"), Vector3(0, 0, 90), 10)
	var pv := Node3D.new()
	pv.name = "Pivot"
	pv.position = Vector3(0, r * 2.6 if length < 3.0 else 1.06, length * 0.2)      # büyük topun namlusu kızağın yatağına oturur (havadaydı)
	g.add_child(pv)
	# Namlu denize bakar (−Z yerel → dünyada +Z: kök π döndürülür)
	Props.cyl(pv, r, length, Vector3(0, 0, -length * 0.45), col, Vector3(90, 0, 0), 12)
	Props.cyl(pv, r * 1.25, length * 0.12, Vector3(0, 0, -length * 0.92), col.darkened(0.15), Vector3(90, 0, 0), 12)
	var mz := Node3D.new()
	mz.name = "Muzzle"
	mz.position = Vector3(0, 0, -length * 0.98)
	pv.add_child(mz)
	g.rotation.y = PI
	if length > 3.0:
		EsyaModel.top_bombard(g, pv, true)
	else:
		EsyaModel.top_kucuk(g, pv)
	return g


## Karşı kıyı (Asya yakası, ~550 m ötede): kıyıda dar bir düzlük, arkasında ağaçlık alçak tepeler; Göksu deresinin
## ağzında Anadoluhisarı (Yıldırım Bayezid, 1394: kare kule, sur ve köşe kuleleri), yanında küçük bir köy.
## (Eskiden dev koyu yuvarlaklardı: denizden kayalık dağlar gibi görünüyordu.)
const ASIA_Z := 520.0
const ANADOLU := Vector3(-40.0, 0.0, 528.0)

## Anadolu kıyısının kayması (m; eksi: suya uzanan burun, artı: koy). Hisarın ve köyün önü yerinde kalır.
static func asia_kiyi(x: float) -> float:
	var k := smoothstep(150.0, 190.0, x) if x > 0.0 else smoothstep(-80.0, -130.0, x)
	return k * (-16.0 + 34.0 * sin(x * 0.0107 + 0.9) + 17.0 * sin(x * 0.027 + 2.0)) + 5.0 * sin(x * 0.071 + 0.6)


static func asia_y(x: float, z: float) -> float:
	var d := z - ASIA_Z - asia_kiyi(x)
	if d < 0.0:
		return -3.0 + d * 0.05
	# kıyı yarı: burunlarda kayalık dikçe, koylarda yayvan
	var h := 2.0 * smoothstep(0.0, 18.0, d) + 62.0 * smoothstep(25.0, 300.0, d) + 5.5 * smoothstep(4.0, 26.0, d) * smoothstep(4.0, -26.0, asia_kiyi(x))
	h += (3.4 * sin(x * 0.052 + z * 0.021) + 2.2 * sin(x * 0.021 - z * 0.047 + 1.3)) * smoothstep(30.0, 110.0, d)      # sırt ve dere yarıkları
	h *= 0.8 + 0.2 * sin(x * 0.009 + 1.1) + 0.1 * cos(x * 0.023)
	# Göksu vadisi (hisarın doğusu): tepeler açılır
	var v := exp(-pow((x - ANADOLU.x - 55.0) / 45.0, 2.0))
	h *= 1.0 - 0.7 * v
	h += 5.0 * sin(x * 0.031 + z * 0.012) * smoothstep(40.0, 200.0, d)
	return h


## Karşı yakanın ağacı (500 m): birbirine geçen üç dört yaprak topağı; servi: iki parçalı mızrak. Birim boy, tabanı 0'da
func _uzak_agac(servi: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ks := Moloz.kiriklar()
	var pr: Array = [[Vector3(0, 0.3, 0), Vector3(1.0, 0.75, 1.0), 0, 0.72], [Vector3(0.03, 0.66, 0.02), Vector3(0.66, 0.78, 0.66), 1, 1.0]] if servi else \
			[[Vector3(0, 0.34, 0), Vector3(1.0, 0.72, 0.95), 0, 0.7], [Vector3(0.24, 0.6, 0.1), Vector3(0.66, 0.62, 0.7), 1, 0.95], [Vector3(-0.24, 0.55, -0.08), Vector3(0.7, 0.66, 0.66), 2, 0.86], [Vector3(0.02, 0.78, -0.04), Vector3(0.5, 0.46, 0.52), 1, 1.12]]
	for p: Array in pr:
		var a: Array = (ks[p[2]] as ArrayMesh).surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for q in v:
			var w: Vector3 = q * (p[1] as Vector3) + (p[0] as Vector3)
			st.set_normal((w - Vector3(0, 0.3, 0)).normalized())
			var ko: float = float(p[3]) * lerpf(0.7, 1.1, clampf(w.y, 0.0, 1.0))
			st.set_color(Color(ko, ko, ko))
			st.add_vertex(w)
	return st.commit()


func _far_shore() -> void:
	var ahf := func(x: float, z: float) -> float: return asia_y(x, z)
	var gur := FastNoiseLite.new()
	gur.seed = 3313
	gur.frequency = 0.0085
	gur.fractal_octaves = 3
	var orman := func(x: float, z: float) -> float: return gur.get_noise_2d(x, z * 1.25)      # koru yamaları (0 üstü ağaçlık)
	var acf := func(x: float, z: float, y: float, steep: float) -> Color:
		var kk := asia_kiyi(x)
		if y < 1.2 + 0.7 * sin(x * 0.19):
			return Color("5e584a").lerp(Color("978a6c"), smoothstep(-14.0, 12.0, kk + 5.0 * sin(x * 0.31)))      # burunda kara kaya, koyda kum
		var or_k: float = orman.call(x, z)
		var c := Color("5c6a3a").lerp(Color("74703f"), 0.5 + 0.5 * sin(x * 0.05 + z * 0.03))
		c = c.lerp(Color("7a5a32"), clampf(0.3 + 0.3 * sin(x * 0.017 - z * 0.021), 0.0, 0.45))     # Kasım: sararmış yer yer
		c = c.lerp(Color("3a4a2a"), smoothstep(-0.05, 0.3, or_k) * 0.85)      # koruluk altı koyu
		if y < 8.0 and kk < -4.0:
			c = c.lerp(Color("66604f"), smoothstep(8.0, 2.0, y) * 0.7)
		return c.darkened(clampf(steep * 0.3, 0.0, 0.2))
	var land := LowPoly.terrain(-1400.0, 1400.0, ASIA_Z - 80.0, 980.0, 186, 44, ahf, acf, 1.0)      # uçları çapraz bakışta denizde bitiyordu
	land.set_meta("no_walk", true)        # karşı kıyı: yürünmez (çarpışma gereksiz)
	land.material_override = LowPoly.vertex_color_material()     # dokulu zemin gölgelendiricisi uzakta lacivert bir kütle gibi kararıyordu
	add_child(land)
	var d := Dressing.new(331)
	var rng := RandomNumberGenerator.new()
	rng.seed = 3310
	# Ağaçlar koru koru: sık öbekler, aralarında açık yamaç ve tek tük servi (düzgün aralıklı topaklar oyuncak gibiydi)
	var ag := {"tac": [], "servi": []}
	var rk := {"tac": [], "servi": []}
	for i in 8200:
		if (ag["tac"] as Array).size() + (ag["servi"] as Array).size() > 1800:
			break
		var x := rng.randf_range(-1380.0, 1380.0)
		var z := ASIA_Z - 40.0 + pow(rng.randf(), 1.35) * 400.0
		var y := asia_y(x, z)
		if y < 2.2 or Vector2(x - ANADOLU.x, z - ANADOLU.z).length() < 45.0 or (absf(x - ANADOLU.x - 79.0) < 52.0 and z < ANADOLU.z + 34.0):
			continue
		var ok: float = orman.call(x, z)
		if rng.randf() > (0.95 if ok > 0.06 else 0.05):
			continue
		if rng.randf() < 0.22:
			var s := rng.randf_range(0.8, 1.45)
			ag["servi"].append(Transform3D(Basis.from_scale(Vector3(3.0 * s, 13.0 * s, 3.0 * s)), Vector3(x, y - 0.5, z)))
			rk["servi"].append(Color("2c4028").lerp(Color("3c5030"), rng.randf()))
		else:
			var s := rng.randf_range(5.5, 11.0)
			ag["tac"].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s * rng.randf_range(0.9, 1.3), s * rng.randf_range(0.75, 1.0), s)), Vector3(x, y - 0.6, z)))
			var gz: Color = [Color("4a5a30"), Color("5c6236"), Color("41522d"), Color("7a6a34"), Color("7e5830")][mini(4, int(rng.randf() * rng.randf() * 7.0))]      # Kasım
			rk["tac"].append(gz.darkened(rng.randf() * 0.18))
	for t: String in ag:
		var mm := Scenery.scatter(self, _uzak_agac(t == "servi"), ag[t], rk[t], LowPoly.vertex_color_material())
		mm.set_meta("no_walk", true)
		mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Burunlarda kıyı kayaları
	var ky: Array = []
	var kr: Array = []
	for i in 420:
		var x := rng.randf_range(-900.0, 900.0)
		var kk := asia_kiyi(x)
		if kk > -2.0 and rng.randf() < 0.8:
			continue
		var s := rng.randf_range(1.6, 5.5)
		ky.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU) * Basis.from_scale(Vector3(s * 1.3, s * 0.8, s)), Vector3(x, rng.randf_range(-0.6, 0.5), ASIA_Z + kk + rng.randf_range(-4.0, 9.0))))
		kr.append(Color("6e6858").lerp(Color("4c4739"), rng.randf()))
	Scenery.scatter(self, Moloz.kiriklar()[1], ky, kr, LowPoly.vertex_color_material()).set_meta("no_walk", true)
	# Anadoluhisarı: kare iç kule ve onu çeviren sur, kıyıya bakan köşelerde yuvarlak kuleler
	var stone := C_STONE.darkened(0.32)          # 500 m ötede, puslu havada açık taş bembeyaz görünüyordu
	var g := Vector3(ANADOLU.x, asia_y(ANADOLU.x, ANADOLU.z), ANADOLU.z)
	d.box(Vector3(12.0, 26.0, 12.0), g + Vector3(0, 13.0, 4.0), stone)
	for k in 4:
		var a := k * PI * 0.5
		d.box(Vector3(1.2, 1.4, 12.4), g + Vector3(0, 26.7, 4.0) + Vector3(cos(a), 0, sin(a)) * 5.8, stone.darkened(0.1), Vector3(0, rad_to_deg(a), 0))
	var hw := 24.0
	var hd := 16.0
	for side in 4:
		var along_x := side < 2
		var off := (-hd if side == 0 else hd) if along_x else (-hw if side == 2 else hw)
		var len := hw * 2.0 if along_x else hd * 2.0
		var pos := g + (Vector3(0, 4.5, off) if along_x else Vector3(off, 4.5, 0)) + Vector3(0, 0, 4.0)
		d.box(Vector3(len, 9.0, 2.4) if along_x else Vector3(2.4, 9.0, len), pos, stone)
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var tp := g + Vector3(sx * hw, 0, sz * hd + 4.0)
			d.cyl(3.6, 13.0, tp + Vector3(0, 6.5, 0), stone.lightened(0.04), Vector3.ZERO, 12)
			d.cyl(4.0, 3.0, tp + Vector3(0, 14.5, 0), Color("7a4030"), Vector3.ZERO, 12, 0.1)     # konik ahşap çatı
	# Köy: hisarın doğusunda, Göksu kıyısında birkaç ev (kiremit çatı)
	# (düz kutu ve üçgen damdı, tek sıra dizilirdi): pencereli, kırma çatılı uzak evler; yamaca serpilir
	var ev: Array = []
	for i in 90:
		var x := ANADOLU.x + 79.0 + rng.randf_range(-48.0, 58.0)
		var z := ANADOLU.z - 4.0 + pow(rng.randf(), 1.4) * 62.0
		var sik := false
		for o: Transform3D in ev:
			if Vector2(o.origin.x - x, o.origin.z - z).length() < 10.5:
				sik = true
		if sik or ev.size() >= 26:
			continue
		ev.append(Transform3D(Basis(Vector3.UP, (rng.randi() % 4) * PI * 0.5 + rng.randf_range(-0.35, 0.35)) * Basis.from_scale(Vector3(rng.randf_range(6.0, 9.0), rng.randf_range(4.6, 6.4), rng.randf_range(5.5, 7.5))), Vector3(x, asia_y(x, z) - 0.3, z)))
	Scenery.scatter(self, Scenery.house_mesh(), ev, [], Scenery._vc_mat()).set_meta("no_walk", true)
	# Kıyıda çekili ve bağlı kayıklar, kazıklı küçük iskele
	var hl := LowPoly.hull([{"z": -2.9, "w": 0.06, "top": 1.0, "bottom": 0.5}, {"z": -1.6, "w": 0.7, "top": 0.7, "bottom": -0.1}, {"z": 0.6, "w": 0.9, "top": 0.62, "bottom": -0.15},
			{"z": 2.2, "w": 0.7, "top": 0.7, "bottom": -0.1}, {"z": 2.9, "w": 0.3, "top": 0.95, "bottom": 0.3}], Color("5a3e26"), Color("6e4a30"), 0.4)
	for i in 9:
		var kx := ANADOLU.x + 24.0 + i * 11.0 + rng.randf_range(-3.0, 3.0)
		var k := hl.duplicate() as Node3D
		add_child(k)
		k.position = Vector3(kx, 0.15, ASIA_Z + asia_kiyi(kx) - rng.randf_range(1.0, 7.0))
		k.rotation.y = rng.randf_range(-0.7, 0.7)
		k.scale = Vector3.ONE * rng.randf_range(1.0, 1.5)
		k.set_meta("no_walk", true)
		if i % 3 == 0:
			d.cyl(0.09, 6.5, k.position + Vector3(0, 3.4, 0), Color("4a3422"), Vector3(3.0, 0, 2.0), 5)
	hl.free()
	d.build(self)
	# Rumeli yakası: yamaçta çadırlar (inşaat ordugâhı) ve ağaçlar
	var hf := func(x: float, z: float) -> float:
		return ground_y(x, z)
	Scenery.camp(self, Vector3(0, 0, -150), 60.0, 120.0, 90, [Rect2(-60.0, -100.0, 120.0, 90.0), Rect2(-92.0, -90.0, 32.0, 80.0), Rect2(60.0, -98.0, 34.0, 88.0)], hf, 3301)      # surun içine ve hattına çadır kurulmaz
	_yamac_agaclari()
	_yamac_yuzu()


## Yamacın yüzü: yarı gömülü kaya öbekleri, diplerinde alçak çalı, rıhtımdan hisar kapısına ve yamaç boyunca koruya giden
## ayak yolu (yamaç rıhtımdan bomboş, yumuşak bir örtü gibi görünüyordu)
func _yamac_yuzu() -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 3395
	# Ayak yolları (aşınma maskesi): kapıya döne döne çıkar, öteki kıyı boyunca koruya girer
	var ka := TOWER + Vector3(-TOWER_R, 0, -2.0)
	var kapi := ka.lerp(Vector3(-70.0, 0, -58.0), 0.25)
	var yollar := [
		PackedVector2Array([Vector2(-33.0, -16.4), Vector2(-35.5, -20.5), Vector2(-33.5, -25.0), Vector2(-28.5, -28.5), Vector2(kapi.x + 1.6, kapi.z + 4.6), Vector2(kapi.x + 0.9, kapi.z + 2.6)]),
		PackedVector2Array([Vector2(-35.5, -20.5), Vector2(-46.0, -24.5), Vector2(-61.0, -26.0), Vector2(-79.0, -31.5), Vector2(-101.0, -33.0), Vector2(-128.0, -41.0), Vector2(-165.0, -44.0)])]
	var Zm: GDScript = load("res://scripts/level/zemin.gd")
	var maske: Dictionary = Zm._sahne_al(Zm._kok(self), Rect2(-170.0, -60.0, 180.0, 60.0))
	var iz: Array = []      # yolun üstüne kaya, çalı gelmesin
	for yol: PackedVector2Array in yollar:
		var ince := PackedVector2Array()
		for i in yol.size() - 1:
			var p0 := yol[maxi(i - 1, 0)]
			var p3 := yol[mini(i + 2, yol.size() - 1)]
			for k in 8:
				ince.append(yol[i].cubic_interpolate(yol[i + 1], p0, p3, k / 8.0))
		ince.append(yol[yol.size() - 1])
		Zm.asinma_yol(maske, ince, 1.0, Zm.YOL, 0.62)
		iz.append_array(Array(ince))
	Zm.asinma_uygula(maske)
	var tas: Array = []
	var xf: Array = []
	var rk: Array = []
	for i in 46:
		var x := rn.randf_range(-190.0, 120.0) if i > 15 else rn.randf_range(-88.0, -20.0)      # rıhtımdan görünen yüz daha dolu
		var z := -19.0 - pow(rn.randf(), 1.2) * (60.0 if i > 15 else 26.0)
		var en := rn.randf_range(1.6, 4.4)
		for j in rn.randi_range(5, 11):
			# damar yamaca yan uzanır; ortada iri, kıyıda ufak
			var u := rn.randf_range(-1.0, 1.0)
			var q := Vector2(x + u * en, z + rn.randf_range(-0.35, 0.35) * en + u * 0.5)
			var sur_z := -34.0 - clampf((absf(q.x) - 9.0) / 61.0, 0.0, 1.0) * 25.0
			if q.y > -17.4 or (absf(q.x) < 92.0 and q.y < sur_z + 3.2) or absf(q.x) < 13.0:
				continue
			var yolda := false
			for o: Vector2 in iz:
				if o.distance_squared_to(q) < 2.6:
					yolda = true
					break
			if yolda:
				continue
			var y := ground_y(q.x, q.y)
			if j > 2 and rn.randf() < 0.42:
				var s := rn.randf_range(0.32, 0.62)
				xf.append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU) * Basis.from_scale(Vector3(s * rn.randf_range(1.0, 1.5), s * rn.randf_range(0.7, 1.0), s * rn.randf_range(1.0, 1.4))), Vector3(q.x, y - 0.06, q.y)))
				rk.append(_koru_ton("cali", rn.randf_range(0.82, 1.0), rn.randf(), 0.1))
				continue
			var r := lerpf(rn.randf_range(0.7, 1.5), rn.randf_range(0.16, 0.45), clampf(absf(u) + rn.randf_range(-0.25, 0.35), 0.0, 1.0))
			r *= 1.25
			tas.append([Vector3(q.x, y - r * 0.05, q.y), r, false])
			if r > 0.75:
				Mutfak.kati(self, Vector3(r * 1.0, r * 0.8, r * 0.8), Vector3(q.x, y + r * 0.12, q.y))
	Moloz.serp(self, tas, rn, "YamacKaya", Color(1.12, 1.1, 1.06))
	if not xf.is_empty():
		Scenery.scatter(self, _koru_agaci("cali"), xf, rk).set_meta("no_walk", true)


## Boğaz korusunun meşeleri (bitki kitinde yok): kısa kalın gövde; yayvan, bodur çok gövdeli ve dik taç. Yaz sonunun tozlu yeşili
const MESE := {
	"mese_a": {"tc": 5.4, "tR": 4.6, "tH": 3.6, "gh": 1.9, "gr": 0.36, "egik": 0.9, "kok": 1, "yas": 0.72, "y1": Color("59663e"), "y2": Color("9ca467"), "kb": Color("5c5346")},
	"mese_b": {"tc": 4.1, "tR": 3.7, "tH": 2.4, "gh": 1.2, "gr": 0.26, "egik": 1.3, "kok": 2, "yas": 0.62, "y1": Color("636742"), "y2": Color("aaa76f"), "kb": Color("665a4a")},
	"mese_c": {"tc": 7.0, "tR": 3.2, "tH": 5.6, "gh": 2.6, "gr": 0.3, "egik": 0.6, "kok": 1, "yas": 0.95, "y1": Color("52603c"), "y2": Color("909c62"), "kb": Color("57493c")},
}


static func _koru_agaci(t: String) -> ArrayMesh:
	if not MESE.has(t):
		return BitkiKit.agac(t, 1)
	var Kume: GDScript = load("res://scripts/level/agac_kume.gd")
	if not Kume.acik():
		return BitkiKit.agac("ihlamur", 1)
	var d: Dictionary = MESE[t]
	var ag: ArrayMesh = Kume.kit_ag(t, d, 0)
	if not ag.has_meta("govde"):
		ag.set_meta("govde", Vector2(float(d["gr"]) * 1.15, maxf(1.2, float(d["gh"]))))
	return ag


## Koru ağacının tonu: kitin yeşili bahar tazesiydi, uzakta mavisi artınca zümrüte dönüyordu; yamaç yaz sonunun tozlu zeytin
## yeşili. sari 0…1: kimi ağaç sararmış; pus 0…1: uzakta havada solar (gövde eflatuna kaçmasın diye mavi az artar)
static func _koru_ton(t: String, ton: float, sari: float, pus: float) -> Color:
	var c: Color = {"ihlamur": Color(1.12, 0.95, 1.22), "fistik_cami": Color(1.36, 1.2, 1.46), "servi": Color(1.36, 1.18, 1.5),
		"defne": Color(1.6, 1.38, 1.6), "cali": Color(1.4, 1.22, 1.45), "zeytin": Color(1.12, 1.1, 1.08)}.get(t, Color(1, 1, 1))
	return Color(c.r * ton * (1.0 + 0.1 * sari + 0.12 * pus), c.g * ton * (1.0 + 0.1 * pus), c.b * ton * (1.0 - 0.08 * sari + 0.3 * pus))


## Rumeli yamacının bitkisi: koru koru meşe, fıstık çamı, ıhlamur, çınar, servi; aralarında zeytin, defne, böğürtlen. Surun önü ağaçsızdır
## (ok ve top görüşü), yalnız alçak çalı (altı ağaç tek sıra, düz renkti)
func _yamac_agaclari() -> void:
	var nz := FastNoiseLite.new()
	nz.seed = 3390
	nz.frequency = 0.021
	nz.fractal_octaves = 2
	var rn := RandomNumberGenerator.new()
	rn.seed = 3391
	# tür: [boy çarpanı alt, üst]
	var tur := {"mese_a": Vector2(0.65, 1.1), "mese_b": Vector2(0.7, 1.2), "mese_c": Vector2(0.6, 1.0), "fistik_cami": Vector2(0.55, 0.95), "ihlamur": Vector2(0.5, 0.9), "servi": Vector2(0.55, 1.0), "zeytin": Vector2(0.7, 1.1), "defne": Vector2(0.8, 1.3), "cali": Vector2(0.8, 1.9)}
	var xf := {}
	var rk := {}
	for t: String in tur:
		xf[t] = []
		rk[t] = []
	var dikili: Array = []      # büyük ağaçların yeri: üst üste binmesin
	for i in 3000:
		var x := rn.randf_range(-240.0, 240.0)
		var z := -18.5 - pow(rn.randf(), 1.3) * 190.0
		# Perde duvarın hattı: kuleden (±9, −34) yamaca (±70, −60); içi ve dibi ağaçsız
		var sur_z := -34.0 - clampf((absf(x) - 9.0) / 61.0, 0.0, 1.0) * 25.0
		var surda := absf(x) < 92.0
		if surda and (z < sur_z + 3.5 or absf(x) < 16.0):
			continue
		var koru := nz.get_noise_2d(x, z)
		var t := "cali"
		if surda:
			if rn.randf() > 0.09 + maxf(0.0, koru) * 0.3:
				continue
			t = "cali" if rn.randf() < 0.8 else "defne"
		elif koru > 0.04:
			t = ["mese_a", "mese_b", "mese_c", "mese_a", "mese_b", "fistik_cami", "ihlamur", "servi", "defne", "defne", "cali", "cali"][rn.randi() % 12]
		else:
			if rn.randf() > 0.16:
				continue
			t = ["zeytin", "defne", "cali", "cali", "mese_b"][rn.randi() % 5]
		var ara: float = {"mese_a": 6.0, "mese_b": 5.0, "mese_c": 5.0, "fistik_cami": 6.5, "ihlamur": 6.0, "servi": 3.0, "zeytin": 5.0, "defne": 2.4, "cali": 1.5}[t]
		var bos := true
		for o: Vector3 in dikili:
			if Vector2(o.x - x, o.y - z).length() < (ara + o.z) * 0.5:
				bos = false
				break
		if not bos:
			continue
		dikili.append(Vector3(x, z, ara))
		var s := rn.randf_range((tur[t] as Vector2).x, (tur[t] as Vector2).y)
		var yat := 0.07 if t != "servi" else 0.02      # ağaç dimdik değil: hafif yatık, boyu eni ayrı
		(xf[t] as Array).append(Transform3D(Basis.from_euler(Vector3(rn.randf_range(-yat, yat), rn.randf() * TAU, rn.randf_range(-yat, yat))) * Basis.from_scale(Vector3(s * rn.randf_range(0.82, 1.2), s * rn.randf_range(0.84, 1.16), s * rn.randf_range(0.82, 1.2))), Vector3(x, ground_y(x, z) - 0.12, z)))
		var ton := rn.randf_range(0.92, 1.12)
		var pus := smoothstep(45.0, 210.0, Vector2(x, z).length())      # uzaktaki ağaç havada solar (tepeler kapkara, sertti)
		(rk[t] as Array).append(_koru_ton(t, ton, rn.randf(), pus))
		if dikili.size() > 420:
			break
	for t: String in tur:
		if not (xf[t] as Array).is_empty():
			Scenery.scatter(self, _koru_agaci(t), xf[t], rk[t]).set_meta("no_walk", true)


## İki nokta (dünya) arasında ip; her karede yeniden konumlanabilir. yayma P0: make_rope'un düğümünde Stage'in
## burgulu, dış çizgili, sarkan halatı (Stage.rope_to: noktalar 5 mm'den az değiştiyse ağ yeniden kurulmaz).
## sag < 0 (varsayılan): kendiliğinden — dik asılı (vinç, makara) ve kısa ip gergin; yatık ip boyunun %1,2'si kadar
## (en çok 12 cm) sarkar (çekilen, yük taşıyan ip gergin görünür). sag = 0: dümdüz gergin; > 0: o kadar sarkar.
## make_rope dışından gelen eski düz silindir düğümünde eski davranış (ölçekli silindir) sürer.
static func rope(node: MeshInstance3D, a: Vector3, b: Vector3, sag := -1.0) -> void:
	if not is_instance_valid(node):
		return
	var d := b - a
	var l := d.length()
	if not node.has_meta("rope"):
		var mid := (a + b) * 0.5
		node.global_position = mid
		if l < 0.01:
			return
		var up := d / l
		var side := up.cross(Vector3.FORWARD if absf(up.dot(Vector3.FORWARD)) < 0.95 else Vector3.RIGHT).normalized()
		node.global_basis = Basis(side, up, side.cross(up)).scaled(Vector3(1.0, l, 1.0))
		return
	if node.is_inside_tree() and not node.global_transform.is_equal_approx(Transform3D.IDENTITY):
		node.global_transform = Transform3D.IDENTITY       # noktalar dünyada: düğüm dünyaya hizalı
	if l < 0.01:
		return
	if sag < 0.0:
		sag = 0.0 if absf(d.y) / l > 0.85 or l < 0.6 else clampf(l * 0.012, 0.0, 0.12)
	Stage.rope_to(node, Stage.sag_points(a, b, sag, 8 if sag > 0.0 else 1))


## Halat düğümü (boş; ağı ilk rope() çağrısı kurar): Stage'in burgulu halatı (renk, yarıçap r).
static func make_rope(parent: Node3D, color := Color("b89a6a"), r := 0.025) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.set_meta("rope", [r, color])
	m.set_meta("no_walk", true)
	m.material_override = Stage.rope_material()
	m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(m)
	return m
