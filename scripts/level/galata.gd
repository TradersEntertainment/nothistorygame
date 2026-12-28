class_name Galata
extends Node3D
## Bölüm 10G: Galata. Ceneviz'in tarafsız mahallesi: rıhtım, dar sokak, iki tarafa da mal satan tezgâhlar,
## limanda Venedik kadırgası, tepede Galata Kulesi. Haliç'in karşısında surlar ve kubbeler (ufuk boş kalmaz).
## Rıhtım z = 0 çizgisidir; su +z, mahalle −z tarafında.

const WATER_Y := -1.2
const SPAWN := Vector3(-22.0, 0.0, -4.0)
const FISH := Vector3(-14.0, 0.0, -2.2)
const WINE := Vector3(-4.0, 0.0, -9.6)
const NOTARY := Vector3(6.0, 0.0, -10.0)
const DOUBLE := Vector3(-8.0, 0.0, -2.0)
const GANGWAY := Vector3(17.0, 0.0, 0.6)
const SHIP_START := Vector3(19.0, WATER_Y, 7.0)
const FATIH_POINT := Vector3(106.0, 0.0, -2.0)      # Haliç'in ağzı, Galata surunun doğusunda, zincirin önündeki burun (gemi içeriye, batıya gidiyordu)
const TOWER := Vector3(8.0, 0.0, -58.0)
const Cephe := preload("res://scripts/level/cephe.gd")
const ALLEY_X0 := 4.0
const ALLEY_X1 := 12.0

var ship: Node3D
var npcs: Dictionary = {}
var fatih: Person
var fatih_guards: Array = []
var lights: Array = []
var rowboat := false          # 10G: rıhtım önünde Tolga'yı getiren kayık ve kürekçi (görsel)
var _t := 0.0
## Tek harita: Haliç, karşı şehir, Galata'nın geri kalanı ve Osmanlı yakası World1453'ten gelir
var in_world := true
var world: SiegeField


func _ready() -> void:
	Audio.voice_space("outdoor")
	_build_sky()
	_build_ground()
	if not in_world:
		_build_water()
	_build_houses()
	_build_tower()
	_build_tower_climb()
	_build_backstreets()
	_build_stalls()
	_build_ship()
	if rowboat:
		_build_rowboat()
	_build_far_shore()
	_build_end_walls()
	if in_world:
		world = World1453.build(self, "galata", [Rect2(-46.0, -72.0, 92.0, 73.2)], false)
		_gece_isiklari()
	var ad := Dressing.new(1349)
	_arsalar(ad)
	ad.build(self)
	_build_people()
	Dressing.auto(self, {"style": "galata", "seed": 1267, "rect": Rect2(-43, -69, 86, 69), "y_max": 3.0, "walkers": 9, "edge_gap": 2.4, "edge_chance": 0.9, "open_clear": 3.0, "open_gap": 7.0, "open_chance": 0.8,
		"yaya_yok": [Rect2(-43.0, -69.0, 86.0, 6.5)], "reserved": [Rect2(14.0, -3.0, 10.0, 5.0), Rect2(ALLEY_X0, -30.0, ALLEY_X1 - ALLEY_X0, 6.0), Rect2(TOWER.x - 7.0, TOWER.z - 7.0, 20.0, 18.0)],
		"people": GAL_PEOPLE})


const GAL_PEOPLE := [
	{"coat": Color("7a5a3a"), "pants": Color("3a3a3a"), "mustache": true},
	{"coat": Color("5a6a4a"), "pants": Color("3a3a3a"), "hat": "plume"},
	{"coat": Color("8a4a3a"), "pants": Color("3a3a3a"), "hat": "turban", "mustache": true},
	{"coat": Color("4a5a7a"), "pants": Color("3a3a3a"), "skirt": true, "hair": Color("5a3a1e")},
	{"coat": Color("6a2a3a"), "pants": Color("2a2a2a"), "beard": true, "hat": "plume", "skin": Color("e8b894")},
	{"coat": Color("d8c8a8"), "pants": Color("5a4028"), "apron": Color("f0e8d8"), "mustache": true},
]


func _process(delta: float) -> void:
	_t += delta
	if ship:
		ship.rotation.z = sin(_t * 0.8) * 0.015
	Night.flicker(lights, _t)


func _build_sky() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color("4a86c8")
	sm.sky_horizon_color = Color("d8e4ea")
	sm.ground_horizon_color = Color("b8b0a0")
	sky.sky_material = sm
	e.background_mode = Environment.BG_SKY
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 0.82
	e.fog_enabled = true
	e.fog_light_color = Color("b8c8d4")
	e.fog_density = 0.004
	e.fog_sky_affect = 0.0
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38, -30, 0)
	sun.light_color = Color("ffe8c8")
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)
	SkyBody.attach(self, sun)


func _build_ground() -> void:
	# Rıhtım ve sokak: arnavut kaldırımı; mahalle hafifçe yokuş (basamaklarla)
	var rihtim := Props.solid(self, Vector3(90, 0.4, 30), Vector3(0, -0.2, -13.0), Color.WHITE)
	Props.set_pattern(rihtim, Color("b8aa94"), "cobble")
	load("res://scripts/level/zemin.gd").doseme_kir_dugum(rihtim)      # ZEMİN: kir/aşınma
	# Rıhtım duvarı: döşemenin ucuyla bir hizada, dibe kadar (duvar 0,8 m içerideydi: döşeme suyun üstünde ince levha gibi duruyor, yüzen altına giriyordu)
	Props.set_pattern(Props.solid(self, Vector3(90, 3.2, 1.2), Vector3(0, -1.62, 1.39), Color.WHITE), Color("a89880"), "ashlar")
	var baba_yeni: bool = preload("res://scripts/level/mutfak.gd").acik()
	var babalar: Array = []
	for x in range(-40, 41, 8):
		var bb := Props.cyl(self, 0.22, 0.7, Vector3(x, 0.35, 0.9), Color("5a4a3a"), Vector3.ZERO, 8)
		Props.make_solid(bb)      # rıhtım babası katı
		bb.visible = not baba_yeni
		babalar.append(Transform3D(Basis(Vector3.UP, 2.2 + sin(x * 1.7) * 0.6), Vector3(x, 0, 0.9)))
	if baba_yeni:      # düz kısa silindirdi: devşirme sütundan yontma taş baba, boynunda halat
		load("res://scripts/level/donanma.gd").baba_toplu(self, babalar)
	# Rıhtımın su kenarı açık (eskiden boydan boya görünmez duvar: iskeleye, kayığa, gemiye geçilemiyordu). Suya düşeni
	# WorldWalk kıyıya çıkarır; sokağın uçları Ceneviz surlarının kapılarından dünyanın Galata'sına açılır
	# Arka sıra evlerin arasındaki aralıklar (sur dibinde, ara sokağın iki yanında) zeminin bittiği yere açılıyordu:
	# oradan dolgusuz boşluğa düşülürdü. Kaldırımın arka kenarı boyunca bahçe duvarı; ara sokak (kule yolu) açık kalır.
	for seg in [[-44.0, ALLEY_X0], [ALLEY_X1, 44.0]]:
		var gw := Props.solid(self, Vector3(seg[1] - seg[0], 2.4, 0.5), Vector3((seg[0] + seg[1]) * 0.5, 1.2, -28.2), Color.WHITE)
		Props.set_pattern(gw, Color("b8a88c"), "ashlar")


## Sokağın iki ucu: Ceneviz surları (Galata gerçekten surluydu). Sokak görünmez duvarla değil, mazgallı bir sur,
## kapalı bir kapı ve bir kuleyle biter (oyuncu: "görünmez engel var").
var _kanatlar := {}      # -1.0 batı, 1.0 doğu: kapalı kapı kanatları


## Kapıyı açar (Bölüm 27: kasaba kapılarını kendisi açtı): iki kanat sokağa doğru açılmış, geçidin iki yanında durur
func kapi_ac(sgn: float) -> void:
	var eski: Node3D = _kanatlar.get(sgn)
	if eski == null or not is_instance_valid(eski):
		return
	_kanatlar.erase(sgn)
	eski.queue_free()
	var wx := sgn * 44.8
	for s: float in [-1.0, 1.0]:
		var k := Props.solid(self, Vector3(1.96, 4.5, 0.2), Vector3(wx - sgn * 1.6, 2.25, -13.0 + s * 2.12), Color.WHITE)
		k.get_child(0).visible = false
		k.set_meta("no_climb", true)
		var kl: Array = []
		for yuz: float in [-1.0, 1.0]:
			for i in 6:
				kl.append([Vector3(0.322, 4.48, 0.08), Vector3(-0.82 + i * 0.328, 0.0, yuz * 0.05), Color("6b4a2e").darkened(0.06 * ((i * 5) % 3))])
			for by: float in [-1.7, -0.45, 0.8, 1.85]:
				kl.append([Vector3(1.86, 0.14, 0.04), Vector3(0.0, by, yuz * 0.105), Color("3a3634")])
		preload("res://scripts/level/mutfak.gd").kalaslar(k, kl)


func _build_end_walls() -> void:
	var stone := Color("cdbd9e")
	for sgn in [-1.0, 1.0]:
		var wx: float = sgn * 44.8
		var face: float = wx - sgn * 0.6
		# Surda kapı (açık): z −15..−11 arası geçit, üstünde kemer
		for seg: Vector2 in [Vector2(-28.2, -15.0), Vector2(-11.0, 1.8)]:
			var wall := Props.solid(self, Vector3(1.2, 6.5, seg.y - seg.x), Vector3(wx, 3.25, (seg.x + seg.y) * 0.5), Color.WHITE)
			Props.set_pattern(wall, stone, "ashlar")
			wall.set_meta("no_climb", true)
		Props.set_pattern(Props.solid(self, Vector3(1.2, 2.0, 4.0), Vector3(wx, 5.5, -13.0), Color.WHITE), stone, "ashlar")
		# Surun ve kulenin temeli: sokağın dışında zemin denize iner, duvarın altından deniz görünüyordu
		for tm: Array in [[Vector3(1.3, 3.2, 13.1), Vector3(wx, -1.65, -4.7)], [Vector3(1.3, 1.6, 13.3), Vector3(wx, -0.85, -21.6)], [Vector3(3.7, 3.2, 4.1), Vector3(wx - sgn * 1.0, -1.65, -3.5)]]:
			var tb := Props.solid(self, tm[0], tm[1], Color.WHITE)
			Props.set_pattern(tb, stone.darkened(0.12), "ashlar")
			tb.set_meta("no_climb", true)
		# Mazgallar ve yürüyüş yolu kenarı
		Props.box(self, Vector3(1.5, 0.25, 30.0), Vector3(wx, 6.55, -13.2), stone.darkened(0.12))
		var z := -27.9
		while z < 1.4:
			var dz := Props.box(self, Vector3(1.3, 0.9, 0.7), Vector3(wx, 7.1, z), Color.WHITE)
			Props.set_pattern(dz, stone.darkened(0.05), "ashlar")
			Props.make_solid(dz)
			z += 1.4
		# Kapı: geçidin tam ortasında, kuşatma boyunca kapalı ve katı iki kanat (kalas, demir kuşak, sürgü), üstünde Ceneviz arması
		# (kanatlar bir metre yanda çizilmişti, içlerinden geçiliyor, yanlarında boşluk kalıyordu)
		var gz := -13.0
		var kanat := Props.solid(self, Vector3(0.24, 4.5, 4.0), Vector3(wx, 2.25, gz), Color.WHITE)
		kanat.get_child(0).visible = false
		kanat.set_meta("no_climb", true)
		var kl: Array = []
		for yuz: float in [-1.0, 1.0]:
			for k in 12:
				kl.append([Vector3(0.1, 4.48, 0.322), Vector3(yuz * 0.07, 0.0, -1.83 + k * 0.333), Color("6b4a2e").darkened(0.06 * ((k * 5) % 3))])
			for by: float in [-1.7, -0.45, 0.8, 1.85]:
				for k: float in [-1.0, 1.0]:
					kl.append([Vector3(0.05, 0.14, 1.9), Vector3(yuz * 0.14, by, k * 0.98), Color("3a3634")])
		kl.append([Vector3(0.12, 0.2, 2.6), Vector3(-sgn * 0.2, -0.85, 0.0), Color("55402a")])      # içeriden vurulmuş sürgü
		preload("res://scripts/level/mutfak.gd").kalaslar(kanat, kl)
		_kanatlar[sgn] = kanat
		Props.box(self, Vector3(0.08, 1.1, 0.9), Vector3(face - sgn * 0.05, 5.4, gz), Color("f2eee4"))
		Props.box(self, Vector3(0.1, 1.1, 0.18), Vector3(face - sgn * 0.06, 5.4, gz), Color("c0392b"))
		Props.box(self, Vector3(0.1, 0.18, 0.9), Vector3(face - sgn * 0.06, 5.5, gz), Color("c0392b"))
		# Kare kule (sokağa taşar), mazgallı ve bayraklı
		var tz := -3.5
		var tower := Props.solid(self, Vector3(3.6, 9.5, 4.0), Vector3(wx - sgn * 1.0, 4.75, tz), Color.WHITE)
		Props.set_pattern(tower, stone.darkened(0.04), "ashlar")
		tower.set_meta("no_climb", true)
		for i in 3:
			Props.box(self, Vector3(0.12, 0.9, 0.3), Vector3(wx - sgn * 2.82, 3.0 + i * 2.2, tz), Color("2a2622"))
		for cx: float in [-1.4, 0.0, 1.4]:
			for cz: float in [-1.6, 1.6]:
				var mz := Props.box(self, Vector3(0.7, 0.9, 0.7), Vector3(wx - sgn * 1.0 + cx, 9.95, tz + cz), Color.WHITE)
				Props.set_pattern(mz, stone.darkened(0.08), "ashlar")      # kulenin taşından (düz krem küptü)
				Props.make_solid(mz)
		Props.cyl(self, 0.05, 3.0, Vector3(wx - sgn * 1.0, 11.0, tz), Color("5a4028"), Vector3.ZERO, 6)
		# Ceneviz sancağı: kıvrılan kumaş (üst üste üç düz kutuydu)
		preload("res://scripts/world/ist/kumas.gd").bayrak(self, Vector3(wx - sgn * 1.0, 12.4, tz + 0.04), Vector3.BACK, 1.3, 0.8, Color("f4f1ea"),
				[[0.0, 0.4, 1.0, 0.6, Color("c0392b")], [0.42, 0.0, 0.56, 1.0, Color("c0392b")]], 12, "Sancak")


func _build_water() -> void:
	var w := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(700, 500)
	pm.subdivide_width = 100
	pm.subdivide_depth = 80
	w.mesh = pm
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/shaders/water.gdshader")
	sh.set_shader_parameter("shallow_color", Color(0.12, 0.3, 0.38))
	sh.set_shader_parameter("deep_color", Color(0.05, 0.14, 0.22))
	sh.set_shader_parameter("foam_color", Color(0.75, 0.8, 0.82))
	sh.set_shader_parameter("wave_height", 0.15)
	sh.set_shader_parameter("shore_z", 1.4)
	sh.set_shader_parameter("foam_width", 1.0)
	sh.set_shader_parameter("sky_tint", Color(0.6, 0.72, 0.8))
	sh.set_shader_parameter("glint", 0.7)
	w.material_override = sh
	w.position = Vector3(0, WATER_Y, 250)
	add_child(w)


const KEPENK := [Color("3a6a5a"), Color("3a5a8a"), Color("6a3a2a"), Color("5a6a3a")]

## Rıhtım evlerinin arkasında kurulacak evler: {c, w (cephe eni), d (derinlik), yaw (cephenin yönü), h, renk, kepenk}. Hepsi
## tek yerde kurulur (_evleri_kur): dört yüzü de süslü, komşuya değen yüz boş geçilir
var _evler: Array = []
var _gece_pencere: Array = []      # gece ışıyan pencereler: Transform3D (camın ortası, dışarı +z)


static func _ev_alani(e: Dictionary) -> Rect2:
	var y: float = e["yaw"]
	var yari := Vector2(e["d"], e["w"]) * 0.5 if absf(sin(y)) > 0.7 else Vector2(e["w"], e["d"]) * 0.5
	return Rect2(Vector2(e["c"].x, e["c"].z) - yari, yari * 2.0)


## _evler'deki evler: gövde, kiremit çatı, önde kapı ve kepenkli pencereler, arkada küçük pencere ve arka kapı, yanlarda kat
## kirişi, pencere ve ışık deliği. Oyuncu artık evlerin arkasına da dolaşır (eskiden üç yanı penceresiz düz kutuydu)
func _evleri_kur(fd: Dressing) -> void:
	var alan: Array = []
	for e: Dictionary in _evler:
		alan.append(_ev_alani(e))
	for i in _evler.size():
		var e: Dictionary = _evler[i]
		var c: Vector3 = e["c"]
		var w: float = e["w"]
		var dep: float = e["d"]
		var h: float = e["h"]
		var yaw: float = e["yaw"]
		var body := Props.solid(self, Vector3(w, h, dep), c + Vector3(0, h * 0.5, 0), Color.WHITE, Vector3(0, rad_to_deg(yaw), 0))
		body.set_meta("facade", true)
		Props.set_pattern(body, e["renk"], "plaster")
		var kucuk := w < 4.0      # yamaç evi: alçak, dar saçaklı çatı
		var roof := Props.prism(self, Vector3(w + (0.3 if kucuk else 0.5), 1.2 if kucuk else 1.5, dep + (0.3 if kucuk else 0.6)), c + Vector3(0, h + (0.6 if kucuk else 0.75), 0), Color("a8483a"), Vector3(0, rad_to_deg(yaw), 0))
		Props.set_pattern(roof, Color("b85a44"), "tiles")
		var cati_g := StaticBody3D.new()      # çatının katısı: dama çıkan kiremidin içine gömülmesin
		cati_g.position = c
		cati_g.rotation.y = yaw
		cati_g.set_meta("facade", true)
		add_child(cati_g)
		Kit.cati_katisi(cati_g, Vector3(0, h, 0), 0.0, w + (0.3 if kucuk else 0.5), dep + (0.3 if kucuk else 0.6), 1.2 if kucuk else 1.5, 0.15 if kucuk else 0.25)
		var r := RandomNumberGenerator.new()
		r.seed = hash(Vector2i(roundi(c.x * 10.0), roundi(c.z * 10.0)))
		var agac := Color("5e422a").lerp(Color("6e5236"), r.randf())
		var kep: Color = e["kepenk"]
		for s in 4:      # 0 ön, 1 sağ yan, 2 arka, 3 sol yan
			var en := w if s % 2 == 0 else dep
			var ya := yaw + s * PI * 0.5
			var yuz := c + Vector3(0, 0, (dep if s % 2 == 0 else w) * 0.5 + 0.01).rotated(Vector3.UP, ya)
			var dis := yuz + Vector3(0, 0, 0.55).rotated(Vector3.UP, ya)
			var kapali := false
			for k in alan.size():
				kapali = kapali or (k != i and (alan[k] as Rect2).has_point(Vector2(dis.x, dis.z)))
			if kapali and s != 0:
				continue
			fd.at(yuz, ya)
			if s == 0:
				fd.house_face(en - 0.3, h, true, kep)
				var n := maxi(1, int((en - 0.3) / 1.7))      # house_face'in pencere dizisi
				for f in maxi(1, int((h - 3.0) / 2.6)):
					for q in n:
						if r.randf() < 0.42 and 4.3 + f * 2.6 + 0.6 <= h:
							_gece_pencere.append(Transform3D(Basis(Vector3.UP, ya), yuz + Vector3(-(en - 0.3) * 0.5 + (q + 0.5) * (en - 0.3) / n, 4.3 + f * 2.6, 0.03).rotated(Vector3.UP, ya)))
				if e.has("tente") and not kapali:
					fd.at(yuz, ya)
					fd.awning(minf(w - 0.8, 2.6), 2.5, e["tente"])
			elif s == 2:
				_arka_yuz(fd, r, en, h, agac, kep)
			else:
				Cephe.yan_duvar(fd, r, en - 0.3, h, minf(3.0, h * 0.5), agac, kep.lerp(Color("6a5a46"), 0.35), (e["renk"] as Color).darkened(0.3))


## Evin arka yüzü: alçak subasman, dar arka kapı, üst katta iki küçük pencere (biri kapalı), köşede dökülmüş sıva
func _arka_yuz(fd: Dressing, r: RandomNumberGenerator, w: float, h: float, agac: Color, kep: Color) -> void:
	var kr := kep.lerp(Color("6a5a46"), 0.45)
	var kx := (w * 0.5 - 1.15) * (1.0 if r.randf() < 0.5 else -1.0)
	Cephe.kapi(fd, r, kx, 0.86, 1.8, Color("4e3420"))
	Cephe.subasman(fd, r, -w * 0.5 + 0.05, w * 0.5 - 0.05, 0.4, Cephe.TAS, Vector2(kx - 0.7, kx + 0.7))
	fd.box(Vector3(w - 0.1, 0.13, 0.09), Vector3(0, minf(3.0, h * 0.55), 0.03), agac)
	Cephe.pencere(fd, r, -kx * 0.7, 1.75, 0.46, 0.5, agac, kr, -1.0)
	for f in maxi(1, int((h - 3.0) / 2.6)):
		var y := minf(3.0, h * 0.55) + 1.15 + f * 2.6
		if y + 0.5 > h:
			break
		for sx: float in [-1.0, 1.0]:
			Cephe.pencere(fd, r, sx * w * 0.26 + r.randf_range(-0.25, 0.25), y, 0.5, 0.72, agac, kr, 0.0 if r.randf() < 0.5 else r.randf_range(15.0, 55.0))
	Cephe.dokuk(fd, r, -signf(kx) * (w * 0.5 - 0.7), 2.4, 0.7, 0.5)
	if w > 4.6:      # duvar dibinde odun, fıçı, saksı, sıra
		var yan := Vector3(-signf(kx) * (w * 0.5 - 1.25), 0, 0.45)
		match r.randi() % 5:
			0, 1: fd.firewood(yan)
			2: fd.barrels(yan)
			3: fd.pots(yan * Vector3(1, 0, 0.3))
			4: fd.bench(yan)


## Evlerin arkasındaki görünen zemin (yerel y): bölgenin kendi döşemesi ya da onun üstüne çıkan dünya arazisi
func _zemin(x: float, z: float) -> float:
	if world == null:
		return 0.0
	var xf := World1453.region("galata")
	var w := xf * Vector3(x, 0, z)
	return maxf(-0.05, (xf.affine_inverse() * Vector3(w.x, HornWorld.north_surf(w.x, w.z), w.z)).y)


func _yerde(x: float, z: float) -> Vector3:
	return Vector3(x, _zemin(x, z), z)


## Evlerin arkasındaki boş arsalar: örme çitli bostanlar, kuru taş duvarlı meyve bahçesi, kuyu, saman, çamaşır. Dünya bu alana
## ev koymaz; arkaya dolaşan oyuncu taş döşeli bomboş bir düzlük görüyordu. Dünyadan sonra kurulur: hepsi görünen araziye oturur
func _arsalar(fd: Dressing) -> void:
	var Yama := load("res://scripts/world/ist/bitki_yama.gd")
	# [merkez, en-boy, tür, tohum, kapının yanı (0 +z, 1 +x, 2 −z, 3 −x)]
	for a: Array in [[Vector3(-33.0, 0, -36.2), Vector2(17.0, 8.0), "bostan", 3, 2], [Vector3(-33.5, 0, -57.0), Vector2(15.0, 17.0), "bahce", 5, 1],
			[Vector3(-17.6, 0, -58.5), Vector2(9.0, 12.0), "bostan", 4, 0], [Vector3(33.5, 0, -36.0), Vector2(16.0, 7.0), "bostan", 6, 2],
			[Vector3(35.3, 0, -60.0), Vector2(12.0, 16.0), "bahce", 8, 3]]:
		var k := Node3D.new()
		k.position = a[0]
		add_child(k)
		var al: Vector2 = a[1]
		var o: Vector3 = a[0]
		Yama.patch(k, a[2], al, 0.5, 0, a[3], func(x: float, z: float) -> float: return _zemin(o.x + x, o.z + z))
		for s in 4:
			var boy := al.x if s % 2 == 0 else al.y
			var uz := (al.y if s % 2 == 0 else al.x) * 0.5 + 0.12
			var parca: Array = [[0.0, boy]]
			if s == int(a[4]):      # kapı boşluğu: 1,5 m
				parca = [[-boy * 0.25 - 0.375, boy * 0.5 - 0.75], [boy * 0.25 + 0.375, boy * 0.5 - 0.75]]
			for q: Array in parca:
				var n := maxi(1, roundi(float(q[1]) / 2.6))      # kısa parçalar: çit yamacı izler
				var pb := float(q[1]) / n
				for i in n:
					var qx := float(q[0]) - float(q[1]) * 0.5 + pb * (i + 0.5)
					var c := Node3D.new()
					c.position = Vector3(qx, 0, uz).rotated(Vector3.UP, s * PI * 0.5)
					var u := Vector3(pb * 0.5, 0, 0).rotated(Vector3.UP, s * PI * 0.5)
					var y0 := _zemin(o.x + c.position.x - u.x, o.z + c.position.z - u.z)
					var y1 := _zemin(o.x + c.position.x + u.x, o.z + c.position.z + u.z)
					c.position.y = (y0 + y1) * 0.5
					c.rotation = Vector3(0, s * PI * 0.5, atan2(y1 - y0, pb))
					k.add_child(c)
					Yama.build_cit(c, 0.5, 0, pb)
	fd.at(Vector3.ZERO, 0.0)
	fd.well(_yerde(-23.6, -43.6))
	fd.trough(_yerde(-26.4, -43.4))
	fd.hay(_yerde(27.0, -51.2))
	fd.cart(_yerde(-24.4, -67.6))
	fd.firewood(_yerde(24.8, -56.0))
	for q: Array in [[Vector3(-29.0, 0, -42.6), Vector3(-34.6, 0, -43.0)], [Vector3(38.0, 0, -42.2), Vector3(41.6, 0, -46.4)]]:
		var iy := (_zemin(q[0].x, q[0].z) + _zemin(q[1].x, q[1].z)) * 0.5 + 2.2      # ip düz, direkler kendi zemininden
		for p: Vector3 in q:
			var y0 := _zemin(p.x, p.z) - 0.1
			fd.cyl(0.05, iy + 0.1 - y0, Vector3(p.x, (iy + 0.1 + y0) * 0.5, p.z), Color("5f4830"), Vector3.ZERO, 7)
		fd.laundry(Vector3(q[0].x, iy, q[0].z), Vector3(q[1].x, iy, q[1].z))


## Saat akşama dönünce ışıyan pencereler: dünyanın gece düğümlerine katılır (SiegeField.set_mode ve açık dünyanın gün akışı yakar)
func _gece_isiklari() -> void:
	if world == null or _gece_pencere.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var q := QuadMesh.new()
	q.size = Vector2(0.56, 0.88)
	mm.mesh = q
	mm.instance_count = _gece_pencere.size()
	for i in _gece_pencere.size():
		mm.set_instance_transform(i, _gece_pencere[i])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("e8a850")
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var k := Node3D.new()
	k.name = "GalataGece"
	k.visible = false
	k.add_child(mi)
	add_child(k)
	world._night.append(k)


## Ceneviz evleri: sıvalı, ahşap cumbalı, kiremit çatılı; iki sıra (sokağın iki yanı).
func _build_houses() -> void:
	var cols := [Color("e8d8b8"), Color("d8b890"), Color("c8a888"), Color("e0c8a8"), Color("d0b8a0")]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1267
	for row in 2:
		var z := -13.5 if row == 0 else -24.0
		var x := -42.0
		var i := 0
		while x < 42.0:
			var w := rng.randf_range(5.0, 7.5)
			var h := rng.randf_range(6.0, 10.0) + row * 3.0
			var c: Color = cols[i % cols.size()]
			var kit := row == 0 and Kit.has_village()
			if kit:
				w = clampf(roundf(w / 2.0), 2.0, 4.0) * 2.0
			# Kuleye çıkan ara sokak (x = 5 .. 11) boş kalır
			if x < ALLEY_X1 and x + w > ALLEY_X0:
				x += w
				i += 1
				continue
			if kit:
				# Ön sıra: Ceneviz işi modüler evler (Quaternius Medieval Village, CC0): taş zemin kat, sıvalı üst katlar,
				# kemerli pencere ve kapılar, kepenk, balkon, oluklu kiremit
				var floors := clampi(roundi(h / 3.12), 2, 3)
				var hr := RandomNumberGenerator.new()
				hr.seed = 5100 + i
				Kit.house(self, Vector3(x + w * 0.5, 0, z), 0.0, int(w / 2.0), floors, hr,
					{"depth": 3, "brick": i % 3 != 2, "tint": Color.WHITE.lerp(c, 0.5), "balcony": 0.3})
				x += w
				i += 1
				continue
			# Arka sıra: dört yüzü de ev (eskiden yalnız sokağa bakan yüzünde düz levha pencere vardı, kapısı yoktu)
			_evler.append({"c": Vector3(x + w * 0.5, 0, z - 3.0), "w": w - 0.2, "d": 6.0, "yaw": 0.0, "h": h + row * 1.2, "renk": c,
				"kepenk": KEPENK[i % KEPENK.size()]})
			x += w
			i += 1
	# Ceneviz bayrakları (beyaz üstüne kırmızı haç)
	for x in [-30.0, -6.0, 18.0]:
		Props.cyl(self, 0.05, 4.0, Vector3(x, 2.0, -9.5), Color("5a4028"), Vector3.ZERO, 5)
		preload("res://scripts/world/ist/kumas.gd").bayrak(self, Vector3(x, 3.98, -9.45), Vector3.BACK, 1.4, 0.9, Color("f4f1ea"),
			[[0.43, 0.0, 0.57, 1.0, Color("c8262f")], [0.0, 0.4, 1.0, 0.6, Color("c8262f")]], 10, "Sancak")      # ASCI 44: düz levhaydı


func _build_tower() -> void:
	var t := Vector3(8.0, 0.0, -58.0)
	# Galata Kulesi (Ceneviz, 1348): kaba yonu gri taş gövde, küçük kemerli mazgal pencereler, tepede kemerli
	# gözetleme katı, taş konsollu saçak ve kurşun kaplı sivri külah (bugünkü kubbemsi külah sonradan)
	# Gövde (içi boş, duvar içi merdivenli) _build_tower_climb'de kurulur
	var dark := Color("2a2a30")
	for lv in 4:
		for k in 4:
			var a := TAU * (k + 0.5 * (lv % 2)) / 4.0 + 0.3
			if lv == 0 and absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.6:
				continue  # yükseltilmiş kapının yanı
			var wp := t + Vector3(sin(a) * 4.2, 8.0 + lv * 4.5, cos(a) * 4.2)
			Props.box(self, Vector3(0.5, 1.0, 0.1), wp, dark, Vector3(0, rad_to_deg(a), 0))
			Props.ball(self, 0.25, wp + Vector3(0, 0.5, 0), dark, Vector3(1, 1, 0.3), 8).rotation.y = a
	# Gözetleme katının altında açık taş kuşak (açıklıklar gerçek: _build_tower_climb)
	Props.cyl(self, 4.28, 0.35, t + Vector3(0, 26.6, 0), Color("d8ccb8"), Vector3.ZERO, 20)
	# Taş konsollar ve saçak
	for k in 24:
		var a := TAU * k / 24.0
		Props.box(self, Vector3(0.35, 0.5, 0.5), t + Vector3(sin(a) * 4.35, 29.65, cos(a) * 4.35), Color("c8bca6"), Vector3(0, rad_to_deg(a), 0))
	Props.cyl(self, 4.6, 1.2, t + Vector3(0, 30.4, 0), Color("d0c4ae"), Vector3.ZERO, 20)
	Props.cyl(self, 4.4, 7.0, t + Vector3(0, 34.5, 0), Color("5c6674"), Vector3.ZERO, 20, 0.2)
	Props.box(self, Vector3(0.14, 1.6, 0.14), t + Vector3(0, 38.6, 0), Color("d8b040"))
	Props.box(self, Vector3(0.8, 0.12, 0.12), t + Vector3(0, 38.9, 0), Color("d8b040"))
	# Tepe (kulenin dibi meydan seviyesinde), yamaçtaki evler (kule tek başına kalmasın; sokak açık)
	Props.ball(self, 30.0, t + Vector3(0, -30.2, 6.0), Color("8a8a6a"), Vector3(1.6, 1.0, 1.0), 12)
	# Yamaç evleri: _build_backstreets (sokak ve meydan evleriyle birlikte, çakışan kurulmaz)


## Kule sokağının iki yanı ve kule meydanının çevresi: Ceneviz evleri (kepenkli pencereler, kapılar, kiremit çatılar),
## altta uzanan kaldırım. Eskiden sokak ve meydanın ötesi boş kalıyor, kenarlardan ufka karanlık zemin görünüyordu.
func _build_backstreets() -> void:
	var under := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(160, 0.1, 110)
	under.mesh = bm
	under.position = Vector3(0, -0.12, -78)
	under.material_override = Props.mat(Color("a8987e"), 0.0, false, "cobble", false)
	add_child(under)
	var cols := [Color("e8d8b8"), Color("d8b890"), Color("c8a888"), Color("e0c8a8"), Color("d0b8a0"), Color("c8b8a8")]
	var shutters := KEPENK
	var rng := RandomNumberGenerator.new()
	rng.seed = 1348
	var fd := Dressing.new(1348)
	var t := TOWER
	# [merkez, genişlik (sokak boyunca), derinlik, sokağa bakan yön (yaw)]
	var specs: Array = []
	var z := -30.5
	while z > -47.0:
		var w := rng.randf_range(4.2, 5.6)
		specs.append([Vector3(ALLEY_X0 - 3.2, 0, z - w * 0.5), w, 6.0, PI / 2.0])
		specs.append([Vector3(ALLEY_X1 + 3.2, 0, z - w * 0.5 - 0.6), w, 6.0, -PI / 2.0])
		z -= w + 0.1
	# Meydanın batı ve doğu kenarı (sokağa bakar), arkası
	for k in 4:
		var mz := t.z + 8.0 - k * 5.4
		specs.append([Vector3(t.x - 15.2, 0, mz), 5.2, 6.0, PI / 2.0])
		specs.append([Vector3(t.x + 15.2, 0, mz), 5.2, 6.0, -PI / 2.0])
	for k in 5:
		specs.append([Vector3(t.x - 11.0 + k * 5.5, 0, t.z - 14.2), 5.3, 6.0, 0.0])
	# Meydanın güney köşeleri (sokak ağzının iki yanı)
	specs.append([Vector3(t.x - 8.0, 0, t.z + 14.2), 7.5, 6.0, PI])
	specs.append([Vector3(t.x + 8.5, 0, t.z + 14.2), 7.0, 6.0, PI])
	# Sur merdiveninin ayağı ve meydandan oraya varılan yer boş kalır: sokağın doğu sırasının son evi meydanın köşesine
	# taşıp merdivenin dibini kapatıyordu (iki yanı ev, önü ev: merdivene çıkılamıyordu)
	var dolu: Array = [Rect2(t.x + 4.0, t.z + 6.0, 8.0, 5.0)]
	for e: Dictionary in _evler:      # rıhtımın ikinci sırası
		dolu.append(_ev_alani(e))
	# Köşe evleri sokağın son evleriyle iç içeydi: meydanın evleri (son 15) önce yer alır, sokak sırası köşe evinde biter
	var yeni: Array = []
	for i in specs.size():
		var sp: Array = specs[i]
		var h := rng.randf_range(6.5, 10.5)
		var e := {"c": sp[0], "w": sp[1], "d": sp[2], "yaw": sp[3], "h": h, "sokak": i < specs.size() - 15}
		if not _ev_alani(e).intersects(dolu[0]):      # rastgele sıra eskisi gibi aksın (meydan aynı kalsın)
			e["renk"] = cols[rng.randi() % cols.size()]
			e["kepenk"] = shutters[rng.randi() % shutters.size()]
			if rng.randf() < 0.5:
				e["tente"] = [Color("b3262d"), Color("2f5fa8"), Color("d8b040"), Color("3a6b3a")][rng.randi() % 4]
			yeni.append(e)
	for k in 14:      # yamaç evleri (kulenin güneyi): denize bakar
		yeni.append({"c": t + Vector3(-25.93 + k * 4.0, 0, 12.07 + (k % 3) * 2.0), "w": 3.6, "d": 3.6, "yaw": 0.0, "h": 5.0, "renk": Color("e0ccb0"), "kepenk": KEPENK[k % 4], "yamac": true})
	for tur in 3:
		for e: Dictionary in yeni:
			if tur != (2 if e.get("yamac", false) else (1 if e.get("sokak", false) else 0)):
				continue
			var al := _ev_alani(e).grow(-0.02)
			var bos := true
			for d: Rect2 in dolu:
				bos = bos and not d.intersects(al)
			if bos and tur == 2 and e["c"].x > ALLEY_X0 - 2.0 and e["c"].x < ALLEY_X1 + 2.0:
				bos = false      # sokağın ağzı ve üstü açık
			for w2: float in ([4.8, 4.2, 3.6, 3.2] if tur == 1 and not bos else []):      # sıranın son evi köşe evine kadar daralır
				if bos or w2 >= float(e["w"]):
					continue
				var dar := e.duplicate()
				dar["w"] = w2
				dar["c"] = (e["c"] as Vector3) + Vector3(0, 0, (float(e["w"]) - w2) * 0.5)
				bos = true
				for d: Rect2 in dolu:
					bos = bos and not d.intersects(_ev_alani(dar).grow(-0.02))
				if bos:
					e = dar
			if bos:
				dolu.append(_ev_alani(e))
				_evler.append(e)
	_evleri_kur(fd)
	# Sokak üstünde çamaşır ipleri ve Ceneviz sancakları
	for k in 3:
		var lz := -33.0 - k * 5.5
		fd.at(Vector3.ZERO, 0.0)
		fd.laundry(Vector3(ALLEY_X0 - 0.2, 5.0 + k * 0.4, lz), Vector3(ALLEY_X1 + 0.2, 5.2, lz - 0.8))
	fd.build(self)


## Galata Kulesi'ne tırmanış (yan görev), 1453'teki gibi içeriden: kapı zeminde değil; meydandan taş merdivenle
## Ceneviz surunun üstüne çıkılır, ahşap köprüden kulenin yükseltilmiş kapısına geçilir. İlk katlarda kalın duvarın
## içine oyulmuş dar, döner taş merdiven (kent tarafında); 4. kattan sonra duvar incelir, iç çepere monte ahşap
## sarmal merdiven ve ahşap döşemelerle tepedeki kemerli gözetleme katına çıkılır. Dışta merdiven ya da rampa yok.
const TW_R := 4.2           # dış yarıçap
const TW_DOOR_Y := 4.0      # yükseltilmiş kapı (sur yürüyüş yolu seviyesi)
const TW_ROOM_Y := 16.0     # duvar içi merdivenin bittiği kat (4. kat)
const TW_TOP_Y := 27.0      # gözetleme katı döşemesi
const TW_SEG := 24


## Kulenin halka duvarından bir parça: açı a, yarıçap r (orta), kalınlık th, y0..y1.
func _tw_seg(a: float, r: float, th: float, y0: float, y1: float, col: Color, pattern := "rubble", show := true) -> void:
	var w := TAU * (r + th * 0.5) / TW_SEG + 0.06
	var b := Props.solid(self, Vector3(w, y1 - y0, th), TOWER + Vector3(sin(a) * r, (y0 + y1) * 0.5, cos(a) * r), Color.WHITE,
		Vector3(0, rad_to_deg(a), 0))
	if show:
		Props.set_pattern(b, col, pattern)
	else:
		b.get_child(0).visible = false


func _build_tower_climb() -> void:
	var t := TOWER
	var stone := Color("b8aa94")
	var wall_col := Color("dcd6ca")
	var inner_col := Color("c8bca8")
	var wood := Color("8a6440")
	# Ara sokak ve meydan zemini, görünmez kenarlar
	Props.set_pattern(Props.solid(self, Vector3(ALLEY_X1 - ALLEY_X0, 0.4, 22.0), Vector3((ALLEY_X0 + ALLEY_X1) * 0.5, -0.2, -39.0), Color.WHITE), stone, "cobble")
	Props.set_pattern(Props.solid(self, Vector3(24.0, 0.4, 22.0), t + Vector3(0, -0.2, 0), Color.WHITE), stone, "cobble")
	# Kenarlar açık: ötesi dünyanın Galata'sı (evler katı, zemin yürünür)

	# --- Dış kabuk: kaba yonu taş; doğuda (+x) yükseltilmiş kapı, tepede 12 kemerli gözetleme açıklığı
	var door_a := PI * 0.5
	for i in TW_SEG:
		var a := TAU * (i + 0.5) / TW_SEG
		var is_door := absf(wrapf(a - door_a, -PI, PI)) < TAU / TW_SEG * 0.6
		var cuts: Array = []   # [y0, y1] boşluklar
		if is_door:
			cuts.append([TW_DOOR_Y, TW_DOOR_Y + 2.4])
		if i % 2 == 0:
			cuts.append([TW_TOP_Y + 0.85, TW_TOP_Y + 2.3])
		var y := 0.0
		for c in cuts:
			_tw_seg(a, TW_R - 0.25, 0.5, y, c[0], wall_col)
			y = c[1]
		_tw_seg(a, TW_R - 0.25, 0.5, y, 30.0, wall_col)
		if i % 2 == 0:
			# Gözetleme açıklığı: görünmez engel (aşağı düşülmesin), üstte kemer
			_tw_seg(a, TW_R - 0.25, 0.5, TW_TOP_Y + 0.85, TW_TOP_Y + 2.3, wall_col, "", false)
	# Kapı: kemer, ahşap kanat açık
	var dp := t + Vector3(sin(door_a) * TW_R, TW_DOOR_Y, cos(door_a) * TW_R)
	Props.box(self, Vector3(0.12, 0.35, 2.4), dp + Vector3(0.05, 2.55, 0), Color("c8bca6"))   # kapı lentosu
	Props.box(self, Vector3(0.12, 2.3, 0.6), dp + Vector3(0.3, 1.15, 0.85), Color("5a4028"), Vector3(0, 70, 0))

	# --- Ceneviz suru ve köprü: meydandan taş merdiven, sur yürüyüş yolu, kuleye ahşap köprü
	var wx0 := t.x + TW_R + 1.6
	var wx1 := t.x + 12.0
	var sur := Props.solid(self, Vector3(wx1 - wx0, TW_DOOR_Y, 3.0), Vector3((wx0 + wx1) * 0.5, TW_DOOR_Y * 0.5, t.z), Color.WHITE)
	Props.set_pattern(sur, Color("e4dccc"), "rubble")
	for m in 5:
		Props.set_pattern(Props.box(self, Vector3(0.8, 0.8, 0.5), Vector3(wx0 + 0.6 + m * 1.35, TW_DOOR_Y + 0.4, t.z - 1.3), Color.WHITE),
			Color("d8d0c0"), "rubble")
	var par := Props.solid(self, Vector3(wx1 - wx0, 1.2, 0.3), Vector3((wx0 + wx1) * 0.5, TW_DOOR_Y + 0.6, t.z - 1.35), Color(0, 0, 0, 0))
	par.get_child(0).visible = false
	# Taş merdiven: meydandan (güney, +z) surun üstüne
	var st0 := Vector3(t.x + 10.8, 0.0, t.z + 10.0)
	var st1 := Vector3(t.x + 10.8, TW_DOOR_Y + 0.12, t.z + 1.5)   # sur yüzünde sur üstünden biraz yüksek biter: kenara takılmaz
	Props.set_pattern(Props.ramp(self, st0, st1, 1.8, Color.WHITE), Color("d4ccbc"), "ashlar")
	var steps := 14
	for k in steps:
		var f := (k + 0.5) / steps
		Props.box(self, Vector3(1.8, 0.08, 0.1), st0.lerp(st1, f) + Vector3(0, 0.04, 0), Color("a89c88"))
	# Ahşap köprü (çekilebilir): zincirler kapının üstüne
	var bx0 := t.x + TW_R - 0.3
	Props.solid(self, Vector3(wx0 - bx0 + 0.3, 0.2, 1.7), Vector3((bx0 + wx0) * 0.5, TW_DOOR_Y - 0.1, t.z), wood)
	for k in 5:
		Props.box(self, Vector3(0.06, 0.03, 1.72), Vector3(bx0 + 0.3 + k * 0.4, TW_DOOR_Y + 0.01, t.z), Color("5a4028"))
	for sz in [-0.8, 0.8]:
		Props.cyl(self, 0.03, 2.9, Vector3((bx0 + wx0) * 0.5 + 0.2, TW_DOOR_Y + 1.35, t.z + sz), Color("3a3a3a"), Vector3(0, 0, 38), 4)

	# --- Duvar içi taş merdiven (kapıdan 4. kata): dış kabuk ile iç çekirdek arasında 1.3 m'lik dar, tonozlu geçit
	var core_r := 2.2
	for i in TW_SEG:
		var a := TAU * (i + 0.5) / TW_SEG
		_tw_seg(a, core_r, 0.4, 0.0, TW_ROOM_Y, inner_col)
	# Geçidin tabanı (kapı seviyesi) ve kapının içi
	for i in TW_SEG:
		var a := TAU * (i + 0.5) / TW_SEG
		_tw_seg(a, 3.05, 1.3, TW_DOOR_Y - 0.3, TW_DOOR_Y, inner_col.darkened(0.1), "cobble")
	var turns := 1.5
	var n := 36
	var r := 3.05
	for k in n:
		var a := door_a + TAU * turns * k / n
		var b := door_a + TAU * turns * (k + 1) / n
		var pa := t + Vector3(sin(a) * r, TW_DOOR_Y + (TW_ROOM_Y + 0.1 - TW_DOOR_Y) * k / n, cos(a) * r)
		var pb := t + Vector3(sin(b) * r, TW_DOOR_Y + (TW_ROOM_Y + 0.1 - TW_DOOR_Y) * (k + 1) / n, cos(b) * r)
		Props.set_pattern(Props.ramp(self, pa, pb, 1.25, Color.WHITE), inner_col, "ashlar")
		Props.box(self, Vector3(1.25, 0.06, 0.1), (pa + pb) * 0.5 + Vector3(0, 0.03, 0), Color("8a7e6a"), Vector3(0, rad_to_deg(a) + 90.0, 0))
		if k % 6 == 3:
			var l := OmniLight3D.new()
			l.position = (pa + pb) * 0.5 + Vector3(0, 1.9, 0)
			l.light_color = Color("ffc080")
			l.light_energy = 1.1
			l.omni_range = 4.5
			add_child(l)
			# Duvara eğik takılı meşale (kutunun üstünde sarı parlak bir toptu)
			var dis := Vector3(sin(a), 0, cos(a))
			var ust := t + dis * 3.46 + Vector3(0, pa.y - t.y + 1.95, 0)
			var alt := t + dis * 3.66 + Vector3(0, pa.y - t.y + 1.55, 0)
			var sap := Props.cyl(self, 0.02, alt.distance_to(ust), (alt + ust) * 0.5, Color("4a321e"), Vector3.ZERO, 8, 0.028)
			sap.basis = Basis(Quaternion(Vector3.UP, (ust - alt).normalized()))
			Props.cyl(self, 0.05, 0.1, ust, Color("2a2420"), Vector3.ZERO, 10, 0.06)
			Flame.add(self, ust + Vector3(0, 0.03, 0), 0.16, 0.3, 0.7)
	var arrive := wrapf(door_a + TAU * turns, 0.0, TAU)

	# --- 4. kat döşemesi: çekirdeğin üstü ve geçidin ağzı dışındaki halka (ahşap)
	for i in TW_SEG:
		_tw_seg(TAU * (i + 0.5) / TW_SEG, 1.1, 2.2, TW_ROOM_Y - 0.2, TW_ROOM_Y, wood, "wood")
	for i in TW_SEG:
		var a := TAU * (i + 0.5) / TW_SEG
		var back := wrapf(arrive - a, 0.0, TAU)
		if back < deg_to_rad(125.0):
			continue          # geçidin son kolunun üstü açık (baş boşluğu)
		_tw_seg(a, 2.95, 1.5, TW_ROOM_Y - 0.2, TW_ROOM_Y, wood, "wood")

	# --- Üst katlar: iç çepere monte ahşap sarmal merdiven, katlar arası ahşap kirişler
	var up0 := arrive + deg_to_rad(20.0)
	var n2 := 36
	var turns2 := 1.5
	var r2 := 3.15
	var korkuluk: Array = []
	var kork_kati := StaticBody3D.new()
	kork_kati.set_meta("no_climb", true)
	add_child(kork_kati)
	for k in n2:
		var a := up0 + TAU * turns2 * k / n2
		var b := up0 + TAU * turns2 * (k + 1) / n2
		var pa := t + Vector3(sin(a) * r2, TW_ROOM_Y + (TW_TOP_Y + 0.1 - TW_ROOM_Y) * k / n2, cos(a) * r2)
		var pb := t + Vector3(sin(b) * r2, TW_ROOM_Y + (TW_TOP_Y + 0.1 - TW_ROOM_Y) * (k + 1) / n2, cos(b) * r2)
		Props.ramp(self, pa, pb, 1.05, wood)
		# İç kenarda tırabzan dikmesi ve konsol
		var mid := (pa + pb) * 0.5
		var inward := Vector3(t.x - mid.x, 0, t.z - mid.z).normalized()
		if k % 2 == 0:
			Props.box(self, Vector3(0.12, 0.5, 0.12), mid - inward * 0.45 + Vector3(0, -0.35, 0), Color("5a4028"))
		# Korkuluk: dikme, küpeşte ve katısı (iç kenar açıktı, 11 m aşağı düşülüyordu). İlk ve son basamaklarda döşemeye geçiş açık
		if k >= 3 and k < n2 - 2:
			var ia := pa + Vector3(t.x - pa.x, 0, t.z - pa.z).normalized() * 0.5
			var ib := pb + Vector3(t.x - pb.x, 0, t.z - pb.z).normalized() * 0.5
			korkuluk.append([ia, ia + Vector3(0, 1.0, 0), 0.03])
			korkuluk.append([ia + Vector3(0, 0.98, 0), ib + Vector3(0, 0.98, 0), 0.035])
			korkuluk.append([ia + Vector3(0, 0.5, 0), ib + Vector3(0, 0.5, 0), 0.022])
			var cp := ConvexPolygonShape3D.new()
			var kn := PackedVector3Array()
			for u: Vector3 in [ia, ib]:
				for dy: float in [0.0, 1.05]:
					kn.append(u + Vector3(0, dy, 0))
					kn.append(u + Vector3(0, dy, 0) + inward * 0.06)
			cp.points = kn
			var cs := CollisionShape3D.new()
			cs.shape = cp
			kork_kati.add_child(cs)
	# Kat kirişleri çeperden çepere: basamağın 2,3–3,1 m üstünden geçer (eskiden iki kiriş merdiveni bilek hizasında kesiyordu)
	var egim2 := (TW_TOP_Y - TW_ROOM_Y) / (TAU * turns2)
	for by: float in [21.6, 25.3]:
		for bas in [2.3, 3.1]:
			var ka := up0 + (by - float(bas) - TW_ROOM_Y) / egim2
			Props.box(self, Vector3(0.2, 0.2, 7.4), t + Vector3(0, by, 0), Color("6b4a2c"), Vector3(0, rad_to_deg(ka), 0))
	preload("res://scripts/level/mutfak.gd").direkler(self, korkuluk, Color("6a4c30"), 48)
	for k in 3:
		var l := OmniLight3D.new()
		l.position = t + Vector3(0, TW_ROOM_Y + 2.5 + k * 3.8, 0)
		l.light_color = Color("ffd8a8")
		l.light_energy = 0.9
		l.omni_range = 6.0
		add_child(l)
	var arrive2 := up0 + TAU * turns2
	# Merdiven ağzında düz sahanlık (döşeme kenarına takılmasın)
	var la := t + Vector3(sin(arrive2) * r2, TW_TOP_Y + 0.1, cos(arrive2) * r2)
	var lb := t + Vector3(sin(arrive2 + 0.35) * r2, TW_TOP_Y + 0.1, cos(arrive2 + 0.35) * r2)
	Props.ramp(self, la, lb, 1.05, wood)

	# --- Gözetleme katı: ahşap döşeme (merdiven ağzı açık), tavan, kemerli açıklıklardan Haliç ve şehir
	for i in TW_SEG:
		_tw_seg(TAU * (i + 0.5) / TW_SEG, 1.15, 2.3, TW_TOP_Y - 0.2, TW_TOP_Y, wood, "wood")
	for i in TW_SEG:
		var a := TAU * (i + 0.5) / TW_SEG
		var back := wrapf(arrive2 - a, 0.0, TAU)
		if back < deg_to_rad(115.0) or back > TAU - deg_to_rad(10.0):
			continue
		_tw_seg(a, 3.0, 1.4, TW_TOP_Y - 0.2, TW_TOP_Y, wood, "wood")
	Props.cyl(self, TW_R - 0.3, 0.2, t + Vector3(0, 30.0, 0), Color("6b4a2c"), Vector3.ZERO, 20)
	for k in 6:
		Props.box(self, Vector3(0.18, 0.18, 7.6), t + Vector3(0, 29.8, 0), Color("5a3e24"), Vector3(0, k * 30.0, 0))

	# Kayıp kedi (yan görev): kule meydanının köşesinde saklanır
	var cat := Cat.new()
	cat.position = t + Vector3(-9.0, 0, 7.5)
	add_child(cat)
	# Sokağın başında tabela
	var MT := preload("res://scripts/level/mutfak.gd")      # iki direğe çakılı tahta levha (beyaz düz kutuydu)
	MT.direkler(self, [[Vector3(ALLEY_X0 - 0.45, -0.1, -12.05), Vector3(ALLEY_X0 - 0.45, 2.75, -12.05), 0.055], [Vector3(ALLEY_X0 + 1.65, -0.1, -12.05), Vector3(ALLEY_X0 + 1.65, 2.75, -12.05), 0.055]], Color("6e5238"), 3)
	MT.kalaslar(self, [[Vector3(2.4, 0.2, 0.04), Vector3(ALLEY_X0 + 0.6, 2.56, -11.98), Color("6a4a30")], [Vector3(2.4, 0.2, 0.04), Vector3(ALLEY_X0 + 0.6, 2.355, -11.98), Color("62442c")]])
	if preload("res://scripts/level/el_yazi.gd").yaz(self, "TORRE DI CRISTO ↑", Vector3(ALLEY_X0 + 0.6, 2.455, -11.955), 2.1, 0.22, Color("ecdcb4")) == null:
		Props.label(self, "TORRE DI CRISTO ↑", Vector3(ALLEY_X0 + 0.6, 2.455, -11.955), 30, Color("ecdcb4"), Vector3.ZERO, 2.2)
	# Tepede tetik (gözetleme katı)
	preload("res://scripts/level/tepe_tetik.gd").kur(self, AABB(t + Vector3(-4.0, TW_TOP_Y - 0.15, -4.0), Vector3(8.0, 2.5, 8.0)), func(_p: Player) -> void:
		GameState.flags["climbed_galata"] = true
		var hud := get_tree().get_first_node_in_group("hud") as Hud
		if hud:
			hud.bark("SPK_TOLGA", "D_GAL_TOP", 5.5)
			get_tree().create_timer(5.7, false).timeout.connect(func():
				if is_instance_valid(hud):
					hud.bark("SPK_NOTARY", "D_GAL_NOTARY", 4.5)), {"acik": false})


## Tezgâhlar: balıkçı, şarapçı, noter; bir de "iki tarafa da" satan tüccar.
func _build_stalls() -> void:
	var stalls := [[FISH, Color("2f5fa8"), "PESCE · BALIK"], [WINE, Color("7a2a3a"), "VINO · ŞARAP"],
		[NOTARY, Color("3a4a3a"), "NOTAIO · NOTER"], [DOUBLE, Color("c98a3a"), "OSMANLI ⟷ BİZANS · TOPTAN"]]
	var MU := preload("res://scripts/level/mutfak.gd")
	var yeni: bool = MU.acik() and EsyaModel.var_mi("esya_sepet") and GModel.var_mi("ordugah_tezgah")
	if yeni:
		_tezgahlar_yeni(stalls)
	for s in stalls:
		var p: Vector3 = s[0]
		var awn: Color = s[1]
		var face := 1.0 if p.z < -5.0 else -1.0
		var tk := Props.solid(self, Vector3(2.6, 0.95, 1.0), p + Vector3(0, 0.48, -0.9 * face), Color("8a6440"))
		if yeni:
			tk.get_child(0).visible = false
			continue
		for sx in [-1.2, 1.2]:
			Props.cyl(self, 0.05, 2.5, p + Vector3(sx, 1.25, -1.4 * face), Color("5a4028"), Vector3.ZERO, 5)
		Props.box(self, Vector3(2.9, 0.08, 1.6), p + Vector3(0, 2.5, -0.9 * face), awn, Vector3(8 * face, 0, 0))
		preload("res://scripts/level/el_yazi.gd").tabela(self, s[2], p + Vector3(0, 2.2, -0.05 * face), 22, Color("f2e6c9"), Vector3(0, 0 if face > 0 else 180, 0), 2.4)
	# Tezgâhların üstü
	if yeni:
		pass
	elif Kit.has_food():
		# Tezgâhta sıra sıra balık (Quaternius Ultimate Food, CC0)
		for i in 7:
			Kit.food(self, "Fish", FISH + Vector3(-1.0 + i * 0.33, 0.95, 0.75 + (i % 2) * 0.28), 1.35 + (i % 3) * 0.12, 0.9 + (i % 2) * 0.15)
	else:
		for i in 5:
			Props.ball(self, 0.12, FISH + Vector3(-0.9 + i * 0.45, 1.02, 0.9), Color("a8b8c0"), Vector3(2.2, 0.6, 0.8), 6)
	# Yatık şarap fıçıları: tezgâhın yanında üçlü yığın (önünü kapatmasın)
	for i in 3:
		var bp: Vector3 = WINE + [Vector3(-2.2, 0.38, -0.5), Vector3(-2.2, 0.38, -1.3), Vector3(-2.2, 1.04, -0.9)][i]
		var b := Props.cyl(self, 0.38, 0.8, bp, Color("7a5030"), Vector3(0, 0, 90), 10)
		b.name = "Barrel%d" % i
		Props.make_solid(b)      # yatık şarap fıçıları: içlerinden yürünmesin
		if yeni:      # çemberli, karınlı gerçek fıçı yan yatar (on kenarlı düz silindirdi)
			b.visible = false
			MU.esya(self, "esya_fici", bp + Vector3(0.42, 0, 0), Vector3(0.76, 0.84, 0.76), 0.0, {"egim": Vector3(i * 70.0, 0, 90)})
	# Fıçı yığınları (Kimi modeli): şarapçının yanı ve iskele
	for bp in [WINE + Vector3(2.4, 0, 0.2), WINE + Vector3(3.2, 0, 0.6), WINE + Vector3(2.8, 0.9, 0.4),
			GANGWAY + Vector3(5.2, 0, -1.0), GANGWAY + Vector3(6.1, 0, -0.8), GANGWAY + Vector3(5.6, 0, -1.7)]:
		Props.solid_model(Props.model(self, "barrel", bp, randf() * 360.0))
	# Venedikli çocuk (yan karakter, kedisini arıyor)
	var kid := Person.new({"coat": Color("c8603a"), "pants": Color("3a3a5a"), "hair": Color("5a3a1e"), "skin": Color("f0c8a0"), "child": true})
	kid.set_meta("gderi_tip", "biz_cocuk")      # G25b: kadro modeli tipi
	kid.position = FISH + Vector3(-3.4, 0, -2.6)
	kid.scale = Vector3.ONE * 0.8      # gerçek çocuk modeli zaten küçük: 0,6 ile 90 cm'lik kişi çıkıyordu
	kid.add_to_group("cat_owner")
	add_child(kid)
	Props.interactable(self, "npc:kid", Vector3(0.9, 1.4, 0.9), kid.position + Vector3(0, 0.7, 0))
	Props.interactable(self, "mg:haggle_wine", Vector3(2.0, 1.6, 1.6), WINE + Vector3(2.8, 0.8, 0.4))
	Props.interactable(self, "mg:haggle_double", Vector3(1.2, 1.4, 1.2), DOUBLE + Vector3(1.9, 0.7, 1.3))
	for k in 3:
		var kt := Props.box(self, Vector3(0.6, 0.5, 0.6), DOUBLE + Vector3(1.6 + k * 0.3, 0.25 + (k % 2) * 0.5, 1.3), Color("6b4a2c"))
		Props.make_solid(kt)
		if yeni:
			kt.visible = false
			if k < 2:
				MU.sandik(self, DOUBLE + Vector3(1.6 + k * 0.62, 0, 1.3), Vector3(0.6, 0.5, 0.56), k * 7.0 - 4.0, Color(0.8, 0.7, 0.58), true)
			else:
				MU.sandik(self, DOUBLE + Vector3(1.86, 0.5, 1.3), Vector3(0.56, 0.42, 0.5), 11.0)
	for i in (0 if yeni else 4):
		Props.box(self, Vector3(0.35, 0.02, 0.5), NOTARY + Vector3(-0.8 + i * 0.5, 0.97, -0.9), Color("efe6cf"), Vector3(0, i * 9, 0))
	if not yeni:
		Props.box(self, Vector3(0.5, 0.5, 0.5), DOUBLE + Vector3(-0.6, 1.2, 0.9), Color("4a4a50"))
		Props.box(self, Vector3(0.5, 0.5, 0.5), DOUBLE + Vector3(0.6, 1.2, 0.9), Color("4a4a50"))


## Tezgâhçıyla konuşulurken tentenin ön direği yüzünü kapatmasın: köşeden konuşan oyuncu tezgâhın önüne bir iki adım atar
func tezgah_onu(player: Player, p: Person) -> void:
	for s: Vector3 in [FISH, WINE, NOTARY]:
		var yuz := 1.0 if s.z < -5.0 else -1.0
		var satici := to_global(s + Vector3(0, 0, -1.75 * yuz))
		if Vector2(p.global_position.x - satici.x, p.global_position.z - satici.z).length() > 0.8:
			continue
		var d := player.global_position - satici
		if d.z * yuz > 1.3 and absf(d.x) > 0.5:
			await Stage.walk_player(player, satici + Vector3(signf(d.x) * 0.35, 0, 2.5 * yuz), 0.0, p.global_position + Vector3(0, 1.5, 0), 2.0)
		elif absf(d.x) > 1.4 and absf(d.z) <= 1.3:      # yandan geldi: arka direk tam yüzünün önünde; direği dolanıp tezgâhın önüne geçer
			var bak := p.global_position + Vector3(0, 1.5, 0)
			await Stage.walk_player(player, satici + Vector3(signf(d.x) * 2.1, 0, 2.5 * yuz), 0.0, bak, 1.6)
			await Stage.walk_player(player, satici + Vector3(signf(d.x) * 0.35, 0, 2.5 * yuz), 0.0, bak, 1.6)
		return


## Dört tezgâh: sehpalı masa, sarkan yollu gölgelik, ipte asılı tahta levha ve her birinin kendi malı (eskiden düz renkli
## levha tente ve tek renk kutu tezgâhtı)
func _tezgahlar_yeni(stalls: Array) -> void:
	var MU := preload("res://scripts/level/mutfak.gd")
	var b: RefCounted = MU.Boya.new()
	for i in stalls.size():
		var s: Array = stalls[i]
		var p: Vector3 = s[0]
		var face := 1.0 if p.z < -5.0 else -1.0
		var o := p + Vector3(0, 0, -0.9 * face)
		GModel.koy(self, "ordugah_tezgah", o, 90.0, GModel.gercek_hedef("ordugah_tezgah", {"kat": "ahsap", "carpan": 1.2}))
		MU.golgelik(self, o, Vector2(2.7, 1.7), (s[1] as Color).lerp(Color("8a7a60"), 0.18), face, 310 + i)
		var lz := o.z + face * 0.93
		MU.kalaslar(self, [[Vector3(2.0, 0.27, 0.04), Vector3(p.x, 2.04, lz), Color("6a4a30")]])
		for sx: float in [-0.85, 0.85]:
			Stage.rope(self, Vector3(p.x + sx, 2.17, lz), Vector3(p.x + sx, 2.5, lz - face * 0.05), 0.0, 0.01, Color("a08256"))
		preload("res://scripts/level/el_yazi.gd").tabela(self, s[2], Vector3(p.x, 2.04, lz + face * 0.024), 26, Color("ecdcb4"), Vector3(0, 0 if face > 0 else 180, 0), 1.85)
		var u := o + Vector3(0, 0.9, 0)
		match i:
			0:
				MU.mal(b, self, u, "balik", face, 91)
				MU.esya(self, "esya_sepet", p + Vector3(-1.55, 0, -0.5 * face), Vector3(0.52, 0.3, 0.52), 20.0)
				for k in 7:
					MU.balik(b, p + Vector3(-1.62 + (k % 3) * 0.07, 0.2 + 0.03 * (k / 3), -0.5 * face + (k % 2) * 0.06), 0.4 + k * 0.5, 0.95)
			1:
				for k in 4:
					MU.esya(self, "esya/el/esya_testi", u + Vector3(-1.02 + k * 0.27, 0, -0.18 * face + 0.05 * (k % 2)), Vector3(0.2, 0.36, 0.2) * (1.0 - 0.08 * (k % 2)), k * 70.0)
				MU.kase_kule(b, u + Vector3(0.12, 0, 0.12 * face), 4, _tohumlu(5), 0.8)
				MU.kase_kule(b, u + Vector3(0.32, 0, 0.18 * face), 3, _tohumlu(6), 0.8)
				MU.esya(self, "esya_fici", u + Vector3(0.82, 0, -0.08 * face), Vector3(0.36, 0.46, 0.36), 15.0)
				MU.esya(self, "esya_toprak_comlek", u + Vector3(0.5, 0, -0.2 * face), Vector3(0.24, 0.24, 0.24), 80.0)
			2:
				MU.esya(self, "esya_acik_kitap_kirmizi", u + Vector3(-0.1, 0, 0.0), Vector3(0.44, 0.05, 0.31), 184.0)
				GModel.koy(self, "edirne_divit_hokka", u + Vector3(0.32, -0.01, -0.1 * face), 200.0, {"boy": 0.12, "kat": "metal"})
				for k in 5:
					MU.esya(self, "esya/el/esya_harita_rulosu", u + Vector3(-0.95 + (k % 3) * 0.085, 0.065 * float(k / 3), 0.0), Vector3(0.44, 0.07, 0.07), 86.0 + k * 4.0, {"ana": ""})
				for k in 3:
					MU.esya(self, "esya/el/esya_not_yapragi", u + Vector3(0.62 + k * 0.05, 0.003 + 0.003 * k, 0.1 - k * 0.04), Vector3(0.22, 0.008, 0.3), 70.0 + k * 17.0, {"e": MU.YATIK})
			_:
				var SI := preload("res://scripts/level/siper.gd")
				SI.migfer(self, u + Vector3(-0.85, 0.075, 0.0), Vector3(0, 30, 0), false)      # iki tarafa da: Osmanlı ve Bizans malı yan yana
				SI.migfer(self, u + Vector3(-0.48, 0.1, 0.08 * face), Vector3(-28, 200, 0), true)
				for k in 5:
					MU.esya(self, "esya_gulle", u + Vector3(0.02 + (k % 3) * 0.17 + 0.08 * float(k / 3), 0.13 * float(k / 3), -0.05), Vector3.ONE * 0.16, k * 50.0)
				MU.esya(self, "esya/el/esya_testi", u + Vector3(0.72, 0, 0.05), Vector3(0.2, 0.34, 0.2), 10.0)
				MU.esya(self, "esya_sepet", u + Vector3(1.0, 0, -0.1 * face), Vector3(0.36, 0.2, 0.36), 60.0)
	b.kur(self, "TezgahMali")


func _tohumlu(n: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = n
	return r


func _build_ship() -> void:
	ship = Node3D.new()
	ship.position = SHIP_START
	ship.rotation.y = -PI / 2.0      # başı Haliç'in ağzına bakar
	add_child(ship)
	# ASCI 44: güverte, kıç köşkü, yelken ve kürekler kutuydu → Gemi
	var Gemi := preload("res://scripts/level/gemi.gd")
	var Mut := preload("res://scripts/level/mutfak.gd")
	var ks := [
		# Karina suyun (yerel y 0) 1,4 m altında: bütün gövde suyun 25 cm üstünde asılıydı, altından deniz görünüyordu
		{"z": -11.0, "w": 0.06, "top": 3.5, "bottom": 0.4},
		{"z": -9.0, "w": 1.1, "top": 3.1, "bottom": -0.8},
		{"z": -5.0, "w": 1.8, "top": 2.86, "bottom": -1.3},
		{"z": 0.0, "w": 2.05, "top": 2.82, "bottom": -1.4},
		{"z": 5.0, "w": 1.9, "top": 2.88, "bottom": -1.3},
		{"z": 8.0, "w": 1.5, "top": 3.3, "bottom": -1.0},
		{"z": 9.5, "w": 0.9, "top": 3.9, "bottom": -0.6},
	]
	ship.add_child(LowPoly.hull(ks, Color("4a3020"), Color("9a7628"), 2.2))
	Gemi.su_kati(ship, ks)
	preload("res://scripts/level/suya_otur.gd").otur(ship, {"indir": false, "salinim": 0.0})      # kökü su çizgisinde; güvertesinde yürünür: yeri değişmez
	Props.solid(ship, Vector3(3.4, 0.12, 16.0), Vector3(0, 2.35, -0.6), Color("b08a5c")).get_child(0).visible = false
	Gemi.guverte(ship, ks, 2.41, -9.6, 9.2, Color("a08058"), 0.1, 10)
	Mut.tente(ship, Vector3(0, 2.41, 7.0), Vector2(2.3, 2.5), Color("8a2b26"), Color("c9a24a"), [], false)
	Mut.direkler(ship, [[Vector3(0, 2.3, -1.0), Vector3(0, 14.3, -1.0), 0.17, 0.0, null, true], [Vector3(-4.5, 11.0, -0.78), Vector3(4.5, 11.0, -0.78), 0.09]], Color("5a4028"), 10)
	var yl := Node3D.new()
	yl.position = Vector3(0, 7.9, -0.74)
	yl.scale.z = 1.3
	ship.add_child(yl)
	Gemi.yelken(yl, 8.0, 6.1, Color("ddd1b3"), Color("ddd1b3"), 5)
	Gemi.carmih(ship, [[Vector3(0, 13.4, -1.0), [Vector3(-2.08, 2.85, -0.6), Vector3(-2.08, 2.85, 0.1), Vector3(-2.07, 2.85, 0.8)]], [Vector3(0, 13.4, -1.0), [Vector3(2.08, 2.85, -0.6), Vector3(2.08, 2.85, 0.1), Vector3(2.07, 2.85, 0.8)]]])
	# Venedik sancağı: kırmızı zemin, altın aslan (uzaktan altın leke), altın şerit
	preload("res://scripts/world/ist/kumas.gd").bayrak(ship, Vector3(0, 14.2, -1.0), Vector3.BACK, 1.8, 1.2, Color("9a2228"),
		[[0.0, 0.0, 1.0, 0.1, Color("c79a3a")], [0.0, 0.9, 1.0, 1.0, Color("c79a3a")], [0.25, 0.4, 0.75, 0.7, Color("d0a540")], [0.6, 0.22, 0.78, 0.5, Color("d0a540")]], 20, "VenedikSancagi")
	# Bağlı gemide kürekçi yok: kürekler içeri çekilmiş, bordanın dibinde istifli ve bağlı (başında kimse yokken suya uzanıyor,
	# rıhtım tarafındakiler rıhtımın içine giriyordu); iskelenin indiği yer boş
	var kr: Array = []
	for q: Array in [[1.0, -7.3, -2.1, 5], [1.0, -1.3, 3.9, 5], [-1.0, -5.6, -0.4, 4]]:
		var a := Vector3(q[0] * (Gemi.en(ks, 2.55, q[1]) - 0.13), 2.41, q[1])
		var b := Vector3(q[0] * (Gemi.en(ks, 2.55, q[2]) - 0.13), 2.41, q[2])
		kr.append([a, b, q[3]])
	Gemi.kurek_istifi(ship, kr, 0.035)
	# İskele: rıhtımdan küpeştenin üstüne çıkar, ucu güvertenin üstünde biter (eskiden bordanın içinden giriyordu)
	var i0 := Vector3(GANGWAY.x, 0.05, 0.25)
	var i1 := Vector3(GANGWAY.x, 1.84, 5.45)
	var egim := rad_to_deg(atan2(i1.y - i0.y, i1.z - i0.z))
	var bo := i0.distance_to(i1)
	var tahta := Props.solid(self, Vector3(1.2, 0.1, bo), (i0 + i1) * 0.5 - Vector3(0, 0.05, 0), Color.WHITE, Vector3(-egim, 0, 0))
	tahta.get_child(0).visible = false
	tahta.name = "Iskele"
	var kl: Array = []
	for k in 4:
		kl.append([Vector3(0.292, 0.07, bo - 0.05 * (k % 2)), Vector3(-0.45 + k * 0.3, 0.01, 0), Color("8a6a44").darkened(0.05 * (k % 3))])
	for k in 9:      # ayak çıtaları
		kl.append([Vector3(1.1, 0.035, 0.06), Vector3(0, 0.055, -bo * 0.5 + 0.45 + k * (bo - 0.8) / 8.0), Color("6a4c30")])
	for sx: float in [-0.42, 0.42]:
		kl.append([Vector3(0.09, 0.08, bo - 0.3), Vector3(sx, -0.06, 0), Color("6a4c30")])
	Mut.kalaslar(tahta, kl)


## Haliç'in karşısı: surlar, kuleler, kubbeler, tepeler.
func _build_far_shore() -> void:
	if in_world:
		_fatih_point()
		return
	var z := 150.0
	Props.box(self, Vector3(600, 18, 60), Vector3(0, 2.0, z + 30), Color("6a7a4a"))
	var city := Node3D.new()
	city.position = Vector3(0, 11.0, 0)
	add_child(city)
	Scenery.city_walls(city, z + 4.0, 460.0, 1.0, 1453)
	Props.box(self, Vector3(420, 10, 4), Vector3(0, 8.0, z), Color("b8a888"))
	for i in 22:
		Props.box(self, Vector3(7, 16, 7), Vector3(-210.0 + i * 20.0, 10.0, z - 1.0), Color("c8b898"))
	# Ayasofya ve kubbeler
	Props.box(self, Vector3(40, 18, 30), Vector3(60, 14, z + 26), Color("d8b8a0"))
	Props.ball(self, 18.0, Vector3(60, 24, z + 26), Color("9aa8b8"), Vector3(1, 0.55, 1), 16)
	for x in [-80.0, -20.0, 120.0]:
		Props.ball(self, 8.0, Vector3(x, 14, z + 22), Color("a8b0b8"), Vector3(1, 0.6, 1), 12)
		Props.box(self, Vector3(16, 10, 16), Vector3(x, 12, z + 22), Color("d8c8b0"))
	for i in 8:
		Props.ball(self, 40.0, Vector3(-300.0 + i * 90.0, -8.0, z + 90.0), Color("7a8a6a"), Vector3(1.4, 0.5, 1.0), 10)
	# Batı yakası: Galata'nın ötesinde Osmanlı tepeleri ve çadırları (burnun arkası boş kalmasın)
	Props.box(self, Vector3(316, 3.0, 190), Vector3(-206, -1.2, -85), Color("5f6a40"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	for i in 10:
		Props.ball(self, rng.randf_range(35.0, 60.0), Vector3(-130.0 - i * 32.0, -14.0, -40.0 + rng.randf_range(-60.0, 90.0)), Color("56643a"), Vector3(1.3, 0.55, 1.1), 10)
	for i in 70:
		var tp := Vector3(rng.randf_range(-260.0, -80.0), 0.3, rng.randf_range(-120.0, 60.0))
		var t := Night.tent(self, tp, rng.randf_range(1.8, 3.2), [Color("d8cbb0"), Color("c8b894"), Color("e0d4b8")][i % 3],
			[Color("8a2b22"), Color("2f5fa8"), Color("3a6b3a")][i % 3])
		t.rotation.y = rng.randf() * TAU
	for i in 6:
		var fp := Vector3(-90.0 - i * 25.0, 0.3, 25.0 - i * 9.0)
		Props.cyl(self, 0.12, 9.0, fp + Vector3(0, 4.5, 0), Color("5a4028"), Vector3.ZERO, 5)
		preload("res://scripts/world/ist/kumas.gd").bayrak(self, fp + Vector3(0, 8.85, 0.1), Vector3.BACK, 2.6, 1.6, Color("b3262d"), [], 8, "Sancak")
	# Batı yakasında ağaçlar ve çimen: tepeler çıplak kalmasın (Galata ve su hariç)
	var hc := Vector3(-68.0, -11.0, 40.0)
	var west_h := func(x: float, zz: float) -> float:
		var d2 := pow((x - hc.x) / 1.4, 2.0) + pow(zz - hc.z, 2.0)
		var on_hill := hc.y + sqrt(maxf(0.0, 196.0 - d2))
		return maxf(0.3, on_hill)
	var avoid := [Rect2(-56.0, -200.0, 400.0, 400.0), Rect2(-400.0, 8.0, 330.0, 300.0)]
	Scenery.trees(self, Vector3(-150, 0, -50), 12.0, 150.0, 240, avoid, west_h, 1453)
	Scenery.ground_detail(self, Rect2(-300.0, -170.0, 240.0, 175.0), 500, west_h, Color("6a7a3a"), 91)
	_fatih_point()


## Gemi kalkarken iskele tahtası gemiye çekilir (yoksa boşta, denize uzanmış kalır). sn 0: perde kapalıyken, hemen
func iskele_al(sn := 0.0) -> void:
	var t := get_node_or_null("Iskele") as Node3D
	if t == null:
		return
	for c in t.find_children("*", "CollisionShape3D", true, false):
		(c as CollisionShape3D).set_deferred("disabled", true)
	if sn > 0.0:
		t.reparent(ship)
		var tw := create_tween().set_parallel()
		tw.tween_property(t, "position", ship.to_local(t.global_position + global_basis * Vector3(0, 0.95, 3.4)), sn)
		tw.tween_property(t, "rotation:x", 0.0, sn)
		await get_tree().create_timer(sn, false).timeout
	t.visible = false


## Rıhtımın önünde, suda kayık ve içinde kürekçi (yalnız görsel: çarpışma yok).
func _build_rowboat() -> void:
	var boat := Node3D.new()
	boat.position = Vector3(SPAWN.x + 3.0, WATER_Y, 2.8)
	add_child(boat)
	# Kaplama tahtalı gerçek kayık (dört kutudan bir tekneydi); oturağı kürekçinin altında
	if ResourceLoader.exists("res://scripts/level/donanma.gd"):
		load("res://scripts/level/donanma.gd").kayik(boat, Vector3(0, 0.0, 0.17), 0.0, 1.1, Color("6a4a2c"), Color("7a5a38"), {"kurek": false, "oturak_y": 0.374})
	var kurekci := Person.new({"coat": Color("3a5a6a"), "pants": Color("3a3a3a"), "hat": "none", "mustache": true, "skin": Color("c89070")})
	kurekci.set_meta("gderi_tip", "venedik_denizci")      # G25b: kadro modeli tipi
	kurekci.position = Vector3(0.0, 0.115, 0.355)
	kurekci.rotation.y = 0.0          # kıça dönük, kürek başında (yayma P2: yan oturuyordu, küreksizdi)
	boat.add_child(kurekci)

	preload("res://scripts/level/mutfak.gd").kati(boat, Vector3(1.25, 0.45, 3.9), Vector3(0, 0.08, 0.1))      # içine inilir (rıhtım kenarı artık açık)
	kurekci.set_activity("row")
	kurekci.rig.row_phase = Rig.ROW_REST
	var pair: Array = []
	for sx: float in [-1.0, 1.0]:
		pair.append([OarGrip.make_oar(boat, Vector3(sx * 0.8, 0.78, 0.845), sx, 0.68, 1.85, 0.03, Vector2(0.45, 0.16), 0.12), "auto"])
	OarGrip.attach(kurekci, pair, WATER_Y)
	# Rıhtıma bağlı: baştan babaya halat (babada sargı); suda durgun kayığın çevresinde seyrek halka
	var bol := Vector3(-16.0, 0.0, 0.9)
	var bow := boat.position + Vector3(0, 0.95, -2.3)
	Stage.rope_wrap(self, bol, 0.24, 0.35, 0.6, 3.0)
	Stage.rope(self, bol + Vector3(0, 0.5, 0.15), bow, 0.35, 0.022)
	Vfx.wake(boat, WATER_Y, {"stern": Vector3(0, 0, 1.8), "bow": Vector3(0, 0, -1.8), "width": 1.1, "far": 35.0})


## Fatih'in durduğu burun (kıyıdan Haliç'e uzanan dil) ve üstünde birkaç servi
func _fatih_point() -> void:
	var hc := FATIH_POINT + Vector3(4.0, -11.0, -2.0)
	# Burun kıyının kendisinden çıkar: yan yana üç yassı tümsek, üstünde çimen ve birkaç ağaç
	var neck: Array = [hc + Vector3(15.0, -1.2, -5.0), hc + Vector3(-15.0, -1.2, -5.0)]
	# ASCI 44: burun ve iki kolu düz yeşil toplardı; aynı biçimde tek arazi, ovanın dokusuyla, kenarı kumsal
	var tepe_h := func(x: float, zz: float) -> float:
		var y := -4.0      # kıyının önü su altında (su düzeyinde bitince geminin yolunda kum lekesi görünüyordu)
		var d2 := pow((x - hc.x) / 1.4, 2.0) + pow(zz - hc.z, 2.0)
		if d2 < 196.0:
			y = maxf(y, hc.y + sqrt(196.0 - d2))
		for c: Vector3 in neck:
			var e := pow((x - c.x) / 1.5, 2.0) + pow(zz - c.z, 2.0)
			if e < 169.0:
				y = maxf(y, c.y + sqrt(169.0 - e))
		y += 0.12 * sin(x * 0.9) * cos(zz * 0.8) * clampf(y, 0.0, 1.0)
		# Fatih'in durduğu yer tepeye oyulmuş bir düzlük: tümsek dizine, muhafızın beline kadar çıkıyordu (toprağa gömülüydüler)
		var dx := maxf(0.0, absf(x - FATIH_POINT.x + 0.5) - 4.4)
		var dz := maxf(0.0, absf(zz - FATIH_POINT.z) - 3.4)
		return lerpf(0.0, y, smoothstep(0.0, 3.6, sqrt(dx * dx + dz * dz)))
	var tepe_c := func(x: float, zz: float, y: float, dik: float) -> Color:
		if y < 0.45:
			return Color("a08c66")
		return Color("6e7a4a").lerp(Color("7a7448"), 0.5 + 0.5 * sin(x * 0.4 + zz * 0.27)).darkened(clampf(dik * 0.3, 0.0, 0.2))
	var arz := LowPoly.terrain(hc.x - 42.0, hc.x + 42.0, hc.z - 24.0, hc.z + 17.0, 60, 32, tepe_h, tepe_c)
	arz.set_meta("no_walk", true)
	add_child(LowPoly.solid(arz))      # burun yürünür (yalnız görüntüydü: oyuncu toprağın içinden denize batıyordu)
	# Ağaçlar toprağın kendi yüksekliğinde; suyun ve kumsalın üstünde ağaç yok (serviler koyun içinde, iskelenin ortasında
	# duruyordu: yükseklikleri ayrı ve kaba hesaplanıyordu)
	# Fatih'in önü ve geminin geldiği yan açık
	var bos := [Rect2(FATIH_POINT.x - 24.0, FATIH_POINT.z - 3.0, 38.0, 20.0)]
	# Dünyanın kıyı yamacı burnun 3-4 m üstünde: ağaçlar yarı beline kadar toprağa gömülüydü, görünen toprağa dikilir
	if in_world:
		for i in 2:
			await get_tree().physics_frame
	var uz := get_world_3d().direct_space_state
	var ust := func(x: float, zz: float) -> float:
		var h: float = tepe_h.call(x, zz)
		if not in_world:
			return h
		var v := uz.intersect_ray(PhysicsRayQueryParameters3D.create(to_global(Vector3(x, 30.0, zz)), to_global(Vector3(x, h - 0.5, zz)), 1))
		return maxf(h, to_local(v["position"]).y) if not v.is_empty() else h
	Scenery.trees(self, hc * Vector3(1, 0, 1), 4.0, 16.0, 14, bos, ust, 77, 0.6)
	for mid: Vector3 in neck:
		Scenery.trees(self, mid * Vector3(1, 0, 1), 3.0, 14.0, 7, bos, ust, 78, 0.6)


func _build_people() -> void:
	var defs := {
		"fishmonger": [FISH + Vector3(0, 0, 1.75),      # tezgâhının arkasında (önünde, balıklara sırtı dönük duruyordu)
			 {"coat": Color("5a6a7a"), "pants": Color("3a3a3a"), "apron": Color("d8d0c0"), "mustache": true, "hat": "none"}],
		"wine": [WINE + Vector3(0, 0, -1.75), {"coat": Color("7a2a3a"), "pants": Color("3a2a2a"), "hat": "plume", "beard": true, "skin": Color("e8b894")}],
		"notary": [NOTARY + Vector3(0, 0, -1.75), {"coat": Color("2a2a3a"), "pants": Color("2a2a30"), "glasses": true, "hat": "none", "hair": Color("6a6a6a")}],
		"double": [DOUBLE + Vector3(0, 0, 1.75), {"coat": Color("c98a3a"), "pants": Color("4a3a2a"), "hat": "turban", "mustache": true}],
		"captain": [GANGWAY + Vector3(-1.4, 0, -0.6), {"coat": Color("1a2a4a"), "pants": Color("2a2a30"), "hat": "plume", "beard": true, "mustache": true, "skin": Color("e0a57e")}],
	}
	for id in defs:
		var p := Person.new(defs[id][1])
		p.set_meta("spk", {"fishmonger": "SPK_FISHMONGER", "wine": "SPK_WINE", "notary": "SPK_NOTARY", "double": "SPK_DOUBLE",
			"captain": "SPK_CAPTAIN"}.get(id, ""))
		p.position = defs[id][0]
		# Tezgâh başındaki konuşmacılar yoldan geçen kalabalıkça itilmez: balıkçı itilip tezgâhının köşesine giriyordu
		# (27 brig_flee, leave, toll_take: VISAUDIT insolid)
		p.set_meta("no_yield", true)
		if (defs[id][0] as Vector3).z > -5.0 and id != "double":
			p.rotation.y = PI
		add_child(p)
		npcs[id] = p
		Props.interactable(self, id, Vector3(1.2, 2.0, 1.2), p.position + Vector3(0, 1.0, 0))
	npcs["double"].rotation.y = PI
	# Kalabalık
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for i in 10:
		var p := Person.new({"coat": [Color("7a5a3a"), Color("5a6a4a"), Color("8a4a3a"), Color("4a5a7a")][i % 4], "pants": Color("3a3a3a"),
			"hat": ["none", "plume", "turban", "none"][i % 4], "mustache": i % 2 == 0, "skirt": i % 5 == 1})
		p.set_meta("gderi_tip", "biz_kadin" if i % 5 == 1 else ["latin_halk", "ceneviz_tuccar", "osm_esnaf", "latin_halk"][i % 4])      # G25b: kadro modeli tipi
		p.position = Vector3(rng.randf_range(-34.0, 30.0), 0, rng.randf_range(-8.0, -3.0))
		p.rotation.y = rng.randf() * TAU
		add_child(p)
	# Burunda Fatih ve iki muhafız (gemi geçerken görünür)
	fatih = Person.new({"coat": Color("b3262d"), "pants": Color("6a1a1a"), "hat": "sultan", "face": "fatih", "mustache": true, "robe": Color("c8323a"),
		"hair": Color("2a1e14"), "skin": Color("e0b08a")})
	fatih.position = FATIH_POINT
	fatih.scale = Vector3(1.06, 1.06, 1.06)
	add_child(fatih)
	for s in [-1, 1]:
		var g := Soldier.new(Color("b3262d") if s < 0 else Color("2f5fa8"), "stand", "bork")
		g.position = FATIH_POINT + Vector3(s * 1.6, 0, -0.8)
		add_child(g)
		fatih_guards.append(g)
	# İskele başı, rıhtımın batısı, kule sokağının ağzı, meydanın köşesi
	for tp: Vector3 in [GANGWAY + Vector3(-2.2, 0, -0.4), Vector3(-27.0, 0, -0.5), Vector3(12.3, 0, -12.2), Vector3(-3.6, 0, -47.7)]:
		lights.append(Night.torch(self, tp, 2.2))
	Night.mesaleler(self, false)      # Galata gündüz kurulur: meşaleler sönük durur
