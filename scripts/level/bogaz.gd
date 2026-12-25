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
const QUAY_Y := 1.0
const QUAY_HALF := 255.0        # rıhtımın yarı uzunluğu (x): arazinin bütün genişliği
const TOWER := Vector3(0.0, 0.0, -32.0)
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
var rival_stones: Array = []            # [taş, alt, üst, faz]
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
	_scaffold()
	_crane()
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
func make_november() -> void:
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
	load("res://scripts/level/zemin.gd").yore("kiyi", self, {"su_y": 0.0})      # ZEMİN: yöre paleti, kıyı bantları
	var slope := LowPoly.terrain(-260.0, 260.0, -260.0, -15.0, 52, 30, hf, cf)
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
	Kit.yontma(self, bloklar)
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


## Halil Paşa'nın kulesi: dolu silindir gövde (katı), tepede döşeme ve mazgal halkası; ön mazgalda dört taşlık yuva
func _tower() -> void:
	var body := Props.cyl(self, TOWER_R, TOP_Y - QUAY_Y, TOWER + Vector3(0, (TOP_Y + QUAY_Y) * 0.5, 0), Color.WHITE, Vector3.ZERO, 24)
	# Hisar moloz taş örgüdür (kesme taş ve tuğla hatılı Bizans surunun işi)
	Props.set_pattern(body, C_STONE.lightened(0.3), "rubble")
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
	# Yuvanın altındaki taş sırası (yuvalar bu sıranın üstünde)
	Props.box(self, Vector3(7.0, 0.3, 1.0), Vector3(0, TOP_Y + 0.0, TOWER.z + TOWER_R - 0.6), C_STONE.darkened(0.15))
	# Perde duvar: kuleden yamaca
	for spec in [[Vector3(TOWER_R, 0, -2.0), Vector3(70.0, 0, -60.0)], [Vector3(-TOWER_R, 0, -2.0), Vector3(-70.0, 0, -58.0)]]:
		var a: Vector3 = TOWER + (spec[0] as Vector3)
		var b: Vector3 = spec[1]
		# Yamaca basamak basamak tırmanan parçalar: her parça kendi en alçak zeminine kadar iner, üstte mazgallar
		var yaw := rad_to_deg(atan2(b.x - a.x, b.z - a.z))
		var n := 10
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
			for j in 3:
				var mp := p0.lerp(p1, (j + 0.5) / 3.0)
				dis_t.append([Vector3(mp.x, top - 0.02, mp.z), Vector3(3.2, 1.0 + 0.12 * ((j + k) % 3), 1.0), yaw, C_STONE.darkened(0.1 + 0.05 * ((j * 2 + k) % 3))])
	Kit.yontma(self, dis_t, false, "SurDis")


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
		w.set_meta("gderi_tip", "osm_isci")      # G25b: kadro modeli tipi
		w.set_meta("no_talk", true)
		if i == 0:
			w.set_meta("spk", "SPK_SOLDIER")      # merdivene en yakın işçi: "Merdiven gitti! Adam düştü!"
			shouter = w
		add_child(w)
		w.position = Vector3(-1.0 + i * 1.4, DECK2_Y, z0 + 1.0)
		w.rotation.y = PI
		w.set_activity(["hammer", "stir", "hammer"][i])
		# Elde alet (yayma P3: aletsiz havaya vuruyorlardı): ikisi çekiçle kulenin yüzündeki taşı düzeltir, biri yanındaki
		# teknede harç karıştırır
		if i == 1:
			var tub := w.position + Vector3(0.55, 0.0, -0.35)       # kişinin yerelinde (−0,55, 0, 0,35): sol önü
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
	Mutfak.direkler(arm, [[Vector3(0, 0, -1.2), Vector3(0, 0, len + 0.05), 0.15]], Color("6a4a2c"), 6)
	Props.cyl(arm, 0.32, 0.2, Vector3(0, -0.3, len), Color("4a3a2a"), Vector3(0, 0, 90), 12)
	Props.cyl(arm, 0.04, len * 0.8, Vector3(0, 1.2, len * 0.45), Color("b89a6a"), Vector3(70, 0, 0), 4)     # gergi ipi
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
		_mazgal_pencere(Vector3(c.x, gy, c.z), r, [[-0.8, h * 0.62], [0.35, h * 0.38], [0.9, h * 0.66]])
		Props.make_solid(b)
		for x: float in [-4.0, 0.0, 4.0]:
			d.cyl(0.09, h * 0.8, Vector3(c.x + x, gy + h * 0.4, c.z + r + 1.0), Color("6a4a2c"), Vector3.ZERO, 6)
		for y in range(3, int(h * 0.8), 3):
			d.box(Vector3(9.0, 0.12, 1.2), Vector3(c.x, gy + y, c.z + r + 1.0), C_WOOD)
		d.box(Vector3(0.25, 0.25, 7.0), Vector3(c.x, gy + h + 2.5, c.z + r - 1.5), Color("6a4a2c"))
		var st := Node3D.new()
		add_child(st)
		st.position = Vector3(c.x, gy + 2.0, c.z + r + 2.0)
		Kit.yontma(st, [[Vector3(0, -0.3, 0), Vector3(1.0, 0.6, 0.7), 0.0, C_STONE.darkened(0.1)]])
		Props.cyl(st, 0.03, 4.0, Vector3(0, 2.3, 0), Color("b89a6a"), Vector3.ZERO, 6)
		rival_stones.append([st, gy + 2.0, gy + h - 2.0, randf() * TAU])
	d.build(self)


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
		ev.append(Transform3D(Basis(Vector3.UP, (rng.randi() % 4) * PI * 0.5 + rng.randf_range(-0.35, 0.35)).scaled(Vector3(rng.randf_range(6.0, 9.0), rng.randf_range(4.6, 6.4), rng.randf_range(5.5, 7.5))), Vector3(x, asia_y(x, z) - 0.3, z)))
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
	Scenery.camp(self, Vector3(0, 0, -150), 60.0, 120.0, 90, [Rect2(-60.0, -100.0, 120.0, 90.0)], hf, 3301)
	Scenery.trees(self, Vector3(0, 0, -160), 40.0, 200.0, 80, [Rect2(-90.0, -110.0, 180.0, 100.0), Rect2(-300.0, -17.5, 600.0, 120.0)], hf, 3302)      # rıhtımda ve denizin içinde servi duruyordu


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
