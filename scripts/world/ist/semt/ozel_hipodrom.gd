extends RefCounted
## SEMT özel kurucu (yazan S1, yardımcı D): Hipodrom, 1453'te uzun boş çayır. hipodrom.gd'nin (k 0,45) kutuları aynen giydirilir:
## taş sıraları, yıkık arka duvar, carceres, spina, kathisma. Çarpışma, tünek ve tırmanma yerinde durur.
## Sfendon S3'ün: onun kaydı (hipodrom_sfendon) varsa burada çizilmez, yoksa aynı modüllerle sade çizilir.
## Üç sütun kitin kendi parçalarıdır; eski dışbükey gövdeye ölçeklenir (dikili taş y 0,93, yılanlı 0,9, örme 0,92).

const SEMT := "Hipodrom"
const PARCA := ["dikili_tas", "yilanli_sutun", "orme_dikili", "ot_a_a", "ot_b_a", "ot_c_a", "ot_d_a", "ot_kuru_a", "papatya_a", "gelincik_a", "cali_b", "kapari_a", "incir_b", "sur_dibi_a"]
const GIZLE := ["hipodrom"]

const U := preload("res://scripts/world/ist/semt/ozel_mese.gd")
const Dizici := preload("res://scripts/world/ist/semt/semt_kur.gd")

## [yan, z ortası, boy, kalan sıra, arka duvar yüksekliği]
const SIRA := [[-1, -83.064, 14.771, 4, 2.8], [-1, -67.901, 15.555, 2, 2.8], [-1, -53.753, 12.742, 6, 3.572], [-1, -37.156, 20.452, 6, 3.439], [-1, -14.459, 24.942, 3, 2.8],
	[-1, 5.102, 14.18, 12, 6.4], [-1, 21.36, 18.336, 12, 6.4], [-1, 43.09, 25.126, 8, 4.296], [-1, 61.202, 11.097, 6, 3.285], [1, -79.141, 22.617, 4, 2.8], [1, -61.283, 13.099, 4, 2.8],
	[1, -44.978, 19.511, 7, 3.636], [1, -26.024, 18.396, 4, 2.8], [1, -9.103, 15.445, 7, 3.736], [1, 5.838, 14.438, 12, 6.4], [1, 20.44, 14.764, 12, 6.4], [1, 38.768, 21.891, 4, 2.8],
	[1, 58.232, 17.037, 5, 2.874]]
const HAYVAN := [["at", 0.539, -26.076, -144.5], ["koyun", 0.671, -72.062, 28.0], ["koyun", -1.189, 53.369, -56.6], ["at", 9.579, -74.962, 124.5], ["koyun", 12.556, -25.786, -156.8],
	["koyun", 10.347, -12.048, 142.7], ["at", -9.297, 44.996, -148.3], ["koyun", -1.183, -12.376, 131.7], ["koyun", 7.576, -60.051, 52.3], ["at", -2.747, -23.717, 74.3], ["koyun", 2.143, 54.091, -154.5],
	["koyun", 3.121, 17.274, -111.2], ["at", -6.847, -6.274, 132.5], ["koyun", 0.28, 47.216, 76.6], ["koyun", 10.066, -57.255, -158.7], ["at", 10.029, 37.478, 92.6], ["koyun", 5.418, 44.196, 62.2],
	["koyun", -1.956, -10.67, 178.8]]
const A := 16.2
const SF_Z := 66.75


static func kur(kok: Node3D, _bolum: String) -> void:
	var X := U.eser_xf("hipodrom")
	var kit: Array = []
	_tribun(kok, X)
	_carceres(kok, X)
	_spina(kok, X, kit)
	_kathisma(kok, X)
	_cayir(kok, X, kit)
	var i := 0
	for h: Array in HAYVAN:
		U.hayvan(kok, X * Transform3D(Basis(Vector3.UP, deg_to_rad(h[3])), Vector3(h[1], 0.06, h[2])), h[0], Color("8a6a4a") if h[0] == "at" else Color("ece4d2"), "otla" if i % 2 == 0 else "dur")
		i += 1
	U.koy(kok, SEMT, kit)


static func _s3_var() -> bool:
	for r: Dictionary in Dizici.kayitlar():
		if String(r.get("parca", "")) == "hipodrom_sfendon" and U.Bayrak.acik(String(r["semt"])):
			return true
	for o: Dictionary in Dizici.ozeller():
		if "hipodrom_sfendon" in o["parca"] and U.Bayrak.acik(String(o["semt"])):
			return true
	return false


# ---------------------------------------------------------------- tribün
## Tek sıra, 3,6 m: ön yüz z 0, sıra −z'ye 0,9, üst y 0,4. tur 0–1 oturma taşları yerinde; 2 taşı sökülmüş, moloz çekirdek; 3 yarısı sökülmüş
static func koltuk(o: U.Orgu, lod: int, tur: int) -> void:
	o.kir = 0.22
	if lod > 0:
		o.mal(U.KIREC if tur != 2 else U.MOLOZ)
		o.dort(Vector3(0, 0, 0), Vector3(3.6, 0, 0), Vector3(3.6, 0.4, 0), Vector3(0, 0.4, 0), Vector3.BACK)
		o.dort(Vector3(0, 0.4, 0), Vector3(3.6, 0.4, 0), Vector3(3.6, 0.4, -0.95), Vector3(0, 0.4, -0.95), Vector3.UP)
		return
	var x := 0.0
	while x < 3.55:
		var w := o.r.randf_range(0.85, 1.5)
		w = 3.6 - x if 3.6 - x - w < 0.6 else w
		if tur < 2 or (tur == 3 and x > 1.7):
			o.mal([U.MERMER, U.KIREC_ACIK, U.KIREC, U.KIREC_GRI][o.r.randi() % 4])
			o.blok(Vector3(x + w * 0.5, 0.29 + o.r.randf_range(-0.02, 0.0), -0.44 + o.r.randf_range(-0.03, 0.03)), Vector3(w - 0.018, 0.23, 0.98), 0.04, 63 - 4)
			o.mal([U.KIREC, U.KIREC_GRI][o.r.randi() % 2])
			o.blok(Vector3(x + w * 0.5, 0.09, -0.40), Vector3(w - 0.018, 0.19, 0.76), 0.03, 32 + 1 + 2)
		else:
			o.mal(U.MOLOZ)
			var y0 := 0.27 + o.r.randf_range(-0.05, 0.05)
			o.dort(Vector3(x, 0, -0.10), Vector3(x + w, 0, -0.10), Vector3(x + w, y0, -0.16), Vector3(x, y0, -0.16))
			o.mal(U.TOPRAK if o.r.randf() < 0.5 else U.MOLOZ)
			o.dort(Vector3(x, y0, -0.16), Vector3(x + w, y0, -0.16), Vector3(x + w, 0.33, -0.95), Vector3(x, 0.33, -0.95))
			for q in 3:
				var b := o.r.randf_range(0.14, 0.36)
				o.mal([U.MOLOZ, U.KIREC, U.TUGLA][o.r.randi() % 3])
				o.blok(Vector3(x + o.r.randf() * w, y0 + b * 0.12, o.r.randf_range(-0.8, -0.2)), Vector3(b, b * 0.5, b * 1.1), 0.03, 59, Basis(Vector3.UP, o.r.randf() * TAU))
		x += w


## Kalan son sıranın arkası: moloz örgü, 3,6 m × 1 m (y ile ölçeklenir); yüz +z
static func sirt(o: U.Orgu, lod: int) -> void:
	o.duvar(Vector3(0, 0, -0.2), Vector3.RIGHT, 3.6, 1.0, 0.4, "moloz", Callable(), lod, 1, {"uc_kapali": true})


## Dış duvar gözü 4,2 m × 2,8 m, 3 m kalın: dış yüz +z (z 0), örülmüş kör kemer; iç yüz −z; üstü ot tutmuş
static func duvar1(o: U.Orgu, lod: int) -> void:
	_kemerli(o, lod, 4.2, 0.0, 2.8, 1.15, 1.0)
	_ust_ic(o, lod, 4.2, 2.8)


## İki katlı dış duvar gözü 4,2 m × 6,4 m
static func duvar2(o: U.Orgu, lod: int) -> void:
	_kemerli(o, lod, 4.2, 0.0, 3.5, 1.30, 1.45)
	o.mal(U.KIREC_ACIK)
	o.blok(Vector3(2.1, 3.42, -0.05), Vector3(4.2, 0.16, 0.34), 0.03 if lod == 0 else 0.0, 63 - 3)
	_kemerli(o, lod, 4.2, 3.5, 2.9, 1.05, 1.05)
	_ust_ic(o, lod, 4.2, 6.4)


static func _kemerli(o: U.Orgu, lod: int, w: float, y0: float, h: float, ri: float, uz: float) -> void:
	var c := w * 0.5
	var acik := func(x: float, y: float) -> bool:
		if y < uz:
			return absf(x - c) < ri
		return Vector2(x - c, y - uz).length() < ri + 0.1
	o.duvar(Vector3(0, y0, -0.25), Vector3.RIGHT, w, h, 0.5, "almasik", func(x: float, y: float) -> bool: return not acik.call(x, y), lod, 1, {"uc_kapali": true, "ust_kapali": true, "birim": 0.21})
	# örgüyle doldurulmuş göz, 13 cm içeride
	o.duvar(Vector3(c - ri - 0.25, y0, -0.38), Vector3.RIGHT, ri * 2.0 + 0.5, uz + ri + 0.2, 0.5, "moloz", Callable(), lod, 1, {"uc_kapali": true, "ust_kapali": true})
	if lod == 0:
		o.mal(U.TUGLA)
		o.kemer(Vector3(c, y0 + uz, -0.16), Vector3.RIGHT, Vector3.BACK, ri, 0.36, 0.36, 19)


static func _ust_ic(o: U.Orgu, lod: int, w: float, h: float) -> void:
	o.duvar(Vector3(w, 0, -2.75), Vector3.LEFT, w, h, 0.5, "moloz", Callable(), lod, 1, {"uc_kapali": true, "ust_kapali": true, "birim": 0.6})
	o.mal(U.MOLOZ)
	o.dort(Vector3(0, h - 0.03, 0), Vector3(w, h - 0.03, 0), Vector3(w, h - 0.03, -3.0), Vector3(0, h - 0.03, -3.0), Vector3.UP)
	for s: float in [0.0, 1.0]:
		o.mal(U.MOLOZ)
		if s == 0.0:
			o.dort(Vector3(0, 0, -3.0), Vector3(0, 0, 0), Vector3(0, h, 0), Vector3(0, h, -3.0), Vector3.LEFT)
		else:
			o.dort(Vector3(w, 0, 0), Vector3(w, 0, -3.0), Vector3(w, h, -3.0), Vector3(w, h, 0), Vector3.RIGHT)
	if lod > 0:
		return
	for i in 16:
		var b := o.r.randf_range(0.2, 0.5)
		o.mal([U.MOLOZ, U.KIREC, U.TUGLA, U.KIREC_ACIK, U.TOPRAK][o.r.randi() % 5])
		o.blok(Vector3(o.r.randf_range(0.2, w - 0.2), h - 0.03 + b * 0.10, -o.r.randf_range(0.2, 2.8)), Vector3(b, b * 0.5, b * o.r.randf_range(0.7, 1.5)), 0.035, 59, Basis(Vector3.UP, o.r.randf() * TAU))
	var x := 0.0
	while x < w - 0.05:
		var g := minf(o.r.randf_range(0.5, 1.1), w - x)
		if o.r.randf() < 0.7:
			o.mal([U.KIREC, U.KIREC_ACIK][o.r.randi() % 2])
			o.blok(Vector3(x + g * 0.5, h - 0.07, -0.22), Vector3(g - 0.02, 0.2, 0.55), 0.035, 63 - 4)
		x += g


static func _tribun(kok: Node3D, X: Transform3D) -> void:
	var kt: Array = [[], [], [], []]
	var st: Array = []
	var d1: Array = []
	var d2: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = 330
	var parca: Array = []              # [taban dönüşümü (x sıra boyunca, z pist yönü, kök ilk sıranın önü), boy, sıra, duvar h, dış yüz]
	for a: Array in SIRA:
		var s := float(a[0])
		var B := Basis(Vector3(0, 0, s), Vector3.UP, Vector3(-s, 0, 0))
		parca.append([Transform3D(B, Vector3(s * A, 0, a[1] - s * a[2] * 0.5)), a[2], a[3], a[4]])
	var L: float
	for p: Array in parca:
		var T: Transform3D = X * (p[0] as Transform3D)
		L = p[1]
		var n := maxi(1, roundi(L / 3.6))
		var g := L / n
		for i in int(p[2]):
			for j in n:
				# sökülmüş taşlar öbek öbek: üst sıralar ve yıkığa yakın uçlar daha çok
				var q := U.obek((p[0] as Transform3D).origin.z + j * g, i * 0.9 + (p[0] as Transform3D).origin.x, 5.0)
				var esik := 0.46 + 0.12 * (float(i) / 12.0)
				var tur := (r.randi() % 2) if q > esik else (3 if q > esik - 0.10 else 2)
				kt[tur].append([T * Transform3D(Basis.from_scale(Vector3(g / 3.6, 1, 1)), Vector3(j * g, i * 0.4, -i * 0.9)), r.randf_range(0.3, 0.7)])
		if int(p[2]) < 12:
			for j in n:
				st.append([T * Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD) * Basis.from_scale(Vector3(g / 3.6, int(p[2]) * 0.4 - 0.03, 1)), Vector3((j + 1) * g, 0, -int(p[2]) * 0.9)), 0.5])
		var nd := maxi(1, roundi(L / 4.2))
		var gd := L / nd
		var h := float(p[3])
		for j in nd:
			var iki := h > 4.0
			(d2 if iki else d1).append([T * Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD) * Basis.from_scale(Vector3(gd / 4.2, h / (6.4 if iki else 2.8), 1)), Vector3((j + 1) * gd, 0, -13.8)), r.randf_range(0.35, 0.65)])
	if not _s3_var():
		for s in 14:
			var m := (s + 0.5) / 14.0 * PI
			var e := Vector3(cos(m), 0, sin(m))
			var B := Basis(Vector3.UP.cross(-e), Vector3.UP, -e)
			for i in 12:
				var ch := 2.0 * (A + (i + 1) * 0.9) * tan(PI / 28.0) + 0.05
				var o := Vector3(0, i * 0.4, SF_Z) + e * (A + i * 0.9) - B.x * ch * 0.5
				var tur := r.randi() % 2 if r.randf() < 0.6 else 2 + r.randi() % 2
				kt[tur].append([X * Transform3D(B * Basis.from_scale(Vector3(ch / 3.6, 1, 1)), o), r.randf_range(0.3, 0.7)])
			var ch2 := 6.84
			var B2 := Basis(Vector3.UP.cross(e), Vector3.UP, e)
			for j in 2:
				d2.append([X * Transform3D(B2 * Basis.from_scale(Vector3(ch2 / 8.4, 1, 1)), Vector3(0, 0, SF_Z) + e * 30.0 + B2.x * ch2 * (j * 0.5 - 0.5)), r.randf_range(0.35, 0.65)])
	for t in 4:
		U.cogalt(kok, U.aglar("koltuk%d" % t, func(o: U.Orgu, lod: int) -> void: koltuk(o, lod, t)), kt[t], [30.0], 40.0, t == 0, "Koltuk")
	U.cogalt(kok, U.aglar("koltuk_sirt", sirt), st, [30.0], 60.0, false, "Sirt")
	U.cogalt(kok, U.aglar("hipo_duvar1", duvar1), d1, [38.0], 48.0, true, "Duvar")
	U.cogalt(kok, U.aglar("hipo_duvar2", duvar2), d2, [38.0], 48.0, true, "Duvar")
	# batı dış merdiveni: 17 basamak, 0,6 × 0,4, en 2,4; doğuya, duvara tırmanır
	U.tek(kok, U.aglar("hipo_merdiven", func(o: U.Orgu, lod: int) -> void: U.merdiven(o, lod, 17, 0.4, 0.6, 2.4)), X * Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-40.2, 0, -23.22)), [40.0], true, "Merdiven")


# ---------------------------------------------------------------- carceres
## Başlangıç kapısı gözü 2,7 m × 7,05 m: ayak, örülmüş kemerli kapı, silme; yüz +z
static func kapi_goz(o: U.Orgu, lod: int) -> void:
	var c := 1.35
	var acik := func(x: float, y: float) -> bool: return absf(x - c) < 0.85 and (y < 2.7 or Vector2(x - c, y - 2.7).length() < 0.92)
	o.duvar(Vector3(0, 0, -0.25), Vector3.RIGHT, 2.7, 7.0, 0.5, "almasik", func(x: float, y: float) -> bool: return not acik.call(x, y), lod, 1, {"uc_kapali": true, "ust_kapali": true, "birim": 0.18})
	o.duvar(Vector3(c - 1.1, 0, -0.39), Vector3.RIGHT, 2.2, 3.8, 0.5, "moloz", Callable(), lod, 1, {"uc_kapali": true, "ust_kapali": true})
	o.mal(U.KIREC_ACIK)
	if lod == 0:
		o.kemer(Vector3(c, 2.7, -0.15), Vector3.RIGHT, Vector3.BACK, 0.85, 0.34, 0.36, 9)
	o.blok(Vector3(0, 2.1, 0.03), Vector3(0.52, 4.2, 0.22), 0.03 if lod == 0 else 0.0, 63 - 4 - 16)
	o.blok(Vector3(c, 4.3, 0.04), Vector3(2.7, 0.24, 0.26), 0.04 if lod == 0 else 0.0, 63 - 3 - 16)
	o.blok(Vector3(c, 6.92, 0.06), Vector3(2.7, 0.26, 0.40), 0.05 if lod == 0 else 0.0, 63 - 3 - 16)


## Kulenin carceres üstünde kalan katının bir yüzü (kule 10 × 6 × 10; dört yüz çoğaltılır): iki göz pencere, silme, mazgal
static func kule(o: U.Orgu, lod: int) -> void:
	var dolu := func(x: float, y: float) -> bool: return not (absf(absf(x - 5.0) - 2.0) < 0.55 and y > 2.2 and (y < 3.9 or Vector2(absf(x - 5.0) - 2.0, y - 3.9).length() < 0.6))
	o.duvar(Vector3(-5.0, 0, 4.75), Vector3.RIGHT, 10.0, 6.0, 0.5, "almasik", dolu, lod, 1, {"uc_kapali": true, "ust_kapali": true, "birim": 0.27})
	o.mal(U.KIREC_ACIK, U.P_KARANLIK)
	o.dort(Vector3(-3.4, 1.9, 4.62), Vector3(3.4, 1.9, 4.62), Vector3(3.4, 4.8, 4.62), Vector3(-3.4, 4.8, 4.62), Vector3.BACK)
	if lod == 0:
		o.mal(U.TUGLA)
		for x: float in [-2.0, 2.0]:
			o.kemer(Vector3(x, 3.9, 4.86), Vector3.RIGHT, Vector3.BACK, 0.55, 0.30, 0.32, 11)
	o.mal(U.KIREC)
	o.blok(Vector3(0, 6.05, 4.95), Vector3(10.5, 0.24, 0.62), 0.04 if lod == 0 else 0.0)
	for i in 3:                            # biri düşmüş dendanlar
		o.blok(Vector3([-3.75, -1.25, 3.75][i], 6.45, 4.8), Vector3(1.2, 0.6, 0.5), 0.03 if lod == 0 else 0.0, 59)
	o.mal(U.MOLOZ)
	o.uc(Vector3(-5, 6.0, 5), Vector3(5, 6.0, 5), Vector3(0, 6.02, 0))


static func _carceres(kok: Node3D, X: Transform3D) -> void:
	var kg: Array = []
	var dv: Array = []
	for i in 12:
		kg.append([X * Transform3D(Basis.IDENTITY, Vector3(-16.2 + i * 2.7, 0, -84.75)), 0.4 + 0.02 * (i % 7)])
	var o6 := 7.05 / 6.4
	# ön yüzün kalan iki parçası, arka yüz, iki yan
	for s: float in [-1.0, 1.0]:
		for j in 3:
			dv.append([X * Transform3D(Basis.from_scale(Vector3(4.6 / 4.2, o6, 0.4)), Vector3((16.2 + j * 4.6) if s > 0.0 else (-30.0 + j * 4.6), 0, -84.75)), 0.5])
			dv.append([X * Transform3D(Basis(Vector3(0, 0, -s), Vector3.UP, Vector3(s, 0, 0)) * Basis.from_scale(Vector3(4.0 / 4.2, o6, 0.4)), Vector3(s * 30.0, 0, (-84.75 - j * 4.0) if s > 0.0 else (-96.75 + j * 4.0))), 0.5])
	for j in 14:
		dv.append([X * Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD) * Basis.from_scale(Vector3(60.0 / 14.0 / 4.2, o6, 0.4)), Vector3(30.0 - j * 60.0 / 14.0, 0, -96.75)), 0.5])
	U.cogalt(kok, U.aglar("hipo_kapi", kapi_goz), kg, [40.0], 48.0, true, "Kapi")
	U.cogalt(kok, U.aglar("hipo_duvar2", duvar2), dv, [38.0], 48.0, true, "Duvar")
	var ky: Array = []
	for i in 8:
		ky.append([X * Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3(-24.0 if i < 4 else 24.0, 7.05, -90.75)), 0.45 + 0.02 * i])
	U.cogalt(kok, U.aglar("hipo_kule", kule), ky, [45.0], 30.0, true, "Kule")
	U.cim(kok, X, Rect2(-29.9, -96.6, 59.8, 11.7), 1.5, func(x: float, z: float) -> float: return 7.06 + 0.02 * U.obek(x, z, 3.0), _renk)


# ---------------------------------------------------------------- spina
## Spina gözü 3,72 m: yarım metrelik alt basamak (en 7,6), 1 m'lik kaldırım (en 6), içi toprak ve ot
static func spina(o: U.Orgu, lod: int) -> void:
	var b := 3.722
	o.kir = 0.28
	for s: float in [-1.0, 1.0]:
		var x := 0.0
		if lod > 0:
			o.mal(U.KIREC)
			o.blok(Vector3(s * 3.4, 0.25, b * 0.5), Vector3(0.8, 0.5, b), 0.0, 3 + 8)
			o.blok(Vector3(s * 2.6, 0.75, b * 0.5), Vector3(0.8, 0.5, b), 0.0, 3 + 8)
			continue
		while x < b - 0.05:
			var w := o.r.randf_range(0.9, 1.6)
			w = b - x if b - x - w < 0.6 else w
			o.mal([U.KIREC, U.KIREC_ACIK, U.KIREC_GRI][o.r.randi() % 3])
			o.blok(Vector3(s * 3.38, 0.24, x + w * 0.5), Vector3(0.84, 0.5, w - 0.015), 0.035, 63 - 4)
			o.mal([U.MERMER, U.KIREC_ACIK, U.MERMER][o.r.randi() % 3])
			o.blok(Vector3(s * 2.62, 0.74, b - x - w * 0.5), Vector3(0.78, 0.52, w - 0.015), 0.04, 63 - 4)
			x += w
	o.mal(U.TOPRAK)
	o.dort(Vector3(-2.3, 0.965, b), Vector3(2.3, 0.965, b), Vector3(2.3, 0.965, 0), Vector3(-2.3, 0.965, 0), Vector3.UP)


static func _spina(kok: Node3D, X: Transform3D, kit: Array) -> void:
	var sp: Array = []
	for i in 30:
		sp.append([X * Transform3D(Basis.IDENTITY, Vector3(0, 0, -50.31 + i * 3.722)), 0.35 + 0.05 * (i % 6)])
	U.cogalt(kok, U.aglar("hipo_spina", spina), sp, [32.0], 40.0, false, "Spina")
	U.cogalt(kok, U.aglar("hipo_spina_uc", func(o: U.Orgu, lod: int) -> void:
		for q: Array in [[7.6, 0.5, 0.0], [6.0, 1.0, -1.6]]:
			var n := 5
			for i in n:
				o.mal([U.KIREC, U.KIREC_ACIK, U.KIREC_GRI][i % 3])
				o.blok(Vector3((i + 0.5 - n * 0.5) * float(q[0]) / n, float(q[1]) - 0.25, float(q[2]) - 0.8), Vector3(float(q[0]) / n - 0.012, 0.5, 1.6), 0.035 if lod == 0 else 0.0, 63 - 4)),
		[[X * Transform3D(Basis.IDENTITY, Vector3(0, 0, 62.95)), 0.5], [X * Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -51.91)), 0.5]], [32.0], 30.0, false, "Spina")
	kit.append(["dikili_tas", X * Transform3D(Basis.from_scale(Vector3(0.70, 0.93, 0.70)), Vector3(0, 0.56, -30.96)), 0, 0.5])
	kit.append(["yilanli_sutun", X * Transform3D(Basis.from_scale(Vector3(0.62, 0.90, 0.62)), Vector3(0, 0.70, -3.87)), 0, 0.5])
	kit.append(["orme_dikili", X * Transform3D(Basis.from_scale(Vector3(1.08, 0.92, 1.08)), Vector3(0, 0.05, 30.96)), 0, 0.5])
	# iki uçta meta kaidesi ve direği, iki devşirme sütun
	var mt: Array = []
	for z: float in [-49.11, 60.15]:
		mt.append([X * Transform3D(Basis.IDENTITY, Vector3(0, 0.96, z)), 0.5])
	U.cogalt(kok, U.aglar("hipo_meta", func(o: U.Orgu, lod: int) -> void:
		o.mal(U.MERMER)
		o.blok(Vector3(0, 0.15, 0), Vector3(2.24, 0.3, 2.24), 0.04 if lod == 0 else 0.0, 59)
		o.blok(Vector3(0, 0.8, 0), Vector3(1.9, 1.02, 1.9), 0.03 if lod == 0 else 0.0, 59)
		o.blok(Vector3(0, 1.42, 0), Vector3(2.2, 0.24, 2.2), 0.05 if lod == 0 else 0.0)
		o.donel(Vector3(0, 1.5, 0), PackedVector2Array([Vector2(0.50, 0.0), Vector2(0.46, 0.2), Vector2(0.36, 0.3), Vector2(0.33, 1.6), Vector2(0.24, 2.7), Vector2(0.12, 3.02)]), 14 if lod == 0 else 8)), mt, [36.0, 200.0], 30.0, true, "Meta")
	for q: Array in [[-17.415, 3.44], [13.545, 3.63]]:
		U.tek(kok, U.aglar("hipo_sutun%d" % int(q[1] * 100.0), func(o: U.Orgu, lod: int) -> void: o.sutun(Vector3.ZERO, q[1], 0.47, "kirik", U.MERMER, 0, 18, lod)), X * Transform3D(Basis.IDENTITY, Vector3(0, 1.0, q[0])), [36.0, 160.0], true, "Sutun")


# ---------------------------------------------------------------- kathisma
## Loca kütlesi gözü 4 m × 9,8 m: altta büyük kör kemer, üstte pencere; yüz +z
static func loca(o: U.Orgu, lod: int) -> void:
	var acik := func(x: float, y: float) -> bool:
		if y < 5.2:
			return absf(x - 2.0) < 1.35 and (y < 3.2 or Vector2(x - 2.0, y - 3.2).length() < 1.45)
		return absf(x - 2.0) < 0.62 and y > 6.1 and (y < 7.5 or Vector2(x - 2.0, y - 7.5).length() < 0.68)
	o.duvar(Vector3(0, 0, -0.25), Vector3.RIGHT, 4.0, 9.8, 0.5, "almasik", func(x: float, y: float) -> bool: return not acik.call(x, y), lod, 1, {"uc_kapali": true, "ust_kapali": true, "birim": 0.2})
	o.duvar(Vector3(0.4, 0, -0.39), Vector3.RIGHT, 3.2, 4.8, 0.5, "moloz", Callable(), lod, 1, {"uc_kapali": true, "ust_kapali": true})
	o.mal(U.KIREC_ACIK, U.P_KARANLIK)
	o.dort(Vector3(1.0, 5.9, -0.15), Vector3(3.0, 5.9, -0.15), Vector3(3.0, 8.4, -0.15), Vector3(1.0, 8.4, -0.15), Vector3.BACK)
	if lod == 0:
		o.mal(U.TUGLA)
		o.kemer(Vector3(2, 3.2, -0.14), Vector3.RIGHT, Vector3.BACK, 1.35, 0.42, 0.36, 21)
		o.kemer(Vector3(2, 7.5, -0.14), Vector3.RIGHT, Vector3.BACK, 0.62, 0.30, 0.34, 13)
	o.mal(U.KIREC_ACIK)
	o.blok(Vector3(2, 5.4, 0.02), Vector3(4.0, 0.2, 0.3), 0.04 if lod == 0 else 0.0, 63 - 3 - 16)
	o.blok(Vector3(2, 9.7, 0.05), Vector3(4.0, 0.26, 0.42), 0.05 if lod == 0 else 0.0, 63 - 3 - 16)


static func _kathisma(kok: Node3D, X: Transform3D) -> void:
	var l: Array = []
	for i in 6:
		l.append([X * Transform3D(Basis(Vector3(0, 0, -1), Vector3.UP, Vector3(1, 0, 0)), Vector3(42.0, 0, 19.74 - i * 4.0)), 0.5])
		l.append([X * Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3(28.0, 0, -4.26 + i * 4.0)), 0.45])
	for i in 4:
		var B := Basis.from_scale(Vector3(3.5 / 4.0, 1, 1))
		l.append([X * Transform3D(B, Vector3(28.0 + i * 3.5, 0, 19.74)), 0.55])
		l.append([X * Transform3D(Basis(Vector3.LEFT, Vector3.UP, Vector3.FORWARD) * B, Vector3(42.0 - i * 3.5, 0, -4.26)), 0.5])
	U.cogalt(kok, U.aglar("hipo_loca", loca), l, [38.0], 48.0, true, "Loca")
	U.tek(kok, U.aglar("hipo_loca_dam", func(o: U.Orgu, _lod: int) -> void:
		o.mal(U.MOLOZ)
		o.dort(Vector3(-7, 0, 12), Vector3(7, 0, 12), Vector3(7, 0, -12), Vector3(-7, 0, -12), Vector3.UP), 1), X * Transform3D(Basis.IDENTITY, Vector3(35.0, 9.8, 7.74)), [], false, "Dam")
	# yarı yıkık kasnak: on iki kenar, pencere aralı payeler
	var ks: Array = [[], []]
	for i in 12:
		var a := TAU * i / 12.0
		var h := 3.0 if i < 8 else (1.7 if i % 2 else 2.4)
		ks[0 if i < 8 else 1].append([X * Transform3D(Basis(Vector3.UP, -a + PI * 0.5) * Basis.from_scale(Vector3(1, 1.0 if i < 8 else h / 2.0, 1)), Vector3(35.0, 9.8, 7.74) + Vector3(cos(a), 0, sin(a)) * 3.45), 0.42 + 0.03 * (i % 6)])
	for t in 2:
		U.cogalt(kok, U.aglar("hipo_kasnak%d" % t, func(o: U.Orgu, lod: int) -> void:
			o.duvar(Vector3(-0.98, 0, 0), Vector3.RIGHT, 1.96, 3.0 if t == 0 else 2.0, 0.5, "tugla", func(x: float, y: float) -> bool: return absf(x - 0.98) > 0.34 or y < 0.7 or y > 2.3, lod, 3, {"birim": 0.28})), ks[t], [45.0], 30.0, true, "Kasnak")
	U.tek(kok, U.aglar("hipo_loca_merdiven", func(o: U.Orgu, lod: int) -> void: U.merdiven(o, lod, 24, 0.4, 0.6, 3.0)), X * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(56.4, 0, 15.74)), [40.0], true, "Merdiven")


# ---------------------------------------------------------------- çayır
## Pist çayırı: iki uzun patika (biri pist kıvrımını izler), geçiş patikası, basılmış alan
static func _patika(x: float, z: float) -> float:
	var d := absf(absf(x) - 9.2 - 1.6 * sin(z * 0.06) - 0.5 * sin(z * 0.19))
	d = minf(d, absf(z - 20.0 - x * 0.55 - 1.2 * sin(x * 0.3)) * 0.88)
	d = minf(d, absf(z + 42.0 + x * 0.35) * 0.94)
	return clampf(1.35 - d * 0.9 + 0.3 * sin(x * 1.7) * sin(z * 1.3), 0.0, 1.0)


static func _renk(x: float, z: float) -> Color:
	var o := U.obek(x, z, 9.0)
	var c := U.C_OT.lerp(U.C_KURU, smoothstep(0.45, 0.85, o))
	c = c.lerp(U.C_TOPRAK, maxf(smoothstep(0.80, 1.0, U.obek(x, z, 5.0, 3.0)) * 0.7, _patika(x, z)))
	return c


static func _cayir(kok: Node3D, X: Transform3D, kit: Array) -> void:
	var yk := func(x: float, z: float) -> float: return 0.072 + 0.012 * U.obek(x, z, 2.5)
	var ic := func(x: float, z: float) -> bool: return absf(x) > 3.6 or z < -52.0 or z > 63.0
	U.cim(kok, X, Rect2(-A, -84.7, A * 2.0, SF_Z + 84.7), 1.8, yk, _renk, ic)
	U.cim(kok, X, Rect2(-A, SF_Z, A * 2.0, A), 1.62, yk, _renk, func(x: float, z: float) -> bool: return Vector2(x, z - SF_Z).length() < A + 0.6)
	# arka duvarla sıraların arasındaki ot tutmuş moloz şeridi
	var ot := [["ot_a_a", 5.0], ["ot_b_a", 4.0], ["ot_c_a", 3.0], ["ot_d_a", 1.6], ["ot_kuru_a", 2.5], ["papatya_a", 2.6], ["gelincik_a", 0.5]]
	U.serp(kit, X, Rect2(-A, -84.0, A * 2.0, 164.0), 1500, 41, ot, func(_x: float, _z: float) -> float: return 0.06, func(x: float, z: float) -> float:
		if absf(x) < 3.9 or (z > SF_Z and Vector2(x, z - SF_Z).length() > A - 0.3):
			return 0.0
		return (1.0 - _patika(x, z)) * (0.35 + 0.65 * U.obek(x, z, 5.0, 1.0)))
	U.serp(kit, X, Rect2(-2.2, -50.0, 4.4, 112.0), 150, 42, ot, func(_x: float, _z: float) -> float: return 0.955, func(_x: float, z: float) -> float: return 0.0 if absf(z + 30.96) < 3.0 or absf(z + 3.87) < 1.8 or absf(z - 30.96) < 2.8 else 1.0)
	# sökük sıralarda kapari ve ot, duvar diplerinde incir ile çalı
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for a: Array in SIRA:
		var s := float(a[0])
		for i in int(float(a[2]) * 0.9):
			var sr := r.randi() % int(a[3])
			var z := float(a[1]) + r.randf_range(-0.5, 0.5) * float(a[2])
			kit.append([["ot_a_a", "ot_kuru_a", "ot_b_a", "ot_c_a", "kapari_a"][r.randi() % 5], X * Transform3D(Basis(Vector3.UP, r.randf() * TAU), Vector3(s * (A + sr * 0.9 + r.randf_range(0.3, 0.85)), (sr + 1) * 0.4 - 0.05, z)), 0, 0.5])
		if int(a[3]) < 12:
			var x0 := A + int(a[3]) * 0.9 + 0.6
			for i in int(float(a[2]) / 5.0) + 1:
				var x := r.randf_range(x0, 26.4)
				if x > x0:
					var w := X * Vector3(s * x, 0, float(a[1]) + r.randf_range(-0.45, 0.45) * float(a[2]))
					w.y = maxf(IstGeo.h(w.x, w.z), X.origin.y + 0.03)
					kit.append([["cali_b", "ot_d_a", "sur_dibi_a", "ot_b_a"][r.randi() % 4], Transform3D(Basis(Vector3.UP, r.randf() * TAU), w), 0, 0.5])
