extends RefCounted
## HASKÖY (y3): fıçı köprüsünün kuzey başı. Beş işaret: suyun üstünde köprü, kıyıda fıçı dağları · alçak kerpiç-taş ev, tek nefli küçük kilise ·
## çamurlu kıyı · fıçıcı, halatçı, balıkçı · dut, kamış. Fıçılar ve ordugâh malzemesi yalnız köprünün kurulduğu günlerde (22 Nisan sonrası).
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kz := preload("res://scripts/world/ist/semt/s2_kuzey.gd")
const SEMT := "Hasköy"
const PARCA := ["ev_13_sira", "ev_50_sira", "ev_9_sira", "kilise_tek", "galata_yuk_a", "galata_yuk_b", "galata_kayik", "uskudar_ek_a", "uskudar_ek_b", "uskudar_yelkenli", "kiyi_dip31_a", "kiyi_ust31", "rumeli_kalas", "bag_dalcit30",
	"dut_a", "incir_a", "ot_a_a", "ot_kuru_a", "cali_a", "yol_toprak25_a", "su_kuyu_a", "esya_kup_a", "esya_sepet_a", "esya_araba_a", "esya_tahta_a", "esya_tahta_b", "kutuk_a"]
const YOL := [Vector2(-1081.5, -1434), Vector2(-1073, -1449), Vector2(-1054, -1462), Vector2(-1030, -1466), Vector2(-1006, -1460), Vector2(-984, -1448), Vector2(-966, -1430)]
const KIYI := [Vector2(-1122, -1452), Vector2(-1106, -1441), Vector2(-1092, -1433), Vector2(-1076, -1421), Vector2(-1058, -1411), Vector2(-1040, -1402), Vector2(-1022, -1396), Vector2(-1008, -1386), Vector2(-994, -1374)]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kz.karsi_temizle(ebeveyn, [[-1040, -1450, 115], [-960, -1440, 60], [-889, -1222, 150, ["ev"]]])
	var d := Kz.diz(SEMT, 31)
	var var_ := Diz.Kur.tarih_uygun("kizak")
	var yol := PackedVector2Array(YOL)
	var kiyi := PackedVector2Array(KIYI)
	Kz.boya(ebeveyn, "HaskoyZemin", Rect2(-1135, -1520, 185, 160), func(x: float, z: float) -> Array:
		var y := Kz.h(x, z)
		var g := Kz.gur(x, z, 10.0)
		var g2 := Kz.gur(x + 40.0, z, 3.0)
		var a := (1.0 - smoothstep(0.6, 1.9, y + 0.5 * g)) * smoothstep(-0.7, 0.0, y)
		var c := Color("4a3e2e").lerp(Color("63523a"), 0.5 + 0.5 * g2)
		var yl := Kz.serit(x, z, yol, 1.9 + 0.7 * g, 2.6)
		var av := maxf(Kz.leke(x, z, Vector2(-1068, -1452), Vector2(30, 17), 25.0), Kz.leke(x, z, Vector2(-1008, -1468), Vector2(30, 16), 12.0)) * (0.8 + 0.3 * g)
		var b := maxf(yl, av * 0.85)
		if b > a:
			c = c.lerp(Color("85704f").lerp(Color("6f5b40"), 0.5 + 0.5 * g2), clampf(b - a + 0.3, 0.0, 1.0))
			a = b
		return [c, a])
	Kz.kamis(d, PackedVector2Array([KIYI[0], KIYI[1], Vector2(-1097, -1436)]), 2.6, 90)
	Kz.kamis(d, PackedVector2Array([KIYI[5], KIYI[6], KIYI[7], KIYI[8]]), 2.8, 110)
	# köy: yolun iki yanında alçak evler, avlu çitleri; ortada kuyu, arkada kilise
	for v: Array in [["ev_13_sira", -1036, -1476, 5], ["ev_13_sira", -1030.6, -1475.5, 5], ["ev_50_sira", -1019, -1474, 352], ["ev_13_sira", -1003.5, -1472.5, 338], ["ev_50_sira", -997.5, -1470, 338],
			["ev_13_sira", -985, -1462, 325], ["ev_9_sira", -1026, -1454, 188], ["ev_13_sira", -1013, -1450.5, 160], ["ev_13_sira", -977, -1434, 125], ["ev_50_sira", -996, -1447, 155]]:
		d.ev(v[0], v[1], v[2], v[3])
	d.ev("kilise_tek", -1010, -1494, 262.0)
	d.tas_duvar([Vector2(-1024, -1486), Vector2(-1024, -1505), Vector2(-998, -1505), Vector2(-998, -1486)], 1.3, 0.45)
	d.koy("su_kuyu_a", -1012, -1463.5, 20.0, {"carp": "ekle"})
	d.koy("uskudar_ek_a", -1040.4, -1476.5, 185.0, {"otur": "min"})
	d.koy("uskudar_ek_b", -988.0, -1470.0, 60.0, {"otur": "min"})
	d.duvar([Vector2(-1044, -1482), Vector2(-1030, -1484)], ["bag_dalcit30"], 3.0)
	d.duvar([Vector2(-992, -1478), Vector2(-980, -1470), Vector2(-976, -1462)], ["bag_dalcit30"], 3.0)
	for p: Array in [["dut", -1045, -1488, 1.1], ["dut", -1022, -1441, 1.0], ["dut", -1018, -1500, 1.2], ["incir", -1001, -1481, 1.1], ["dut", -970, -1448, 1.1], ["dut", -990, -1436, 0.9], ["incir", -1034, -1487, 1.0], ["dut", -1062, -1482, 1.25], ["dut", -958, -1424, 1.1]]:
		d.bitki(p[0], p[1], p[2], {"olcek": p[3]})
	d.serp(["ot_a", "ot_kuru", "ot_b", "ot_c"], -1015.0, -1470.0, 45.0, 170, 1.2)
	d.serp(["cali", "ot_kuru", "ot_a"], -1020.0, -1512.0, 40.0, 40, 3.0)
	for i in 14:
		var a: Vector2 = [Vector2(-1034, -1470), Vector2(-1001, -1467), Vector2(-1016, -1458)][i % 3] + Vector2(d.r.randf_range(-4, 4), d.r.randf_range(-1.5, 1.5))
		d.koy(["esya_kup_a", "esya_sepet_a", "esya_tahta_a"][d.r.randi() % 3], a.x, a.y, d.r.randf() * 360.0)
	# kıyıda balıkçı: çekili kayıklar
	for p: Array in [["galata_kayik", -1030, -1405, 330], ["galata_kayik", -1024.5, -1402.5, 338], ["uskudar_yelkenli", -1016, -1398, 325]]:
		d.koy(p[0], p[1], p[2], p[3], {"dy": 0.32, "carp": "ekle"})
	if var_:
		_fici(ebeveyn, d)
	d.bitir(ebeveyn)


static func _fici(e: Node3D, d: RefCounted) -> void:
	var yatik: Array = []
	for f: Array in [[-1066.0, -1441.5, 118.0, 9, 6, 2], [-1059.0, -1436.0, 128.0, 8, 5, 2], [-1093.5, -1443.0, 210.0, 8, 5, 2], [-1090.0, -1452.0, 205.0, 9, 6, 3], [-1062.0, -1466.5, 75.0, 8, 5, 2], [-1049.0, -1452.0, 108.0, 7, 4, 2], [-1048.0, -1425.0, 122.0, 7, 4, 2]]:
		Kz.fici_dagi(yatik, f[0], f[1], f[2], f[3], f[4], f[5], d.r)
	Kz.yay(e, "HasFiciYatik", [Kz.ayir("fici_yatik", 0), Kz.ayir("fici_yatik", 1)], yatik, {"uz": 30.0, "uz2": 900.0})
	var dik: Array = []
	for m: Array in [[-1073.0, -1458.0, 5.0, 20], [-1083.0, -1444.0, 3.0, 8], [-1056.0, -1446.0, 4.0, 12], [-1040.0, -1445.0, 5.0, 14]]:
		var k: Array = []
		for i in 200:
			if k.size() >= m[3]:
				break
			var p: Vector2 = Vector2(m[0], m[1]) + Vector2.from_angle(d.r.randf() * TAU) * float(m[2]) * sqrt(d.r.randf())
			if k.any(func(q: Vector2) -> bool: return q.distance_to(p) < 0.75):
				continue
			k.append(p)
			dik.append(Transform3D(Basis(Vector3.UP, d.r.randf() * TAU), Vector3(p.x, Kz.h(p.x, p.y) - 0.01, p.y)))
	Kz.yay(e, "HasFici", [Kz.ayir("fici_buyuk", 0), Kz.ayir("fici_buyuk", 1)], dik, {"uz": 30.0, "uz2": 400.0})
	# köprünün yarım kalan parçası kıyıda: kiriş ızgara, üstünde kalas
	var kir: Array = []
	for s in 3:
		var c := Vector2(-1100.0 + s * 3.4, -1462.0 - s * 1.4)
		var b := Basis(Vector3.UP, deg_to_rad(22.0))
		for i in 4:
			var p := b * Vector3(0, 0, -1.8 + i * 1.2)
			kir.append(Transform3D(b, Vector3(c.x + p.x, Kz.h(c.x, c.y) + 0.12, c.y + p.z)))
	for y: Array in [[-1046.0, -1470.5, 80.0, 5, 4], [-1080.0, -1462.0, 100.0, 5, 4], [-1036.0, -1438.0, 130.0, 4, 3]]:
		var b := Basis(Vector3.UP, deg_to_rad(y[2]))
		for k in y[4]:
			for i in y[3]:
				var p := b * Vector3(d.r.randf_range(-0.2, 0.2), 0, (i - (y[3] - 1) * 0.5) * 0.36)
				kir.append(Transform3D(b, Vector3(y[0] + p.x, Kz.h(y[0], y[1]) + 0.05 + k * 0.27, y[1] + p.z)))
	Kz.yay(e, "HasKereste", [Kz.kiris(5.0, 0.28, 0.24)], kir, {"uz2": 300.0})
	var hal: Array = []
	for p: Array in [[-1077, -1441], [-1078.2, -1442.4], [-1069, -1447], [-1069.9, -1447.6], [-1044, -1458], [-1097, -1449], [-1052, -1442]]:
		hal.append(Transform3D(Basis.from_scale(Vector3(1.5, 1.6, 1.5)), Vector3(p[0], Kz.h(p[0], p[1]), p[1])))
	Kz.yay(e, "HasHalat", [Kz.ayir("halat", 0)], hal, {"uz2": 120.0})
	for p: Array in [[-1057, -1456, 200], [-1086, -1459, 30], [-1042, -1434, 120]]:
		d.koy("galata_yuk_" + ("a" if p[2] < 150 else "b"), p[0], p[1], p[2], {"carp": "ekle"})
	for p: Array in [[-1076, -1455, 30], [-1072, -1444, 70], [-1064, -1450, 10], [-1099, -1455, 60]]:
		d.koy("rumeli_kalas", p[0], p[1], p[2], {"egik": true})
	d.koy("esya_araba_a", -1064.0, -1457.5, 250.0, {"olcek": 1.3})
	d.serp(["esya_tahta_a", "esya_tahta_b"], -1070.0, -1452.0, 14.0, 22, 1.0)
	for c: Array in [["can", -1101, -1475, 30], ["koni", -1093, -1481, 20], ["can", -1083, -1484, 10], ["koni", -1074, -1487, 355], ["catma", -1064, -1490, 350]]:
		Kz.cadir(e, c[0], c[1], c[2], c[3])
	Kz.hayvan(e, "okuz", [[-1061.5, -1459.5, 250], [-1061.0, -1458.0, 250]], {"poz": "dur", "takim": ["boyunduruk"]})
