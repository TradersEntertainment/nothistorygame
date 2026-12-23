extends RefCounted
## Perama: Galata'ya geçiş iskelesi ve balık pazarı. Eski ticaret rıhtımı (halic_iskele) kitin taşıyla ve ahşap iskeleleriyle giydirilir; sur dibinden oraya kadar taş düzlük,
## üstünde karşılıklı balık tezgâhları, kuruyan ağlar; iskelelerin iki yanında sırasını bekleyen kayıklar. Kapının içinde kuyulu küçük meydan ve balıkçı evleri.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Perama"
const PARCA := ["kiyi_rihtim60_a", "kiyi_midye60", "kiyi_baba_a", "kiyi_halka", "kiyi_basamak20", "carsi_tezgah20_a", "carsi_tente24_a", "carsi_asili_balik", "galata_kayik", "galata_tekne", "koy_balikci", "ev_22_dukkan", "ev_31_dukkan",
	"ev_50_sira", "yol_ara25_a", "yol_avlu25", "yol_yokus25_a", "kiyi_dip31_a", "kiyi_ust31", "esya_sepet_a", "galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]
const GIZLE := ["halic_iskele"]          # aynı yere aynı ölçüde kit parçası konur; çarpışma eskisinin
## Rıhtım: sur dibi (güney) → ahşap iskelenin kenarı (kuzey)
const X0 := -374.0
const X1 := -336.0
const Z0 := -393.6
const Z1 := -378.6


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 1453)
	Kiyi.rihtim(d, Kiyi.Cer.new(Vector2((X0 + X1) * 0.5, Z0), 0.0), (X0 - X1) * 0.5, (X1 - X0) * 0.5, 0.0, Z1 - Z0)
	_iskele(d)
	_pazar(d)
	_kayik(d)
	_ic(d)
	d.bitir(ebeveyn)


## Eski rıhtım 88 × 6 m (x −402…−314, z −399,6…−393,6, üstü 0,4), beş ahşap iskele, iki çıkrıklı vinç, yük yığınları
static func _iskele(d: Diz) -> void:
	for i in 15:
		var o := Vector3(88.0 / 15.0 / 6.0, 1, 1.22)
		var x := -402.16 + 88.0 / 15.0 * (i + 0.5)
		d.koy("kiyi_rihtim60_" + ["a", "b", "c", "d"][d.r.randi() % 4], x, -399.6, 180.0, {"y": 0.0, "olcek": o, "ton": 0.4 + 0.2 * d.r.randf()})
		d.koy("kiyi_midye60", x, -399.66, 180.0, {"y": 0.0, "olcek": Vector3(o.x, 1, 1)})
	for q: Array in [[-393.3, 1], [-375.7, 3], [-358.1, 1], [-340.5, 1], [-322.9, 2]]:          # ikisinin ucu demirli geminin altında kalır: kısa
		for k in int(q[1]):
			d.koy("s2_iskele", float(q[0]) + 1.2, -402.6 - 6.0 * k, 90.0, {"y": -0.08, "olcek": Vector3(1, 1, 0.6)})
	for x: float in [-384.6, -331.8]:
		d.koy("galata_vinc", x, -397.6, 180.0, {"y": 0.41})
	for q: Array in [["s2_yuk_a", -369.2, -397.7, 0.0], ["s2_yuk_b", -316.4, -397.3, 90.0], ["s2_yuk_c", -348.5, -397.4, 0.0], ["s2_balya", -348.5, -395.6, 90.0], ["s2_balya", -398.7, -397.0, 0.0], ["s2_yuk_e", -324.6, -396.0, 20.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"y": 0.41})
	for x: float in [-399.0, -388.8, -379.8, -371.4, -353.4, -345.0, -336.2, -327.4, -318.6]:
		d.koy("kiyi_baba_" + ["a", "b"][int(absf(x)) % 2], x, -399.1, 180.0, {"y": 0.41})


## Balık tezgâhları iki sıra karşılıklı; kapı ekseni (x −355…−347) boş
static func _pazar(d: Diz) -> void:
	if not Diz.Bayrak.arsa_acik():
		return
	for i in 10:
		var on := i < 5
		var x: float = [-370.0, -366.8, -363.6, -360.4, -344.4][i % 5] + (0.0 if on else 0.5)
		if i % 5 == 4 and not on:
			x = -341.2
		var z := -389.4 if on else -384.0
		var don := 0.0 if on else 180.0
		tezgah(d, x, z, don, 0.41, i)
	for q: Array in [["s2_fici_kucuk", -358.4, -389.0], ["s2_fici_kucuk", -357.7, -388.6], ["s2_fici", -339.6, -388.8], ["s2_fici", -338.9, -389.4], ["s2_fici_kucuk", -372.2, -386.2], ["s2_fici", -372.4, -387.2], ["s2_halat", -345.4, -392.4], ["s2_halat", -368.4, -392.6],
			["s2_ag_yigin", -340.0, -391.6], ["s2_ag_yigin", -372.0, -390.6]]:
		d.koy(q[0], q[1], q[2], 37.0 * q[1], {"y": 0.41})
	d.koy("s2_ag_direk", -342.0, -381.6, 4.0, {"y": 0.40})
	d.koy("s2_ag_direk", -363.0, -381.0, 178.0, {"y": 0.40})
	d.koy("s2_ag_kuru", -338.4, -384.8, 80.0, {"y": 0.40})
	d.koy("s2_yuk_b", -346.0, -386.4, 80.0, {"y": 0.41, "carp": "ekle", "su": true})
	d.koy("s2_tezgah_kuru", -357.0, -384.6, 200.0, {"y": 0.41})
	for x: float in [-372.6, -362.0, -341.0, -337.4]:
		d.koy("kiyi_baba_a", x, -394.2, 180.0, {"y": 0.41})
	d.hayvan("esek", -356.0, -386.6, 170.0, "dur")
	d.hayvan("kopek", -346.4, -383.2, 60.0, "yat")


## Balık tezgâhı: tezgâh, gölgelik, asılı balık, küfe, yarım fıçı
static func tezgah(d: Diz, x: float, z: float, don: float, y: float, i: int) -> void:
	if not Diz.Bayrak.arsa_acik():
		return
	var b := Basis(Vector3.UP, deg_to_rad(don))
	var p := func(a: float, c: float) -> Vector2: return Vector2(x + b.x.x * a + b.z.x * c, z + b.x.z * a + b.z.z * c)
	var o := {"y": y} if y > -90.0 else {"egik": true}
	d.koy("carsi_tezgah20_" + ["a", "b", "c", "d"][i % 4], x, z, don, o.merged({"carp": "ekle", "su": o.has("y")}))
	d.koy("carsi_tente24_" + ["b", "c", "a", "d"][i % 4], x, z, don, o)
	for a: float in [-0.7, 0.0, 0.7]:
		var w: Vector2 = p.call(a, 1.15)
		d.koy("carsi_asili_balik", w.x, w.y, don, {"y": (y if y > -90.0 else d.h(w.x, w.y)) + 2.02})
	var k: Vector2 = p.call(1.35, 0.5)
	d.koy(["esya_sepet_a", "s2_fici_yarim", "esya_sepet_b"][i % 3], k.x, k.y, 50.0 * i, {"y": y} if y > -90.0 else {})


## Kayık sırası: iskelelerin yanında burnu rıhtımda bekleyenler; iç havuzda çamura çekilmiş, onarım gören birkaçı
static func _kayik(d: Diz) -> void:
	for x: float in [-390.6, -387.9, -382.6, -379.9, -377.9, -373.4, -330.4, -327.8, -325.2, -320.4, -317.7, -315.0]:
		d.koy("galata_kayik", x, -403.9 - d.r.randf_range(0.0, 0.7), 180.0 * (d.r.randi() % 2) + d.r.randf_range(-6, 6), {"y": 0.02})
	for i in 4:
		d.koy("kiyi_camur60", -398.6 + 6.0 * i, -384.6, 180.0, {"y": 0.0})
	for q: Array in [[-380.0, -384.6, 12.0], [-384.4, -384.2, -6.0], [-388.6, -385.0, 20.0]]:
		d.koy("galata_kayik", q[0], q[1], q[2], {"y": 0.36})
	for q: Array in [[-377.4, -389.4, 4.0], [-332.6, -390.0, 176.0], [-329.6, -389.6, 6.0], [-326.4, -390.2, -5.0]]:
		d.koy("galata_kayik", q[0], q[1], q[2], {"y": 0.02})
	d.koy("kiyi_basamak20", X0, -383.6, 270.0, {"y": 0.0, "arsa": true})
	d.koy("kiyi_basamak20", X1, -383.6, 90.0, {"y": 0.0, "arsa": true})


## Kapının içi: meydan, tezgâhlar, balıkçı evleri
static func _ic(d: Diz) -> void:
	d.meydan(-347.0, -361.0, 13.0, 12.5, 0.0, {"seyrek": 0.04, "delik": 0.9})
	for q: Array in [[-341.8, -357.4, 270.0, 1], [-341.8, -361.0, 270.0, 2], [-352.6, -355.8, 0.0, 3], [-349.2, -355.6, 0.0, 0]]:
		tezgah(d, q[0], q[1], q[2], -99.0, q[3])
	d.koy("s2_ag_direk", -338.0, -367.6, 178.0, {"otur": "min"})
	for q: Array in [["ev_31_dukkan", -333.4, -358.4, 270.0], ["ev_50_sira", -326.0, -350.6, 215.0]]:
		d.ev(q[0], q[1], q[2], q[3])
	d.koy("koy_balikci", -374.0, -366.8, 0.0, {"carp": "ekle", "dy": 0.25})
	d.koy("s2_ag_direk", -366.0, -367.4, 5.0, {"otur": "min"})
	for q: Array in [["s2_fici", -351.8, -366.8], ["s2_fici_kucuk", -351.0, -367.2], ["s2_kup_buyuk", -340.6, -364.8], ["esya_sepet_a", -345.0, -365.8], ["esya_sepet_b", -341.0, -353.8], ["s2_halat", -363.6, -365.6]]:
		d.koy(q[0], q[1], q[2], 40.0)
	d.bitki("dut", -339.4, -352.0)
	d.bitki("incir", -330.6, -364.0)
	d.suru("tavuk", -338.0, -355.0, 1.6, 4)
