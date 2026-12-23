extends RefCounted
## Amalfi mahallesi: badanalı, düz damlı, dış merdivenli evler dik ve basamaklı bir sokağın iki yanında; kasnaklı kubbeli küçük beyaz şapel ve taş meydanı;
## aralarda kuru duvarlı narenciye sekileri, asma çardakları, damda ve eşikte küpler. Eski ev kutusu (halic_pisa_amalfi EvAlt) şapelin içinde kalır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Amalfi"
const PARCA := ["amalfi_sapeli", "yol_ara25_a", "yol_avlu25", "yol_yokus25_a", "kiyi_dip31_a", "kiyi_ust31", "esya_cardak_asma", "su_yalak_a", "ayva_a", "nar_a", "asma_a", "su_kuyu_b",
	"galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]
const O := Vector2(-297.0, -305.0)
const YAW := -0.52
## [parça, a, b, bakış (yerel: 0 yukarı, 90 doğu, 180 deniz, 270 batı)]
const EV := [
	["s2_akev_c", -24.5, -16.5, 0], ["s2_akev_b", -14.2, -15.6, 0], ["s2_akev_a", -5.4, -15.8, 90], ["s2_akev_c", 10.6, -16.0, 0], ["s2_akev_a", 20.0, -17.0, 0], ["s2_akev_b", 28.6, -15.6, 270],
	["s2_akev_b", -25.4, -2.6, 180], ["s2_akev_a", -17.6, -2.2, 180], ["s2_akev_c", -6.2, -1.6, 180], ["s2_akev_a", 29.4, -1.4, 270], ["s2_akev_b", 11.6, -2.6, 180],
	["s2_akev_a", -26.6, 14.6, 180], ["s2_akev_c", -16.4, 13.8, 180], ["s2_akev_b", -5.6, 13.0, 90], ["s2_akev_c", 31.0, 13.6, 270],
	["s2_akev_b", -21.0, 26.6, 180], ["s2_akev_a", -7.6, 25.0, 90], ["s2_akev_b", 24.6, 26.8, 180]]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 1080)
	var c := Kiyi.Cer.new(O, YAW)
	var dn := c.yon(180.0)
	# ------------------------------------------------ basamaklı ana sokak, iki yan yol, meydan
	d.sokak(c.yol([[1.6, -27], [1.6, -9], [3.4, 6], [3.0, 30]]), "basamak", {"serit": 2})
	d.sokak(c.yol([[-30, -9.0], [0.4, -9.2]]), "ara", {"serit": 1})
	d.sokak(c.yol([[3.4, -9.4], [36, -9.0]]), "ara", {"serit": 1})
	d.sokak(c.yol([[-31, 6.4], [2.0, 6.0]]), "ara", {"serit": 1})
	var m := c.p(16.6, 6.2)
	d.meydan(m.x, m.y, 20.0, 9.0, c.yon(0.0), {"seyrek": 0.0})
	# ------------------------------------------------ şapel ve evler
	var s := c.p(17.5, 16.0)
	Kiyi.p17(d, "amalfi_sapeli", s.x, s.y, dn, {"kati": true, "ton": 0.8})
	for e: Array in EV:
		var p := c.p(e[1], e[2])
		d.ev(e[0], p.x, p.y, c.yon(float(e[3])), {"ton": 0.35 + 0.5 * d.r.randf()})
	# ------------------------------------------------ seki: kuru duvar ve narenciye
	for q: Array in [[[5.4, -23.4], [34, -22.6]], [[-31, 8.4], [-10.0, 8.2]], [[-12.6, 19.6], [-1.6, 19.4]], [[22.6, 9.8], [26.6, 9.8]]]:
		d.tas_duvar(c.yol(q), 0.75, 0.45)
	for t: Array in [["ayva", 8.6, -25.6], ["nar", 13.2, -25.4], ["ayva", 18.0, -25.4], ["ayva", 23.0, -25.0],
			["nar", 28.0, -24.8], ["ayva", -28.6, 9.6], ["nar", -12.0, 21.8], ["ayva", 9.8, 24.0], ["ayva", 14.6, 25.4], ["nar", 19.0, 24.8], ["servi", 28.4, 8.6], ["servi", 9.0, 22.0], ["zeytin", -14.0, 31.0], ["zeytin", 33.0, 24.0]]:
		var p := c.p(t[1], t[2])
		d.bitki(t[0], p.x, p.y, {"olcek": 0.85 if t[0] in ["ayva", "nar"] else 1.0})
	# ------------------------------------------------ çardak, asma, küp, bez, hayvan
	for t: Array in [["esya_cardak_asma", -6.2, -6.4, 180.0], ["esya_cardak_asma", -16.4, 8.6, 180.0], ["esya_cardak_asma", 10.6, -11.4, 0.0], ["esya_cardak_asma", 24.6, 13.6, 270.0]]:
		var p := c.p(t[1], t[2])
		d.koy(t[0], p.x, p.y, c.yon(t[3]))
	for t: Array in [["s2_kup_buyuk", 7.8, 9.6], ["s2_kup_kucuk", 8.8, 9.9], ["s2_kup_buyuk", -1.9, -5.0], ["s2_kup_kucuk", -2.0, -4.0], ["s2_kup_buyuk", -10.8, -11.4], ["s2_kup_kucuk", -21.8, -5.8], ["s2_amfora", 13.4, 9.6], ["s2_amfora", 14.0, 9.4],
			["s2_kup_buyuk", -1.6, 16.4], ["s2_kup_kucuk", -1.7, 17.4], ["s2_kup_buyuk", 27.0, -11.0], ["s2_kup_kucuk", 26.8, 2.6]]:
		var p := c.p(t[1], t[2])
		d.koy(t[0], p.x, p.y, 40.0 * t[1], {"egik": false})
	for t: Array in [["s2_yuk_b", 24.0, 7.4, 100.0], ["s2_yuk_c", 9.6, 2.4, 10.0], ["s2_fici", 25.0, 5.6, 0.0]]:
		var p := c.p(t[1], t[2])
		d.koy(t[0], p.x, p.y, c.yon(t[3]), {"egik": true, "carp": "ekle"})
	var k := c.p(13.0, 5.4)
	d.koy("su_kuyu_b", k.x, k.y, c.yon(30.0), {"carp": "ekle"})
	for t: Array in [[-10.0, -20.6, 8.0, 18], [20.0, -20.6, 8.0, 16], [-20.0, 20.0, 7.0, 22], [16.0, 26.0, 7.0, 24], [-22.0, 4.4, 5.0, 10], [22.0, -5.6, 5.0, 10]]:
		var p := c.p(t[0], t[1])
		d.serp(["ot_a", "ot_c", "gelincik", "papatya", "ot_b", "kapari"], p.x, p.y, t[2], t[3], 0.8)
	var h := c.p(20.4, 3.4)
	d.hayvan("esek", h.x, h.y, c.yon(240.0), "dur")
	h = c.p(-9.0, -8.6)
	d.suru("tavuk", h.x, h.y, 1.6, 4)
	h = c.p(12.0, 24.0)
	d.suru("keci", h.x, h.y, 3.0, 3, 90.0)
	d.bitir(ebeveyn)
