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
			Props.cyl(self, 0.32, 0.8, Vector3(side * (HALF - 0.6), 0.4, z + 1.6 + k * 0.8), Color("a8683a"), Vector3.ZERO, 10, 0.75)
		nav.append(Rect2(side * (HALF - 0.6) - 0.32, z + 1.28, 0.64, 1.44))
		Props.box(self, Vector3(0.8, 0.06, 3.0), Vector3(side * (HALF - 0.4), 2.6, z), Color("5a3e26"))
		for k in 6:
			Props.ball(self, 0.3, Vector3(side * (HALF - 0.4 + randf_range(-0.2, 0.2)), 2.7, z - 1.2 + k * 0.5), Color("4a7a3a"), Vector3(1.0, 0.6, 1.0), 6)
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
	# subasman (kapının iki yanı) ve köşe taşları
	for sx: float in [-1.0, 1.0]:
		var x := 1.0
		while x < L * 0.5 - 0.1:
			var w := minf(r.randf_range(0.42, 0.8), L * 0.5 - x)
			d.box(Vector3(w - 0.025, r.randf_range(0.44, 0.54), 0.13 + r.randf() * 0.04), Vector3(sx * (x + w * 0.5), 0.25, 0.04), tas.darkened(r.randf() * 0.2))
			x += w
		for k in int(h / 0.36):
			var kw := 0.42 if k % 2 == 0 else 0.26
			d.box(Vector3(kw, 0.33, 0.07), Vector3(sx * (L * 0.5 - kw * 0.5), 0.7 + k * 0.36, 0.02), tas.lightened(r.randf() * 0.1)) if 0.7 + k * 0.36 < h - 0.2 else null
	# tuğla kuşaklar: ikişer sıra
	for y: float in ([2.72, h - 0.42] if tek else [2.86, h - 0.5]):
		if idx == FIRE_IDX and y < 3.2:
			continue
		for k in 2:
			d.box(Vector3(L - 0.5, 0.055, 0.05), Vector3(0, y + k * 0.085, 0.015), tugla.darkened(0.12 * k + r.randf() * 0.08))
	# kapı: söve taşları, kemer taşları, eşik, kalaslı kanat, demir kuşak, halka
	for sx: float in [-1.0, 1.0]:
		for k in 5:
			d.box(Vector3(0.2 + 0.07 * (k % 2), 0.45, 0.2), Vector3(sx * (0.78 + 0.035 * (k % 2)), 0.24 + k * 0.46, 0.05), tas.lightened(0.05 + r.randf() * 0.1))
	for k in 9:
		var a := PI * (k + 0.5) / 9.0
		d.box(Vector3(0.24, 0.2, 0.19), Vector3(cos(a) * 0.83, 2.3 + sin(a) * 0.36, 0.05), (tugla if k % 2 == 1 else tas).lightened(r.randf() * 0.08), Vector3(0, 0, rad_to_deg(a)))
	d.box(Vector3(1.32, 0.34, 0.1), Vector3(0, 2.42, 0.02), duvar.darkened(0.2))
	d.box(Vector3(1.75, 0.13, 0.42), Vector3(0, 0.05, 0.12), tas.darkened(0.08))
	for k in 6:
		d.box(Vector3(0.205, 2.24, 0.05), Vector3(-0.54 + k * 0.216, 1.17, 0.095 + 0.008 * (k % 2)), kapi.darkened(r.randf() * 0.24))
	for y: float in [0.45, 1.85]:
		d.box(Vector3(1.24, 0.09, 0.03), Vector3(0, y, 0.13), Color("2e2a28"))
		for k in 5:
			d.ball(0.026, Vector3(-0.5 + k * 0.25, y, 0.15), Color("47423e"), Vector3.ONE, 6)
	d.cyl(0.055, 0.02, Vector3(0.42, 1.14, 0.14), Color("3a3532"), Vector3(90, 0, 0), 12)
	# pencereler: koyu boşluk çizgisi eski levhada kalır; çerçeve, bölme, denizlik, kepenkler
	if idx != FIRE_IDX:
		var py := 1.6 if tek else 4.4
		for w in 2:
			var px := (-2.4 if w == 0 else 2.4) * (-1.0 if side > 0.0 else 1.0) * -1.0
			for sx: float in [-1.0, 1.0]:
				d.box(Vector3(0.09, 1.12, 0.12), Vector3(px + sx * 0.44, py, 0.06), agac)
			d.box(Vector3(1.06, 0.12, 0.14), Vector3(px, py + 0.56, 0.06), agac.darkened(0.1))
			d.box(Vector3(1.16, 0.1, 0.24), Vector3(px, py - 0.56, 0.1), tas.lightened(0.08))
			d.box(Vector3(0.045, 1.0, 0.05), Vector3(px, py, 0.075), agac.darkened(0.15))
			for k in 2:
				d.box(Vector3(0.8, 0.04, 0.05), Vector3(px, py - 0.17 + k * 0.34, 0.075), agac.darkened(0.15))
			var kirik: bool = idx == LISTED[4] and w == 0
			if not kirik:
				var ac := r.randf_range(8.0, 34.0) if r.randf() < 0.75 else 2.0
				for sx: float in [-1.0, 1.0]:
					# menteşesi çerçevede, duvara doğru açılmış kanat
					var km := Basis(Vector3.UP, deg_to_rad(-sx * ac)) * Vector3(sx * 0.23, 0, 0)
					for t in 3:
						var tt := Basis(Vector3.UP, deg_to_rad(-sx * ac)) * Vector3(sx * (0.08 + t * 0.15), 0, 0)
						d.box(Vector3(0.142, 1.0, 0.03), Vector3(px + sx * 0.5 + tt.x, py, 0.1 + absf(tt.z)), kapi.lerp(agac, 0.7).darkened(r.randf() * 0.16), Vector3(0, sx * ac, 0))
					for yy: float in [-0.33, 0.33]:
						d.box(Vector3(0.44, 0.07, 0.025), Vector3(px + sx * 0.5 + km.x, py + yy, 0.125 + absf(km.z)), agac.darkened(0.2), Vector3(0, sx * ac, 0))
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
	var tugla := Color("8a5642")
	var tas := Color("a89a86")
	d.at(Vector3(-HALF, 0, z), PI * 0.5)
	d.box(Vector3(2.5, 3.2, 0.03), Vector3(0, 1.6, 0.0), Color("0d0a09"))      # kapının ardı
	d.box(Vector3(3.3, 0.16, 0.5), Vector3(0, 0.05, 0.2), tas.darkened(0.12))
	# subasman
	for sx: float in [-1.0, 1.0]:
		var x := 1.75
		while x < 7.4:
			var w := minf(r.randf_range(0.6, 1.05), 7.5 - x)
			d.box(Vector3(w - 0.03, r.randf_range(0.56, 0.66), 0.2), Vector3(sx * (x + w * 0.5), 0.3, 0.04), tas.darkened(0.1 + r.randf() * 0.15))
			x += w
	# tuğla kuşakları (dörder sıra), payelerin arasında
	for y: float in [1.35, 2.75, 4.15, 5.55, 6.95]:
		for k in 4:
			for sx: float in [-1.0, 1.0]:
				var x0 := 1.7 if y < 3.6 else 0.05
				if y > 3.0 and y < 5.0:
					x0 = 2.1
				d.box(Vector3(7.45 - x0, 0.05, 0.05), Vector3(sx * (x0 + 7.45) * 0.5, y + k * 0.085, 0.01), tugla.darkened(r.randf() * 0.18))
	# payeler: köşelerde ve kapının iki yanında, tuğla-taş almaşık
	for px: float in [-7.2, -2.55, 2.55, 7.2]:
		var y := 0.62
		var k := 0
		while y < 8.0:
			var hh := 0.36 if k % 2 == 0 else 0.12
			d.box(Vector3(0.56, hh - 0.015, 0.2), Vector3(px, y + hh * 0.5, 0.05), (tas if k % 2 == 0 else tugla).darkened(r.randf() * 0.14))
			y += hh
			k += 1
		d.box(Vector3(0.72, 0.14, 0.3), Vector3(px, 8.05, 0.08), tas.lightened(0.06))
	# kapı söveleri ve iki kademeli kemer; alınlıkta sıva üstüne haç
	for sx: float in [-1.0, 1.0]:
		for k in 7:
			d.box(Vector3(0.3 + 0.08 * (k % 2), 0.46, 0.34), Vector3(sx * (1.42 + 0.04 * (k % 2)), 0.32 + k * 0.465, 0.06), tas.lightened(r.randf() * 0.12))
	d.box(Vector3(3.3, 0.24, 0.38), Vector3(0, 3.36, 0.06), tas.lightened(0.1))
	for halka in 2:
		var n := 21 + halka * 6
		var yr := 1.36 + halka * 0.27
		for k in n:
			var a := PI * (k + 0.5) / n
			d.box(Vector3(0.25, PI * yr / n - 0.025, 0.3 - halka * 0.1), Vector3(cos(a) * yr, 3.48 + sin(a) * yr, 0.06),
				(tugla if (k + halka) % 3 != 0 else tas).darkened(r.randf() * 0.16), Vector3(0, 0, rad_to_deg(a)))
	for k in 8:
		var yy := 0.07 + k * 0.15
		d.box(Vector3(2.0 * sqrt(maxf(0.01, 1.24 * 1.24 - yy * yy)), 0.152, 0.05), Vector3(0, 3.48 + yy, 0.005), Color("b4a084").darkened(r.randf() * 0.05))
	d.box(Vector3(0.1, 0.8, 0.03), Vector3(0, 3.98, 0.04), Color("6e3430"))
	d.box(Vector3(0.5, 0.1, 0.03), Vector3(0, 4.12, 0.04), Color("6e3430"))
	# dar kemerli pencereler (mermer kafes)
	for px: float in [-5.7, -4.1, 4.1, 5.7]:
		d.box(Vector3(0.62, 1.7, 0.03), Vector3(px, 5.9, 0.012), Color("16120f"))
		for sx: float in [-1.0, 1.0]:
			for k in 6:
				d.box(Vector3(0.17, 0.28, 0.16), Vector3(px + sx * 0.4, 5.19 + k * 0.285, 0.05), (tas if k % 2 == 0 else tugla).darkened(r.randf() * 0.12))
		for k in 9:
			var a := PI * (k + 0.5) / 9.0
			d.box(Vector3(0.2, 0.135, 0.17), Vector3(px + cos(a) * 0.42, 6.86 + sin(a) * 0.42, 0.05), tugla.darkened(r.randf() * 0.16), Vector3(0, 0, rad_to_deg(a)))
		for k in 3:
			d.box(Vector3(0.6 - 0.16 * k, 0.12, 0.03), Vector3(px, 6.81 + k * 0.115, 0.012), Color("16120f"))
		d.box(Vector3(1.02, 0.12, 0.26), Vector3(px, 4.98, 0.08), tas.lightened(0.08))
		d.box(Vector3(0.05, 1.8, 0.05), Vector3(px, 5.9, 0.05), tas.lightened(0.14))
		for k in 5:
			d.box(Vector3(0.62, 0.045, 0.05), Vector3(px, 5.25 + k * 0.33, 0.05), tas.lightened(0.14))
	# saçak: testere dişi tuğla, silme, kiremit ucu
	for k in 64:
		d.box(Vector3(0.15, 0.13, 0.15), Vector3(-7.4 + k * 0.235, 8.42, 0.08), tugla.darkened(r.randf() * 0.2), Vector3(0, 45, 0))
	d.box(Vector3(15.1, 0.12, 0.3), Vector3(0, 8.27, 0.05), tas)
	d.box(Vector3(15.2, 0.16, 0.42), Vector3(0, 8.6, 0.1), tas.lightened(0.05))
	d.box(Vector3(15.2, 0.12, 0.5), Vector3(0, 8.95, 0.14), tugla.darkened(0.15))
	for k in 62:
		d.cyl(0.105, 0.62, Vector3(-7.45 + k * 0.244, 9.06, 0.06), Color("94523c").lerp(Color("6e4234"), r.randf()), Vector3(74, 0, 0), 8)
	# caddeden yan yüzler: tuğla kuşaklar sürer
	for sz: float in [-1.0, 1.0]:
		d.at(Vector3(-HALF - 6.0, 0, z + sz * 7.5), 0.0 if sz > 0.0 else PI)
		for y: float in [1.35, 2.75, 4.15, 5.55, 6.95]:
			for k in 4:
				d.box(Vector3(11.9, 0.05, 0.05), Vector3(0, y + k * 0.085, 0.01), tugla.darkened(r.randf() * 0.18))
		d.box(Vector3(12.2, 0.2, 0.4), Vector3(0, 8.6, 0.1), tas)
		d.box(Vector3(12.2, 0.12, 0.5), Vector3(0, 8.95, 0.14), tugla.darkened(0.15))
	# kasnak ve kubbe
	d.at(Vector3(-(HALF + 6.0), 9.0, z))
	d.cyl(3.05, 0.3, Vector3(0, 0.15, 0), tas, Vector3.ZERO, 32)
	d.cyl(2.85, 2.2, Vector3(0, 1.3, 0), tas.darkened(0.08), Vector3.ZERO, 32)
	for k in 12:
		var a := TAU * k / 12.0
		var b := Vector3(sin(a), 0, cos(a))
		var ya := rad_to_deg(a)
		d.box(Vector3(0.5, 1.25, 0.06), b * 2.84 + Vector3(0, 1.3, 0), Color("16120f"), Vector3(0, ya, 0))
		d.cyl(0.25, 0.06, b * 2.84 + Vector3(0, 1.92, 0), Color("16120f"), Vector3(90, ya, 0), 16)
		var c2 := Vector3(sin(a + TAU / 24.0), 0, cos(a + TAU / 24.0))
		d.cyl(0.13, 2.1, c2 * 2.9 + Vector3(0, 1.3, 0), tas.lightened(0.05), Vector3.ZERO, 10)
		for m in 7:
			var t := PI * (m + 0.5) / 7.0
			var yan := Vector3(cos(a), 0, -sin(a))
			d.box(Vector3(0.16, 0.14, 0.14), b * 2.88 + yan * cos(t) * 0.36 + Vector3(0, 1.95 + sin(t) * 0.36, 0), tugla.darkened(r.randf() * 0.15), Vector3(0, ya, 0))
	d.cyl(3.12, 0.16, Vector3(0, 2.45, 0), tas.lightened(0.05), Vector3.ZERO, 32)
	d.ball(3.0, Vector3(0, 2.45, 0), Color("6d7278"), Vector3(1.0, 0.72, 1.0), 32)
	for k in 16:
		var a := TAU * k / 16.0
		for m in 9:
			var t0 := PI * 0.5 * m / 9.0
			var t1 := PI * 0.5 * (m + 1) / 9.0
			var p0 := Vector3(sin(a) * cos(t0) * 3.02, 2.45 + sin(t0) * 2.18, cos(a) * cos(t0) * 3.02)
			var p1 := Vector3(sin(a) * cos(t1) * 3.02, 2.45 + sin(t1) * 2.18, cos(a) * cos(t1) * 3.02)
			var yat := Vector2(p1.x - p0.x, p1.z - p0.z).length()
			d.box(Vector3(0.07, p0.distance_to(p1) + 0.03, 0.05), (p0 + p1) * 0.5, Color("595e64"), Vector3(-rad_to_deg(atan2(yat, p1.y - p0.y)), rad_to_deg(a), 0))
	d.cyl(0.16, 0.3, Vector3(0, 4.7, 0), Color("6d7278"), Vector3.ZERO, 12)
	d.box(Vector3(0.09, 1.0, 0.09), Vector3(0, 5.3, 0), Color("8a7440"))
	d.box(Vector3(0.09, 0.09, 0.56), Vector3(0, 5.45, 0), Color("8a7440"))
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
