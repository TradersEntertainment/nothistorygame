extends RefCounted
## EYÜP / KOSMİDİON (y3): Haliç'e bakan sırtta terk edilmiş surlu manastır. Beş işaret: çökmüş kubbe, dişli duvar kalıntısı · taş-tuğla yıkıntı ·
## ot basmış eski mezarlık, pınar · kimse yok (dervişler yalnız 31o'da) · yaşlı çınar, servi. Osmanlı türbesi, kavuklu taş YOK (1458 sonrası).
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kz := preload("res://scripts/world/ist/semt/s2_kuzey.gd")
const SEMT := "Kosmidion (Eyüp)"
const PARCA := ["kilise_yikik", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_ust31", "enkaz_ara19_a", "enkaz_ara19_b", "enkaz_on45_a", "enkaz_kucuk14_a", "su_ayazma_kurna", "su_yalak_a", "galata_mezarlik", "yol_avlu25", "ev_13_sira", "ev_50_sira",
	"bag_kuru60_a", "bag_kuru60_yikik", "cinar_a", "servi_a", "sarmasik_a", "sarmasik_b", "cali_a", "incir_a", "asma_a", "ot_a_a", "ot_kuru_a", "papatya_a", "gelincik_a", "defne_cali_a"]
const C := Vector2(-1436, -1526)
const DON := 262.0                    # kilisenin batı kapısı


static func _p(x: float, z: float) -> Vector2:
	var b := Basis(Vector3.UP, deg_to_rad(DON))
	var q := b * Vector3(x, 0, z)
	return C + Vector2(q.x, q.z)


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kz.karsi_temizle(ebeveyn, [[C.x, C.y, 95], [-1358, -1806, 175, ["ev"]], [-1395, -1440, 60]])
	var d := Kz.diz(SEMT, 47)
	var yol := PackedVector2Array([_p(0, 13), _p(1, 26), _p(6, 44), _p(20, 62)])
	Kz.boya(ebeveyn, "EyupZemin", Rect2(-1530, -1600, 190, 190), func(x: float, z: float) -> Array:
		var g := Kz.gur(x, z, 12.0)
		var g2 := Kz.gur(x + 40.0, z, 3.5)
		var a := maxf(Kz.serit(x, z, yol, 0.9 + 0.5 * g, 2.0) * 0.8, Kz.leke(x, z, C, Vector2(20, 26), DON) * (0.55 + 0.5 * g2))
		var ot := Kz.leke(x, z, C, Vector2(52, 60), DON) * 0.8
		var c := Color("55692f").lerp(Color("7d7a42"), 0.5 + 0.5 * g).lerp(Color("85765a"), clampf(a * 1.1, 0.0, 1.0))
		return [c, maxf(a, ot)], {"ciplak": 0.25})
	d.ev("kilise_yikik", C.x, C.y, DON)
	# çevre duvarı: her dilimin boyu ayrı, yer yer yıkılmış; kapı batıda (+z)
	var K := [[-21, 25], [-21, -23], [21, -23], [21, 25], [4, 25]]
	var B := [[3.4, 3.4, 2.6, 0.0, 1.2, 2.2, 3.2, 3.0], [3.2, 2.4, 1.0, 0.0, 0.0, 1.6, 2.8], [2.8, 3.4, 3.4, 2.0, 0.9, 0.0, 1.8, 3.0], [3.2, 3.4, 3.6]]
	for i in 4:
		var a := Vector2(K[i][0], K[i][1])
		var b := Vector2(K[i + 1][0], K[i + 1][1])
		var n: int = B[i].size()
		for k in n:
			var u := a.lerp(b, float(k) / n)
			var v := a.lerp(b, float(k + 1) / n)
			var m := (u + v) * 0.5
			var bo: float = B[i][k]
			if bo > 0.1:                                       # tepe dişli: dilim üçe bölünür, orta ve uç eksik taşlı
				for t in 3:
					var bt := maxf(0.45, bo - [0.0, 0.32, 0.9][(t * 2 + k + i) % 3] * (0.6 if bo > 3.0 else 1.0))
					var ua := u.lerp(v, t / 3.0)
					var ub := u.lerp(v, (t + 1) / 3.0)
					d.tas_duvar([_p(ua.x, ua.y), _p(ub.x, ub.y)], bt, 0.75)
			if bo < 2.0:
				var q := _p(m.x, m.y)
				d.koy(["enkaz_ara19_a", "enkaz_ara19_b", "enkaz_on45_a"][k % 3], q.x, q.y, DON + (90.0 if i % 2 == 0 else 0.0), {"egik": true, "olcek": 1.25})
	d.tas_duvar([_p(-4, 25), _p(-21, 25)], 3.0, 0.75)
	for s: float in [-1.0, 1.0]:                             # kapı ayakları
		d.tas_duvar([_p(s * 4, 24.2), _p(s * 4, 26.0)], 4.6 if s > 0 else 2.9, 1.3)
	# çatısız hücreler (kuzey duvarı boyunca)
	for i in 5:
		var z0 := -20.0 + i * 7.6
		d.tas_duvar([_p(20.6, z0), _p(14.8, z0)], [2.4, 1.6, 2.9, 1.1, 2.0][i], 0.5)
		d.tas_duvar([_p(14.8, z0), _p(14.8, z0 + 2.6)], [2.6, 0.9, 2.2, 1.4, 2.7][i], 0.5)
		d.tas_duvar([_p(14.8, z0 + 4.4), _p(14.8, z0 + 7.0)], [1.2, 2.0, 0.8, 2.6, 1.0][i], 0.5)
		var q := _p(17.5, z0 + 3.6)
		d.koy("enkaz_kucuk14_a", q.x, q.y, i * 70.0, {"egik": true, "olcek": 1.2})
		d.serp(["cali", "ot_kuru", "ot_a"], q.x, q.y, 2.2, 6, 0.6)
	d.meydan(_p(0, 19).x, _p(0, 19).y, 12.0, 10.0, DON, {"seyrek": 0.35})
	# eski mezarlık: güney avlusu ve duvarın dışı; eğri haçlı taşlar
	var tas: Array = []
	var tas2: Array = []
	for q: Array in [[-13.5, -4.0, 4, 6], [-13.0, 9.0, 3, 5], [-31.0, 6.0, 5, 6]]:
		for i in q[2]:
			for j in q[3]:
				if d.r.randf() < 0.22:
					continue
				var p := _p(q[0] + (i - q[2] * 0.5) * 2.4 + d.r.randf_range(-0.5, 0.5), q[1] + (j - q[3] * 0.5) * 2.3 + d.r.randf_range(-0.4, 0.4))
				var xf := Transform3D(Basis(Vector3.UP, deg_to_rad(DON + d.r.randf_range(-14, 14))) * Basis(Vector3.RIGHT, d.r.randf_range(-0.24, 0.2)) * Basis(Vector3.BACK, d.r.randf_range(-0.18, 0.18)), Vector3(p.x, Kz.h(p.x, p.y) - d.r.randf_range(0.02, 0.3), p.y))
				(tas if d.r.randf() < 0.5 else tas2).append(xf)
	Kz.yay(ebeveyn, "EyupMezarA", [Kz.ayir("mezar")], tas, {"uz2": 260.0})
	Kz.yay(ebeveyn, "EyupMezarB", [Kz.ayir("mezar_b")], tas2, {"uz2": 260.0})
	# ağaç: kapı önünde ulu çınar, serviler, duvarı saran sarmaşık
	d.bitki("cinar", _p(-10, 38).x, _p(-10, 38).y, {"olcek": 1.25})
	for v: Array in [[-17, 21, 1.1], [-17, 3, 1.0], [-25, -6, 1.15], [-37, 12, 1.0], [-26, 17, 0.9], [11, -19, 1.1], [27, -14, 1.0], [30, 6, 1.1], [-15, -19, 0.9]]:
		var p := _p(v[0], v[1])
		d.bitki("servi", p.x, p.y, {"olcek": v[2]})
	# sarmaşık: kitin en uzak ağı (k 2) beyaz çıkıyor; yakın iki ağla, 160 m'ye kadar
	for ad: String in ["sarmasik_a", "sarmasik_b"]:
		var S: Array = []
		for v: Array in ([[21.5, -10, 90], [-21.5, 20, 270], [-12, 25.5, 0], [14.6, 3, 270]] if ad == "sarmasik_a" else [[21.5, 14, 90], [-21.5, -14, 270], [12, 25.5, 0], [-6, -23.5, 180], [6.2, 4, 90]]):
			var p := _p(v[0], v[1])
			S.append(Transform3D(Basis(Vector3.UP, deg_to_rad(DON + v[2])) * Basis.from_scale(Vector3(1.0, 0.95, 1.0)), Vector3(p.x, Kz.h(p.x, p.y) - 0.05, p.y)))
		Kz.yay(ebeveyn, "EyupSarmasik" + ad.right(1), [Diz.Kit.ag(ad, 0), Diz.Kit.ag(ad, 1)], S, {"uz": 30.0, "uz2": 160.0})
	d.bitki("incir", _p(9, -16).x, _p(9, -16).y)
	d.serp(["ot_a", "ot_b", "ot_kuru", "ot_c", "papatya", "gelincik", "gelincik"], C.x, C.y, 40.0, 420, 0.8)
	d.serp(["cali", "defne_cali", "cali"], C.x, C.y, 46.0, 34, 3.5)
	# pınar: kapının güneyinde kurna, yalak, sızan su
	var q := _p(-26, 30)
	d.koy("su_ayazma_kurna", q.x, q.y, DON, {"carp": "ekle"})
	d.koy("su_yalak_a", _p(-26, 32.4).x, _p(-26, 32.4).y, DON, {"carp": "ekle"})
	d.serp(["ot_d", "ot_d", "ot_b"], _p(-27, 34).x, _p(-27, 34).y, 4.0, 40, 0.4)
	# bağ evleri: sırtın güneyinde iki üç dam, kuru duvar, asma
	for v: Array in [["ev_13_sira", -1400, -1446, 200], ["ev_50_sira", -1390, -1437, 170], ["ev_13_sira", -1414, -1432, 100]]:
		d.ev(v[0], v[1], v[2], v[3])
	d.duvar([Vector2(-1422, -1454), Vector2(-1404, -1457), Vector2(-1386, -1450), Vector2(-1378, -1436)], ["bag_kuru60_a", "bag_kuru60_yikik", "bag_kuru60_a"], 6.0)
	for i in 5:
		for j in 6:
			d.koy("asma_a" if (i + j) % 2 == 0 else "asma_b", -1432.0 - i * 3.0, -1452.0 + j * 4.2, 90.0, {"olcek": Vector3(0.78, 0.5, 0.4), "dy": -0.05})
	d.bitir(ebeveyn)
