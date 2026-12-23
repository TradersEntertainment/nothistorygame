extends RefCounted
## Ayvansaray iskelesi (v2): kara suruyla Haliç surunun birleştiği yosunlu köşe kulesi, sur dibinde alçak taş rıhtım ve demir halkalar, imparatorluk kayığı,
## çamur düzlüğü, sazlık ve dalyan kazıkları; surda örülmüş iki eski kapının izi (Koiliomene, Hagia Anastasia: yalnız yüz).
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Sur := preload("res://scripts/world/ist/semt/s2_sur.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Orgu := preload("res://scripts/world/ist/semt/s2_petrion.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const B := preload("res://scripts/world/ist/semt/s2_blakhernai.gd")
const SEMT := "Ayvansaray"
const GIZLE := ["ayvansaray_iskele"]
const PARCA := ["kiyi_rihtim60_a", "kiyi_rihtim60_b", "kiyi_rihtim60_c", "kiyi_rihtim60_d", "kiyi_halka", "kiyi_baba_a", "kiyi_baba_b", "kiyi_basamak20", "kiyi_camur60", "kiyi_gomulu60", "kiyi_kapi_orulu", "galata_kayik",
	"ev31_sancak_kirmizi", "sarmasik_a", "sarmasik_b", "kapari_a", "kapari_b", "sur_dibi_a", "sur_dibi_b", "ot_d_a", "ot_b_a", "ot_a_a", "ot_kuru_a", "cali_a", "esya_sepet_a", "esya_sepet_b", "esya_kup_a", "esya_kup_dik",
	"esya_cuval_a", "esya_tas_a", "esya_tas_c", "esya_tas_e", "yol_ara25_a", "yol_ara25_b", "yol_ara25_c", "yol_yokus25_a", "yol_yokus25_b", "yol_yokus25_c", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_yuz31_a", "kiyi_yuz31_b", "kiyi_yuz31_c"]
const SURYON := 2.01                                 # halic_suru_178: yerel x sur boyunca (+ köşe kulesine), +z deniz
const SURORTA := Vector3(-1038.41, 0.0, -1184.97)
const YUZ := 1.72                                    # surun deniz yüzü
const KOSE := Vector2(-1059.84, -1231.12)


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 1453)
	var s := Sur.new(1454)
	var F := Transform3D(Basis(Vector3.UP, SURYON), SURORTA)
	_rihtim(ebeveyn, d, s, F)
	_camur(d, s, F)
	_dalyan(ebeveyn, F)
	_aglar(ebeveyn, d, F)
	_kose(ebeveyn, d, F)
	_kapilar(s, F)
	_ic(d, F)
	Kur.diz(ebeveyn, s.dizim)
	d.bitir(ebeveyn)


static func _w(F: Transform3D, x: float, z: float) -> Vector2:
	var q := F * Vector3(x, 0, z)
	return Vector2(q.x, q.z)


static func _k(d: Diz, F: Transform3D, parca: String, x: float, y: float, z: float, don: float, o := {}) -> void:
	B._koy(d, F, parca, x, y, z, don, o)


## Alçak taş rıhtım (30 m), basamak, halkalar, babalar; eski güvertenin katısının üstünde tahta iskele
static func _rihtim(ebeveyn: Node3D, d: Diz, s: Sur, F: Transform3D) -> void:
	for i in 5:
		s.koy("kiyi_rihtim60_" + "abcda"[i], F * Transform3D(Basis.IDENTITY, Vector3(-32.0 + i * 6.0, 0.0, YUZ + 4.95)))
		if i != 2:
			s.koy("kiyi_halka", F * Transform3D(Basis.IDENTITY, Vector3(-33.6 + i * 6.0, 0.28, YUZ + 5.02)))
			s.koy("kiyi_halka", F * Transform3D(Basis.IDENTITY, Vector3(-30.6 + i * 6.0, 0.28, YUZ + 5.02)))
	for q: Array in [["a", -29.0], ["b", -23.6], ["a", -8.6], ["b", -5.4]]:
		_k(d, F, "kiyi_baba_" + String(q[0]), q[1], 0.5, YUZ + 4.3, 0.0)
	_k(d, F, "kiyi_basamak20", -4.0, 0.12, YUZ + 4.9, 90.0)
	if Bayrak.arsa_acik():                               # rıhtımın üstü yürünür: yeni taş, eski katının dışında kalan boy
		d.govde.append({"id": "Ayvansaray_rihtim", "xf": F * Transform3D(Basis.IDENTITY, Vector3(-20.0, -0.45, YUZ + 2.5)), "boy": Vector3(30.0, 1.9, 4.9), "su": true})
	# iskele: eski katının çerçevesi (güverte 3 × 22, y 0,9)
	var P := Transform3D(Basis(Vector3.UP, -1.1363), Vector3(-1028.587, -0.03, -1173.06))
	var o := Orgu.Or.new()
	Orgu.tahta(o, Transform3D(Basis(Vector3(0, 0, -1), Vector3(1, 0, 0), Vector3(0, 1, 0)).orthonormalized(), Vector3(-1.55, 0.93, 4.6)), 21.6, 3.1, 19)
	for x: float in [-1.42, 1.42]:
		Orgu.cubuk(o, Vector3(x, 0.8, 4.6), Vector3(x, 0.8, -17.0), 0.2, 18)
		for i in 8:
			var z := 3.4 - i * 2.86
			Orgu.cubuk(o, Vector3(x * 1.06, -2.4, z), Vector3(x * 1.06, 1.5 if i % 2 == 0 else 0.95, z), 0.2, 16)
	for i in 8:
		Orgu.cubuk(o, Vector3(-1.6, 0.66, 3.4 - i * 2.86), Vector3(1.6, 0.66, 3.4 - i * 2.86), 0.16, 16)
	B.dugum(ebeveyn, o.ag(), null, P, "Iskele")
	# imparatorluk kayığı ve balıkçı kayıkları
	_k(d, F, "galata_kayik", -14.0, 0.02, YUZ + 6.5, 90.0, {"olcek": 1.55})
	_k(d, F, "ev31_sancak_kirmizi", -19.6, 2.5, YUZ + 6.5, 30.0, {"olcek": 0.8})
	var f := Orgu.Or.new()
	Orgu.cubuk(f, Vector3(-19.6, 0.5, YUZ + 6.5), Vector3(-19.6, 2.7, YUZ + 6.5), 0.06, 41)
	B.dugum(ebeveyn, f.ag(), null, F, "KayikDirek")
	_k(d, F, "galata_kayik", -30.0, 0.0, YUZ + 6.2, 84.0, {"olcek": 0.95})
	for q: Array in [["esya_cuval_a", -27.0, YUZ + 2.2], ["esya_kup_dik", -25.8, YUZ + 1.6], ["esya_sepet_a", -10.4, YUZ + 2.6], ["esya_sepet_b", -9.6, YUZ + 1.7], ["esya_kup_a", -31.6, YUZ + 1.4]]:
		_k(d, F, q[0], q[1], 0.5, q[2], 31.0 * float(q[1]))


## Çamur düzlüğü: rıhtımın kuzeyinden köşe kulesine; gömülü taş, çekilmiş kayık, saz
static func _camur(d: Diz, s: Sur, F: Transform3D) -> void:
	for i in 8:
		s.koy("kiyi_gomulu60" if i % 3 == 1 else "kiyi_camur60", F * Transform3D(Basis.IDENTITY, Vector3(0.6 + i * 6.0, 0.0, YUZ + 4.95)))
	_k(d, F, "galata_kayik", 9.0, 0.5, YUZ + 3.6, 24.0)
	_k(d, F, "galata_kayik", 27.6, 0.42, YUZ + 4.6, 200.0, {"olcek": 0.85})
	for q: Array in [["esya_sepet_a", 12.6, 2.4], ["esya_sepet_b", 24.8, 2.0], ["esya_tas_a", 15.0, 5.0], ["esya_tas_c", 31.0, 3.4], ["esya_tas_e", 5.4, 5.4]]:
		_k(d, F, q[0], q[1], 0.32, YUZ + float(q[2]), 53.0 * float(q[1]))
	# sazlık: suyun kıyısında öbek öbek
	var r := RandomNumberGenerator.new()
	r.seed = 8
	for q: Array in [[3.0, 8.0, 3.2, 34], [14.5, 7.9, 3.4, 40], [22.5, 8.2, 2.6, 26], [33.0, 7.4, 4.0, 46], [40.5, 7.0, 3.4, 38], [36.0, 3.6, 3.0, 22]]:
		for i in int(q[3]):
			var a := r.randf() * TAU
			var u := sqrt(r.randf())
			_k(d, F, "ot_d_a", float(q[0]) + cos(a) * u * float(q[2]), -0.12 if float(q[1]) > 5.0 else 0.25, float(q[1]) + YUZ + sin(a) * u * 1.3, r.randf() * 360.0, {"olcek": Vector3(0.75, 2.3 + 1.5 * r.randf(), 0.75), "ton": 0.3 + 0.4 * r.randf()})
	for q: Array in [[-2.0, 0.5], [6.0, 0.5], [13.0, 0.4], [20.0, 0.5], [28.0, 0.4], [35.0, 0.5], [42.0, 0.5]]:
		_k(d, F, "sur_dibi_" + ("a" if int(q[0]) % 2 == 0 else "b"), q[0], 0.36, YUZ + 0.1, 0.0)


## Dalyan: kıyıdan açığa uzanan kazık sırası, ağ gerili kapan, gözcü sırığı
static func _dalyan(ebeveyn: Node3D, F: Transform3D) -> void:
	var o := Orgu.Or.new()
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var K: Array[Vector3] = []
	for i in 9:
		K.append(Vector3(18.0 + i * 0.9, 0, YUZ + 11.0 + i * 2.3))
	for i in 9:                                          # açıkta ters kapan
		var a := -0.7 + i * 0.62
		K.append(Vector3(27.6 + 4.6 * sin(a), 0, YUZ + 34.0 + 4.6 * -cos(a)))
	for i in K.size():
		var e := Vector3(r.randf_range(-0.16, 0.16), 0, r.randf_range(-0.16, 0.16))
		Orgu.cubuk(o, K[i] + Vector3(0, -3.0, 0), K[i] + Vector3(0, 1.5 + r.randf() * 0.8, 0) + e, 0.13, 16)
		if i > 0 and i != 9:
			for y: float in [1.1, 0.55]:
				Orgu.cubuk(o, K[i - 1] + Vector3(0, y, 0), K[i] + Vector3(0, y, 0), 0.03, 43)
			var n := 6
			for k in n:                                      # ağ: çapraz ip
				var p := K[i - 1].lerp(K[i], float(k) / n)
				var q := K[i - 1].lerp(K[i], float(k + 1) / n)
				Orgu.cubuk(o, p + Vector3(0, 1.1, 0), q + Vector3(0, -0.1, 0), 0.012, 28)
				Orgu.cubuk(o, q + Vector3(0, 1.1, 0), p + Vector3(0, -0.1, 0), 0.012, 28)
	# gözcü iskelesi
	var g := Vector3(23.0, 0, YUZ + 33.0)
	for q: Vector2 in [Vector2(-0.8, -0.8), Vector2(0.8, -0.8), Vector2(0.8, 0.8), Vector2(-0.8, 0.8)]:
		Orgu.cubuk(o, g + Vector3(q.x * 1.3, -3.0, q.y * 1.3), g + Vector3(q.x, 3.6, q.y), 0.14, 16)
		Orgu.cubuk(o, g + Vector3(q.x, 3.5, q.y), g + Vector3(-q.y, 3.5, q.x), 0.1, 18)
		Orgu.cubuk(o, g + Vector3(q.x * 1.2, 1.0, q.y * 1.2), g + Vector3(-q.y * 1.05, 3.2, q.x * 1.05), 0.07, 18)
	for i in 6:
		Orgu.cubuk(o, g + Vector3(-0.9 + i * 0.36, 3.6, -0.95), g + Vector3(-0.9 + i * 0.36, 3.6, 0.95), 0.17, 19)
	B.dugum(ebeveyn, o.ag(), null, F, "Dalyan")


## Kurumaya asılmış ağlar: iki çatal kazık, üstünde sırık, sarkan ağ (ip ip), mantarı ve kurşunu altta. [x, z, dönüş, taban y, boy]
static func _aglar(ebeveyn: Node3D, d: Diz, F: Transform3D) -> void:
	var o := Orgu.Or.new()
	var L: Array = [[-20.5, YUZ + 1.3, 3.0, 0.5, 4.6], [17.4, YUZ + 2.6, 12.0, 0.33, 4.2], [22.6, YUZ + 2.0, -7.0, 0.33, 3.6]]
	for q: Array in [[13.0, -9.0, -10.0, 4.4], [22.0, -8.4, 6.0, 4.0]]:            # surun içi: toprağın üstü
		var w := _w(F, q[0], q[1])
		L.append([q[0], q[1], q[2], d.ust(w.x, w.y), q[3]])
	for q: Array in L:
		var M := F * Transform3D(Basis(Vector3.UP, deg_to_rad(q[2])), Vector3(q[0], q[3], q[1]))
		var en := float(q[4]) * 0.5
		for x: float in [-en, 0.0, en]:
			Orgu.cubuk(o, M * Vector3(x, -0.3, 0.05), M * Vector3(x + 0.03, 1.95, 0), 0.09, 16)
		Orgu.cubuk(o, M * Vector3(-en - 0.25, 1.86, 0), M * Vector3(en + 0.3, 1.9, 0), 0.075, 18)
		var n := roundi(float(q[4]) / 0.2)
		var m := 6
		var P := func(i: int, j: int) -> Vector3:        # sırıktan sarkan, ortada karınlı ağ
			var u := float(i) / n
			var v := float(j) / m
			var alt := 0.62 + 0.3 * sin(u * TAU * 1.5 + float(q[0]))
			return M * Vector3(lerpf(-en, en, u), lerpf(1.84, alt, v), 0.1 + 0.2 * sin(v * PI) * (0.6 + 0.4 * sin(u * 9.0)))
		for i in n:
			for j in m:
				Orgu.cubuk(o, P.call(i, j), P.call(i + 1, j + 1), 0.012, 28)
				Orgu.cubuk(o, P.call(i + 1, j), P.call(i, j + 1), 0.012, 28)
			Orgu.cubuk(o, P.call(i, m), P.call(i + 1, m), 0.03, 43)
	B.dugum(ebeveyn, o.ag(), null, Transform3D.IDENTITY, "Aglar")


## Köşe kulesi: Haliç surunun örgüsü üstünde yosun ve sarmaşık; denize bakan yüzlere nemli taş etek
static func _kose(ebeveyn: Node3D, d: Diz, F: Transform3D) -> void:
	var o := Orgu.Or.new()
	for q: Array in [[F.basis.get_euler().y, 0.0], [F.basis.get_euler().y + PI * 0.5, 0.0]]:
		var C := Transform3D(Basis(Vector3.UP, float(q[0])), Vector3(KOSE.x, 0.0, KOSE.y))
		var bas: int = o.V.size()
		for i in 3:
			for j in 2:
				var ad := ("kiyi_dip31_" + "ab"[i % 2]) if j == 0 else "kiyi_yuz31_" + "abc"[(i + j) % 3]
				o.al(Orgu.kaynak(ad), Vector3(-1.75, 0, -0.3), Vector3(1.75, 3, 0.5), C * Orgu.olc(Vector3(0.93, 1, 1), Vector3.ZERO, Vector3(-2.88 + i * 2.88, 0.1 + j * 3.0, 4.2)))
		o.boya_yer(bas, Callable(), func(p: Vector3) -> float: return clampf(1.05 - (p.y - 1.4) / 5.2 + 0.25 * sin(p.x * 1.3 + p.z * 0.9), 0.0, 1.0))
	B.dugum(ebeveyn, o.ag(), null, Transform3D.IDENTITY, "YosunluYuz")
	var y := rad_to_deg(F.basis.get_euler().y)
	for q: Array in [["sarmasik_a", -1.6, 0.2, 4.3, 0.0, 1.7], ["sarmasik_b", 2.0, 0.2, 4.3, 0.0, 1.5], ["sarmasik_a", 0.4, 4.6, 4.24, 0.0, 1.4]]:
		var C := Transform3D(Basis(Vector3.UP, deg_to_rad(y)), Vector3(KOSE.x, 0, KOSE.y))
		var p := C * Vector3(q[1], q[2], q[3])
		d.koy(q[0], p.x, p.z, y, {"y": p.y, "olcek": q[5]})
	for q: Array in [["kapari_a", -2.8, 7.6], ["kapari_b", 1.2, 8.4], ["kapari_a", 3.0, 6.2]]:
		var C := Transform3D(Basis(Vector3.UP, deg_to_rad(y)), Vector3(KOSE.x, 0, KOSE.y))
		var p := C * Vector3(q[1], q[2], 4.22)
		d.koy(q[0], p.x, p.z, y, {"y": p.y, "olcek": 1.3})


## Örülmüş iki kapı: surun deniz yüzünde yalnız iz
static func _kapilar(s: Sur, F: Transform3D) -> void:
	for x: float in [16.0, -30.0]:
		s.koy("kiyi_kapi_orulu", F * Transform3D(Basis.IDENTITY, Vector3(x, 0.35, YUZ + 0.1)), 0.5)


## Surun içi: küçük kıyı sokağı, ağlar, çekilmiş kayık
static func _ic(d: Diz, F: Transform3D) -> void:
	var k := _w(F, 28.0, -10.0)
	d.koy("galata_kayik", k.x, k.y, 40.0, {"olcek": 0.9, "dy": 0.24})
	for q: Array in [[10.0, -5.0, 3.0, 12], [24.0, -5.0, 3.6, 14], [34.0, -8.0, 4.0, 14], [18.0, -13.0, 4.0, 12]]:
		var w := _w(F, q[0], q[1])
		d.serp(["ot_a_a", "ot_b_a", "ot_kuru_a", "cali_a"], w.x, w.y, q[2], q[3], 0.7)
