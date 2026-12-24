class_name Petrion
extends Node3D
## Petrion mahallesi, 29 Mayıs 1453 akşamı (Bölüm 39o): Haliç surunun deniz kapısından içeri uzanan dar cadde.
## Teslim olan mahalle: evler sağlam (yanık yok), kapılar kapalı. Cadde -z yönünde (kapı z +4, uçta yeniçeri sırası).
##   · İki yanda sekizer ev (sol x < 0, sağ x > 0), her birinin kapısı caddeye bakar. Listedeki altı ev işaretleriyle:
##     mavi kapı ve oyma balık, kuyunun karşısı, asmalı avlu ve iki küp, ikon nişi (kandili sönmüş), kırık kepenkli
##     kırmızı pencere, kilisenin yanındaki cumbalı ev (yanacak ev: üst kat odası, cumba, pencere).
##   · Solda kilise (kapı kanatları kapalı, kırılabilir), caddede kuyu, ortada caddeyi kesen moloz yığını (sağda dar geçit;
##     üstünden tırmanılır), sağdaki ilk dört ev tek katlı ve düz damlı (damdan kestirme).

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Cephe := preload("res://scripts/level/cephe.gd")
const HALF := 4.5
const HOUSE_L := 8.0
const ROWS := 8
const GATE_Z := 4.0
const END_Z := -66.0
const CHURCH_Z := -46.0
const WELL := Vector3(2.9, 0.0, -18.0)
const RUBBLE_Z := -26.0
const FIRE_HOUSE := Vector3(-HALF, 0.0, -34.0)     # cephenin ortası (sol 4)
const ROOM_Y := 3.0                                # yanan evin üst kat döşemesi
const FIRE_IDX := 4                                # sol 4: listedeki 6. ev

## Kapılar: [id, konum (kapının önü, cadde), taraf (-1 sol, 1 sağ)]; listedekiler LISTED (sırayla ipucu 1..6)
var doors: Array = []
const LISTED := [9, 2, 12, 14, 7, 4]      # ipucu 1..6 → kapı indisi (0..7 sol, 8..15 sağ)
var church_l: Node3D
var church_r: Node3D
var door_crack: Array[Node3D] = []
var lights: Array = []
var _t := 0.0
## Caddede yürünmez yerler (x, z): iki cephe, moloz yığını (sağdaki dar geçit açık), kuyu, uçtaki ateş, cumbalı evin
## konsolları, asmalı avlunun küpleri. Sahne betiğiyle yürütülenler (yeniçeri, yağmacılar) street_path ile dolanır.
var nav: Array[Rect2] = []
## Tek harita: Haliç, karşı kıyı ve şehrin geri kalanı World1453'ten gelir (kapının ötesindeki boyalı Haliç kalkar)
var in_world := true
var world: SiegeField


func _ready() -> void:
	_ground()
	for sx: float in [-1.0, 1.0]:
		nav.append(Rect2(HALF if sx > 0.0 else -HALF - 3.0, END_Z - 2.0, 3.0, GATE_Z - END_Z + 4.0))
	for side: float in [-1.0, 1.0]:
		for i in ROWS:
			var idx := i if side < 0.0 else ROWS + i
			if side < 0.0 and (i == 5 or i == 6):
				continue          # kilise
			_house(idx, side, i)
	_cephe_bitir()
	_church()
	_gate()
	_well()
	_rubble()
	_far_end()
	_skyline()
	if in_world:
		world = World1453.build(self, "petrion", [Rect2(-HALF - 16.0, END_Z - 6.0, HALF * 2.0 + 32.0, GATE_Z - END_Z + 9.0)], true)


func _process(delta: float) -> void:
	_t += delta
	Night.flicker(lights, _t)


func door_pos(idx: int) -> Vector3:
	var side := -1.0 if idx < ROWS else 1.0
	var i := idx % ROWS
	return Vector3(side * (HALF + 0.05), 0.0, -2.0 - i * HOUSE_L)


## Caddede from→to yürüyüş yolu (son nokta to): molozun dar geçidinden, kuyunun, ateşin, küplerin çevresinden
func street_path(from: Vector3, to: Vector3) -> Array[Vector3]:
	return RectNav.path(from, to, nav, 0.35)


## Kapının yanında nöbet yeri: kapının bir yanı (önce gate tarafı), küpe, konsola denk gelmeyen ilk yer
func guard_spot(idx: int) -> Vector3:
	var d := door_pos(idx)
	var s := -signf(d.x)
	for off: Vector2 in [Vector2(0.7, 1.2), Vector2(0.7, -1.2), Vector2(1.4, 1.2), Vector2(1.4, -1.2)]:
		var q := d + Vector3(s * off.x, 0.0, off.y)
		if not RectNav.inside(q, nav, 0.4):
			return q
	return d + Vector3(s * 1.4, 0.0, 0.0)


func _ground() -> void:
	Props.set_pattern(Props.solid(self, Vector3(HALF * 2.0 + 0.2, 0.4, GATE_Z - END_Z + 6.0), Vector3(0, -0.2, (GATE_Z + END_Z) * 0.5), Color.WHITE),
		Color("8a7c62"), "cobble")
	# Cadde dışı: görünmez sınır yok, evler gövdeleriyle kapatır; caddenin iki ucunda duvar


func _house(idx: int, side: float, i: int) -> void:
	var z := -2.0 - i * HOUSE_L
	var one_story := side > 0.0 and i < 4
	var h := 3.2 if one_story else 6.4
	var depth := 7.0
	var c: Color = [Color("d8c8a8"), Color("c8b898"), Color("e0d0b0"), Color("bfae90")][(idx * 3) % 4]
	if idx == FIRE_IDX:
		# Yanacak ev oyuk: alt kat dolu, üst katta oda (cumba ve pencere açıklıklı)
		Props.set_pattern(Props.solid(self, Vector3(depth, ROOM_Y, HOUSE_L - 0.15), Vector3(side * (HALF + depth * 0.5), ROOM_Y * 0.5, z), Color.WHITE), c, "plaster")
		var up := h - ROOM_Y
		var cy := ROOM_Y + up * 0.5
		Props.set_pattern(Props.solid(self, Vector3(0.2, up, HOUSE_L - 0.15), Vector3(side * (HALF + depth - 0.1), cy, z), Color.WHITE), c, "plaster")
		for sz: float in [-1.0, 1.0]:
			Props.set_pattern(Props.solid(self, Vector3(depth, up, 0.2), Vector3(side * (HALF + depth * 0.5), cy, z + sz * (HOUSE_L * 0.5 - 0.2)), Color.WHITE), c, "plaster")
		Props.set_pattern(Props.solid(self, Vector3(depth, 0.2, HOUSE_L - 0.15), Vector3(side * (HALF + depth * 0.5), h - 0.1, z), Color.WHITE), c, "plaster")
		# Ön duvar: cumba açıklığı (z+0.5..z+2.7, y 3..5.6) ve indirme penceresi (z-2.5..-1.5, y 3.5..4.7) hariç parçalar
		var fx := side * (HALF + 0.1)
		for seg: Array in [[z - 3.85, z - 2.5, ROOM_Y, h], [z - 1.5, z + 0.5, ROOM_Y, h], [z + 2.7, z + 3.85, ROOM_Y, h],
				[z - 2.5, z - 1.5, ROOM_Y, ROOM_Y + 0.5], [z - 2.5, z - 1.5, ROOM_Y + 1.7, h], [z + 0.5, z + 2.7, ROOM_Y + 2.6, h]]:
			var zz: float = (seg[0] + seg[1]) * 0.5
			var hh: float = seg[3] - seg[2]
			Props.set_pattern(Props.solid(self, Vector3(0.2, hh, seg[1] - seg[0]), Vector3(fx, seg[2] + hh * 0.5, zz), Color.WHITE), c, "plaster")
	else:
		var body := Props.solid(self, Vector3(depth, h, HOUSE_L - 0.15), Vector3(side * (HALF + depth * 0.5), h * 0.5, z), Color.WHITE)
		Props.set_pattern(body, c, "plaster")
	if not one_story:
		# Kiremit çatı (iki yana eğimli, kırmızı-kahve)
		for k in 2:
			Props.box(self, Vector3(depth * 0.56, 0.12, HOUSE_L), Vector3(side * (HALF + depth * (0.27 + k * 0.46)), h + 0.6, z), Color("9a4a32"),
				Vector3(0, 0, (18.0 if k == 0 else -18.0) * side))
	else:
		Props.box(self, Vector3(depth, 0.2, HOUSE_L), Vector3(side * (HALF + depth * 0.5), h + 0.1, z), Color("a89878"))      # düz dam
	# Kapı (kapalı, ahşap) ve pencereler
	var dp := Vector3(side * (HALF + 0.02), 1.15, z)
	var door_col := Color("4a6785") if idx == LISTED[0] else Color("5a3e26")
	var door := Props.box(self, Vector3(0.12, 2.3, 1.3), dp, door_col)
	doors.append([idx, door_pos(idx), side, door])
	_cephe(idx, side, z, h, one_story, c, door_col)
	for w in (0 if idx == FIRE_IDX else 2):
		var wz := z + (-2.4 if w == 0 else 2.4)
		var red := idx == LISTED[4]
		Props.box(self, Vector3(0.08, 1.0, 0.8), Vector3(side * (HALF + 0.03), 1.6 if one_story else 4.4, wz), Color("8a2a24") if red else Color("2a2420"))
		if red and w == 0:
			Props.box(self, Vector3(0.1, 1.0, 0.36), Vector3(side * (HALF + 0.2), 4.4, wz + 0.5), Color("5a3e26"), Vector3(0, side * 35.0, -12.0))      # kırık kepenk
	# İşaretler
	if idx == LISTED[0]:
		Props.box(self, Vector3(0.08, 0.3, 0.8), Vector3(side * (HALF + 0.06), 2.7, z), Color("c8b898"))
		Props.ball(self, 0.14, Vector3(side * (HALF + 0.1), 2.7, z), Color("4a6a8a"), Vector3(0.6, 0.6, 2.2), 6)       # oyma balık
	if idx == LISTED[2]:
		# Asmalı avlu: kapının yanında kafes ve asma, iki küp
		for k in 2:
			# ASCI 44: üst genişliği oran sanılıp metre verilmişti; küpler 1,5 m ağızlı dev huniydi
			if Mutfak.esya(self, "esya_toprak_comlek", Vector3(side * (HALF - 0.6), 0, z + 1.6 + k * 0.8), Vector3(0.62, 0.8, 0.62), 35.0 + k * 110.0) == null:
				Props.cyl(self, 0.32, 0.8, Vector3(side * (HALF - 0.6), 0.4, z + 1.6 + k * 0.8), Color("a8683a"), Vector3.ZERO, 10, 0.24)
		nav.append(Rect2(side * (HALF - 0.6) - 0.32, z + 1.28, 0.64, 1.44))
		var ad := Dressing.new(3905)          # ASCI 44: tahta üstünde yeşil toplardı; kafesli, salkımlı asma
		ad.asma(Vector3(side * (HALF - 0.55), 0, z), 1.0, 3.0, 2.55)
		ad.build(self)
	if idx == LISTED[3]:
		# İkon nişi, kandili sönmüş
		Props.box(self, Vector3(0.1, 0.7, 0.5), Vector3(side * (HALF + 0.03), 2.9, z), Color("3a2a1a"))
		Props.box(self, Vector3(0.06, 0.5, 0.36), Vector3(side * (HALF + 0.08), 2.9, z), Color("c8a040"))
		Props.cyl(self, 0.06, 0.1, Vector3(side * (HALF + 0.25), 2.45, z), Color("6a6a6a"), Vector3.ZERO, 6)
	if idx == FIRE_IDX:
		_fire_house(side, z, h)


## ASCI 44: caddenin evleri kara karelerle delinmiş düz sıvalı kutulardı. Cephe işçiliği (çarpışmasız; gövde, kapı ve pencere yerleri aynı):
## taş subasman, tuğla kuşaklar, söveli kemerli kapı, kalaslı kanat, çerçeveli kepenkli pencere, alt katta demirli mazgal, ahşap saçak,
## kiremit sıraları, düz damda kiriş uçları. Tek Dressing + bir kiremit çoklu ağı.
var _cd: Dressing = null
var _kiremit: Array = []
var _kiremit_c: Array = []


func _cephe(idx: int, side: float, z: float, h: float, tek: bool, duvar: Color, kapi: Color) -> void:
	if _cd == null:
		_cd = Dressing.new(3939)
	var r := RandomNumberGenerator.new()
	r.seed = 3900 + idx
	var d := _cd
	# yerel çerçeve: +Z caddeye, X cadde boyunca, dibi cephe çizgisinde
	d.at(Vector3(side * HALF, 0, z), -side * PI * 0.5)
	var L := HOUSE_L - 0.15
	var tas := Color("9c9280").lerp(Color("aa9a80"), r.randf())
	var tugla := Color("94593f")
	var agac := Color("5e422a").lerp(Color("6e5236"), r.randf())
	Cephe.subasman(d, r, -L * 0.5 + 0.1, -1.0, 0.5, tas)
	Cephe.subasman(d, r, 1.0, L * 0.5 - 0.1, 0.5, tas)
	Cephe.koseler(d, r, L * 0.5, 0.52, h - 0.2, tas)
	for y: float in ([2.72, h - 0.42] if tek else [2.86, h - 0.5]):
		if idx == FIRE_IDX and y < 3.2:
			continue
		Cephe.kusak(d, r, -L * 0.5 + 0.25, L * 0.5 - 0.25, y, 2, tugla)
	Cephe.kapi(d, r, 0.0, 1.32, 2.24, kapi, false, tas)
	if idx != FIRE_IDX:
		var py := 1.6 if tek else 4.4
		for w in 2:
			var px := (-2.4 if w == 0 else 2.4) * (-1.0 if side > 0.0 else 1.0) * -1.0
			var kirik: bool = idx == LISTED[4] and w == 0
			Cephe.pencere(d, r, px, py, 0.8, 1.0, agac, kapi.lerp(agac, 0.7), -1.0 if kirik else (r.randf_range(8.0, 34.0) if r.randf() < 0.75 else 3.0), tas, 0.05)
		if not tek:
			# alt katta küçük demirli mazgal
			for sx: float in [-1.0, 1.0]:
				d.box(Vector3(0.42, 0.52, 0.04), Vector3(sx * 2.5, 1.9, 0.005), Color("1c1815"))
				d.box(Vector3(0.62, 0.11, 0.12), Vector3(sx * 2.5, 2.21, 0.04), tas)
				d.box(Vector3(0.62, 0.09, 0.14), Vector3(sx * 2.5, 1.6, 0.05), tas)
				for k in 3:
					d.cyl(0.011, 0.54, Vector3(sx * 2.5 - 0.12 + k * 0.12, 1.9, 0.05), Color("35302c"), Vector3.ZERO, 8)
	if tek:
		# düz dam: kiriş uçları, silme
		for k in 11:
			d.box(Vector3(0.13, 0.15, 0.34), Vector3(-L * 0.5 + 0.4 + k * (L - 0.8) / 10.0, h - 0.12, 0.13), agac.darkened(r.randf() * 0.2))
		d.box(Vector3(L, 0.07, 0.3), Vector3(0, h + 0.0, 0.1), tas.darkened(0.1))
	else:
		# saçak: mertek uçları, alın tahtası; çatı yüzünde kiremit sıraları
		for k in 14:
			d.box(Vector3(0.09, 0.11, 0.72), Vector3(-L * 0.5 + 0.25 + k * (L - 0.5) / 13.0, h + 0.03, 0.18), agac.darkened(r.randf() * 0.2), Vector3(18, 0, 0))
		d.box(Vector3(HOUSE_L, 0.16, 0.04), Vector3(0, h - 0.02, 0.5), agac)
		var depth := 7.0
		for k in 2:
			var b := Basis.from_euler(Vector3(0, 0, deg_to_rad((18.0 if k == 0 else -18.0) * side)))
			var o := Vector3(side * (HALF + depth * (0.27 + k * 0.46)), h + 0.6, z)
			for t in 34:
				var tz := -HOUSE_L * 0.5 + 0.12 + t * (HOUSE_L - 0.24) / 33.0
				_kiremit.append(Transform3D(b * Basis(Vector3(0, 0, 1), PI * 0.5), o + b * Vector3(0, 0.05, 0) + Vector3(0, 0, tz)))
				_kiremit_c.append(Color("a0523a").lerp(Color("7e4432"), r.randf()).lerp(Color("8a7460"), r.randf() * 0.25))


func _cephe_bitir() -> void:
	if _cd:
		_cd.at(Vector3.ZERO)
		_cd.build(self)
	if not _kiremit.is_empty():
		var c := CylinderMesh.new()
		c.top_radius = 0.075
		c.bottom_radius = 0.1
		c.height = 7.0 * 0.56 + 0.1
		c.radial_segments = 8
		c.rings = 1
		var mi := Scenery.scatter(self, c, _kiremit, _kiremit_c, Dressing._material())
		mi.set_meta("no_walk", true)
	_kiremit.clear()
	_kiremit_c.clear()


## Yanacak ev: üst kat odası (döşeme y 3, iki oda), caddeye taşan cumba (tırmanılır, girişi açık) ve ön pencere
var fire_room := Vector3.ZERO
var bay_top := Vector3.ZERO
var lower_window := Vector3.ZERO


func _fire_house(side: float, z: float, h: float) -> void:
	# İç oda (gövdeyi oyarak değil: içine ikinci bir oda kutusu; döşeme, iki duvar ve tavan)
	var cx := side * (HALF + 3.2)
	fire_room = Vector3(cx, ROOM_Y, z)
	Props.set_pattern(Props.solid(self, Vector3(4.6, 0.2, 6.0), Vector3(cx, ROOM_Y - 0.08, z), Color.WHITE), Color("6a4a2c"), "wood")
	# Cumba: cepheden 1,2 m taşan kutu (y 2.6–5.4), önü açık; altında taş konsollar (tutunulur)
	bay_top = Vector3(side * (HALF - 1.2), ROOM_Y, z + 1.6)
	var bay := Props.solid(self, Vector3(1.2, 0.2, 2.2), Vector3(side * (HALF - 0.6), ROOM_Y - 0.1, z + 1.6), Color.WHITE)
	Props.set_pattern(bay, Color("6a4a2c"), "wood")
	for k in 2:
		Props.make_solid(Props.box(self, Vector3(1.2, 2.6, 0.18), Vector3(side * (HALF - 0.6), ROOM_Y + 1.3, z + 0.5 + k * 2.2), Color("8a6a4a")))
	Props.box(self, Vector3(1.2, 0.18, 2.4), Vector3(side * (HALF - 0.6), ROOM_Y + 2.6, z + 1.6), Color("7a5a3a"))
	for k in 3:
		Props.make_solid(Props.box(self, Vector3(1.0, 0.3, 0.3), Vector3(side * (HALF - 0.5), 1.4 + k * 0.55, z + 1.6), Color("b8a888")))   # konsollar
	nav.append(Rect2(side * (HALF - 0.5) - 0.5, z + 1.45, 1.0, 0.3))
	# Cumbadan odaya geçit: gövdede açıklık yerine oda gövdenin dışında kalsın diye cephe kutusu bu evde iki parça
	lower_window = Vector3(side * (HALF + 0.3), ROOM_Y, z - 2.0)
	Props.make_solid(Props.cyl(self, 0.06, 1.2, Vector3(side * (HALF + 0.1), ROOM_Y + 1.1, z - 2.0), Color("5a3e26"), Vector3(90, 0, 0), 6))   # pencere direği


func _church() -> void:
	var z := CHURCH_Z
	var body := Props.solid(self, Vector3(12.0, 9.0, 15.0), Vector3(-(HALF + 6.0), 4.5, z), Color.WHITE)
	Props.set_pattern(body, Color("a8998a"), "ashlar")
	# Kapı: iki kanat (kapalı). ASCI 44: kanatlar duvarın içinde kalıyor, hiç görünmüyordu; önde, arkaları karanlık boşluk
	church_l = Node3D.new()
	church_l.position = Vector3(-(HALF - 0.13), 0.0, z - 1.25)
	add_child(church_l)
	Props.make_solid(Props.box(church_l, Vector3(0.1, 3.2, 1.25), Vector3(0, 1.6, 0.625), Color("6a4a2c")))
	church_r = Node3D.new()
	church_r.position = Vector3(-(HALF - 0.13), 0.0, z + 1.25)
	add_child(church_r)
	Props.make_solid(Props.box(church_r, Vector3(0.1, 3.2, 1.25), Vector3(0, 1.6, -0.625), Color("5a3e26")))
	for kn: Node3D in [church_l, church_r]:
		var yo := 1.0 if kn == church_l else -1.0
		var kd := Dressing.new(46)
		kd.at(Vector3.ZERO, PI * 0.5)
		for k in 5:
			kd.box(Vector3(0.238, 3.14, 0.03), Vector3(-yo * (0.13 + k * 0.248), 1.6, 0.06), Color("5e4128").darkened(0.05 * ((k * 3) % 4)))
		for y: float in [0.5, 1.6, 2.7]:
			kd.box(Vector3(1.18, 0.1, 0.025), Vector3(-yo * 0.625, y, 0.085), Color("2e2a28"))
			for k in 5:
				kd.ball(0.03, Vector3(-yo * (0.13 + k * 0.248), y, 0.1), Color("47423e"), Vector3.ONE, 6)
		kd.build(kn)
	_kilise_cephe(z)
	lights.append(Night.torch(self, Vector3(-(HALF - 0.4), 0.0, z - 2.4), 2.2))


## Bizans mahalle kilisesinin işçiliği: taş-tuğla almaşık duvar, gömme payeler, kademeli kemerler, dar pencereler, testere dişi
## saçak, pencereli kasnak ve kurşun kubbe (ASCI 44: düz turuncu tuğla kutusuydu)
func _kilise_cephe(z: float) -> void:
	var d := Dressing.new(4646)
	var r := RandomNumberGenerator.new()
	r.seed = 4646
	d.at(Vector3(-HALF, 0, z), PI * 0.5)
	Cephe.kilise(d, r, 15.0, 9.0, 2.5, 3.2)
	# caddeden yan yüzler: tuğla kuşaklar sürer
	for sz: float in [-1.0, 1.0]:
		d.at(Vector3(-HALF - 6.0, 0, z + sz * 7.5), 0.0 if sz > 0.0 else PI)
		for y: float in [1.35, 2.75, 4.15, 5.55, 6.95]:
			Cephe.kusak(d, r, -5.95, 5.95, y, 4)
		d.box(Vector3(12.2, 0.2, 0.4), Vector3(0, 8.6, 0.1), Cephe.TAS)
		d.box(Vector3(12.2, 0.12, 0.5), Vector3(0, 8.95, 0.14), Cephe.TUGLA.darkened(0.15))
	d.at(Vector3(-(HALF + 6.0), 9.0, z))
	Cephe.kubbe(d, r, 3.0)
	d.at(Vector3.ZERO)
	d.build(self)


## Kilise kapısında yarık: 0 sağlam … 3 kırık
func set_door_damage(stage: int) -> void:
	while door_crack.size() < stage:
		var k := door_crack.size()
		var cr := Props.box(self, Vector3(0.16, 0.9 - k * 0.1, 0.12), Vector3(-(HALF - 0.17), 1.4 + k * 0.5, CHURCH_Z + randf_range(-0.5, 0.5)),
			Color("1a1410"), Vector3(0, 0, 20.0 * (k - 1)))
		door_crack.append(cr)
	if stage >= 3:
		var tw := create_tween().set_parallel()
		tw.tween_property(church_l, "rotation:y", deg_to_rad(-80.0), 0.5)
		tw.tween_property(church_r, "rotation:y", deg_to_rad(80.0), 0.5)


func _gate() -> void:
	# Haliç surunun iç yüzü ve açık deniz kapısı (caddenin başı)
	var c := Color("cdbd9e")
	# Tek haritada surun boşluğu (40 m'lik parça) kapansın diye kanatlar uzar
	var wing := 18.0 if in_world else 14.0
	for sx: float in [-1.0, 1.0]:
		Props.set_pattern(Props.solid(self, Vector3(wing, 9.6, 3.0), Vector3(sx * (2.0 + wing * 0.5), 4.8, GATE_Z + 1.5), Color.WHITE), c, "ashlar")
	Props.set_pattern(Props.solid(self, Vector3(4.0, 5.0, 3.0), Vector3(0, 7.1, GATE_Z + 1.5), Color.WHITE), c, "ashlar")
	if not in_world:
		Props.box(self, Vector3(4.0, 4.6, 0.1), Vector3(0, 2.3, GATE_Z + 3.05), Color("4a6a8a"))       # kapının ötesi: Haliç
	for sx: float in [-1.0, 1.0]:
		Props.box(self, Vector3(1.8, 4.0, 0.12), Vector3(sx * 2.6, 2.0, GATE_Z + 0.6), Color("5a3e26"), Vector3(0, sx * -70.0, 0))
	# Kapıdan kıyıya çıkılır (her yer yürünür)
	lights.append(Night.torch(self, Vector3(-2.4, 0.0, GATE_Z - 0.4), 2.2))
	lights.append(Night.torch(self, Vector3(2.4, 0.0, GATE_Z - 0.4), 2.2))


func _well() -> void:
	var govde := Props.cyl(self, 0.9, 0.9, WELL + Vector3(0, 0.45, 0), Color("a89878"), Vector3.ZERO, 12)
	Props.make_solid(govde)
	govde.visible = false
	nav.append(Rect2(WELL.x - 0.95, WELL.z - 0.95, 1.9, 1.9))
	var d := Dressing.new(3918)
	d.at(WELL, PI * 0.5)
	d.well(Vector3.ZERO)
	d.at(Vector3.ZERO)
	d.build(self)


## Caddeyi kesen moloz (yıkık bir duvar): sağda dar geçit; üstünden tırmanılarak kısa yoldan geçilir
var _moloz_g: Array = []      # [boy, z kayması]


func _rubble() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3906
	var x1 := -HALF
	for k in 7:
		var x := -HALF + 0.6 + k * 1.0
		var h := rng.randf_range(1.2, 1.9)
		var zj := rng.randf_range(-0.3, 0.3)
		var rot := Vector3(0, rng.randf_range(-12, 12), rng.randf_range(-6, 6))
		var b := Props.solid(self, Vector3(1.1, h, 1.6), Vector3(x, h * 0.5, RUBBLE_Z + zj), Color.WHITE, rot)
		Props.set_pattern(b, Color("a89878").darkened(rng.randf_range(0.0, 0.2)), "ashlar")
		_moloz_g.append([h, zj])
		# Döndürülmüş taşın caddedeki izi (sağ ucu dar geçidin sınırı) + eğikliğin üstte taşırdığı pay
		var ry := deg_to_rad(absf(rot.y))
		x1 = maxf(x1, x + 0.55 * cos(ry) + 0.8 * sin(ry) + h * 0.5 * sin(deg_to_rad(absf(rot.z))))
	for k in 8:
		Props.ball(self, rng.randf_range(0.2, 0.4), Vector3(rng.randf_range(-HALF, 2.0), 0.15, RUBBLE_Z + rng.randf_range(-1.6, 1.6)), Color("8a7a62"), Vector3(1.2, 0.6, 1.0), 6)
	nav.append(Rect2(-HALF, RUBBLE_Z - 2.0, maxf(x1, 2.4) + HALF, 4.0))
	# ASCI 44: yan yana yedi küptü; yıkık duvarın üstü ve iki yanı devrilmiş taş, tuğla, kırık hatıl (gövdeler aynı, çarpışmasız örtü)
	var ts: Array = []
	for k in 230:
		var x := rng.randf_range(-HALF + 0.1, 2.2)
		var g: Array = _moloz_g[clampi(int(x + HALF - 0.1), 0, 6)]
		var u := rng.randf_range(-1.0, 1.0)
		var yan := absf(u)
		# kesit: ortada gövdenin üstü, yanlara doğru yığılmış şev
		var y: float = float(g[0]) * (1.0 if yan < 0.42 else lerpf(0.92, 0.0, (yan - 0.42) / 0.58))
		var z: float = RUBBLE_Z + float(g[1]) + u * 1.75
		var b := rng.randf_range(0.24, 0.56) * (0.62 if yan < 0.42 else 1.0)
		ts.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.7, rng.randf() * TAU, rng.randf() * 0.7)) * Basis.from_scale(Vector3(b, b * rng.randf_range(0.55, 0.85), b * rng.randf_range(0.7, 1.1))),
			Vector3(x, y - b * 0.28, z)))
	# geçide bakan uç: son küpün düz yüzü görünmesin
	for k in 70:
		var gy := rng.randf()
		var b := rng.randf_range(0.3, 0.55)
		ts.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.7, rng.randf() * TAU, rng.randf() * 0.7)) * Basis.from_scale(Vector3(b, b * 0.75, b * 0.9)),
			Vector3(x1 - 0.12 + (1.0 - gy) * 0.3, gy * float(_moloz_g[6][0]) - 0.1, RUBBLE_Z + float(_moloz_g[6][1]) + rng.randf_range(-0.95, 0.95))))
	Mutfak.coklu(self, "esya_tas", ts, {"doygunluk": 0.35, "ton": Color(0.82, 0.76, 0.68)})
	var d := Dressing.new(3907)
	for k in 90:
		var x := rng.randf_range(-HALF + 0.1, 2.3)
		var g: Array = _moloz_g[clampi(int(x + HALF - 0.1), 0, 6)]
		var u := rng.randf_range(-1.1, 1.1)
		var y: float = float(g[0]) * (1.0 if absf(u) < 0.42 else maxf(0.0, lerpf(0.92, 0.0, (absf(u) - 0.42) / 0.58)))
		d.box(Vector3(0.3, 0.05, 0.2), Vector3(x, y + 0.04, RUBBLE_Z + float(g[1]) + u * 1.75), Color("8a5642").darkened(rng.randf() * 0.25),
			Vector3(rng.randf_range(-35, 35), rng.randf() * 360.0, rng.randf_range(-20, 20)))
	d.build(self)
	Mutfak.direkler(self, [[Vector3(-3.6, 0.3, RUBBLE_Z + 1.9), Vector3(-2.3, 2.1, RUBBLE_Z - 0.5), 0.09], [Vector3(0.9, 0.12, RUBBLE_Z + 1.9), Vector3(-0.9, 1.7, RUBBLE_Z + 0.2), 0.08],
		[Vector3(-1.4, 0.25, RUBBLE_Z - 1.9), Vector3(0.4, 1.8, RUBBLE_Z - 0.1), 0.08]], Color("5e4630"), 9)


func _far_end() -> void:
	# Caddenin sonu açık: yeniçeri sırasının arasından dünyanın şehrine yürünür
	# ASCI 44: beşi yan yana, dimdik, aynı duruştaydı. Kapıyı iki nöbetçi tutar, üçü ateş başında ısınıp konuşur
	var ates := Vector3(0.0, 0.0, END_Z + 3.2)
	for d: Array in [[Vector3(-3.4, 0, END_Z + 0.6), 14.0], [Vector3(3.3, 0, END_Z + 0.9), -20.0]]:
		var s := Soldier.new(Color("b3262d"), "stand", "bork")
		s.position = d[0]
		add_child(s)
		s.equip("spear")
		s.rotation.y = deg_to_rad(float(d[1]))
	var uc: Array = []
	for d: Array in [[Vector3(-1.25, 0, END_Z + 2.7), "arms_folded"], [Vector3(-0.75, 0, END_Z + 4.35), "crouch"], [Vector3(1.3, 0, END_Z + 2.5), "hands_behind"]]:
		var yon: Vector3 = ates - (d[0] as Vector3)
		uc.append([Transform3D(Basis(Vector3.UP, atan2(yon.x, yon.z)), d[0]), {"side": "O", "coat": Color("b3262d"), "hat": "bork", "arm": "", "pose": d[1]}])
	Crowd.place(self, uc, false, true)
	lights.append(Night.campfire(self, Vector3(0.0, 0.0, END_Z + 3.2), 0.8))
	nav.append(Rect2(-0.55, END_Z + 2.65, 1.1, 1.1))


func _skyline() -> void:
	# Uzakta başka semtlerde yangın pusu (ayrıntısız): turuncu ışıklı duman
	for k in 3:
		var p := Vector3(-60.0 + k * 50.0, 6.0, -140.0 - k * 20.0)
		Vfx.smolder(self, p, 3.0, false)
		var l := OmniLight3D.new()
		l.position = p + Vector3(0, 4, 0)
		l.light_color = Color("ff7a30")
		l.light_energy = 3.0
		l.omni_range = 60.0
		add_child(l)
