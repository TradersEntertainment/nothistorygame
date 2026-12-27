extends RefCounted
## ASCI 44: yıkılmış sur molozu ve döküm toprak yığınları. class_name YOK: preload ile kullanılır.
## Gedik rampası taş örgü desenli düz bir levhaydı, tuğla döşenmiş yol gibi okunuyordu (22o, 26o, 32o, 37o). Şimdi engebeli toprak +
## kırık kesme taş, tuğla parçası, harç tozu. YALNIZ GÖRÜNÜŞ: çarpışma ve yürünen yükseklik (SurOyunAg._tumsek) aynıdır.

static var _taslar: Array = []
static var _tas_mat: StandardMaterial3D = null

const TAS_RENK := [Color("a2947c"), Color("8e826e"), Color("b0a38c"), Color("7c7262"), Color("9a8a72")]
const TUGLA_RENK := [Color("8c5440"), Color("7a4a38"), Color("9c6248")]


## Kırık yontma taş: her köşesi ayrı kırılmış prizma (24 köşe, 44 üçgen; düz yüzler). Birim boy, dört çeşit.
static var _kesme: Array = []

## kesme: yontulmuş yapı taşı (yüzleri düzgün, köşeleri az kırık); değilse yıkıntı taşı
static func taslar(kesme := false) -> Array:
	var hazir := _kesme if kesme else _taslar
	if not hazir.is_empty():
		return hazir
	var oy := 0.012 if kesme else 0.07
	for v in 4:
		var rng := RandomNumberGenerator.new()
		rng.seed = 1453 + v * 17
		var k := {}      # köşe (0..7) → [x yüzündeki nokta, y yüzündeki, z yüzündeki]
		for i in 8:
			var s := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
			var c := s * 0.5 + Vector3(rng.randf_range(-oy, oy), rng.randf_range(-oy, oy), rng.randf_range(-oy, oy))
			var kir := rng.randf_range(0.28, 0.42) if rng.randf() < 0.3 else rng.randf_range(0.05, 0.13)
			if kesme:
				kir = rng.randf_range(0.09, 0.15) if i == v else rng.randf_range(0.02, 0.045)
			var dx := Vector3(-s.x * kir, 0, 0)
			var dy := Vector3(0, -s.y * kir * rng.randf_range(0.7, 1.2), 0)
			var dz := Vector3(0, 0, -s.z * kir * rng.randf_range(0.7, 1.2))
			k[i] = [c + dy * 0.6 + dz * 0.6, c + dx * 0.6 + dz * 0.6, c + dx * 0.6 + dy * 0.6]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var uc := func(a: Vector3, b: Vector3, c: Vector3) -> void:
			var n := (b - a).cross(c - a)
			if n.length_squared() < 1e-10:
				return
			if n.dot(a + b + c) < 0.0:
				var t := b
				b = c
				c = t
				n = -n
			for p: Vector3 in [a, c, b]:      # Godot ön yüzü saat yönü
				st.set_normal(n.normalized())
				st.add_vertex(p)
		var dort := func(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
			uc.call(a, b, c)
			uc.call(a, c, d)
		for e in 3:                            # altı yüz
			var u: int = [2, 4, 1][e]
			var w: int = [4, 1, 2][e]
			var m: int = [1, 2, 4][e]
			for y in 2:
				var o := m * y
				dort.call(k[o][e], k[o | u][e], k[o | u | w][e], k[o | w][e])
			# bu eksen boyunca dört kenar
			var f1: int = (e + 1) % 3
			var f2: int = (e + 2) % 3
			for a1 in 2:
				for a2 in 2:
					var o2 := u * a1 + w * a2
					dort.call(k[o2][f1], k[o2 | m][f1], k[o2 | m][f2], k[o2][f2])
		for i in 8:
			uc.call(k[i][0], k[i][1], k[i][2])
		hazir.append(st.commit())
	return hazir


static var _kiriklar: Array = []

## Çekiçle, gülleyle parçalanmış taş: rastgele noktaların dışbükey kabuğu (yassı yüzlü, köşeli, küpe benzemez). Birim boy, üç çeşit.
static func kiriklar() -> Array:
	if not _kiriklar.is_empty():
		return _kiriklar
	for v in 3:
		var rng := RandomNumberGenerator.new()
		rng.seed = 2900 + v * 31
		var p: Array[Vector3] = []
		for i in 14:
			# noktalar küreye eşit dağılır, yarı küp yarı küre bir yüzeye oturtulup sarsılır
			var h := 1.0 - 2.0 * (i + 0.5) / 14.0
			var a := i * 2.39996 + rng.randf_range(-0.35, 0.35)
			var y := Vector3(cos(a) * sqrt(1.0 - h * h), h, sin(a) * sqrt(1.0 - h * h))
			var kup := pow(pow(absf(y.x), 4.0) + pow(absf(y.y), 4.0) + pow(absf(y.z), 4.0), 0.25)
			p.append(y / kup * 0.52 * rng.randf_range(0.76, 1.06))
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for a in 14:
			for b in range(a + 1, 14):
				for c in range(b + 1, 14):
					var n := (p[b] - p[a]).cross(p[c] - p[a]).normalized()
					var d := n.dot(p[a])
					if d < 0.0:
						n = -n
						d = -d
					var kabuk := true
					for q in 14:
						if q != a and q != b and q != c and n.dot(p[q]) > d + 1e-5:
							kabuk = false
							break
					if not kabuk:
						continue
					var ters := (p[b] - p[a]).cross(p[c] - p[a]).dot(n) > 0.0      # Godot ön yüzü saat yönü
					for k: int in ([a, c, b] if ters else [a, b, c]):
						st.set_normal(n)
						st.add_vertex(p[k])
		_kiriklar.append(st.commit())
	return _kiriklar


## Molozun taş dokusu (gözenek, kalem izi, leke); doku taşın kendisine bağlı, taşınan yığında kaymaz
static var _kirik_m: Material      # bir kez kurulduysa hazır (uçan parça patlama anında doku ürettirmez: vfx.gd _kirik)

static func kirik_mat() -> Material:
	if _kirik_m == null:
		_kirik_m = load("res://scripts/level/karadan_kit.gd").yontma_mat(true)
	return _kirik_m


static func tas_mat() -> StandardMaterial3D:
	if _tas_mat == null or (_tas_mat.next_pass != null) != Props.outlines:
		_tas_mat = Dressing._material().duplicate() as StandardMaterial3D
		_tas_mat.vertex_color_is_srgb = true
	return _tas_mat


static func toprak_mat(c: Color) -> Material:
	return load("res://scripts/world/ist/sur_gorunus.gd")._moloz_mat(c)


## Taş serpmesi: yerler [Vector3 konum, boy, tuğla mı] listesi (Transform3D de olur: yeri ve boyu alınır, taş sayılır; hipodrom ve
## liman taşları böyle geliyor, tür uyuşmazlığından hiç çizilmiyordu). Dört ağ, dört çizim.
static func serp(parent: Node3D, yerler: Array, rng: RandomNumberGenerator, ad := "Tas_Moloz", ton := Color.WHITE) -> void:
	var xf := [[], [], [], []]
	var rk := [[], [], [], []]
	for yer in yerler:
		var y: Array = [(yer as Transform3D).origin, (yer as Transform3D).basis.get_scale().x, false] if yer is Transform3D else yer
		var i := rng.randi() % 4
		var b: float = y[1]
		var tugla: bool = y[2]
		var olc := Vector3(b * 1.5, b * 0.24, b * 1.0) if tugla else Vector3(b * rng.randf_range(1.0, 1.5), b * rng.randf_range(0.6, 0.85), b * rng.randf_range(0.75, 1.05))
		var eg := 0.9 if tugla else 0.42
		var ba := Basis.from_euler(Vector3(rng.randf_range(-eg, eg), rng.randf() * TAU, rng.randf_range(-eg, eg))) * Basis.from_scale(olc)
		if tugla:
			i = 0      # tuğla ve taşların dörtte biri yontulmuş parça, gerisi biçimsiz kırık (hepsi küptü)
		(xf[i] as Array).append(Transform3D(ba, (y[0] as Vector3) + Vector3(0, olc.y * rng.randf_range(0.12, 0.42), 0)))
		var pal: Array = TUGLA_RENK if tugla else TAS_RENK
		(rk[i] as Array).append((pal[rng.randi() % pal.size()] as Color).darkened(rng.randf() * 0.22).lightened(0.08) * ton)
	for i in 4:
		if (xf[i] as Array).is_empty():
			continue
		var mi: MultiMeshInstance3D = Scenery.scatter(parent, taslar()[0] if i == 0 else kiriklar()[i - 1], xf[i], rk[i], kirik_mat())
		mi.name = "%s%d" % [ad, i]
		mi.set_meta("no_walk", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## Surdan kopmuş duvar parçaları: her biri ayrı kırık (eğik kopmuş uçlar, düşmüş taşlar, sarkan harç, tozlu üst). Merkezi ortada.
## Hepsi iki sıra taş + iki sıra tuğla bloktu, yamaca aynı damga basılmış gibi okunuyordu.
## [sıralar alttan yukarı (t taş, b tuğla hatıl, k kemer parçası, m salt harçlı moloz), en, kalınlık, sol ucun yatıklığı, sağ ucunki, arka yüzü de taş mı]
const PARCA := [["ttbt", 2.7, 1.0, 0.42, 0.16, true], ["tt", 1.25, 0.8, 0.1, 0.45, false], ["bb", 1.5, 0.75, 0.3, 0.3, true], ["tttbt", 1.1, 0.95, 0.1, 0.24, true],
	["bttt", 2.2, 0.9, 0.04, 0.72, true], ["m", 1.3, 1.1, 0.0, 0.0, false], ["k", 1.9, 0.68, 0.0, 0.0, false], ["tbt", 1.9, 0.42, 0.26, 0.5, false]]
const PARCA_SIRA := [0, 3, 5, 1, 6, 7, 2, 4, 1, 5, 3, 7, 2, 6, 0, 4]      # yan yana gelenler hep başka biçim
const HARC := Color("857a68")
const TOZ := Color("66563f")

static func parca_turu(i: int) -> int:
	return PARCA_SIRA[i % PARCA_SIRA.size()]


static var _parca: Array = []
static func duvar_parcalari() -> Array:
	if _parca.is_empty():
		for v in PARCA.size():
			_parca.append(_parca_kur(v))
	return _parca


static func _parca_kur(v: int) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5300 + v * 19
	var t: Array = PARCA[v]
	var katlar: String = t[0]
	var en: float = t[1]
	var kal: float = t[2]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tas := func() -> Color: return (TAS_RENK[rng.randi() % 5] as Color).darkened(0.16 + rng.randf() * 0.3) * Color(0.88, 0.81, 0.71)
	var tugla := func() -> Color: return (TUGLA_RENK[rng.randi() % 3] as Color).darkened(0.14 + rng.randf() * 0.32)
	var harc := func() -> Color: return HARC.darkened(0.06 + rng.randf() * 0.26)
	var yamuk := func(k: float) -> Basis: return Basis.from_euler(Vector3(rng.randf_range(-k, k), rng.randf_range(-k, k), rng.randf_range(-k, k)))
	if katlar == "k":      # kemer parçası: ışınsal dizilmiş tuğlalar, sırtında birkaç taş
		for i in 22:
			var a := 0.42 + i * 0.094
			var r := 1.04 + rng.randf_range(-0.02, 0.03)
			var uc := 1.0 if i > 2 and i < 19 else rng.randf_range(0.5, 0.85)
			_ekle(st, taslar(true)[i % 4], Transform3D(Basis(Vector3.BACK, a - PI * 0.5) * (yamuk.call(0.03) as Basis) * Basis.from_scale(Vector3(0.062, 0.36 * uc, kal * rng.randf_range(0.86, 1.0))),
				Vector3(cos(a) * r, sin(a) * r - 0.86, 0)), tugla.call(), 0.3)
		for i in 6:
			var a := 0.75 + i * 0.27
			_ekle(st, kiriklar()[i % 3], Transform3D(Basis(Vector3.BACK, a - PI * 0.5) * (yamuk.call(0.2) as Basis) * Basis.from_scale(Vector3(0.4, rng.randf_range(0.26, 0.44), kal * 0.9)), Vector3(cos(a) * 1.33, sin(a) * 1.33 - 0.86, 0)),
				tas.call() if i % 2 else harc.call(), 0.34)
		return st.commit()
	if katlar == "m":      # duvarın içi: kireç harcıyla yumrulaşmış moloz, içinde gömülü tuğla ve taş
		for i in 11:
			var y := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.8, 0.8), rng.randf_range(-1, 1))
			var b := rng.randf_range(0.34, 0.78)
			_ekle(st, kiriklar()[i % 3], Transform3D(Basis.from_euler(y * 3.0) * Basis.from_scale(Vector3(b, b * 0.8, b * 0.9)), y * Vector3(en * 0.32, 0.3, kal * 0.3)), tas.call() if i % 4 == 3 else harc.call(), 0.36)
		for i in 9:
			var y := Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.2, 1), rng.randf_range(-0.3, 1)).normalized()
			_ekle(st, taslar(true)[i % 4], Transform3D((yamuk.call(0.8) as Basis) * Basis.from_scale(Vector3(0.3, 0.055, 0.26)), y * Vector3(en * 0.42, 0.42, kal * 0.42)), tugla.call(), 0.3)
		return st.commit()
	var boy := 0.0
	for q in katlar:
		boy += 0.31 if q == "t" else 0.36
	var y := -boy * 0.5
	for q in katlar:
		var h := (y + boy * 0.5) / boy      # uçlar basamak basamak değil, çatlak boyunca eğik kopar
		var sol := -en * 0.5 + en * float(t[3]) * h + rng.randf_range(0.0, 0.2)
		var sag := en * 0.5 - en * float(t[4]) * h - rng.randf_range(0.0, 0.2)
		if q == "t":
			for yz: float in ([1.0, -1.0] if t[5] else [1.0]):
				var x := sol
				while x < sag - 0.16:
					var l := minf(rng.randf_range(0.34, 0.78), sag - x)
					var uc := x == sol or x + l > sag - 0.05
					var yer := Vector3(x + l * 0.5, y + 0.155, yz * (kal * 0.5 - 0.19) + rng.randf_range(-0.035, 0.035))
					if uc and rng.randf() < 0.6:      # uçtaki taş kırık
						_ekle(st, kiriklar()[rng.randi() % 3], Transform3D((yamuk.call(0.3) as Basis) * Basis.from_scale(Vector3(l * 1.05, 0.31, 0.4)), yer), tas.call(), 0.3)
					elif rng.randf() < (0.88 if yz > 0.0 else 0.7):      # kimi taş yerinden düşmüş: içi görünür
						_ekle(st, taslar(rng.randf() < 0.7)[rng.randi() % 4], Transform3D((yamuk.call(0.035) as Basis) * Basis.from_scale(Vector3(l - 0.03, rng.randf_range(0.265, 0.29), 0.38)), yer), tas.call(), 0.3)
					x += l
			y += 0.31
		else:
			for s in 4:
				var x := sol + rng.randf_range(-0.2, 0.16)
				while x < sag - 0.1:
					if rng.randf() < 0.93:
						_ekle(st, taslar(true)[rng.randi() % 4], Transform3D((yamuk.call(0.02) as Basis) * Basis.from_scale(Vector3(rng.randf_range(0.3, 0.345), 0.06, kal * rng.randf_range(0.8, 1.02))), Vector3(x + 0.18, y + 0.045 + s * 0.09, rng.randf_range(-0.03, 0.03))), tugla.call(), 0.26)
					x += 0.36
			y += 0.36
	# İçi: harçlı moloz; kopuk uçlardan ve düşen taşların yerinden görünür, uçlarda sarkar
	for i in 7:
		var u := (i - 3) / 3.0
		var x0 := -en * 0.5 + en * float(t[3]) * 0.5
		var x1 := en * 0.5 - en * float(t[4]) * 0.5
		_ekle(st, kiriklar()[i % 3], Transform3D(Basis.from_euler(Vector3(rng.randf() * 0.4, rng.randf() * TAU, 0)) * Basis.from_scale(Vector3(kal * 0.66, boy * rng.randf_range(0.6, 0.9), kal * 0.66)),
			Vector3(lerpf(x0, x1, u * 0.5 + 0.5), rng.randf_range(-0.12, 0.02) * boy, 0 if t[5] else -kal * 0.12)), harc.call(), 0.3)
	# Yüzde kalan harç: derz boyunca topak ve sıva kalıntısı
	for i in 12:
		var hx := rng.randf_range(-0.42, 0.42)
		var hy := rng.randf_range(-0.5, 0.4)
		if hx < -0.5 + float(t[3]) * (hy + 0.5) + 0.08 or hx > 0.5 - float(t[4]) * (hy + 0.5) - 0.08:
			continue
		_ekle(st, kiriklar()[i % 3], Transform3D((yamuk.call(0.3) as Basis) * Basis.from_scale(Vector3(rng.randf_range(0.1, 0.34), rng.randf_range(0.04, 0.12), 0.05)), Vector3(hx * en, hy * boy, kal * 0.5 - 0.005)), harc.call(), 0.2)
	return st.commit()


## toz: üstte kalan yüzlere (parça arkaya yatık durur: yerel +z ve +y) toprak sıvanır
static func _ekle(st: SurfaceTool, ag: Mesh, xf: Transform3D, renk: Color, toz := 0.0) -> void:
	var arr: Array = ag.surface_get_arrays(0)      # taş ağları sırasızdır (indeks yok)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	for i in v.size():
		var nn := (xf.basis * n[i]).normalized()
		var p := xf * v[i]
		var k := toz * (0.45 + 0.9 * maxf(maxf(nn.z, nn.y) - 0.3, 0.0) + 0.45 * sin(p.x * 5.1 + p.y * 3.7) * sin(p.z * 4.3 + p.y * 2.9 + 1.0))
		st.set_color(renk.lerp(TOZ, clampf(k, 0.0, 0.75)))
		st.set_normal(nn)
		st.add_vertex(p)


## Parçaların hepsi tek ağ, tek çizim
static func parcalar(parent: Node3D, xf: Array) -> void:
	if xf.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in xf.size():
		st.append_from(duvar_parcalari()[parca_turu(i)], 0, xf[i])
	var mi := MeshInstance3D.new()
	mi.name = "Tas_DuvarParcasi"
	mi.mesh = st.commit()
	mi.material_override = tas_mat()
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)


## Yontulmuş yapı taşları (şantiye yığını, basamak, lento): liste [[Vector3 taban ortası, Vector3 boy, float yaw°, Color], …]. Köşeleri
## kırık dört ağ, dört çizim; çarpışması çağıranın.
static func blok(parent: Node3D, liste: Array, ad := "Tas_Blok") -> void:
	var xf := [[], [], [], []]
	var rk := [[], [], [], []]
	for n in liste.size():
		var l: Array = liste[n]
		var boy: Vector3 = l[1]
		var i := n % 4
		var ba := Basis(Vector3.UP, deg_to_rad(float(l[2]))) * Basis.from_scale(boy * 1.04)
		(xf[i] as Array).append(Transform3D(ba, (l[0] as Vector3) + Vector3(0, boy.y * 0.5, 0)))
		(rk[i] as Array).append(l[3])
	for i in 4:
		if (xf[i] as Array).is_empty():
			continue
		var mi: MultiMeshInstance3D = Scenery.scatter(parent, taslar(true)[i], xf[i], rk[i], tas_mat())
		mi.name = "%s%d" % [ad, i]
		mi.set_meta("no_walk", true)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


static func _nz(tohum: int, sik: float) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = tohum
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = sik
	n.fractal_octaves = 3
	return n


static var RAMPA_IPUCU := Color("a89a84").srgb_to_linear()


## Rampada çıkıp inenlerin çamurdaki ayak izleri: iki üç sıra, topuk ve taban ayrı, yokuş yönünde. Tek çizim
static var _iz_mat: StandardMaterial3D
static func _ayak_izi(parent: Node3D, x: float, z0: float, z1: float, yol: Callable, yy: Callable, taban: Callable, tohum: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum + 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 0
	for sira in 5:
		var z := z0 + rng.randf_range(0.2, 1.0)
		var kay := rng.randf_range(-0.75, 0.75)
		var sol := 1.0
		while z < z1 - 0.3:
			z += rng.randf_range(0.5, 0.68)
			sol = -sol
			# eksen: yol uzaklığının en küçük olduğu x
			var xm := 0.0
			var en := INF
			for k in 13:
				var q: float = yol.call(-1.8 + k * 0.3, z)
				if q < en:
					en = q
					xm = -1.8 + k * 0.3
			var xl := xm + kay + sol * 0.11 + rng.randf_range(-0.05, 0.05)
			if rng.randf() < 0.22 or float(yy.call(xl, z)) - float(taban.call(z)) < 0.2:
				continue
			var ya: float = yy.call(xl, z - 0.13)
			var yb: float = yy.call(xl, z + 0.13)
			if absf(ya - yb) > 0.3:
				continue
			var ileri := Vector3(sol * 0.12 + rng.randf_range(-0.1, 0.1), (yb - ya) / 0.26, 1.0).normalized() * (1.0 if sira % 2 else -1.0)
			var yan := Vector3(1.0, (float(yy.call(xl + 0.1, z)) - float(yy.call(xl - 0.1, z))) / 0.2, 0.0).normalized()
			var nr := ileri.cross(yan).normalized()
			if nr.y < 0.0:
				nr = -nr
			var o := Vector3(x + xl, (ya + yb) * 0.5, z) + nr * 0.018
			var koyu := rng.randf_range(0.3, 0.55)
			for p: Array in [[0.055, 0.052, 0.09], [-0.085, 0.036, 0.045]]:      # taban, topuk: [ileri, yarı en, yarı boy]
				for k in 9:
					var a := TAU * k / 8.0
					st.set_normal(nr)
					st.set_color(Color(0.09, 0.07, 0.055, 0.0))
					st.add_vertex(o + ileri * (float(p[0]) + sin(a) * float(p[2]) * 1.35) + yan * cos(a) * float(p[1]) * 1.35)
				for k in 9:
					var a := TAU * k / 8.0
					st.set_normal(nr)
					st.set_color(Color(0.09, 0.07, 0.055, koyu))
					st.add_vertex(o + ileri * (float(p[0]) + sin(a) * float(p[2])) + yan * cos(a) * float(p[1]))
				st.set_normal(nr)
				st.set_color(Color(0.12, 0.095, 0.075, koyu))
				st.add_vertex(o + ileri * float(p[0]))
				for k in 8:
					for t: int in [n + k, n + k + 1, n + 9 + k, n + k + 1, n + 10 + k, n + 9 + k, n + 9 + k, n + 10 + k, n + 18]:
						st.add_index(t)
				n += 19
	if n == 0:
		return
	if _iz_mat == null:
		_iz_mat = StandardMaterial3D.new()
		_iz_mat.vertex_color_use_as_albedo = true
		_iz_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_iz_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_iz_mat.roughness = 1.0
		_iz_mat.metallic_specular = 0.0
	var mi := MeshInstance3D.new()
	mi.name = "Iz_Rampa"
	mi.mesh = st.commit()
	mi.material_override = _iz_mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)


## Boy kesitli tümseğin görünen yüzü. y_al(x yerel, z) → çarpışma yüzünün yüksekliği; taban(z) → çevre zemin; hw + omuz: yarı en.
## moloz: kırık sur taşı bol; değilse döküm toprak (az taş, birkaç dal).
static func tumsek(parent: Node3D, x: float, z0: float, z1: float, hw: float, omuz: float, y_al: Callable, taban: Callable, col: Color,
		ad: String, moloz: bool, yelpaze := 0.0) -> MeshInstance3D:
	var dolgu := not moloz and ad != "Toprak_Rampa"      # hendeğe doldurulan toprak set (Trakya yolunun rampası eskisi gibi)
	var tohum := 700 + int(absf(z0) * 7.0) + int(absf(x))
	var nz := _nz(tohum, 0.45)
	var ny := _nz(tohum + 3, 0.16)
	var W0 := hw + omuz + 0.7
	var W := W0 + yelpaze
	var adim := 0.3 if moloz else 0.42
	var nx := maxi(8, int(W * 2.0 / adim))
	var nz_ := maxi(6, int((z1 - z0) / adim))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Çiğnenen yolun ekseninden uzaklık (0 orta … 1+ dışarısı): kıvrılır, eni değişir
	var yol := func(xl: float, z: float) -> float:
		return absf(xl + ny.get_noise_2d(z * 1.6, 40.0) * 2.6) / (0.75 + 0.7 * absf(ny.get_noise_2d(z * 3.0, 90.0)))
	# Yağmur yarığı (0…1): yamaç aşağı (z boyunca) kıvrılarak inen dar oluklar; yolun üstünde yok
	var yarik := func(xl: float, z: float) -> float:
		var s := xl + ny.get_noise_2d(z * 2.6, 140.0) * 1.7
		var o := 1.0 - minf(1.0, absf(nz.get_noise_2d(s * 1.25, z * 0.16 + 200.0)) * 7.0)
		return o * smoothstep(0.9, 2.0, float(yol.call(xl, z))) * smoothstep(-0.25, 0.1, ny.get_noise_2d(xl * 1.5 + 60.0, z * 1.5))
	var yy := func(xl: float, z: float) -> float:
		var tb: float = taban.call(z)
		var y: float = y_al.call(xl, z)
		var kk := clampf((y - tb) / 0.5, 0.0, 1.0)             # eteklerde engebe söner, zemine oturur
		var u := absf(xl) / W
		return y + (nz.get_noise_2d(xl * 2.2, z * 2.2) * 0.1 + 0.015) * kk + (ny.get_noise_2d(xl * 2.0, z * 2.0) * 0.16 * smoothstep(0.35, 0.7, u)) * kk \
				- (0.09 * smoothstep(W0 * 0.8, W0, absf(xl)) + 0.2 * smoothstep(W0, W0 + 0.5, absf(xl))) * (1.0 - kk) + ny.get_noise_2d(xl * 7.0, z * 7.0) * 0.09 * (1.0 - kk) \
				- (float(yarik.call(xl, z)) * (0.17 if moloz else 0.11) * kk if moloz or dolgu else 0.0)      # kenarı girintili (pergelle çizilmiş gibiydi)
	var ys := PackedFloat32Array()
	for j in nz_ + 1:
		var z := lerpf(z0, z1, float(j) / nz_)
		for i in nx + 1:
			ys.append(yy.call(lerpf(-W, W, float(i) / nx), z))
	# Hendek dudağında yan yüz duvarın içine girer: dudağın hemen ardındaki sıra komşusunun alçak yüksekliğini alır
	# (levhalar atlanınca dolgunun ucunda tırtıklı, havada duran parçalar kalıyordu)
	var ham := ys.duplicate()
	for j in nz_:
		for i in nx + 1:
			var p0 := j * (nx + 1) + i
			var p1 := p0 + nx + 1
			if ham[p0] - ham[p1] > 0.8:
				ys[p0] = ham[p1]
			elif ham[p1] - ham[p0] > 0.8:
				ys[p1] = ham[p0]
	for j in nz_ + 1:
		for i in nx + 1:
			var xl := lerpf(-W, W, float(i) / nx)
			var z := lerpf(z0, z1, float(j) / nz_)
			# Sırtta çiğnenmiş, çamurlu bir iz: kıvrılır, eni değişir (tek ton gri şerit gibi duruyordu); köşe rengi ipucuyla çarpılır
			var renk := Color.WHITE
			if moloz:      # üç ayrı toprak: kahve yamaç, akmış kireç harcı ve taş unu, çiğnenmiş koyu çamur; yarığın dibi nemli
				var iz: float = float(yol.call(xl, z)) + nz.get_noise_2d(xl * 3.0, z * 3.0) * 0.5
				var harc := smoothstep(0.0, 0.2, nz.get_noise_2d(xl * 0.62 + 70.0, z * 0.34) + nz.get_noise_2d(xl * 3.4, z * 2.0) * 0.22)
				var tug := smoothstep(0.16, 0.34, nz.get_noise_2d(xl * 0.8 - 90.0, z * 0.6)) * (1.0 - harc)
				renk = Color("68533c").lerp(Color("877c69"), harc * 0.8).lerp(Color("75543f"), tug * 0.4)
				renk = renk.lerp(Color("625244"), 0.85 * (1.0 - smoothstep(0.35, 1.5, iz)))
				renk = renk.darkened(0.34 * float(yarik.call(xl, z)))
				var ton := 0.94 + ny.get_noise_2d(xl * 4.0, z * 4.0) * 0.4
				renk = Color(renk.r * ton, renk.g * ton, renk.b * ton).srgb_to_linear()
				renk = Color(minf(renk.r / RAMPA_IPUCU.r, 1.0), minf(renk.g / RAMPA_IPUCU.g, 1.0), minf(renk.b / RAMPA_IPUCU.b, 1.0))
			elif dolgu:      # sepet sepet dökülmüş toprak: kuru açık, kızıl kil ve nemli koyu yamalar; ortada çiğnenmiş çamur yol
				var iz: float = float(yol.call(xl, z)) + nz.get_noise_2d(xl * 3.0, z * 3.0) * 0.5
				var kuru := smoothstep(-0.02, 0.24, nz.get_noise_2d(xl * 0.9 + 70.0, z * 0.7) + nz.get_noise_2d(xl * 3.4, z * 3.0) * 0.2)
				var kil := smoothstep(0.1, 0.3, nz.get_noise_2d(xl * 0.8 - 90.0, z * 0.9)) * (1.0 - kuru)
				renk = Color("76634a").lerp(Color("988666"), kuru * 0.85).lerp(Color("84604a"), kil * 0.6)      # gece de toprak okunsun
				renk = renk.lerp(Color("645445"), 0.8 * (1.0 - smoothstep(0.35, 1.5, iz)))
				renk = renk.darkened(0.26 * float(yarik.call(xl, z)))
				renk = renk.srgb_to_linear()
				renk = Color(minf(renk.r / RAMPA_IPUCU.r, 1.0), minf(renk.g / RAMPA_IPUCU.g, 1.0), minf(renk.b / RAMPA_IPUCU.b, 1.0))
			st.set_color(renk)
			st.add_vertex(Vector3(x + xl, ys[j * (nx + 1) + i], z))
	for j in nz_:
		for i in nx:
			var a := j * (nx + 1) + i
			# Çevre zemin z boyunca bir anda düşünce (hendek dudağı) setin yanında dudaktan dibe dikey gri bir levha geriliyordu:
			# orada hendeğin kendi duvarı var, levha örülmez (26o, 22o, 20 hendek dolgusu)
			if absf(ys[a] - ys[a + nx + 1]) > 0.8 or absf(ys[a + 1] - ys[a + nx + 2]) > 0.8:
				continue
			var b := a + 1
			var c := a + nx + 1
			var d := c + 1
			for q: int in ([a, b, d, a, d, c] if (i + j) % 2 == 0 else [a, b, c, b, d, c]):
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = st.commit()
	# Ovanın toprak dili (çakıl, çatlak): eski moloz dokusu eğimde mermer damarı gibi uzuyor, gece açık gri örtü okunuyordu
	# Moloz rampada ton köşe renginden gelir (ipucu yalnız üst sınır); yuvarlak çakıl dokusu kısılı: her yer aynı çakıl okunuyordu
	if moloz or dolgu:
		preload("res://scripts/level/zemin.gd").kutu_zemin(mi, RAMPA_IPUCU.linear_to_srgb(), "kusatma", {"c_kaya": Color("574a3a"), "c_cakil": Color("7d705d"), "cakil_carpan": 0.1})
	else:
		preload("res://scripts/level/zemin.gd").kutu_zemin(mi, Color("54452f"), "kusatma", {"c_kaya": Color("574a3a")})
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	if moloz or dolgu:
		_ayak_izi(parent, x, z0, z1, yol, yy, taban, tohum)
	# taşlar: sırtta küçük kırıklar (yürünen yer), omuz ve eteklerde iri bloklar
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum + 11
	var alan := (z1 - z0) * W * 2.0
	var yer: Array = []
	for i in int(alan * (1.5 if moloz else 0.16)):
		var xl := rng.randf_range(-W, W) * 0.97
		var z := rng.randf_range(z0, z1)
		var y: float = yy.call(xl, z)
		var tb: float = taban.call(z)
		# İri taşlar öbek öbek (hep kenarda, bordür gibi sıralanıyordu); çiğnenen orta şeritte yalnız ufak kırık
		var kenar := smoothstep(0.02, 0.3, nz.get_noise_2d(xl * 0.9 + 31.0, z * 0.9)) * smoothstep(0.5, 1.4, absf(xl))
		if moloz and kenar < 0.05 and rng.randf() < 0.45:
			continue
		if y - tb < 0.05 and rng.randf() < 0.55:
			continue
		if absf(float(yy.call(xl, z + 0.3)) - float(yy.call(xl, z - 0.3))) > 1.0:
			continue      # dudağın dikey yüzünde taş havada asılı kalıyordu
		var tugla := moloz and rng.randf() < 0.24
		var boy := rng.randf_range(0.12, 0.26) if tugla else lerpf(rng.randf_range(0.08, 0.24), rng.randf_range(0.22, 0.72), kenar * rng.randf_range(0.3, 1.0))
		yer.append([Vector3(x + xl, y, z), boy, tugla])
	serp(parent, yer, rng, ad + "_Tas")
	return mi


## Yanları yayvan toprak set (kutu yerine): w boyunca x, d derinlik z, tepe h. pos: dipteki orta nokta. Yalnız görünüş.
static func toprak_set(parent: Node3D, w: float, h: float, d: float, pos: Vector3, col: Color, tohum := 5, tasli := true) -> MeshInstance3D:
	var nz := _nz(tohum, 0.5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := w * 0.5 + h * 0.7
	var D := d * 0.5 + h * 0.75
	var nx := maxi(12, int(L * 2.0 / 0.22))
	var nk := 20
	var boy := PackedFloat32Array()
	for j in nk + 1:
		for i in nx + 1:
			var x := lerpf(-L, L, float(i) / nx)
			var z := lerpf(-D, D, float(j) / nk)
			var g := nz.get_noise_2d(x * 1.7, z * 1.7)
			# Köşeler yuvarlak, sırt inişli çıkışlı, yüzde akıntı ve kesek (iki eksenin büyüğüyle kurulunca köşeli takoz duruyordu)
			var e := Vector2(maxf(absf(z) - d * 0.26, 0.0) / (D - d * 0.26), maxf(absf(x) - w * 0.38, 0.0) / (L - w * 0.38)).length()
			var y := h * (1.0 - smoothstep(0.0, 1.0, clampf(e + (g * 0.34 + 0.16 * nz.get_noise_2d(x * 4.5, 70.0)) * minf(e, 1.0), 0.0, 1.0))) * (1.0 + 0.1 * nz.get_noise_2d(x * 1.1, 40.0))
			y += (g * 0.13 + 0.1 * nz.get_noise_2d(x * 7.0, z * 7.0)) * (1.0 - smoothstep(0.75, 1.0, e))
			boy.append(y - 0.06 * smoothstep(0.8, 1.0, e))
			st.add_vertex(Vector3(x, boy[-1], z))
	for j in nk:
		for i in nx:
			var a := j * (nx + 1) + i
			var c := a + nx + 1
			for q: int in [a, a + 1, c + 1, a, c + 1, c]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Toprak_Set"
	mi.set_meta("yukselti", [L, D, nx, nk, boy])
	mi.mesh = st.commit()
	mi.material_override = toprak_mat(col)
	mi.position = pos
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	if not tasli:      # çağıran birçok setin taşını tek serpmede toplar
		return mi
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var yer: Array = []
	for i in int(w * 3.0):
		var x := rng.randf_range(-L, L) * 0.95
		var on := rng.randf() < 0.5
		yer.append([pos + Vector3(x, 0.0, (1.0 if on else -1.0) * (D - rng.randf_range(0.0, 0.25))), rng.randf_range(0.08, 0.24), false])
	serp(parent, yer, rng, "Tas_Set")
	return mi


## Toprak setin görünen yüzü bu noktada kaç metre (dünya y). Setin dışında `yoksa` döner. Setin üstüne basan herkes bunu sorar:
##   var zemin := func(x: float, z: float) -> float: return Moloz.set_y(sete, x, z, 0.0)
static func set_y(sete: Node3D, x: float, z: float, yoksa := 0.0) -> float:
	if not is_instance_valid(sete) or not sete.has_meta("yukselti") or not sete.is_inside_tree():
		return yoksa
	var m: Array = sete.get_meta("yukselti")
	var p := sete.global_transform.affine_inverse() * Vector3(x, sete.global_position.y, z)
	var u := (p.x / float(m[0]) * 0.5 + 0.5) * int(m[2])
	var v := (p.z / float(m[1]) * 0.5 + 0.5) * int(m[3])
	if u < 0.0 or v < 0.0 or u >= int(m[2]) or v >= int(m[3]):
		return yoksa
	var h: PackedFloat32Array = m[4]
	var en := int(m[2]) + 1
	var k := int(v) * en + int(u)
	var y := lerpf(lerpf(h[k], h[k + 1], fposmod(u, 1.0)), lerpf(h[k + en], h[k + en + 1], fposmod(u, 1.0)), fposmod(v, 1.0))
	return maxf(sete.global_position.y + y, yoksa)


## Kaba doldurulmuş toprak, kum: kabın ağzında hafif bombeli, pütürlü yüz; üstünde ufak kesekler. pos = ağız düzleminin ortası.
static func dolgu(parent: Node3D, pos: Vector3, r: float, bombe: float, col: Color, kesek := 14, tohum := 3) -> Node3D:
	var n := Node3D.new()
	n.name = "Dolgu"
	n.position = pos
	parent.add_child(n)
	var nz := _nz(tohum, 1.0)
	var y := func(x: float, z: float) -> float:
		var u := minf(Vector2(x, z).length() / r, 1.0)
		return bombe * _kabarti(u, r) + nz.get_noise_2d(x * 9.0 / r, z * 9.0 / r) * r * 0.07 + nz.get_noise_2d(x * 34.0 / r, z * 34.0 / r) * r * 0.035
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var H := 9
	var S := 26
	for h in H + 1:
		var u := pow(float(h) / H, 0.8)
		for k in S + 1:
			var a := TAU * k / S
			var v := Vector3(cos(a) * u * r, 0, sin(a) * u * r)
			v.y = y.call(v.x, v.z) - (r * 0.12 if h == H else 0.0)
			if r >= 0.5:      # yere dökülmüş yığının eteği girintili
				var kf := 1.0 + 0.3 * u * u * nz.get_noise_2d(cos(a) * 2.6 + 9.0, sin(a) * 2.6)
				v.x *= kf
				v.z *= kf
			var e := r * 0.03
			st.set_normal(Vector3(y.call(v.x - e, v.z) - y.call(v.x + e, v.z), 2.0 * e, y.call(v.x, v.z - e) - y.call(v.x, v.z + e)).normalized())
			st.set_color(col.lightened(0.10 * maxf(0.0, nz.get_noise_2d(v.x * 60.0 / r, v.z * 60.0 / r))).darkened(0.16 * maxf(0.0, nz.get_noise_2d(v.z * 22.0 / r, v.x * 22.0 / r)) + 0.22 * pow(u, 6.0)))
			st.add_vertex(v)
	for h in H:
		for k in S:
			var a := h * (S + 1) + k
			var c := a + S + 1
			for q: int in [a, c, c + 1, a, c + 1, a + 1]:
				st.add_index(q)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = tas_mat() if r < 0.9 else toprak_mat(col)      # büyük yığın çevresindeki toprakla aynı dokuda (düz boyalı tepeydi)
	mi.set_meta("no_walk", true)
	n.add_child(mi)
	if kesek > 0:
		var rng := RandomNumberGenerator.new()
		rng.seed = tohum
		var xf: Array = []
		var rk: Array = []
		for i in kesek:
			var a := rng.randf() * TAU
			var u := sqrt(rng.randf()) * 0.82
			var b := minf(r * 0.5, 0.42) * rng.randf_range(0.16, 0.42)      # büyük yığında da avuç içi kadar kesek
			var q := Vector3(cos(a) * u * r, 0, sin(a) * u * r)
			q.y = y.call(q.x, q.z) + b * 0.12
			xf.append(Transform3D(Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0)) * Basis.from_scale(Vector3(b, b * 0.7, b * 0.85)), q))
			rk.append(col.lightened(rng.randf() * 0.12).darkened(rng.randf() * 0.18))
		Scenery.scatter(n, kiriklar()[1], xf, rk, tas_mat()).set_meta("no_walk", true)
	return n


## Yığının kesiti (u: 0 tepe, 1 kenar): kapta bombe; yere dökülmüşse (r ≥ 0,5) eteği yayılır
static func _kabarti(u: float, r: float) -> float:
	return 1.0 - u * u if r < 0.5 else 0.4 * (1.0 - u * u) + 0.6 * (1.0 - smoothstep(0.0, 1.0, u))


## Savrulan ya da dökülmüş bir yığın toprak: kesek kesek, r yarıçaplı yassı öbek. Konumu taşınabilir (kök düğüm).
static func topak(parent: Node3D, pos: Vector3, r: float, col: Color, tohum := 3) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	parent.add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum + int(pos.x * 10.0)
	var xf: Array = [[], []]
	var rk: Array = [[], []]
	dolgu(n, Vector3.ZERO, r * 0.86, r * 0.42, col, 0, tohum)
	for i in 40:
		var a := rng.randf() * TAU
		var u := sqrt(rng.randf())
		var b := lerpf(0.26, 0.13, u) * r * rng.randf_range(0.6, 1.2)      # iri küp topaklar değil, ufalanmış kesek
		var ba := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, 0)) * Basis.from_scale(Vector3(b, b * 0.8, b * 0.9))
		(xf[i % 2] as Array).append(Transform3D(ba, Vector3(cos(a) * u * r, _kabarti(u, r * 0.86) * r * 0.42, sin(a) * u * r)))
		(rk[i % 2] as Array).append(col.lightened(rng.randf() * 0.1).darkened(rng.randf() * 0.25))
	for i in 2:
		Scenery.scatter(n, kiriklar()[i], xf[i], rk[i], tas_mat()).set_meta("no_walk", true)
	return n
