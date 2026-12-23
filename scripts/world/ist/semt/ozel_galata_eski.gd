extends RefCounted
## Eski dünyanın Galata'sı (scripts/level/galata.gd; 10g, 13, 27): rıhtım, sokak, kule meydanı ve kulenin dışı P14/P12 diliyle.
## Bölümün kutu çizimi layers 0 ile kapanır; ÇARPIŞMA, etkileşim, insanlar, gemi, kayık, kulenin içi ve tırmanışı aynen kalır. Kit parçasının
## cephesi eski katı duvarın yüzüne oturur, yürünen yere taşan parça konmaz.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const G := preload("res://scripts/world/ist/semt/s2_galata.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Galata (Pera)"
const DUNYA := "eski"
const BOLUM := ["10g", "13", "27"]
const PARCA := ["ceneviz_evi_a", "ceneviz_evi_b", "ceneviz_evi_c", "ceneviz_evi_d", "galata_sur_dilim", "galata_sur_kule", "galata_sur_kapi", "galata_merdiven", "galata_istinat", "galata_doseme", "galata_sokak", "galata_meydan",
	"galata_pazar_a", "galata_pazar_b", "galata_kulesi", "galata_yuk_a", "galata_yuk_b", "carsi_tezgah20_b", "carsi_tezgah20_c", "carsi_tezgah20_d", "carsi_tente24_a", "carsi_tente24_b", "carsi_tente24_c",
	"kiyi_rihtim60_a", "kiyi_rihtim60_b", "kiyi_rihtim60_c", "kiyi_midye60", "kiyi_baba_b", "kiyi_halka", "kiyi_karaka", "kiyi_karaka_yelken_sarili", "kiyi_karaka_sancak_ceneviz", "yol_toprak25_a", "su_kuyu_b", "asma_a", "servi_a",
	"esya_kup_dik", "galata_rihtim_yuk", "uskudar_cekek", "galata_kayik", "esya_sepet_a", "esya_kup_a"]
const EV := ["b", "c", "d", "a"]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var g: Node = ebeveyn
	while g != null and not g is Galata:
		g = g.get_parent()
	if g == null:
		return
	G.hazirla()
	G.hazirla_liman()
	G.hazirla_kule()
	G.hazirla_sira()
	var evler := _gizle(g, ebeveyn)
	var d := Diz.bolge(SEMT, "galata", 1267)
	_zemin(d)
	_evler(d, evler)
	_kule(d)
	_uclar(d)
	_tezgah(d)
	d.bitir(ebeveyn)
	print("S2GALATAESKI ev=%d parca=%d" % [evler.size(), d.dizim.size()])


# ---------------------------------------------------------------- eski çizim

static func _cizim(n: Node) -> Array:
	var l: Array = n.find_children("*", "GeometryInstance3D", true, false)
	if n is GeometryInstance3D:
		l.append(n)
	return l.filter(func(c: Node) -> bool: return not c is Label3D)


## Bölümün kutularını kapatır; ev katılarını [merkez, en, derinlik, yön, boy] olarak döner (Galata'nın yerelinde)
static func _gizle(g: Node3D, ebeveyn: Node) -> Array:
	var ev: Array = []
	var T: Vector3 = Galata.TOWER
	for c in g.get_children():
		var n := c as Node3D
		if n == null or n == g.get("ship") or n.is_ancestor_of(ebeveyn) or n is Person or n is Light3D or n is Label3D or n is Area3D or n is Cat:
			continue
		if not n.find_children("*", "Person", true, false).is_empty() or not n.find_children("*", "Label3D", true, false).is_empty():
			continue                                             # kayık ve kürekçisi, tabela
		var p := n.position
		if p.x < -50.0 or p.z > 1.35 and p.z < 40.0 and p.x > -45.0:   # Fatih burnu; sudaki iskele, halat, kayık
			continue
		for b in [n] + n.find_children("*", "StaticBody3D", true, false):
			if b is StaticBody3D and b.has_meta("facade"):
				var cs := b.get_child(b.get_child_count() - 1) as CollisionShape3D
				for q in b.get_children():
					cs = q as CollisionShape3D if q is CollisionShape3D else cs
				if cs != null and cs.shape is BoxShape3D:
					var xf: Transform3D = g.global_transform.affine_inverse() * cs.global_transform
					var s := (cs.shape as BoxShape3D).size
					ev.append([xf.origin, s.x, s.z, rad_to_deg(xf.basis.get_euler().y), s.y])
		var o := p - T
		var r := Vector2(o.x, o.z).length()
		if n is MeshInstance3D and (n as MeshInstance3D).mesh is BoxMesh:
			var s := ((n as MeshInstance3D).mesh as BoxMesh).size
			if s.is_equal_approx(Vector3(3.6, 5.0, 3.6)):           # kulenin eteğindeki yamaç evleri
				ev.append([p, 3.6, 3.6, 0.0, 5.0])
		if absf(r - 3.95) < 0.03 and n is StaticBody3D:             # kulenin kabuğu: içeriden görünür kalır, dışı P12'nin yüzünün arkasına çekilir
			for m in _cizim(n):
				(m as Node3D).scale.z = 0.24
				(m as Node3D).position.z = -0.185
			continue
		if r < 3.9 and o.y < 30.2 and absf(o.y - 26.6) > 0.02:
			continue                                                 # kulenin içi
		if absf(o.z) < 1.5 and o.x > 3.8 and o.x < 5.95 and o.y > 3.5 and o.y < 8.0:
			continue                                                 # ahşap köprü, zincirler, açık kapı kanadı
		if absf(p.x - 4.6) < 0.1 and absf(p.z + 12.0) < 0.1:
			continue                                                 # "TORRE DI CRISTO" tabelası
		if p.distance_to(Galata.NOTARY) < 1.7 and absf(p.y - 0.97) < 0.02:
			continue                                                 # noterin kâğıtları
		for m in _cizim(n):
			(m as VisualInstance3D).layers = 0
	return ev


# ---------------------------------------------------------------- zemin, rıhtım

static func _zemin(d: Diz) -> void:
	# toprak yatak: eski taş döşemenin üstüne ince örtü (yürüme yüzeyi aynı, 0)
	var L: Array = []
	for i in 41:
		var s: Array = []
		for j in 28:
			var x := -80.0 + i * 4.0
			var z := -132.0 + j * 133.2 / 27.0
			var ic := absf(x) < 45.0 and z > -74.0
			s.append(Vector3(x, -0.028 if ic else -0.09, z))
		L.append(s)
	G.toprak("gs_yatak10g", L, [400.0, 500.0, 600.0])
	d.koy("gs_yatak10g", 0.0, 0.0, 0.0, {"y": 0.0, "ton": 0.45})
	# taş döşeme: rıhtım meydanı, ara sokak, kule meydanı
	for j in 3:
		for i in 8:
			d.koy("galata_doseme", -41.2 + i * 11.75 + (j % 2) * 1.4, -11.2 + j * 5.6, 180.0 * ((i + j) % 2), {"y": -0.012 + 0.005 * ((i + 2 * j) % 3), "ton": 0.35 + 0.3 * d.r.randf()})
	for i in 3:
		d.koy("galata_doseme", 8.0, -18.0 - i * 11.2, 90.0, {"y": -0.009 + 0.005 * (i % 2), "ton": 0.5})
	for q: Array in [[-0.5, -51.4, 0.0], [11.0, -51.6, 180.0], [-0.8, -57.6, 180.0], [16.6, -57.8, 0.0], [-0.4, -63.8, 0.0], [11.2, -64.0, 180.0], [4.0, -68.6, 0.0]]:
		d.koy("galata_doseme", q[0], q[1], q[2], {"y": -0.012 + 0.012 * d.r.randf(), "ton": 0.5})
	# ıslak taş rıhtım kenarı
	for i in 15:
		var x := -42.0 + i * 6.0
		d.koy("kiyi_rihtim60_" + ["a", "b", "c", "b"][i % 4], x, 1.2, 0.0, {"y": -0.40, "olcek": Vector3(1, 1, 0.5), "ton": 0.45})
		d.koy("kiyi_midye60", x, 1.23, 0.0, {"y": -1.2})
		d.koy("kiyi_halka", x + 1.4, 1.26, 0.0, {"y": -0.45})
	for x in range(-40, 41, 8):
		d.koy("kiyi_baba_b", x, 0.9, 0.0, {"y": 0.0})
	# doğu ucunda, surun ötesinde bağlı karaka
	d.koy("kiyi_karaka", 63.0, 9.5, 90.0, {"y": -1.2})
	d.koy("kiyi_karaka_yelken_sarili", 63.0, 9.5, 90.0, {"y": -1.2})


# ---------------------------------------------------------------- evler

static func _evler(d: Diz, L: Array) -> void:
	var on: Array = []                                           # ön sıra: aynı yüzdeki katılar tek kol olur
	var k := 0
	for q: Array in L:
		var c: Vector3 = q[0]
		if c.z > -18.0:
			on.append([c.x - q[1] * 0.5, c.x + q[1] * 0.5])
			continue
		var yon := Basis(Vector3.UP, deg_to_rad(q[3]))
		var n := 2 if q[1] > 7.0 else 1
		var w: float = q[1] / n
		for i in n:
			var o := clampf(w / 4.88, 0.72, 1.5)
			var oz := clampf(q[2] / 5.4, 0.66, 1.1)
			var p: Vector3 = c + yon * Vector3((i - (n - 1) * 0.5) * w, 0, q[2] * 0.5 - 2.7 * oz)
			d.koy("gs_ev_" + EV[(k * 3 + i) % 4], p.x, p.z, q[3], {"y": 0.0, "olcek": Vector3(o, clampf(float(q[4]) / 8.6, 0.85, 1.22) if q[4] > 5.1 else 0.78, oz), "ton": d.r.randf()})
		k += 1
	on.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var kol: Array = []
	for a: Array in on:
		if kol.is_empty() or a[0] > kol[-1][1] + 0.6:
			kol.append(a.duplicate())
		else:
			kol[-1][1] = maxf(kol[-1][1], a[1])
	var e := 0
	for a: Array in kol:
		var en: float = a[1] - a[0]
		var S: Array = []                                        # bitişik evler
		var t := 0.0
		while t < en - 2.4:
			var mer := false                                 # dış merdivenli ev burada görünmez duvarla kapanırdı
			S.append(mer)
			t += 6.3 if mer else 4.88
		var o := en / t
		var x: float = a[0]
		for mer: bool in S:
			var w := 4.88 * o
			d.koy(("ceneviz_evi_" if mer else "gs_ev_") + EV[e % 4], x + 2.44 * o, -13.5 - 2.7, 0.0, {"y": 0.0, "olcek": Vector3(o, [1.0, 1.12, 0.94, 1.06][e % 4], 1.0), "ton": d.r.randf()})
			x += w
			e += 1


# ---------------------------------------------------------------- kule ve sur kalıntısı

static func _kule(d: Diz) -> void:
	var T: Vector3 = Galata.TOWER
	d.koy("gs_kule10g", T.x, T.z, 0.0, {"y": 0.0, "ton": 0.5})
	# köprünün dayandığı sur parçası (x 5,8…12, üst 4,0) ve meydandan çıkan taş merdiven
	var x := T.x + 8.9
	d.koy("galata_istinat", x, T.z + 1.5 - 0.02, 0.0, {"y": 0.0, "olcek": Vector3(6.2 / 6.0, 4.0 / 3.67, 1.0), "ton": 0.45})
	d.koy("galata_istinat", x, T.z - 1.5 + 0.02, 180.0, {"y": 0.0, "olcek": Vector3(6.2 / 6.0, 4.0 / 3.67, 1.0), "ton": 0.45})
	d.koy("galata_istinat", T.x + 12.0, T.z, 90.0, {"y": 0.0, "olcek": Vector3(0.5, 4.0 / 3.67, 1.0), "ton": 0.45})
	d.koy("galata_istinat", T.x + 5.8, T.z, 270.0, {"y": 0.0, "olcek": Vector3(0.5, 4.0 / 3.67, 1.0), "ton": 0.45})
	d.koy("galata_doseme", x, T.z, 0.0, {"y": 4.0, "olcek": Vector3(0.5, 1.0, 0.43), "ton": 0.4})
	d.koy("galata_istinat", x, T.z - 1.36, 0.0, {"y": 4.0, "olcek": Vector3(6.2 / 6.0, 0.8 / 3.67, 0.5), "ton": 0.45})
	d.koy("galata_merdiven", T.x + 10.8, T.z + 1.5 + 8.5 * 0.92, 0.0, {"y": 0.0, "olcek": Vector3(1.9 / 5.22, 4.06 / 3.9, 8.5 / 5.73), "ton": 0.45})
	d.koy("servi_a", T.x - 11.0, T.z + 9.0, 0.0, {"y": 0.0, "olcek": 0.8})


# ---------------------------------------------------------------- sokağın iki ucu: sur, kapı, kule

static func _uclar(d: Diz) -> void:
	for sg: float in [-1.0, 1.0]:
		var yuz := sg * 44.2                                      # surun sokağa bakan yüzü
		var don := 270.0 if sg > 0.0 else 90.0
		d.koy("gs_kapi10g", yuz + sg * 1.0, -13.0, don, {"y": 0.0, "ton": 0.45})
		d.koy("galata_sur_dilim", yuz + sg * 1.33, -23.9, don, {"y": 0.0, "olcek": Vector3(8.6 / 12.0, 6.7 / 5.5, 1.0), "ton": 0.45})
		d.koy("galata_sur_dilim", yuz + sg * 1.33, -2.8, don, {"y": 0.0, "olcek": Vector3(9.0 / 12.0, 6.7 / 5.5, 1.0), "ton": 0.45})
		d.koy("galata_sur_kule", sg * 42.0 + sg * 0.87, -3.5, don, {"y": 0.0, "olcek": Vector3(4.1 / 6.46, 0.78, 0.55), "ton": 0.45})


# ---------------------------------------------------------------- tezgâhlar, yük

static func _tezgah(d: Diz) -> void:
	var L := [[Galata.FISH, "carsi_tezgah20_b", "carsi_tente24_b"], [Galata.WINE, "carsi_tezgah20_d", "carsi_tente24_a"], [Galata.NOTARY, "carsi_tezgah20_c", "carsi_tente24_c"]]
	for q: Array in L:
		var p: Vector3 = q[0]
		var f := 1.0 if p.z < -5.0 else -1.0
		var don := 0.0 if f > 0.0 else 180.0
		d.koy(q[1], p.x, p.z - 1.26 * f, don, {"y": 0.0, "olcek": Vector3(1.25, 0.96, 1.05), "ton": d.r.randf()})
		d.koy(q[2], p.x, p.z - 1.62 * f, don, {"y": 0.0, "olcek": Vector3(1.1, 1.0, 1.05), "ton": d.r.randf()})
	d.koy("galata_pazar_a", Galata.DOUBLE.x, Galata.DOUBLE.z + 0.9, 180.0, {"y": 0.0, "ton": 0.7})
	var W: Vector3 = Galata.WINE
	for q: Array in [[-2.2, 0.0, -0.5], [-2.2, 0.0, -1.3], [-2.2, 0.66, -0.9]]:
		d.koy("s2_fici_yatik", W.x + q[0], W.z + q[2], 90.0, {"y": q[1] + 0.005})
	for q: Array in [[W.x + 2.4, 0.0, W.z + 0.2], [W.x + 3.2, 0.0, W.z + 0.6], [W.x + 2.8, 0.9, W.z + 0.4], [14.0, 0.0, -1.6], [13.1, 0.0, -1.4], [13.6, 0.0, -2.3]]:
		d.koy("s2_fici", q[0], q[2], d.r.randf() * 360.0, {"y": q[1] + 0.005})
	d.koy("s2_balya", Galata.DOUBLE.x + 1.9, Galata.DOUBLE.z + 1.3, 10.0, {"y": 0.005})
	for x: float in [-30.0, -6.0, 18.0]:                          # Ceneviz sancakları: eski direklerin yerinde
		d.koy("s2_ag_direk", x, -9.5, 0.0, {"y": 0.0, "olcek": Vector3(1, 1.6, 1)})
		d.koy("kiyi_karaka_sancak_ceneviz", x, -9.5, 270.0, {"y": 4.4, "olcek": 0.7})
