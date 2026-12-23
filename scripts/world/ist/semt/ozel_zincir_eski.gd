extends RefCounted
## Eski dünyada zincirin şehir ucu (bölge horn_chain; 4b, 17, 19, 19o, 29, 29o): SeaWalls'un rıhtımı, suru ve kuleleri P16 taşıyla, dünyanın
## zinciri ve ardındaki karakalar P17/P16 parçalarıyla. Çarpışma, kapı ağzı, mazgal kenarı (Niko'nun yeri) ve ışıklar eski kutuların.
## sea_walls.gd ve horn_world.gd bu betiği yalnız "Prosphorion" bayrağı açıkken çağırır; o zaman eski çizimi hiç kurmaz.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Sur := preload("res://scripts/world/ist/semt/s2_sur.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Prosphorion"
const DUNYA := "eski"
const BOLUM := ["4", "17", "19", "19o", "29", "29o"]
const PARCA := ["kiyi_yuz31_a", "kiyi_yuz31_b", "kiyi_yuz31_c", "kiyi_yuz31_m", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_kose30_a", "kiyi_kose30_b", "kiyi_silme31", "kiyi_etek31",
	"kiyi_ust31", "kiyi_dis15_a", "kiyi_dis15_b", "kiyi_dis15_c", "kiyi_kapi_tek", "kiyi_gecit", "kiyi_kanat", "kiyi_rihtim60_a", "kiyi_baba_b",
	"kiyi_halka", "kiyi_midye60", "zincir_12m", "zincir_kazik", "zincir_ucu", "eugenios_kulesi", "cikrik_evi", "kiyi_karaka", "kiyi_karaka_yelken_sarili",
	"galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "uskudar_cekek", "galata_kayik", "esya_sepet_a", "esya_kup_a", "sarmasik_a", "kapari_a"]
## Zincirin şehir ucundaki kule (dünya): chain_s'in tam arkasında, −z yüzü Haliç'e (dünya −x)
const KULE := Vector3(-702.5, -1.6, -1500.0)


static func acik() -> bool:
	return Bayrak.acik(SEMT) and Kit.eksik(SEMT, PARCA) == ""


## Dünya yanı: rıhtımın eşyası (SeaWalls'un yereli = bölgenin yereli)
static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var k: Node = ebeveyn
	while k != null and not k is SeaWalls:
		k = k.get_parent()
	if k == null:
		return
	var d := Diz.bolge(SEMT, "horn_chain", 171)
	_esya(d)
	d.bitir(ebeveyn)


static func _dugum(kok: Node3D, ad: String) -> Node3D:
	var n := Node3D.new()
	n.name = ad
	n.set_meta("no_walk", true)
	kok.add_child(n)
	return n


# ---------------------------------------------------------------- SeaWalls (yerel: +z Haliç, rıhtım üstü 0,7)

## Rıhtım: x −5…20, z −3,2…0, üst 0,7 (kutuyla aynı)
static func rihtim(kok: Node3D) -> void:
	var s := Sur.new(422)
	for i in 4:
		s.koy("kiyi_rihtim60_a", Sur.olcekli(Transform3D(Basis.IDENTITY, Vector3(-1.875 + i * 6.25, 0.300, 0.0)), Vector3(6.25 / 6.0, 1, 0.66)), 0.5)
		s.koy("kiyi_midye60", Sur.olcekli(Transform3D(Basis.IDENTITY, Vector3(-1.875 + i * 6.25, 0.0, 0.03)), Vector3(6.25 / 6.0, 1, 1)))
		s.koy("kiyi_halka", Transform3D(Basis.IDENTITY, Vector3(-1.0 + i * 6.0, 0.35, 0.06)))
	s.koy("kiyi_rihtim60_a", Sur.olcekli(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(20.0, 0.305, -1.6)), Vector3(3.2 / 6.0, 1, 0.3)), 0.5)
	for x: float in [1.0, 6.0, 11.0, 15.5]:
		s.koy("kiyi_baba_b", Transform3D(Basis.IDENTITY, Vector3(x, 0.7, -0.35)))
	Kur.diz(_dugum(kok, "S2Rihtim"), s.dizim)


## Sur x0…x1 (ön yüz z zf, kalınlık T, yürüme yolu y ust); kuleler [[x, boy]]; gx: açık geçit (x), yoksa INF
static func sur(kok: Node3D, x0: float, x1: float, zf: float, T: float, ust: float, kuleler: Array, gx := INF, kiyi := []) -> void:
	var s := Sur.new(int(x0) + 4217)
	var dip := 0.7
	var H := ust - dip
	var kenar: Array = [x0]
	for q: Array in kuleler:
		kenar.append_array([float(q[0]) - 3.0, float(q[0]) + 3.0])
		var c := Transform3D(Basis.IDENTITY, Vector3(q[0], dip, zf - 1.2))
		s.kule(c, 6.0, 6.5, q[1], {"silme": H - 0.1})
		for f: Array in [[0.0, 0.0, 3.25, 6.0], [90.0, 3.0, 0.0, 6.5], [270.0, -3.0, 0.0, 6.5]]:
			_su_dibi(s, Sur.yer(c, f[1], 0.0, f[2], f[0]), f[3])
	kenar.append(x1)
	for i in range(0, kenar.size(), 2):
		var en: float = kenar[i + 1] - kenar[i]
		if en < 0.4:
			continue
		var m: float = (kenar[i] + kenar[i + 1]) * 0.5
		var on := Transform3D(Basis.IDENTITY, Vector3(m, dip, zf))
		var arka := Sur.yer(on, 0, 0, -T, 180.0)
		var bo: Array = []
		var ba: Array = []
		if gx > kenar[i] and gx < kenar[i + 1]:
			bo = [[gx - m - 2.83, gx - m + 2.83, 0.0, 5.7]]
			ba = [[m - gx - 2.83, m - gx + 2.83, 0.0, 5.7]]
			_gecit(s, Transform3D(Basis.IDENTITY, Vector3(gx, dip, zf)), T)
		s.yuz(on, en, H, {"bosluk": bo})
		s.yuz(arka, en, H, {"bosluk": ba})
		s.silme(on, en, H - 0.1)
		s.ust(on, en, H, T)
		# dişler yüzden 0,55 m geride: önünde Niko'nun durduğu kenar kalır
		s.dis(Sur.yer(on, 0, 0, -0.55), en, H)
		s.dis(arka, en, H, 0.5)
		var kuru: bool = not kiyi.is_empty() and m > kiyi[0] and m < kiyi[1]
		if not kuru:
			_su_dibi(s, on, en)
		elif float(kenar[i + 1]) > float(kiyi[1]):                # rıhtımın bittiği yerden sonrası
			_su_dibi(s, Transform3D(Basis.IDENTITY, Vector3((float(kiyi[1]) + kenar[i + 1]) * 0.5, dip, zf)), kenar[i + 1] - float(kiyi[1]))
	Kur.diz(_dugum(kok, "S2Sur_%d" % int(x0)), s.dizim)


## Rıhtımsız yerde yüzün sudaki ayağı ve midye bandı (su y 0)
static func _su_dibi(s: Sur, cer: Transform3D, en: float) -> void:
	s.yuz(Sur.yer(cer, 0, -2.3, 0.0), en, 2.3)
	var n := maxi(1, roundi(en / 6.0))
	for i in n:
		s.koy("kiyi_midye60", Sur.olcekli(Sur.yer(cer, -en * 0.5 + (i + 0.5) * en / n, -0.7, 0.03), Vector3(en / n / 6.0, 1, 1)))


static func _gecit(s: Sur, cer: Transform3D, T: float) -> void:
	var o := Vector3(3.6 / 3.4, 5.5 / 6.0, 1.0)
	s.koy("kiyi_kapi_tek", Sur.olcekli(cer, o), 0.5)
	s.koy("kiyi_kapi_tek", Sur.olcekli(Sur.yer(cer, 0, 0, -T, 180.0), o), 0.5)
	s.koy("kiyi_gecit", Sur.olcekli(cer, Vector3(o.x, o.y, T / 7.0)), 0.5)
	for x: float in [-1.74, 1.74]:
		s.koy("kiyi_kanat", Sur.olcekli(Sur.yer(cer, x, 0.0, -0.72, 90.0), Vector3(1, o.y, 1)), 0.5)


## 4b'nin yürünen zinciri: z 34 → 2, basılan üst y ≈ 0,67 (eski kütüklerin üstü)
static func zincir_4b(kok: Node3D) -> void:
	var s := Sur.new(44)
	for i in 3:
		s.koy("zincir_12m", Sur.olcekli(Transform3D(Basis.IDENTITY, Vector3(0, 0.12, 34.0 - i * 10.667)), Vector3(1, 1, 10.667 / 12.0)), 0.5)
	s.koy("kiyi_baba_b", Sur.olcekli(Transform3D(Basis.IDENTITY, Vector3(0.9, 0.7, -0.5)), Vector3.ONE * 1.8), 0.5)
	Kur.diz(_dugum(kok, "S2Zincir"), s.dizim)


## 4b dünyasız kurulur: eşya ve ışık düğümü de buradan
static func yalniz(kok: Node3D) -> void:
	var d := Diz.new(SEMT, 171)
	d.eski = true
	d.zemin = func(_x: float, _z: float) -> float: return 0.0
	_esya(d)
	d.bitir(_dugum(kok, "S2Esya"))
	kok.add_child(Kur.Isik.new())


## Rıhtımın eşyası: eski fıçı, ağ, sepet ve kayıkların yerinde; yol (z −1,6…−0,6) açık
static func _esya(d: Diz) -> void:
	Kiyi.hazirla()
	for q: Array in [["s2_fici", 3.0, -2.5, 0.0], ["s2_fici", 3.75, -2.7, 40.0], ["s2_fici_kucuk", 2.4, -2.75, 0.0], ["s2_fici", 8.5, -2.5, 80.0], ["s2_amfora", 9.1, -2.8, 0.0], ["s2_amfora", 9.4, -2.6, 70.0],
			["s2_ag_yigin", 6.0, -2.55, 12.0], ["s2_halat", 10.0, -0.75, 0.0], ["s2_halat", 4.6, -2.7, 0.0], ["s2_balik_kasa", 7.2, -2.7, 5.0], ["esya_sepet_a", 1.4, -2.8, 30.0], ["s2_cuval", -0.4, -2.8, 90.0],
			["s2_cuval", 0.6, -2.8, 0.0], ["esya_sepet_a", 14.5, -2.85, 200.0], ["s2_halat", 18.4, -2.7, 0.0], ["s2_fici", 19.4, -2.75, 0.0], ["esya_kup_a", -1.6, -2.8, 0.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"y": 0.71})
	for q: Array in [[7.0, 1.9, 84.0], [13.0, 2.1, 97.0], [-14.5, 2.4, 80.0]]:
		d.koy("galata_kayik", q[0], q[1], q[2], {"y": 0.02, "olcek": 0.92})
	for q: Array in [[-12.0, 0.0], [24.5, 0.0], [36.0, 0.0], [51.0, 0.0]]:
		d.koy("kapari_a", q[0], -3.15, 0.0, {"y": 6.4 + absf(q[0]) * 0.05, "olcek": 1.2})


# ---------------------------------------------------------------- HornWorld (dünya koordinatı)

## Zincir, Eugenios kulesi ve ardındaki karakalar. gemiler: [[tür, Transform3D]] (eski ızgaranın yerleri)
static func zincir(kok: Node3D, b: Vector3, gemiler: Array) -> void:
	var s := Sur.new(371)
	var kt := Transform3D(Basis(Vector3.UP, PI * 0.5), KULE)
	s.koy("eugenios_kulesi", kt, 0.5)
	s.koy("zincir_ucu", kt, 0.5)
	s.koy("cikrik_evi", kt * Transform3D(Basis.IDENTITY, Vector3(8.75, 0.4, -6.75)), 0.5)
	var a := kt * Vector3(0, 0, -13.75)
	b.y = a.y
	var L := a.distance_to(b)
	var n := roundi(L / 12.0)
	var bas := Basis(Vector3.UP, atan2(a.x - b.x, a.z - b.z))
	for i in n:
		s.koy("zincir_12m", Sur.olcekli(Transform3D(bas, a.lerp(b, float(i) / n) + Vector3(0, 0.2, 0)), Vector3(1, 1, L / n / 12.0)))
		if i % 2 == 1:
			s.koy("zincir_kazik", Transform3D(bas, a.lerp(b, (i + 0.75) / n) + Vector3(0, 0.2, 0)))
	for q: Array in gemiler:
		var xf := q[1] as Transform3D
		s.koy("kiyi_karaka", xf, 0.4 if q[0] == "carrack_genoa" else 0.6)
		s.koy("kiyi_karaka_yelken_sarili", xf)
	var k := _dugum(kok, "S2ZincirDunya")
	Kur.diz(k, s.dizim)


## Bölümün sur kesiminin iki yanındaki kıyı suru. parca: [[u0, u1, tepe, yan, kapı mı]], kule: [[yer, tepe, yaw]]
static func kiyi_suru(kok: Node3D, parca: Array, kule: Array) -> void:
	var s := Sur.new(495)
	var su := -1.6
	for q: Array in parca:
		var u0: Vector3 = q[0]
		var u1: Vector3 = q[1]
		var en := u0.distance_to(u1)
		if en < 0.5:
			continue
		var m := (u0 + u1) * 0.5
		var cer := Transform3D(Basis(Vector3.UP, atan2((q[3] as Vector3).x, (q[3] as Vector3).z)), Vector3(m.x, su + 0.7, m.z))
		var on := Sur.yer(cer, 0, 0, 1.5)
		var H: float = q[2] - cer.origin.y
		var bo: Array = [[-2.65, 2.65, 0.0, 5.9]] if q[4] else []
		if q[4]:
			s.koy("kiyi_kapi_tek", on, 0.5)
			s.koy("kiyi_kapi_tek", Sur.yer(cer, 0, 0, -1.5, 180.0), 0.5)
			s.koy("kiyi_gecit", Sur.olcekli(on, Vector3(1, 1, 3.0 / 7.0)), 0.5)
		s.yuz(on, en, H, {"bosluk": bo})
		s.yuz(Sur.yer(cer, 0, 0, -1.5, 180.0), en, H, {"bosluk": bo})
		s.silme(on, en, H - 0.1)
		s.ust(on, en, H, 3.0)
		s.dis(on, en, H)
		s.yuz(Sur.yer(on, 0, -2.3, 0), en, 2.3)
	for q: Array in kule:
		var p: Vector3 = q[0]
		s.kule(Transform3D(Basis(Vector3.UP, q[2]), Vector3(p.x, su - 1.4, p.z)), 8.0, 8.0, float(q[1]) - su + 1.4, {"silme": float(q[1]) - su - 2.0})
	Kur.diz(_dugum(kok, "S2KiyiSuru"), s.dizim, UZAK_HUCRE)


# ---------------------------------------------------------------- ufuktaki şehir (HornWorld._city_east, _porticoes)

## Oynanmayan uzak dizimler: iri hücre, az düğüm
const UZAK_HUCRE := [48.0, 144.0, 400.0]
const SEHIR := ["kilise_hac", "kilise_tek", "carsi_revak30_a", "carsi_revak30_kr", "carsi_revak_sutun_a"]

static func sehir_hazir() -> bool:
	return Kit.eksik(SEMT, SEHIR) == ""


## Blok içi mahalle kiliseleri. L: [[yer, eski ölçü r (5–8,5 m)]]; r büyükse kubbeli haç planlı, küçükse tek nefli. Yön yerinden gelir (eskisi gibi)
static func kiliseler(kok: Node3D, L: Array) -> void:
	var s := Sur.new(344)
	for q: Array in L:
		var p: Vector3 = q[0]
		var r: float = q[1]
		var yaw := fposmod(p.x * 0.37 + p.z * 0.11, 1.0) * 0.6 - 0.3
		var hac := r > 6.2
		var o := r / 6.6 if hac else r / 3.6
		s.koy("kilise_hac" if hac else "kilise_tek", Sur.olcekli(Transform3D(Basis(Vector3.UP, yaw), p), Vector3.ONE * o), fposmod(p.x * 0.013 - p.z * 0.007, 1.0))
	Kur.diz(_dugum(kok, "S2Kiliseler"), s.dizim, UZAK_HUCRE)


## Mese'nin revakları: 4,5 m'lik gözler (P20 revağı 1,5 kat). L: [[sütun yerleri, yoldan dışa yön]]
static func revak(kok: Node3D, L: Array) -> void:
	var s := Sur.new(343)
	for q: Array in L:
		var run: Array = q[0]
		var dis := Vector3((q[1] as Vector2).x, 0, (q[1] as Vector2).y)
		if run.size() < 2:
			continue
		var bas := Basis(Vector3.UP, atan2(-dis.x, -dis.z))
		for i in run.size():
			var p: Vector3 = run[i]
			var ust := maxf(p.y, maxf((run[maxi(i - 1, 0)] as Vector3).y, (run[mini(i + 1, run.size() - 1)] as Vector3).y))
			s.koy("carsi_revak_sutun_a", Sur.olcekli(Transform3D(bas, p), Vector3(1.5, (4.2 + ust - p.y) / 2.8, 1.5)), 0.5)
			if i + 1 < run.size():
				var u: Vector3 = run[i + 1]
				var bp := p if bas.x.dot(u - p) > 0.0 else u
				s.koy("carsi_revak30_kr" if (i * 7 + run.size()) % 9 == 0 else "carsi_revak30_a",
					Sur.olcekli(Transform3D(bas, Vector3(bp.x, maxf(p.y, u.y), bp.z) + dis * 3.9), Vector3.ONE * 1.5), 0.5)
	Kur.diz(_dugum(kok, "S2Revak"), s.dizim, UZAK_HUCRE)
