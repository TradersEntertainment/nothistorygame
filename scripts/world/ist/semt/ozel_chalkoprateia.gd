extends RefCounted
## SEMT özel kurucusu: Chalkoprateia, bakırcılar (yazan: S1 kol B-c). İki açık atölye (ocak, davlumbaz, örs, kazan sırası), bir dükkân
## gözü, bakır tezgâhı, sokak ortasında sarnıç ağzı, avlu duvarlarında asılı kazan ve tepsi, isli duvar, kararmış taş.
## Katı her şey yalnız --semt-arsa ile, kendi kutularıyla. Ateş oyunun Flame yardımcısıdır; ışık eklenmez.

const SEMT := "Chalkoprateia"
const PARCA := ["carsi_asili_bakir", "su_sarnic_bilezik", "carsi_dukkan30_a", "carsi_dukkan30_b"]

const O := preload("res://scripts/world/ist/semt/ozel_ayasofya.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const ADLAR := ["Chalkoprateia"]


static func kur(kok: Node3D, _bolum: String) -> void:
	O.bitki_yenile(kok)
	var d := O.Diz.new(SEMT)
	var i := O.Is.new()
	if O.arsa():
		_atolye(kok, d, i, O.yer_min(-119.2, -125.2, 205.0, 3.0, 2.4, 0.02), 0)
		_atolye(kok, d, i, O.yer_min(-159.6, -106.4, 180.0, 3.0, 2.4, 0.02), 1)
		_goz(kok, d, i, O.yer(-164.8, -124.4, 65.0))
		_tezgah(kok, d, i, O.yer_min(-148.0, -134.0, 145.0, 1.6, 0.8, 0.0))
		_sarnic(kok, d, i)
	O.duvar_kapla(i, ADLAR, {"tugla": 4, "tugla_n": 3, "tas": [0, 3, 1], "siva": 0.3, "kir": func(x: float, y: float) -> float: return 0.36 + 0.12 * sin(x * 0.9 + 1.0) + 0.07 * y})
	_duvar_bakir(kok, d, i)
	O.cayir(kok, Rect2(-200, -170, 110, 76), ADLAR, ["ot_kuru_a", "ot_c_a"], 2.2, 0.22, 61)
	d.bitir(kok)
	i.kos(kok)


static func _bakir(g: O.Ag, ton := 0.6, kir := 0.06) -> void:
	g.boya(12, 36 if ton > 0.7 else 32, ton, clampf(kir + 0.08, 0.0, 1.0))          # dövme bakır: gövde koyu, ağız ve kenar parlak


## Dövme bakır kazan: yuvarlak dip, dik yan, kıvrık ağız, iki kulp; içi kalaylı/isli
static func _kazan(g: O.Ag, t: Transform3D, r: float, ton := 0.6) -> void:
	_bakir(g, ton, 0.12)
	g.torna([Vector2(0.01, 0.0), Vector2(r * 0.55, r * 0.05), Vector2(r * 0.92, r * 0.34), Vector2(r, r * 0.72)], 14, t)
	_bakir(g, ton + 0.16, 0.03)
	g.torna([Vector2(r, r * 0.72), Vector2(r * 0.97, r * 1.1), Vector2(r * 1.1, r * 1.2), Vector2(r * 1.08, r * 1.24), Vector2(r * 0.95, r * 1.14)], 14, t)
	g.boya(O.YANIK, 0, 0.55, 0.4)
	g.torna([Vector2(r * 0.95, r * 1.14), Vector2(r * 0.9, r * 0.5), Vector2(0.01, r * 0.34)], 12, t)
	_bakir(g, ton - 0.12, 0.1)
	for s: float in [-1.0, 1.0]:
		g.tas(t * Transform3D(Basis.IDENTITY, Vector3(s * r * 1.12, r * 0.86, 0)), Vector3(r * 0.16, r * 0.2, r * 0.42), 0.012, true)


## Tepsi: geniş yassı disk, dövme halkaları; yerel +y yüzü
static func _tepsi(g: O.Ag, t: Transform3D, r: float, ton := 0.66) -> void:
	_bakir(g, ton, 0.05)
	g.torna([Vector2(r * 0.96, -0.02), Vector2(r, 0.03), Vector2(r * 0.93, 0.035), Vector2(r * 0.86, 0.005)], 18, t)
	_bakir(g, ton + 0.1, 0.03)
	g.torna([Vector2(r * 0.86, 0.005), Vector2(r * 0.42, 0.008), Vector2(r * 0.38, 0.02), Vector2(0.01, 0.022)], 18, t)
	_bakir(g, ton - 0.15, 0.2)
	g.torna([Vector2(0.01, -0.022), Vector2(r * 0.96, -0.02)], 14, t)


## Güğüm/ibrik: dar boyun
static func _gugum(g: O.Ag, t: Transform3D, h: float, ton := 0.6) -> void:
	_bakir(g, ton, 0.08)
	g.torna([Vector2(h * 0.24, 0.0), Vector2(h * 0.36, h * 0.18), Vector2(h * 0.36, h * 0.36), Vector2(h * 0.14, h * 0.64), Vector2(h * 0.12, h * 0.84), Vector2(h * 0.2, h * 0.98), Vector2(h * 0.17, h * 1.0)], 12, t)
	g.tas(t * Transform3D(Basis(Vector3.BACK, 0.22), Vector3(h * 0.3, h * 0.42, 0)), Vector3(0.03, h * 0.46, 0.035), 0.008, true)


## Açık atölye. Yerel: x en, +z sokak; arka duvar z −2,2, saçak z +2,4
static func _atolye(kok: Node3D, d: O.Diz, i: O.Is, t: Transform3D, no: int) -> void:
	i.ekle("atolye_%d" % no, func(g: O.Ag) -> void:
		var isli := func(x: float, y: float) -> float: return clampf(0.72 - 0.16 * absf(x - 1.5) + 0.05 * y, 0.34, 0.75)
		var s := {"tugla": 3, "tugla_n": 3, "tas": [3, 0, 1], "siva": 0.25, "kir": isli, "tepe": "yok"}
		g.duvar(Transform3D(Basis.IDENTITY, Vector3(-2.95, -0.5, -2.2)), 5.9, 4.1, 0.45, s)
		s["kir"] = 0.46
		g.duvar(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-2.72, -0.5, 0.2)), 2.2, (func(x: float) -> float: return 3.62 + 0.18 * x), 0.45, s)
		# taban: kararmış döşeme
		for a in 7:
			for b in 6:
				g.boya([O.DOSEME, 1, 0][g.g.randi() % 3], 0, 0.28 + g.g.randf() * 0.14, 0.52)
				g.tas(Transform3D(Basis.IDENTITY, Vector3(-2.52 + a * 0.84 + (0.2 if b % 2 else 0.0), -0.42, -1.6 + b * 0.76)), Vector3(0.82, 0.46 + g.g.randf_range(-0.012, 0.01), 0.74), 0.03)
		# direkler, kiriş, mertekler, kiremit
		for x: float in [-2.75, 0.0, 2.75]:
			g.boya(0, 0, 0.42, 0.4)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(x, -0.3, 2.05)), Vector3(0.4, 0.5, 0.4), 0.04)
			g.boya(O.KIRIS, 0, 0.42, 0.4)
			g.tas(Transform3D(Basis(Vector3.UP, 0.06), Vector3(x, 0.2, 2.05)), Vector3(0.17, 2.4, 0.17), 0.022)
			for y2: float in [-1.0, 1.0]:
				g.tas(Transform3D(Basis(Vector3.BACK, -0.75 * y2), Vector3(x + 0.08 * y2, 2.02, 2.05)), Vector3(0.1, 0.72, 0.1), 0.014, true)
		g.boya(O.KIRIS, 0, 0.36, 0.45)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 2.56, 2.05)), Vector3(6.1, 0.18, 0.18), 0.022, true)
		for k in 9:
			var x := -2.85 + k * 0.712
			g.boya(O.KIRIS, 0, 0.32 + 0.05 * (k % 3), 0.5)
			g.tas(Transform3D(Basis(Vector3.RIGHT, 0.166 - PI * 0.5 + PI * 0.5), Vector3(x, 3.09, 0.05)), Vector3(0.09, 0.11, 4.9), 0.012, true)
		var es := g.x
		g.x = es * Transform3D(Basis.IDENTITY, Vector3(-3.1, 0, 0))
		g.kiremit(6.2, 2.8, 2.6, 3.72, -2.5, 23)
		g.x = es
		# ocak: tuğla gövde, kül çukuru, davlumbaz ve baca
		var ox := 1.5
		for k in 5:
			g.boya([5, 6, 0][k % 3], 0, 0.34 + g.g.randf() * 0.1, 0.55)
			g.tas(Transform3D(Basis(Vector3.UP, g.g.randf_range(-0.01, 0.01)), Vector3(ox, k * 0.18, -1.52)), Vector3(1.55, 0.175, 1.0), 0.025)
		for sx: float in [-1.0, 1.0]:
			g.boya(5, 0, 0.32, 0.6)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(ox + sx * 0.66, 0.9, -1.62)), Vector3(0.22, 0.42, 0.75), 0.025)
		g.boya(O.YANIK, 0, 0.3, 0.7)
		g.torna([Vector2(0.52, 0.0), Vector2(0.3, 0.1), Vector2(0.01, 0.13)], 12, Transform3D(Basis.IDENTITY, Vector3(ox, 0.9, -1.5)))
		for k in 14:
			var a := g.g.randf() * TAU
			var r := g.g.randf() * 0.4
			g.boya(12 if k % 3 == 0 else O.YANIK, 24 if k % 3 == 0 else 0, 0.85 if k % 3 == 0 else 0.4, 0.0)
			g.tas(Transform3D(Basis(Vector3.UP, a), Vector3(ox + cos(a) * r, 0.95 + 0.07 * (1.0 - r * 2.0), -1.5 + sin(a) * r)), Vector3(0.12, 0.08, 0.1), 0.02, true)
		for k in 6:
			var w := 1.62 - k * 0.19
			g.boya([5, 6][k % 2], 0, 0.3 + g.g.randf() * 0.08, 0.68)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(ox, 1.72 + k * 0.23, -1.66 - k * 0.035)), Vector3(w, 0.225, 0.86 - k * 0.075), 0.025, true)
		for k in 9:
			g.boya([5, 6, 5][k % 3], 0, 0.34 + g.g.randf() * 0.1, 0.45 + 0.03 * k)
			g.tas(Transform3D(Basis(Vector3.UP, g.g.randf_range(-0.02, 0.02)), Vector3(ox, 3.08 + k * 0.2, -1.84)), Vector3(0.6, 0.195, 0.52), 0.02)
		g.boya(0, 0, 0.38, 0.6)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(ox, 4.88, -1.84)), Vector3(0.76, 0.1, 0.68), 0.02, true)
		# körük: iki tahta yüz arasında deri
		g.boya(O.TAHTA, 18, 0.45, 0.35)
		g.tas(Transform3D(Basis(Vector3.RIGHT, 0.12), Vector3(ox - 1.15, 0.92, -1.3)), Vector3(0.44, 0.05, 0.8), 0.012, true)
		g.tas(Transform3D(Basis(Vector3.RIGHT, -0.16), Vector3(ox - 1.15, 0.62, -1.3)), Vector3(0.44, 0.05, 0.8), 0.012, true)
		g.boya(O.KUMAS, 18, 0.4, 0.5)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(ox - 1.15, 0.64, -1.24)), Vector3(0.36, 0.28, 0.58), 0.05, true)
		# örs: kütük üstünde demir; çekiçler
		var orsl := [Vector3(0.1, 0, 0.1), Vector3(-1.45, 0, 1.0)]
		for q: Vector3 in orsl:
			g.boya(O.KIRIS, 0, 0.45, 0.4)
			g.torna([Vector2(0.27, 0.02), Vector2(0.25, 0.5), Vector2(0.22, 0.54), Vector2(0.01, 0.54)], 10, Transform3D(Basis.IDENTITY, q))
			g.boya(O.DEMIR, 0, 0.55, 0.15)
			g.tas(Transform3D(Basis(Vector3.UP, 0.4), q + Vector3(0, 0.54, 0)), Vector3(0.2, 0.12, 0.16), 0.02)
			g.boya(O.DEMIR, 0, 0.75, 0.05)
			g.tas(Transform3D(Basis(Vector3.UP, 0.4), q + Vector3(0, 0.65, 0)), Vector3(0.46, 0.13, 0.17), 0.03, true)
			g.tas(Transform3D(Basis(Vector3.UP, 0.4), q + Vector3(0, 0.68, 0)) * Transform3D(Basis.IDENTITY, Vector3(0.3, 0, 0)), Vector3(0.2, 0.07, 0.09), 0.025, true)
		_tepsi(g, Transform3D(Basis(Vector3.RIGHT, 0.06), Vector3(-1.42, 0.8, 1.0)), 0.3, 0.7)
		# mallar: yerde kazan sırası, iç içe geçmiş küçükler, duvara dayalı tepsiler, tezgâhta güğümler
		var kz := [[-2.1, 1.75, 0.34, 0.62], [-1.3, 1.85, 0.27, 0.5], [0.75, 1.8, 0.42, 0.66], [1.6, 1.7, 0.31, 0.44], [2.3, 1.9, 0.25, 0.7], [2.25, 0.95, 0.36, 0.55]]
		for q: Array in kz:
			_kazan(g, Transform3D(Basis(Vector3.UP, float(q[0]) * 3.0), Vector3(q[0], 0.04, q[1])), q[2], q[3])
		_kazan(g, Transform3D(Basis(Vector3.RIGHT, 1.35), Vector3(2.42, 0.36, 0.1)), 0.33, 0.6)
		for k in 4:
			_tepsi(g, Transform3D(Basis(Vector3.RIGHT, PI * 0.5 - 0.2 - 0.03 * k), Vector3(-2.2 + k * 0.32, 0.5 + 0.03 * k, -1.72 + 0.06 * k)), 0.46 - 0.05 * k, 0.56 + 0.06 * k)
		g.boya(O.TAHTA, 19, 0.4, 0.4)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(-2.15, 0.62, -0.75)), Vector3(0.62, 0.07, 1.5), 0.012, true)
		for z: float in [-1.35, -0.15]:
			g.tas(Transform3D(Basis.IDENTITY, Vector3(-2.15, 0.0, z)), Vector3(0.5, 0.63, 0.08), 0.012)
		for k in 5:
			_gugum(g, Transform3D(Basis(Vector3.UP, k * 1.4), Vector3(-2.2 + 0.12 * (k % 2), 0.69, -1.35 + k * 0.3)), 0.3 + 0.05 * (k % 3), 0.52 + 0.06 * (k % 4))
		# davlumbaza dayalı maşa ve çubuklar
		for k in 3:
			g.boya(O.DEMIR, 0, 0.6, 0.1)
			g.tas(Transform3D(Basis(Vector3.BACK, 0.12 + 0.05 * k), Vector3(ox + 0.92, 0.0, -1.1 + k * 0.1)), Vector3(0.03, 1.15, 0.03), 0.006)
		, t, 26.0, 200.0)
	for k in 7:
		d.ekle("carsi_asili_bakir", t * Transform3D(Basis(Vector3.UP, 0.25 * sin(k * 2.0)), Vector3(-2.35 + k * 0.78, 2.5, 2.16 if k % 2 else 1.92)), 0.35 + 0.08 * (k % 4))
	d.ekle("carsi_tabela_b", t * Transform3D(Basis.IDENTITY, Vector3(2.75, 2.35, 2.16)), 0.5)
	Flame.add(kok, t * Vector3(1.5, 0.98, -1.5), 0.5, 0.62)
	d.ekle("esya_cuval_b", t * Transform3D(Basis.IDENTITY, Vector3(2.5, 0.05, -1.1)), 0.2)
	d.ekle("su_yalak_b", t * Transform3D(Basis(Vector3.UP, PI * 0.5).scaled(Vector3(0.7, 0.8, 0.8)), Vector3(0.5, 0.05, -0.75)), 0.4)
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 1.6, -2.2)), Vector3(5.9, 4.2, 0.5))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(-2.72, 1.4, -0.9)), Vector3(0.5, 3.8, 2.2))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(1.5, 1.6, -1.55)), Vector3(1.6, 3.6, 1.05))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(-2.15, 0.4, -0.75)), Vector3(0.7, 1.0, 1.6))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, -0.2, 0.2)), Vector3(5.9, 0.44, 4.6))
	for x: float in [-2.75, 0.0, 2.75]:
		O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(x, 1.3, 2.05)), Vector3(0.36, 2.9, 0.36))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0.1, 0.4, 0.1)), Vector3(0.52, 0.85, 0.52))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(-1.45, 0.4, 1.0)), Vector3(0.52, 0.85, 0.52))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(-1.7, 0.25, 1.8)), Vector3(1.5, 0.55, 0.6))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(1.5, 0.25, 1.75)), Vector3(2.2, 0.6, 0.7))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0.5, 0.3, -0.75)), Vector3(0.6, 0.6, 1.5))


## Eve bitişik dükkân gözü: kitin 3 m'lik dükkân duvarı ev yüzünün 65 cm önünde, yanları örülü, üstü kiremit
static func _goz(kok: Node3D, d: O.Diz, i: O.Is, t: Transform3D) -> void:
	var f := t * Vector3(0, 0, 0.9)
	t.origin.y = IstGeo.h(f.x, f.z) - 0.02
	d.ekle("carsi_dukkan30_b", t * Transform3D(Basis.IDENTITY, Vector3(-1.5, 0, 0.66)), 0.3)
	d.ekle("carsi_ic20_a", t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.66)), 0.3)
	d.ekle("carsi_tente24_d", t * Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.67)), 0.3)
	for k in 3:
		d.ekle("carsi_asili_bakir", t * Transform3D(Basis(Vector3.UP, 0.2 * k), Vector3(-0.9 + k * 0.9, 2.3, 1.2)), 0.4 + 0.1 * k)
	i.ekle("goz_yan", func(g: O.Ag) -> void:
		for sx: float in [-1.0, 1.0]:
			var es := g.x
			g.x = es * Transform3D(Basis(Vector3.UP, PI * 0.5 * sx), Vector3(sx * 1.5, -0.4, 0.66 if sx > 0.0 else 0.0))
			g.orgu(0.66, 5.5, {"tugla": 3, "tugla_n": 3, "tas": [0, 3], "kir": 0.45})
			g.x = es
		g.x = g.x * Transform3D(Basis.IDENTITY, Vector3(-1.6, 0, 0))
		g.kiremit(3.2, 5.08, 0.95, 5.42, 0.0, 23), t, 26.0, 160.0)
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 2.4, 0.33)), Vector3(3.0, 5.4, 0.7))


## Yol kıyısında bakır tezgâhı: alçak sedir, hasır saçak, kazan yığını
static func _tezgah(kok: Node3D, d: O.Diz, i: O.Is, t: Transform3D) -> void:
	i.ekle("bakir_tezgah", func(g: O.Ag) -> void:
		g.boya(O.TAHTA, 18, 0.4, 0.4)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 0.52, 0)), Vector3(3.0, 0.08, 1.1), 0.014, true)
		for x: float in [-1.35, 0.0, 1.35]:
			for z: float in [-0.42, 0.42]:
				g.tas(Transform3D(Basis.IDENTITY, Vector3(x, -0.1, z)), Vector3(0.1, 0.63, 0.1), 0.014)
		for sx: float in [-1.0, 1.0]:
			g.boya(O.KIRIS, 0, 0.45, 0.4)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(sx * 1.5, -0.1, 0.55)), Vector3(0.1, 2.35, 0.1), 0.014)
			g.tas(Transform3D(Basis.IDENTITY, Vector3(sx * 1.5, -0.1, -0.6)), Vector3(0.1, 2.75, 0.1), 0.014)
		g.tas(Transform3D(Basis.IDENTITY, Vector3(0, 2.2, 0.55)), Vector3(3.3, 0.09, 0.09), 0.014, true)
		g.boya(23, 0, 0.5, 0.3)
		var a := Vector3(-1.75, 2.2, 1.0)
		var b := Vector3(1.75, 2.2, 1.0)
		var c := Vector3(1.75, 2.7, -0.75)
		var e := Vector3(-1.75, 2.7, -0.75)
		g.dort(a, b, c, e)
		g.dort(b - Vector3(0, 0.02, 0), a - Vector3(0, 0.02, 0), e - Vector3(0, 0.02, 0), c - Vector3(0, 0.02, 0))
		for k in 5:
			_kazan(g, Transform3D(Basis(Vector3.UP, k * 1.1), Vector3(-1.2 + k * 0.58, 0.6, -0.12 + 0.12 * (k % 2))), 0.18 + 0.035 * ((k * 2) % 3), 0.5 + 0.07 * (k % 4))
		for k in 3:
			_tepsi(g, Transform3D(Basis(Vector3.RIGHT, 0.95), Vector3(-0.9 + k * 0.85, 0.78, 0.4)), 0.24, 0.6 + 0.06 * k)
		for k in 3:
			_kazan(g, Transform3D(Basis(Vector3.UP, 0.4), Vector3(1.95, k * 0.24 - 0.02, -0.2)), 0.4 - k * 0.05, 0.56 + 0.06 * k)
		, t, 24.0, 120.0)
	for k in 4:
		d.ekle("carsi_asili_bakir", t * Transform3D(Basis(Vector3.UP, 0.2 * k), Vector3(-1.15 + k * 0.76, 2.18, 0.55)), 0.35 + 0.1 * k)
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 0)), Vector3(3.1, 1.0, 1.2))
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(1.95, 0.35, -0.2)), Vector3(0.8, 0.8, 0.8))


## Sokağın ortasında sarnıç ağzı: kitin bileziği, çevresinde aşınmış taş halka, ip oluğu, kova ve testiler
static func _sarnic(kok: Node3D, d: O.Diz, i: O.Is) -> void:
	var t := O.yer(-118.5, -131.0, 25.0, 0.05)
	d.ekle("su_sarnic_bilezik", t, 0.35)
	i.ekle("sarnic_cevre", func(g: O.Ag) -> void:
		for k in 15:
			var a := TAU * k / 15.0
			g.boya([0, 1, O.MERMER][k % 3], 0, 0.36 + g.g.randf() * 0.14, 0.42)
			g.tas(Transform3D(Basis(Vector3.UP, -a + PI * 0.5), Vector3(cos(a) * 1.42, -0.3, sin(a) * 1.42)), Vector3(0.58, 0.34, 0.74), 0.04)
		g.boya(O.YANIK, 0, 0.25, 0.7)
		g.torna([Vector2(0.72, 0.42), Vector2(0.01, 0.42)], 14)
		for q: Array in [[0.86, 0.55, 0.2], [-0.9, 0.35, 0.17]]:
			_kazan(g, Transform3D(Basis.IDENTITY, Vector3(float(q[0]) * 1.6, 0.05, float(q[1]) * 2.4)), q[2], 0.6), t, 26.0, 130.0)
	d.ekle("esya_kup_b", O.yer(-119.9, -129.6, 70.0, 0.03), 0.5)
	O.carp(kok, t * Transform3D(Basis.IDENTITY, Vector3(0, 0.3, 0)), Vector3(1.8, 0.6, 1.8))


## Avlu duvarlarına asılı bakır: iki çivi arasında ip, kazan ve tepsi; baş hizası üstünde, duvardan en çok 18 cm
static func _duvar_bakir(_kok: Node3D, d: O.Diz, i: O.Is) -> void:
	var m := IstMahalleDoku.aktif
	if m == null or not is_instance_valid(m):
		return
	var l: Array = []
	for ck: Vector2i in m._duvar_cells:
		for bx: Array in m._duvar_cells[ck]["boxes"]:
			var b: Vector3 = bx[1]
			var x: Transform3D = bx[0]
			if absf(b.z - 0.4) > 0.001 or b.y < 2.3 or b.x < 2.4 or not O.semtte(x.origin.x, x.origin.z, ADLAR):
				continue
			for s: float in [-1.0, 1.0]:
				var yz := x.basis.orthonormalized() * Basis(Vector3.UP, 0.0 if s > 0.0 else PI)
				var on := x.origin + yz * Vector3(0, 0, 1.2)
				if O.occ(on.x, on.z) == 6:
					continue                                 # avlunun içi
				if absf(sin(x.origin.x * 3.7 + x.origin.z * 1.9 + s)) < 0.35:
					continue
				l.append([Transform3D(yz, x.origin + yz * Vector3(0, b.y * 0.5 - 0.75, 0.28)), b.x])
	for q: Array in l:
		var t: Transform3D = q[0]
		var n := 2 if float(q[1]) > 3.4 else 1
		for k in n:
			d.ekle("carsi_asili_bakir", t * Transform3D(Basis.IDENTITY, Vector3((k - (n - 1) * 0.5) * 1.5 + 0.3, 0.1, 0.12)), 0.35 + 0.3 * absf(sin(t.origin.x + k)))
	var o := 0
	while o < l.size():
		var dl := l.slice(o, o + 6)
		var c: Vector3 = (dl[0][0] as Transform3D).origin
		i.ekle("duvar_tepsi_%d" % o, func(g: O.Ag) -> void:
			for q: Array in dl:
				var t: Transform3D = q[0]
				t.origin -= c
				_tepsi(g, t * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.5 + 0.2 * g.g.randf(), -0.15, 0.03)), 0.24 + g.g.randf() * 0.1, 0.55 + g.g.randf() * 0.2)
				g.boya(O.TAHTA, 18, 0.35, 0.4)
				g.tas(t * Transform3D(Basis.IDENTITY, Vector3(0.1, 0.12, 0.03)), Vector3(minf(3.0, float(q[1]) * 0.7), 0.09, 0.05), 0.01, true)
			, Transform3D(Basis.IDENTITY, c), 26.0, 60.0)
		o += 6
