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
const Moloz := preload("res://scripts/level/moloz.gd")
const Kir := preload("res://scripts/level/kir_esya.gd")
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
## Yağma günü (29 Mayıs): caddeyi kesen yıkıntı, kaçarken düşenler, yeniçeri sırası, uzaktaki yangınlar. false: gündelik mahalle
var yagma_gunu := true
var gece := true      # kapı ve kilise meşaleleri yanar


func _init(p_yagma := true, p_gece := true) -> void:
	yagma_gunu = p_yagma
	gece = p_gece


func _ready() -> void:
	_mahalle()
	if yagma_gunu:
		_yagma()
	if in_world:
		world = World1453.build(self, "petrion", [Rect2(-HALF - 16.0, END_Z - 6.0, HALF * 2.0 + 32.0, GATE_Z - END_Z + 9.0)], gece)
	if yagma_gunu:
		_skyline()      # dünya kurulduktan sonra: yangınlar şehrin gerçek evlerinin damında


## Her gün yerinde duranlar: evler, kilise, sur kapısı, kuyu, evlerin arkasındaki bostanlar, gündelik eşya
func _mahalle() -> void:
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
	_esya()
	_arka()


## O günün izleri
func _yagma() -> void:
	_rubble()
	_far_end()
	# Kaçarken düşenler: örtü, devrik sepet
	var d := Dressing.new(3921)
	d.at(Vector3(1.3, 0, -8.8), 0.7)
	d.basket(Vector3.ZERO)
	d.at(Vector3.ZERO)
	d.build(self)
	Kir.yer_bezleri(self, [[Vector3(-1.9, 0, -9.6), 0.5, Vector2(1.2, 0.75), Color("5a5f78")], [Vector3(0.9, 0, -40.6), 1.9, Vector2(1.1, 0.8), Color("59644f")]], 3922)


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
		if aralanir(idx):
			_giris_oy(body, side, z, h, depth)
	if not one_story:
		# Kiremit çatı (iki yana eğimli, kırmızı-kahve); üstünde yürünür
		for k in 2:
			Props.make_solid(Props.box(self, Vector3(depth * 0.56, 0.12, HOUSE_L), Vector3(side * (HALF + depth * (0.27 + k * 0.46)), h + 0.6, z), Color("9a4a32"),
				Vector3(0, 0, (18.0 if k == 0 else -18.0) * side)))
		# Kalkan duvarı: gövdeyle mahya arasındaki üçgen, evin kendi sıvası (uçlardan çatının içi görünüyordu)
		var kd := MeshInstance3D.new()
		kd.name = "Kalkan"
		var pr := PrismMesh.new()
		pr.size = Vector3(depth, 1.06, HOUSE_L - 0.15)
		kd.mesh = pr
		kd.position = Vector3(side * (HALF + depth * 0.5), h + 0.53, z)
		add_child(kd)
		Props.set_pattern(kd, c, "plaster")
	else:
		var dm := Props.box(self, Vector3(depth, 0.2, HOUSE_L), Vector3(side * (HALF + depth * 0.5), h + 0.1, z), Color("a89878"))      # düz dam
		Props.make_solid(dm)
		Props.set_pattern(dm, Color("a39272").lerp(Color("8f8064"), 0.3 * float(i % 3)), "plaster")
		_dam(side, z, h + 0.2, i)
	# Kapı (kapalı, ahşap) ve pencereler
	var dp := Vector3(side * (HALF + 0.02), 1.15, z)
	var door_col := Color("4a6785") if idx == LISTED[0] else Color("5a3e26")
	var door: Node3D = null
	if aralanir(idx):      # kanadı ayrı, menteşesinden döner (cephenin içinde kurulur)
		door = Node3D.new()
		door.name = "Mentese%d" % idx
		add_child(door)
	else:
		door = Props.box(self, Vector3(0.12, 2.3, 1.3), dp, door_col)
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
	if aralanir(idx):
		_kanatli_kapi(d, r, idx, kapi, tas)
	else:
		Cephe.kapi(d, r, 0.0, KANAT.x, KANAT.y, kapi, false, tas)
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


# ---------------------------------------------------------------- aralanan kapılar (içeriden biri bakar)

## Listede olmayan evlerin kapısında yanlış kapıyı çalan oyuncuya içeriden biri bakar (cephe düz bir kutunun üstüne çizilmişti:
## kapı yerine arkadaki tahta oynuyor, kimse görünmüyordu). Gövdede sığ bir giriş oyulur, kanat menteşesinden içeri döner. Evin
## çarpışması dolu kutu kalır: oyuncu içeri giremez, kapı kapalıyken görünüş değişmez.
const KANAT := Vector2(1.32, 2.24)
const GIRIS_DERIN := 1.25
const GIRIS_X := 1.35                                   # giriş menteşenin karşı yanında genişler: içerideki duvarın ardında durur
const KANAT_ACI := 50.0


func aralanir(idx: int) -> bool:
	return idx != FIRE_IDX and not idx in LISTED


## Kapının yerel çerçevesi: +Z caddeye, dibi eşikte, menteşe -X'te
func kapi_cerceve(idx: int) -> Transform3D:
	var p := door_pos(idx)
	var side := -1.0 if idx < ROWS else 1.0
	return Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3(side * HALF, 0.0, p.z))


func _giris_oy(body: StaticBody3D, side: float, z: float, h: float, depth: float) -> void:
	var f := body.transform.affine_inverse() * Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3(side * HALF, 0.0, z))
	var y2 := (HOUSE_L - 0.15) * 0.5
	var x0 := -KANAT.x * 0.5
	var x1 := KANAT.x * 0.5
	var st := SurfaceTool.new()
	for k: Array in [[-y2, y2, 0.0, h, -depth, -GIRIS_DERIN], [-y2, x0, 0.0, h, -GIRIS_DERIN, 0.0], [GIRIS_X, y2, 0.0, h, -GIRIS_DERIN, 0.0],
			[x1, GIRIS_X, 0.0, h, -0.28, 0.0], [x0, x1, KANAT.y, h, -GIRIS_DERIN, 0.0], [x1, GIRIS_X, KANAT.y, h, -GIRIS_DERIN, -0.28]]:
		var a := Vector3(k[0], k[2], k[4])
		var b := Vector3(k[1], k[3], k[5])
		var bm := BoxMesh.new()
		bm.size = b - a
		st.append_from(bm, 0, f * Transform3D(Basis.IDENTITY, (a + b) * 0.5))
	(body.get_child(0) as MeshInstance3D).mesh = st.commit()


## Cephe.kapi kanadı ve arkasındaki karanlık levhayı da cephenin yığınına çizer: çerçeve orada kalır, kanat ayrı yığına gider
class KanatAyir extends Dressing:
	var kanat: Dressing

	func _init(asil: Dressing, k: Dressing) -> void:
		kanat = k
		_frame = asil._frame
		_chunks = asil._chunks
		_direk = asil._direk
		_isler = asil._isler

	func box(size: Vector3, pos: Vector3, color: Color, rot := Vector3.ZERO) -> void:
		if is_equal_approx(size.z, 0.04) and size.y > 2.0:
			return      # karanlık levha
		if size.z <= 0.0501 and pos.z >= 0.049:
			kanat.box(size, pos, color, rot)
		else:
			super.box(size, pos, color, rot)

	func cyl(r: float, h: float, pos: Vector3, color: Color, rot := Vector3.ZERO, seg := 8, top := 1.0) -> void:
		kanat.cyl(r, h, pos, color, rot, seg, top)


func _kanatli_kapi(d: Dressing, r: RandomNumberGenerator, idx: int, renk: Color, tas: Color) -> void:
	var k := Dressing.new(3940 + idx)
	k.at(Vector3(KANAT.x * 0.5, 0.0, -0.03))
	Cephe.kapi(KanatAyir.new(d, k), r, 0.0, KANAT.x, KANAT.y, renk, false, tas)
	for yy: float in [0.24, 0.52, 0.8]:      # içeriden kuşaklar, sürgü tahtası
		k.box(Vector3(KANAT.x * 0.92, 0.12, 0.035), Vector3(0, KANAT.y * yy, 0.01), renk.darkened(0.3))
	d.box(Vector3(GIRIS_X + KANAT.x * 0.5, 0.05, GIRIS_DERIN), Vector3((GIRIS_X - KANAT.x * 0.5) * 0.5, 0.025, -GIRIS_DERIN * 0.5), Color("4a3826"))
	var men: Node3D = null
	for q: Array in doors:
		if q[0] == idx:
			men = q[3]
	men.transform = kapi_cerceve(idx) * Transform3D(Basis.IDENTITY, Vector3(-KANAT.x * 0.5, 0.0, 0.03))
	k.build(men)
	men.set_meta("kapali", men.rotation.y)


## Yanlış kapı çalındı: sürgü çekilir, kapı aralanır, içerideki duvarın ardından başını uzatıp `bakilan`a bakar, korkar, geri
## çekilir; kapı çarpılıp sürgülenir. `kisi`: sahnede duran (gizli) bir Person; iş bitince yine gizlenir. Kapı zaten
## oynuyorsa ya da o kişi başka kapıdaysa false.
func komsu_bakar(idx: int, kisi: Person, bakilan: Node3D) -> bool:
	var men: Node3D = null
	for q: Array in doors:
		if q[0] == idx:
			men = q[3]
	if not aralanir(idx) or men == null or not is_instance_valid(kisi) or men.has_meta("oynuyor") or kisi.has_meta("kapida"):
		return false
	men.set_meta("oynuyor", true)
	kisi.set_meta("kapida", true)
	var kap: float = men.get_meta("kapali")
	var c := global_transform * kapi_cerceve(idx)
	var ardinda := c * Vector3(1.0, 0.05, -0.74)
	var bakar := c * Vector3(0.36, 0.05, -0.52)
	kisi.global_position = ardinda
	kisi.rotation.y = c.basis.get_euler().y
	kisi.look_target = bakilan
	if kisi.rig:
		kisi.rig.mood = "worried"
	kisi.visible = true
	var isik := OmniLight3D.new()      # içerideki kandil: kapı açılınca yüzü aydınlatır
	isik.light_color = Color("ff9c52")
	isik.omni_range = 2.6
	isik.light_energy = 0.0
	isik.shadow_enabled = false
	add_child(isik)
	isik.global_position = c * Vector3(0.05, 1.75, -0.32)
	Audio.sfx_at("surgu", men, -5.0, 1.05)
	var t := men.create_tween()
	t.tween_interval(0.35)
	t.tween_callback(func() -> void: Audio.sfx_at("kapi_ahsap", men, -8.0, 1.06))
	t.tween_property(men, "rotation:y", kap + deg_to_rad(KANAT_ACI), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	t.parallel().tween_property(isik, "light_energy", 0.36, 0.45)      # tek kandil: 0,9'da sıvalı giriş gündüz gibi parlıyordu
	t.parallel().tween_property(kisi, "global_position", bakar, 0.6).set_trans(Tween.TRANS_SINE).set_delay(0.15)
	t.tween_interval(0.75)
	t.tween_callback(func() -> void:      # sancağı, emri görür: irkilir
		if is_instance_valid(kisi) and kisi.rig:
			kisi.rig.mood = "surprised"
			Audio.sfx_at("crowd_gasp", kisi, -13.0, 1.25))
	t.tween_interval(0.3)
	t.tween_property(kisi, "global_position", ardinda, 0.32).set_trans(Tween.TRANS_SINE)
	t.parallel().tween_property(men, "rotation:y", kap, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN).set_delay(0.14)
	t.parallel().tween_property(isik, "light_energy", 0.0, 0.3).set_delay(0.1)
	t.tween_callback(func() -> void:
		Audio.sfx_at("kapi_kapan", men, -5.0, 1.0)
		Vfx.dust(self, c * Vector3(0.0, KANAT.y, 0.12), 0.15)
		isik.queue_free())
	t.tween_interval(0.3)
	t.tween_callback(func() -> void:
		Audio.sfx_at("surgu", men, -5.0, 0.94)
		men.remove_meta("oynuyor")
		if is_instance_valid(kisi):
			kisi.visible = false
			kisi.remove_meta("kapida"))
	return true


## Düz dam (üstünden yürünür, yangın evinin penceresinden de görünür): sıvasının kenarında alçak set, arkada damı bastıran loğ taşı,
## odun, sepet ya da saksılar; cadde yanı ve orta boş (kestirme yolu). Bomboş düz bir levhaydı.
func _dam(side: float, z: float, y: float, i: int) -> void:
	if _cd == null:
		_cd = Dressing.new(3939)
	var d := _cd
	d.at(Vector3(side * (HALF + 3.5), y, z), -side * PI * 0.5)      # +Z caddeye
	var L := HOUSE_L
	var kirec := Color("b0a084")
	for sz: float in [-1.0, 1.0]:
		d.box(Vector3(L, 0.09, 0.24), Vector3(0, 0.045, sz * 3.38), kirec)
		d.box(Vector3(L, 0.05, 0.14), Vector3(0, 0.115, sz * 3.4), kirec.darkened(0.06))
	for sx: float in [-1.0, 1.0]:
		d.box(Vector3(0.12, 0.08, 6.6), Vector3(sx * (L * 0.5 - 0.06), 0.04, 0), kirec.darkened(0.04))
	# loğ taşı: yağmurdan sonra toprak damı bastıran taş silindir, ağaç çatalıyla
	var lx := [-2.6, 2.3, -0.4, 2.7][i % 4] as float
	d.cyl(0.17, 0.78, Vector3(lx, 0.17, -2.2), Color("98907f"), Vector3(0, 0, 90), 16)
	d.cyl(0.022, 0.94, Vector3(lx, 0.17, -2.2), Color("5e422a"), Vector3(0, 0, 90), 8)
	for sx: float in [-0.44, 0.44]:
		d.cyl(0.02, 1.02, Vector3(lx + sx * 0.75, 0.13, -1.72), Color("6e5236"), Vector3(84, 0, 0), 8)
	d.cyl(0.02, 0.76, Vector3(lx, 0.09, -1.23), Color("6e5236"), Vector3(0, 0, 90), 8)
	d.solid(Vector3(0.8, 0.34, 0.34), Vector3(lx, 0.17, -2.2))
	d.at(Vector3(side * (HALF + 6.35), y, z + side * ([1.8, -1.6, 2.4, -1.4][i % 4] as float)), -side * PI * 0.5)
	match i % 4:
		0: d._c_firewood()
		2: d._c_pots()
		_:      # sivri dipli amfora damda kendi başına durmaz: yalnız sepetler
			d.basket(Vector3(-0.3, 0, 0.3))
			d.basket(Vector3(0.35, 0, 0.35))
			d.solid(Vector3(1.2, 0.45, 0.6), Vector3(0.02, 0.22, 0.32))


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
		var yn := Props.box(self, Vector3(1.2, 2.6, 0.18), Vector3(side * (HALF - 0.6), ROOM_Y + 1.3, z + 0.5 + k * 2.2), Color("8a6a4a"))
		Props.make_solid(yn)
		yn.visible = false
	for k in 3:
		var kn := Props.box(self, Vector3(1.0, 0.3, 0.3), Vector3(side * (HALF - 0.5), 1.4 + k * 0.55, z + 1.6), Color("b8a888"))   # konsollar
		Props.make_solid(kn)
		kn.visible = false
	bay.get_child(0).visible = false
	_cumba(side, z + 1.6)
	nav.append(Rect2(side * (HALF - 0.5) - 0.5, z + 1.45, 1.0, 0.3))
	# Cumbadan odaya geçit: gövdede açıklık yerine oda gövdenin dışında kalsın diye cephe kutusu bu evde iki parça
	_oda(side, z, h)
	lower_window = Vector3(side * (HALF + 0.3), ROOM_Y, z - 2.0)
	Props.make_solid(Props.cyl(self, 0.06, 1.2, Vector3(side * (HALF + 0.1), ROOM_Y + 1.1, z - 2.0), Color("5a3e26"), Vector3(90, 0, 0), 6))   # pencere direği


## Yaşlı komşunun odası (bomboş sıva kutuydu): döşeme tahtaları, tavan kirişleri, yatak, sandık, pencere önünde masa ve devrik
## iskemle, duvarda testili raf, yerde kilim. Cumbadan adama, adamdan pencereye giden yol boş.
func _oda(side: float, z: float, h: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3935
	var yer := func(dx: float, y: float, dz: float) -> Vector3: return Vector3(side * (HALF + dx), ROOM_Y + y, z + dz)
	var ag := Color("6e4f35")
	var kl: Array = []
	for k in 25:
		var x := 0.2
		while x < 6.7:
			var l := minf(r.randf_range(1.6, 3.4), 6.8 - x)
			kl.append([Vector3(l - 0.012, 0.04, 0.285), yer.call(x + l * 0.5, 0.002 + r.randf() * 0.005, -3.55 + k * 0.296), ag.darkened(r.randf() * 0.2), Vector3(0, r.randf_range(-0.2, 0.2), 0)])
			x += l
	# Duvarların ağacı: köşe ve ara dikmeler, bel hizasında hatıl, süpürgelik (çıplak gri duvar beton gibi, köşesi bıçak gibi duruyordu)
	var kb := h - ROOM_Y - 0.19
	for q: Array in [[6.72, -3.61], [6.72, 3.61], [6.75, -0.18], [3.3, -3.64], [2.2, 3.64], [5.3, 3.64]]:
		kl.append([Vector3(0.17, kb, 0.17), yer.call(q[0], kb * 0.5, q[1]), ag.darkened(0.46 + r.randf() * 0.12)])
	for y: float in [0.07, 1.04]:
		var en := 0.15 if y < 0.5 else 0.12
		kl.append([Vector3(0.06, en, 7.2), yer.call(6.78, y, 0.0), ag.darkened(0.5)])
		for sz: float in [-1.0, 1.0]:
			kl.append([Vector3(6.5, en, 0.06), yer.call(3.5, y, sz * 3.68), ag.darkened(0.44 + r.randf() * 0.1)])
	for k in 8:      # tavan kirişleri
		kl.append([Vector3(6.6, 0.2, 0.16), yer.call(3.5, h - ROOM_Y - 0.29, -3.3 + k * 0.94), ag.darkened(0.42 + r.randf() * 0.1)])
	# yatak: ayak ucu ve baş ucu tahtası, yan kirişler
	var yt: Vector3 = yer.call(6.2, 0.02, 2.1)
	for sz: float in [-1.0, 1.0]:
		for sx: float in [-1.0, 1.0]:
			kl.append([Vector3(0.08, 1.0 if sz > 0.0 else 0.62, 0.08), yt + Vector3(sx * 0.47, 0.5 if sz > 0.0 else 0.31, sz * 1.0), ag.darkened(0.25)])
			if sz > 0.0:
				kl.append([Vector3(0.05, 0.16, 1.95), yt + Vector3(sx * 0.47, 0.3, 0), ag.darkened(0.15)])
		for q in (3 if sz > 0.0 else 1):
			kl.append([Vector3(0.9, 0.17, 0.035), yt + Vector3(0, 0.36 + q * 0.19, sz * 1.0), ag.darkened(0.1 + 0.05 * q)])
	Kir.dosek(self, Transform3D(Basis(Vector3.UP, PI), yt + Vector3(0, 0.3, 0)), Vector3(0.86, 0.17, 1.86), Color("6b6152"), 3936)
	Mutfak.kati(self, Vector3(1.0, 0.55, 2.1), yt + Vector3(0, 0.27, 0))
	# masa (pencereyle cumba arasında) ve devrik iskemle
	var mt: Vector3 = yer.call(0.62, 0.02, -0.35)
	for q in 3:
		kl.append([Vector3(0.19, 0.045, 1.0), mt + Vector3(-0.2 + q * 0.2, 0.72, 0), ag.lightened(0.06 + r.randf() * 0.06)])
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			kl.append([Vector3(0.065, 0.7, 0.065), mt + Vector3(sx * 0.23, 0.35, sz * 0.42), ag.darkened(0.15)])
		kl.append([Vector3(0.035, 0.08, 0.84), mt + Vector3(sx * 0.23, 0.64, 0), ag.darkened(0.12)])
	Mutfak.kati(self, Vector3(0.6, 0.75, 1.0), mt + Vector3(0, 0.37, 0))
	# devrik üç ayaklı tabure (kareden bakınca düz bir kutu gibi duruyordu): yuvarlak oturak kenarı üstünde, ayaklar yana uzanır
	var tb: Vector3 = yer.call(1.75, 0.2, -0.15)
	var te := Vector3(0.88, 0, 0.47).normalized()
	var ty := te.cross(Vector3.UP)
	var ta: Array = [[tb, tb + te * 0.05, 0.175, 1, ag]]
	for q in 3:
		var a := -PI * 0.5 + q * TAU / 3.0
		var yn := Vector3.UP * sin(a) + ty * cos(a)
		ta.append([tb + te * 0.04 + yn * 0.1, tb + te * 0.42 + yn * 0.165, 0.02, 1, ag.darkened(0.18)])
	Mutfak.direkler(self, ta, ag, 11)
	# yan duvarda iki gözlü raf
	for y: float in [1.25, 1.72]:
		kl.append([Vector3(1.7, 0.04, 0.24), yer.call(3.6, y, 3.57), ag.darkened(0.08)])
		for sx: float in [-0.7, 0.7]:
			kl.append([Vector3(0.05, 0.2, 0.05), yer.call(3.6 + sx, y - 0.12, 3.66), ag.darkened(0.3)])
			kl.append([Vector3(0.045, 0.045, 0.24), yer.call(3.6 + sx, y - 0.1, 3.57), ag.darkened(0.3), Vector3(-42, 0, 0)])
	Mutfak.kalaslar(self, kl)
	for e: Array in [["esya_testi", 3.05, 1.27, 3.56, Vector3(0.2, 0.3, 0.2), 30.0], ["esya_toprak_comlek", 3.5, 1.27, 3.56, Vector3(0.2, 0.22, 0.2), 80.0], ["esya_testi", 4.1, 1.74, 3.56, Vector3(0.18, 0.27, 0.18), 200.0], ["esya_corba_kasesi", 3.4, 1.74, 3.56, Vector3(0.18, 0.09, 0.18), 0.0],
			["esya_testi", 0.6, 0.765, -0.02, Vector3(0.17, 0.25, 0.17), 120.0], ["esya_corba_kasesi", 0.55, 0.765, -0.42, Vector3(0.19, 0.09, 0.19), 0.0]]:
		Mutfak.esya(self, e[0], yer.call(e[1], e[2], e[3]), e[4], e[5])
	Mutfak.sandik(self, yer.call(6.42, 0.0, 0.45), Vector3(0.95, 0.52, 0.5), 90.0, Color(0.62, 0.5, 0.4))
	Kir.yer_bezleri(self, [[yer.call(3.3, 0.02, 0.75), 0.25, Vector2(2.3, 1.5), Color("5c2f2a")]], 3937)
	Kir.dip_golgesi(self, [[yer.call(6.42, 0.034, 0.45), 0.95, 1.4, 0.0], [yer.call(6.2, 0.034, 2.1), 1.5, 2.6, 0.0], [yer.call(0.62, 0.034, -0.35), 0.95, 1.5, 0.0], [yer.call(1.9, 0.034, -0.07), 0.75, 0.6, 0.5]])
	Kir.sayfalar(self, [[yer.call(0.66, 0.76, -0.62), 0.3], [yer.call(1.5, 0.025, -0.95), 1.4], [yer.call(2.2, 0.025, -0.6), 2.6]], 3938)


## Odayı saran yangın: köşede çöken tavan (kiriş, moloz, köz), duvar boyunca ve kirişlerde alev, duvarlarda ve cephede kurum.
## Kurum, çöken kirişler ve moloz yangından sonra da kalır; alevler n ile silinir.
func _oda_yangini(n: Node3D, side: float, z: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3939
	var ic := -side
	var yer := func(dx: float, y: float, dz: float) -> Vector3: return Vector3(side * (HALF + dx), ROOM_Y + y, z + dz)
	var ko := Color("241d19")
	var kl: Array = []
	# Çöken iki kiriş: dibi molozda, üst ucu duvara dayalı (V biçiminde havaya kalkmış, tavana değmeden duruyorlardı)
	for q: Array in [[yer.call(5.0, 0.22, -3.2), yer.call(6.7, 2.12, -1.95)], [yer.call(4.6, 0.1, -2.6), yer.call(6.45, 1.0, -3.58)]]:
		var u: Vector3 = (q[1] as Vector3) - (q[0] as Vector3)
		var bx := u.normalized()
		var bz := bx.cross(Vector3.UP).normalized()
		kl.append([Vector3(u.length(), 0.17, 0.15), ((q[0] as Vector3) + (q[1] as Vector3)) * 0.5, ko.lightened(r.randf() * 0.06), Basis(bx, bz.cross(bx), bz).get_euler() * (180.0 / PI)])
	for k: Array in [[1.6, 5.4, 0.2, -3.2, Vector3(0, 12, 4)], [1.3, 5.7, 0.32, -2.6, Vector3(0, -48, -7)], [1.1, 4.9, 0.14, -2.9, Vector3(0, 70, 2)]]:
		kl.append([Vector3(k[0], 0.17, 0.15), yer.call(k[1], k[2], k[3]), ko.lightened(r.randf() * 0.06), k[4]])
	kl.append([Vector3(0.34, 0.17, 1.36), yer.call(0.06, 1.78, -2.0), ko, Vector3.ZERO])      # pencerenin yanık üst kirişi: alev buradan yükselir
	Mutfak.kalaslar(self, kl)
	var ty: Vector3 = yer.call(5.8, 0.0, -2.9)
	Kir.tumsekler(self, [[ty, Vector2(1.35, 0.95), 0.34, 0.2, Color("4b4038")]], 3940)
	var ser: Array = []
	for k in 60:
		var a := r.randf() * TAU
		var u := sqrt(r.randf()) * 1.5
		var p := ty + Vector3(cos(a) * u * 1.35, 0, sin(a) * u * 0.95)
		if p.z > z - 3.6 and absf(p.x) < HALF + 6.7:
			ser.append([p + Vector3(0, Kir.tumsek_h(u) * 0.34 + 0.03, 0), r.randf_range(0.06, 0.2), k % 4 != 0])
	Moloz.serp(self, ser, r, "Tavan_Yikinti")
	# Köşeyi baştan başa saran tek yangın (duvar dibinde beş ayrı öbekti): dipten duvara tırmanır, kirişlere ve tavana sarar
	var ates: Array = [[yer.call(5.9, 0.26, -2.9), 0.8, 2.2], [yer.call(6.5, 0.04, -2.0), 0.5, 1.7], [yer.call(6.52, 0.03, -1.15), 0.5, 1.6], [yer.call(6.56, 0.03, -0.45), 0.3, 0.8],
		[yer.call(4.85, 0.06, -3.45), 0.48, 1.7], [yer.call(3.95, 0.03, -3.5), 0.46, 1.45], [yer.call(3.2, 0.03, -3.52), 0.28, 0.75],
		[yer.call(6.66, 1.05, -2.45), 0.34, 1.15], [yer.call(6.66, 0.95, -1.55), 0.27, 0.95], [yer.call(5.35, 1.0, -3.6), 0.34, 1.15], [yer.call(4.4, 0.85, -3.6), 0.25, 0.9]]
	Kir.yangin_coklu(n, ates + _kiris_alevi(kl))
	# Köşede alev duvardan tavana kesintisiz çıkar; kirişlerde alttan yalar (kiriş altı 2,56 m: 2,2 m'de boşlukta duruyordu)
	var tavan: Array = [[yer.call(6.55, 1.55, -3.0), 0.42, 1.35], [yer.call(6.62, 1.6, -2.1), 0.34, 1.2], [yer.call(5.85, 1.6, -3.5), 0.36, 1.25], [yer.call(5.0, 1.65, -3.58), 0.27, 1.0]]
	for q: Array in [[5.6, -3.3, 0.32], [4.9, -3.3, 0.26], [4.15, -3.3, 0.2], [5.85, -2.36, 0.3], [5.1, -2.36, 0.22], [6.2, -1.42, 0.2]]:      # tavan kirişleri boyunca
		tavan.append([yer.call(q[0], 2.47, q[1]), q[2], float(q[2]) * 1.35])
	Kir.yangin_coklu(n, tavan)
	for a: Array in [ates[0], ates[2], ates[5]]:
		Flame.glow(n, (a[0] as Vector3) + Vector3(0, float(a[2]) * 0.35, 0), 1.1, 0.28, Color("ffd890"), Color("ff7a20"))      # büyük hale duvarı kesip keskin üçgen bırakıyordu
	# Yananlar: duvara dayalı ve yerde kömürleşmiş tahtalar, diplerinde kor
	var yk: Array = []
	for q: Array in [[Vector3(6.6, 0, -1.45), Vector3(6.74, 1.25, -1.3)], [Vector3(6.55, 0, -1.0), Vector3(6.74, 0.95, -1.12)], [Vector3(6.2, 0.05, -0.75), Vector3(6.7, 0.07, -1.75)], [Vector3(6.15, 0.1, -1.6), Vector3(6.68, 0.05, -0.6)],
			[Vector3(4.25, 0, -3.4), Vector3(4.1, 1.15, -3.64)], [Vector3(3.75, 0, -3.42), Vector3(3.85, 0.85, -3.64)], [Vector3(3.2, 0.05, -3.3), Vector3(4.3, 0.06, -3.55)], [Vector3(4.5, 0.05, -3.1), Vector3(5.3, 0.12, -3.5)]]:
		var a: Vector3 = yer.call(q[0].x, q[0].y + 0.03, q[0].z)
		var b: Vector3 = yer.call(q[1].x, q[1].y + 0.03, q[1].z)
		var by := (b - a).normalized()
		var bz := by.cross(Vector3.RIGHT if absf(by.x) < 0.8 else Vector3.UP).normalized()
		yk.append([Transform3D(Basis(by * a.distance_to(b), bz * 0.04, by.cross(bz) * 0.16), (a + b) * 0.5), ko.lightened(r.randf() * 0.05)])
	Mutfak.kalaslar(self, yk)
	for q: Array in [[6.42, -1.2, 0.26], [3.95, -3.32, 0.24]]:
		var kk := Node3D.new()
		kk.position = yer.call(q[0], 0.0, q[1])
		n.add_child(kk)
		Mutfak.koz_yatagi(kk, 0.03, q[2], 41 + int(q[0]))
	var ky := Node3D.new()
	ky.position = ty
	n.add_child(ky)
	Mutfak.koz_yatagi(ky, 0.3, 0.45, 39)
	# Sıcak ışık yalnız ateşin çevresinde: oda soğuk ve loş kalır (bütün oda tek ton patlak pembeydi)
	var l := OmniLight3D.new()
	l.light_color = Color("ffa566")
	l.light_energy = 2.3
	l.set_meta("base", 2.3)
	l.omni_range = 4.6
	l.omni_attenuation = 1.5
	l.position = yer.call(5.3, 0.9, -2.45)
	n.add_child(l)
	lights.append(l)
	Vfx.smolder(n, yer.call(5.2, 1.7, -2.4), 0.8, true, true)
	_duman_ortusu(n, side, z, ty)
	# Kurum: içeride duvarların üstü ve köşe; dışarıda pencerenin, cumbanın, kapının üstü
	var ust: Array = []
	var dil: Array = []
	for q: Array in [[yer.call(6.78, 2.2, 0), ic * PI * 0.5, 7.4], [yer.call(3.5, 2.2, -3.68), 0.0, 6.6], [yer.call(3.5, 2.2, 3.68), PI, 6.6], [yer.call(0.22, 2.75, 0), side * PI * 0.5, 7.4]]:
		var b := Basis(Vector3.UP, float(q[1]))
		for k in 4:
			ust.append(Transform3D(b * Basis.from_scale(Vector3(float(q[2]) * 0.25, 1.9, 1)), (q[0] as Vector3) + b * Vector3((k - 1.5) * float(q[2]) * 0.25, 0, 0)))
	for q: Array in [[yer.call(6.77, 1.5, -2.6), ic * PI * 0.5, 2.2, 2.9], [yer.call(5.6, 1.5, -3.67), 0.0, 2.4, 2.9], [yer.call(6.77, 1.2, -1.2), ic * PI * 0.5, 1.5, 2.3], [yer.call(3.9, 1.2, -3.67), 0.0, 1.4, 2.2],
			[yer.call(-0.06, 2.35, -2.0), ic * PI * 0.5, 1.7, 1.9], [yer.call(-0.06, 0.15, 0.0), ic * PI * 0.5, 1.9, 1.9], [yer.call(-0.06, 2.9, 3.05), ic * PI * 0.5, 1.1, 1.7]]:
		dil.append(Transform3D(Basis(Vector3.UP, float(q[1])) * Basis.from_scale(Vector3(q[2], q[3], 1)), q[0]))
	# Duvarlarda ve döşemede is örtüsü: alevden uzaklaştıkça koyu ve soğuk, ateşin çevresinde ılık; tavandan inen akıntılar,
	# yer yer lekeler (oda baştan başa tek ton kırmızı-kahveydi)
	var ish := Shader.new()
	ish.code = """
shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, blend_mix;
uniform vec3 ates;
uniform float taban;
uniform float yer;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float n2(vec2 p) { vec2 i = floor(p); vec2 f = fract(p); vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), u.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), u.x), u.y); }
float fb(vec2 p) { return n2(p) * 0.55 + n2(p * 2.1 + 3.7) * 0.3 + n2(p * 4.3 + 9.1) * 0.15; }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float d = length((wp - ates) * vec3(1.0, 0.75, 1.0));
	vec2 p = mix(vec2(wp.x + wp.z, wp.y), wp.xz, yer);
	float n = fb(p * 1.25);
	float uzak = smoothstep(1.5, 4.7, d + (n - 0.5) * 1.3);
	float yuk = clamp((wp.y - taban) / 2.75, 0.0, 1.0);
	float ak = fb(vec2(p.x * 4.6, p.y * 0.55));
	float is = smoothstep(0.36, 0.98, yuk + (ak - 0.5) * 0.62 + (n - 0.5) * 0.3) * (1.0 - yer);
	float leke = smoothstep(0.54, 0.74, fb(p * 0.9 + 17.0)) * 0.42;
	float dip = smoothstep(0.16, 0.0, yuk) * 0.3 * (1.0 - yer);
	float a = mix(0.20, 0.76, uzak);
	a = 1.0 - (1.0 - a) * (1.0 - leke) * (1.0 - is * 0.9) * (1.0 - dip);
	a = mix(a, mix(0.0, 0.66, uzak) + leke * 0.4, yer);
	ALBEDO = mix(vec3(0.045, 0.022, 0.013), vec3(0.021, 0.025, 0.036), uzak) * (0.75 + 0.5 * n);
	ALPHA = clamp(a, 0.0, 0.95);
}
"""
	var im := ShaderMaterial.new()
	im.shader = ish
	im.set_shader_parameter("ates", yer.call(6.0, 0.7, -2.8))
	im.set_shader_parameter("taban", ROOM_Y)
	im.set_shader_parameter("yer", 0.0)
	im.render_priority = -1
	var dm: ShaderMaterial = im.duplicate()
	dm.set_shader_parameter("yer", 1.0)
	var dq := QuadMesh.new()
	var dmi := Scenery.scatter(self, dq, [Transform3D(Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(6.6, 7.4, 1)), yer.call(3.5, 0.031, 0))], [], dm)
	dmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	dmi.set_meta("no_walk", true)
	dmi.set_meta("no_bake", true)
	var ix: Array = []
	for q: Array in [[yer.call(6.79, 1.46, 0), ic * PI * 0.5, 7.4], [yer.call(3.5, 1.46, -3.69), 0.0, 6.6], [yer.call(3.5, 1.46, 3.69), PI, 6.6]]:
		ix.append(Transform3D(Basis(Vector3.UP, float(q[1])) * Basis.from_scale(Vector3(float(q[2]), 2.94, 1)), q[0]))
	var imi := Scenery.scatter(self, QuadMesh.new(), ix, [], im)
	imi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	imi.set_meta("no_walk", true)
	imi.set_meta("no_bake", true)
	# Duvarın geri kalanında yumuşak is perdesi: tavandan tabana solar (üstteki koyu bant düz bir çizgiyle bitiyordu)
	var perde: Array = []
	for t: Transform3D in ust.slice(0, 12):
		perde.append(Transform3D(t.basis * Basis.from_scale(Vector3(1.0, 1.5, 1.0)), t.origin - Vector3(0, 0.62, 0) + t.basis.z.normalized() * 0.008))
	Cephe.is_lekeleri(self, "is_ust", perde, 0.55)
	Cephe.is_lekeleri(self, "is_ust", ust, 0.9)
	Cephe.is_lekeleri(self, "is_dil", dil, 0.9)


## Çöken iki kirişin alt yarısında, kirişin üstüne oturan küçük alevler
func _kiris_alevi(kl: Array) -> Array:
	var o: Array = []
	for i in 2:
		var b := Basis.from_euler((kl[i][3] as Vector3) * (PI / 180.0))
		var u := b.x * (-1.0 if b.x.y > 0.0 else 1.0)      # alçak uca doğru
		var boy: float = (kl[i][0] as Vector3).x
		for q: Array in [[0.24, 0.17, 0.5], [0.06, 0.13, 0.36], [-0.1, 0.1, 0.24]]:
			o.append([(kl[i][1] as Vector3) + u * boy * float(q[0]) + Vector3(0, 0.04, 0), q[1], q[2]])
	return o


## Odanın üst yarısını dolduran kalın duman. Üç ince yatay yaprak oyuncunun gözünden hiç görünmüyordu: Tolga "göremiyorum" derken
## oda apaçıktı. Artık bakış ışınının dumanın içinde kaldığı yol hesaplanır (yatak_model.gd HUZME gibi; örnekleme kumu yok): ayakta
## göz gözü görmez, eğilince (göz 0,9 m) dalgalı alt yüzünün altından döşeme, adam ve ateş görünür. Yalnız oyuncu odadayken çizilir.
const DUMAN := """shader_type spatial;
render_mode unshaded, blend_mix, cull_front, depth_draw_never, depth_test_disabled, shadows_disabled, fog_disabled;
uniform sampler2D derinlik : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D gur : filter_linear_mipmap, repeat_enable;
uniform vec3 kutu_a;
uniform vec3 kutu_b;
uniform vec3 ates;
uniform float alt;
varying vec3 dn;
void vertex() { dn = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
float birik(float y, float a, float b) {      // a'da başlayıp b'de tam yoğunluğa varan dumanın y'ye kadar toplamı
	float u = clamp(y, a, b) - a;
	return u * u / (2.0 * (b - a)) + max(y - b, 0.0);
}
float h3(vec3 p) { p = fract(p * vec3(0.1031, 0.1030, 0.0973)); p += dot(p, p.yxz + 33.33); return fract((p.x + p.y) * p.z); }
void fragment() {
	vec3 g = INV_VIEW_MATRIX[3].xyz;
	vec3 v = normalize(dn - g);
	vec4 d = INV_PROJECTION_MATRIX * vec4(vec3(SCREEN_UV, texture(derinlik, SCREEN_UV).x) * 2.0 - 1.0, 1.0);
	vec3 t1 = (kutu_a - g) / v;
	vec3 t2 = (kutu_b - g) / v;
	vec3 lo = min(t1, t2);
	vec3 hi = max(t1, t2);
	float ta = max(max(lo.x, lo.y), max(lo.z, 0.0));
	float tb = min(min(hi.x, hi.y), min(hi.z, length(d.xyz / d.w)));
	float L = max(tb - ta, 0.0);
	float vy = abs(v.y) < 0.001 ? 0.001 : v.y;
	// dumanın alt yüzü: ağır ağır dalgalanır, sarkar
	float tc = clamp((alt - g.y) / vy, ta, max(tb, ta));
	vec2 k = (g + v * tc).xz;
	float dal = texture(gur, k * 0.17 + TIME * vec2(0.012, -0.008)).g * 0.65 + texture(gur, k * 0.43 - TIME * vec2(0.021, 0.013)).r * 0.35;
	float a = alt + (dal - 0.5) * 0.7;
	float b = a + 0.45;
	float ya = g.y + v.y * ta;
	float yb = g.y + v.y * tb;
	float yol = abs(yb - ya) > 0.02 ? (birik(yb, a, b) - birik(ya, a, b)) / (yb - ya) * L : clamp((0.5 * (ya + yb) - a) / (b - a), 0.0, 1.0) * L;
	float s0 = ya > a ? ta : tc;
	float s1 = yb > a ? tb : tc;
	// içindeki kıvrımlar
	float kat = 0.0;
	for (int i = 0; i < 4; i++) {
		vec3 p = g + v * mix(s0, s1, (float(i) + 0.5) * 0.25);
		kat += texture(gur, p.xz * 0.21 + p.y * vec2(0.33, -0.24) + TIME * vec2(-0.022, 0.016) * (1.0 + 0.3 * float(i))).b * 0.25;
	}
	kat = smoothstep(0.30, 0.70, kat);
	float gec = 1.0 - exp(-yol * mix(0.75, 1.55, kat));
	// ateş dumanı içinden aydınlatır; aradaki duman ışığı yutar
	float tf = clamp(dot(ates - g, v), min(s0, s1), max(s0, s1));
	vec3 u = g + v * tf - ates;
	float isik = exp(-0.16 * abs(tf - s0)) / (1.0 + dot(u, u) * 0.62) * (0.62 + 0.6 * kat) * (0.93 + 0.07 * sin(TIME * 7.3) * sin(TIME * 4.1 + 1.7));
	vec3 c = mix(vec3(0.032, 0.027, 0.025), vec3(0.062, 0.052, 0.047), kat) + vec3(0.58, 0.205, 0.055) * isik;
	ALBEDO = max(c + (h3(vec3(FRAGCOORD.xy, 1.0)) - 0.5) / 512.0, vec3(0.0));
	ALPHA = clamp(gec, 0.0, 1.0);
}
"""

var _duman_h: MeshInstance3D = null

func _duman_ortusu(n: Node3D, side: float, z: float, ates: Vector3) -> void:
	var a := Vector3(minf(side * (HALF + 0.2), side * (HALF + 6.86)), ROOM_Y, z - 3.74)
	var b := Vector3(maxf(side * (HALF + 0.2), side * (HALF + 6.86)), ROOM_Y + 3.0, z + 3.74)
	var sh := Shader.new()
	sh.code = DUMAN
	var m := ShaderMaterial.new()
	m.shader = sh
	m.render_priority = 20      # alevlerin önünde: duman onların üstünü örter
	m.set_shader_parameter("gur", load("res://assets/textures/zemin_gurultu.png"))
	m.set_shader_parameter("kutu_a", a)
	m.set_shader_parameter("kutu_b", b)
	m.set_shader_parameter("ates", ates + Vector3(0, 1.0, 0))
	m.set_shader_parameter("alt", ROOM_Y + 1.16)
	var bm := BoxMesh.new()
	bm.size = b - a
	_duman_h = MeshInstance3D.new()
	_duman_h.name = "Duman"
	_duman_h.mesh = bm
	_duman_h.material_override = m
	_duman_h.position = (a + b) * 0.5
	_duman_h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_duman_h.visible = false
	_duman_h.set_meta("no_bake", true)
	_duman_h.set_meta("no_walk", true)
	n.add_child(_duman_h)


## Cumbanın görünüşü (gövdeler aynı kalır): dikmeli, kalas kaplı yan yüzler, döşeme kalasları ve kirişleri, eliböğründeler,
## taş konsollar, kiremitli saçak (üç düz levha ve bir kapaktı)
func _cumba(side: float, z: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3934
	var ag := Color("7a5a3c")
	var kl: Array = []
	var x0 := side * HALF
	var ic := -side      # caddeye doğru
	for k in 9:      # döşeme
		kl.append([Vector3(1.28, 0.06, 0.25), Vector3(x0 + ic * 0.62, ROOM_Y - 0.035, z - 1.06 + k * 0.265), ag.darkened(r.randf() * 0.2)])
	for k in 4:      # döşeme kirişleri
		kl.append([Vector3(1.5, 0.15, 0.12), Vector3(x0 + ic * 0.6, ROOM_Y - 0.14, z - 0.96 + k * 0.64), ag.darkened(0.25)])
	kl.append([Vector3(0.14, 0.17, 2.5), Vector3(x0 + ic * 1.14, ROOM_Y - 0.13, z), ag.darkened(0.2)])
	for sz: float in [-1.0, 1.0]:
		var zz := z + sz * 1.1
		for q: float in [0.08, 1.14]:      # dikmeler
			kl.append([Vector3(0.13, 2.62, 0.15), Vector3(x0 + ic * q, ROOM_Y + 1.3, zz), ag.darkened(0.18)])
		for y: float in [0.1, 1.02, 2.5]:      # kuşaklar
			kl.append([Vector3(1.1, 0.12, 0.17), Vector3(x0 + ic * 0.62, ROOM_Y + y, zz), ag.darkened(0.12)])
		for k in 5:      # kaplama
			kl.append([Vector3(0.195, 2.5 - 0.02 * (k % 2), 0.05), Vector3(x0 + ic * (0.22 + k * 0.2), ROOM_Y + 1.28, zz + sz * 0.02), ag.lightened(0.04 + r.randf() * 0.1)])
	kl.append([Vector3(0.14, 0.18, 2.5), Vector3(x0 + ic * 1.14, ROOM_Y + 2.62, z), ag.darkened(0.15)])
	for k in 6:      # saçak mertekleri
		kl.append([Vector3(1.75, 0.09, 0.09), Vector3(x0 + ic * 0.78, ROOM_Y + 2.86, z - 1.2 + k * 0.48), ag.darkened(0.1 + r.randf() * 0.15), Vector3(0, 0, -ic * 15.0)])
	kl.append([Vector3(1.7, 0.035, 2.75), Vector3(x0 + ic * 0.78, ROOM_Y + 2.92, z), ag.darkened(0.3), Vector3(0, 0, -ic * 15.0)])
	Mutfak.kalaslar(self, kl)
	Mutfak.direkler(self, [[Vector3(x0 - ic * 0.05, 1.75, z - 0.95), Vector3(x0 + ic * 1.1, ROOM_Y - 0.2, z - 0.95), 0.06], [Vector3(x0 - ic * 0.05, 1.75, z + 0.95), Vector3(x0 + ic * 1.1, ROOM_Y - 0.2, z + 0.95), 0.06]], ag.darkened(0.15), 34)
	var ks: Array = []
	for k in 3:
		ks.append([Vector3(x0 + ic * 0.5, 1.25 + k * 0.55, z), Vector3(1.0, 0.3, 0.32), 0.0, Color("a89a80").darkened(0.06 * k)])
	Moloz.blok(self, ks, "Konsol")
	var b := Basis.from_euler(Vector3(0, 0, deg_to_rad(-ic * 15.0)))
	var kx: Array = []
	var kc: Array = []
	for k in 13:
		kx.append(Transform3D(b * Basis(Vector3(0, 0, 1), PI * 0.5), Vector3(x0 + ic * 0.78, ROOM_Y + 2.95, z - 1.3 + k * 0.217)))
		kc.append(Color("a0523a").lerp(Color("7e4432"), r.randf()))
	var c := CylinderMesh.new()
	c.top_radius = 0.085
	c.bottom_radius = 0.1
	c.height = 1.72
	c.radial_segments = 8
	c.rings = 1
	Scenery.scatter(self, c, kx, kc, Dressing._material()).set_meta("no_walk", true)


## Yanan ev: damdan, cumba ağzından, ön pencereden ve kapıdan taşan alev kümeleri, köz yağmuru, koyu duman. Döner: kök (silinir)
func yangin() -> Node3D:
	var n := Node3D.new()
	n.name = "Yangin"
	add_child(n)
	var fx := FIRE_HOUSE.x
	var fz := FIRE_HOUSE.z
	var ic := -signf(fx)
	for a: Array in [[Vector3(fx - ic * 1.6, 7.0, fz - 2.5), 0.85, 1.9], [Vector3(fx - ic * 3.2, 7.35, fz - 0.4), 1.05, 2.5], [Vector3(fx - ic * 1.9, 7.05, fz + 2.2), 0.8, 1.7],
			[Vector3(fx + ic * 0.04, ROOM_Y + 1.8, fz - 2.0), 0.38, 1.0], [Vector3(fx + ic * 0.12, 0.05, fz), 0.46, 1.5], [Vector3(fx + ic * 0.3, 0.02, fz + 0.75), 0.24, 0.6]]:
		var o := Node3D.new()
		o.position = a[0]
		n.add_child(o)
		Kir.yangin(o, 0.0, a[1], a[2])
		Flame.glow(o, Vector3(0, float(a[2]) * 0.4, 0), float(a[2]) * 2.3, 0.3, Color("ffd890"), Color("ff7a20"))
	for a: Array in [[Vector3(fx + ic * 1.2, 7.6, fz), 3.2, 15.0], [Vector3(fx + ic * 0.9, 1.3, fz), 2.0, 7.0]]:
		var l := OmniLight3D.new()
		l.light_color = Color("ff8a3a")
		l.light_energy = a[1]
		l.set_meta("base", a[1])
		l.omni_range = a[2]
		l.position = a[0]
		n.add_child(l)
		lights.append(l)
		_dis_yangin.append([l, float(a[1])])
	_oda_yangini(n, signf(fx), fz)
	n.tree_exiting.connect(func() -> void:
		for c in n.get_children():
			lights.erase(c))
	Vfx.smolder(n, Vector3(fx - ic * 2.4, 8.4, fz), 2.4, true, true)
	Vfx.smolder(n, Vector3(fx + ic * 0.1, ROOM_Y + 2.2, fz - 2.0), 0.7, true, true)
	return n


## Oyuncu yanan odadayken dışarıdaki yangının (gölgesiz) ışıkları içeri sızmasın; sokağa dönünce geri gelir
var _dis_yangin: Array = []
func oda_isigi(icerde: bool) -> void:
	if is_instance_valid(_duman_h):
		_duman_h.visible = icerde
	for q: Array in _dis_yangin:
		if is_instance_valid(q[0]):
			(q[0] as OmniLight3D).set_meta("base", float(q[1]) * (0.07 if icerde else 1.0))


func _church() -> void:
	var z := CHURCH_Z
	# Gövde: ön yüzün ardında sığ bir narteks boşluğu (2,4 m; kırılan kanatlar oraya açılır, dolu duvarın içine giriyorlardı)
	for q: Array in [[Vector3(9.3, 9.0, 15.0), Vector3(-7.35, 4.5, 0)], [Vector3(2.7, 5.1, 15.0), Vector3(-1.35, 6.45, 0)],
			[Vector3(2.7, 3.9, 5.0), Vector3(-1.35, 1.95, -5.0)], [Vector3(2.7, 3.9, 5.0), Vector3(-1.35, 1.95, 5.0)],
			[Vector3(0.3, 3.9, 1.25), Vector3(-0.15, 1.95, -1.875)], [Vector3(0.3, 3.9, 1.25), Vector3(-0.15, 1.95, 1.875)], [Vector3(0.3, 0.7, 2.5), Vector3(-0.15, 3.55, 0)]]:
		Props.set_pattern(Props.solid(self, q[0], Vector3(-HALF, 0, z) + (q[1] as Vector3), Color.WHITE), Color("a8998a"), "ashlar")
	_narteks(z)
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
	if gece:
		lights.append(Night.torch(self, Vector3(-(HALF - 0.4), 0.0, z - 2.4), 2.2))


## Kapının ardı: taş döşeli sığ narteks, içeriye giden kapı, iki ikona, yanan mumlar. Dış kapı kapalıyken görünmez (kurulu durur).
var _ic: Node3D
var _ic_isik: OmniLight3D


func _narteks(z: float) -> void:
	_ic = Node3D.new()
	_ic.name = "Narteks"
	_ic.position = Vector3(-HALF - 2.7, 0.0, z)
	_ic.rotation.y = PI * 0.5      # yerel +z caddeye, x cadde boyunca
	add_child(_ic)
	var r := RandomNumberGenerator.new()
	r.seed = 4647
	var d := Dressing.new(4647)
	for i in 6:
		for k in 3:
			d.box(Vector3(0.815, 0.05, 0.785), Vector3(-2.08 + i * 0.83, 0.02, 0.4 + k * 0.8), Color("8d8474").darkened(r.randf() * 0.22))
	Cephe.kapi(d, r, 0.0, 1.5, 2.6, Color("4a3424"), false, Cephe.TAS)
	for y: float in [1.35, 2.95]:
		Cephe.kusak(d, r, -2.45, -1.05, y, 2)
		Cephe.kusak(d, r, 1.05, 2.45, y, 2)
	for k in 6:      # tavan kirişleri
		d.box(Vector3(0.16, 0.18, 2.4), Vector3(-2.1 + k * 0.84, 3.8, 1.2), Color("4a3626").darkened(r.randf() * 0.2))
	d.build(_ic)
	var Aya := preload("res://scripts/level/ayasofya_model.gd")
	var g := Aya.Ag.new()
	for sx: float in [-1.0, 1.0]:
		var ik := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(sx * 1.78, 2.0, 0.05))
		g.kutu("pirinc", ik, Vector3(0.62, 0.04, 0.82), 0.01, 0.5, Color("c39431"))
		g.dort("ikona", ik * Vector3(-0.26, 0.0215, 0.36), ik.basis * Vector3(0.52, 0, 0), ik.basis * Vector3(0, 0, -0.72), Rect2(0.202, 0.99, 0.196, -0.98))
	g.kur(_ic, "Ikona", 40.0)
	for sx: float in [-1.0, 1.0]:
		Aya.mumluk(_ic, Vector3(sx * 1.78, 0.04, 0.62), 8, 40 + int(sx))
		Mutfak.kati(_ic, Vector3(0.8, 1.2, 0.8), Vector3(sx * 1.78, 0.6, 0.62))
	_ic_isik = OmniLight3D.new()
	_ic_isik.position = Vector3(0.0, 1.75, 1.0)
	_ic_isik.light_color = Color("ffc07a")
	_ic_isik.light_energy = 1.1
	_ic_isik.set_meta("base", 1.1)
	_ic_isik.omni_range = 3.6
	_ic.add_child(_ic_isik)
	lights.append(_ic_isik)
	_ic.visible = false


## Nöbet gecesi: kapı dayandıysa kanat bir karış aralık durur, içerideki mumlar görünür
func kapi_arala(der := 15.0) -> void:
	if absf(church_r.rotation.y) > 0.02:
		return
	_ic.visible = true
	church_r.rotation.y = deg_to_rad(der)


## Bizans mahalle kilisesinin işçiliği: taş-tuğla almaşık duvar, gömme payeler, kademeli kemerler, dar pencereler, testere dişi
## saçak, pencereli kasnak ve kurşun kubbe (ASCI 44: düz turuncu tuğla kutusuydu)
func _kilise_cephe(z: float) -> void:
	var d := Dressing.new(4646)
	var r := RandomNumberGenerator.new()
	r.seed = 4646
	d.at(Vector3(-HALF, 0, z), PI * 0.5)
	Cephe.kilise(d, r, 15.0, 9.0, 2.5, 3.2, Cephe.TAS, true)
	# caddeden yan yüzler: tuğla kuşaklar sürer
	for sz: float in [-1.0, 1.0]:
		d.at(Vector3(-HALF - 6.0, 0, z + sz * 7.5), 0.0 if sz > 0.0 else PI)
		for y: float in [1.35, 2.75, 4.15, 5.55, 6.95]:
			Cephe.kusak(d, r, -5.95, 5.95, y, 4)
		d.box(Vector3(12.2, 0.2, 0.4), Vector3(0, 8.6, 0.1), Cephe.TAS)
		d.box(Vector3(12.2, 0.12, 0.5), Vector3(0, 8.95, 0.14), Cephe.TUGLA.darkened(0.15))
	# Arka (doğu) yüz: yuvarlak apsis, üç dar pencere, kuşaklar, saçak (15 × 9 m düz taştı)
	var ax := -HALF - 12.0
	d.at(Vector3(ax, 0, z), -PI * 0.5)
	for y: float in [1.35, 2.75, 4.15, 5.55, 6.95]:
		Cephe.kusak(d, r, -7.45, -2.7, y, 4)
		Cephe.kusak(d, r, 2.7, 7.45, y, 4)
	for x: float in [-4.9, 4.9]:
		Cephe.kemerli(d, r, x, 3.1, 0.7, 1.7)
	d.box(Vector3(15.2, 0.2, 0.4), Vector3(0, 8.6, 0.1), Cephe.TAS)
	d.box(Vector3(15.2, 0.12, 0.5), Vector3(0, 8.95, 0.14), Cephe.TUGLA.darkened(0.15))
	d.cyl(2.6, 6.4, Vector3(0, 3.2, 0), Color("a8998a"), Vector3.ZERO, 32)
	d.cyl(2.68, 0.55, Vector3(0, 0.27, 0), Cephe.TAS.darkened(0.1), Vector3.ZERO, 32)
	for y: float in [1.35, 2.75, 5.35]:
		for q in 3:
			d.cyl(2.625, 0.075, Vector3(0, y + q * 0.13, 0), Cephe.TUGLA.darkened(0.06 * q), Vector3.ZERO, 32)
	d.cyl(2.82, 0.2, Vector3(0, 6.42, 0), Cephe.TAS.lightened(0.05), Vector3.ZERO, 32)
	d.cyl(2.95, 1.35, Vector3(0, 7.18, 0), Color("94523c"), Vector3.ZERO, 32, 0.12)
	for a: float in [-0.82, 0.0, 0.82]:
		var yb := Basis(Vector3.UP, -PI * 0.5 + a)
		d.at(Vector3(ax, 0, z) + yb * Vector3(0, 0, 2.58), -PI * 0.5 + a)
		Cephe.kemerli(d, r, 0.0, 3.35, 0.55, 1.5)
	var ap := Props.cyl(self, 2.62, 7.0, Vector3(ax, 3.5, z), Color.WHITE, Vector3.ZERO, 20)
	Props.make_solid(ap).set_meta("no_climb", true)
	ap.visible = false
	d.at(Vector3(-(HALF + 6.0), 9.0, z))
	Cephe.kubbe(d, r, 3.0)
	d.at(Vector3.ZERO)
	d.build(self)
	# Kubbenin katı kabuğu (dama çıkan oyuncu içinden geçiyordu)
	var nk := PackedVector3Array()
	for k in 16:
		var yon := Vector3(sin(TAU * k / 16.0), 0, cos(TAU * k / 16.0))
		nk.append(yon * 3.1)
		for m in 5:
			var t := PI * 0.5 * m / 5.0
			nk.append(yon * cos(t) * 3.08 + Vector3(0, 2.45 + sin(t) * 2.2, 0))
	nk.append(Vector3(0, 4.66, 0))
	var sh := ConvexPolygonShape3D.new()
	sh.points = nk
	var cs := CollisionShape3D.new()
	cs.shape = sh
	var kb := StaticBody3D.new()
	kb.position = Vector3(-(HALF + 6.0), 9.0, z)
	kb.add_child(cs)
	kb.set_meta("no_climb", true)
	add_child(kb)


var _ic_ses := true      # kapının göçmesi bir kez duyulur


## Kilise kapısında yarık: 0 sağlam … 3 kırık
func set_door_damage(stage: int) -> void:
	while door_crack.size() < stage:
		var k := door_crack.size()
		# Balta yarığı kanadın yüzünde, kanatla birlikte döner (kapının önünde duran siyah kutuydu)
		var kn: Node3D = church_l if k % 2 == 0 else church_r
		var cr := Kir.balta_yarigi(kn, Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis(Vector3.BACK, deg_to_rad(16.0 * (k - 1))), Vector3(0.105, 1.35 + k * 0.22, (0.75 if k % 2 == 0 else -0.62) + 0.1 * k)), 0.95 - k * 0.1, 39 + k)
		door_crack.append(cr)
		Audio.sfx_at("tahta_kir", kn, 2.0)
	# Çağıran (39o) her kare çağırır: kanatlar hedefine 0,1 derece kala yeni tween kurulmaz, başlamış olanlar tam yerine götürür
	if stage >= 3 and (absf(church_l.rotation.y - deg_to_rad(-80.0)) > 0.0017 or absf(church_r.rotation.y - deg_to_rad(80.0)) > 0.0017):
		_ic.visible = true
		if _ic_ses:
			_ic_ses = false
			Audio.sfx_at("kapi_kapan", church_l, 6.0, 0.9)      # kapı içeri göçer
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
		# Açık kanat: demir kuşaklı kalaslar, açıklığın yarısı kadar (2,0 × 4,55 m); menteşesi surun iç köşesinde, sokağa açılıp
		# duvara yaslanmış (kanatlar surun içine gömülüydü, kapı kanatsız görünüyordu)
		var aci := deg_to_rad(6.0)
		var ex := Vector3(sx * cos(aci), 0, -sin(aci))      # menteşeden kanadın ucuna
		var kt := Transform3D(Basis(ex, Vector3.UP, ex.cross(Vector3.UP)), Vector3(sx * 2.02, 0.0, GATE_Z - 0.09))
		var kk: Array = []
		for k in 8:
			kk.append([kt * Mutfak.kalas_xf(Vector3(0.246, 4.53 - 0.015 * ((k * 3) % 4), 0.09), Vector3(0.125 + k * 0.25, 2.3, 0.0)), Color("6a4a2e").darkened(0.05 * ((k * 5) % 4))])
		for y: float in [0.5, 1.7, 2.9, 4.1]:
			for yz: float in [-0.055, 0.055]:
				kk.append([kt * Mutfak.kalas_xf(Vector3(1.96, 0.13, 0.02), Vector3(1.0, y, yz)), Color("37322e")])
		for y: float in [0.5, 2.3, 4.1]:      # menteşe kolu surun köşesinde
			kk.append([Transform3D(Basis(), Vector3(sx * 2.03, y, GATE_Z - 0.02)) * Mutfak.kalas_xf(Vector3(0.1, 0.2, 0.14), Vector3.ZERO), Color("2e2a27")])
		Mutfak.kalaslar(self, kk)
		Mutfak.kati(self, Vector3(1.98, 4.55, 0.13), kt * Vector3(1.0, 2.28, 0.0), rad_to_deg(atan2(-ex.z, ex.x)))
	# Kapıdan kıyıya çıkılır (her yer yürünür)
	if gece:
		lights.append(Night.torch(self, Vector3(-4.24, 0.0, GATE_Z - 0.5), 2.2))
		lights.append(Night.torch(self, Vector3(4.24, 0.0, GATE_Z - 0.5), 2.2))


## Evlerin arkası (oyuncu damdan inip dolaşabiliyor; düz kutuydu): pencereli, kapılı arka duvarlar, açıkta kalan yan duvarlar,
## sur dibindeki aralıkları kapatan avlu duvarı, çitli bostanlar
func _arka() -> void:
	var d := Dressing.new(3941)
	var r := RandomNumberGenerator.new()
	r.seed = 3941
	var siva := [Color("d8c8a8"), Color("c8b898"), Color("e0d0b0"), Color("bfae90")]
	for side: float in [-1.0, 1.0]:
		for i in ROWS:
			if side < 0.0 and (i == 5 or i == 6):
				continue
			var idx := i if side < 0.0 else ROWS + i
			var h := 3.2 if side > 0.0 and i < 4 else 6.4
			var z := -2.0 - i * HOUSE_L
			var agac := Color("5e422a").lerp(Color("6e5236"), r.randf())
			var kp: Color = [Color("5a3e26"), Color("4a5a4a"), Color("6a4634"), Color("4a4a52")][i % 4]
			d.at(Vector3(side * (HALF + 7.0), 0, z), side * PI * 0.5)
			Cephe.subasman(d, r, -3.8, 3.8, 0.45, Color("9c9280"))
			Cephe.yan_duvar(d, r, HOUSE_L - 0.15, h, 3.0, agac, kp, siva[(idx * 3) % 4])
			if (i + int(side > 0.0)) % 2 == 0:      # avluya açılan arka kapı
				Cephe.kapi(d, r, -2.9, 1.0, 1.95, kp, false, Color("9c9280"))
			# açıkta kalan yan yüzler: sıranın iki ucu ve düz damların üstünde kalan yüz
			var uc: Array = []
			if i == 0 or (side > 0.0 and i == 4):
				uc.append(1.0)
			if i == ROWS - 1:
				uc.append(-1.0)
			for s: float in uc:
				d.at(Vector3(side * (HALF + 3.5), 0, z + s * (HOUSE_L * 0.5 - 0.075)), 0.0 if s > 0.0 else PI)
				Cephe.yan_duvar(d, r, 7.0, h, 3.0, agac, kp, siva[(idx * 3) % 4])
	for sx: float in [-1.0, 1.0]:
		var w := Props.solid(self, Vector3(0.5, 2.5, 2.2), Vector3(sx * (HALF + 0.25), 1.25, 2.97), Color.WHITE)
		Props.set_pattern(w, Color("b0a288"), "ashlar")
		w.set_meta("no_climb", true)
		for y: float in [0.0, PI]:
			d.at(Vector3(sx * (HALF + (0.0 if y == 0.0 else 0.5)), 0, 2.97), -sx * PI * 0.5 + y)
			Cephe.subasman(d, r, -1.03, 1.03, 0.45, Color("9c9280"))
			Cephe.kusak(d, r, -1.03, 1.03, 1.55, 2)
		d.at(Vector3(sx * (HALF + 0.25), 2.5, 2.97))
		d.box(Vector3(0.58, 0.07, 2.1), Vector3(0, 0.03, 0), Color("9c9280"))
		for k in 9:
			d.cyl(0.1, 0.7, Vector3(0, 0.1, -0.98 + k * 0.245), Color("94523c").lerp(Color("6e4234"), r.randf()), Vector3(0, 0, 90.0), 8)
	d.at(Vector3.ZERO)
	d.build(self)
	var Yama := load("res://scripts/world/ist/bitki_yama.gd")
	# [merkez x, merkez z, en, boy, tür, tohum, kapının yanı (0 +z, 2 −z)]
	for a: Array in [[16.2, -9.0, 6.0, 12.0, "bostan", 3, 0], [16.2, -25.5, 6.0, 13.0, "bostan", 6, 2], [16.4, -43.0, 6.0, 14.0, "bahce", 5, 0], [16.2, -59.0, 6.0, 11.0, "bostan", 4, 0],
			[-16.2, -9.0, 6.0, 12.0, "bostan", 7, 2], [-16.2, -26.0, 6.0, 14.0, "bahce", 8, 0], [-16.2, -61.0, 6.0, 9.0, "bostan", 9, 0]]:
		var k := Node3D.new()
		k.position = Vector3(a[0], 0, a[1])
		add_child(k)
		Yama.patch(k, a[4], Vector2(a[2], a[3]), 0.5, 0, a[5])
		for s in 4:
			var boy: float = a[2] if s % 2 == 0 else a[3]
			var uz: float = (a[3] if s % 2 == 0 else a[2]) * 0.5 + 0.12
			var parca: Array = [[0.0, boy]] if s != int(a[6]) else [[-boy * 0.25 - 0.375, boy * 0.5 - 0.75], [boy * 0.25 + 0.375, boy * 0.5 - 0.75]]
			for q: Array in parca:
				var c := Node3D.new()
				c.rotation.y = s * PI * 0.5
				c.position = Vector3(float(q[0]), 0, uz).rotated(Vector3.UP, s * PI * 0.5)
				k.add_child(c)
				Yama.build_cit(c, 0.5, 0, float(q[1]))


## Cephe diplerinde mahallenin gündelik eşyası (cadde bomboştu) ve o sabahın telaşından kalanlar. Kapıların önü (±1,3 m) ve
## bekleyen halkın yeri boş; yürüyüş yolları nav'a yazılır. [taraf, z, tür, derinlik, yarı en]
func _esya() -> void:
	var d := Dressing.new(3921)
	for e: Array in [[1.0, -5.9, "araba", 1.75, 1.6], [-1.0, -6.1, "odun", 1.0, 0.8], [-1.0, -14.2, "sira", 0.6, 0.9], [1.0, -13.9, "saksi", 0.6, 0.8], [-1.0, -20.4, "kup", 0.8, 0.9],
			[1.0, -21.9, "cuval", 0.8, 0.9], [-1.0, -29.6, "fici", 0.9, 0.8], [1.0, -30.2, "sira", 0.6, 0.9], [1.0, -38.1, "sandik", 1.0, 0.9], [1.0, -46.2, "sira", 0.6, 0.9], [1.0, -47.9, "saksi", 0.6, 0.8],
			[1.0, -54.1, "odun", 1.0, 0.8], [-1.0, -55.2, "yalak", 0.8, 1.0], [1.0, -62.4, "kup", 0.8, 0.9]]:
		var sd: float = e[0]
		var z: float = e[1]
		if e[2] == "araba":
			d.at(Vector3(sd * (HALF - 0.98), 0, z), 0.06)
			d.cart(Vector3.ZERO)
			nav.append(Rect2(HALF - 1.95, z - 1.4, 1.95, 4.3))
			continue
		d.at(Vector3(sd * (HALF - 0.13), 0, z), -sd * PI * 0.5)
		match String(e[2]):
			"odun": d.firewood(Vector3.ZERO)
			"sira": d.bench(Vector3.ZERO)
			"saksi": d.pots(Vector3.ZERO)
			"kup": d.amphorae(Vector3(0, 0, 0.3))
			"cuval": d.sacks(Vector3(0, 0, 0.3))
			"fici": d.barrels(Vector3(0, 0, 0.4))
			"sandik": d.crates(Vector3(0, 0, 0.4))
			"yalak": d.trough(Vector3.ZERO)
		nav.append(Rect2(-HALF if sd < 0.0 else HALF - float(e[3]) - 0.13, z - float(e[4]), float(e[3]) + 0.13, float(e[4]) * 2.0))
	d.at(Vector3.ZERO)
	d.build(self)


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
	Kir.alev_yenile(self)
	nav.append(Rect2(-0.55, END_Z + 2.65, 1.1, 1.1))


func _skyline() -> void:
	# Uzakta, başka semtlerde yanan üç ev: şehrin planından o noktaya en yakın evin damı (yangınlar tepenin altında, toprağın
	# içindeydi: zemin orada 22-25 m, onlar 6 m'deydi)
	var xf := World1453.region("petrion")
	var alev: Array = []
	for k in 3:
		var p := Vector3(-60.0 + k * 50.0, 0.0, -140.0 - k * 20.0)
		var w := xf * p
		var ev := {}
		if in_world:
			for h: Dictionary in CityPlan.houses_in(w.z - 40.0, w.z + 40.0):
				if ev.is_empty() or (h["c"] as Vector2).distance_to(Vector2(w.x, w.z)) < (ev["c"] as Vector2).distance_to(Vector2(w.x, w.z)):
					ev = h
		if ev.is_empty():
			continue
		var c: Vector2 = ev["c"]
		var s: Vector3 = ev["s"]
		p = xf.affine_inverse() * Vector3(c.x, World1453.surface_h(c.x, c.y) + s.y * 0.8, c.y)
		for q in 5:      # damdan taşan alevler: kök kiremidin altında
			alev.append([p + Vector3(cos(q * 1.9) * s.x * 0.26, -0.5 + 0.15 * (q % 3), sin(q * 2.6) * s.x * 0.26), 0.9 + 0.25 * (q % 3), 2.4 + 0.7 * ((q * 2) % 3)])
		Vfx.smolder(self, p + Vector3(0, 1.2, 0), 3.0, false, true)
		var l := OmniLight3D.new()
		l.position = p + Vector3(0, 4, 0)
		l.light_color = Color("ff7a30")
		l.light_energy = 3.0
		l.omni_range = 60.0
		add_child(l)
	if not alev.is_empty():
		Kir.yangin_coklu(self, alev)
