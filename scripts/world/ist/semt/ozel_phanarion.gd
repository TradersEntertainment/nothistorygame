extends RefCounted
## Phanarion: adını veren fener kulesi, sur köşesinin önünde suyun içinde kayalar üstünde durur; kapının önünde su basamaklı rıhtım, içeride dik basamaklı sokaklar.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const Sur := preload("res://scripts/world/ist/semt/s2_sur.gd")
const SEMT := "Phanarion"
const PARCA := ["kiyi_yuz31_a", "kiyi_yuz31_b", "kiyi_yuz31_c", "kiyi_yuz31_m", "kiyi_dip31_a", "kiyi_dip31_b", "kiyi_kose30_a", "kiyi_kose30_b", "kiyi_silme31", "kiyi_etek31", "kiyi_ust31", "kiyi_dis15_a", "kiyi_dis15_b", "kiyi_dis15_c", "kiyi_kapi_tek", "kiyi_kapi_uclu", "kiyi_kapi_mermer", "kiyi_kapi_orulu", "kiyi_gecit", "kiyi_kanat", "kiyi_rihtim60_a", "kiyi_rihtim60_b", "kiyi_rihtim60_c", "kiyi_rihtim60_d", "kiyi_baba_a", "kiyi_baba_b", "kiyi_halka", "kiyi_fener_basi", "kiyi_basamak20", "kiyi_midye60", "kiyi_camur60", "kiyi_gomulu60", "kiyi_fener_basi", "kiyi_basamak20", "uskudar_kiyi", "galata_kayik", "galata_tekne", "ev_55_sira", "ev_50_sira", "ev_56_sira", "ev_13_sira", "ev_9_sira", "yol_ara25_a", "yol_yokus25_a", "su_kuyu_b", "galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]
const FENER := Vector2(-810.5, -856.0)
const KAPI := Vector2(-822.645, -802.158)          # halic_fener; deniz yönü 119,8°


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 2480)
	_fener(d)
	_rihtim(d)
	_kol(d)
	_ic(d)
	d.sokaklar(-858.0, -836.0, 30.0, "ara", {"dik": 0.12, "seyrek": 0.02})
	d.bitir(ebeveyn)


## Sudaki kule: 6,6 m kare, tepesinde kafesli fener odası; dibinde kaya ve su basamağı
static func _fener(d: Diz) -> void:
	if not Diz.Bayrak.arsa_acik():
		return
	var s := Sur.new(385)
	var cer := Transform3D(Basis(Vector3.UP, deg_to_rad(28.0)), Vector3(FENER.x, -3.0, FENER.y))
	s.kule(cer, 6.6, 6.6, 16.2, {"silme": 14.6})
	for i in 4:
		var c := cer * Transform3D(Basis(Vector3.UP, PI * 0.5 * i), Vector3.ZERO) * Transform3D(Basis.IDENTITY, Vector3(0, 0, 3.3))
		s.silme(c, 6.6, 7.4)
		s.koy("kiyi_midye60", Sur.olcekli(c * Transform3D(Basis.IDENTITY, Vector3(0, 3.0, 0.03)), Vector3(1.08, 1, 1)))
	d.dizim.append_array(s.dizim)
	d.koy("kiyi_fener_basi", FENER.x, FENER.y, 28.0, {"y": 13.2, "olcek": 1.75, "ton": 0.5})
	d.koy("esya_mesale_ayak", FENER.x, FENER.y, 0.0, {"y": 14.6, "olcek": 1.7})          # sepette yanan ateş
	for i in 9:
		var a := TAU * i / 9.0
		if i == 7:
			continue
		var r := 4.9 + 0.5 * (i % 2)
		d.koy("uskudar_kiyi", FENER.x + cos(a) * r, FENER.y + sin(a) * r, rad_to_deg(PI * 0.5 - a), {"y": -0.05 - 0.15 * (i % 3), "olcek": Vector3(0.36, 0.95, 1.25)})
	var b := Kiyi.Cer.new(FENER, deg_to_rad(28.0))
	var m := b.p(0.0, 3.4)
	d.koy("kiyi_basamak20", m.x, m.y, b.yon(0.0), {"y": 0.0, "olcek": Vector3(1.4, 1, 1)})
	d.govde.append({"id": "Phanarion_fener", "xf": Transform3D(cer.basis, Vector3(FENER.x, 5.0, FENER.y)), "boy": Vector3(6.7, 16.0, 6.7), "su": true})
	var k := b.p(3.6, 9.6)
	d.koy("galata_kayik", k.x, k.y, b.yon(70.0), {"y": 0.02})


## Sur boyunca kuleye uzanan dar taş rıhtım; ucunda geniş su basamağı ve kuleye giden kayık
static func _kol(d: Diz) -> void:
	if not Diz.Bayrak.arsa_acik():
		return
	var c := Kiyi.Cer.new(Vector2(-824.4, -831.0), deg_to_rad(95.0 - 180.0))
	Kiyi.rihtim(d, c, -11.6, 14.0, -5.6, 0.4)
	for i in 3:
		var p := c.p(-11.6, -4.4 + 2.0 * i)
		d.koy("kiyi_basamak20", p.x, p.y, c.yon(270.0), {"y": 0.0})
	for a: float in [-4.0, -1.4]:
		var p := c.p(a, -5.6)
		d.koy("kiyi_basamak20", p.x, p.y, c.yon(180.0), {"y": 0.0})
	for q: Array in [["kiyi_baba_b", -10.6, -5.0], ["kiyi_baba_b", 1.6, -5.0], ["kiyi_baba_b", 8.0, -5.0], ["s2_fici", 5.4, -0.9], ["s2_fici", 6.2, -0.8], ["s2_fici_kucuk", 5.8, -1.5], ["s2_halat", -9.4, -4.2], ["s2_kup_buyuk", -7.2, -0.6], ["s2_kup_kucuk", -6.5, -0.7], ["esya_sepet_b", 7.4, -1.4], ["s2_ag_yigin", 10.4, -1.2]]:
		var p := c.p(q[1], q[2])
		d.koy(q[0], p.x, p.y, 57.0 * q[1], {"y": 0.41})
	for q: Array in [[-7.4, -7.4, 84.0], [4.4, -7.6, 96.0], [10.4, -8.0, 88.0]]:
		var p := c.p(q[0], q[1])
		d.koy("galata_kayik", p.x, p.y, c.yon(q[2]), {"y": 0.02})


static func _rihtim(d: Diz) -> void:
	if not Diz.Bayrak.arsa_acik():
		return
	var c := Kiyi.Cer.new(KAPI, deg_to_rad(119.8 - 180.0))
	Kiyi.rihtim(d, c, -14.0, 8.0, -10.4, -3.4)
	for a: float in [-8.0, -5.2, 5.4]:
		var p := c.p(a, -10.4)
		d.koy("kiyi_basamak20", p.x, p.y, c.yon(180.0), {"y": 0.0})
	for q: Array in [["s2_yuk_a", -9.8, -5.0, 0.0], ["s2_yuk_c", 5.0, -5.0, 10.0]]:
		var p := c.p(q[1], q[2])
		d.koy(q[0], p.x, p.y, c.yon(q[3]), {"y": 0.41, "carp": "ekle", "su": true})
	for q: Array in [["s2_fici", -7.0, -4.6], ["s2_halat", 7.4, -9.0], ["s2_ag_yigin", -12.4, -8.8], ["esya_sepet_a", -11.0, -7.0], ["esya_sepet_b", 2.4, -4.6], ["s2_kup_buyuk", 7.2, -4.4]]:
		var p := c.p(q[1], q[2])
		d.koy(q[0], p.x, p.y, 40.0 * q[1], {"y": 0.41})
	for a: float in [-12.6, -2.0, 2.4, 7.2]:
		var p := c.p(a, -9.8)
		d.koy("kiyi_baba_b", p.x, p.y, c.yon(180.0), {"y": 0.41})
	for q: Array in [[-6.6, -14.8, 88.0], [0.6, -14.2, 5.0], [3.4, -14.6, -6.0], [9.8, -13.0, 92.0]]:
		var p := c.p(q[0], q[1])
		d.koy("galata_kayik", p.x, p.y, c.yon(q[2]), {"y": 0.02})
	var t := c.p(24.0, -13.6)
	d.koy("galata_tekne", t.x, t.y, c.yon(92.0), {"y": 0.0})
	var h := c.p(2.0, -6.4)
	d.hayvan("esek", h.x, h.y, 210.0, "dur")


## Sur dibi evleri ve dik sokak
static func _ic(d: Diz) -> void:
	d.sira([Vector2(-886.6, -855.3), Vector2(-866.0, -844.6)], ["ev_55_sira", "ev_13_sira", "ev_56_sira", "ev_50_sira"], 1, {"cek": 0.6, "bosluk": [0.1, 1.2]})
	for q: Array in [["ev_55_sira", -845.6, -836.6, 218.0], ["ev_56_sira", -843.6, -823.6, 270.0]]:
		d.ev(q[0], q[1], q[2], q[3])
	d.koy("su_kuyu_b", -857.6, -848.8, 20.0, {"carp": "ekle"})
	for q: Array in [["s2_kup_buyuk", -849.8, -838.4], ["s2_kup_kucuk", -849.2, -839.0], ["esya_sepet_a", -856.0, -847.6], ["s2_fici", -841.6, -833.4]]:
		d.koy(q[0], q[1], q[2], 30.0)
	for q: Array in [["incir", -872.0, -846.4], ["asma", -848.0, -833.0], ["servi", -892.0, -851.6], ["nar", -846.4, -818.0], ["dut", -846.0, -810.0]]:
		d.bitki(q[0], q[1], q[2])
	d.serp(["ot_a", "ot_b", "ot_c", "gelincik"], -882.0, -850.0, 6.0, 16, 0.8)
	d.serp(["ot_a", "ot_b", "ot_c", "papatya"], -846.0, -814.0, 6.0, 18, 0.8)
	d.suru("tavuk", -870.0, -845.4, 1.4, 4)
	d.hayvan("kopek", -855.0, -845.6, 80.0, "yat")
