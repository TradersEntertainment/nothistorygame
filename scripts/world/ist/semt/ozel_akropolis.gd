extends RefCounted
## SEMT özel kurucusu: Akropolis bahçeleri (yazan: S1 kol B-c). İki denizi gören boş yeşil burun: Gotlar Sütunu, eski şehrin beyaz
## kırık sütunları, kuru taş taraçalar, zeytinlik, servi dizisi, nöbet ateşi. Katı her şey yalnız --semt-arsa ile.
## Mahalle dokusunun iki ağılı (beyaz çit, oyuncak koyun) çizimden süzülür, çarpışması kalır; yerine kitin dal çiti.

const SEMT := "Akropolis bahçeleri"
const PARCA := ["zeytin_a", "servi_a", "bag_kuru60_a", "bag_dalcit30"]

const O := preload("res://scripts/world/ist/semt/ozel_ayasofya.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const ADLAR := ["Akropolis bahçeleri"]

const ZEYTIN := [
	[133.5, -206.3], [133.6, -197.6], [135.2, -169.2], [146.6, -199.0], [147.4, -177.6], [150.2, -173.2], [155.4, -183.4],
	[130.6, -147.6], [139.4, -154.6], [139.0, -140.4], [148.0, -144.6], [147.2, -137.0], [148.4, -128.4], [156.0, -144.4], [157.4, -137.2], [139.4, -132.0], [130.4, -154.0],
	[131.5, -111.3], [132.2, -97.2], [140.9, -110.3], [147.6, -98.2], [152.0, -116.5], [156.4, -106.0], [150.6, -109.0]]
const SERVI := [[124.8, -196.6], [125.2, -201.2], [124.6, -206.0], [126.0, -103.4], [130.8, -103.0], [135.6, -102.8], [140.6, -102.9], [145.4, -103.2], [150.4, -103.6],
	[155.6, -150.8], [155.9, -155.0], [136.2, -159.4], [146.0, -152.6]]
const SET := [[137.4, -181.4, 90], [137.6, -175.2, 88], [145.2, -180.6, 92], [153.0, -177.4, 90], [134.4, -151.0, 90], [134.2, -144.6, 91], [143.4, -150.4, 88], [143.2, -144.0, 90], [143.4, -135.4, 93],
	[152.2, -148.4, 90], [152.4, -142.0, 88], [152.0, -133.6, 91], [145.6, -107.4, 90], [136.2, -108.6, 90]]


static func kur(kok: Node3D, _bolum: String) -> void:
	O.bitki_yenile(kok)
	var d := O.Diz.new(SEMT)
	var i := O.Is.new()
	O.kuru_duvar(kok, d, SET, ["bag_kuru60_a", "bag_kuru60_b", "bag_kuru60_yikik", "bag_kuru60_c"])
	for k in ZEYTIN.size():
		var q: Array = ZEYTIN[k]
		O.agac(kok, d, "zeytin_a" if k % 2 == 0 else "zeytin_b", Vector3(q[0], 0, q[1]), k * 97.0, 0.85 + 0.3 * absf(sin(k * 1.7)), 0.3)
	for k in SERVI.size():
		O.agac(kok, d, "servi_a" if k % 3 else "servi_b", Vector3(SERVI[k][0], 0, SERVI[k][1]), k * 71.0, 0.82 + 0.25 * absf(sin(k * 2.3)), 0.24)
	O.bahce(d, "doku_bahce_87", Vector3(132.37, 5.41, -200.21), [Vector2(-1.51, -1.4), Vector2(0.41, 3.11)], ["zeytin_b", "defne_a"], [])
	if O.arsa():
		_got(kok, i)
		_tapinak(kok, i)
		_nobet(kok, d, i)
	_agil(kok, d)
	O.duvar_kapla(i, ADLAR, {"tugla": 0, "tas": [3, 0, 3, 2], "sira": [0.18, 0.3], "en": [0.24, 0.55], "kir": 0.34, "tepe": "kirik"})
	var ot := ["ot_a_a", "ot_c_a", "ot_kuru_a", "ot_b_a", "papatya_a", "gelincik_a", "ot_d_a"]
	O.cayir(kok, Rect2(116, -208, 46, 46), ADLAR, ot, 1.05, 0.72, 11)
	O.cayir(kok, Rect2(122, -158, 44, 36), ADLAR, ot, 1.05, 0.72, 12)
	O.cayir(kok, Rect2(110, -121, 56, 28), ADLAR, ot, 1.1, 0.68, 13)
	_cali(kok)
	d.bitir(kok)
	i.kos(kok)


## Gotlar Sütunu: 15 m'lik tek parça Prokonnesos mermeri gövde, Korint başlığı; yazıtlı kaide (kuzey yüzü), üç basamak
static func _got(kok: Node3D, i: O.Is) -> void:
	var t := O.yer_min(139.4, -189.6, 24.0, 1.6, 1.6, -0.1)
	i.ekle("got_sutunu", func(g: O.Ag) -> void:
		for k in 3:
			var b := 3.6 - k * 0.55
			for sx: float in [-0.5, 0.5]:
				for sz: float in [-0.5, 0.5]:
					g.boya([O.MERMER, 0, O.MERMER, 1][g.g.randi() % 4], 0, 0.46 + g.g.randf_range(-0.08, 0.1), 0.26 - 0.04 * k)
					g.tas(Transform3D(Basis.IDENTITY, Vector3(sx * b * 0.5, -0.5 + k * 0.42, sz * b * 0.5)), Vector3(b * 0.5 - 0.012, 0.9 if k == 0 else 0.42, b * 0.5 - 0.012), 0.05)
		g.boya(O.MERMER, 0, 0.52, 0.2)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 0.8, 0)), Vector3(1.9, 0.3, 1.9), 0.06, true)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 1.1, 0)), Vector3(1.62, 1.75, 1.62), 0.04)
		g.boya(O.MERMER, 0, 0.42, 0.26)
		for r in 4:
			for k in 9:
				if g.g.randf() < 0.85:
					g.boya(O.YANIK, 0, 0.75, 0.2)
					var a := Vector3(-0.62 + k * 0.138, 1.35 + r * 0.32, 0.814)
					g.dort(a, a + Vector3(0.09 * g.g.randf_range(0.5, 1.0), 0, 0), a + Vector3(0.09, 0.15, 0), a + Vector3(0, 0.15, 0))
		g.boya(O.MERMER, 0, 0.5, 0.2)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 2.84, 0)), Vector3(1.96, 0.26, 1.96), 0.06, true)
		# Attika altlığı, hafif şişkin gövde, damar çatlağı
		g.torna([Vector2(0.92, 3.1), Vector2(0.94, 3.2), Vector2(0.86, 3.3), Vector2(0.74, 3.36), Vector2(0.8, 3.46), Vector2(0.78, 3.54), Vector2(0.66, 3.58), Vector2(0.62, 3.72)], 20)
		g.boya(O.MERMER, 0, 0.58, 0.14)
		g.torna([Vector2(0.62, 3.72), Vector2(0.63, 6.0), Vector2(0.62, 8.5), Vector2(0.585, 11.0), Vector2(0.54, 13.0), Vector2(0.53, 13.3), Vector2(0.6, 13.36), Vector2(0.6, 13.46), Vector2(0.52, 13.5)], 20)
		# Korint başlığı: iki sıra akantus, köşe sarmalları, içbükey tabla
		g.boya(O.MERMER, 0, 0.46, 0.24)
		g.torna([Vector2(0.52, 13.5), Vector2(0.55, 14.0), Vector2(0.66, 14.5), Vector2(0.8, 14.75)], 14)
		for sr in 2:
			for k in 8:
				var a2 := TAU * (k + 0.5 * sr) / 8.0
				var y0 := 13.52 + sr * 0.44
				var b2 := Basis(Vector3.UP, a2)
				g.boya(O.MERMER, 0, 0.56, 0.16)
				var p0 := b2 * Vector3(-0.17, 0, 0.56 + sr * 0.03) + Vector3(0, y0, 0)
				var p1 := b2 * Vector3(0.17, 0, 0.56 + sr * 0.03) + Vector3(0, y0, 0)
				var p2 := b2 * Vector3(0.2, 0, 0.7 + sr * 0.05) + Vector3(0, y0 + 0.44, 0)
				var p3 := b2 * Vector3(-0.2, 0, 0.7 + sr * 0.05) + Vector3(0, y0 + 0.44, 0)
				g.dort(p0, p1, p2, p3)
				var q2 := b2 * Vector3(0.1, 0, 0.88 + sr * 0.05) + Vector3(0, y0 + 0.4, 0)
				var q3 := b2 * Vector3(-0.1, 0, 0.88 + sr * 0.05) + Vector3(0, y0 + 0.4, 0)
				g.dort(p3, p2, q2, q3)
		for k in 4:
			var b3 := Basis(Vector3.UP, PI * 0.25 + PI * 0.5 * k)
			g.boya(O.MERMER, 0, 0.54, 0.16)
			g.tas(Transform3D(b3 * Basis(Vector3.RIGHT, 0.5), b3 * Vector3(0, 0, 0.78) + Vector3(0, 14.38, 0)), Vector3(0.2, 0.42, 0.24), 0.07)
		g.boya(O.MERMER, 0, 0.52, 0.18)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 14.74, 0)), Vector3(1.62, 0.2, 1.62), 0.06, true)
		# üstteki heykelin kırık ayak kaidesi
		g.boya(O.MERMER, 0, 0.44, 0.26)
		g.tas(Transform3D(Basis(Vector3.UP, 0.05), Vector3(0.05, 14.94, -0.04)), Vector3(0.9, 0.34, 0.8), 0.09, true), t, 40.0)
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 0)), Vector3(3.6, 0.7, 3.6))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 1.8, 0)), Vector3(1.9, 2.7, 1.9))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 8.4, 0)), Vector3(1.2, 11.0, 1.2))


## Eski tapınağın basamaklı tabanı (yamaç boyunca) ve beyaz sütunları; aşağıya yuvarlanmış iki tambur
static func _tapinak(kok: Node3D, i: O.Is) -> void:
	for q: Array in [[150.4, -187.4, 100.0, [5.6, 5.6, 1.3, 4.2], 3], [147.4, -112.6, 97.0, [3.4, 5.2, 5.2], 8]]:
		var bl: Array = q[3]
		var L := bl.size() * 2.5 + 0.6
		var t := O.yer_min(q[0], q[1], q[2], L * 0.5, 1.3, 0.0)
		var ustt := maxf(IstGeo.h(q[0], q[1]), IstGeo.h(q[0] - 1.0, q[1])) - t.origin.y + 0.12
		i.ekle("tapinak_%d" % int(q[4]), func(g: O.Ag) -> void:
			for k in 3:
				var der := 2.9 - k * 0.6
				var LL := L - k * 0.6
				var y := ustt - 0.7 + k * 0.35
				var x := -LL * 0.5
				while x < LL * 0.5 - 0.05:
					var e := minf(g.g.randf_range(0.9, 1.6), LL * 0.5 - x)
					g.boya([O.MERMER, O.MERMER, 0][g.g.randi() % 3], 0, 0.5 + g.g.randf_range(-0.1, 0.12), 0.26 - k * 0.05)
					if not (k == 2 and g.g.randf() < 0.1):
						g.tas(Transform3D(Basis(Vector3.UP, g.g.randf_range(-0.015, 0.015)), Vector3(x + e * 0.5, y - (0.9 if k == 0 else 0.0), 0)), Vector3(e - 0.012, 0.35 + (0.9 if k == 0 else 0.0), der), 0.045)
					x += e
			for k in bl.size():
				g.boya(O.MERMER, 0, 0.56 + 0.05 * (k % 2), 0.14)
				g.sutun(Transform3D(Basis(Vector3.UP, k * 0.9), Vector3(-L * 0.5 + 1.55 + k * 2.5, ustt + 0.35, 0)), 0.38, bl[k], float(bl[k]) < 5.0)
			# ayakta kalan iki sütunun üstünde tek arşitrav
			for k in bl.size() - 1:
				if float(bl[k]) > 5.0 and float(bl[k + 1]) > 5.0:
					g.boya(O.MERMER, 0, 0.54, 0.18)
					g.tas(Transform3D(Basis.IDENTITY, Vector3(-L * 0.5 + 1.55 + k * 2.5 + 1.25, ustt + 0.35 + float(bl[k]) + 0.02, 0)), Vector3(3.1, 0.42, 0.7), 0.05, true)
					g.tas(Transform3D(Basis.IDENTITY, Vector3(-L * 0.5 + 1.55 + k * 2.5 + 1.0, ustt + 0.35 + float(bl[k]) + 0.44, 0)), Vector3(2.2, 0.26, 0.86), 0.05, true)
			, t, 40.0, 0.0)
		O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, ustt - 0.3, 0)), Vector3(L, 1.3, 2.6))
		for k in bl.size():
			O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(-L * 0.5 + 1.55 + k * 2.5, ustt + 0.35 + float(bl[k]) * 0.5, 0)), Vector3(0.8, bl[k], 0.8))
	var tm := [[146.2, -191.4, 1.1, 1.5], [153.6, -190.6, 2.2, 1.1], [143.6, -166.0, 0.4, 1.3], [152.6, -112.0, 0.9, 1.4]]
	i.ekle("tambur", func(g: O.Ag) -> void:
		for q: Array in tm:
			var t := O.yer_min(q[0], q[1], rad_to_deg(q[2]), 0.8, 0.4, -0.06)
			t.origin -= Vector3(148, 5, -170)
			g.boya(O.MERMER, 0, 0.55, 0.2)
			g.tambur(t, 0.38, q[3])
		, Transform3D(Basis.IDENTITY, Vector3(148, 5, -170)), 60.0)
	for q: Array in tm:
		O.carp(kok, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], IstGeo.h(q[0], q[1]) + 0.3, q[1])), Vector3(q[3], 0.7, 0.7))


## Nöbetçi ateşi: taş halka, közler, çapraz odun; çevresinde kütük oturak, testi, sırıkta kazan
static func _nobet(kok: Node3D, d: O.Diz, i: O.Is) -> void:
	var t := O.yer(140.6, -170.8, 20.0, 0.02)
	i.ekle("nobet_atesi", func(g: O.Ag) -> void:
		for k in 11:
			var a := TAU * k / 11.0
			g.boya([3, 0, 3][k % 3], 0, 0.42 + g.g.randf_range(-0.1, 0.1), 0.45)
			g.tas(Transform3D(Basis(Vector3.UP, -a + g.g.randf_range(-0.3, 0.3)), Vector3(cos(a) * 0.62, -0.08, sin(a) * 0.62)), Vector3(0.24, 0.26, 0.32), 0.07)
		g.boya(O.YANIK, 0, 0.35, 0.5)
		g.torna([Vector2(0.56, 0.03), Vector2(0.0, 0.08)], 12)
		for k in 6:
			var a := TAU * k / 6.0 + 0.3
			g.boya(O.YANIK if k % 2 else O.KIRIS, 0, 0.45, 0.4)
			g.tas(Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.BACK, 0.62), Vector3(cos(a) * 0.4, 0.03, sin(a) * 0.4)) * Transform3D(Basis.IDENTITY, Vector3(-0.28, 0, 0)), Vector3(0.8, 0.09, 0.09), 0.02)
		# sırık çatkısı ve bakır kazan
		for k in 3:
			var a := TAU * k / 3.0 + 0.5
			var tp := Vector3(0, 1.75, 0)
			var dp := Vector3(cos(a) * 0.95, 0.0, sin(a) * 0.95)
			var yon := (tp - dp).normalized()
			var ex := yon.cross(Vector3.UP).normalized()
			g.boya(O.KIRIS, 0, 0.5, 0.3)
			g.tas(Transform3D(Basis(ex, yon, ex.cross(yon)), dp), Vector3(0.06, 2.05, 0.06), 0.012, true)
		g.boya(O.DEMIR, 0, 0.6, 0.3)
		g.torna([Vector2(0.02, 0.62), Vector2(0.2, 0.66), Vector2(0.29, 0.8), Vector2(0.3, 0.95), Vector2(0.27, 1.02), Vector2(0.24, 1.0)], 14)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 1.0, 0)), Vector3(0.02, 0.72, 0.02), 0.004), t, 0.0, 90.0)
	Flame.add(kok, t.origin + Vector3(0, 0.12, 0), 0.7, 0.95)
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 0.5, 0)), Vector3(1.3, 1.0, 1.3))
	for q: Array in [["kutuk_c", 1.9, 0.6, 30], ["kutuk_a", -1.5, 1.4, 110], ["kutuk_c", 0.4, -2.0, 200]]:
		var w := t * Vector3(q[1], 0, q[2])
		d.ekle(q[0], O.yer(w.x, w.z, q[3], 0.0, 0.85), 0.5)
		O.carp(kok, O.yer(w.x, w.z, q[3], 0.3), Vector3(1.1, 0.7, 0.8))


## İki ağıl: oyuncak çizim süzülür (daire yarıçapı çit + saman), aynı altıgene dal çiti; çarpışma oyunun kendisinindir
static func _agil(kok: Node3D, d: O.Diz) -> void:
	var m := IstMahalleDoku.aktif
	if m == null or not is_instance_valid(m):
		return
	var s := O.OgeSil.new()
	s.name = "OgeSil"
	for ck: Vector2i in m._cells:
		for o: Dictionary in m._cells[ck]["oge"]:
			var c: Vector2 = o["c"]
			if String(o["tur"]) != "agil" or not O.semtte(c.x, c.y, ADLAR + ["Mangana"]):
				continue
			s.ekle(c, 7.6)
			var h := O.yer(c.x, c.y, rad_to_deg(float(o.get("yaw", 0.0))), 0.0)
			for k in range(1, 6):
				var a := (k + 0.5) * TAU / 6.0
				for yr: float in [-0.75, 0.75]:
					var x := h * Transform3D(Basis(Vector3.UP, -a + PI * 0.5), Vector3(cos(a) * 4.5, 0, sin(a) * 4.5)) * Transform3D(Basis.IDENTITY, Vector3(yr * 1.5, 0, 0))
					x.origin.y = IstGeo.h(x.origin.x, x.origin.z) - 0.04
					x.basis = x.basis * Basis.from_scale(Vector3(0.76, 0.86, 1.0))
					d.ekle("bag_dalcit30", x, 0.35 + 0.1 * k)
			var w := h * Vector3(-6.5, 0, 0)
			d.ekle("cali_b", O.yer(w.x, w.z, 40.0, 0.0, 0.75), 0.4)
	kok.add_child(s)


## Makilik: çalı ve defne kümeleri (içinden geçilir boy: diz altı ve bel), yalnız görünüş
static func _cali(kok: Node3D) -> void:
	var g := RandomNumberGenerator.new()
	g.seed = 77
	var l := {"esya_cali_a": [], "esya_cali_b": []}
	for r: Rect2 in [Rect2(122, -206, 36, 40), Rect2(126, -156, 36, 30), Rect2(118, -119, 44, 24)]:
		for k in 46:
			var x := r.position.x + g.randf() * r.size.x
			var z := r.position.y + g.randf() * r.size.y
			if O.occ(x, z) == 0 and O.semtte(x, z, ADLAR):
				(l["esya_cali_a" if k % 2 else "esya_cali_b"] as Array).append(O.yer(x, z, g.randf() * 360.0, 0.0, g.randf_range(1.0, 1.9)))
	for t: String in l:
		O.serp(kok, t, l[t], 85.0)
