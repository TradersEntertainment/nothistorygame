extends RefCounted
## SEMT özel kurucu (yazan S1, yardımcı D): Büyük Saray harabeleri. Teras teras tuğla tonoz ağızları, çatısız salonlar, mozaik
## kırıkları, taş ocağına dönmüş yıkıntı; incir ve sarmaşık her yerde. hipodrom_saray.gd _buyuk_saray (k 0,34) kutuları giydirilir,
## çarpışma ve tırmanma durur. Ayakların arasındaki kemerler 3,2 m'nin üstündedir (baş üstü); etekteki yeni tonoz sıraları,
## taş arabası ve taş yığınları yeni katıdır (yalnız --semt-arsa).

const SEMT := "Büyük Saray harabeleri"
const PARCA := ["sarmasik_a", "sarmasik_b", "incir_a", "incir_b", "kapari_a", "ot_a_a", "ot_b_a", "ot_c_a", "ot_d_a", "ot_kuru_a", "papatya_a", "cali_b", "sur_dibi_a"]
const GIZLE := ["buyuk_saray"]

const U := preload("res://scripts/world/ist/semt/ozel_mese.gd")

## Salon duvarları: [x, z, üst, boy, dönüş] (alt ve üst kutu tek parça sayıldı; kalınlık 1,1 / 1,06)
const DUVAR := [
	[-20.85, -14.85, 5.492, 2.92, 0], [-20.85, -11.95, 5.806, 2.92, 0], [-20.85, -9.05, 4.944, 2.92, 0], [-20.85, -6.15, 5.242, 2.92, 0], [-20.85, -0.45, 5.364, 2.92, 0],
	[-20.85, 2.45, 5.958, 2.92, 0], [-20.85, 5.35, 5.511, 2.92, 0], [-20.85, 8.25, 6.1, 2.92, 0], [0.05, -13.75, 5.338, 5.12, 0], [0.05, -6.892, 6.1, 3.037, 0], [0.05, -3.875, 5.604, 3.037, 0],
	[0.05, -0.858, 5.182, 3.037, 0], [0.05, 2.158, 4.508, 3.037, 0], [0.05, 5.175, 4.624, 3.037, 0], [0.05, 8.192, 5.152, 3.037, 0], [-19.8, 9.15, 5.098, 3.22, 90],
	[-16.6, 9.15, 5.19, 3.22, 90], [-13.4, 9.15, 4.654, 3.22, 90], [-7.4, 9.15, 4.298, 3.22, 90], [-4.2, 9.15, 4.246, 3.22, 90], [-1, 9.15, 4.918, 3.22, 90], [-20.025, -15.75, 3.116, 2.77, 90],
	[-17.275, -15.75, 3.345, 2.77, 90], [-14.525, -15.75, 3.674, 2.77, 90], [-11.775, -15.75, 3.914, 2.77, 90], [-9.025, -15.75, 3.912, 2.77, 90], [-6.275, -15.75, 3.97, 2.77, 90],
	[-3.525, -15.75, 3.58, 2.77, 90], [-0.775, -15.75, 3.4, 2.77, 90], [4.55, -1.967, 4.204, 2.887, 0], [4.55, 0.9, 4.7, 2.887, 0], [4.55, 3.767, 4.7, 2.887, 0], [4.55, 9.433, 4.082, 2.887, 0],
	[4.55, 12.3, 4.554, 2.887, 0], [4.55, 15.167, 4.386, 2.887, 0], [21.45, -1.6, 4.13, 3.62, 0], [21.45, 4.36, 3.772, 2.74, 0], [21.45, 7.08, 3.946, 2.74, 0], [21.45, 9.8, 4.454, 2.74, 0],
	[21.45, 12.52, 4.7, 2.74, 0], [21.45, 15.24, 4.7, 2.74, 0], [5.9, 16.05, 4.544, 3.82, 90], [9.7, 16.05, 4.7, 3.82, 90], [16.3, 16.05, 3.876, 3.82, 90], [20.1, 16.05, 3.378, 3.82, 90],
	[5.5, -2.85, 2.697, 3.02, 90], [8.5, -2.85, 2.654, 3.02, 90], [11.5, -2.85, 3.052, 3.02, 90], [14.5, -2.85, 2.988, 3.02, 90], [17.5, -2.85, 2.558, 3.02, 90], [20.5, -2.85, 2.436, 3.02, 90],
	[-13.69, 15.52, 3.276, 2.82, 0], [-13.69, 18.32, 3.466, 2.82, 0], [-13.69, 23.92, 2.812, 2.82, 0], [-13.69, 26.72, 2.814, 2.82, 0], [1.21, 15.17, 3.7, 2.12, 0],
	[1.21, 20.537, 2.688, 3.053, 0], [1.21, 23.57, 2.403, 3.053, 0], [1.21, 26.603, 2.62, 3.053, 0], [-12.59, 27.57, 2.792, 3.32, 90], [-9.29, 27.57, 2.334, 3.32, 90],
	[-3.19, 27.57, 2.788, 3.32, 90], [0.11, 27.57, 3.002, 3.32, 90], [-12.907, 14.67, 2.313, 2.687, 90], [-10.24, 14.67, 1.978, 2.687, 90], [-7.573, 14.67, 1.911, 2.687, 90],
	[-4.907, 14.67, 2.035, 2.687, 90], [-2.24, 14.67, 2.115, 2.687, 90], [0.427, 14.67, 2.38, 2.687, 90]]
const BAHCE := [[6.76, -16.5, 1.2], [9.88, -16.5, 1.14], [13.0, -16.5, 1.03], [16.12, -16.5, 1.08], [19.24, -16.5, 1.08]]
const MOLOZ := [[16.07, 10.25, 1.62, 0.70], [0.57, 2.23, 1.88, 0.64], [8.32, 5.32, 1.38, 2.45], [-12.96, 18.63, 1.53, 0.55], [1.05, 3.03, 1.08, 2.5], [15.96, 23.36, 1.24, 2.06], [3.81, 24.72, 1.94, 1.61]]


static func kur(kok: Node3D, _bolum: String) -> void:
	var X := U.eser_xf("buyuk_saray")
	var kit: Array = []
	_duvarlar(kok, X, kit)
	_teras(kok, X, kit)
	_kemerler(kok, X)
	_doseme(kok, X, kit)
	_ortu(kok, kit)
	if U.Bayrak.arsa_acik():
		_etek(kok, kit)
		_moloz(kok, kit)
	U.koy(kok, SEMT, kit)


## Etek boşluğunun örtüsü: öbek öbek ot, çalı, toprağın altından çıkan taban mozaiği (hepsi alçak, çarpışmasız)
static func _ortu(kok: Node3D, kit: Array) -> void:
	var sk := IstSehir.sokak
	U.serp(kit, Transform3D.IDENTITY, Rect2(-92, 136, 82, 72), 1100, 611, [["ot_a_a", 5.0], ["ot_b_a", 4.0], ["ot_c_a", 3.0], ["ot_kuru_a", 3.0], ["ot_d_a", 2.0], ["papatya_a", 0.8], ["cali_b", 0.5], ["kapari_a", 0.4]],
		func(x: float, z: float) -> float: return U.zy(x, z) - 0.03,
		func(x: float, z: float) -> float:
			if sk.cell(x, z) == 1 or U._evde(sk, x, z, 0.4):
				return 0.0
			return smoothstep(0.30, 0.75, U.obek(x, z, 5.5, 3.0)))
	var mz: Array = []
	for a: Array in [[-50.6, 151.6, 0.4], [-36.4, 169.4, 1.2], [-62.5, 172.0, 2.0]]:
		if sk.cell(a[0], a[1]) == 1 or U._evde(sk, a[0], a[1], 1.6):
			continue
		var y := U.zy(a[0], a[1])
		var nx := Vector3(1.0, U.zy(a[0] + 1.0, a[1]) - y, 0).normalized()
		var nz := Vector3(0, U.zy(a[0], a[1] + 1.0) - y, 1.0).normalized()
		var ny := nz.cross(nx).normalized()
		var b := Basis(nx, ny, nx.cross(ny).normalized()) * Basis(Vector3.UP, a[2])
		mz.append([Transform3D(b, Vector3(a[0], y + 0.045, a[1])), 0.5])
	U.cogalt(kok, U.aglar("saray_mozaik", mozaik), mz, [22.0, 90.0], 48.0, false, "Mozaik")


## Diz boyunu geçmeyen tuğla moloz öbekleri
static func _moloz(kok: Node3D, kit: Array) -> void:
	var l: Array = []
	for a: Array in [[-53.4, 148.4, 1.0], [-45.4, 163.4, 1.2], [-38.6, 164.6, 0.9], [-60.4, 160.0, 1.3], [-31.4, 180.6, 1.1], [-26.4, 187.0, 1.2]]:
		var kb := [[Vector3(0, 0.18, 0), Vector3(2.2, 0.36, 1.8) * float(a[2])]]
		var e := U.oynat(Transform3D.IDENTITY, a[0], a[1], a[0] * 20.0, kb)
		var T := Transform3D(Basis(Vector3.UP, deg_to_rad(a[0] * 20.0)), Vector3(e.x, U.zy(e.x, e.y) - 0.04, e.y))
		if not U.bos(T.origin, T.basis, -1.2, 1.2, -1.0, 1.0, false, 0.2):
			continue
		l.append([T * Transform3D(Basis.from_scale(Vector3.ONE * float(a[2])), Vector3.ZERO), 0.5])
		U.govde(kok, "saray_moloz_%d" % l.size(), T, kb)
		kit.append([["ot_a_a", "kapari_a", "ot_d_a"][l.size() % 3], T * Transform3D(Basis.IDENTITY, Vector3(0.5, 0.12, 0.3)), 0, 0.5])
	U.cogalt(kok, U.aglar("saray_moloz", func(o: U.Orgu, lod: int) -> void: U.yigin(o, lod, 1.2, 1.0, 0.46)), l, [32.0, 130.0], 60.0, true, "Moloz")


# ---------------------------------------------------------------- salon duvarı
## 3 m'lik iki yüzlü duvar parçası, kalınlık 1,06, h yüksek; üstü kırık. tur 0: örülmüş kapı kemeri, 1 düz, 2 pencere kemeri
static func salon(o: U.Orgu, lod: int, tur: int, h: float) -> void:
	o.kir = 0.3
	var ri: float = [0.95, 0.0, 0.62][tur]
	var y0: float = [0.0, 0.0, h * 0.36][tur]
	var uz: float = [1.75, 0.0, h * 0.58][tur]
	var fz := o.r.randf() * TAU
	var tepe := func(x: float) -> float: return h - 0.12 - 0.22 * absf(sin(x * 1.7 + fz)) - 0.16 * absf(sin(x * 4.1 + fz * 2.0))
	for s in 2:
		o.xf = Transform3D(Basis(Vector3.UP, PI * s), Vector3.ZERO)
		var ay := 1.0 if s == 0 else -1.0
		o.duvar(Vector3(-1.5, 0, 0.28), Vector3.RIGHT, 3.0, h, 0.5, "almasik", func(x: float, y: float) -> bool:
			var a := x - 1.5
			if y > float(tepe.call(a * ay)):
				return false
			return tur == 1 or not (absf(a) < ri and y > y0 and (y < uz or Vector2(a, y - uz).length() < ri + 0.08)), lod, 1, {"uc_kapali": true, "birim": 0.25})
		if tur != 1:
			o.duvar(Vector3(-ri - 0.2, maxf(y0 - 0.1, 0.0), 0.15), Vector3.RIGHT, ri * 2.0 + 0.4, uz + ri + 0.1 - y0, 0.5, "moloz", Callable(), lod, 1, {"uc_kapali": true, "ust_kapali": true})
			o.mal(U.TUGLA)
			o.kemer(Vector3(0, uz, 0.36), Vector3.RIGHT, Vector3.BACK, ri, 0.34, 0.36, 13 if lod == 0 else 7)
		# uç yüzü (yan parça alçaksa ya da kapıysa görünür)
		o.duvar(Vector3(1.32, 0, 0.53), Vector3.FORWARD, 1.06, h - 0.34, 0.4, "almasik", Callable(), lod, 1, {"uc_kapali": true, "ust_kapali": true, "birim": 0.265})
	o.xf = Transform3D.IDENTITY
	o.mal(U.MOLOZ)
	o.dort(Vector3(-1.5, h - 0.36, 0.5), Vector3(1.5, h - 0.36, 0.5), Vector3(1.5, h - 0.36, -0.5), Vector3(-1.5, h - 0.36, -0.5), Vector3.UP)


static func _duvarlar(kok: Node3D, X: Transform3D, kit: Array) -> void:
	var l: Array = [[], [], [], [], []]
	var r := RandomNumberGenerator.new()
	r.seed = 532
	for a: Array in DUVAR:
		var n := 2 if float(a[3]) > 4.5 else 1
		for j in n:
			var b := float(a[3]) / n
			var d := (j - (n - 1) * 0.5) * b
			var don := PI * 0.5 if a[4] == 0 else 0.0
			var p := Vector3(a[0], 0.1, float(a[1]) + d) if a[4] == 0 else Vector3(float(a[0]) + d, 0.1, a[1])
			var h := float(a[2])
			var buyuk := h > 3.6
			var t := (r.randi() % 3) if buyuk else 3 + r.randi() % 2
			var B := Basis(Vector3.UP, don + (PI if r.randf() < 0.5 else 0.0)) * Basis.from_scale(Vector3(b / 3.0, h / (4.9 if buyuk else 2.8), 1.0))
			l[t].append([X * Transform3D(B, p), r.randf_range(0.3, 0.7)])
			if r.randf() < 0.34:
				var yz := 1.0 if r.randf() < 0.5 else -1.0
				kit.append([["sarmasik_a", "sarmasik_b"][r.randi() % 2], X * Transform3D(Basis(Vector3.UP, don + (0.0 if yz > 0.0 else PI)), p + Basis(Vector3.UP, don) * Vector3(0, 0, 0.55 * yz)), 0, 0.5])
			elif r.randf() < 0.3:
				kit.append([["kapari_a", "ot_kuru_a", "ot_a_a", "cali_b"][r.randi() % 4], X * Transform3D(Basis(Vector3.UP, r.randf() * TAU), p + Vector3(0, h - 0.32, 0)), 0, 0.5])
	var kr := [[0, 4.9], [1, 4.9], [2, 4.9], [0, 2.8], [1, 2.8]]
	for t in 5:
		U.cogalt(kok, U.aglar("saray_salon%d" % t, func(o: U.Orgu, lod: int) -> void: salon(o, lod, kr[t][0], kr[t][1])), l[t], [34.0], 40.0, true, "Salon")
	var bd: Array = []
	for a: Array in BAHCE:
		bd.append([X * Transform3D(Basis.from_scale(Vector3(3.12 / 3.0, float(a[2]) / 1.1, 1)), Vector3(a[0], 0.1, a[1])), 0.5])
	for i in 6:
		bd.append([X * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(2.753 / 3.0, 0.55, 1)), Vector3(20.8, 0.1, -15.13 + i * 2.753)), 0.45])
	U.cogalt(kok, U.aglar("saray_bahce", func(o: U.Orgu, lod: int) -> void:
		var fz := o.r.randf() * TAU
		o.kir = 0.3
		o.duvar(Vector3(-1.5, 0, 0), Vector3.RIGHT, 3.0, 1.1, 0.5, "moloz", func(x: float, y: float) -> bool: return y < 1.0 - 0.25 * absf(sin(x * 2.2 + fz)), lod, 3, {})), bd, [30.0], 40.0, true, "Bahce")


# ---------------------------------------------------------------- teraslar
## Teras yüzü gözü 4,16 m × 2,4 m: yarıya kadar dolmuş tuğla tonoz ağzı (dibi karanlık), üstte silme kalıntısı; yüz +z
static func tonoz_agzi(o: U.Orgu, lod: int, tur: int) -> void:
	var c := 2.08
	var ri := 1.32
	var uz := 0.72
	o.kir = 0.32
	var acik := func(x: float, y: float) -> bool: return absf(x - c) < ri and (y < uz or Vector2(x - c, y - uz).length() < ri + 0.08)
	o.duvar(Vector3(0, 0, -0.25), Vector3.RIGHT, 4.16, 2.4, 0.5, "almasik", func(x: float, y: float) -> bool: return not acik.call(x, y), lod, 1, {"uc_kapali": true, "ust_kapali": true, "birim": 0.2})
	o.mal(U.HARC, U.P_KARANLIK)
	o.dort(Vector3(c - ri - 0.2, 0, -0.36), Vector3(c + ri + 0.2, 0, -0.36), Vector3(c + ri + 0.2, 2.2, -0.36), Vector3(c - ri - 0.2, 2.2, -0.36), Vector3.BACK)
	o.mal(U.TUGLA)
	o.kemer(Vector3(c, uz, -0.19), Vector3.RIGHT, Vector3.BACK, ri, 0.36, 0.44, 19 if lod == 0 else 9)
	o.kemer(Vector3(c, uz, -0.30), Vector3.RIGHT, Vector3.BACK, ri - 0.12, 0.16, 0.30, 15 if lod == 0 else 7)
	# ağzı dolduran moloz ve toprak
	var n := 7
	var h: float = [1.25, 0.8, 1.6][tur]
	for i in n:
		var x0 := c - ri + ri * 2.0 * i / n
		var x1 := c - ri + ri * 2.0 * (i + 1) / n
		var y0 := h * (0.55 + 0.45 * sin(PI * (0.15 + 0.7 * i / n) + tur))
		var y1 := h * (0.55 + 0.45 * sin(PI * (0.15 + 0.7 * (i + 1) / n) + tur))
		o.mal(U.TOPRAK if i % 2 else U.MOLOZ)
		o.dort(Vector3(x0, 0, -0.02), Vector3(x1, 0, -0.02), Vector3(x1, y1, -0.34), Vector3(x0, y0, -0.34))
		if lod == 0:
			for _q in 3:
				var b := o.r.randf_range(0.14, 0.34)
				var t := o.r.randf()
				o.mal([U.KIREC, U.TUGLA, U.MOLOZ, U.TUGLA_B][o.r.randi() % 4])
				o.blok(Vector3(lerpf(x0, x1, o.r.randf()), t * minf(y0, y1) * 0.9 + 0.06, -0.06 - 0.26 * t), Vector3(b, b * 0.55, b * 0.8), 0.03, 63, Basis.from_euler(Vector3(o.r.randf_range(-0.4, 0.4), o.r.randf() * TAU, 0)))
	var x := 0.0
	while x < 4.1 and lod == 0:
		var w := minf(o.r.randf_range(0.6, 1.2), 4.16 - x)
		if o.r.randf() < 0.65:
			o.mal([U.KIREC, U.MERMER, U.KIREC_ACIK][o.r.randi() % 3])
			o.blok(Vector3(x + w * 0.5, 2.32, -0.10), Vector3(w - 0.02, 0.2, 0.42), 0.035)
		x += w


static func _teras(kok: Node3D, X: Transform3D, kit: Array) -> void:
	var l: Array = [[], [], []]
	var r := RandomNumberGenerator.new()
	r.seed = 77
	# [yarı en, ön z, arka z, alt y, yükseklik]
	for a: Array in [[20.8, -18.0, -32.0, 0.1, 2.4], [16.64, -22.0, -32.0, 2.5, 2.0]]:
		var hx := float(a[0])
		var n := roundi(hx * 2.0 / 4.16)
		var g := hx * 2.0 / n
		var oy := float(a[4]) / 2.4
		for i in n:
			l[r.randi() % 3].append([X * Transform3D(Basis.from_scale(Vector3(g / 4.16, oy, 1)), Vector3(-hx + i * g, a[3], a[1])), r.randf_range(0.35, 0.65)])
			l[r.randi() % 3].append([X * Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3(g / 4.16, oy, 1)), Vector3(hx - i * g, a[3], a[2])), r.randf_range(0.35, 0.65)])
		var d := float(a[1]) - float(a[2])
		var m := roundi(d / 4.16)
		for i in m:
			for s: float in [-1.0, 1.0]:
				l[r.randi() % 3].append([X * Transform3D(Basis(Vector3.UP, s * PI * 0.5) * Basis.from_scale(Vector3(d / m / 4.16, oy, 1)), Vector3(s * hx, a[3], (float(a[1]) - i * d / m) if s > 0.0 else (float(a[2]) + i * d / m))), r.randf_range(0.35, 0.65)])
		# üstü: çayırlaşmış toprak
		var ust := float(a[3]) + float(a[4])
		var hz0 := float(a[2])
		var on := float(a[1])
		U.cim(kok, X, Rect2(-hx, hz0, hx * 2.0, on - hz0), 2.0, func(x: float, z: float) -> float: return ust + 0.012 + 0.02 * U.obek(x, z, 3.0), _renk,
			(func(x: float, z: float) -> bool: return absf(x) > 15.8 or z > -22.4) if ust < 3.0 else Callable())
		U.serp(kit, X, Rect2(-hx + 0.4, hz0 + 0.4, hx * 2.0 - 0.8, on - hz0 - 0.8), 130, 81 + int(ust), OT, func(_x: float, _z: float) -> float: return ust - 0.02,
			func(x: float, z: float) -> float: return 0.0 if ust < 3.0 and absf(x) < 16.9 and z < -21.8 else 0.35 + 0.65 * U.obek(x, z, 4.0))
	for t in 3:
		U.cogalt(kok, U.aglar("saray_tonoz%d" % t, func(o: U.Orgu, lod: int) -> void: tonoz_agzi(o, lod, t)), l[t], [36.0], 48.0, true, "Tonoz")
	for i in 7:
		kit.append([["sarmasik_a", "sarmasik_b"][i % 2], X * Transform3D(Basis.IDENTITY, Vector3(-18.7 + i * 6.2, 0.1, -17.9)), 0, 0.5])
	for a: Array in [[-13.0, 4.5, -25.0, "incir_a"], [9.0, 4.5, -26.5, "incir_b"], [18.6, 2.5, -20.4, "incir_b"]]:
		kit.append([a[3], X * Transform3D(Basis(Vector3.UP, a[0]) * Basis.from_scale(Vector3.ONE * 0.85), Vector3(a[0], a[1], a[2])), 0, 0.5])
	# çıkış basamakları ve kuzey ucundaki kırık merdiven
	U.tek(kok, U.aglar("saray_merdiven", func(o: U.Orgu, lod: int) -> void: U.merdiven(o, lod, 6, 0.4, 1.0, 3.0)), X * Transform3D(Basis.IDENTITY, Vector3(12.48, 0.1, -11.5)), [36.0], true, "Merdiven")
	U.tek(kok, U.aglar("saray_merdiven_k", func(o: U.Orgu, lod: int) -> void: U.merdiven(o, lod, 4, 0.4, 1.0, 1.2)), X * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(15.1, 0.0, 29.7)), [36.0], true, "Merdiven")
	# apsis: r 6,07, üst 3,7; tuğla kuşaklı, dışı nişli
	var ap: Array = []
	for i in 18:
		var a := TAU * i / 18.0
		ap.append([X * Transform3D(Basis(Vector3.UP, PI * 0.5 - a), Vector3(-10.4 + cos(a) * 5.98, 0.1, -19.6 + sin(a) * 5.98)), 0.4 + 0.02 * (i % 9)])
	U.cogalt(kok, U.aglar("saray_apsis", func(o: U.Orgu, lod: int) -> void:
		o.kir = 0.3
		o.duvar(Vector3(-1.07, 0, -0.22), Vector3.RIGHT, 2.14, 3.55, 0.5, "almasik", func(x: float, y: float) -> bool: return not (absf(x - 1.07) < 0.5 and y > 1.2 and (y < 2.3 or Vector2(x - 1.07, y - 2.3).length() < 0.55)), lod, 1, {"uc_kapali": true, "birim": 0.18})
		o.duvar(Vector3(-0.7, 1.1, -0.35), Vector3.RIGHT, 1.4, 1.9, 0.5, "tugla", Callable(), lod, 1, {"uc_kapali": true, "ust_kapali": true})
		if lod == 0:
			o.mal(U.TUGLA)
			o.kemer(Vector3(0, 2.3, -0.13), Vector3.RIGHT, Vector3.BACK, 0.5, 0.28, 0.34, 11)), ap, [34.0], 40.0, true, "Apsis")
	U.tek(kok, U.aglar("saray_apsis_ust", func(o: U.Orgu, lod: int) -> void: U.yigin(o, lod, 6.05, 6.05, 0.5)), X * Transform3D(Basis.IDENTITY, Vector3(-10.4, 3.52, -19.6)), [30.0], false, "Moloz")


# ---------------------------------------------------------------- ayaklar arası tuğla kemerler
## Göz: iki yarım ayak (1,1 × 1,2) ve aralarında tuğla kemer; b ayak aralığı, h ayak boyu. tur 0 tam, 1 tepesi düşmüş (iki diş)
static func goz(o: U.Orgu, lod: int, b: float, h: float, tur: int) -> void:
	var ri := (b - 1.1) * 0.5
	var uz := h - 1.85
	o.kir = 0.28
	for s in 2:
		o.xf = Transform3D(Basis(Vector3.UP, PI * s), Vector3.ZERO)
		var ay := 1.0 if s == 0 else -1.0
		o.duvar(Vector3(-b * 0.5, 0, 0.35), Vector3.RIGHT, b, h + 0.55, 0.5, "almasik", func(x: float, y: float) -> bool:
			var a := x - b * 0.5
			var d := Vector2(a, y - uz).length()
			if absf(a) < ri and (y < uz or d < ri + 0.1):
				return false
			var t := a * ay
			if tur == 1 and t > -ri * 0.42 and t < ri * 0.62 and y > uz + 0.4:
				return false
			return y < h + 0.45 - 0.35 * absf(sin(t * 1.6 + b)) - (0.6 if tur == 1 and absf(t) < ri else 0.0), lod, 1, {"uc_kapali": true, "birim": 0.2})
		o.mal(U.TUGLA)
		var n := 21 if lod == 0 else 9
		if tur == 0:
			o.kemer(Vector3(0, uz, 0.42), Vector3.RIGHT, Vector3.BACK, ri, 0.42, 0.42, n)
		else:
			o.kemer(Vector3(0, uz, 0.42), Vector3.RIGHT * ay, Vector3.BACK, ri, 0.42, 0.42, n / 3 + 1, 0.0, PI * 0.30)
			o.kemer(Vector3(0, uz, 0.42), Vector3.RIGHT * -ay, Vector3.BACK, ri, 0.42, 0.42, n / 3 + 1, 0.0, PI * 0.37)
	o.xf = Transform3D.IDENTITY
	# kemer altı (tonoz karnı) ve ayak içleri
	o.mal(U.TUGLA_B)
	var m := 14 if lod == 0 else 7
	for i in m:
		var a0 := PI * i / m
		var a1 := PI * (i + 1) / m
		if tur == 1 and a0 > PI * 0.28 and a1 < PI * 0.65:
			continue
		var p := Vector3(cos(a0) * ri, uz + sin(a0) * ri, 0)
		var q := Vector3(cos(a1) * ri, uz + sin(a1) * ri, 0)
		o.dort(q + Vector3(0, 0, 0.6), q - Vector3(0, 0, 0.6), p - Vector3(0, 0, 0.6), p + Vector3(0, 0, 0.6))
	for s: float in [-1.0, 1.0]:
		o.duvar(Vector3(s * (ri + 0.25), 0, s * 0.6), Vector3(0, 0, -s), 1.2, uz + 0.02, 0.5, "almasik", Callable(), lod, 2, {"uc_kapali": true, "ust_kapali": true})
	o.mal(U.MOLOZ)
	if tur == 0:
		o.dort(Vector3(-b * 0.5, h + 0.12, 0.55), Vector3(b * 0.5, h + 0.12, 0.55), Vector3(b * 0.5, h + 0.12, -0.55), Vector3(-b * 0.5, h + 0.12, -0.55), Vector3.UP)


## Sıranın iki ucundaki serbest ayak yüzü ve kırık kalan ayaklar: 1,2 × h × 1,1
static func paye(o: U.Orgu, lod: int) -> void:
	o.kir = 0.3
	for s in 4:
		o.xf = Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3.ZERO)
		var w := 1.2 if s % 2 == 0 else 1.1
		o.duvar(Vector3(-w * 0.5, 0, (1.1 if s % 2 == 0 else 1.2) * 0.5 - 0.2), Vector3.RIGHT, w, 3.0, 0.4, "almasik", func(x: float, y: float) -> bool: return y < 2.9 - 0.3 * absf(sin(x * 3.0 + s)), lod, 1, {"uc_kapali": true, "birim": 0.2})
	o.xf = Transform3D.IDENTITY
	o.mal(U.MOLOZ)
	o.dort(Vector3(-0.56, 2.62, 0.5), Vector3(0.56, 2.62, 0.5), Vector3(0.56, 2.62, -0.5), Vector3(-0.56, 2.62, -0.5), Vector3.UP)


static func _kemerler(kok: Node3D, X: Transform3D) -> void:
	var g: Array = [[], []]
	for i in 4:                                    # batı sırası (son ayak 3 m'de kırık)
		g[1 if i == 3 else 0].append([X * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-24.44, 0.1, 5.742 + i * 4.884)), 0.45 + 0.05 * i])
	U.cogalt(kok, U.aglar("saray_goz_b", func(o: U.Orgu, lod: int) -> void: goz(o, lod, 4.884, 5.2, 0)), g[0], [40.0], 48.0, true, "Goz")
	U.cogalt(kok, U.aglar("saray_goz_by", func(o: U.Orgu, lod: int) -> void: goz(o, lod, 4.884, 5.2, 1)), g[1], [40.0], 48.0, true, "Goz")
	var d: Array = [[], []]
	for a: Array in [[-0.99, 0], [3.63, 1], [17.49, 0]]:
		d[a[1]].append([X * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(23.92, 0.1, a[0])), 0.55])
	U.cogalt(kok, U.aglar("saray_goz_d", func(o: U.Orgu, lod: int) -> void: goz(o, lod, 4.62, 4.4, 0)), d[0], [40.0], 48.0, true, "Goz")
	U.cogalt(kok, U.aglar("saray_goz_dy", func(o: U.Orgu, lod: int) -> void: goz(o, lod, 4.62, 4.4, 1)), d[1], [40.0], 48.0, true, "Goz")
	var k: Array = []
	for i in 4:
		k.append([X * Transform3D(Basis.from_scale(Vector3(4.81 / 4.62, 3.8 / 4.4, 1)), Vector3(5.005 + i * 4.81, 0.1, 31.02)), 0.5])
	U.cogalt(kok, U.aglar("saray_goz_d", func(o: U.Orgu, lod: int) -> void: goz(o, lod, 4.62, 4.4, 0)), k, [40.0], 48.0, true, "Goz")
	var py: Array = []
	for a: Array in [[-24.44, 27.72, 3.02], [23.92, -7.92, 1.23], [23.92, 10.56, 1.38], [-24.44, 3.3, 5.1], [-24.44, 22.836, 5.1], [23.92, -3.3, 4.3], [23.92, 5.94, 4.3], [23.92, 15.18, 4.3], [23.92, 19.8, 4.3], [2.6, 31.02, 3.7], [21.84, 31.02, 3.7]]:
		py.append([X * Transform3D(Basis.from_scale(Vector3(0.995, float(a[2]) / 2.9, 1.0) if absf(a[0]) > 23.0 else Vector3(0.92, float(a[2]) / 2.9, 1.09)), Vector3(a[0], 0.1, a[1])), 0.5])
	U.cogalt(kok, U.aglar("saray_paye", paye), py, [34.0], 48.0, true, "Paye")
	# ayakta kalan üç sütun, yatan üçü
	for a: Array in [[2.6, 4.0], [6.0, 4.9], [9.4, 5.8]]:
		U.tek(kok, U.aglar("saray_sutun%d" % int(a[0]), func(o: U.Orgu, lod: int) -> void: o.sutun(Vector3.ZERO, a[1], 0.44, "tam" if a[1] > 5.0 else "kirik", U.MERMER, 0, 18, lod)), X * Transform3D(Basis.IDENTITY, Vector3(a[0], 0.1, 18.48)), [36.0, 200.0], true, "Sutun")
	var yt: Array = []
	for a: Array in [[-14.96, 0.69, -5.75, 12.0], [17.3, 0.72, 2.61, 8.0], [-10.12, 0.68, 22.0, -9.0]]:
		yt.append([X * Transform3D(Basis(Vector3.UP, deg_to_rad(a[3])), Vector3(a[0], float(a[1]) - 0.05, a[2])), 0.5])
	U.cogalt(kok, U.aglar("saray_yatik", func(o: U.Orgu, lod: int) -> void:
		o.kir = 0.25
		o.mal(U.MERMER)
		var sg := 16 if lod == 0 else 9
		o.xf = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(1.2, 0, 0))
		o.donel(Vector3.ZERO, PackedVector2Array([Vector2(0.40, 0.0), Vector2(0.41, 0.1), Vector2(0.37, 0.18), Vector2(0.36, 2.35)]), sg)
		o.xf = Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(1.19, 0, 0))
		o.donel(Vector3.ZERO, PackedVector2Array([Vector2(0.40, 0.0), Vector2(0.39, 0.01)]), sg)
		o.xf = Transform3D.IDENTITY), yt, [30.0, 120.0], 48.0, true, "Yatik")


# ---------------------------------------------------------------- döşeme
const OT := [["ot_a_a", 5.0], ["ot_b_a", 4.0], ["ot_c_a", 3.0], ["ot_d_a", 1.6], ["ot_kuru_a", 2.0], ["papatya_a", 1.2]]

static func _renk(x: float, z: float) -> Color:
	var c := U.C_OT.lerp(U.C_KURU, smoothstep(0.45, 0.9, U.obek(x, z, 7.0, 6.0)))
	return c.lerp(U.C_TOPRAK, smoothstep(0.62, 0.95, U.obek(x, z, 5.0, 1.0)))


## Mozaik kırığı 3 × 3 m: iri taneler, saç örgüsü bordür, ortada dal ve yaprak; kenarları kopmuş, taneler düz (y 0)
static func mozaik(o: U.Orgu, lod: int) -> void:
	o.kir = 0.12
	o.ton_oyna = 0.3
	var N := 26 if lod == 0 else 9
	var g := 3.0 / N
	for i in N:
		for j in N:
			var x := (i + 0.5) * g - 1.5
			var z := (j + 0.5) * g - 1.5
			var d := Vector2(x, z).length()
			var a := atan2(z, x)
			if d > 1.28 + 0.24 * sin(a * 3.0 + 0.7) + 0.12 * sin(a * 7.0) or (Vector2(x - 0.55, z + 0.35).length() < 0.24):
				continue
			var m := maxf(absf(x), absf(z))
			var kat := U.MERMER
			var pal := 0
			if m > 1.02 and m < 1.32:
				var t := (x if absf(z) > absf(x) else z)
				var w := 0.09 * sin(t * 9.0)
				if absf(m - 1.17 - w) < 0.055:
					pal = U.P_KIZIL
				elif absf(m - 1.17 + w) < 0.055:
					pal = 46
				kat = U.KIREC_ACIK if pal == 0 else U.KIREC_GRI
			elif absf(m - 0.96) < 0.05:
				kat = U.TUGLA_B
			elif m < 0.9:
				# dal: kıvrık gövde, iki yanında yaprak
				var gv := absf(z - 0.35 * sin(x * 3.2))
				var yp := Vector2(fposmod(x + 0.45, 0.6) - 0.3, absf(z - 0.35 * sin(x * 3.2)) - 0.26).length()
				if gv < 0.05:
					kat = U.KIREC_GRI
					pal = 45
				elif yp < 0.13:
					kat = U.KIREC_GRI
					pal = U.P_KIZIL if int(floorf((x + 0.45) / 0.6)) % 2 else 45
			o.mal(kat, pal)
			var b := g * 0.46 if lod == 0 else g * 0.5
			o.dort(Vector3(x - b, 0, z + b), Vector3(x + b, 0, z + b), Vector3(x + b, 0, z - b), Vector3(x - b, 0, z - b), Vector3.UP)


static func _doseme(kok: Node3D, X: Transform3D, kit: Array) -> void:
	var yk := func(x: float, z: float) -> float:
		var w := X * Vector3(x, 0, z)
		var y := 0.105
		if (absf(x + 10.4) < 11.0 and absf(z + 3.3) < 13.0) or (absf(x - 13.0) < 9.0 and absf(z - 6.6) < 10.0) or (absf(x + 6.24) < 8.0 and absf(z - 21.12) < 7.0):
			y = 0.225
		return maxf(y, U.zy(w.x, w.z) - X.origin.y - 0.03)
	U.cim(kok, X, Rect2(-26, -18.2, 52, 51.2), 2.0, yk, _renk)
	U.serp(kit, X, Rect2(-25.6, -17.6, 51.2, 50.2), 760, 91, OT, func(x: float, z: float) -> float: return float(yk.call(x, z)) - 0.03, func(x: float, z: float) -> float: return 0.25 + 0.75 * U.obek(x, z, 5.0, 7.0))
	var mz: Array = []
	for a: Array in [[-10.0, -2.5, 0.0, 1.25], [-6.0, -8.2, 90.0, 1.0], [-14.2, 3.6, 180.0, 1.1], [12.2, 8.2, 0.0, 1.2], [15.0, 1.2, 90.0, 1.0], [-6.8, 20.4, 0.0, 1.15], [-2.4, 24.2, 270.0, 0.9]]:
		var y := float(yk.call(a[0], a[1]))
		if y < 0.32:
			mz.append([X * Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])) * Basis.from_scale(Vector3(a[3], 1, a[3])), Vector3(a[0], y + 0.02, a[1])), 0.5])
	U.cogalt(kok, U.aglar("saray_mozaik", mozaik), mz, [22.0, 90.0], 48.0, false, "Mozaik")
	var yg: Array = []
	for a: Array in MOLOZ:
		yg.append(["yigin", a[0], a[1], 0.0, Vector3(float(a[2]) * 1.1, 2.0, float(a[3]) * 1.2)])
	yg.append_array([["devrik0", -3.2, -9.6, 34.0, Vector3(1.2, 1, 1)], ["devrik2", 9.6, 12.4, 120.0], ["devrik1", -17.0, 12.6, 60.0], ["kasnak", -3.6, 6.2, 0.0], ["kasnak", -16.6, -11.4, 0.0]] if U.Bayrak.arsa_acik() else [])
	U.forum_dolgu(kok, X, yg, 0.12)
	U.govde(kok, "saray_devrik", X, [[Vector3(-3.2, 0.3, -9.6), Vector3(1.5, 0.5, 1.0), 34.0], [Vector3(9.6, 0.3, 12.4), Vector3(1.3, 0.5, 1.0), 120.0], [Vector3(-17.0, 0.4, 12.6), Vector3(1.25, 0.6, 0.6), 60.0], [Vector3(-3.6, 0.55, 6.2), Vector3(1.0, 0.9, 1.0)], [Vector3(-16.6, 0.55, -11.4), Vector3(1.0, 0.9, 1.0)]])
	for a: Array in [[-23.0, -12.0, "incir_a"], [22.6, 24.0, "incir_b"], [2.4, 11.6, "incir_b"], [-18.6, 25.2, "incir_a"]]:
		kit.append([a[2], X * Transform3D(Basis(Vector3.UP, a[1]) * Basis.from_scale(Vector3.ONE * 0.8), Vector3(a[0], float(yk.call(a[0], a[1])) - 0.05, a[1])), 0, 0.5])


# ---------------------------------------------------------------- arsa: etekteki tonoz sıraları (sarayın alt terasları)
## Tonoz gözü 4,2 m × 4,3 m, derinlik 5 m: önü açık tuğla tonoz, içi karanlık, üstü toprak ve ot. Yüz +z (z 0). kirik: önü çökmüş
static func tonoz(o: U.Orgu, lod: int, kirik: bool) -> void:
	var c := 2.1
	var ri := 1.4
	var uz := 1.7
	var h := 4.3
	var on := -1.3 if kirik else 0.0           # çökmüş gözde kemer geride başlar
	o.kir = 0.3
	var acik := func(x: float, y: float) -> bool: return absf(x - c) < ri and (y < uz or Vector2(x - c, y - uz).length() < ri + 0.1)
	o.duvar(Vector3(0, -0.4, on - 0.3), Vector3.RIGHT, 4.2, h + 0.4, 0.6, "almasik", func(x: float, y: float) -> bool:
		return not acik.call(x, y - 0.4) and y - 0.4 < h - 0.1 - (0.9 * absf(sin(x * 1.3)) if kirik else 0.22 * absf(sin(x * 2.1 + 1.0))), lod, 1, {"uc_kapali": true, "birim": 0.21})
	o.mal(U.TUGLA)
	o.kemer(Vector3(c, uz, on - 0.12), Vector3.RIGHT, Vector3.BACK, ri, 0.40, 0.34, 21 if lod == 0 else 9)
	o.kemer(Vector3(c, uz, on - 0.12), Vector3.RIGHT, Vector3.BACK, ri + 0.42, 0.14, 0.38, 25 if lod == 0 else 9)
	if kirik:                                   # öne çıkan iki ayak kökü
		for s: float in [-1.0, 1.0]:
			o.duvar(Vector3(c + s * 1.75 - 0.35, -0.4, -0.65 + 0.3), Vector3.RIGHT, 0.7, 2.0, 0.6, "almasik", func(x: float, y: float) -> bool: return y < 1.8 - x * 0.6, lod, 3, {})
	# tonoz karnı ve yan duvarlar, içe doğru kararır
	var m := 10 if lod == 0 else 6
	var dl := 3 if lod == 0 else 1
	for q in dl:
		var z0 := lerpf(on - 0.3, -4.7, float(q) / dl)
		var z1 := lerpf(on - 0.3, -4.7, float(q + 1) / dl)
		o.ac = 0.75 - 0.22 * q
		for i in m:
			var a0 := PI * i / m
			var a1 := PI * (i + 1) / m
			o.mal(U.TUGLA if (i + q) % 2 else U.TUGLA_B)
			var p := Vector3(c + cos(a0) * ri, uz + sin(a0) * ri, 0)
			var w := Vector3(c + cos(a1) * ri, uz + sin(a1) * ri, 0)
			o.dort(w + Vector3(0, 0, z0), w + Vector3(0, 0, z1), p + Vector3(0, 0, z1), p + Vector3(0, 0, z0))
		o.mal(U.MOLOZ)
		o.dort(Vector3(c - ri, -0.4, z0), Vector3(c - ri, -0.4, z1), Vector3(c - ri, uz, z1), Vector3(c - ri, uz, z0), Vector3.RIGHT)
		o.dort(Vector3(c + ri, -0.4, z1), Vector3(c + ri, -0.4, z0), Vector3(c + ri, uz, z0), Vector3(c + ri, uz, z1), Vector3.LEFT)
	o.ac = 0.25
	o.mal(U.MOLOZ)
	o.dort(Vector3(c - ri, -0.4, -4.7), Vector3(c + ri, -0.4, -4.7), Vector3(c + ri, uz + ri, -4.7), Vector3(c - ri, uz + ri, -4.7), Vector3.BACK)
	o.ac = 1.0
	# üst: toprak dolgu, arkaya hafif yükselir; arka ve yan yüzler moloz
	o.mal(U.OT)
	var ft := h - 0.25
	o.dort(Vector3(0, ft, on - 0.1), Vector3(4.2, ft, on - 0.1), Vector3(4.2, ft + 0.12, -5.0), Vector3(0, ft + 0.12, -5.0), Vector3.UP)
	o.duvar(Vector3(4.2, -0.4, -4.8), Vector3.LEFT, 4.2, h + 0.2, 0.4, "moloz", Callable(), lod, 1, {"uc_kapali": true, "ust_kapali": true, "birim": 0.7})
	for s in 2:
		var p0 := Vector3(0.2, -0.4, -5.0) if s == 0 else Vector3(4.0, -0.4, on)
		o.duvar(p0, Vector3.BACK if s == 0 else Vector3.FORWARD, 5.0 + on, h + 0.2, 0.4, "moloz", Callable(), lod, 2 if s == 0 else 2, {"uc_kapali": true, "ust_kapali": true, "birim": 0.7})


const TONOZ_K := [[Vector3(0.35, 1.95, -2.5), Vector3(0.7, 4.7, 5.0)], [Vector3(3.85, 1.95, -2.5), Vector3(0.7, 4.7, 5.0)], [Vector3(2.1, 1.95, -4.85), Vector3(2.8, 4.7, 0.3)], [Vector3(2.1, 3.62, -2.5), Vector3(2.8, 1.15, 5.0)],
	[Vector3(1.0, 2.75, -2.5), Vector3(0.62, 0.62, 5.0)], [Vector3(3.2, 2.75, -2.5), Vector3(0.62, 0.62, 5.0)]]

## Etek sıraları: [dünya x, z (sıranın sol ön köşesi), yön° (yüzün baktığı, kuzeyden saat yönü), göz sayısı]
const ETEK := [[-53.0, 170.0, 29.0, 4], [-72.0, 151.0, 136.0, 4], [-88.0, 176.0, 70.0, 3], [-34.0, 201.0, 330.0, 3]]
## Etekteki çatısız salon: [x, z, dönüş°, en göz, boy göz], her göz 3 m
const ESALON := [[-56.0, 183.0, 12.0, 4, 3], [-34.0, 149.0, -20.0, 3, 2]]


static func _etek(kok: Node3D, kit: Array) -> void:
	var l: Array = [[], []]
	var r := RandomNumberGenerator.new()
	r.seed = 537
	var no := 0
	for a: Array in ETEK:
		var f := deg_to_rad(a[2])
		var N := Vector3(sin(f), 0, -cos(f))
		var B := Basis(Vector3.UP.cross(N), Vector3.UP, N)
		for i in int(a[3]):
			var p := Vector3(a[0], 0, a[1]) + B.x * (i * 4.2)
			if not U.bos(p, B, 0.0, 4.2, -5.0, 0.3, false, 0.2):
				print("OZELD tonoz yeri dolu ", no, " ", i)
				continue
			var y := INF
			for q: Vector2 in [Vector2(0, 0), Vector2(4.2, 0), Vector2(2.1, 0.3), Vector2(2.1, -2.0)]:
				var w := p + B * Vector3(q.x, 0, q.y)
				y = minf(y, U.zy(w.x, w.z))
			p.y = y - 0.02
			var k := 1 if (i + no) % 3 == 2 else 0
			l[k].append([Transform3D(B, p), r.randf_range(0.35, 0.65)])
			U.govde(kok, "saray_tonoz_%d_%d" % [no, i], Transform3D(B, p), TONOZ_K)
			var T := Transform3D(B, p)
			if r.randf() < 0.6:
				kit.append([["sarmasik_a", "sarmasik_b"][r.randi() % 2], T * Transform3D(Basis.IDENTITY, Vector3(r.randf_range(0.0, 4.2), 1.0 if k == 0 else -0.1, 0.02 if k == 0 else -1.28)), 0, 0.5])
			for q in 7:
				kit.append([["ot_a_a", "ot_b_a", "ot_kuru_a", "cali_b", "ot_d_a"][r.randi() % 5], T * Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(r.randf_range(0.2, 4.0), 4.05, r.randf_range(-4.6, -1.6 if k == 1 else -0.3))), 0, 0.5])
			if i == 1:
				kit.append(["incir_a", T * Transform3D(Basis(Vector3.UP, no) * Basis.from_scale(Vector3.ONE * 0.7), Vector3(2.0, 4.0, -2.9)), 0, 0.5])
		no += 1
	_esalon(kok, kit, r)
	U.cogalt(kok, U.aglar("saray_etek0", func(o: U.Orgu, lod: int) -> void: tonoz(o, lod, false)), l[0], [40.0], 48.0, true, "Etek")
	U.cogalt(kok, U.aglar("saray_etek1", func(o: U.Orgu, lod: int) -> void: tonoz(o, lod, true)), l[1], [40.0], 48.0, true, "Etek")


## Salonun duvarları (üstü kırık, iki kapı boşluğu), içinde mozaik kırığı, devrik blok, incir
static func _esalon(kok: Node3D, kit: Array, r: RandomNumberGenerator) -> void:
	var l: Array = [[], [], [], [], []]
	var mz: Array = []
	var no := 0
	for a: Array in ESALON:
		var S := Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), Vector3(a[0], 0, a[1]))
		var ex := float(a[3]) * 1.5
		var ez := float(a[4]) * 1.5
		var yer: Array = []
		for i in int(a[3]):
			for s: float in [-1.0, 1.0]:
				yer.append([Vector3((i + 0.5) * 3.0 - ex, 0, s * ez), 0.0, i == 1 and s > 0.0])
		for i in int(a[4]):
			for s: float in [-1.0, 1.0]:
				yer.append([Vector3(s * ex, 0, (i + 0.5) * 3.0 - ez), PI * 0.5, i == int(a[4]) - 1 and s < 0.0])
		for q: Array in yer:
			if q[2]:
				continue                              # kapı boşluğu, çökmüş duvar
			var T := S * Transform3D(Basis(Vector3.UP, q[1]), q[0])
			if not U.bos(T.origin, T.basis, -1.5, 1.5, -0.6, 0.6, false, 0.2):
				continue
			var y := INF
			for w: Vector3 in [T * Vector3(-1.5, 0, 0), T * Vector3(1.5, 0, 0), T.origin]:
				y = minf(y, U.zy(w.x, w.z))
			T.origin.y = y - 0.05
			var h := r.randf_range(1.6, 4.9)
			var t := (r.randi() % 3) if h > 3.4 else 3 + r.randi() % 2
			l[t].append([T * Transform3D(Basis.from_scale(Vector3(1, h / (4.9 if t < 3 else 2.8), 1)), Vector3.ZERO), r.randf_range(0.3, 0.7)])
			U.govde(kok, "saray_esalon_%d_%d" % [no, l[t].size() + t * 20], T, [[Vector3(0, (h - 0.6) * 0.5, 0), Vector3(3.0, h - 0.1, 1.06)]])
			if r.randf() < 0.45:
				kit.append([["sarmasik_a", "sarmasik_b"][r.randi() % 2], T * Transform3D(Basis(Vector3.UP, 0.0 if r.randf() < 0.5 else PI), Vector3.ZERO).translated_local(Vector3(0, 0, 0.55)), 0, 0.5])
		for q: Vector2 in [Vector2(-ex * 0.4, 0.0), Vector2(ex * 0.45, -ez * 0.35)]:
			var w := S * Vector3(q.x, 0, q.y)
			var eg := maxf(absf(U.zy(w.x + 1.2, w.z) - U.zy(w.x - 1.2, w.z)), absf(U.zy(w.x, w.z + 1.2) - U.zy(w.x, w.z - 1.2)))
			if eg < 0.45:
				var nx := Vector3(2.4, U.zy(w.x + 1.2, w.z) - U.zy(w.x - 1.2, w.z), 0).normalized()
				var nz := Vector3(0, U.zy(w.x, w.z + 1.2) - U.zy(w.x, w.z - 1.2), 2.4).normalized()
				var ny := nz.cross(nx).normalized()
				nz = nx.cross(ny)
				w.y = U.zy(w.x, w.z) + 0.05
				mz.append([Transform3D(Basis(nx, ny, nz), w), 0.5])
		no += 1
	var kr := [[0, 4.9], [1, 4.9], [2, 4.9], [0, 2.8], [1, 2.8]]
	for t in 5:
		U.cogalt(kok, U.aglar("saray_salon%d" % t, func(o: U.Orgu, lod: int) -> void: salon(o, lod, kr[t][0], kr[t][1])), l[t], [34.0], 40.0, true, "Salon")
	U.cogalt(kok, U.aglar("saray_mozaik", mozaik), mz, [22.0, 90.0], 48.0, false, "Mozaik")
	# taş ocağı: sökülmüş blok yığını, taş arabası, moloz
	for a: Array in [[-44.0, 156.0, 20.0], [-36.0, 178.0, 140.0]]:
		var y := U.zy(a[0], a[1]) - 0.03
		var T := Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), Vector3(a[0], y, a[1]))
		if not U.bos(T.origin, T.basis, -2.5, 2.5, -1.5, 1.5, false, 0.2):
			print("OZELD tas ocagi yeri dolu ", a)
			continue
		U.araba(kok, T, "saray_araba_%d" % int(a[1]), 1)
		U.govde(kok, "saray_ocak_%d" % int(a[1]), T, [[Vector3(2.4, 0.5, 0), Vector3(2.0, 1.0, 1.2)]])
		U.tek(kok, U.aglar("saray_istif", func(o: U.Orgu, lod: int) -> void:
			o.kir = 0.2
			for i in 9:
				var kt := 0 if i < 4 else (1 if i < 7 else 2)
				var x := (i - 1.5) * 0.52 if kt == 0 else ((i - 5) * 0.55 if kt == 1 else (i - 7.5) * 0.6)
				o.mal([U.MERMER, U.KIREC_ACIK, U.KIREC][i % 3])
				o.blok(Vector3(x, 0.16 + kt * 0.32, o.r.randf_range(-0.06, 0.06)), Vector3(0.49, 0.31, 1.05), 0.03 if lod == 0 else 0.0, 63, Basis(Vector3.UP, o.r.randf_range(-0.06, 0.06)))), T * Transform3D(Basis.IDENTITY, Vector3(2.4, 0.03, 0)), [30.0, 120.0], true, "Istif")
