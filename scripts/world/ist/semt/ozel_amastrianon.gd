extends RefCounted
## SEMT özel kurucu (yazan S1, yardımcı D): Amastrianon. Eski heykelli meydanın çamurlu at pazarı: alçak kırık heykel kaideleri
## (halkalarına at bağlanmış), ahşap çit, saman yığını, yemlik. forumlar.gd _amastrianon (k 0,5) kutuları giydirilir, çarpışma durur.
## Havuz P17'nin (eski ölçüyle yapılmış: çanak ±2,26, saçak ±2,66; eski gövde ±2,35 / ±2,45). Çitler, yığınlar, atlar yeni katıdır.

const SEMT := "Amastrianon"
const PARCA := ["amastrianon_havuz", "amastrianon_kaideler", "bag_dalcit30", "su_yalak_a", "ot_kuru_a", "ot_a_a", "koy_ahir"]
const GIZLE := ["amastrianon"]

const U := preload("res://scripts/world/ist/semt/ozel_mese.gd")

## Kırık heykel kaidesi olan dört gövde ve revak sütunları, yemlikler (hepsi eski çarpışmanın yerinde)
const HEYKEL := [[-12.6, -9.25, 0], [13.02, 8.325, 1], [-11.55, 10.175, 1], [10.5, -11.1, 0]]
const YEMLIK := [[-8.946, -0.182, 59.5], [9.224, -0.936, 56.4], [-10.504, 11.973, 23.3], [-3.812, -14.209, 81.3], [-6.036, -8.265, 24.5], [8.476, -6.065, 5.9], [7.504, 6.967, 2.4]]


static func kur(kok: Node3D, _bolum: String) -> void:
	var X := U.eser_xf("amastrianon")
	var kit: Array = []
	var yk := func(x: float, z: float) -> float:
		var w := X * Vector3(x, 0, z)
		return maxf(0.13, U.zy(w.x, w.z) - X.origin.y - 0.02)
	kit.append(["amastrianon_havuz", X, 0, 0.5])
	_zemin(kok, X, yk, kit)
	for t in 2:
		var l: Array = []
		for a: Array in HEYKEL:
			if a[2] == t:
				l.append([X * Transform3D(Basis(Vector3.UP, float(a[0])), Vector3(a[0], maxf(0.0, float(yk.call(a[0], a[1])) - 0.4), a[1])), 0.5])
		U.cogalt(kok, U.aglar("amas_heykel%d" % t, func(o: U.Orgu, lod: int) -> void: heykel(o, lod, t)), l, [36.0, 160.0], 48.0, true, "Heykel")
	var ym: Array = []
	for a: Array in YEMLIK:
		ym.append([X * Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), Vector3(a[0], 0.12, a[1])), 0.4 + 0.03 * ym.size()])
	U.cogalt(kok, U.aglar("amas_yemlik", yemlik), ym, [30.0, 110.0], 48.0, true, "Yemlik")
	_revak(kok, X)
	if U.Bayrak.arsa_acik():
		_pazar(kok, X, yk, kit)
	U.koy(kok, SEMT, kit)


## Kaide ve üstünde kırılmış heykel kökü (0,68 × 0,78 taban, üst 2,9): tur 0 yalnız bacaklar ve etek, 1 gövdenin yarısı
static func heykel(o: U.Orgu, lod: int, tur: int) -> void:
	var pah := 0.04 if lod == 0 else 0.0
	o.kir = 0.3
	o.mal(U.KIREC_GRI)
	o.blok(Vector3(0, 0.12, 0), Vector3(0.96, 0.30, 0.96), pah, 59)
	o.mal(U.MERMER)
	o.blok(Vector3(0, 0.80, 0), Vector3(0.70, 1.10, 0.76), pah, 59)
	o.blok(Vector3(0, 1.42, 0), Vector3(0.86, 0.16, 0.90), pah)
	if tur == 0:
		o.donel(Vector3(-0.10, 1.49, 0), PackedVector2Array([Vector2(0.17, 0.0), Vector2(0.12, 0.10), Vector2(0.10, 0.34), Vector2(0.13, 0.52)]), 9 if lod == 0 else 6)
		o.donel(Vector3(0.14, 1.49, 0.06), PackedVector2Array([Vector2(0.15, 0.0), Vector2(0.11, 0.10), Vector2(0.09, 0.22)]), 9 if lod == 0 else 6)
	else:
		o.donel(Vector3(0, 1.49, 0), PackedVector2Array([Vector2(0.30, 0.0), Vector2(0.27, 0.25), Vector2(0.23, 0.6), Vector2(0.20, 0.86), Vector2(0.25, 1.1), Vector2(0.21, 1.22)]), 12 if lod == 0 else 7)
		if lod == 0:
			for i in 7:                     # giysi kıvrımları
				var a := TAU * i / 7.0
				o.blok(Vector3(cos(a) * 0.255, 1.95, sin(a) * 0.255), Vector3(0.05, 0.88, 0.07), 0.02, 63, Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.10))
	if lod == 0:                            # bağlama halkası ve ip
		o.mal(U.DEMIR)
		for i in 8:
			var a := TAU * i / 8.0
			o.blok(Vector3(cos(a) * 0.085, 1.02 + sin(a) * 0.085, 0.42), Vector3(0.022, 0.07, 0.022), 0.0, 63, Basis(Vector3.BACK, a))


## Ahşap yemlik 2 × 0,9 × 0,9: dört ayak, tahta tekne, içinde saman
static func yemlik(o: U.Orgu, lod: int) -> void:
	o.kir = 0.35
	o.mal(U.KIRIS)
	for x: float in [-0.88, 0.88]:
		for z: float in [-0.34, 0.34]:
			o.blok(Vector3(x, 0.40, z), Vector3(0.12, 0.92, 0.12), 0.015 if lod == 0 else 0.0, 63, Basis.IDENTITY, true)
	o.mal(U.TAHTA, U.P_AHSAP)
	for s: float in [-1.0, 1.0]:
		for i in (3 if lod == 0 else 1):
			o.blok(Vector3(0, 0.50 + i * 0.15 if lod == 0 else 0.65, s * (0.30 + (i * 0.045 if lod == 0 else 0.05))), Vector3(1.96, 0.14 if lod == 0 else 0.44, 0.04), 0.0, 63, Basis.IDENTITY, true)
		o.blok(Vector3(s * 0.94, 0.65, 0), Vector3(0.04, 0.44, 0.66), 0.0)
	o.blok(Vector3(0, 0.42, 0), Vector3(1.9, 0.04, 0.6), 0.0)
	o.mal(U.HASIR)
	_saman_ust(o, lod, 0.90, 0.30, 0.66, 0.20)


static func _saman_ust(o: U.Orgu, lod: int, rx: float, rz: float, y: float, h: float) -> void:
	var n := 10 if lod == 0 else 6
	var p: Array = []
	for i in n:
		var a := TAU * i / n
		p.append(Vector3(cos(a) * rx * (1.0 if absf(cos(a)) < 0.8 else 0.96), y, sin(a) * rz))
	for i in n:
		var a: Vector3 = p[i]
		var b: Vector3 = p[(i + 1) % n]
		var c := Vector3(a.x * 0.5, y + h * o.r.randf_range(0.7, 1.0), a.z * 0.5)
		var d := Vector3(b.x * 0.5, y + h * 0.85, b.z * 0.5)
		o.dort(b, a, c, d)
		o.uc(d, c, Vector3(0, y + h, 0))


## Saman yığını: ortası direkli, eteği dağınık (r 1,5; üst 2,5)
static func saman(o: U.Orgu, lod: int) -> void:
	var sg := 14 if lod == 0 else 8
	o.kir = 0.1
	o.ton_oyna = 0.4
	var ks := [Vector2(1.62, -0.1), Vector2(1.50, 0.25), Vector2(1.42, 0.8), Vector2(1.18, 1.35), Vector2(0.78, 1.9), Vector2(0.28, 2.3), Vector2(0.05, 2.38)]
	var yk: Array = []
	for i in ks.size():
		var s: Array = []
		for j in sg:
			var a := TAU * j / sg
			var q: float = ks[i].x * o.r.randf_range(0.92, 1.07)
			s.append(Vector3(cos(a) * q, ks[i].y + o.r.randf_range(-0.05, 0.05), sin(a) * q))
		yk.append(s)
	for i in ks.size() - 1:
		for j in sg:
			o.mal(U.HASIR)
			o.dort(yk[i][(j + 1) % sg], yk[i][j], yk[i + 1][j], yk[i + 1][(j + 1) % sg])
	o.mal(U.KIRIS)
	o.donel(Vector3(0, 2.2, 0), PackedVector2Array([Vector2(0.05, 0.0), Vector2(0.04, 0.6)]), 6)
	if lod > 0:
		return
	for i in 70:                         # sarkan saman demetleri
		var a := o.r.randf() * TAU
		var k := o.r.randi() % 5
		var t := o.r.randf()
		var c: Vector2 = ks[k].lerp(ks[k + 1], t)
		o.mal(U.HASIR)
		o.blok(Vector3(cos(a) * (c.x + 0.02), c.y - 0.05, sin(a) * (c.x + 0.02)), Vector3(o.r.randf_range(0.05, 0.12), o.r.randf_range(0.25, 0.5), 0.03), 0.0, 63,
			Basis(Vector3.UP, PI * 0.5 - a) * Basis.from_euler(Vector3(-0.45 - 0.16 * k, 0, o.r.randf_range(-0.6, 0.6))))


# ---------------------------------------------------------------- doğu kenarında kalan revak: x 19, z ±8,25 / ±16,5
static func _revak(kok: Node3D, X: Transform3D) -> void:
	var s: Array = []
	for z: float in [-16.5, -8.25, 8.25, 16.5]:
		s.append([X * Transform3D(Basis.IDENTITY, Vector3(19.0, 0.1, z)), 0.5])
	U.cogalt(kok, U.aglar("amas_sutun", func(o: U.Orgu, lod: int) -> void: o.sutun(Vector3.ZERO, 3.64, 0.36, "tam", U.MERMER, 0, 16, lod)), s, [36.0, 170.0], 60.0, true, "Sutun")
	U.forum_dolgu(kok, X, [["yigin", 19.0, 0.0, -0.3, Vector3(1.25, 1.35, 1.1)]], 0.1)
	U.tek(kok, U.aglar("amas_sacak", func(o: U.Orgu, lod: int) -> void:
		var pah := 0.04 if lod == 0 else 0.0
		o.kir = 0.3
		# kiriş: iki taş (sütundan sütuna), bir ucu kırık; üstünde tek yana eğik dam
		o.mal(U.MERMER)
		o.blok(Vector3(0, 3.95, -12.45), Vector3(0.58, 0.42, 8.3), pah)
		o.blok(Vector3(0, 3.95, -6.05), Vector3(0.58, 0.42, 4.5), pah)
		o.mal(U.KIRIS)
		for i in (12 if lod == 0 else 0):
			o.blok(Vector3(1.5, 4.24, -16.2 + i * 1.1), Vector3(3.3, 0.14, 0.12), 0.0, 63, Basis(Vector3.BACK, 0.05), true)
		o.mal(U.KIRIS)
		for z: float in [-16.2, -12.4, -8.3, -4.2]:
			o.blok(Vector3(2.95, 2.1, z), Vector3(0.18, 4.2, 0.18), 0.02 if lod == 0 else 0.0, 63, Basis.IDENTITY, true)
		o.mal(U.TAHTA, U.P_AHSAP)
		o.ac = 0.6
		o.dort(Vector3(-0.35, 4.27, -16.65), Vector3(3.25, 4.45, -16.65), Vector3(3.25, 4.45, -3.7), Vector3(-0.35, 4.27, -3.7), Vector3.DOWN)
		o.ac = 1.0
		o.kiremit(Vector3(-0.4, 4.30, -3.7), Vector3.FORWARD, Vector3(3.65, 0.17, 0), 12.95, lod)), X * Transform3D(Basis.IDENTITY, Vector3(19.0, 0.0, 0.0)), [40.0], true, "Sacak")
	U.govde(kok, "amas_direk", X, [[Vector3(21.95, 2.1, -16.2), Vector3(0.2, 4.2, 0.2)], [Vector3(21.95, 2.1, -12.4), Vector3(0.2, 4.2, 0.2)], [Vector3(21.95, 2.1, -8.3), Vector3(0.2, 4.2, 0.2)], [Vector3(21.95, 2.1, -4.2), Vector3(0.2, 4.2, 0.2)]])


static func _zemin(kok: Node3D, X: Transform3D, yk: Callable, kit: Array) -> void:
	U.cim(kok, X, Rect2(-21, -18.5, 42, 37), 1.5, yk, func(x: float, z: float) -> Color:
		var c := U.C_TOPRAK.lerp(U.C_CAMUR, smoothstep(0.25, 0.7, U.obek(x, z, 6.0, 4.0)))
		c = c.lerp(U.C_KURU, smoothstep(0.8, 1.0, U.obek(x, z, 5.0, 8.0)) * 0.5)
		c.a = 0.15                          # çiğnenmiş, otsuz
		return c)
	# su birikintileri: ıslak çamur, düz ve ince; kenarı düzensiz
	var pl: Array = []
	for a: Array in [[-5.0, 5.4, 1.5], [4.6, -9.6, 1.9], [-14.5, 2.0, 1.3], [12.2, 2.4, 1.6], [0.6, 12.6, 1.4], [-2.0, -6.6, 1.1]]:
		var y: float = yk.call(a[0], a[1])
		var duz := true
		for q: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			duz = duz and absf(float(yk.call(float(a[0]) + q.x * float(a[2]), float(a[1]) + q.y * float(a[2]))) - y) < 0.12
		if duz:
			pl.append([X * Transform3D(Basis(Vector3.UP, float(a[0])) * Basis.from_scale(Vector3(a[2], 1, a[2])), Vector3(a[0], y + 0.012, a[1])), 0.4])
	U.cogalt(kok, U.aglar("amas_su", func(o: U.Orgu, _lod: int) -> void:
		o.mal(U.CAMUR, 0, 1.0)
		var n := 18
		for i in n:
			var p := func(j: int) -> Vector3: return Vector3(cos(TAU * j / n), 0, sin(TAU * j / n)) * (0.82 + 0.16 * sin(j * 2.4 * TAU / n * 2.0) + 0.08 * cos(j * 5.0 * TAU / n))
			o.uc(p.call((i + 1) % n), p.call(i), Vector3(0, 0.004, 0)), 1), pl, [60.0], 60.0, false, "Su")
	U.serp(kit, X, Rect2(-20.5, -18, 41, 36), 90, 71, [["ot_kuru_a", 5.0], ["ot_a_a", 1.0]], func(x: float, z: float) -> float: return float(yk.call(x, z)) - 0.02, func(x: float, z: float) -> float: return 0.0 if Vector2(x, z).length() < 4.0 else (0.9 if absf(x) > 17.0 or absf(z) > 15.0 else 0.12))


# ---------------------------------------------------------------- arsa: ağıllar, saman, atlar
static func _pazar(kok: Node3D, X: Transform3D, yk: Callable, kit: Array) -> void:
	# iki açık ağıl: dal çit
	var n := 0
	for a: Array in [[-15.5, 0.0, 2, 3], [13.6, -14.6, 3, 2]]:
		var kt: Array = []
		var nx: int = a[2]
		var nz: int = a[3]
		for i in nx:
			for s: float in [-1.0, 1.0]:
				if n == 1 and s > 0.0 and i == 1:
					continue
				_cit(X, kit, kt, yk, float(a[0]) + (i - (nx - 1) * 0.5) * 3.0, float(a[1]) + s * nz * 1.5, 0.0)
		for i in nz:
			for s: float in [-1.0, 1.0]:
				if n == 0 and s > 0.0 and i == 1:
					continue                    # ağız
				_cit(X, kit, kt, yk, float(a[0]) + s * nx * 1.5, float(a[1]) + (i - (nz - 1) * 0.5) * 3.0, 90.0)
		U.govde(kok, "amas_agil_%d" % n, X, kt)
		n += 1
	# bağlama direkleri (yatay sırık, iki dikme) ve yanlarında atlar
	var bd: Array = []
	for a: Array in [[2.6, 9.6, 12.0], [5.2, -3.4, 74.0], [-6.2, -12.6, 100.0]]:
		var T := X * Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), Vector3(a[0], float(yk.call(a[0], a[1])) - 0.05, a[1]))
		bd.append([T, 0.5])
		U.govde(kok, "amas_sirik_%d" % bd.size(), T, [[Vector3(0, 0.6, 0), Vector3(3.6, 1.2, 0.16)]])
	U.cogalt(kok, U.aglar("amas_sirik", func(o: U.Orgu, lod: int) -> void:
		o.kir = 0.3
		o.mal(U.KIRIS)
		for x: float in [-1.7, 0.0, 1.7]:
			o.donel(Vector3(x, -0.1, 0), PackedVector2Array([Vector2(0.075, 0.0), Vector2(0.065, 1.32)]), 7 if lod == 0 else 5)
		o.xf = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(1.95, 1.08, 0.08))
		o.donel(Vector3.ZERO, PackedVector2Array([Vector2(0.055, 0.0), Vector2(0.05, 3.9)]), 7 if lod == 0 else 5)
		o.xf = Transform3D.IDENTITY
		if lod == 0:
			o.mal(U.HASIR)
			for x: float in [-1.2, 0.7, 1.3]:
				o.blok(Vector3(x, 0.95, 0.09), Vector3(0.03, 0.36, 0.03), 0.0)), bd, [34.0, 140.0], 48.0, true, "Sirik")
	var sm: Array = []
	for a: Array in [[-17.4, -9.6, 1.0], [-14.6, -12.2, 0.8], [6.4, 14.2, 0.95], [16.4, 3.6, 0.75]]:
		var e := U.oynat(X, a[0], a[1], rad_to_deg(float(a[0])), [[Vector3.ZERO, Vector3(2.5, 1.5, 2.5) * float(a[2])]], 2.4)
		var T := X * Transform3D(Basis(Vector3.UP, float(a[0])) * Basis.from_scale(Vector3.ONE * float(a[2])), Vector3(e.x, float(yk.call(e.x, e.y)) - 0.05, e.y))
		sm.append([T, 0.5])
		U.govde(kok, "amas_saman_%d" % sm.size(), T.orthonormalized(), [[Vector3(0, 0.7 * float(a[2]), 0), Vector3(2.5, 1.5, 2.5) * float(a[2])], [Vector3(0, 1.7 * float(a[2]), 0), Vector3(1.3, 0.9, 1.3) * float(a[2])]])
	U.cogalt(kok, U.aglar("amas_saman", saman), sm, [36.0, 200.0], 48.0, true, "Saman")
	# heykel kaideleri öbeği (kit), meydanın kuzey ucunda
	for a: Array in [[-1.5, 15.2, 176.0], [15.6, -3.4, 88.0]]:
		var T := X * Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), Vector3(a[0], float(yk.call(a[0], a[1])) - 0.05, a[1]))
		kit.append(["amastrianon_kaideler", T, 0, 0.5])
		U.govde(kok, "amas_kaideler_%d" % int(a[1]), T, [[Vector3(-3.5, 0.6, 0.0), Vector3(2.0, 1.7, 1.8)], [Vector3(-0.8, 0.6, 0.0), Vector3(2.2, 1.7, 1.8)], [Vector3(2.0, 0.6, 0.0), Vector3(2.0, 1.7, 1.8)], [Vector3(4.6, 0.5, 0.0), Vector3(1.8, 1.3, 1.6)]])
	var at := [[-12.0, -8.0, 200.0, "at"], [12.2, 7.2, 40.0, "at"], [-10.4, 9.4, 300.0, "katir"], [9.6, -10.0, 220.0, "at"], [1.8, 8.4, 10.0, "at"], [3.4, 8.2, 16.0, "at"], [6.3, -4.0, 270.0, "at"], [6.0, -2.4, 262.0, "katir"],
		[-7.4, -12.9, 95.0, "at"], [-15.8, -1.4, 60.0, "at"], [-14.4, 1.6, 200.0, "at"], [13.0, -14.8, 130.0, "esek"], [14.8, -13.6, 310.0, "at"]]
	for i in at.size():
		var h: Array = at[i]
		var renk: Color = [Color("7a5236"), Color("4a3428"), Color("a07a50"), Color("c8bca8"), Color("5a3c28")][i % 5]
		var e := U.oynat(X, h[0], h[1], h[2], [[Vector3.ZERO, U.hayvan_kutu(h[3])]])
		U.hayvan(kok, X * Transform3D(Basis(Vector3.UP, deg_to_rad(h[2])), Vector3(e.x, float(yk.call(e.x, e.y)) - 0.02, e.y)), h[3], renk if h[3] == "at" else Color("7a7068"), "otla" if i % 3 == 0 else "dur", "amas_at_%d" % i)
	for a: Array in [["su_yalak_a", -9.0, -4.6, 70.0, Vector3(2.2, 0.6, 1.0)], ["araba", 9.6, 12.6, 200.0, Vector3(1.5, 1.24, 2.3)]]:
		var e := U.oynat(X, a[1], a[2], a[3], [[Vector3.ZERO, a[4]]])
		var T := X * Transform3D(Basis(Vector3.UP, deg_to_rad(a[3])), Vector3(e.x, float(yk.call(e.x, e.y)) - 0.02, e.y))
		if a[0] == "araba":
			U.araba(kok, T, "amas_araba", 2)
			continue
		kit.append([a[0], T, 0, 0.5])
		U.govde(kok, "amas_%s" % a[0], T, [[Vector3(0, (a[4] as Vector3).y * 0.5, 0), a[4]]])


static func _cit(X: Transform3D, kit: Array, kt: Array, yk: Callable, x: float, z: float, don: float) -> void:
	var y := float(yk.call(x, z))
	kit.append(["bag_dalcit30", X * Transform3D(Basis(Vector3.UP, deg_to_rad(don)), Vector3(x, y - 0.02, z)), 0, 0.5])
	kt.append([Vector3(x, y + 0.6, z), Vector3(3.0, 1.2, 0.25), don])
