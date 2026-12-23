extends RefCounted
## Venedik mahallesi: Haliç kapısından girince kanatlı aslan levhalı alçak iç duvar ve sancaklar; ardında çınarlı avlu; yukarıda baylo evi, tüccar locası (fondaco),
## aslan sütunlu taş meydan ve San Akindynos'un çan kulesi. Eski yapıların çarpışma kutuları (halic_venedik) aynı ölçüdeki P17 yapılarının içindedir.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Venedik"
const PARCA := ["venedik_evi_a", "venedik_evi_b", "venedik_fondaco", "akindynos", "galata_ambar", "ev_55_sira", "ev_50_sira", "kiyi_karaka_sancak_venedik", "kiyi_karaka_flama_venedik", "yol_ara25_a", "yol_avlu25",
	"yol_yokus25_a", "kiyi_dip31_a", "kiyi_ust31", "cinar_a", "su_kuyu_a", "galata_pazar_a", "galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]
const GIZLE := ["halic_venedik"]
const O := Vector2(-320.443, -296.246)
const YAW := -0.5841


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 1082)
	var c := Kiyi.Cer.new(O, YAW)
	var dn := c.yon(180.0)
	var yk := c.yon(0.0)
	_duvar(d)
	_avlu(d, dn)
	# ------------------------------------------------ yukarı mahalle: baylo evi, fondaco, kilise
	for q: Array in [["venedik_evi_a", -44.0, 30.0, 0.7], ["venedik_fondaco", -16.0, 11.0, 0.5]]:
		var p := c.p(q[1], q[2])
		Kiyi.p17(d, q[0], p.x, p.y, dn, {"kati": true, "ton": q[3]})
	# Akindynos eski Venedik kilisesinin tam yerinde durur: gövdesi, çan kulesi ve kubbedeki konma noktası onun çarpışmasıyla çakışır, yeni kutu gerekmez
	Kiyi.p17(d, "akindynos", -305.716, -254.146, dn, {"merdiven": true, "dy": 0.42, "ton": 0.4})
	Kiyi.p17(d, "venedik_evi_b", -286.6, -257.4, dn, {"ton": 0.6})
	for q: Array in [["s2_venedik_ev_a", -59.8, 11.4, dn],
			["s2_venedik_ev_a", 8.0, 12.6, dn], ["s2_venedik_ev_b", 15.6, 12.8, dn], ["s2_venedik_ev_a", 23.4, 12.0, dn], ["ev_55_sira", 18.6, 43.6, yk],
			["ev_50_sira", -30.6, 31.4, dn], ["s2_venedik_ev_b", -24.0, 30.4, dn], ["ev_55_sira", -17.4, 31.0, dn], ["s2_venedik_ev_a", -9.6, 30.4, dn]]:
		var p := c.p(q[1], q[2])
		d.ev(q[0], p.x, p.y, q[3])
	var am := c.p(4.6, 44.0)
	d.koy("galata_ambar", am.x, am.y, yk, {"olcek": Vector3(1.1, 1.0, 1.05), "dy": 0.5, "carp": "ekle"})
	# meydan, üst sokak, aslan sütunu
	d.sokak([Vector2(-358.6, -373), Vector2(-361.5, -352), Vector2(-365.6, -338), Vector2(-365.4, -326), Vector2(-358.5, -316.5), Vector2(-351, -309)], "ara", {"serit": 2, "seyrek": 0.02})
	d.sokak(c.yol([[-26, 3.6], [2, 4.6], [30, 5.0], [62, 6.0]]), "ara", {"serit": 2, "seyrek": 0.02})
	var m := c.p(-41, 14.0)
	d.meydan(m.x, m.y, 25.0, 17.5, yk, {"seyrek": 0.0})
	m = c.p(40, 11.2)
	d.meydan(m.x, m.y, 20.0, 10.0, yk, {"seyrek": 0.0})
	var a := c.p(-37.0, 9.4)
	d.koy("s2_aslan_sutun", a.x, a.y, dn, {"carp": "ekle"})
	for q: Array in [[-52.4, 21.4, 90.0], [-34.4, 21.4, 90.0], [-26.4, 6.6, 90.0]]:
		_sancak(d, c.p(q[0], q[1]), c.yon(q[2]))
	var ku := c.p(-46.0, 13.0)
	d.koy("su_kuyu_a", ku.x, ku.y, yk + 20.0, {"carp": "ekle"})
	for q: Array in [["s2_yuk_c", -23.0, 5.4, 10.0], ["s2_balya", -20.2, 6.0, 80.0], ["s2_fici", -8.6, 6.2, 0.0], ["s2_fici_yatik", -4.4, 7.4, 90.0], ["s2_yuk_d", -31.0, 21.8, 0.0], ["s2_yuk_b", 47.0, 6.6, 20.0]]:
		var p := c.p(q[1], q[2])
		d.koy(q[0], p.x, p.y, c.yon(q[3]), {"egik": not String(q[0]).begins_with("galata"), "carp": "ekle"})
	# ------------------------------------------------ yeşillik
	for q: Array in [["servi", 29.6, 32.0], ["servi", 50.6, 22.0], ["servi", 51.4, 31.0], ["servi", -53.6, 27.0], ["defne", -37.0, 23.2], ["defne", -51.2, 23.0], ["incir", 0.0, 24.0], ["nar", 20.0, 22.0], ["zeytin", 30.0, 40.0], ["dut", -10.0, 21.0],
			["incir", -53.8, 3.4], ["nar", 46.0, 4.0]]:
		var p := c.p(q[1], q[2])
		d.bitki(q[0], p.x, p.y)
	for q: Array in [[8.0, 26.0, 9.0, 30], [44.0, 40.0, 8.0, 18], [-22.0, 21.0, 6.0, 14], [28.0, 22.0, 4.0, 8]]:
		var p := c.p(q[0], q[1])
		d.serp(["ot_a", "ot_c", "papatya", "ot_b", "gelincik"], p.x, p.y, q[2], q[3], 0.8)
	var h := c.p(-14.0, 4.6)
	d.hayvan("at", h.x, h.y, c.yon(80.0), "dur")
	d.bitir(ebeveyn)


## İç duvar: Perama meydanıyla Venedik arasında, 1,5 m; sokak ağzında iki babalı kapı, aslan levhası ve sancaklar
static func _duvar(d: Diz) -> void:
	var z := -352.4
	d.tas_duvar([Vector2(-389.5, z), Vector2(-366.8, z)], 1.55, 0.6)
	d.tas_duvar([Vector2(-355.4, z), Vector2(-337.0, z), Vector2(-331.2, -347.6)], 1.55, 0.6)
	for q: Array in [[-366.8, -363.9], [-358.3, -355.4]]:
		d.tas_duvar([Vector2(q[0], z), Vector2(q[1], z)], 3.3, 0.95)
		d.koy("s2_aslan", (q[0] + q[1]) * 0.5, z - 0.62, 180.0, {"y": d.h((q[0] + q[1]) * 0.5, z) + 1.15, "ton": 0.6})
	_sancak(d, Vector2(-368.0, -350.6), 90.0)
	_sancak(d, Vector2(-354.4, -350.6), 90.0)


## Direk ve kızıl Venedik sancağı; don: sancağın açıldığı yön
static func _sancak(d: Diz, p: Vector2, don: float) -> void:
	d.koy("s2_direk", p.x, p.y, don, {"carp": "ekle"})
	d.koy("kiyi_karaka_sancak_venedik", p.x, p.y, don - 138.0, {"y": d.h(p.x, p.y) + 6.95, "olcek": 1.5})


## Çınarlı avlu ve çevresindeki tüccar evleri
static func _avlu(d: Diz, dn: float) -> void:
	for q: Array in [["s2_venedik_ev_a", -373.6, -345.0, 90.0], ["s2_venedik_ev_b", -374.0, -337.0, 90.0], ["s2_venedik_ev_a", -384.6, -341.6, 180.0], ["s2_venedik_ev_b", -334.0, -339.6, 270.0], ["s2_venedik_ev_a", -335.4, -330.8, 270.0],
			["s2_venedik_ev_b", -353.0, -324.6, dn], ["ev_55_sira", -346.6, -321.4, dn]]:
		d.ev(q[0], q[1], q[2], q[3])
	Kiyi.p17(d, "venedik_evi_b", -384.6, -331.4, 180.0, {"kati": true, "ton": 0.35})
	d.meydan(-346.0, -336.4, 15.0, 15.0, 0.0, {"seyrek": 0.0})
	d.bitki("cinar", -346.4, -336.0, {"olcek": 0.95})
	d.koy("s2_yuk_a", -340.0, -343.6, 0.0, {"egik": true, "carp": "ekle"})
	d.koy("s2_balya", -340.8, -326.2, 60.0, {"egik": true, "carp": "ekle"})
	d.koy("s2_yuk_e", -341.0, -346.8, 90.0, {"egik": true, "carp": "ekle"})
	d.koy("s2_tezgah_kuru", -352.0, -331.2, 20.0, {"egik": true})
	d.serp(["ot_a", "ot_b", "papatya", "ot_c"], -385.0, -348.5, 4.0, 16, 0.7)
	d.serp(["ot_a", "ot_b", "ot_c"], -336.0, -349.0, 4.0, 10, 0.7)
	d.hayvan("esek", -351.0, -329.0, 60.0, "dur")
	d.hayvan("kopek", -343.0, -339.0, 200.0, "yat")
