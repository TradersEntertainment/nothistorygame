extends RefCounted
## SEMT özel kurucusu: Mangana (yazan: S1 kol B-c). Yıkık silah deposunun isli kemerleri ve çökük tonozu, Aziz Georgios manastırının
## duvarı, taş gülle yığınları, defne ve sarmaşık. Büyük Saray'dan farkı: revak ve mermer yok; is, moloz, defne var.
## Katı her şey yalnız --semt-arsa ile, kendi kutularıyla.

const SEMT := "Mangana"
const PARCA := ["defne_a", "defne_b", "sarmasik_a"]

const O := preload("res://scripts/world/ist/semt/ozel_ayasofya.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const ADLAR := ["Mangana"]
const IS_TAS := [3, 0, 1, 3]


static func kur(kok: Node3D, _bolum: String) -> void:
	O.bitki_yenile(kok)
	var d := O.Diz.new(SEMT)
	var i := O.Is.new()
	if O.arsa():
		_kemer_sirasi(kok, d, i)
		_depo(kok, d, i)
		_manastir(kok, d, i)
		_defne(kok, d)
	O.duvar_kapla(i, ADLAR, {"tugla": 3, "tugla_n": 3, "tas": [3, 0, 1], "kir": func(_x: float, y: float) -> float: return 0.32 + 0.1 * sin(_x * 0.8) + 0.05 * y, "tepe": "kirik"})
	var ot := ["ot_a_a", "ot_kuru_a", "ot_b_a", "ot_c_a", "ot_d_a", "balliba_a"]
	O.cayir(kok, Rect2(60, -229, 40, 20), ADLAR, ot, 1.05, 0.62, 31)
	O.cayir(kok, Rect2(100, -230, 28, 26), ADLAR, ot, 1.1, 0.55, 32)
	O.cayir(kok, Rect2(60, -290, 90, 60), ADLAR, ot, 1.5, 0.42, 33)
	d.bitir(kok)
	i.kos(kok)


## İs: kemer ağızlarının üstünden yukarı, pencere kenarında koyulaşan kir payı
static func _isi(dl: Array) -> Callable:
	return func(x: float, y: float) -> float:
		var k := 0.26
		for q: Dictionary in dl:
			var dx := absf(x - float(q["x"]))
			var ust := float(q["s"]) + float(q["r"])
			if y > float(q["s"]) - 0.4:
				k = maxf(k, 0.74 - 0.2 * dx / float(q["r"]) - 0.07 * maxf(0.0, y - ust))
		return clampf(k + 0.06 * sin(x * 2.1 + y), 0.12, 0.74)


## Yol kenarındaki kemer dizisi: deponun ayakta kalan ön yüzü (üç göz, geçilir)
static func _kemer_sirasi(kok: Node3D, d: O.Diz, i: O.Is) -> void:
	var L := 14.4
	var t := O.yer_min(105.2, -220.2, 90.0, L * 0.5, 0.7, -0.15)      # yerel x kuzeye (−z), +z doğuya
	var dl := [{"x": 2.7, "s": 2.35, "r": 1.6}, {"x": 7.2, "s": 2.35, "r": 1.6}, {"x": 11.7, "s": 2.35, "r": 1.6}]
	var ust := func(x: float) -> float:
		if x < 4.9:
			return 5.2 + 0.5 * sin(x * 1.9)
		if x < 9.6:
			return 7.3 - 0.35 * absf(x - 6.4) + 0.3 * sin(x * 3.1)
		return 5.35 - 0.1 * (x - 9.6) + 0.22 * sin(x * 2.7) if x < 13.5 else 3.9
	i.ekle("depo_kemer", func(g: O.Ag) -> void:
		g.duvar(Transform3D(Basis.IDENTITY, Vector3(-L * 0.5, 0, 0)), L, ust, 1.25, {"tugla": 3, "tugla_n": 5, "tas": IS_TAS, "delik": dl, "kemer_t": 0.6, "kir": _isi(dl)})
		# dışa çıkan payandalar ve kesik kemer başları
		for k: int in [1, 2]:
			var x := -L * 0.5 + 0.45 + k * 4.5
			g.boya(3, 0, 0.42, 0.45)
			for m in 5:
				g.tas(Transform3D(Basis(Vector3.UP, g.g.randf_range(-0.03, 0.03)), Vector3(x, m * 0.55, 0.95)), Vector3(0.85 - 0.02 * m, 0.54, 0.75 - 0.06 * m), 0.05)
			for m in 4:
				var a := 0.28 * m
				g.boya(O.TUGLA, 0, 0.4, 0.5)
				g.tas(Transform3D(Basis(Vector3.RIGHT, a), Vector3(x, 2.9 + sin(a) * 2.2, 0.75 + (1.0 - cos(a)) * 2.2)), Vector3(0.6, 0.62, 0.42), 0.04)
		# düşmüş duvar parçaları
		for k in 22:
			var p := Vector2(g.g.randf_range(-7.4, 7.4), g.g.randf_range(1.1, 2.7) * (1.0 if g.g.randf() < 0.75 else -0.75))
			if absf(fposmod(p.x + 7.2 - 2.7 + 2.25, 4.5) - 2.25) < 1.5:
				continue
			g.boya([3, 5, 0, 7][k % 4], 0, 0.42 + g.g.randf_range(-0.12, 0.12), 0.45)
			g.tas(Transform3D(Basis(Vector3.UP, g.g.randf() * TAU) * Basis(Vector3.RIGHT, g.g.randf_range(-0.35, 0.35)), Vector3(p.x, -0.1 + 0.16 * p.y * 0.3, p.y)), Vector3(g.g.randf_range(0.35, 1.0), g.g.randf_range(0.25, 0.6), g.g.randf_range(0.3, 0.8)), 0.06), t, 40.0)
	for q: Array in [[-6.65, 1.1], [-2.25, 1.3], [2.25, 1.3], [6.8, 1.0]]:
		O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(q[0], 2.6, 0.15)), Vector3(q[1], 5.2, 1.65))
	for q: Dictionary in dl:
		O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(float(q["x"]) - L * 0.5, 5.0, 0)), Vector3(3.4, 1.9, 1.25))
	# sarmaşık ayağa ve kemer üstüne tutunur; gözler açık kalır
	for q: Array in [[2.25, 0.5, Vector3(0.31, 1.25, 0.8)], [-0.5, 4.75, Vector3(0.8, 0.72, 0.9)]]:
		d.ekle("sarmasik_b", t * Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(q[2]), Vector3(q[0], q[1], -0.64)), 0.45)
	_gulle(kok, i, 97.0, -226.8, 3)
	_gulle(kok, i, 103.0, -212.6, 4)


## Deponun batı gövdesi: arka duvar, kör kemerler, ayakta kalan üç kaburga, yarısı çökük tonoz kabuğu
static func _depo(kok: Node3D, d: O.Diz, i: O.Is) -> void:
	var t := O.yer_min(88.8, -220.6, 0.0, 6.8, 4.0, -0.1)              # x doğu, +z güney
	var W := 13.6
	i.ekle("depo_arka", func(g: O.Ag) -> void:
		var dl := [{"x": 2.0, "s": 2.0, "r": 1.4}, {"x": 6.8, "s": 2.0, "r": 1.5}, {"x": 11.6, "s": 2.0, "r": 1.4}]
		g.duvar(Transform3D(Basis.IDENTITY, Vector3(-W * 0.5, 0, 3.9)), W, (func(x: float) -> float: return 4.6 + 1.5 * absf(sin(x * 0.33 + 0.4)) + 0.3 * sin(x * 2.9)), 1.0, {"tugla": 3, "tugla_n": 5, "tas": IS_TAS, "kir": _isi(dl), "kemer_t": 0.5, "delik": [dl[1]]})
		# üç kaburga (yarım daire, tuğla), biri yarıda kopuk
		for k in 3:
			var x := -4.8 + k * 4.8
			for s: float in [-1.0, 1.0]:
				g.boya(3, 0, 0.42, 0.4)
				for m in 4:
					g.boya(IS_TAS[(m + k) % 4], 0, 0.42 + g.g.randf() * 0.12, 0.42)
					g.tas(Transform3D(Basis(Vector3.UP, g.g.randf_range(-0.02, 0.02)), Vector3(x, m * 0.5, s * 3.15)), Vector3(0.95, 0.49, 0.8), 0.045)
			var n := 17
			for m in n:
				if k == 1 and m > 6 and m < 12:
					continue
				var a := PI * (m + 0.5) / n
				g.boya([5, 6, 5, 0][g.g.randi() % 4], 0, 0.42 + g.g.randf_range(-0.12, 0.12), 0.5)
				g.tas(Transform3D(Basis(Vector3.RIGHT, -a + PI * 0.5), Vector3(x, 2.0 + sin(a) * 2.95, -cos(a) * 2.95)), Vector3(0.8, 0.5, 0.58), 0.035, true)
			# kaburgaya yapışık kalan kabuk parçası
			for m in 7 - k * 2:
				var a := PI * (m + 0.5) / n
				g.boya(O.MOLOZ, 0, 0.42, 0.5)
				g.tas(Transform3D(Basis(Vector3.RIGHT, -a - PI * 0.5), Vector3(x + 1.2 + 0.2 * sin(m * 2.0), 2.0 + sin(a) * 3.3, cos(a) * 3.3)), Vector3(1.7 - 0.12 * m, 0.34, 0.62), 0.05, true)
		# çöken tonozun yığını: toprak sırt ve bloklar
		g.boya(O.MOLOZ, 0, 0.42, 0.42)
		var yk := func(x: float, z: float) -> float: return 1.0 * exp(-pow((x - 0.6) / 4.6, 2.0) - pow((z - 0.6) / 2.1, 2.0)) - 0.12
		for a in 11:
			for b in 7:
				var x0 := -6.6 + a * 1.2
				var z0 := -3.5 + b
				g.dort(Vector3(x0, yk.call(x0, z0 + 1.0), z0 + 1.0), Vector3(x0 + 1.2, yk.call(x0 + 1.2, z0 + 1.0), z0 + 1.0), Vector3(x0 + 1.2, yk.call(x0 + 1.2, z0), z0), Vector3(x0, yk.call(x0, z0), z0))
		for k in 58:
			var p := Vector2(g.g.randfn(0.6, 3.6), g.g.randfn(0.4, 1.5))
			if absf(p.x) > 6.4 or p.y > 3.2 or p.y < -3.4:
				continue
			g.boya([3, 5, 0, 7, 16][k % 5], 0, 0.42 + g.g.randf_range(-0.14, 0.14), 0.42)
			g.tas(Transform3D(Basis(Vector3.UP, g.g.randf() * TAU) * Basis(Vector3.RIGHT, g.g.randf_range(-0.5, 0.5)), Vector3(p.x, float(yk.call(p.x, p.y)) - 0.16, p.y)), Vector3(g.g.randf_range(0.3, 1.1), g.g.randf_range(0.22, 0.55), g.g.randf_range(0.28, 0.8)), 0.055)
		# yanmış kirişler
		for k in 5:
			g.boya(O.YANIK, 0, 0.5, 0.5)
			g.tas(Transform3D(Basis(Vector3.UP, 0.5 + k * 1.3) * Basis(Vector3.BACK, 0.35 + 0.1 * k), Vector3(-4.0 + k * 1.9, 0.2, -0.6 + 0.5 * (k % 3))), Vector3(3.1 - k * 0.3, 0.24, 0.24), 0.03, true)
		, t, 40.0)
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(-4.15, 2.3, 3.9)), Vector3(5.3, 4.8, 1.0))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(4.15, 2.3, 3.9)), Vector3(5.3, 4.8, 1.0))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 4.4, 3.9)), Vector3(3.0, 1.6, 1.0))
	for k in 3:
		for s: float in [-1.0, 1.0]:
			O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(-4.8 + k * 4.8, 1.6, s * 3.15)), Vector3(1.0, 3.2, 0.9))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0.6, 0.25, 0.6)), Vector3(7.0, 1.0, 3.2))
	d.ekle("sarmasik_a", t * Transform3D(Basis(Vector3.UP, PI), Vector3(4.6, 0.8, 3.38)), 0.5)
	d.ekle("sarmasik_b", t * Transform3D(Basis(Vector3.UP, PI), Vector3(-5.2, 1.2, 3.38)), 0.4)
	_gulle(kok, i, 81.4, -226.0, 4)


## Taş mancınık gülleleri: dört yüzlü yığın (deponun malı); boy küçük, kırık birkaçı yanda
static func _gulle(kok: Node3D, i: O.Is, x: float, z: float, n: int) -> void:
	var t := O.yer_min(x, z, 17.0 * n, 0.6, 0.6, -0.04)
	i.ekle("gulle_%d_%d" % [int(x), n], func(g: O.Ag) -> void:
		var r := 0.19
		for kat in n - 1:
			var m := n - kat
			for a in m:
				for b in m:
					g.boya([0, 1, 3, 4][g.g.randi() % 4], 0, 0.44 + g.g.randf_range(-0.12, 0.12), 0.3)
					_kure(g, Vector3((a - (m - 1) * 0.5) * r * 2.0, r + kat * r * 1.42, (b - (m - 1) * 0.5) * r * 2.0), r)
		for k in 3:
			g.boya([0, 3, 1][k], 0, 0.42, 0.35)
			_kure(g, Vector3(cos(k * 2.0) * 1.1, r * 0.8, sin(k * 2.0) * 1.0), r), t, 24.0, 90.0)
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 0.35, 0)), Vector3(0.38 * n, 0.8, 0.38 * n))


static func _kure(g: O.Ag, p: Vector3, r: float) -> void:
	var pr: Array = []
	for k in 6:
		var a := -PI * 0.5 + PI * k / 5.0
		pr.append(Vector2(maxf(0.002, cos(a) * r), sin(a) * r))
	g.torna(pr, 9, Transform3D(Basis(Vector3.UP, p.x * 5.0), p))


## Manastır avlu duvarı: şapelin iki yanında, kör haç nişleri ve geçidiyle
static func _manastir(kok: Node3D, d: O.Diz, i: O.Is) -> void:
	for q: Array in [[62.0, -226.8, 74.4, -226.8, 0], [74.4, -226.8, 74.4, -222.4, 1]]:
		var a := Vector2(q[0], q[1])
		var b := Vector2(q[2], q[3])
		var L := a.distance_to(b)
		var yaw := atan2(-(b.y - a.y), b.x - a.x)
		var n := maxi(1, int(L / 6.0))
		for k in n:
			var p := a.lerp(b, float(k) / n)
			var m := a.lerp(b, (k + 0.5) / n)
			var y := minf(IstGeo.h(p.x, p.y), IstGeo.h(m.x + (m.x - p.x), m.y + (m.y - p.y))) - 0.2
			i.ekle("manastir_%d_%d" % [int(q[4]), k], func(g: O.Ag) -> void:
				var dl: Array = []
				if L / n > 5.0:
					dl.append({"x": L / n * 0.5, "y0": 1.2, "s": 1.75, "r": 0.42})
				g.duvar(Transform3D.IDENTITY, L / n + 0.02, 3.3, 0.7, {"tugla": 3, "tugla_n": 3, "tas": [0, 2, 3], "siva": 0.34, "kir": 0.42, "delik": dl, "kemer_t": 0.24, "tepe_kat": 17})
				for q2: Dictionary in dl:
					# niş arkası ve tuğla haç
					for s: float in [1.0, -1.0]:
						var es := g.x
						g.x = es * Transform3D(Basis(Vector3.UP, 0.0 if s > 0.0 else PI), Vector3(float(q2["x"]), 0, 0.1 * s))
						g.boya(12, 6, 0.46, 0.35)
						g.dort(Vector3(-0.5, 1.15, 0), Vector3(0.5, 1.15, 0), Vector3(0.5, 2.3, 0), Vector3(-0.5, 2.3, 0), 0.8, 0.7)
						g.boya(5, 0, 0.45, 0.3)
						g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 1.25, 0.0)), Vector3(0.12, 0.8, 0.09), 0.012)
						g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 1.68, 0.0)), Vector3(0.46, 0.12, 0.09), 0.012)
						g.x = es
				, Transform3D(Basis(Vector3.UP, yaw), Vector3(p.x, y, p.y)), 32.0, 0.0)
			O.carp(kok, Transform3D(Basis(Vector3.UP, yaw), Vector3(m.x, y + 1.65, m.y)), Vector3(L / n, 3.5, 0.72))
	d.ekle("sarmasik_a", Transform3D(Basis(Vector3.UP, PI), Vector3(65.4, IstGeo.h(65.4, -227.2) - 0.05, -227.18)), 0.4)
	d.ekle("sarmasik_b", Transform3D(Basis(Vector3.UP, 0.0), Vector3(70.6, IstGeo.h(70.6, -226.4) - 0.05, -226.42)), 0.55)


static func _defne(kok: Node3D, d: O.Diz) -> void:
	var l := [[63.6, -224.2], [67.8, -224.0], [71.6, -224.4], [82.4, -230.2], [86.6, -229.4], [90.8, -229.0], [78.0, -219.4], [102.4, -209.0], [107.0, -207.4]]
	for k in l.size():
		O.agac(kok, d, ["defne_a", "defne_b"][k % 2], Vector3(l[k][0], 0, l[k][1]), k * 83.0, 0.85 + 0.3 * absf(sin(k * 2.1)), 0.16)
	for q: Array in [[80.2, -222.6], [97.2, -224.0], [92.8, -215.4], [99.4, -206.4]]:
		d.ekle("defne_cali_a" if int(q[0]) % 2 else "defne_cali_b", O.yer(q[0], q[1], q[0] * 40.0, 0.0, 0.7), 0.45)
