extends RefCounted
## SEMT özel kurucu (yazan S1, yardımcı D): Philadelphion ve Kapitolion. Yolun çatalında dört ayaklı takın ayakta kalan iki ayağı
## (eski gövde DOLU bir kütledir: gözler örülmüş görünür, çarpışma yerinde), çatalın kamasında boş porfir kaide, küçük han.
## Kapitolion ve Anemodoulion kitten: P17 parçaları eski çarpışma ölçüsüyle yapılmış (podyum ±8 × ±12, kule ±3,8).
## Kaide, han ve kervan yeni katıdır (yalnız --semt-arsa).

const SEMT := "Philadelphion"
const PARCA := ["kapitolion", "anemodoulion", "koy_ahir", "ev_31_dukkan", "avlu_kapi24_a", "avlu_duvar24_a", "avlu_duvar24_b", "avlu_duvar24_kr1", "su_yalak_a", "dut_a", "sarmasik_a", "sarmasik_b",
	"incir_a", "ot_a_a", "ot_b_a", "ot_c_a", "ot_kuru_a", "cali_b", "kapari_a", "esya_cuval_c"]
const GIZLE := ["philadelphion", "kapitolion", "anemodoulion"]

const U := preload("res://scripts/world/ist/semt/ozel_mese.gd")


static func kur(kok: Node3D, _bolum: String) -> void:
	var kit: Array = []
	_tak(kok, kit)
	_kapitolion(kok, kit)
	kit.append(["anemodoulion", U.eser_xf("anemodoulion"), 0, 0.5])
	if U.Bayrak.arsa_acik():
		_kaide(kok)
		_han(kok, kit)
	U.koy(kok, SEMT, kit)


# ---------------------------------------------------------------- tak
## Yıkık tak: iki geniş yüz ±x (boy 14,1), iki dar yüz ±z (boy 6,7); taban y 0,12. Üst kat düşmüş, bir ayak daha uzun
static func tak(o: U.Orgu, lod: int) -> void:
	o.kir = 0.3
	var pah := 0.05 if lod == 0 else 0.0
	for s in 4:
		var genis := s % 2 == 0
		var L := 14.0 if genis else 6.66
		var on := 3.33 if genis else 7.0
		o.xf = Transform3D(Basis(Vector3.UP, PI * 0.5 + s * PI * 0.5), Vector3(0, 0.1, 0))
		var ri := 2.55 if genis else 1.25
		var uz := 5.6 if genis else 4.3
		# yerel x'in dünya karşılığı: hangi uç uzun ayak (z < 0)
		var yon := [-1.0, 0.0, 1.0, 0.0][s] as float
		var tepe := func(x: float) -> float:
			var a := x - L * 0.5
			var d := 0.55 * sin(a * 2.3 + s) + 0.3 * sin(a * 5.1)
			if genis:
				var t := a * yon
				return (13.3 if t > 2.4 else (9.2 + maxf(0.0, t + 2.6) * 0.35 if t > -3.0 else 10.9)) + d
			return (13.2 if s == 1 else 10.6) + d
		var acik := func(x: float, y: float) -> bool:
			var a := x - L * 0.5
			return absf(a) < ri and (y < uz or Vector2(a, y - uz).length() < ri + 0.1)
		for k: Array in [[0.0, 7.4, "blok", 0.5], [7.4, 6.6, "almasik", 0.56]]:
			o.duvar(Vector3(-L * 0.5, k[0], on - 0.4), Vector3.RIGHT, L, k[1], 0.8, k[2], func(x: float, y: float) -> bool: return y + float(k[0]) < tepe.call(x) and not acik.call(x, y + float(k[0])), lod, 1,
				{"uc_kapali": true, "birim": k[3]})
		# örülmüş göz: 13 cm içeride, moloz
		o.duvar(Vector3(-ri - 0.3, 0, on - 0.38), Vector3.RIGHT, ri * 2.0 + 0.6, uz + ri + 0.2, 0.5, "moloz", Callable(), lod, 1, {"uc_kapali": true, "ust_kapali": true, "birim": 0.46 if lod == 0 else 0.9, "tas": [U.MOLOZ, U.KIREC, U.MOLOZ, U.TUGLA_B]})
		o.mal(U.MERMER)
		o.kemer(Vector3(0, uz, on - 0.16), Vector3.RIGHT, Vector3.BACK, ri, 0.55 if genis else 0.36, 0.42, 15 if lod == 0 else 9)
		# kaide kuşağı, üzengi silmesi, ayak başı silmesi (göz aralığında kesik)
		for q: Array in [[0.35, 0.7, 0.24], [uz - 0.16, 0.30, 0.22], [7.3, 0.34, 0.26]]:
			var ka := ri + 0.02 if float(q[0]) < uz + 0.1 else 0.0
			for t: float in [-1.0, 1.0]:
				var b := L * 0.5 - ka
				o.mal([U.MERMER, U.KIREC_ACIK][(s + int(t > 0.0)) % 2])
				var n := 3 if lod == 0 else 1
				for i in n:
					if lod == 0 and float(q[0]) > 7.0 and o.r.randf() < 0.25:
						continue
					o.blok(Vector3(t * (ka + b * (i + 0.5) / n), q[0], on - 0.02), Vector3(b / n - 0.012, q[1], q[2]), pah)
		# her ayakta iki yassı porfir plaster (takın sökülen porfir sütunlarının izi)
		if genis:
			for t: float in [-6.1, -3.5, 3.5, 6.1]:
				o.mal(U.KIREC_GRI, U.P_KIZIL)
				o.blok(Vector3(t, 3.55, on + 0.03), Vector3(0.62, 5.6, 0.16), pah, 63 - 16)
				o.mal(U.MERMER)
				o.blok(Vector3(t, 6.55, on + 0.05), Vector3(0.84, 0.5, 0.26), pah, 63 - 16)
	o.xf = Transform3D.IDENTITY
	# kırık üst: basamak basamak moloz dolgu (yüzlerin arkasında; aşağıdan ancak kenarı görünür)
	o.mal(U.MOLOZ)
	for q: Array in [[-4.7, 4.4, 12.9], [-1.4, 2.4, 10.6], [1.0, 2.6, 9.6], [4.6, 4.7, 10.7]]:
		o.blok(Vector3(0, float(q[2]) * 0.5, q[0]), Vector3(6.2, q[2], q[1]), 0.0, 8 + 16 + 32)


static func _tak(kok: Node3D, kit: Array) -> void:
	var X := U.eser_xf("philadelphion")
	U.tek(kok, U.aglar("phila_tak", tak), X, [55.0], true, "Tak")
	U.tek(kok, U.aglar("phila_taban", func(o: U.Orgu, lod: int) -> void:
		o.kir = 0.3
		for i in 6:
			for j in 10:
				if lod == 0 and o.r.randf() < 0.12:
					continue
				o.mal([U.MERMER, U.DOSEME, U.KIREC_ACIK][o.r.randi() % 3])
				o.blok(Vector3(-4.576 + (i + 0.5) * 9.153 / 6.0, 0.0, -8.245 + (j + 0.5) * 1.649), Vector3(9.153 / 6.0 - 0.02, 0.25, 1.63), 0.02 if lod == 0 else 0.0, 63 - 4)), X, [26.0], false, "Taban")
	for a: Array in [[-3.45, 4.9, -90.0, "sarmasik_a"], [3.45, -5.2, 90.0, "sarmasik_b"], [1.4, 7.12, 0.0, "sarmasik_b"]]:
		kit.append([a[3], X * Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), Vector3(a[0], 0.12, a[1])), 0, 0.5])
	var r := RandomNumberGenerator.new()
	r.seed = 12
	for i in 22:                                    # ayak diplerinde ot, kırık yerlerde kapari
		var yz := i % 2 == 0
		var p := Vector3((r.randf_range(3.6, 4.8) * (1.0 if r.randf() < 0.5 else -1.0)) if yz else r.randf_range(-4.4, 4.4), 0, r.randf_range(-7.8, 7.8) if yz else (r.randf_range(7.3, 8.6) * (1.0 if r.randf() < 0.5 else -1.0)))
		var w := X * p
		w.y = maxf(X.origin.y + 0.10, U.zy(w.x, w.z) - 0.04)
		kit.append([["ot_a_a", "ot_b_a", "ot_kuru_a", "ot_c_a", "cali_b"][r.randi() % 5], Transform3D(Basis(Vector3.UP, r.randf() * TAU), w), 0, 0.5])


# ---------------------------------------------------------------- Kapitolion
static func _kapitolion(kok: Node3D, kit: Array) -> void:
	var X := U.eser_xf("kapitolion")
	kit.append(["kapitolion", X, 0, 0.5])
	# eski merdivenin basamakları (kitinki 0,9 m kısa kalıyor)
	U.tek(kok, U.aglar("kapit_merdiven", func(o: U.Orgu, lod: int) -> void: U.merdiven(o, lod, 11, 0.2636, 0.42, 8.0, 0.03)), X * Transform3D(Basis.IDENTITY, Vector3(0, 0.1, 17.04)), [42.0], true, "Merdiven")
	# yıkılmış baştaban parçası ve cella molozu
	U.tek(kok, U.aglar("kapit_bastaban", func(o: U.Orgu, lod: int) -> void:
		var pah := 0.05 if lod == 0 else 0.0
		o.kir = 0.25
		o.mal(U.MERMER)
		o.blok(Vector3(0, -0.12, 0), Vector3(5.0, 0.62, 1.5), pah)
		o.blok(Vector3(0, 0.30, 0), Vector3(5.0, 0.28, 1.8), pah)
		if lod == 0:
			for i in 12:
				for s: float in [-1.0, 1.0]:
					o.blok(Vector3(-2.3 + i * 0.42, 0.10, s * 0.79), Vector3(0.2, 0.14, 0.12), 0.015)), X * Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(18.0), deg_to_rad(4.0))), Vector3(-3.2, 3.45, 6.0)), [36.0], true, "Bastaban")
	var yg: Array = []
	for a: Array in [[-1.4, -3.0, -0.8], [1.6, -3.54, 1.5], [4.6, -2.27, 5.6]]:
		yg.append(["yigin", a[0], a[1], a[2], Vector3(1.6, 1.25, 1.45)])
	U.forum_dolgu(kok, X, yg, 3.0)
	U.cim(kok, X, Rect2(-15.9, -23.9, 31.8, 47.8), 2.0, func(x: float, z: float) -> float:
		var w := X * Vector3(x, 0, z)
		return maxf(0.105, U.zy(w.x, w.z) - X.origin.y - 0.03), func(x: float, z: float) -> Color: return U.C_OT.lerp(U.C_KURU, U.obek(x, z, 6.0)).lerp(U.C_TOPRAK, clampf(1.4 - absf(x) * 0.25, 0.0, 1.0) if z > 10.0 else smoothstep(0.6, 0.95, U.obek(x, z, 4.0, 3.0))),
		func(x: float, z: float) -> bool: return absf(x) > 7.4 or absf(z) > 11.4)
	kit.append(["sarmasik_a", X * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-8.05, 0.1, -3.0)), 0, 0.5])
	kit.append(["sarmasik_b", X * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(8.05, 0.1, 5.0)), 0, 0.5])
	U.serp(kit, X, Rect2(-15.5, -23.5, 31, 47), 220, 61, [["ot_a_a", 5.0], ["ot_b_a", 4.0], ["ot_c_a", 2.0], ["ot_kuru_a", 2.0]], func(x: float, z: float) -> float:
		var w := X * Vector3(x, 0, z)
		return maxf(0.09, U.zy(w.x, w.z) - X.origin.y - 0.05), func(x: float, z: float) -> float: return 0.0 if (absf(x) < 8.7 and absf(z) < 12.8) or (absf(x) < 5.0 and z > 0.0) else 0.3 + 0.7 * U.obek(x, z, 5.0))
	U.serp(kit, X, Rect2(-7.5, -11, 15, 22), 34, 62, [["ot_a_a", 4.0], ["ot_kuru_a", 3.0], ["ot_b_a", 2.0]], func(_x: float, _z: float) -> float: return 2.98, func(_x: float, z: float) -> float: return 0.0 if z > 8.0 else 0.8)


# ---------------------------------------------------------------- arsa: porfir kaide, han, kervan
## Dört imparatorun yerinden sökülüp Venedik'e götürülen porfir öbeğinin boş kaidesi: üç mermer basamak, porfir gövde, boş tabla
static func porfir(o: U.Orgu, lod: int) -> void:
	var pah := 0.05 if lod == 0 else 0.0
	o.kir = 0.22
	for q: Array in [[3.4, 0.0, 0.30], [2.8, 0.30, 0.58], [2.3, 0.58, 0.84]]:
		for i in 4:
			o.mal([U.MERMER, U.KIREC_ACIK, U.KIREC_GRI][(i + int(float(q[0]) * 10.0)) % 3])
			var g := float(q[0]) * 0.5
			o.blok(Vector3((i % 2 - 0.5) * g, (float(q[1]) + float(q[2])) * 0.5 - (0.15 if q[1] == 0.0 else 0.0), (i / 2 - 0.5) * g), Vector3(g - 0.01, float(q[2]) - float(q[1]) + (0.3 if q[1] == 0.0 else 0.0), g - 0.01), pah, 59)
	o.mal(U.KIREC_GRI, U.P_KIZIL)
	o.kir = 0.1
	o.blok(Vector3(0, 0.95, 0), Vector3(1.96, 0.24, 1.96), pah, 59)
	o.blok(Vector3(0, 1.86, 0), Vector3(1.66, 1.60, 1.66), pah, 51)
	o.blok(Vector3(0, 2.72, 0), Vector3(1.94, 0.24, 1.94), pah)
	if lod == 0:
		for s in 4:
			var b := Basis(Vector3.UP, s * PI * 0.5)
			for q: Array in [[Vector3(0, 1.20, 0.83), Vector3(1.4, 0.07, 0.06)], [Vector3(0, 2.50, 0.83), Vector3(1.4, 0.07, 0.06)], [Vector3(-0.66, 1.85, 0.83), Vector3(0.07, 1.30, 0.06)], [Vector3(0.66, 1.85, 0.83), Vector3(0.07, 1.30, 0.06)]]:
				o.blok(b * (q[0] as Vector3), q[1], 0.015, 63, b)
	# kırılıp kalmış ayak: porfir topuk ve etek ucu
	o.donel(Vector3(-0.35, 2.83, 0.15), PackedVector2Array([Vector2(0.30, 0.0), Vector2(0.27, 0.16), Vector2(0.17, 0.34), Vector2(0.19, 0.46)]), 9)
	o.blok(Vector3(0.38, 2.92, -0.1), Vector3(0.34, 0.2, 0.5), 0.05, 63, Basis(Vector3.UP, 0.4))


static func _kaide(kok: Node3D) -> void:
	# çatalın kaması: iki yolun arasında yol hücresine değmeyen tek yer (3,4 m'lik kaide 0,82 ile 2,8 m)
	var x := -676.5
	var z := -182.6
	var y := INF
	for q: Vector2 in [Vector2(-1.4, -1.4), Vector2(1.4, -1.4), Vector2(1.4, 1.4), Vector2(-1.4, 1.4), Vector2.ZERO]:
		y = minf(y, U.zy(x + q.x, z + q.y))
	var T := Transform3D(Basis.from_scale(Vector3.ONE * 0.82), Vector3(x, y, z))
	U.tek(kok, U.aglar("phila_porfir", porfir), T, [40.0], true, "Porfir")
	U.govde(kok, "phila_porfir", Transform3D(Basis.IDENTITY, T.origin), [[Vector3(0, 0.05, 0), Vector3(2.79, 0.5, 2.79)], [Vector3(0, 0.5, 0), Vector3(2.2, 0.42, 2.2)], [Vector3(0, 1.5, 0), Vector3(1.6, 1.75, 1.6)]])


static func _otur(x: float, z: float, ra := 0.0) -> float:
	var y := U.zy(x, z)
	if ra > 0.0:
		for i in 6:
			y = minf(y, U.zy(x + cos(i * TAU / 6.0) * ra, z + sin(i * TAU / 6.0) * ra))
	return y - 0.03


## Küçük han: önü yola bakan kat evi, yanında ahır; önde alçak avlu duvarı ve kapı, dut, yalak, yüklü kervan
static func _han(kok: Node3D, kit: Array) -> void:
	var a := deg_to_rad(320.0)                      # ön yüz güneybatıya, yolun çatalına
	var B := Basis(Vector3.UP, a)
	var o := Vector3(-586.4, 0, -183.6)
	var yer := func(p: Vector3) -> Vector3: return o + B * p
	for q: Array in [["ev_31_dukkan", Vector3(0, 0, 0), 0.0, Vector3(6.0, 7.0, 10.0), 4.6], ["koy_ahir", Vector3(10.0, 0, -0.4), 0.0, Vector3(11.6, 3.6, 6.2), 4.2]]:
		var w: Vector3 = yer.call(q[1])
		var b := B * Basis(Vector3.UP, deg_to_rad(q[2]))
		var h: Vector3 = q[3]
		if not U.bos(w, b, -h.x * 0.5, h.x * 0.5, -h.z * 0.5, h.z * 0.5, false, 0.2):
			print("OZELD han yeri dolu ", q[0])
			continue
		w.y = _otur(w.x, w.z, q[4])
		kit.append([q[0], Transform3D(b, w), 0, 0.5])
		U.govde(kok, "phila_" + String(q[0]), Transform3D(b, w), [[Vector3(0, h.y * 0.5, 0), h]])
	# avlu duvarı: kapı ortada
	var ac: Array = range(7).filter(func(j: int) -> bool: return U.bos(yer.call(Vector3(2.4 + j * 2.5, 0, 9.4)), B, 0.0, 2.5, -0.4, 0.2, false, 0.1))
	for i: int in ac:
		var p: Vector3 = yer.call(Vector3(2.4 + i * 2.5, 0, 9.4))
		var kapi: bool = i == ac[mini(1, ac.size() - 1)]
		var e: Vector3 = yer.call(Vector3(2.4 + i * 2.5 + 2.5, 0, 9.4))
		p.y = minf(U.zy(p.x, p.z), U.zy(e.x, e.z)) - 0.05
		kit.append(["avlu_kapi24_a" if kapi else ["avlu_duvar24_a", "avlu_duvar24_b", "avlu_duvar24_kr1"][i % 3], Transform3D(B, p), 0, 0.5])
		if kapi:
			U.govde(kok, "phila_avlu_%d" % i, Transform3D(B, p), [[Vector3(0.0, 1.2, -0.2), Vector3(0.5, 2.6, 0.5)], [Vector3(2.5, 1.2, -0.2), Vector3(0.5, 2.6, 0.5)]])
		else:
			U.govde(kok, "phila_avlu_%d" % i, Transform3D(B, p), [[Vector3(1.25, 1.1, -0.2), Vector3(2.5, 2.6, 0.45)]])
	for q: Array in [["su_yalak_a", Vector3(6.0, 0, 6.6), 12.0, Vector3(2.2, 0.6, 1.0)], ["araba", Vector3(-6.2, 0, 3.4), 70.0, Vector3(1.5, 1.24, 2.3)], ["dut_a", Vector3(-6.6, 0, 8.6), 0.0, Vector3(0.6, 3.0, 0.6)]]:
		var w: Vector3 = yer.call(q[1])
		if not U.bos(w, B, -1.0, 1.0, -1.0, 1.0, false, 0.2):
			continue
		w.y = _otur(w.x, w.z, 0.8)
		var T := Transform3D(B * Basis(Vector3.UP, deg_to_rad(q[2])), w)
		if q[0] == "araba":
			U.araba(kok, T, "phila_araba", 0)
			continue
		kit.append([q[0], T, 0, 0.5])
		U.govde(kok, "phila_%s" % q[0], T, [[Vector3(0, (q[3] as Vector3).y * 0.5, 0), q[3]]])
	# yol kenarında bekleyen kervan
	var i := 0
	var D := Transform3D(B, o)
	for q: Array in [["deve", -1.8, 10.6, 128.0], ["deve", -3.4, 7.8, 118.0], ["katir", 9.4, 12.8, 100.0], ["katir", 8.6, 6.4, 200.0], ["esek", -9.4, 9.8, 160.0]]:
		var e := U.oynat(D, q[1], q[2], q[3], [[Vector3.ZERO, U.hayvan_kutu(q[0])]], 1.0)
		var w: Vector3 = yer.call(Vector3(e.x, 0, e.y))
		if U._evde(IstSehir.sokak, w.x, w.z, 0.3):
			continue
		w.y = U.yuzey(w.x, w.z) - (0.03 if IstSehir.sokak.cell(w.x, w.z) != 1 else -0.02)
		var T := Transform3D(B * Basis(Vector3.UP, deg_to_rad(q[3])), w)
		U.hayvan(kok, T, q[0], {"deve": Color("b08a58"), "katir": Color("5e4c3c"), "esek": Color("6f6558")}[q[0]], "dur" if i % 2 == 0 else "otla", "phila_kervan_%d" % i)
		i += 1
	for q: Array in [[0.6, 7.6], [1.3, 7.3], [0.9, 8.3]]:
		var w: Vector3 = yer.call(Vector3(q[0], 0, q[1]))
		if IstSehir.sokak.cell(w.x, w.z) != 1:
			w.y = U.zy(w.x, w.z) - 0.02
			kit.append(["esya_cuval_c", Transform3D(Basis(Vector3.UP, q[0]), w), 0, 0.5])
