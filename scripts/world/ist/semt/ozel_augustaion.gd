extends RefCounted
## SEMT özel kurucusu: Augustaion, Milion, Khalke, Zeuksippos ve Yerebatan sarnıcının yer üstü ağzı (yazan: S1 kol B-c).
## Milion ve Khalke: kitin parçaları eski çarpışmayla aynı ölçüde (k 0,75), eski çizim gizlenir. Atlı sütun: kitin sütunu 0,6 ölçekte;
## basamağı eski çarpışmadan taştığı için yalnız --semt-arsa ile ve kendi kutusuyla. Meydanın yarısı bostan olmuş.

const SEMT := "Augustaion"
const PARCA := ["milion", "khalke", "iustinianos_sutunu"]

const O := preload("res://scripts/world/ist/semt/ozel_ayasofya.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const ADLAR := ["Augustaion", "Milion ve Khalke"]
const P := Vector3(-50.2, 10.12, 46.94)          # meydanın ortası (sehir.gd eseri, yaw 0)


static func kur(kok: Node3D, _bolum: String) -> void:
	O.bitki_yenile(kok)
	var d := O.Diz.new(SEMT)
	var i := O.Is.new()
	Kur.gizle("milion")
	Kur.gizle("khalke")
	d.ekle("milion", Transform3D(Basis.IDENTITY, Vector3(-78.54, 10.26, 38.7)))
	d.ekle("khalke", Transform3D(Basis.IDENTITY, Vector3(27.16, 8.89, 58.54)))
	_forum(kok, d, i)
	if O.arsa():
		_regia(kok, d, i)
		_sarnic(kok, d, i)
		_hamam(kok, i)
	O.duvar_kapla(i, ADLAR, {"tugla": 3, "tugla_n": 3, "tas": [0, 2, 3], "siva": 0.2, "kir": 0.25})
	O.cayir(kok, Rect2(-64, 44, 100, 34), ADLAR, ["ot_kuru_a", "ot_a_a", "ot_c_a", "ot_b_a", "papatya_a"], 1.15, 0.42, 71)
	d.bitir(kok)
	i.kos(kok)


static func _forum(kok: Node3D, d: O.Diz, i: O.Is) -> void:
	Kur.gizle("augustaion")
	var rng := RandomNumberGenerator.new()
	rng.seed = 543
	var F := Transform3D(Basis.IDENTITY, P)
	# döşeme: 28 × 40,5 m; kuzeydoğu yarısı sökülmüş, bostan olmuş
	O.dose(kok, F, Rect2(-14.0, -20.25, 28.0, 40.5), func(x: float, z: float) -> bool: return not (x > P.x + 0.4 and z > P.z - 15.4 and z < P.z - 2.4) and Vector2(x - P.x, z - P.z).length() > 3.0, 0.24, P.y + 0.215, 21)
	for t: Array in [["bostan_tarh60_lahana", 3.4, -12.0], ["bostan_tarh60_sogan", 9.8, -12.0], ["bostan_tarh60_bakla", 3.4, -5.6], ["bostan_tarh60_kara", 9.8, -5.6]]:
		d.ekle(t[0], F * Transform3D(Basis.IDENTITY, Vector3(t[1], 0.2, t[2])), 0.5)
	i.ekle("forum", func(g: O.Ag) -> void:
		# toprak: eksik plakların altı
		g.boya(O.TOPRAK, 0, 0.45, 0.2)
		for a in 7:
			for b in 10:
				var x0 := -14.0 + a * 4.0
				var z0 := -20.25 + b * 4.05
				g.dort(Vector3(x0, 0.175, z0 + 4.05), Vector3(x0 + 4.0, 0.175, z0 + 4.05), Vector3(x0 + 4.0, 0.175, z0), Vector3(x0, 0.175, z0))
		# kenar taşları
		for s: float in [-1.0, 1.0]:
			var z := -20.25
			while z < 20.0:
				var L := g.g.randf_range(1.0, 1.7)
				L = minf(L, 20.25 - z)
				g.boya([O.MERMER, 0, 1][g.g.randi() % 3], 0, 0.5 + g.g.randf_range(-0.1, 0.12), 0.2)
				if g.g.randf() > 0.08:
					g.tas(Transform3D(Basis.IDENTITY, Vector3(s * 13.85, -0.25, z + L * 0.5)), Vector3(0.42, 0.46, L - 0.02), 0.04)
				z += L
			var x := -13.6
			while x < 13.6:
				var L2 := minf(g.g.randf_range(1.0, 1.7), 13.6 - x + 0.01)
				g.boya([O.MERMER, 0, 1][g.g.randi() % 3], 0, 0.5 + g.g.randf_range(-0.1, 0.12), 0.2)
				if g.g.randf() > 0.08:
					g.tas(Transform3D(Basis.IDENTITY, Vector3(x + L2 * 0.5, -0.25, s * 20.1)), Vector3(L2 - 0.02, 0.46, 0.42), 0.04)
				x += L2, F, 40.0)
	# batı kenarındaki sütun kütükleri ve iki yıkık duvar: eski çarpışma kutularının ölçüsünde
	i.ekle("forum_sutun", func(g: O.Ag) -> void:
		var tep := [1.93, 0.74, 2.89, 2.86, 1.76, 1.27, 1.09, 0.9]
		for k in 8:
			var p := Vector3(-11.0, 0.18, -14.25 + k * 4.071)
			g.boya(O.MERMER, 0, 0.42 + 0.03 * (k % 4), 0.24)
			g.tas(Transform3D(Basis.IDENTITY, p), Vector3(1.12, 0.31, 1.12), 0.045)
			g.boya(O.MERMER, 0, 0.5 + 0.03 * (k % 3), 0.18)
			g.sutun(Transform3D(Basis(Vector3.UP, k * 1.1), p + Vector3(0, 0.3, 0)), 0.4, float(tep[k]) - 0.4, true, false)
		# kuyu: ortası aşınmış yuvarlak bilezik
		g.boya(O.MERMER, 0, 0.45, 0.25)
		g.torna([Vector2(0.86, 0.0), Vector2(0.84, 0.14), Vector2(0.76, 0.2), Vector2(0.74, 0.72), Vector2(0.84, 0.8), Vector2(0.84, 0.92), Vector2(0.56, 0.94), Vector2(0.54, 0.4)], 16, Transform3D(Basis.IDENTITY, Vector3(8.0, 0.18, 12.25)))
		g.boya(O.YANIK, 0, 0.3, 0.6)
		g.torna([Vector2(0.55, 0.45), Vector2(0.01, 0.45)], 12, Transform3D(Basis.IDENTITY, Vector3(8.0, 0.18, 12.25)))
		for k in 3:
			g.boya([O.MERMER, 0, O.MERMER][k], 0, 0.5, 0.2)
			var yk: float = [0.4, 0.8, 1.2][k]
			g.tas(Transform3D(Basis.IDENTITY, Vector3(7.0 + k * 1.1, 0.18, 10.13)), Vector3(1.0, yk, 1.2), 0.05), F, 34.0, 200.0)
	i.ekle("forum_duvar", func(g: O.Ag) -> void:
		var yb := [3.18, 2.785, 2.945, 2.66, 2.66, 2.285, 2.305, 2.025, 2.225, 1.82, 1.44, 1.945, 2.145, 1.76]
		var s := {"tugla": 2, "tugla_n": 5, "tas": [0, 2, 3], "siva": 0.12, "kir": 0.3}
		g.duvar(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-13.5, 0.18, -18.26)), 36.52, (func(x: float) -> float: return float(yb[clampi(int(x / 2.61), 0, 13)]) - 0.24 + 0.1 * sin(x * 3.1)), 1.0, s)
		g.duvar(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(13.5, 0.18, -12.26)), 20.52, (func(x: float) -> float: return 0.72 + 0.07 * sin(x * 2.3) + (0.4 if x < 2.9 else 0.0)), 1.0, s), F, 34.0, 0.0)
	# İustinianos sütunu
	if O.arsa():
		d.ekle("iustinianos_sutunu", F * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.6), Vector3(0, 0.18, 0)))
		O.carp(kok, F * Transform3D(Basis.IDENTITY, Vector3(0, 0.95, 0)), Vector3(5.4, 1.6, 5.4))
	else:
		d.ekle("iustinianos_sutunu", F * Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.5), Vector3(0, 0.18, 0)))


## Regia: Milion'dan Khalke'ye uzanan sütunlu yolun artığı; boş heykel kaideleri, devrik gövdeler; taş toplayanların yığını
static func _regia(kok: Node3D, d: O.Diz, i: O.Is) -> void:
	var yer_l: Array = []
	# [x, z, dönüş, tür, boy]
	for q: Array in [[-30.5, 52.4, 4, "k", 1.7], [-24.2, 51.4, 2, "s", 3.1], [-17.6, 50.6, 0, "k", 1.6], [-10.8, 49.9, 3, "s", 1.1], [-4.0, 49.3, 0, "s", 4.4], [3.0, 48.8, 2, "k", 1.5], [9.6, 48.5, 0, "s", 2.0],
			[-31.6, 62.6, -4, "s", 0.8], [-15.0, 60.2, 0, "k", 1.8], [-8.2, 59.6, 2, "s", 2.6], [-1.2, 59.2, 5, "s", 4.4], [6.2, 58.9, 0, "k", 1.6]]:
		if O.occ(q[0], q[1]) in [1, 2]:
			continue
		yer_l.append(q)
	i.ekle("regia", func(g: O.Ag) -> void:
		for q: Array in yer_l:
			var t := O.yer_min(q[0], q[1], q[2], 0.8, 0.8, -0.06)
			t.origin -= Vector3(-12, 10, 55)
			if q[3] == "k":
				_kaide(g, t, float(q[4]))
			else:
				g.boya(O.MERMER, 0, 0.5 + 0.04 * sin(float(q[0])), 0.2)
				g.tas(t, Vector3(1.0, 0.24, 1.0), 0.04)
				g.sutun(t * Transform3D(Basis(Vector3.UP, float(q[0])), Vector3(0, 0.22, 0)), 0.33, float(q[4]), float(q[4]) < 4.0)
		for q: Array in [[-20.9, 53.2, 0.4, 2.6], [-6.4, 52.0, -0.7, 1.9], [-12.2, 57.0, 1.3, 2.2]]:
			var t2 := O.yer_min(q[0], q[1], rad_to_deg(q[2]), 1.0, 0.3, -0.05)
			t2.origin -= Vector3(-12, 10, 55)
			g.boya(O.MERMER, 0, 0.52, 0.2)
			g.tambur(t2, 0.32, q[3])
		# sökülmüş mermer yığını (taş toplayanlar)
		for k in 16:
			var x := -2.5 + g.g.randf_range(-1.5, 1.5)
			var z := 54.4 + g.g.randf_range(-1.1, 1.1)
			var t3 := O.yer(x, z, g.g.randf() * 360.0)
			t3.origin -= Vector3(-12, 10, 55)
			g.boya(O.MERMER if k % 3 else 0, 0, 0.5 + g.g.randf_range(-0.14, 0.14), 0.18)
			g.tas(t3 * Transform3D(Basis(Vector3.RIGHT, g.g.randf_range(-0.2, 0.2)), Vector3(0, -0.05 + 0.26 * (k / 8), 0)), Vector3(g.g.randf_range(0.5, 1.0), g.g.randf_range(0.22, 0.36), g.g.randf_range(0.35, 0.6)), 0.045)
		, Transform3D(Basis.IDENTITY, Vector3(-12, 10, 55)), 34.0, 220.0)
	for q: Array in yer_l:
		var y := IstGeo.h(q[0], q[1])
		var kk: bool = q[3] == "k"
		O.carp(kok, Transform3D(Basis(Vector3.UP, deg_to_rad(q[2])), Vector3(q[0], y + 0.9, q[1])), Vector3(1.5, 1.8, 1.2) if kk else Vector3(0.95, 1.8, 0.95))
	for q: Array in [[-20.9, 53.2, 0.4, 2.6], [-6.4, 52.0, -0.7, 1.9], [-12.2, 57.0, 1.3, 2.2]]:
		O.carp(kok, Transform3D(Basis(Vector3.UP, q[2]), Vector3(q[0], IstGeo.h(q[0], q[1]) + 0.27, q[1])), Vector3(q[3], 0.6, 0.6))
	O.carp(kok, Transform3D(Basis.IDENTITY, Vector3(-2.5, IstGeo.h(-2.5, 54.4) + 0.3, 54.4)), Vector3(3.4, 0.6, 2.6))
	for q: Array in [["incir_a", 12.5, 52.0, 30], ["incir_b", -26.0, 70.6, 200]]:
		if O.occ(q[1], q[2]) in [0, 5]:
			O.agac(kok, d, q[0], Vector3(q[1], 0, q[2]), q[3], 0.8)


## Boş heykel kaidesi: profil taban, yazıt levhası, silme; üstünde heykelin ayak yuvaları
static func _kaide(g: O.Ag, t: Transform3D, h: float) -> void:
	g.boya(O.MERMER, 0, 0.46, 0.24)
	g.tas(t, Vector3(1.6, 0.28, 1.3), 0.05)
	g.tas(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.26, 0)), Vector3(1.36, 0.14, 1.06), 0.05)
	g.boya(O.MERMER, 0, 0.54, 0.18)
	g.tas(t * Transform3D(Basis.IDENTITY, Vector3(0, 0.38, 0)), Vector3(1.16, h - 0.68, 0.88), 0.04)
	g.boya(O.MERMER, 0, 0.4, 0.3)
	for r in 5:
		for k in 7:
			if g.g.randf() < 0.82:
				var a := t * Vector3(-0.44 + k * 0.125, 0.55 + r * 0.15 * (h - 0.6) / 1.1, 0.452)
				var ex := t.basis.x * 0.085
				var ey := t.basis.y * 0.07
				g.boya(O.YANIK, 0, 0.7, 0.2)
				g.dort(a, a + ex * g.g.randf_range(0.5, 1.0), a + ex + ey, a + ey)
	g.boya(O.MERMER, 0, 0.5, 0.2)
	g.tas(t * Transform3D(Basis.IDENTITY, Vector3(0, h - 0.32, 0)), Vector3(1.34, 0.12, 1.06), 0.04, true)
	g.tas(t * Transform3D(Basis.IDENTITY, Vector3(0, h - 0.21, 0)), Vector3(1.56, 0.2, 1.26), 0.05, true)
	g.boya(O.YANIK, 0, 0.5, 0.3)
	for sx: float in [-1.0, 1.0]:
		g.torna([Vector2(0.1, 0.0), Vector2(0.0, 0.0)], 8, t * Transform3D(Basis(Vector3.RIGHT, 0.0), Vector3(sx * 0.24, h - 0.002, 0.06 * sx)))


## Yerebatan'ın ağzı: yere açılan taş merdiven, üç yanı alçak tuğla korkuluk, üstünde yarım tonoz; yanında bilezik ve kovalar
static func _sarnic(kok: Node3D, d: O.Diz, i: O.Is) -> void:
	var t := O.yer_min(-26.4, 57.2, 168.0, 1.5, 2.4, 0.0)
	i.ekle("sarnic_agzi", func(g: O.Ag) -> void:
		var s := {"tugla": 2, "tugla_n": 4, "tas": [0, 2, 3], "sira": [0.22, 0.3], "en": [0.3, 0.55], "kir": 0.32, "tepe_kat": O.MERMER}
		# iki yan ve arka korkuluk; önü merdiven
		g.duvar(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-1.45, -0.1, 2.0)), 4.2, 1.05, 0.4, s)
		g.duvar(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(1.45, -0.1, 2.0)), 4.2, 1.05, 0.4, s)
		# tonozlu ağız: önü kemer, arkası toprağa gömülü
		var dl := {"x": 1.65, "s": 0.75, "r": 1.02}
		g.duvar(Transform3D(Basis.IDENTITY, Vector3(-1.65, -0.1, -0.9)), 3.3, (func(x: float) -> float: return 2.45 - 0.28 * absf(x - 1.65) + 0.1 * sin(x * 5.0)), 0.5, {"tugla": 1, "tugla_n": 4, "tas": [0, 2, 3], "sira": [0.22, 0.3], "delik": [dl], "kemer_t": 0.34, "kir": 0.36})
		var es := g.x
		g.x = es * Transform3D(Basis.IDENTITY, Vector3(-1.65, -0.1, -0.68))
		g.esik(dl, 1.1)
		g.x = es
		# basamaklar: ağza doğru alçalır (ilk üçü görünür, gerisi karanlıkta)
		for k in 4:
			g.boya([O.MERMER, 0, 2, 0][k], 0, 0.5 - 0.06 * k, 0.2 + 0.1 * k)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(0, -0.12, 1.7 - k * 0.62)), Vector3(2.5, 0.42 - k * 0.1, 0.64), 0.04)
		# toprak sırt: tonozun arkası
		g.boya(O.TOPRAK, 0, 0.45, 0.25)
		for k in 5:
			var a0 := PI * k / 5.0
			var a1 := PI * (k + 1) / 5.0
			var p0 := Vector3(-cos(a0) * 1.9, sin(a0) * 2.05, -1.1)
			var p1 := Vector3(-cos(a1) * 1.9, sin(a1) * 2.05, -1.1)
			var q0 := Vector3(-cos(a0) * 1.5, sin(a0) * 0.5 - 0.1, -4.4)
			var q1 := Vector3(-cos(a1) * 1.5, sin(a1) * 0.5 - 0.1, -4.4)
			g.dort(p1, p0, q0, q1)
		for k in 9:
			g.boya([0, 3, 5][k % 3], 0, 0.5, 0.25)
			g.tas(Transform3D(Basis(Vector3.UP, k * 1.3), Vector3(-1.9 + 3.8 * (k % 2) + g.g.randf_range(-0.2, 0.2), -0.1, -1.4 - k * 0.3)), Vector3(0.36, 0.24, 0.3), 0.05)
		, t, 34.0, 160.0)
	for sx: float in [-1.0, 1.0]:
		O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(sx * 1.45, 0.45, -0.1)), Vector3(0.44, 1.1, 4.2))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 1.1, -1.0)), Vector3(3.4, 2.4, 0.7))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 0.6, -2.7)), Vector3(3.2, 1.4, 2.8))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 0.05, 0.6)), Vector3(2.5, 0.3, 2.6))
	d.ekle("su_sarnic_bilezik", O.yer(-22.3, 58.6, 20.0, 0.02), 0.5)
	O.carp(kok, O.yer(-22.3, 58.6, 20.0, 0.3), Vector3(1.8, 0.62, 1.8))
	d.ekle("esya_kup_dik", O.yer(-24.0, 55.6, 0.0, 0.0), 0.4)
	d.ekle("esya_kup_dik", O.yer(-23.3, 56.0, 80.0, 0.0), 0.6)
	O.carp(kok, O.yer(-23.65, 55.8, -30.0, 0.4), Vector3(1.4, 0.8, 0.7))


## Zeuksippos hamamı: kapalı yıkıntı; dört yüzü eski çarpışma gövdesinin en dış ölçüsünde (24,8 × 14 m), kendi kutularıyla
static func _hamam(kok: Node3D, i: O.Is) -> void:
	Kur.gizle("zeuksippos")
	var t := Transform3D(Basis(Vector3.UP, -0.610865238198015), Vector3(-36.39, 8.97, 84.23))
	var s := {"tugla": 2, "tugla_n": 6, "tas": [0, 2, 3], "sira": [0.3, 0.4], "en": [0.4, 0.9], "siva": 0.08, "kemer_t": 0.6, "kir": func(_x: float, y: float) -> float: return clampf(0.42 - 0.05 * y, 0.15, 0.42)}
	var tep := func(x: float, f: float, enaz: float) -> float: return enaz + 2.6 * absf(sin(x * 0.23 + f)) + 0.7 * sin(x * 0.9 + f * 2.0) + 0.25 * sin(x * 3.3)
	i.ekle("hamam_on", func(g: O.Ag) -> void:
		for sz: float in [-1.0, 1.0]:
			var sk := s.duplicate()
			sk["delik"] = [{"x": 4.4, "s": 2.6, "r": 1.5}, {"x": 12.4, "s": 3.4, "r": 2.3}, {"x": 20.4, "s": 2.6, "r": 1.5}]
			g.duvar(Transform3D(Basis(Vector3.UP, 0.0 if sz > 0.0 else PI), Vector3(-12.4 * sz, 0.05, sz * 6.5)), 24.8, (func(x: float) -> float: return maxf(6.4 if absf(x - 12.4) < 3.4 else 4.9, float(tep.call(x, 0.4 + sz, 4.4)))), 1.0, sk), t, 40.0)
	i.ekle("hamam_yan", func(g: O.Ag) -> void:
		for sx: float in [-1.0, 1.0]:
			var sk := s.duplicate()
			sk["delik"] = [{"x": 6.0, "s": 3.0, "r": 1.9}]
			g.duvar(Transform3D(Basis(Vector3.UP, PI * 0.5 * sx), Vector3(sx * 11.9, 0.05, sx * 6.0)), 12.0, (func(x: float) -> float: return maxf(5.9 if absf(x - 6.0) < 2.8 else 3.2, float(tep.call(x, 1.7 * sx, 3.4)))), 1.0, sk)
		# iç: çökük kubbenin molozu, kemer ağızlarını kapatan yığın
		for k in 90:
			var p := Vector2(g.g.randf_range(-10.6, 10.6), g.g.randf_range(-5.2, 5.2))
			var y := 0.9 * exp(-pow(p.y / 3.6, 2.0)) + 0.3 * sin(p.x * 0.8)
			g.boya([5, 6, 0, 2, 3][k % 5], 0, 0.5 + g.g.randf_range(-0.14, 0.14), 0.28)
			g.tas(Transform3D(Basis(Vector3.UP, g.g.randf() * TAU) * Basis(Vector3.RIGHT, g.g.randf_range(-0.4, 0.4)), Vector3(p.x, y - 0.35, p.y)), Vector3(g.g.randf_range(0.5, 1.5), g.g.randf_range(0.3, 0.7), g.g.randf_range(0.4, 1.1)), 0.06)
		g.boya(O.MOLOZ, 0, 0.45, 0.3)
		for a in 11:
			for b in 6:
				var f := func(x: float, z: float) -> float: return 0.75 * exp(-pow(z / 3.6, 2.0)) + 0.28 * sin(x * 0.8) + 0.12
				var x0 := -11.0 + a * 2.0
				var z0 := -6.0 + b * 2.0
				g.dort(Vector3(x0, f.call(x0, z0 + 2.0), z0 + 2.0), Vector3(x0 + 2.0, f.call(x0 + 2.0, z0 + 2.0), z0 + 2.0), Vector3(x0 + 2.0, f.call(x0 + 2.0, z0), z0), Vector3(x0, f.call(x0, z0), z0)), t, 40.0)
	# mermer basamak halkası: eski taban levhasının kenarında
	i.ekle("hamam_taban", func(g: O.Ag) -> void:
		for q: Array in [[Vector3(-13.7, -0.2, 7.9), 27.4, 0.0], [Vector3(13.7, -0.2, -7.9), 27.4, PI], [Vector3(13.4, -0.2, 8.2), 16.4, PI * 0.5], [Vector3(-13.4, -0.2, -8.2), 16.4, -PI * 0.5]]:
			var es := g.x
			g.x = es * Transform3D(Basis(Vector3.UP, q[2]), q[0])
			var x := 0.0
			while x < float(q[1]) - 0.05:
				var L := minf(g.g.randf_range(0.9, 1.6), float(q[1]) - x)
				g.boya([O.MERMER, 0, O.MERMER, 1][g.g.randi() % 4], 0, 0.48 + g.g.randf_range(-0.1, 0.12), 0.24)
				if g.g.randf() > 0.12:
					g.tas(Transform3D(Basis.IDENTITY, Vector3(x + L * 0.5, 0, -0.45)), Vector3(L - 0.02, 0.33, 0.85), 0.05)
				x += L
			g.x = es, t, 34.0, 180.0)
	for sz: float in [-1.0, 1.0]:
		O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 2.0, sz * 6.5)), Vector3(24.8, 4.0, 1.0))
		O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(sz * 11.9, 2.0, 0)), Vector3(1.0, 4.0, 14.0))
