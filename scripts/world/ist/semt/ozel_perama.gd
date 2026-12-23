extends RefCounted
## Perama: Galata'ya geçiş iskelesi ve balık pazarı. Sur dibinden ahşap iskeleye (halic_iskele) taş rıhtım, üstünde karşılıklı balık tezgâhları, kuruyan ağlar;
## iki yanındaki havuzda sırasını bekleyen kayıklar. Kapının içinde kuyulu küçük meydan ve balıkçı evleri.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Perama"
const PARCA := ["kiyi_rihtim60_a", "kiyi_midye60", "kiyi_baba_a", "kiyi_halka", "kiyi_basamak20", "carsi_tezgah20_a", "carsi_tente24_a", "carsi_asili_balik", "galata_kayik", "galata_tekne", "koy_balikci", "ev_22_dukkan", "ev_31_dukkan",
	"ev_50_sira", "yol_ara25_a", "yol_avlu25", "yol_yokus25_a", "kiyi_dip31_a", "kiyi_ust31", "esya_sepet_a", "galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]
## Rıhtım: sur dibi (güney) → ahşap iskelenin kenarı (kuzey)
const X0 := -374.0
const X1 := -336.0
const Z0 := -393.6
const Z1 := -378.6


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 1453)
	Kiyi.rihtim(d, Kiyi.Cer.new(Vector2((X0 + X1) * 0.5, Z0), 0.0), (X0 - X1) * 0.5, (X1 - X0) * 0.5, 0.0, Z1 - Z0)
	_pazar(d)
	_kayik(d)
	_ic(d)
	d.bitir(ebeveyn)


## Balık tezgâhları iki sıra karşılıklı; kapı ekseni (x −355…−347) boş
static func _pazar(d: Diz) -> void:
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
	d.koy("s2_yuk_b", -346.0, -386.4, 80.0, {"y": 0.41, "carp": "ekle"})
	d.koy("s2_tezgah_kuru", -357.0, -384.6, 200.0, {"y": 0.41})
	for x: float in [-372.6, -362.0, -341.0, -337.4]:
		d.koy("kiyi_baba_a", x, -392.9, 180.0, {"y": 0.41})
	d.hayvan("esek", -356.0, -386.6, 170.0, "dur")
	d.hayvan("kopek", -346.4, -383.2, 60.0, "yat")


## Balık tezgâhı: tezgâh, gölgelik, asılı balık, küfe, yarım fıçı
static func tezgah(d: Diz, x: float, z: float, don: float, y: float, i: int) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(don))
	var p := func(a: float, c: float) -> Vector2: return Vector2(x + b.x.x * a + b.z.x * c, z + b.x.z * a + b.z.z * c)
	var o := {"y": y} if y > -90.0 else {"egik": true}
	d.koy("carsi_tezgah20_" + ["a", "b", "c", "d"][i % 4], x, z, don, o.merged({"carp": "ekle"}))
	d.koy("carsi_tente24_" + ["b", "c", "a", "d"][i % 4], x, z, don, o)
	for a: float in [-0.7, 0.0, 0.7]:
		var w: Vector2 = p.call(a, 1.15)
		d.koy("carsi_asili_balik", w.x, w.y, don, {"y": (y if y > -90.0 else d.h(w.x, w.y)) + 2.02})
	var k: Vector2 = p.call(1.35, 0.5)
	d.koy(["esya_sepet_a", "s2_fici_yarim", "esya_sepet_b"][i % 3], k.x, k.y, 50.0 * i, {"y": y} if y > -90.0 else {})


## İki yan havuzda bekleyen kayıklar, bir yük teknesi
static func _kayik(d: Diz) -> void:
	for i in 8:
		d.koy("galata_kayik", -377.0 - 2.7 * i, -389.4 + 0.5 * (i % 3), (180.0 if i % 4 == 1 else 0.0) + d.r.randf_range(-7, 7), {"y": 0.02})
	for i in 4:
		d.koy("galata_kayik", -333.0 + 2.8 * i, -390.4 + 0.5 * (i % 2), d.r.randf_range(-8, 8), {"y": 0.02})
	for q: Array in [[-378.6, -402.6, 95.0], [-328.0, -402.8, 268.0], [-321.0, -402.4, 90.0]]:
		d.koy("galata_kayik", q[0], q[1], q[2], {"y": 0.02})
	d.koy("kiyi_basamak20", X0, -383.6, 270.0, {"y": 0.0})
	d.koy("kiyi_basamak20", X1, -383.6, 90.0, {"y": 0.0})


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
