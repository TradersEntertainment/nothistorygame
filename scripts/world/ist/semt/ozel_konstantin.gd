extends RefCounted
## SEMT özel kurucu (yazan S1, yardımcı D): Konstantin Forumu. Yuvarlak meydan, demir çemberli porfir sütun (tepesinde haç),
## halka döşeme, iki katlı revakın batı yarısı. forumlar.gd _konstantin (k 0,6) kutuları giydirilir, çarpışma durur;
## revak ve tezgâhlar yeni katıdır (yalnız --semt-arsa). Kit sütunu 1,22 ölçekle eski gövdeye oturur (±3,42 / ±3,83; tepe 35,7 / 35,65).

const SEMT := "Konstantin Forumu"
const PARCA := ["konstantin_sutunu", "carsi_tezgah20_a", "carsi_tezgah20_c", "carsi_tezgah20_d", "carsi_tente24_a", "carsi_tente24_b", "esya_sepet_a", "esya_cuval_c"]
const GIZLE := ["konstantin"]

const U := preload("res://scripts/world/ist/semt/ozel_mese.gd")

## Kırık sütunlar: [x, z, üst]
const KUTUK := [[36.17, 16.5, 2.32], [24.17, 24.7, 1.26], [8.49, 29.13, 1.23], [-8.49, 29.13, 1.75], [-24.17, 24.7, 1.83], [-36.17, 16.5, 1.69], [-36.17, -16.5, 2.77], [-24.17, -24.7, 1.76],
	[-8.49, -29.13, 3.43], [8.49, -29.13, 1.40], [24.17, -24.7, 3.25], [36.17, -16.5, 2.45]]
const YIGIN := [[35.24, 18.3, 0], [23.74, 26.5, 0], [9.87, 30.9, 5], [-8.16, 30.9, -4], [-24.82, 26.45, 0], [-37.5, 18.27, -3], [-36.6, -14.67, -3], [-24.9, -22.9, 2], [-9.42, -27.3, -1], [9.57, -27.38, 2],
	[25.44, -22.9, -5], [35.6, -14.7, -4]]
const DOLGU := [["havuz", -20.25, -12.48, 0], ["kaide", -27.9, -15.6, 0], ["kaide1", -27.9, 15.6, 0], ["kaide", 27.9, -15.6, 0], ["kaide1", 27.9, 15.6, 0],
	["seki", 30.397, 12.168, 60], ["seki", -30.397, 12.168, -60], ["seki", -30.397, -12.168, -120], ["seki", 0.0, -24.336, 0], ["seki", 30.397, -12.168, 120], ["bilezik", 18.0, -17.16, 0],
	["kasnak", 24.75, 7.8, 0], ["kasnak", 26.05, 7.8, 0], ["kasnak", 27.35, 7.8, 0], ["kasnak", 28.65, 7.8, 0],
	["devrik0", -24.745, -0.359, 92.95, Vector3(1.8, 1.2, 1.25)], ["devrik2", 12.267, -14.904, 156.1, Vector3(1.4, 1.2, 0.8)], ["devrik0", 21.275, 8.768, 64.7, Vector3(1.5, 1.2, 1.0)],
	["devrik2", -5.565, 16.721, 90.6, Vector3(1.1, 1.2, 0.85)], ["devrik0", 0.775, -17.152, 95.8, Vector3(1.75, 1.2, 1.25)], ["devrik2", 8.156, -16.202, 69.5, Vector3(1.7, 1.2, 1.25)]]


static func kur(kok: Node3D, _bolum: String) -> void:
	var X := U.eser_xf("konstantin")
	var kit: Array = []
	for q in 4:
		U.tek(kok, U.aglar("konst_doseme%d" % q, func(o: U.Orgu, lod: int) -> void: doseme(o, lod, q)), X, [18.0], false, "Doseme")
	kit.append(["konstantin_sutunu", X * Transform3D(Basis.from_scale(Vector3.ONE * 1.22), Vector3(0, 0.12, 0)), 0, 0.5])
	# tepedeki haç (kitin ayrı düğümü olduğundan parça listesine girmiyor): taş ayak, dövme demir, kolların ucu topuzlu
	U.tek(kok, U.aglar("konst_hac", func(o: U.Orgu, lod: int) -> void:
		o.mal(U.MERMER)
		o.donel(Vector3.ZERO, PackedVector2Array([Vector2(0.62, 0.0), Vector2(0.58, 0.25), Vector2(0.34, 0.42), Vector2(0.30, 0.7)]), 12 if lod == 0 else 7)
		o.mal(U.DEMIR)
		o.blok(Vector3(0, 2.35, 0), Vector3(0.20, 3.4, 0.16), 0.02 if lod == 0 else 0.0)
		o.blok(Vector3(0, 3.05, 0), Vector3(2.0, 0.20, 0.16), 0.02 if lod == 0 else 0.0)
		if lod == 0:
			for q: Vector3 in [Vector3(-1.02, 3.05, 0), Vector3(1.02, 3.05, 0), Vector3(0, 4.08, 0)]:
				o.blok(q, Vector3(0.28, 0.28, 0.22), 0.05)), X * Transform3D(Basis.IDENTITY, Vector3(0, 35.72, 0)), [60.0], false, "Hac")
	var kt: Array = []
	for a: Array in KUTUK:
		kt.append([X * Transform3D(Basis(Vector3.UP, a[0]) * Basis.from_scale(Vector3(1, (float(a[2]) - 0.1) / 2.0, 1)), Vector3(a[0], 0.1, a[1])), 0.35 + 0.02 * (int(a[2] * 10.0) % 15)])
	U.cogalt(kok, U.aglar("konst_kutuk", func(o: U.Orgu, lod: int) -> void: o.sutun(Vector3.ZERO, 2.0, 0.49, "kirik", U.MERMER, 0, 18, lod)), kt, [36.0, 180.0], 60.0, true, "Kutuk")
	var yg: Array = []
	for a: Array in YIGIN:
		yg.append(["yigin", a[0], a[1], a[2], Vector3(0.9, 1.05, 0.78)])
	U.forum_dolgu(kok, X, DOLGU + yg)
	U.tek(kok, U.aglar("konst_kapi", func(o: U.Orgu, lod: int) -> void: kapi(o, lod, false)), X * Transform3D(Basis.IDENTITY, Vector3(-48, 0, 0)), [45.0], true, "Kapi")
	U.tek(kok, U.aglar("konst_kapi_y", func(o: U.Orgu, lod: int) -> void: kapi(o, lod, true)), X * Transform3D(Basis.IDENTITY, Vector3(48, 0, 0)), [45.0], true, "Kapi")
	U.tek(kok, U.aglar("konst_kapi_mer", func(o: U.Orgu, lod: int) -> void: U.merdiven(o, lod, 8, 0.2475, 0.42, 2.4, 0.03)), X * Transform3D(Basis(Vector3.UP, PI), Vector3(48, 0, -7.36)), [36.0], false, "Merdiven")
	if U.Bayrak.arsa_acik():
		_revak(kok, X)
		_tezgahlar(kok, X, kit)
	U.koy(kok, SEMT, kit)


## Çeyrek elips halka döşeme (a 45, b 31,2; üst 0,17): dilimli iri plaklar, iki koyu ve bir porfir halka
static func doseme(o: U.Orgu, lod: int, q: int) -> void:
	o.kir = 0.24
	var f0 := q * PI * 0.5
	var N := 14
	var p := func(t: float, f: float, y: float) -> Vector3: return Vector3(cos(f) * 45.0 * t, y, sin(f) * 31.2 * t)
	o.mal(U.HARC if lod == 0 else U.DOSEME)
	o.ac = 0.55 if lod == 0 else 0.95
	var al := 24
	for i in al:
		var a := f0 + PI * 0.5 * i / al
		var b := f0 + PI * 0.5 * (i + 1) / al
		for h in (1 if lod == 0 else 3):
			var t0 := float(h) / (1 if lod == 0 else 3)
			var t1 := float(h + 1) / (1 if lod == 0 else 3)
			var y := 0.145 if lod == 0 else 0.165
			o.mal(U.HARC if lod == 0 else [[U.DOSEME, U.KIREC_GRI], [U.DOSEME, U.MOLOZ], [U.KIREC_GRI, U.DOSEME]][h][(i * 7 / 3 + h) % 2])
			o.dort(p.call(t1, a, y), p.call(t0, a, y), p.call(t0, b, y), p.call(t1, b, y), Vector3.UP)
			if lod > 0 and h == 1 and (i * 5) % 7 < 4:             # porfir halkadan kalan plaklar
				o.mal(U.KIREC_GRI, U.P_KIZIL)
				o.ac = 0.5
				o.dort(p.call(0.70, a, 0.172), p.call(0.645, a, 0.172), p.call(0.645, b, 0.172), p.call(0.70, b, 0.172), Vector3.UP)
				o.ac = 0.95
		o.mal(U.KIREC)
		o.dort(p.call(1.0, b, -0.3), p.call(1.0, a, -0.3), p.call(1.0, a, 0.15), p.call(1.0, b, 0.15))
	o.ac = 1.0
	if lod > 0:
		return
	for h in range(1, N):
		var t0 := float(h) / N
		var t1 := float(h + 1) / N
		var orta := (t0 + t1) * 0.5
		var cev := 2.0 * PI * sqrt((pow(45.0 * orta, 2.0) + pow(31.2 * orta, 2.0)) * 0.5) * 0.25
		var ince := h in [4, 9, 13]
		var n := maxi(3, roundi(cev / (1.7 if not ince else 1.1)))
		for i in n:
			if o.r.randf() < (0.05 if h < 12 else 0.30):
				continue                          # eksik plak: altındaki harç ve toprak görünür (dış halkalar daha çok sökük)
			var pay := 0.006 / maxf(orta, 0.15) / 10.0
			var a := f0 + PI * 0.5 * (i / float(n)) + pay
			var b := f0 + PI * 0.5 * ((i + 1) / float(n)) - pay
			if ince:
				# porfir halkanın yarısı sökülmüş, yerine boz taş konmuş
				var kizil: bool = h == 9 and sin(f0 * 3.0 + i * 0.55) + o.r.randf_range(-0.4, 0.4) > -0.15
				o.mal(U.KIREC_GRI, U.P_KIZIL if kizil else 0)
				o.ac = 0.52 if kizil else 0.9
			else:
				o.mal([U.MERMER, U.KIREC_GRI, U.DOSEME, U.DOSEME, U.KIREC_GRI, U.MOLOZ][o.r.randi() % 6])
				o.ac = 0.95
			var y := 0.170 + o.r.randf_range(-0.004, 0.004)
			var e0 := t0 + 0.0010
			var e1 := t1 - 0.0010
			o.dort(p.call(e1, a, y), p.call(e0, a, y), p.call(e0, b, y), p.call(e1, b, y), Vector3.UP)
	o.ac = 1.0


## Forum kapısı: z ±4, x ±1,5, üst 7,2 + silme; açıklık |z| < 1,8, tepe 3,6. yikik: z < 0 yanı 1,98'e dek inmiş
static func kapi(o: U.Orgu, lod: int, yikik: bool) -> void:
	var pah := 0.05 if lod == 0 else 0.0
	for s in 2:
		o.xf = Transform3D(Basis(Vector3.UP, PI * 0.5 + PI * s), Vector3.ZERO)     # yerel x duvar boyunca, z dışa
		var yan := -1.0 if s == 0 else 1.0                                        # yerel +x → dünya z işareti
		var dolu := func(x: float, y: float) -> bool:
			var z := (x - 4.0) * yan
			if absf(z) < 1.8 and (y < 1.8 or Vector2(z, y - 1.8).length() < 1.8):
				return false
			return not yikik or (z > 0.2 + 0.35 * sin(y * 3.0) or y < 1.98) or (z > -1.6 and y > 3.6 and y < 6.4 - (0.2 - z) * 1.6)
		o.duvar(Vector3(-4.0, 0, 1.25), Vector3.RIGHT, 8.0, 7.2, 0.5, "blok", dolu, lod, 1, {"birim": 0.4, "ust_kapali": true, "tas": [U.KIREC_GRI, U.KIREC, U.MERMER, U.MOLOZ]})
		# dört yassı plaster, iki silme: kemerin üstünde ve çatı katının dibinde
		for x: float in [-3.6, -2.3, 2.3, 3.6]:
			if not yikik or x * yan > 0.0:
				o.mal(U.MERMER)
				o.blok(Vector3(x, 2.7, 1.55), Vector3(0.55, 4.6, 0.14), pah, 63 - 16)
				o.blok(Vector3(x, 5.12, 1.57), Vector3(0.70, 0.36, 0.20), pah, 63 - 16)
				o.mal(U.KIREC_GRI)
				o.blok(Vector3(x, 0.24, 1.57), Vector3(0.70, 0.48, 0.20), pah, 63 - 16 - 4)
		o.mal(U.KIREC_ACIK)
		if yikik:
			o.blok(Vector3(2.1 * yan, 5.48, 1.6), Vector3(3.8, 0.34, 0.26), pah, 63 - 16)
		else:
			o.blok(Vector3(0, 5.48, 1.6), Vector3(8.2, 0.34, 0.26), pah, 63 - 16)
		if lod == 0:
			o.mal(U.MERMER)
			if yikik:
				o.kemer(Vector3(0, 1.8, 1.36), Vector3.RIGHT * yan, Vector3.BACK, 1.8, 0.42, 0.4, 7, 0.0, PI * 0.62)
			else:
				o.kemer(Vector3(0, 1.8, 1.36), Vector3.RIGHT, Vector3.BACK, 1.8, 0.42, 0.4, 13)
	o.xf = Transform3D.IDENTITY
	# kemer altı ve yanlar
	o.mal(U.KIREC)
	var z0 := -1.8
	for i in 12:
		var a := PI * i / 12.0
		var b := PI * (i + 1) / 12.0
		if yikik and b > PI * 0.62:
			break
		o.dort(Vector3(1.5, 1.8 + sin(b) * 1.8, cos(b) * 1.8), Vector3(-1.5, 1.8 + sin(b) * 1.8, cos(b) * 1.8), Vector3(-1.5, 1.8 + sin(a) * 1.8, cos(a) * 1.8), Vector3(1.5, 1.8 + sin(a) * 1.8, cos(a) * 1.8))
	for s: float in [-1.0, 1.0]:
		var h := 1.98 if yikik and s < 0.0 else 7.2
		var ha := 1.8
		o.dort(Vector3(-1.5 * s, 0, s * 1.8), Vector3(1.5 * s, 0, s * 1.8), Vector3(1.5 * s, ha, s * 1.8), Vector3(-1.5 * s, ha, s * 1.8), Vector3(0, 0, -s))
		o.duvar(Vector3(-1.5 * s, 0, s * 3.75), Vector3(s, 0, 0), 3.0, h, 0.5, "blok", Callable(), lod, 1 if s > 0.0 else 1, {"ust_kapali": true})
	if yikik:
		o.mal(U.MOLOZ)
		o.dort(Vector3(-1.5, 1.98, -1.8), Vector3(1.5, 1.98, -1.8), Vector3(1.5, 1.98, -4.0), Vector3(-1.5, 1.98, -4.0), Vector3.UP)
	o.mal(U.MERMER)
	var z1 := 0.0 if yikik else -4.0
	o.mal(U.MOLOZ)
	o.blok(Vector3(0, 7.20, (4.0 + z1) * 0.5), Vector3(2.96, 0.12, 4.0 - z1), 0.0, 63 - 4)
	# üst silmeden kalan bloklar: aralarından moloz çekirdek ve ot görünür
	var nz := int((4.0 - z1) / 0.82)
	for i in nz:
		for e: float in [-1.0, 1.0]:
			if (i * 3 + int(e) * 2 + 7) % 5 < 2:
				continue
			o.mal([U.KIREC_GRI, U.KIREC, U.MERMER][(i + int(e) + 1) % 3])
			o.blok(Vector3(e * 1.28, 7.36, z1 + (i + 0.5) * 0.82), Vector3(0.86, 0.36, 0.80), pah, 63 - 4)
	for s: float in [-1.0, 1.0]:
		if yikik and s < 0.0:
			continue
		o.blok(Vector3(0, 3.75, s * 2.9), Vector3(3.3, 0.3, 2.5), pah)


# ---------------------------------------------------------------- iki katlı revak
## Göz 3 m, derinlik 3,4 m: ön sütun ekseni z 0, arka duvar yüzü z −3,4; tur 0 tam, 1 üst katı yıkık, 2 yalnız alt sütun ve duvar kökü
static func revak(o: U.Orgu, lod: int, tur: int) -> void:
	var pah := 0.03 if lod == 0 else 0.0
	o.kir = 0.24
	# basamak ve döşeme
	o.mal(U.MERMER)
	o.blok(Vector3(1.5, 0.05, 0.35), Vector3(3.0, 0.42, 0.42), pah, 63 - 4 - 3)
	o.mal(U.DOSEME)
	o.dort(Vector3(-0.1, 0.24, 0.2), Vector3(3.1, 0.24, 0.2), Vector3(3.3, 0.24, -3.4), Vector3(-0.3, 0.24, -3.4), Vector3.UP)
	# arka duvar
	var H: float = [8.7, 6.1, 3.4][tur]
	var tepe := func(x: float, y: float) -> bool:
		var ust := H - (0.0 if tur == 0 else 0.9 * absf(sin(x * 1.9 + tur)))
		return y < ust and not (absf(x - 1.75) < 0.6 and y > 0.2 and (y < 2.2 or Vector2(x - 1.75, y - 2.2).length() < 0.65)) and not (absf(x - 1.75) < 0.42 and y > 5.6 and y < 7.1)
	o.duvar(Vector3(-0.25, -0.3, -3.65), Vector3.RIGHT, 3.5, H + 0.3, 0.5, "almasik", func(x: float, y: float) -> bool: return tepe.call(x, y - 0.3), lod, 3, {"uc_kapali": tur == 0, "birim": 0.25})
	# dükkân kapıları kapalı (tahta), üst pencereler boş
	o.mal(U.TAHTA, U.P_AHSAP, 0.1)
	o.ac = 0.7
	for i in (5 if lod == 0 else 1):
		var g := 1.3 / (5 if lod == 0 else 1)
		o.blok(Vector3(1.10 + (i + 0.5) * g, 1.45, -3.66), Vector3(g - (0.02 if lod == 0 else 0.0), 2.75, 0.07), 0.0, 63, Basis.IDENTITY, true)
	o.ac = 1.0
	# alt kat sütunu
	o.sutun(Vector3(0, 0.24, 0), 3.95 if tur < 2 else 2.9, 0.30, "tam" if tur < 2 else "kirik", U.MERMER, 0, 16, lod)
	if tur == 2:
		return
	o.mal(U.MERMER)
	o.blok(Vector3(1.5, 4.38, 0), Vector3(3.02, 0.38, 0.56), pah)
	o.blok(Vector3(1.5, 4.64, 0.03), Vector3(3.02, 0.14, 0.72), pah)
	# ara döşeme: hatıllar ve tahta
	o.mal(U.KIRIS)
	for i in (4 if lod == 0 else 0):
		o.blok(Vector3(0.38 + i * 0.75, 4.50, -1.7), Vector3(0.16, 0.2, 3.3), 0.0, 63 - 8)
	o.mal(U.TAHTA, U.P_AHSAP)
	o.blok(Vector3(1.5, 4.66, -1.75), Vector3(3.1, 0.08, 3.3), 0.0)
	if tur == 1:
		o.sutun(Vector3(0, 4.71, 0), 1.35, 0.24, "kirik", U.MERMER, 0, 14, lod)
		if lod == 0:
			for i in 6:
				var b := o.r.randf_range(0.2, 0.45)
				o.mal([U.MOLOZ, U.MERMER, U.TUGLA][i % 3])
				o.blok(Vector3(o.r.randf_range(0.3, 2.7), 4.70 + b * 0.2, o.r.randf_range(-3.0, -0.4)), Vector3(b, b * 0.55, b * 1.2), 0.03, 59, Basis(Vector3.UP, o.r.randf() * TAU))
		return
	# üst kat
	o.sutun(Vector3(0, 4.71, 0), 2.85, 0.24, "tam", U.MERMER, 0, 14, lod)
	o.mal(U.KIREC_ACIK)
	o.blok(Vector3(1.5, 5.13, 0), Vector3(2.55, 0.82, 0.12), pah, 63 - 3)
	o.blok(Vector3(1.5, 5.57, 0), Vector3(2.55, 0.10, 0.2), pah, 63 - 3)
	if lod == 0:
		for s: float in [-1.0, 1.0]:
			o.blok(Vector3(1.5, 5.13, s * 0.07), Vector3(1.9, 0.07, 0.03), 0.01, 63, Basis(Vector3.BACK, 0.29))
			o.blok(Vector3(1.5, 5.13, s * 0.07), Vector3(1.9, 0.07, 0.03), 0.01, 63, Basis(Vector3.BACK, -0.29))
	o.mal(U.MERMER)
	o.blok(Vector3(1.5, 7.74, 0), Vector3(3.02, 0.36, 0.46), pah)
	o.mal(U.KIRIS)
	for i in (4 if lod == 0 else 0):
		o.blok(Vector3(0.38 + i * 0.75, 8.22, -1.6), Vector3(0.13, 0.16, 4.3), 0.0, 63, Basis(Vector3.RIGHT, 0.16))
	o.mal(U.TAHTA, U.P_AHSAP)
	o.ac = 0.6
	o.dort(Vector3(-0.1, 8.95, -3.7), Vector3(3.1, 8.95, -3.7), Vector3(3.1, 8.22, 0.6), Vector3(-0.1, 8.22, 0.6), Vector3.DOWN)
	o.ac = 1.0
	o.kiremit(Vector3(-0.05, 8.24, 0.62), Vector3.RIGHT, Vector3(0, 0.76, -4.4), 3.1, lod)


static func _revak(kok: Node3D, X: Transform3D) -> void:
	var l: Array = [[], [], []]
	var a := 43.0
	var b := 32.6
	var r := RandomNumberGenerator.new()
	r.seed = 330
	var son_sutun: Array = []
	for yan: float in [-1.0, 1.0]:
		# batı yarısı: kuzey ve güney kapısından (|z| < 5,4) Mese ağzına doğru 3'er metre
		var f := asin(5.4 / b)
		var i := 0
		while f < deg_to_rad(74.0):
			var df := 3.0 / sqrt(pow(a * sin(f), 2.0) + pow(b * cos(f), 2.0))
			df = 3.0 / sqrt(pow(a * sin(f + df * 0.5), 2.0) + pow(b * cos(f + df * 0.5), 2.0))
			var p := Vector3(yan * a * cos(f), 0, -b * sin(f))
			var q := Vector3(yan * a * cos(f + df), 0, -b * sin(f + df))
			# x yerel: ön yüz merkeze baksın → B.z içe
			var bas := p
			var bit := q
			var bx := (bit - bas).normalized()
			var bz := bx.cross(Vector3.UP)
			if bz.dot(-bas) < 0.0:
				var t := bas
				bas = bit
				bit = t
				bx = -bx
				bz = -bz
			var B := Basis(bx, Vector3.UP, bz)
			var T := X * Transform3D(B, bas)
			var ok := U.bos(T.origin, T.basis, 0.0, 3.0, -3.9, -0.4, false, 0.3) or _forumda(T)
			if ok:
				var tur := 0
				var s := r.randf()
				if i >= 9 or s > 0.86:
					tur = 2 if (i > 11 or s > 0.93) else 1
				elif i >= 7 or s > 0.74:
					tur = 1
				l[tur].append([T, r.randf_range(0.35, 0.65)])
				var kt: Array = [[Vector3(1.5, 2.0, -3.65), Vector3(3.3, 5.2, 0.55)]]
				if not _kutukte(bas):
					kt.append([Vector3(0, 2.0, 0), Vector3(0.7, 4.4, 0.7)])
				if tur < 2:
					kt.append([Vector3(1.5, 4.55, -1.6), Vector3(3.1, 0.35, 3.9)])
				U.govde(kok, "konst_revak_%d_%d" % [int(yan), i], T, kt)
			f += df
			i += 1
	for t in 3:
		U.cogalt(kok, U.aglar("konst_revak%d" % t, func(o: U.Orgu, lod: int) -> void: revak(o, lod, t)), l[t], [40.0], 48.0, true, "Revak")


static func _kutukte(p: Vector3) -> bool:
	for a: Array in KUTUK:
		if Vector2(p.x - a[0], p.z - a[1]).length() < 1.3:
			return true
	return false


## Forumun kendi kapladığı alan (hücre 3): ev ve sokak yoksa kurulur
static func _forumda(T: Transform3D) -> bool:
	var sk := IstSehir.sokak
	for q: Vector2 in [Vector2(0, 0), Vector2(3, 0), Vector2(0, -3.9), Vector2(3, -3.9), Vector2(1.5, -2)]:
		var w := T * Vector3(q.x, 0, q.y)
		if not sk.cell(w.x, w.z) in [0, 2, 3, 5] or U._evde(sk, w.x, w.z, 0.2):
			return false
	return true


## Sütunun çevresindeki satıcılar: mumcu, kürkçü, kumaşçı (Mese koridoru |x| < 8 açık kalır)
static func _tezgahlar(kok: Node3D, X: Transform3D, kit: Array) -> void:
	var i := 0
	for a: Array in [[10.5, 9.0, 200.0, "carsi_tezgah20_c", "carsi_tente24_b"], [11.5, -7.5, 330.0, "carsi_tezgah20_d", "carsi_tente24_a"], [-11.0, 8.5, 150.0, "carsi_tezgah20_d", "carsi_tente24_a"],
			[-12.0, -5.0, 20.0, "carsi_tezgah20_a", "carsi_tente24_b"]]:
		var kb := [[Vector3(0, 0.55, 0.4), Vector3(2.0, 1.1, 0.8)], [Vector3(-1.15, 1.2, 1.35), Vector3(0.14, 2.4, 0.14)], [Vector3(1.15, 1.2, 1.35), Vector3(0.14, 2.4, 0.14)]]
		var yer := U.oynat(X, a[0], a[1], a[2], kb)
		var T := X * Transform3D(Basis(Vector3.UP, deg_to_rad(a[2])), Vector3(yer.x, 0.17, yer.y))
		kit.append([a[3], T, 0, 0.5])
		kit.append([a[4], T, 0, 0.4 + 0.1 * i])
		kit.append([["esya_sepet_a", "esya_cuval_c"][i % 2], T * Transform3D(Basis.IDENTITY, Vector3(1.35, 0, 0.3)), 0, 0.5])
		U.govde(kok, "konst_tezgah_%d" % i, T, kb)
		i += 1
