extends RefCounted
## EYÜP / KOSMİDİON (y3): Haliç'e bakan sırtta terk edilmiş surlu manastır. Beş işaret: çökmüş kubbe, dişli duvar kalıntısı · taş-tuğla yıkıntı ·
## ot basmış eski mezarlık, pınar · kimse yok (dervişler yalnız 31o'da) · yaşlı çınar, servi. Osmanlı türbesi, kavuklu taş YOK (1458 sonrası).
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kz := preload("res://scripts/world/ist/semt/s2_kuzey.gd")
const SEMT := "Kosmidion (Eyüp)"
const PARCA := ["koy_bagevi", "koy_kerpic", "kosmidion_kilise", "kosmidion_sur", "kosmidion_kapi", "kosmidion_ayazma", "kosmidion_mezar", "kosmidion_sutun", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_ust31", "enkaz_ara19_a", "enkaz_ara19_b", "enkaz_on45_a", "enkaz_kucuk14_a", "su_ayazma_kurna", "su_yalak_a", "galata_mezarlik", "yol_avlu25", "ev_13_sira", "ev_50_sira",
	"bag_kuru60_a", "bag_kuru60_yikik", "cinar_a", "servi_a", "sarmasik_a", "sarmasik_b", "cali_a", "incir_a", "asma_a", "ot_a_a", "ot_kuru_a", "papatya_a", "gelincik_a", "defne_cali_a"]
const KIM := "KosmidionManastir"      # bitişik duvarlar tek yapı (SEMTARSA)
const C := Vector2(-1436, -1526)
const DON := 262.0                    # kilisenin batı kapısı


static func _p(x: float, z: float) -> Vector2:
	var b := Basis(Vector3.UP, deg_to_rad(DON))
	var q := b * Vector3(x, 0, z)
	return C + Vector2(q.x, q.z)


# ---------------------------------------------------------------- P17 Kosmidion parçaları (v2 semti ve 31o'nun Eyüp evresi birlikte kullanır)
# Parçaların önü −z yüzünde. Katıları kitte yok: kutular yer seviyesindeki kesitten (kilise içine girilir, kapıdan geçilir).

static func _kutu(d: RefCounted, x: float, z: float, y: float, don: float, L: Array) -> void:      # L: [x, z, en, derinlik, boy]
	var b := Basis(Vector3.UP, deg_to_rad(don))
	for q: Array in L:
		var w := b * Vector3(q[0], 0, q[1])
		d.kati(KIM, x + w.x, z + w.z, don, y - 0.4, Vector3(q[2], float(q[4]) + 0.4, q[3]))


static func kilise(d: RefCounted, x: float, z: float, don: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(don))
	var y := -INF
	for q: Vector2 in [Vector2(-5.9, -6.3), Vector2(5.9, -6.3), Vector2(5.9, 6.5), Vector2(-5.9, 6.5), Vector2(0, -7.0)]:
		var w := b * Vector3(q.x, 0, q.y)
		y = maxf(y, d.h(x + w.x, z + w.z))
	y -= 0.12
	d.koy("kosmidion_kilise", x, z, don, {"y": y, "kimlik": KIM, "ton": 0.5})
	d.temel(Transform3D(b, Vector3(x, y - 0.55, z)), Vector2(-5.9, -6.3), Vector2(5.9, 6.5))
	_kutu(d, x, z, y, don, [[-3.45, -5.95, 5.0, 0.8, 4.0], [3.45, -5.95, 5.0, 0.8, 3.6], [-5.5, 0.3, 0.8, 11.6, 3.6], [5.5, -4.15, 0.8, 2.7, 3.0], [5.5, 3.6, 0.8, 4.9, 2.6], [-3.85, 6.1, 4.2, 0.75, 3.4], [3.85, 6.1, 4.2, 0.75, 3.4],
		[0.0, 8.0, 4.4, 1.2, 3.6], [-3.05, -4.2, 0.75, 2.7, 3.4], [3.05, -4.2, 0.75, 2.7, 3.4], [-2.8, -2.3, 1.4, 1.4, 7.5], [2.8, -2.3, 1.4, 1.4, 7.5], [-2.8, 3.5, 1.4, 1.5, 7.5], [2.8, 3.5, 1.4, 1.5, 7.5]])


static func kapi(d: RefCounted, x: float, z: float, don: float) -> void:
	var y: float = d.h(x, z)
	d.koy("kosmidion_kapi", x, z, don, {"y": y, "kimlik": KIM, "ton": 0.5})
	_kutu(d, x, z, y, don, [[-1.85, 0.0, 1.3, 1.2, 4.0], [1.85, 0.0, 1.3, 1.2, 4.0]])


## 9 m'lik yıkık duvar dilimi: solu alçak, sağı yüksek; dilimin iki ucundaki en alçak toprağa oturur
static func sur(d: RefCounted, x: float, z: float, don: float, yuk := 1.0) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(don))
	var y := INF
	for u: float in [-4.5, 0.0, 4.5]:
		y = minf(y, d.h(x + b.x.x * u, z + b.x.z * u))
	d.koy("kosmidion_sur", x, z, don, {"y": y, "olcek": Vector3(1.03, yuk, 1.0), "kimlik": KIM, "ton": 0.5})
	_kutu(d, x, z, y, don, [[0.0, 0.0, 9.2, 0.9, 1.0 * yuk], [2.1, 0.0, 5.0, 0.9, 2.3 * yuk], [-3.4, 0.0, 2.3, 0.9, 1.6 * yuk]])


static func ayazma(d: RefCounted, x: float, z: float, don: float) -> void:
	var y: float = d.h(x, z)
	d.koy("kosmidion_ayazma", x, z, don, {"y": y, "kimlik": "KosmidionAyazma", "ton": 0.5})
	_kutu(d, x, z, y, don, [[0.0, 0.3, 4.0, 1.2, 3.2], [0.0, -0.75, 2.2, 1.2, 0.75]])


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
	# yıkık kilise (P17): kapısı −z yüzünde, manastır kapısına (batı) bakar
	kilise(d, C.x, C.y, DON + 180.0)
	# çevre duvarı: P17'nin yıkık sur dilimleri; kapı batıda (+z), güneyde ve doğuda gedik
	kapi(d, _p(0, 25).x, _p(0, 25).y, DON)
	for v: Array in [[-7.2, 25, 0, 1.0], [-16.4, 25, 180, 1.15], [7.2, 25, 180, 1.1], [16.4, 25, 0, 0.8], [-21, 20.4, 90, 1.0], [-21, 11.2, 270, 0.7], [-21, -7.2, 90, 1.1], [-21, -16.4, 270, 1.2],
			[21, 20.4, 270, 1.0], [21, 11.2, 90, 1.2], [21, 2.0, 270, 0.85], [21, -16.4, 90, 0.7], [-16.4, -23, 0, 1.1], [-7.2, -23, 180, 0.75], [11.2, -23, 0, 1.0], [17.0, -23, 180, 1.15]]:
		var p := _p(v[0], v[1])
		sur(d, p.x, p.y, DON + float(v[2]), v[3])
	for v: Array in [[-21, 2, 90], [21, -7, 90], [2, -23, 0], [-19.5, 6, 40], [19, -9, 10]]:
		var q := _p(v[0], v[1])
		d.koy(["enkaz_ara19_a", "enkaz_ara19_b", "enkaz_on45_a"][absi(int(v[1])) % 3], q.x, q.y, DON + float(v[2]), {"egik": true, "olcek": 1.25})
	# çatısız hücreler (kuzey duvarı boyunca): alçak duvar kalıntısı, uçları örgülü
	for i in 5:
		var z0 := -20.0 + i * 7.6
		for w: Array in [[Vector2(20.4, z0), Vector2(14.8, z0), [1.6, 1.0, 2.1, 0.7, 1.3][i]], [Vector2(14.8, z0), Vector2(14.8, z0 + 2.6), [1.9, 0.6, 1.5, 0.9, 2.0][i]], [Vector2(14.8, z0 + 4.4), Vector2(14.8, z0 + 7.0), [0.8, 1.4, 0.6, 1.9, 0.7][i]]]:
			var u: Vector2 = _p(w[0].x, w[0].y)
			var v2: Vector2 = _p(w[1].x, w[1].y)
			d.tas_duvar([u, v2], w[2], 0.5, {"kimlik": KIM})
			Kz.uc(d, v2, v2 - u, w[2], 0.5, KIM)
			Kz.uc(d, u, v2 - u, w[2], 0.5, KIM)
		var q := _p(17.5, z0 + 3.6)
		d.koy("enkaz_kucuk14_a", q.x, q.y, i * 70.0, {"egik": true, "olcek": 1.2})
		d.serp(["cali", "ot_kuru", "ot_a"], q.x, q.y, 2.2, 6, 0.6)
	d.meydan(_p(0, 19).x, _p(0, 19).y, 12.0, 10.0, DON, {"seyrek": 0.35})
	for v: Array in [[-7.5, 12.5, 20], [8.5, 15.0, 75], [-9.0, 19.0, 130], [9.0, -14.0, 40]]:      # avluda devrik sütunlar
		d.koy("kosmidion_sutun", _p(v[0], v[1]).x, _p(v[0], v[1]).y, DON + float(v[2]), {"egik": true})
	# eski mezarlık: güney avlusu ve duvarın dışı; yazısız, eğri taşlar (P17: üçlü küme)
	var tas: Array = []
	for q: Array in [[-13.8, -4.0, 3, 5], [-13.0, 9.0, 2, 4], [-31.0, 6.0, 4, 6]]:
		for i in q[2]:
			for j in q[3]:
				if d.r.randf() < 0.12:
					continue
				var p := _p(q[0] + (i - q[2] * 0.5 + 0.5) * 3.5 + d.r.randf_range(-0.5, 0.5), q[1] + (j - q[3] * 0.5 + 0.5) * 2.7 + d.r.randf_range(-0.5, 0.5))
				tas.append(Transform3D(Basis(Vector3.UP, deg_to_rad(DON + d.r.randf_range(-16, 16) + (180.0 if d.r.randf() < 0.5 else 0.0))) * Basis(Vector3.RIGHT, d.r.randf_range(-0.12, 0.1)) * Basis.from_scale(Vector3(1.0, d.r.randf_range(0.85, 1.2), 1.0)), Vector3(p.x, Kz.h(p.x, p.y) - d.r.randf_range(0.02, 0.14), p.y)))
	Kz.yay(ebeveyn, "EyupMezar", [Diz.Kit.ag("kosmidion_mezar", 0)], tas, {"uz2": 260.0})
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
	# pınar: kapının güneyinde kemerli ayazma, yalak, sızan su
	ayazma(d, _p(-26, 29).x, _p(-26, 29).y, DON + 180.0)
	d.koy("su_yalak_a", _p(-26, 32.4).x, _p(-26, 32.4).y, DON, {"carp": "ekle"})
	d.serp(["ot_d", "ot_d", "ot_b"], _p(-27, 34).x, _p(-27, 34).y, 4.0, 40, 0.4)
	# bağ evleri: sırtın güneyinde iki üç dam, kuru duvar, asma
	for v: Array in [["koy_bagevi", -1400, -1446, 20], ["koy_bagevi", -1389, -1437, 350], ["koy_kerpic", -1414, -1432, 280]]:
		Kz.koy_evi(d, v[0], v[1], v[2], v[3])
	d.duvar([Vector2(-1422, -1454), Vector2(-1404, -1457), Vector2(-1386, -1450), Vector2(-1378, -1436)], ["bag_kuru60_a", "bag_kuru60_yikik", "bag_kuru60_a"], 6.0)
	for i in 5:
		for j in 6:
			d.koy("asma_a" if (i + j) % 2 == 0 else "asma_b", -1432.0 - i * 3.0, -1452.0 + j * 4.2, 90.0, {"olcek": Vector3(0.78, 0.5, 0.4), "dy": -0.05})
	d.bitir(ebeveyn)
