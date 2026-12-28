class_name SiegeTower
extends RefCounted
## Kuşatma kulesi (Bölüm 22, 18 Mayıs 1453): üç katlı tahta iskelet, ıslak deri kaplama, tepede asma köprü,
## altında tekerlekler; önüne yuvarlanan barut fıçısıyla tutuşur.


const _SIPER := preload("res://scripts/level/siper.gd")
const _MUTFAK := preload("res://scripts/level/mutfak.gd")


## Dört köşe direği, aralarında çapraz bağlar ve dört som tahta teker (ASCI 44: düz silindirlerdi). 22 ve 22o ortak.
static func iskelet(tower: Node3D, wood: Color) -> void:
	var l: Array = []
	for sx: float in [-2.2, 2.2]:
		for sz: float in [-2.2, 2.2]:
			l.append([Vector3(sx, 0.35, sz), Vector3(sx * 0.985, 14.1, sz * 0.985), 0.17])
	# Yan ve arka yüzlerin çaprazları: her katta bir, yönleri değişir (arka yüzün ortası merdivene açık)
	for li in 3:
		var y: float = [0.95, 5.15, 9.35][li]
		var s := 1.0 if li % 2 == 0 else -1.0
		for sx: float in [-2.2, 2.2]:
			l.append([Vector3(sx, y, -2.1 * s), Vector3(sx, y + 4.0, 2.1 * s), 0.075])
	# Dingiller
	for sz: float in [-1.9, 1.9]:
		l.append([Vector3(-2.35, 0.6, sz), Vector3(2.35, 0.6, sz), 0.11])
	_MUTFAK.direkler(tower, l, wood, 2205)
	for sx: float in [-1.9, 1.9]:
		for sz: float in [-1.9, 1.9]:
			_teker(tower, Vector3(sx, 0.6, sz), wood.darkened(0.12))


static func _teker(parent: Node3D, pos: Vector3, renk: Color) -> void:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees = Vector3(pos.z * 9.0, 0, 90)
	parent.add_child(g)
	Props.cyl(g, 0.575, 0.2, Vector3.ZERO, renk, Vector3.ZERO, 16)
	for s: float in [-1.0, 1.0]:      # üç tahtayı tutan iki kuşak
		for x: float in [-0.22, 0.22]:
			Props.box(g, Vector3(0.12, 0.05, 0.98), Vector3(x, s * 0.115, 0), renk.darkened(0.2))
	var dm := Color("3b3a3d")
	Props.cyl(g, 0.6, 0.12, Vector3.ZERO, dm, Vector3.ZERO, 16)      # demir çember
	Props.cyl(g, 0.14, 0.36, Vector3.ZERO, renk.darkened(0.3), Vector3.ZERO, 14)      # göbek
	Props.cyl(g, 0.05, 0.42, Vector3.ZERO, dm, Vector3.ZERO, 10)


## Bir kat: dört kiriş, üstünde yan yana tahtalar
static func kat(parent: Node3D, y: float, wood: Color) -> void:
	var l: Array = []
	for s: float in [-2.2, 2.2]:
		l.append([Vector3(-2.55, y - 0.1, s), Vector3(2.55, y - 0.1, s), 0.12])
		l.append([Vector3(s, y - 0.12, -2.5), Vector3(s, y - 0.12, 2.5), 0.12])
	_MUTFAK.direkler(parent, l, wood.darkened(0.08), int(y * 31.0))
	_SIPER.tahta_kapak(parent, Vector3(0, y + 0.1, 0), 4.7, 4.7, 0.1, wood.lightened(0.05), Vector3.ZERO, int(y * 17.0))


## Bir katın döşemesinin katısı (22o kat kat kurar)
static func kat_katisi(parent: Node3D, y: float) -> StaticBody3D:
	return _MUTFAK.kati(parent, Vector3(4.8, 0.3, 4.8), Vector3(0, y, 0))


## Dip gövdesi: tekerlekler ve dingillerin arasından yürünmez
static func dip_katisi(tower: Node3D) -> StaticBody3D:
	var b := Props.solid(tower, Vector3(4.8, 1.6, 4.8), Vector3(0, 0.8, 0), Color("4a3220"))
	b.get_child(0).visible = false
	return b


## Arka yüze (ordugâh tarafı) dayalı merdiven, ikinci kata çıkar
static func arka_merdiven(tower: Node3D) -> Ladder:
	var ld := Ladder.new(9.3, 6.0)
	ld.position = Vector3(0, 0, 2.5 + 9.3 * sin(deg_to_rad(6.0)) - 0.1)
	ld.inilir = true      # çıkan iner
	tower.add_child(ld)
	return ld


## Kuşatma kulesi: üç katlı tahta iskelet, ıslak deri kaplama, tepede asma köprü, altında tekerlekler. Dibi, katları, ön ve
## iki yan yüzü katı; arkası merdivene açık.
static func build(parent: Node3D, pos: Vector3) -> Node3D:
	var tower := Node3D.new()
	tower.position = pos
	parent.add_child(tower)
	var wood := Color("4a3220")
	iskelet(tower, wood)
	for y: float in [0.8, 5.0, 9.2, 13.4]:
		kat(tower, y, wood)
		kat_katisi(tower, y)
	dip_katisi(tower)
	arka_merdiven(tower)
	_MUTFAK.kati(tower, Vector3(4.7, 13.0, 0.14), Vector3(0, 7.2, -2.35))
	for sx: float in [-2.35, 2.35]:
		_MUTFAK.kati(tower, Vector3(0.14, 13.0, 4.7), Vector3(sx, 7.2, 0))
	for li in 3:
		var y: float = [3.0, 7.2, 11.4][li]
		# Islak deri kaplama: üst üste binen parçalar (düz levha değil); ön yüzde okçu mazgalları
		SiegeField.hide_panel(tower, Vector3(0, y, -2.35), 4.7, 3.8, false, 221 + li)
		for sx: float in [-1.0, 1.0]:
			SiegeField.hide_panel(tower, Vector3(sx * 2.35, y, 0), 4.7, 3.8, true, 231 + li * 2 + int(sx))
		for k in 2:
			Props.box(tower, Vector3(0.3, 0.8, 0.05), Vector3(-1.2 + k * 2.4, y + 0.6, -2.45), Color("140f0b"))
	var cp: Array = []      # çapraz kirişler: damarlı, tek çizim
	for y: float in [3.0, 7.2, 11.4]:
		for d: float in [-35.0, 35.0]:
			cp.append([_MUTFAK.kalas_xf(Vector3(0.18, 5.2, 0.14), Vector3(0, y, -2.45 - 0.02 * signf(d)), Vector3(0, 0, d)), wood.lightened(0.14)])
	_MUTFAK.kalaslar(tower, cp)
	const SIPER := _SIPER      # ASCI 44: asma köprü ve hasır korkuluk düz levhaydı
	# Asma köprü kaldırılmış durur: alt kenarı tepe döşemesinin ön kenarına menteşeli (y 13,5; z −2,5), üstü hafif öne yatık. Eskiden
	# 1,3 m önde boşlukta, ters eğik asılıydı; zincirin iki ucu da bir şeye bağlı değildi
	SIPER.tahta_kapak(tower, Vector3(0, 15.1, -3.08), 3.0, 3.4, 0.15, wood.lightened(0.06), Vector3(-110, 0, 0), 22)
	var demir := Color("33323a")
	_MUTFAK.direkler(tower, [[Vector3(-1.62, 13.5, -2.52), Vector3(1.62, 13.5, -2.52), 0.05, false, demir],
		[Vector3(-1.72, 13.3, -2.3), Vector3(-1.72, 16.9, -2.3), 0.08], [Vector3(1.72, 13.3, -2.3), Vector3(1.72, 16.9, -2.3), 0.08]], wood.lightened(0.1), 23)
	# Tepede hasır korkuluk (okçuların siperi) ve asma köprünün zincirleri
	for sx: float in [-1.0, 1.0]:
		SIPER.cit(tower, Vector3(sx * 2.3, 13.6, 0), 4.6, 1.2, 5, false).rotation.y = PI * 0.5
		Stage.rope(tower, Vector3(sx * 1.42, 16.55, -3.62), Vector3(sx * 1.7, 16.72, -2.36), 0.12, 0.028, demir)
	SIPER.cit(tower, Vector3(0, 13.6, 2.3), 4.6, 1.2, 6, false)
	preload("res://scripts/world/ist/kumas.gd").bayrak(tower, Vector3(0.6, 16.25, -0.86), Vector3.BACK, 1.8, 1.1, Color("b3262d"), [], 8, "Sancak")
	_MUTFAK.direkler(tower, [[Vector3(0.6, 13.6, -0.9), Vector3(0.6, 16.4, -0.9), 0.05]], wood.lightened(0.2), 15)
	var _fire_light := OmniLight3D.new()
	_fire_light.name = "FireLight"
	_fire_light.position = Vector3(0, 4.0, -2.8)
	_fire_light.light_color = Color("ff8a3a")
	_fire_light.light_energy = 0.0
	_fire_light.omni_range = 40.0
	tower.add_child(_fire_light)
	return tower


## Kuleye ateş: her isabette alevler büyür (level 1..3). Alev düğümlerini döndürür.
static func burn(tower: Node3D, level: int) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for i in 4 * level:
		var f := Flame.blaze(tower, randf_range(0.4, 0.9), randf_range(1.2, 2.6), Vector3(randf_range(-2.2, 2.2), randf_range(0.8, 5.0 + level * 4.0), randf_range(-2.4, -1.6)))      # alev (eskiden turuncu koni)
		out.append(f)
	var l := tower.get_node_or_null("FireLight") as OmniLight3D
	if l:
		l.light_energy = 3.0 + level * 4.0
	return out
