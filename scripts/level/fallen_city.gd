class_name FallenCity
extends Node3D
## 29 Mayıs 1453, öğleden sonra: kara surlarının iç kapısından (Aziz Romanos) Mese'ye uzanan cadde. Bölüm 26'da
## Sultan'ın alayı buradan geçer, oyuncu alayın yanında serbestçe dolaşır. LandWalls koordinatları: x sur boyunca,
## -z şehrin içine doğru.
##   · Caddenin iki yanında iki katlı evler: kurum lekeli, yanmış (çatısız, kömürleşmiş kirişler, içi köz),
##     çökmüş (duvar dişleri, sokağa taşan moloz). Kapıları kırık; bazı pencerelerde askerlerin diktiği sancaklar
##     (kaynaklar: yağmacılar girdikleri evi bayrakla işaretlerdi).
##   · Sol yanda kapısı açık bir kilise (önünde yaşlı bir papaz, içeriden sandık taşıyan askerler), sağda damı yanmış,
##     kemerli bir saray cephesi ve devrik sütunlu revak: Sultan burada durur.
##   · Sokakta devrik araba, kırık küpler, düşmüş kirişler; molozların üstünde tüten ateşler; ufukta duman sütunları ve
##     Ayasofya'nın kubbesi.
##   · Yan sokaklar molozla kapalı (görünmez sınır); caddenin sonunda yeniçeri sırası.

const Cephe := preload("res://scripts/level/cephe.gd")
const MUTFAK := preload("res://scripts/level/mutfak.gd")
const KUMAS := preload("res://scripts/world/ist/kumas.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const Kir := preload("res://scripts/level/kir_esya.gd")
const KOMUR := Color("2c2521")
const STREET := 4.5            # caddenin yarı genişliği (evlerin cephesi x ±4.5)
const Z0 := -4.4
const Z1 := -86.0
const PALACE := Vector3(4.5, 0.0, -64.0)     # saray cephesinin ortası (sağ)
const CHURCH := Vector3(-4.5, 0.0, -40.0)    # kilisenin cephesinin ortası (sol)
const STOP := Vector3(1.2, 0.0, -63.0)       # Sultan'ın durduğu yer (sarayın önü)

var rng := RandomNumberGenerator.new()
var looters: Array[Person] = []
var fires: Array[Node3D] = []
var _d: Dressing
var _houses := 0


## Surların ovası/şehir silueti (SiegeField): caddenin üstüne düşen uzak evler, serviler, kiliseler gizlenir.
var field: Node3D
## Fethin ertesi (31o): yağmacı yok, yangınlar sönmeye yüz tutmuş. reserve_right: sağ sırada ev kurulmayan z aralığı
## (bölümün kendi yanık evi oraya konur), (z_üst, z_alt).
var quiet := false
var reserve_right := Vector2.ZERO
## Eşya konmayacak yerler (bölümün kişileri ve işleri burada): [Vector3 nokta, yarıçap], …
var bos_yer: Array = []
## TAŞIMA-8 (konum parametresi; görünüş aynı): caddenin yeri. Bütün yapılar düğümün kendi çerçevesinde kurulur; bölüm
## düğümü `yer`e koyar (Bölüm 26 yeni sette: Romanos iç kapısının şehir yanı, SurSet.sehir_ofs). Varsayılan ZERO: eski
## LandWalls çerçevesi (x 0 iç kapı, iç surun şehir yüzü LandWalls.INNER_Z0) — 26 eski set ve 31o bit bit aynı.
## add_child'dan önce verilir.
var yer := Vector3.ZERO
## TAŞIMA-13 (v2 kipi; 31o yeni sette, IstBaglama "fallen31o"): caddenin ardı İstanbul v2'nin şehri. Kutu siluet (_skyline:
## uzak evler, duman, Ayasofya maketi) kurulmaz (v2'nin kendi evleri ve Ayasofya'sı); taş döşeme evlerin ve kilisenin altıyla sınırlı ve iç
## surun şehir yüzüne kadar (eski setin sur önü döşemesi yok). Varsayılan false: 26 ve eski set bit bit aynı. add_child'dan önce.
var v2 := false

func _ready() -> void:
	if yer != Vector3.ZERO:
		position = yer
	rng.seed = 1453529
	_clear_field()
	_d = Dressing.new(529)
	_ground()
	for side: float in [-1.0, 1.0]:
		_row(side)
	_church()
	_palace()
	_street_clutter()
	_end_line()
	_leke_bitir()
	_d.at(Vector3.ZERO)
	_d.build(self)
	if not v2:
		_skyline()
	_people()


## Fetih günü havası: dumanlı pus, turuncuya çalan güneş, koyu ufuk.
static func mood(env: Environment, sun: DirectionalLight3D) -> void:
	if env == null:
		return
	var sm := env.sky.sky_material as ProceduralSkyMaterial
	if sm:
		sm.sky_top_color = Color("6a7a8c")
		sm.sky_horizon_color = Color("b8a088")
		sm.ground_horizon_color = Color("8a7462")
	env.fog_enabled = true
	env.fog_light_color = Color("8a7a6a")
	env.fog_density = 0.011
	env.ambient_light_color = Color("b8aca0")
	env.ambient_light_energy = 0.7
	if sun:
		sun.light_color = Color("ffd8a8")
		sun.light_energy = 1.0


func _clear_field() -> void:
	if field == null:
		return
	var area := Rect2(-40.0 + yer.x, -104.0 + yer.z, 80.0, 64.0)
	for n in field.find_children("*", "", true, false):
		if n is MultiMeshInstance3D:
			var mmi := n as MultiMeshInstance3D
			var mm := mmi.multimesh
			if mm == null:
				continue
			for i in mm.instance_count:
				var g := mmi.global_transform * WorldWalk.inst_xf(mmi, i).origin
				if area.has_point(Vector2(g.x, g.z)):
					WorldWalk.hide_inst(mmi, i)
		elif n is MeshInstance3D:
			var gp := (n as MeshInstance3D).global_position
			if area.has_point(Vector2(gp.x, gp.z)) and gp.y > 0.5:
				(n as MeshInstance3D).visible = false
	# Gizlenen evlerin dünya çarpışması da kalkar (eskiden caddenin sol yarısında z -45…-70 görünmez duvar vardı:
	# "Fatih'i takip edemiyoruz, yürünmüyor")
	get_tree().call_group("world_walk", "sync")


func _ground() -> void:
	# Surun iç yüzünden caddenin sonuna (LandWalls'ın şehir zemini z -44'e kadar)
	# Üst yüzü ovanın zemininden 1 cm yukarıda (aynı düzlemde çimenle çakışmasın)
	if v2:
		# evlerin ve kilisenin altı (x ±15) ve sur dibinden caddenin sonuna (iç surun şehir yüzünün 0,2 m önünden)
		var z0 := LandWalls.INNER_Z0 - 0.2
		var z1 := Z1 - 8.0
		Props.set_pattern(Props.solid(self, Vector3(30, 0.4, z0 - z1), Vector3(0, -0.19, (z0 + z1) * 0.5), Color.WHITE), Color("7a6a54"), "cobble")
	else:
		Props.set_pattern(Props.solid(self, Vector3(70, 0.4, 52), Vector3(0, -0.19, -68.0), Color.WHITE), Color("7a6a54"), "cobble")
	# Cadde taşları: ortada daha açık, iki yanda oluk
	Props.set_pattern(Props.box(self, Vector3(STREET * 2.0 - 1.0, 0.02, absf(Z1 - Z0)), Vector3(0, 0.01, (Z0 + Z1) * 0.5), Color.WHITE), Color("b0a080"), "cobble")
	for sx: float in [-1.0, 1.0]:
		Props.box(self, Vector3(0.25, 0.03, absf(Z1 - Z0)), Vector3(sx * (STREET - 0.6), 0.015, (Z0 + Z1) * 0.5), Color("4a4236"))


## Bir yanın evleri: sur dibinden caddenin sonuna, aralarda (molozla kapalı) dar sokaklar.
func _row(side: float) -> void:
	var z := Z0 - 1.0
	while z > Z1 + 3.0:
		var length := rng.randf_range(5.0, 7.5)
		var zc := z - length * 0.5
		# Kilise (sol) ve saray (sağ) kendi yerlerinde
		var feat: Vector3 = CHURCH if side < 0.0 else PALACE
		var feat_half := 6.5 if side < 0.0 else 8.0
		if absf(zc - feat.z) < feat_half + length * 0.5:
			z = feat.z - feat_half - 1.2
			continue
		if side > 0.0 and reserve_right != Vector2.ZERO and z > reserve_right.y and z - length < reserve_right.x:
			z = reserve_right.y - 0.2
			continue
		var r := rng.randf()
		var state := "burnt" if r < 0.45 else ("collapsed" if r < 0.66 else "sooted")
		_house(Vector3(side * (STREET + 3.0), 0, zc), side, length, rng.randf_range(6.0, 7.6), state)
		z -= length
		# Dar sokak: moloz yığını, üstünde kırık kiriş; arkası görünmez sınır
		var gap := rng.randf_range(1.2, 1.8)
		var az := z - gap * 0.5
		if z - gap > Z1 + 3.0:
			_d.at(Vector3(side * (STREET + 1.2), 0, az), 0.0)
			# devrilmiş taş yığını (dört iri düz kutuydu): dibe doğru yayılır
			var ak := Vector3(side * (STREET + 1.35), 0, az)
			_tumsek.append([ak, Vector2(1.25, gap * 0.5 + 0.35), 0.62, 0.0, TOZ])
			for k in 4:
				var kb := Vector3(rng.randf_range(0.5, 0.9), rng.randf_range(0.3, 0.6), rng.randf_range(0.5, 0.9))
				var kp := Vector3(side * rng.randf_range(0.2, 1.2), 0.2 + k * 0.15, rng.randf_range(-gap * 0.3, gap * 0.3))
				var _t := rng.randf_range(0.0, 0.3)
				var kd := Vector3(rng.randf_range(-20, 20), rng.randf_range(0, 90), rng.randf_range(-20, 20))
				for q in 11:
					var a := q * 2.399 + k
					var u := sqrt((q + 0.4) / 11.0)
					var b := kb * (0.62 - 0.3 * u)
					_tas.append(Transform3D(Basis.from_euler(kd * 0.02 + Vector3(q, q * 1.7, q * 0.6)) * Basis.from_scale(Vector3(b.x, b.y, b.z)),
						_ustune(Vector3(side * (STREET + 1.2), 0, az) + kp * Vector3(1, 0, 1) + Vector3(cos(a) * u * 0.62, 0, sin(a) * u * gap * 0.42), ak, Vector2(1.25, gap * 0.5 + 0.35), 0.62, 0.0, b.y)))
			_komur.append([Vector3(0.17, 0.18, gap + 0.8), Vector3(side * (STREET + 2.1), 0.95, az), KOMUR, Vector3(0, 12, side * 25)])
			_komur.append([Vector3(0.12, 0.14, 1.9), Vector3(side * (STREET + 1.3), 0.62, az + 0.2), KOMUR.lightened(0.05), Vector3(-24, side * 62, 8)])
			var blk := Props.solid(self, Vector3(1.2, 4.0, gap + 0.4), Vector3(side * (STREET + 1.6), 2.0, az), Color.WHITE)
			blk.get_child(0).visible = false
			blk.set_meta("no_climb", true)
		z -= gap


## İki katlı ev: taban kesme taş, üstü sıvalı. state: "sooted" (çatılı, pencere üstleri kurumlu), "burnt" (çatısız,
## üst kenarı kömür, içi köz, kirişler), "collapsed" (yarı yıkık, sokağa taşan moloz).
func _house(center: Vector3, side: float, length: float, h: float, state: String) -> void:
	_houses += 1
	var depth := 6.0
	var plasters := [Color("e8c890"), Color("d89a78"), Color("efe0c4"), Color("c8a0a0"), Color("b8c4c0"), Color("e0b070")]
	var plaster: Color = (plasters[_houses % plasters.size()] as Color).darkened(0.38)
	var shutter: Color = [Color("3a6a5a"), Color("3a5a8a"), Color("6a3a2a"), Color("5a6a3a")][_houses % 4]
	var soot := Color("1e1a18")
	# Cephe caddeye bakar: yerel +z = -side yönü, yerel x cadde boyunca
	var face := center + Vector3(-side * depth * 0.5, 0, 0)
	_d.at(face, -side * PI * 0.5)
	var hh := h if state != "collapsed" else rng.randf_range(2.6, 3.4)
	_d.box(Vector3(length, hh, depth), Vector3(0, hh * 0.5, -depth * 0.5), plaster)
	_d.solid(Vector3(length, hh, depth), Vector3(0, hh * 0.5, -depth * 0.5))
	# Zemin kat sıva kuşağı: ön yüzü kapının (dressing.house_face, z 0,05) 4 cm gerisinde. Eskiden aynı düzlemdeydi,
	# ahşap kapı ve kemer yer yer sıvanın açık rengini gösteriyordu ("kapılar beyaz", Fatih'in girişi)
	_d.box(Vector3(length + 0.02, minf(3.0, hh), 0.06), Vector3(0, minf(3.0, hh) * 0.5, -0.02), Color("cdbd9e").darkened(0.08))
	match state:
		"sooted":
			_d.house_face(length, h, false, shutter)
			_d.prism(Vector3(depth + 0.8, 1.5, length + 0.6), Vector3(0, h + 0.75, -depth * 0.5), Color("b8603a"), Vector3(0, 90, 0))
			# Pencere üstlerinde kurum dilleri
			for k in 3:
				var x := -length * 0.5 + (k + 0.5) * length / 3.0
				if rng.randf() < 0.6:
					_is(face, side, "is_dil", Vector3(x, 5.5, 0.045), Vector2(1.1, 1.7), rng.randf_range(-6, 6))
		"burnt":
			_d.house_face(length, h, false, soot.lightened(0.1))
			# Üst kenar kömürleşmiş, dam yok: kırık duvar dişleri (ASCI 44: üstü baştan başa siyah kutuydu)
			_is(face, side, "is_ust", Vector3(0, h - 1.0, 0.05), Vector2(length, 2.0))
			_d.box(Vector3(length - 0.4, 0.06, depth - 0.4), Vector3(0, h + 0.01, -depth * 0.5), Color("2a2220"))
			Cephe.dis(_d, rng, -length * 0.5, length * 0.5, h, 1.3, 0.42, plaster.lerp(Color("a89a86"), 0.6), soot, -0.22)
			Cephe.dis(_d, rng, -length * 0.5, length * 0.5, h, 0.9, 0.4, plaster.lerp(Color("a89a86"), 0.6), soot, -depth + 0.22)
			# Kömürleşmiş kirişler, göğe uzanan
			for k in 4:
				var x := -length * 0.4 + k * length * 0.27
				var kx := MUTFAK.kalas_xf(Vector3(0.17, 0.18, depth * rng.randf_range(0.5, 1.1)), Vector3(x, h + 0.4, -depth * 0.5), Vector3(rng.randf_range(-25, 25), rng.randf_range(-15, 15), 0))
				_komur.append([Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face) * kx, KOMUR])
			# Pencerelerde köz ışığı
			for k in 2:
				_koz.append(Transform3D(Basis.from_scale(Vector3(1.5, 1.1, 1.0)), Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face) * Vector3(-length * 0.25 + k * length * 0.5, 4.1, 0.12)))
			if fires.size() < 7 and rng.randf() < 0.7:
				var sm := Vfx.smolder(self, center + Vector3(0, h, 0), 1.2, true, true)
				fires.append(sm)
		"collapsed":
			# Duvar dişleri ve caddeye taşan moloz
			Cephe.subasman(_d, rng, -length * 0.5 + 0.05, length * 0.5 - 0.05, 0.5)
			Cephe.dis(_d, rng, -length * 0.5, length * 0.5, hh, 2.6, 0.5, plaster.lerp(Color("a89a86"), 0.55), soot, -0.25)
			# caddeye taşan moloz: devrilmiş taşlar dibe doğru yayılır (eskiden dokuz iri düz kutu)
			var fr := Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face)
			var td := Vector2(length * 0.52, 1.75)
			_tumsek.append([face, td, 0.8, -side * PI * 0.5, TOZ])
			for k in 60:
				var u := rng.randf()
				var b := rng.randf_range(0.18, 0.5) * (1.0 - u * 0.35)
				var _y := rng.randf_range(0.4, 1.0)
				var don := Basis.from_euler(Vector3(rng.randf() * 0.8, rng.randf() * TAU, rng.randf() * 0.8)) * Basis.from_scale(Vector3(b, b * 0.72, b * 0.9))
				var yp := fr * Vector3(rng.randf_range(-length * 0.48, length * 0.48), 0, 0.1 + u * 1.5)
				_tas.append(Transform3D(fr.basis * don, _ustune(yp, face, td, 0.8, -side * PI * 0.5, b * 0.72)))
			_komur.append([fr * MUTFAK.kalas_xf(Vector3(0.18, 0.18, 3.2), Vector3(rng.randf_range(-1.0, 1.0), 0.8, 0.8), Vector3(35, rng.randf_range(-30, 30), 0)), Color("4a372a")])
			_d.solid(Vector3(length - 0.6, 0.6, 1.0), Vector3(0, 0.3, 0.6))
	# Duman izi: pencerelerden yukarı uzanan kurum dilleri, saçak altında kararma (yumuşak leke; eskiden siyah levhalar)
	if state != "collapsed":
		for k in 4:
			if rng.randf() < (0.8 if state == "burnt" else 0.45):
				var x := -length * 0.5 + (k + 0.5) * length / 4.0
				_is(face, side, "is_dil", Vector3(x, h - 1.4, 0.055), Vector2(rng.randf_range(1.1, 1.9), rng.randf_range(2.0, 3.0)), rng.randf_range(-8, 8))
		if state == "sooted":
			_is(face, side, "is_ust", Vector3(0, h - 0.6, 0.05), Vector2(length, 1.2))
	# Kırık kapı: kanat yerde, eşikte
	if state != "collapsed":
		var dx := rng.randf_range(-length * 0.25, length * 0.25)
		# Tek kapı, kanadı sökülmüş, içi karanlık (cephenin sağlam kapısının yanında ayrıca kara bir levha duruyordu)
		Cephe.kapi(_d, rng, dx, 1.0, 1.9, soot, true)
		_ic.append([_d._frame * Transform3D(Basis.IDENTITY, Vector3(dx, 0, 0.042)), 1.0, 1.9, 0.24, 0, int(absf(face.z) * 1.7) % 64])
		Cephe.subasman(_d, rng, -length * 0.5 + 0.05, length * 0.5 - 0.05, 0.46, Cephe.TAS, Vector2(dx - 0.78, dx + 0.78))
		var wx := dx + (1.5 if dx < 0.0 else -1.5)
		if absf(wx) < length * 0.5 - 0.5:
			_d.box(Vector3(0.5, 0.55, 0.05), Vector3(wx, 1.9, 0.02), Color("141110"))
			_d.box(Vector3(0.7, 0.1, 0.12), Vector3(wx, 2.22, 0.05), Cephe.TAS)
			_d.box(Vector3(0.7, 0.08, 0.14), Vector3(wx, 1.59, 0.06), Cephe.TAS.lightened(0.05))
			for q in 3:
				_d.cyl(0.012, 0.55, Vector3(wx - 0.15 + q * 0.15, 1.9, 0.06), Color("3a3532"), Vector3.ZERO, 6)
		# yere serilmiş kanat: beş kalas, iki kuşak (tek düz levhaydı)
		var ky := rng.randf_range(-25, 25)
		var kn := Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face) * Transform3D(Basis(Vector3.UP, deg_to_rad(ky)), Vector3(dx + 0.2, 0.0, 1.1))
		for q in 5:
			_komur.append([kn * MUTFAK.kalas_xf(Vector3(0.19, 0.05, 1.86 - 0.13 * ((q * 3) % 4)), Vector3(-0.4 + q * 0.2, 0.04, 0.0)), Color("7a5636").darkened(0.08 * ((q * 2) % 3))])
		for q: float in [-0.6, 0.55]:
			_komur.append([kn * MUTFAK.kalas_xf(Vector3(0.96, 0.05, 0.13), Vector3(0, 0.085, q)), Color("5e4128")])
	# Askerlerin diktiği sancak (evi alan asker işaret koyar)
	if state != "collapsed" and rng.randf() < 0.45:
		var x := rng.randf_range(-length * 0.3, length * 0.3)
		_d.cyl(0.035, 2.2, Vector3(x, 4.8, 0.7), Color("4a3420"), Vector3(55, 0, 0), 8)
		var ucu := Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face) * Vector3(x, 5.4, 1.56)
		KUMAS.bayrak(self, ucu, Vector3.BACK, 1.1, 0.75, Color("a8302a") if rng.randf() < 0.6 else Color("3a6240"), [], 8, "Sancak", 0.22, false, true)


const TOZ := Color("83786a")
var _tumsek: Array = []       # yığınların altını dolduran kütleler (Kir.tumsekler girdisi; tek ağ)
var _ic: Array = []           # kapıların ardındaki odalar (Kir.ic_derinlik girdisi)
var _kup: Array = []          # devrik küpler (Kir.kupler girdisi)
var _tas: Array = []          # devrilmiş taşlar (tek çoklu ağ)
var _is_xf := {}              # kurum lekeleri: tür → dönüşümler
var _komur: Array = []        # kalaslar, kirişler (Mutfak.kalaslar girdisi; tek çoklu ağ)
var _koz: Array = []          # yanık evlerin pencerelerinde köz ışıması (yumuşak hale; düz turuncu levhaydı)


## Yığının üstüne oturan taşın yeri: tümseğin o noktadaki yüksekliği, taş dibinden üçte bir gömülü
func _ustune(p: Vector3, orta: Vector3, yc: Vector2, h: float, yaw: float, tas_boy: float) -> Vector3:
	var q := Basis(Vector3.UP, -yaw) * (p - orta)
	var u := Vector2(q.x / yc.x, q.z / yc.y).length()
	return Vector3(p.x, Kir.tumsek_h(u) * h + tas_boy * 0.18, p.z)


## Cephe yüzüne kurum lekesi (yerel: x cadde boyunca, y yukarı, z dışarı)
func _is(face: Vector3, side: float, tur: String, p: Vector3, boy: Vector2, egim := 0.0) -> void:
	if not _is_xf.has(tur):
		_is_xf[tur] = []
	var kok := Transform3D(Basis(Vector3.UP, -side * PI * 0.5), face)
	var n := maxi(1, roundi(boy.x / (boy.y * 1.15))) if tur == "is_ust" else 1      # üst kenar isi yatay uzamasın: dikişsiz parçalar
	for k in n:
		(_is_xf[tur] as Array).append(kok * Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(egim)) * Basis.from_scale(Vector3(boy.x / n, boy.y, 1.0)), p + Vector3((k + 0.5) * boy.x / n - boy.x * 0.5, 0, 0)))


func _leke_bitir() -> void:
	for tur: String in _is_xf:
		Cephe.is_lekeleri(self, tur, _is_xf[tur], 0.9 if tur != "is_yer" else 0.8)
	_is_xf.clear()
	Kir.tumsekler(self, _tumsek, 533)
	_tumsek.clear()
	Kir.kupler(self, _kup, 534)
	Kir.ic_derinlik(self, _ic)
	_ic.clear()
	_kup.clear()
	MUTFAK.coklu(self, "esya_tas", _tas, {"doygunluk": 0.35, "ton": Color(0.86, 0.78, 0.68)})
	_tas.clear()
	MUTFAK.kalaslar(self, _komur)
	_komur.clear()
	if not _koz.is_empty():
		Flame.scatter_glows(self, _koz, 0.34, Color("ff9a50"), Color("d8400e"))
	_koz.clear()


## Kilise (sol): tuğla-taş bantlı gövde, pencereli kasnak ve kurşun kubbe; kapısı ardına kadar açık, içi karanlık.
func _church() -> void:
	var c := CHURCH + Vector3(-5.0, 0, 0)
	var body := Props.solid(self, Vector3(10.0, 8.0, 12.0), c + Vector3(0, 4.0, 0), Color.WHITE)
	Props.set_pattern(body, Color("fff0e6"), "brick")
	body.set_meta("facade", true)
	# Kubbede sancak (kilise ele geçirildi)
	Props.cyl(self, 0.05, 3.0, c + Vector3(0, 13.4, 0), Color("4a3420"), Vector3.ZERO, 8)
	KUMAS.bayrak(self, c + Vector3(0, 14.85, 0), Vector3.BACK, 1.7, 1.05, Color("b3262d"), [], 8, "Sancak", 0.22)
	# Cephe (caddeye bakan, x = -4.5): Petrion'daki mahalle kilisesinin işçiliği; kapısı açık, içi karanlık
	var fx := CHURCH.x + 0.02
	var kr := RandomNumberGenerator.new()
	kr.seed = 3101
	_d.at(Vector3(CHURCH.x, 0, CHURCH.z), PI * 0.5)
	Cephe.kilise(_d, kr, 12.0, 8.0, 2.2, 3.2)
	_ic.append([_d._frame * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.022)), 2.2, 3.2, 0.0, 1, 0])
	for sz: float in [-1.0, 1.0]:
		_d.at(c + Vector3(0, 0, sz * 6.0), 0.0 if sz > 0.0 else PI)
		for y: float in [1.35, 2.75, 4.15, 5.55]:
			Cephe.kusak(_d, kr, -4.95, 4.95, y, 4)
		_d.box(Vector3(10.2, 0.2, 0.4), Vector3(0, 7.6, 0.1), Cephe.TAS)
	_d.at(c + Vector3(0, 8.0, 0))
	Cephe.kubbe(_d, kr, 2.8, false)
	# Kapı kanatları sökülmüş, basamakta
	Props.solid(self, Vector3(1.6, 0.3, 4.0), Vector3(fx + 0.8, 0.15, CHURCH.z), Color.WHITE).get_child(0).visible = false      # basamak: üstüne çıkılır
	var bas: Array = []
	for i in 2:
		for k in 5:
			bas.append([Vector3(fx + 0.4 + i * 0.8, 0.0, CHURCH.z - 1.6 + k * 0.8 + (0.12 if i == 1 and k in [1, 3] else 0.0)), Vector3(0.81, 0.30 - 0.012 * ((k + i) % 3), 0.81), 0.0, Cephe.TAS.darkened(0.1 + 0.05 * ((k * 2 + i) % 4))])
	Moloz.blok(self, bas, "Basamak")
	var kan := Props.solid(self, Vector3(0.1, 2.2, 1.1), Vector3(fx + 1.6, 0.35, CHURCH.z + 1.9), Color.WHITE)      # sökülmüş kanat: üstüne basılır
	kan.rotation_degrees = Vector3(0, 20, 78)
	kan.get_child(0).visible = false
	for q in 5:
		_komur.append([kan.transform * MUTFAK.kalas_xf(Vector3(0.05, 2.2 - 0.09 * ((q * 3) % 4), 0.21), Vector3(0, 0, -0.44 + q * 0.22)), Color("6e4a2c").darkened(0.09 * ((q * 2) % 3))])
	for q: float in [-0.75, 0.05, 0.8]:
		_komur.append([kan.transform * MUTFAK.kalas_xf(Vector3(0.05, 0.14, 1.06), Vector3(0.05, q, 0)), Color("54381f")])
	# Önünde dökülmüş şamdanlar ve kitap yaprakları (basamağın dışındakiler havada duruyordu)
	var syf: Array = []
	for k in 5:
		var sx := fx + 1.0 + rng.randf() * 1.6
		var sz := CHURCH.z + rng.randf_range(-2.0, 2.0)
		var sa := rng.randf() * TAU
		for q in 2:
			var sp := Vector3(sx + 0.42 * q * cos(sa), 0.0, sz + 0.42 * q * sin(sa))
			sp.y = 0.305 if sp.x < fx + 1.42 else 0.008
			if sp.x > fx + 1.42 and sp.x < fx + 1.74:
				sp.x = fx + 1.78
			syf.append([sp, sa * (1.0 + q)])
	Kir.sayfalar(self, syf, 3105)
	_d.at(Vector3(fx + 2.4, 0, CHURCH.z - 1.2), 0.0)
	_d.cyl(0.04, 0.9, Vector3(0, 0.08, 0), Color("c8a040"), Vector3(0, 0, 88), 6)


## Saray (sağ): Tekfur Sarayı gibi tuğla-mermer bantlı, sivri kemerli pencereli üç katlı cephe; dam yanmış, önünde
## devrik sütunlu revak. Sultan burada durur.
func _palace() -> void:
	var c := PALACE + Vector3(4.5, 0, 0)
	var body := Props.solid(self, Vector3(9.0, 11.0, 15.0), c + Vector3(0, 5.5, 0), Color.WHITE)
	Props.set_pattern(body, Color("fff0e6"), "brick")
	body.set_meta("facade", true)
	var fx := PALACE.x - 0.02
	# Mermer silmeler, tuğla kuşaklar ve kemerli pencereler (üç kat); pencerelerden kurum (ASCI 44: siyah levha pencerelerdi)
	var sr := RandomNumberGenerator.new()
	sr.seed = 3102
	var yuz := Vector3(PALACE.x, 0, PALACE.z)
	_d.at(yuz, -PI * 0.5)
	Cephe.subasman(_d, sr, -7.45, 7.45, 0.62)
	Cephe.koseler(_d, sr, 7.5, 0.62, 9.6)
	for y: float in [3.2, 6.6, 9.7]:
		_d.box(Vector3(15.2, 0.2, 0.22), Vector3(0, y, 0.04), Color("d8cdb8"))
		_d.box(Vector3(15.2, 0.09, 0.32), Vector3(0, y + 0.14, 0.06), Color("e2d8c4"))
		for k in 58:
			_d.box(Vector3(0.14, 0.12, 0.13), Vector3(-7.4 + k * 0.26, y - 0.17, 0.04), Cephe.TUGLA.darkened(sr.randf() * 0.2), Vector3(0, 45, 0))
	for row in 2:
		for k in 5:
			var x := -6.0 + k * 3.0
			var y := 4.0 + row * 3.4
			Cephe.kemerli(_d, sr, x, y, 1.0, 1.4, Cephe.TAS, false)
			_is(yuz, 1.0, "is_dil", Vector3(x, y + 2.6, 0.06), Vector2(1.7, 2.2 if (row + k) % 2 == 0 else 1.3), sr.randf_range(-5, 5))
	# Yanmış dam: kırık duvar dişleri, kararmış üst kenar, kömür kirişler; tepesinden duman
	_is(yuz, 1.0, "is_ust", Vector3(0, 9.9, 0.05), Vector2(15.0, 2.2))
	Cephe.dis(_d, sr, -7.5, 7.5, 11.0, 1.1, 0.5, Color("a08a74"), Color("221c18"), -0.25)
	for sz: float in [-1.0, 1.0]:
		_d.at(Vector3(c.x, 0, c.z + sz * 7.5), 0.0 if sz > 0.0 else PI)
		Cephe.dis(_d, sr, -4.5, 4.5, 11.0, 1.0, 0.5, Color("a08a74"), Color("221c18"), -0.25)
	Props.box(self, Vector3(8.6, 0.06, 14.6), Vector3(c.x, 11.01, c.z), Color("2a2220"))
	for k in 5:
		_komur.append([Vector3(8.0, 0.22, 0.2), Vector3(c.x, 11.4, c.z - 6.0 + k * 3.0), KOMUR, Vector3(rng.randf_range(-12, 12), 0, rng.randf_range(-10, 10))])
	fires.append(Vfx.smolder(self, c + Vector3(0, 11.2, 0), 2.0, true, true))
	# Revak: dört sütun, biri devrik ve kırık (is görmüş mermer; bembeyaz alçı gibi parlıyordu)
	var isli := Props.mat(Color("ada18c"), 0.0, false, "marble")
	for k in 4:
		var z := PALACE.z - 5.4 + k * 3.6
		if k == 2:
			# Devrik sütunun çarpışması görünen gövdesinin kendisi (eskiden z boyunca düz kutuydu, sütun ise x'e yakın
			# yatıyor: sütunun yanında görünmez engel, üstünde boşluk)
			Props.make_solid(Props.cyl(self, 0.26, 3.4, Vector3(PALACE.x - 1.8, 0.28, z + 0.6), Color("b4a892"), Vector3(0, 30, 90), 24))
			Cephe.sutun(self, Vector3(PALACE.x - 1.6, 0, z), 0.25, 0.8, true).material_override = isli
		else:
			Cephe.sutun(self, Vector3(PALACE.x - 1.6, 0, z), 0.25, 4.05).material_override = isli
			var col2 := Props.solid(self, Vector3(0.55, 3.8, 0.55), Vector3(PALACE.x - 1.6, 1.9, z), Color.WHITE)
			col2.get_child(0).visible = false
	# Revakın üst örtüsü: yontma levhalar, kurumlu (tek parça bembeyaz düz levhaydı; 31o'da oyuncu üstünde yürür)
	var ort: Array = []
	for i in 2:
		for k in 10:
			ort.append([Vector3(PALACE.x - 0.55 - i * 1.1, 4.025, PALACE.z - 0.1 - 5.58 + k * 1.24), Vector3(1.09, 0.35 - 0.008 * ((k * 3 + i) % 4), 1.23), 0.0,
				Color("9c8d77").darkened(0.05 * ((k * 5 + i * 3) % 6)).lerp(Color("4a4038"), 0.12 * ((k + i) % 3))])
	Moloz.blok(self, ort, "Revak_Ustu")


func _street_clutter() -> void:
	# Devrik araba (yan yatmış), dökülmüş yükü. Caddenin sol kenarında (alayın ve esir kafilesinin yolu açık)
	var kg := 3.1 / maxf(0.01, GModel.kutu("kagni2").size.z) if GModel.var_mi("kagni2") else 1.0
	if not _devrik("kagni2", Vector3(-3.35, 0, -22.0), Basis(Vector3.UP, 0.12) * Basis(Vector3.BACK, deg_to_rad(90.0)), kg, Vector3(1.3, 1.5, 3.1)):
		_d.at(Vector3(-3.3, 0, -22.0), 0.15)
		_d.box(Vector3(1.4, 0.7, 2.4), Vector3(0, 0.55, 0), Color("6a4a2c"), Vector3(0, 0, 70))
		_d.cyl(0.55, 0.1, Vector3(0.9, 0.3, 0.6), Color("4a3420"), Vector3(90, 0, 0), 12)
		_d.cyl(0.55, 0.1, Vector3(1.6, 0.06, -1.4), Color("4a3420"), Vector3(0, 0, 0), 12)
		_d.solid(Vector3(1.6, 1.2, 2.6), Vector3(0.3, 0.6, 0))
	# Kırık küpler, dağılmış eşya, düşmüş kirişler (caddenin kenarlarında: alayın yolu açık)
	var bez: Array = []
	for k in 26:
		var sx := -1.0 if k % 2 == 0 else 1.0
		var p := Vector3(sx * rng.randf_range(3.1, 4.1), 0, rng.randf_range(Z1 + 4.0, Z0 - 3.0))     # cephe dibinde: yürüyenlerin ve alayın yolu açık
		var yaw := rng.randf() * TAU
		var ekle: Array = []
		match k % 6:
			0: ekle = [rng.randf_range(60, 90)]
			5: ekle = [rng.randi() % 3]
		if bos_yer.any(func(y: Array) -> bool: return p.distance_to(y[0]) < float(y[1])):
			continue
		_d.at(p, yaw)
		match k % 6:
			0: _kup.append([p, yaw, 1.0 + 0.004 * (float(ekle[0]) - 60.0)])
			1: _d.sack(Vector3.ZERO)
			2: _komur.append([Vector3(0.17, 0.18, 2.4), p + Vector3(0, 0.1, 0), KOMUR, Vector3(2.0, rad_to_deg(yaw) if absf(sin(yaw)) < 0.35 else 12.0, 0)])
			3: _d.basket(Vector3.ZERO, [Color("7c4a26"), Color("5f6832"), Color("9a7a3c")][k % 3])      # soğan, lahana, armut
			4: _yigin(p, 0.62, 26, k)
			5: bez.append([p, yaw, Vector2(1.25, 0.85), [Color("8a3a2e"), Color("3a5074"), Color("b08c42")][ekle[0]]])
	Kir.yer_bezleri(self, bez, 531)
	# Yerde is lekeleri (yanan eşyanın izi)
	for k in 14:
		_d.at(Vector3(rng.randf_range(-3.8, 3.8), 0, rng.randf_range(Z1 + 4.0, Z0 - 3.0)), rng.randf() * TAU)
		if not _is_xf.has("is_yer"):
			_is_xf["is_yer"] = []
		(_is_xf["is_yer"] as Array).append(Cephe.yer_xf(_d._frame.origin + Vector3(0, 0.035 + k * 0.0008, 0), rng.randf_range(1.6, 3.4), k * 1.3, 0.8))
	# Molozların üstünde tüten ateşler (caddenin kenarı)
	for p: Vector3 in [Vector3(-3.6, 0, -16.0), Vector3(3.7, 0, -31.0), Vector3(-3.5, 0, -55.0), Vector3(3.4, 0, -76.0),
			Vector3(3.6, 0, -11.0), Vector3(-3.7, 0, -27.0), Vector3(3.5, 0, -48.0), Vector3(-3.6, 0, -70.0)]:
		_yangin(p, rng.randf() * TAU, not quiet or fires.size() % 2 == 0)
		var l := OmniLight3D.new()
		l.light_color = Color("ff8a3a")
		l.light_energy = 1.2
		l.omni_range = 5.0
		l.position = p + Vector3(0, 1.0, 0)
		add_child(l)


## Taş öbeği: altı dolu tümsek, üstüne oturan taşlar (taşlar _tas'ta toplanır: caddenin bütün molozu tek çoklu ağ)
func _yigin(p: Vector3, r: float, adet: int, tohum: int) -> void:
	var yc := Vector2(r * 1.08, r * 0.95)
	_tumsek.append([p, yc, r * 0.36, float(tohum), TOZ])
	for q in adet:
		var a := q * 2.399 + tohum
		var u := sqrt((q + 0.3) / adet)
		var b := lerpf(0.34, 0.1, u) * (0.75 + 0.5 * absf(sin(q * 5.1 + tohum)))
		var y := p + Vector3(cos(a) * u * r, 0, sin(a) * u * r)
		_tas.append(Transform3D(Basis.from_euler(Vector3(q * 1.3, q * 2.1, q * 0.7)) * Basis.from_scale(Vector3(b, b * 0.72, b * 0.9)), _ustune(y, p, yc, r * 0.36, float(tohum), b * 0.72)))


## Sokakta yanan yığın: alçak moloz halkası, üstüste devrilmiş kömür kirişler (biri molozdan uzanır), aralarından çıkan köz,
## iç içe alev dilleri, duman (tek düz alev levhasıydı; sonra kamp ateşi gibi çatılıydı, alev taşın içinde kalıyordu)
func _yangin(p: Vector3, yaw: float, alevli: bool) -> void:
	# Yıkıntı yığınının üstüne düşen ateş yığının tepesinde yanar (alev molozun içinde kalıyordu)
	for t: Array in _tumsek:
		var q := Basis(Vector3.UP, -float(t[3])) * (p - (t[0] as Vector3))
		p.y = maxf(p.y, Kir.tumsek_h(Vector2(q.x / (t[1] as Vector2).x, q.z / (t[1] as Vector2).y).length()) * float(t[2]) * 0.92)
	var f := Node3D.new()
	f.position = p
	add_child(f)
	var th := fires.size()
	if p.y < 0.08:
		_tumsek.append([p, Vector2(1.05, 0.9), 0.17, yaw, Color("4a433c")])
	for q in (26 if p.y < 0.08 else 0):
		var a := q * 2.399 + th
		var u := lerpf(0.62, 1.12, fmod(q * 0.618, 1.0))
		var b := 0.1 + 0.15 * absf(sin(q * 5.1 + th))
		_tas.append(Transform3D(Basis.from_euler(Vector3(q * 1.3, q * 2.1, q * 0.7)) * Basis.from_scale(Vector3(b, b * 0.72, b * 0.9)), p + Vector3(cos(a) * u, b * 0.16, sin(a) * u * 0.85)))
	# [boy, yer (yerel), yaw°, yatış°]: altta iki kiriş yerde, üstünde ikisi çapraz, biri uzanır
	for k: Array in [[1.9, Vector3(-0.1, 0.14, -0.26), 14.0, 1.5], [1.6, Vector3(0.08, 0.13, 0.28), -11.0, -2.0], [1.75, Vector3(0.12, 0.27, 0.0), 78.0, 5.0], [1.2, Vector3(-0.42, 0.29, 0.05), 104.0, -7.0],
			[1.5, Vector3(0.5, 0.33, -0.12), 38.0, 22.0], [0.8, Vector3(-0.1, 0.36, 0.1), -36.0, 10.0]]:
		var kb := Basis(Vector3.UP, yaw + deg_to_rad(k[2])) * Basis(Vector3.RIGHT, deg_to_rad(k[3]))
		var en := 0.12 + 0.04 * absf(sin(float(k[0]) * 9.0 + th))
		_komur.append([MUTFAK.kalas_xf(Vector3(en, en * 0.95, k[0]), p + Basis(Vector3.UP, yaw) * (k[1] as Vector3), kb), KOMUR.darkened(0.12 * absf(sin(float(k[0]) * 5.0)))])
	var kn := f.get_child_count()
	MUTFAK.koz_yatagi(f, 0.15, 0.5, th + 3)
	(f.get_child(kn) as Node3D).scale *= Vector3(0.42, 1.0, 0.42)      # kül yalnız tümseğin tepesinde (geniş levha kenarları havada kalıyordu)
	if alevli:
		MUTFAK.ates_kume(f, 0.2, 0.44, 1.15, 1.35)
	else:      # sönmeye yüz tutmuş: kirişlerin arasında kısa diller
		MUTFAK.ates_kume(f, 0.22, 0.34, 0.5, 1.2)
	Flame.glow(f, Vector3(0, 0.55, 0), 2.2, 0.3, Color("ffd890"), Color("ff7a20"))
	Vfx.smolder(f, Vector3(0, 0.6, 0), 0.55, alevli, true)
	MUTFAK.kati(f, Vector3(1.1, 0.8, 1.1), Vector3(0, 0.4, 0))
	fires.append(f)


## Devrilmiş hazır model: eğilmiş hâlinin dibi yere oturur. Döner: kuruldu mu
func _devrik(ad: String, p: Vector3, b: Basis, olcek: float, kutu: Vector3) -> bool:
	if not GModel.var_mi(ad):
		return false
	var kb := GModel.kutu(ad)
	var t := Transform3D(b, Vector3.ZERO) * Transform3D(Basis.from_scale(Vector3.ONE * olcek), Vector3(0, -kb.position.y * olcek, 0))
	var dip := (t * kb).position.y
	var n := Node3D.new()
	n.transform = Transform3D(b, p + Vector3(0, -dip - 0.03, 0))
	add_child(n)
	if GModel.koy(n, ad, Vector3.ZERO, 0.0, {"uyum": "olcek", "olcek": olcek}) == null:
		n.free()
		return false
	MUTFAK.kati(self, kutu, p + Vector3(0, kutu.y * 0.5, 0), rad_to_deg(b.get_euler().y))
	return true


## Caddenin sonu: yeniçeri sırası (sınır) ve ardında şehrin devamı.
func _end_line() -> void:
	# Sınır evlerin arkasına kadar uzanır: eskiden yalnız cadde genişliğindeydi, oyuncu son evin yanından dolanıp
	# evlerin arkasındaki boş zemine (içinden geçilen uzak çatılar, dünyanın kenarı) çıkıyordu
	var half := STREET + 6.8
	var blk := Props.solid(self, Vector3(half * 2.0, 4.0, 0.4), Vector3(0, 2.0, Z1 + 1.5), Color.WHITE)
	blk.get_child(0).visible = false
	blk.set_meta("no_climb", true)
	# Evlerin arkası: iki yanda görünmez sınır (sur dibinden caddenin sonuna)
	for sx: float in [-1.0, 1.0]:
		var side := Props.solid(self, Vector3(0.4, 5.0, absf(Z1 + 1.5 - LandWalls.INNER_Z0) + 0.4), Vector3(sx * half, 2.5, (Z1 + 1.5 + LandWalls.INNER_Z0) * 0.5), Color.WHITE)
		side.get_child(0).visible = false
		side.set_meta("no_climb", true)


func _skyline() -> void:
	# Evlerin ardında şehrin çatıları ve duman sütunları; ufukta Ayasofya
	var xf: Array = []
	var cols: Array = []
	for i in 140:
		var sx := -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(sx * rng.randf_range(13.0, 70.0), 0, rng.randf_range(-10.0, -240.0))
		xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.9, 1.6)), p))
		cols.append([Color("d8b89a"), Color("c8a888"), Color("b89878"), Color("e0c8a8")][i % 4])
	Scenery.scatter(self, Scenery.house_mesh(), xf, cols)
	# Koyu (yanan evlerden) ve açık (sönmekte olan) duman sütunları
	for k in 14:
		Scenery.smoke_column(self, Vector3(rng.randf_range(-80, 80), rng.randf_range(4, 10), rng.randf_range(-20, -320)), k % 3 != 0)
	Scenery.hagia_sophia(self, Vector3(-40.0, 0, -520.0), 2.2, false)


## Yağmacılar (kapılar arasında sandık, çuval taşır), kilisenin önünde yaşlı papaz, duvar dibinde oturan halk,
## caddenin sonunda yeniçeriler.
func _people() -> void:
	var doors: Array[Vector3] = []
	for k in 10:
		var sx := -1.0 if k % 2 == 0 else 1.0
		# Yürüyüş noktaları caddenin içinde: kenardaki enkaz şeridinin (x ±2.6–4.1) içinden geçilmesin
		doors.append(Vector3(sx * 2.0, 0, rng.randf_range(Z1 + 6.0, Z0 - 6.0)))
	for i in (0 if quiet else 4):
		var p := Person.new({"coat": [Color("b3262d"), Color("2f5fa8"), Color("6a4a3a"), Color("3a6b3a")][i], "pants": Color("e8e0d0"),
			"hat": "bork" if i % 2 == 0 else "turban", "mustache": true, "beard": i == 3, "skin": Color("d9a07a"), "n": 5290 + i})
		p.set_meta("gderi_tip", "osm_asker")      # G25b: kadro modeli tipi
		p.set_meta("no_talk", true)
		p.set_meta("walker", true)
		p.position = doors[i * 2]
		add_child(p)
		p.carry(["crate", "sack", "basket", "sack"][i])
		var w := Walker.new()
		w.nodes = doors
		w.seed_value = 529 + i
		w.space_owner = self
		w.person = p
		add_child(w)
		looters.append(p)
	# Kilisenin basamağında yaşlı papaz; yanında bir asker nöbette
	var priest := Person.new({"coat": Color("1e1e22"), "robe": Color("1e1e22"), "beard": true, "hat": "kamelaukion", "hair": Color("c8c8c8"),
		"skin": Color("e0b08a"), "n": 5300})
	priest.set_meta("no_talk", true)
	priest.position = Vector3(CHURCH.x + 1.15, 0.3, CHURCH.z - 1.0)      # sökülmüş kapı kanadının üstünde oturuyordu
	priest.rotation.y = PI * 0.5
	add_child(priest)
	priest.set_activity("sit_ground")
	# Fethin nöbetçisi yeniçeridir (burada mızraklı bir Bizans askeri nöbet tutuyordu)
	var nob := Soldier.new(Color("b3262d"), "stand", "bork")
	nob.position = Vector3(CHURCH.x + 2.15, 0, CHURCH.z - 2.5)
	nob.rotation.y = PI * 0.42
	add_child(nob)
	nob.equip("spear")
	# Duvar dibinde oturan halk (sağda, sarayın öncesinde)
	for i in 3:
		var c := Person.new({"coat": [Color("6a5040"), Color("7a8a5a"), Color("5a6a7a")][i], "pants": Color("3a3028"), "skirt": i != 1,
			"hair": Color("3a2a1e"), "hat": "bun" if i == 0 else "none", "n": 5310 + i})
		c.set_meta("gderi_tip", "biz_sivil")      # G25b: kadro modeli tipi
		c.set_meta("no_talk", true)
		c.position = Vector3(3.55, 0, -44.9 - i * 0.85)
		c.rotation.y = -PI * 0.5
		add_child(c)
		c.set_activity("sit_ground")
	# Caddenin sonunu iki nöbetçi tutar, ötekiler iki yanda öbek öbek bekler; ortası alaya açık (sekizi yan yana, dimdik ve
	# aynı duruştaydı; alay aralarından geçiyordu)
	for d: Array in [[Vector3(-2.5, 0, Z1 + 2.3), 10.0], [Vector3(2.5, 0, Z1 + 2.4), -12.0]]:
		var s := Soldier.new(Color("b3262d"), "stand", "bork")
		s.position = d[0]
		s.rotation.y = deg_to_rad(float(d[1]))
		add_child(s)
		s.equip("spear")
	var ob: Array = []
	for d: Array in [[Vector3(-3.75, 0, Z1 + 4.4), Vector3(-3.1, 0, Z1 + 5.0), "arms_folded", Color("2f5fa8")], [Vector3(-2.75, 0, Z1 + 5.45), Vector3(-3.3, 0, Z1 + 4.7), "hands_behind", Color("b3262d")],
			[Vector3(-3.95, 0, Z1 + 5.75), Vector3(-3.2, 0, Z1 + 5.0), "crouch", Color("b3262d")],
			[Vector3(3.7, 0, Z1 + 3.9), Vector3(3.2, 0, Z1 + 4.8), "hands_behind", Color("b3262d")], [Vector3(3.35, 0, Z1 + 5.3), Vector3(3.55, 0, Z1 + 4.3), "arms_folded", Color("2f5fa8")]]:
		var yon: Vector3 = (d[1] as Vector3) - (d[0] as Vector3)
		ob.append([Transform3D(Basis(Vector3.UP, atan2(yon.x, yon.z)), d[0]), {"side": "O", "coat": d[3], "hat": "bork", "arm": "", "pose": d[2]}])
	Crowd.place(self, ob, false, true)
