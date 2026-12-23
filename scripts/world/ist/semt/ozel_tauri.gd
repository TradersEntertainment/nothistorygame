extends RefCounted
## SEMT özel kurucu (yazan S1, yardımcı D): Tauri (Theodosius Forumu). Çayırlaşmış geniş meydan; kabartmalı sütun, damla desenli
## kırık dev sütunlar, yarı dolmuş zafer takı, devrik mermerler, hayvan pazarı. forumlar.gd _tauri (k 0,6) kutuları giydirilir.
## Damla deseni: Theodosius takının bugün de duran gövdelerindeki budanmış dal (gözyaşı) kabartması.

const SEMT := "Tauri"
const PARCA := ["theodosius_sutunu", "zafer_taki", "bag_dalcit30", "su_yalak_a", "cinar_a", "ot_a_a", "ot_b_a", "ot_c_a", "ot_d_a", "ot_kuru_a", "papatya_a", "gelincik_a", "yol_mese25_kr1", "yol_mese25_kr2"]
const GIZLE := ["tauri"]

const U := preload("res://scripts/world/ist/semt/ozel_mese.gd")

const DOLGU := [["devrik0", 24.036, -24.513, 144, Vector3(0.85, 1.0, 1.0)], ["devrik1", -21.119, -17.856, 133], ["devrik2", -20.706, -22.778, 6, Vector3(0.9, 1.0, 1.1)], ["devrik0", -7.536, -26.515, 144, Vector3(0.8, 1.0, 1.1)],
	["devrik2", 1.843, 15.949, 133, Vector3(0.8, 1.0, 1.0)], ["devrik1", -18.643, 10.376, 21], ["devrik0", -18.805, -6.912, 1, Vector3(1.0, 1.0, 0.85)], ["devrik2", -17.057, 26.013, 17, Vector3(1.3, 1.0, 0.8)],
	["havuz", -14.58, -9.72, 0], ["kaide1", -20.088, -12.15, 0], ["kaide", -20.088, 12.15, 0], ["kaide", 20.088, -12.15, 0], ["kaide1", 20.088, 12.15, 0],
	["seki", 21.886, 9.477, 60], ["seki", -21.886, 9.477, -60], ["seki", -21.886, -9.477, -120], ["seki", 0.0, -18.954, 0], ["seki", 21.886, -9.477, 120], ["bilezik", 12.96, -13.365, 0],
	["kasnak", 17.82, 6.075, 0], ["kasnak", 19.12, 6.075, 0], ["kasnak", 20.42, 6.075, 0], ["kasnak", 21.72, 6.075, 0]]


static func kur(kok: Node3D, _bolum: String) -> void:
	var X := U.eser_xf("tauri")
	var kit: Array = []
	kit.append(["theodosius_sutunu", X * Transform3D(Basis.from_scale(Vector3(0.62, 0.68, 0.62)), Vector3(10.8, 0.14, 0)), 0, 0.5])
	U.tek(kok, U.aglar("tauri_merdiven", func(o: U.Orgu, lod: int) -> void: U.merdiven(o, lod, 19, 0.271, 0.42, 1.8, 0.03)), X * Transform3D(Basis.IDENTITY, Vector3(10.8, 0.1, 10.63)), [40.0], true, "Merdiven")
	kit.append(["zafer_taki", X * Transform3D(Basis(Vector3.UP, PI * 0.5) * Basis.from_scale(Vector3(0.48, 0.49, 0.45)), Vector3(-34.2, 0.1, 0)), 0, 0.5])
	U.tek(kok, U.aglar("tauri_tak_dolgu", tak_dolgu), X * Transform3D(Basis.IDENTITY, Vector3(-34.2, 0.1, 0)), [40.0, 160.0], false, "Dolgu")
	U.tek(kok, U.aglar("tauri_damla_tam", func(o: U.Orgu, lod: int) -> void: anit(o, lod, 7.8, true)), X * Transform3D(Basis.IDENTITY, Vector3(-34.2, 0.1, -15.8)), [48.0], true, "Damla")
	U.tek(kok, U.aglar("tauri_damla_kirik", func(o: U.Orgu, lod: int) -> void: anit(o, lod, 3.9, false)), X * Transform3D(Basis.IDENTITY, Vector3(-34.2, 0.1, 15.8)), [48.0], true, "Damla")
	U.forum_dolgu(kok, X, DOLGU)
	_zemin(kok, X, kit)
	if U.Bayrak.arsa_acik():
		_yeni(kok, X, kit)
	U.koy(kok, SEMT, kit)


## Damla desenli gövde: y boyunca, r yarıçap, h boy; sıra sıra sığ damla kabartma (budanmış dal gözü), kırık ucu pürüzlü
const DAMLA := [Vector2(0, -0.34), Vector2(0.7, -0.24), Vector2(1.0, 0.0), Vector2(0.62, 0.30), Vector2(0, 0.64), Vector2(-0.62, 0.30), Vector2(-1.0, 0.0), Vector2(-0.7, -0.24)]

static func damla(o: U.Orgu, lod: int, r: float, h: float, kirik: bool) -> void:
	var sg := 22 if lod == 0 else 11
	o.mal(U.MERMER)
	var hu := h - (r * 0.35 if kirik else 0.0)
	var ks := PackedVector2Array()
	for i in (6 if lod == 0 else 2):
		var t := float(i) / (5 if lod == 0 else 1)
		ks.append(Vector2(r * (1.0 - 0.07 * t), hu * t))
	o.donel(Vector3.ZERO, ks, sg, not kirik)
	if kirik:                            # çapraz kırık: kenar dalgalı, ortası çukur
		var ru := ks[-1].x
		var fz := o.r.randf() * TAU
		var y := func(j: int) -> float: return hu + r * (0.22 + 0.20 * cos(TAU * j / sg + fz) + 0.07 * sin(TAU * j / sg * 5.0 + fz))
		for j in sg:
			var a := TAU * j / sg
			var b := TAU * (j + 1) / sg
			var p := Vector3(cos(a) * ru, hu, sin(a) * ru)
			var q := Vector3(cos(b) * ru, hu, sin(b) * ru)
			var pu := Vector3(p.x * 0.97, y.call(j), p.z * 0.97)
			var qu := Vector3(q.x * 0.97, y.call((j + 1) % sg), q.z * 0.97)
			o.dort(q, p, pu, qu)
			var pi := Vector3(p.x * 0.5, lerpf(pu.y, hu + r * 0.15, 0.6), p.z * 0.5)
			var qi := Vector3(q.x * 0.5, lerpf(qu.y, hu + r * 0.15, 0.6), q.z * 0.5)
			o.dort(qu, pu, pi, qi)
			o.uc(qi, pi, Vector3(0, hu + r * 0.12, 0))
	if lod > 0:
		return
	var ad := 8
	var dy := r * 0.92
	var n := int((hu - r * 0.3) / dy)
	for i in n:
		for j in ad:
			var a := TAU * (j + 0.5 * (i % 2)) / ad
			var ym := r * 0.40 + i * dy
			var tt := o._t()
			var i0 := o.v.size()
			var ko := Vector2(o.r.randf(), o.r.randf())
			var rm := r * (1.0 - 0.07 * ym / h)
			var e := Vector3(cos(a), 0, sin(a))
			o.kose(e * (rm + r * 0.07) + Vector3(0, ym, 0), e, ko, tt)
			for d: Vector2 in DAMLA:
				var ac := a - d.x * 0.33
				var er := Vector3(cos(ac), 0, sin(ac))
				var nr := (er - Vector3(-sin(a), 0, cos(a)) * d.x * 0.55 + Vector3.UP * d.y * 0.9).normalized()
				o.kose(er * (rm * 1.002) + Vector3(0, ym + d.y * dy, 0), nr, ko + Vector2(d.x * r * 0.3, -d.y * dy) * 0.5, tt, 0.72)
			for q in 8:
				o.ix.append_array(PackedInt32Array([i0, i0 + 1 + (q + 1) % 8, i0 + 1 + q]))


## Basamaklı ayak (4,6 → 3,5), kaide (3 × 0,96), başlık altı taşı ve damlalı gövde; tam ise başlıklı
static func anit(o: U.Orgu, lod: int, h: float, tam: bool) -> void:
	var pah := 0.04 if lod == 0 else 0.0
	o.kir = 0.25
	for q: Array in [[4.6, 0.0, 0.28], [4.05, 0.28, 0.56], [3.5, 0.56, 0.84]]:
		var n := 3 if lod == 0 else 1
		for i in n:
			for j in n:
				if n == 3 and i == 1 and j == 1:
					continue
				o.mal([U.MERMER, U.KIREC_ACIK, U.KIREC_GRI][(i * 2 + j) % 3])
				var g: float = float(q[0]) / n
				o.blok(Vector3((i - (n - 1) * 0.5) * g, (float(q[1]) + float(q[2])) * 0.5 - 0.02, (j - (n - 1) * 0.5) * g), Vector3(g - 0.012, float(q[2]) - float(q[1]) + 0.04, g - 0.012), pah, 59)
	o.mal(U.MERMER)
	o.blok(Vector3(0, 1.32, 0), Vector3(2.9, 0.98, 2.9), pah, 59)
	if lod == 0:
		for s in 4:
			var b := Basis(Vector3.UP, s * PI * 0.5)
			for q: Array in [[Vector3(0, 0.95, 1.47), Vector3(2.98, 0.14, 0.10)], [Vector3(0, 1.72, 1.47), Vector3(2.6, 0.06, 0.05)], [Vector3(-0.75, 1.34, 1.46), Vector3(0.05, 0.62, 0.05)], [Vector3(0.75, 1.34, 1.46), Vector3(0.05, 0.62, 0.05)]]:
				o.blok(b * (q[0] as Vector3), q[1], 0.015, 63, b)
	o.blok(Vector3(0, 1.98, 0), Vector3(3.5, 0.35, 3.5), pah)
	o.blok(Vector3(0, 2.28, 0), Vector3(1.4, 0.3, 1.4), pah)
	var x0 := o.xf
	o.xf = x0 * Transform3D(Basis.IDENTITY, Vector3(0, 2.42, 0))
	damla(o, lod, 0.53, h, not tam)
	if tam:
		o.baslik(Vector3(0, h, 0), 0.50, 1.02, 18, lod)
	o.xf = x0


## Takın üç gözü örülmüş (gövdesi doludur): moloz örgü, gözün 20 cm içinde
static func tak_dolgu(o: U.Orgu, lod: int) -> void:
	for s in 2:
		o.xf = Transform3D(Basis(Vector3.UP, PI * 0.5 + PI * s), Vector3.ZERO)
		o.duvar(Vector3(-5.2, 0, 1.55), Vector3.RIGHT, 10.4, 5.2, 0.5, "moloz", Callable(), lod, 1, {"uc_kapali": true, "ust_kapali": true})
	o.xf = Transform3D.IDENTITY


static func _yuk(X: Transform3D) -> Callable:
	return func(x: float, z: float) -> float:
		var w := X * Vector3(x, 0, z)
		return maxf(0.17, U.zy(w.x, w.z) - X.origin.y + 0.025)


static func _iz(x: float, z: float) -> float:
	# Mese'nin meydandan geçen basılmış izi (z boyunca) ve pazara giden kol
	var d := absf(x + 1.5 * sin(z * 0.09) + 1.0) - 2.8
	d = minf(d, absf(z - 13.0 - x * 0.2) - 1.0 if x < 2.0 and x > -26.0 else 9.0)
	return clampf(1.0 - d * 0.55 + 0.35 * sin(x * 1.3) * sin(z * 1.1), 0.0, 1.0)


static func _zemin(kok: Node3D, X: Transform3D, kit: Array) -> void:
	var yk := _yuk(X)
	U.cim(kok, X, Rect2(-36, -27, 72, 54), 1.8, yk, func(x: float, z: float) -> Color:
		var c := U.C_OT.lerp(U.C_KURU, smoothstep(0.4, 0.85, U.obek(x, z, 8.0, 2.0)))
		return c.lerp(U.C_TOPRAK, maxf(_iz(x, z), smoothstep(0.78, 0.98, U.obek(x, z, 5.0, 5.0)) * 0.8)))
	# levhanın kenar taşları
	var kn: Array = []
	for s: float in [-1.0, 1.0]:
		for i in 24:
			kn.append([X * Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(-34.5 + i * 3.0, 0, s * 27.0)), 0.5])
		for i in 18:
			kn.append([X * Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * 36.0, 0, -25.5 + i * 3.0)), 0.5])
	U.cogalt(kok, U.aglar("tauri_kenar", func(o: U.Orgu, lod: int) -> void:
		var x := -1.5
		for w: float in [1.1, 0.8, 1.1]:
			o.mal([U.KIREC, U.KIREC_ACIK, U.KIREC_GRI][o.r.randi() % 3])
			o.blok(Vector3(x + w * 0.5, -0.12, -0.24), Vector3(w - 0.02, 0.58, 0.5), 0.04 if lod == 0 else 0.0, 63 - 4)
			x += w), kn, [30.0, 120.0], 48.0, false, "Kenar")
	# eski döşemeden kalan plak öbekleri (Mese izinin iki yanında)
	var r := RandomNumberGenerator.new()
	r.seed = 393
	for a: Array in [[3.5, -19.0], [4.2, -13.5], [-5.6, -6.0], [-5.0, 3.0], [4.8, 6.5], [4.0, 18.0], [-28.5, 1.5], [-28.0, -5.0], [-6.0, 21.0]]:
		var p := X * Vector3(a[0], 0, a[1])
		var w := X * Vector3(a[0], 0, float(a[1]) + 5.0)
		var u := Vector2(w.x - p.x, w.z - p.z).normalized().rotated(r.randf_range(-0.08, 0.08))
		var m := p + Vector3(u.x, 0, u.y) * 2.5
		var y := X.origin.y + maxf(0.17, U.zy(m.x, m.z) - X.origin.y + 0.025)
		kit.append([["yol_mese25_kr1", "yol_mese25_kr2"][r.randi() % 2], Transform3D(Basis(Vector3(u.x, 0, u.y), Vector3.UP, Vector3(-u.y, 0, u.x)), Vector3(p.x, y + 0.008, p.z)), 0, r.randf_range(0.35, 0.65)])
	U.serp(kit, X, Rect2(-35.5, -26.5, 71, 53), 900, 43, [["ot_a_a", 5.0], ["ot_b_a", 4.0], ["ot_c_a", 3.0], ["ot_d_a", 1.5], ["ot_kuru_a", 2.0], ["papatya_a", 1.6], ["gelincik_a", 0.4]], func(x: float, z: float) -> float: return float(yk.call(x, z)) - 0.02,
		func(x: float, z: float) -> float:
			if absf(x - 10.8) < 3.0 and absf(z) < 3.0:
				return 0.0
			return (1.0 - _iz(x, z)) * (0.25 + 0.75 * U.obek(x, z, 5.0, 2.0)))


# ---------------------------------------------------------------- arsa: devrik dev gövdeler, hayvan pazarı, tek çınar
static func _yeni(kok: Node3D, X: Transform3D, kit: Array) -> void:
	var yk := _yuk(X)
	# devrik iki gövde ve bir kök: Theodosius takının sütunları
	for a: Array in [[-24.0, 3.2, 38.0, 5.2, "tauri_devrik_a"], [-13.0, 4.0, 118.0, 3.6, "tauri_devrik_b"], [23.5, 6.0, 72.0, 4.6, "tauri_devrik_a"]]:
		var boy: float = 5.2 if a[4] == "tauri_devrik_a" else 3.6
		var e := U.oynat(X, a[0], a[1], a[2], [[Vector3.ZERO, Vector3(boy, 1.35, 1.3)]], 2.4)
		var T := X * Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), Vector3(e.x, float(yk.call(e.x, e.y)) + 0.62, e.y))
		U.tek(kok, U.aglar(a[4], func(o: U.Orgu, lod: int) -> void:
			o.kir = 0.3
			o.xf = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(boy * 0.5, 0, 0))
			damla(o, lod, 0.75, boy, true)
			o.xf = Transform3D(Basis(Vector3.BACK, -PI * 0.5), Vector3(boy * 0.5 - 0.02, 0, 0))
			o.donel(Vector3.ZERO, PackedVector2Array([Vector2(0.75, 0.0), Vector2(0.73, 0.02)]), 18)
			o.xf = Transform3D.IDENTITY), T, [40.0, 220.0], true, "Devrik")
		U.govde(kok, "tauri_devrik_%d" % int(a[0]), T, [[Vector3(0, 0, 0), Vector3(boy, 1.35, 1.3)]])
	# iki ağıl: örme çit, bir kenarı açık; koyun, keçi, at
	var ag := 0
	for a: Array in [[12.0, 10.0, 3, 2, 0.0], [25.0, -14.0, 2, 3, 0.0]]:
		var nx: int = a[2]
		var nz: int = a[3]
		var pan: Array = []                 # [x, z, dönüş] ağıl ortasına göre
		for i in nx:
			for s: float in [-1.0, 1.0]:
				if s < 0.0 and i == nx - 1:
					continue            # ağıl ağzı
				pan.append([(i - (nx - 1) * 0.5) * 3.0, s * nz * 1.5, 0.0])
		for i in nz:
			for s: float in [-1.0, 1.0]:
				pan.append([s * nx * 1.5, (i - (nz - 1) * 0.5) * 3.0, 90.0])
		var e := U.oynat(X, a[0], a[1], 0.0, pan.map(func(q: Array) -> Array: return [Vector3(q[0], 0, q[1]), Vector3(3.0, 1.2, 0.25), q[2]]), 2.0)
		var kt: Array = []
		for q: Array in pan:
			_cit(X, kit, kt, yk, e + Vector2(q[0], q[1]), q[2])
		U.govde(kok, "tauri_agil_%d" % ag, X, kt)
		ag += 1
	var r := RandomNumberGenerator.new()
	r.seed = 88
	var hy := [["koyun", 9.5, 9.0], ["koyun", 10.9, 10.8], ["koyun", 12.7, 9.2], ["koyun", 14.1, 11.4], ["keci", 10.1, 11.8], ["koyun", 14.9, 9.4], ["okuz", 24.0, -15.7], ["okuz", 26.2, -12.9], ["at", 23.8, -11.1],
		["katir", -8.6, 10.4], ["at", 18.6, -15.5], ["esek", 19.4, -12.6]]
	for i in hy.size():
		var h: Array = hy[i]
		var renk: Color = {"koyun": Color("ece4d2"), "keci": Color("5b4a3a"), "okuz": Color("8d6b48"), "at": Color("7a5236"), "katir": Color("5e4c3c"), "esek": Color("8a8078")}[h[0]]
		var don := r.randf() * 360.0
		var e := U.oynat(X, h[1], h[2], don, [[Vector3.ZERO, U.hayvan_kutu(h[0])]], 1.0)
		U.hayvan(kok, X * Transform3D(Basis(Vector3.UP, deg_to_rad(don)), Vector3(e.x, float(yk.call(e.x, e.y)) - 0.02, e.y)), h[0], renk.lightened(r.randf_range(-0.05, 0.08)), "otla" if i % 3 else "dur", "tauri_hayvan_%d" % i)
	for a: Array in [["su_yalak_a", 8.0, 15.0, 80.0, Vector3(2.2, 0.6, 1.0)], ["su_yalak_a", 20.2, -9.0, 5.0, Vector3(2.2, 0.6, 1.0)], ["araba", -15.5, 6.0, 250.0, Vector3(1.5, 1.24, 2.3)]]:
		var e := U.oynat(X, a[1], a[2], a[3], [[Vector3.ZERO, a[4]]])
		var T := X * Transform3D(Basis(Vector3.UP, deg_to_rad(a[3])), Vector3(e.x, float(yk.call(e.x, e.y)), e.y))
		if a[0] == "araba":
			U.araba(kok, T, "tauri_araba", 2)
			continue
		kit.append([a[0], T, 0, 0.5])
		U.govde(kok, "tauri_%s_%d" % [a[0], int(a[2])], T, [[Vector3(0, (a[4] as Vector3).y * 0.5, 0), a[4]]])
	var C := X * Transform3D(Basis.from_scale(Vector3.ONE * 0.9), Vector3(9.5, float(yk.call(9.5, 20.0)), 20.0))
	kit.append(["cinar_a", C, 0, 0.5])
	U.govde(kok, "tauri_cinar", C.orthonormalized(), [[Vector3(0, 1.8, 0), Vector3(1.1, 3.6, 1.1)]])


static func _cit(X: Transform3D, kit: Array, kt: Array, yk: Callable, p: Vector2, don: float) -> void:
	var y := float(yk.call(p.x, p.y))
	kit.append(["bag_dalcit30", X * Transform3D(Basis(Vector3.UP, deg_to_rad(don)), Vector3(p.x, y - 0.02, p.y)), 0, 0.5])
	kt.append([Vector3(p.x, y + 0.6, p.y), Vector3(3.0, 1.2, 0.25), don])
