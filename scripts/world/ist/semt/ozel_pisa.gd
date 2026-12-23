extends RefCounted
## Pisa mahallesi: iki renkli (beyaz-koyu taş) kuşaklı San Pietro ve çan kulesi, önünde kuyulu taş meydan; tüccar kule evleri; yokuştan surdibi
## yük avlusuna inen basamaklı sokak. Eski Ceneviz evleri ve balık pazarı düzlüğü kalkar; eski ev ve ambar kutuları yeni yapının içinde kalır.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Pisa"
const PARCA := ["pisa_kilisesi", "venedik_evi_b", "galata_ambar", "ev_50_sira", "ev_55_sira", "ev_56_sira", "ev_13_sira", "ev_31_dukkan", "galata_pazar_a", "galata_pazar_b", "galata_vinc", "carsi_tezgah20_a",
	"carsi_tente24_a", "yol_ara25_a", "yol_avlu25", "yol_yokus25_a", "kiyi_dip31_a", "kiyi_ust31", "su_kuyu_a", "cinar_a", "galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]
const GIZLE := ["halic_pisa_amalfi", "halic_balik"]
## halic_pisa_amalfi'nin kendi çerçevesi: kilise, evler ve ambar eski çarpışma kutularına bire bir oturur
const O := Vector2(-225.737, -266.038)
const YAW := -0.4638


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 1406)
	var c := Kiyi.Cer.new(O, YAW)
	var yk := c.yon(0.0)          # +z yokuş yukarı: ön yüzü yukarı bakan parça
	var dn := c.yon(180.0)
	# ------------------------------------------------ yol ve meydan
	d.sokak(c.yol([[-44, 9.5], [-12, 8.5], [18, 6.0], [40, 6.5]]), "ara", {"serit": 2, "seyrek": 0.03})
	d.sokak(c.yol([[-16, 4], [-16, -30]]), "basamak", {"serit": 1})
	d.sokak(c.yol([[-40, -13], [-16, -14.5], [14, -15.5], [38, -14.0]]), "ara", {"serit": 2, "seyrek": 0.05})
	var m := c.p(-30, 5.0)
	d.meydan(m.x, m.y, 26.0, 9.0, yk, {"seyrek": 0.02})
	# ------------------------------------------------ kilise ve kule evler
	var k := c.p(-34, 20)
	Kiyi.p17(d, "pisa_kilisesi", k.x, k.y, dn, {"kati": true})
	_ev(d, c, "s2_kuleev_a", -5.0, 19.2, dn)
	var b := c.p(-13.6, 20.3)
	Kiyi.p17(d, "venedik_evi_b", b.x, b.y, dn, {"kati": true, "ton": 0.35})
	var a := c.p(-13.6, 28.6)
	d.koy("galata_ambar", a.x, a.y, yk, {"olcek": Vector3(1.12, 1.0, 1.0), "otur": "orta", "dy": 0.4, "carp": Kiyi.uste()})
	_ev(d, c, "s2_kuleev_b", 6.6, 13.6, dn, {"carp": Kiyi.uste()})
	_ev(d, c, "ev_50_sira", 13.2, 14.2, dn, {"carp": Kiyi.uste()})
	_ev(d, c, "ev_56_sira", 19.4, 14.4, dn, {"carp": Kiyi.uste()})
	var e := c.p(34, 20)
	Kiyi.p17(d, "venedik_evi_b", e.x, e.y, c.yon(270.0), {"kati": true, "ton": 0.75})
	_ev(d, c, "s2_kuleev_a", 26.4, 21.6, dn)          # eski dış merdivenin üstü
	# meydanın deniz yanı
	_ev(d, c, "ev_31_dukkan", -38.0, -5.2, yk)
	_ev(d, c, "ev_50_sira", -31.6, -5.2, yk)
	_ev(d, c, "ev_13_sira", -25.6, -5.4, yk)
	# üst sokağın deniz yanı
	d.sira(c.yol([[-12, 8.5], [18, 6.0], [40, 6.5]]), ["ev_55_sira", "s2_kuleev_b", "ev_13_sira", "ev_31_dukkan", "s2_kuleev_a", "ev_56_sira", "ev_50_sira"], 1, {"cek": 2.9, "bosluk": [0.1, 2.8], "bas": 1.0, "atla": [[23.0, 30.0]]})
	# alt sokak, iki yan
	d.sira(c.yol([[-12, -14.6], [14, -15.5], [36, -14.0]]), ["ev_50_sira", "s2_kuleev_b", "ev_13_sira", "s2_kuleev_a", "ev_55_sira", "ev_31_dukkan"], 1, {"cek": 2.9, "bosluk": [0.2, 3.4], "atla": [[15.0, 22.0]]})
	d.sira(c.yol([[-40, -13], [-19, -14.4]]), ["ev_55_sira", "ev_50_sira", "ev_56_sira"], 1, {"cek": 2.9, "bosluk": [0.2, 1.8]})
	# ------------------------------------------------ meydan: kuyu, pazar, tüccar yükü
	var q := c.p(-33.5, 4.0)
	d.koy("su_kuyu_a", q.x, q.y, 20.0, {"carp": "ekle"})
	for s: Array in [["galata_pazar_a", -20.4, 13.2, 180.0], ["galata_pazar_b", -40.8, 1.6, 0.0], ["galata_pazar_a", -44.6, 2.4, 20.0]]:
		var w := c.p(s[1], s[2])
		d.koy(s[0], w.x, w.y, c.yon(s[3]), {"carp": "ekle", "otur": "orta"})
	for s: Array in [["s2_yuk_c", -27.2, 12.6, 30.0], ["s2_balya", -24.6, 11.8, 80.0], ["s2_fici", -25.4, 13.6, 0.0], ["s2_yuk_d", -42.2, 13.4, 200.0], ["s2_yuk_a", 1.6, 9.8, 5.0], ["s2_fici_yatik", 27.6, 10.8, 90.0],
			["s2_yuk_b", -9.2, 14.2, 10.0]]:
		var w := c.p(s[1], s[2])
		d.koy(s[0], w.x, w.y, c.yon(s[3]), {"egik": true, "carp": "ekle"})
	_yuk_avlusu(d)
	# ------------------------------------------------ yeşillik ve hayvan
	var ag := c.p(-41.5, 9.4)
	d.bitki("cinar", ag.x, ag.y, {"olcek": 0.62})
	for s: Array in [["servi", -28.0, 29.5], ["servi", -40.6, 27.5], ["servi", -25.6, 31.0], ["incir", 1.0, 20.0], ["dut", 13.6, 0.2], ["incir", 9.4, -19.6], ["asma", 16.4, 1.6], ["ayva", 5.6, -20.4], ["incir", -20.0, -9.5], ["nar", 27.0, 13.0], ["zeytin", 3.0, 27.0], ["zeytin", 12.0, 24.0], ["dut", 22.0, 27.0],
			["asma", 9.8, 9.6], ["incir", 38.0, 0.0], ["nar", -44.4, -11.0]]:
		var w := c.p(s[1], s[2])
		d.bitki(s[0], w.x, w.y)
	for s: Array in [[-36.0, 28.0, 7.0, 26], [6.0, 24.0, 8.0, 30], [28.0, 28.0, 7.0, 22], [0.0, -7.5, 8.0, 18], [20.0, -7.0, 8.0, 18], [-28.0, -10.0, 7.0, 16]]:
		var w := c.p(s[0], s[1])
		d.serp(["ot_a", "ot_c", "ot_b", "ot_kuru", "papatya", "gelincik"], w.x, w.y, s[2], s[3], 0.8)
	var h := c.p(-19.5, 11.6)
	d.hayvan("esek", h.x, h.y, c.yon(70.0), "dur")
	h = c.p(-36.5, 1.0)
	d.suru("tavuk", h.x, h.y, 2.0, 5)
	d.bitir(ebeveyn)


static func _ev(d: Diz, c: Kiyi.Cer, ad: String, a: float, b: float, don: float, o := {}) -> void:
	var p := c.p(a, b)
	d.ev(ad, p.x, p.y, don, o)


## Surdibi düzlüğü: vinç, istif, balya, araba, balık tezgâhları (eski balık pazarının işi burada sürer)
static func _yuk_avlusu(d: Diz) -> void:
	d.sokak([Vector2(-246, -308), Vector2(-232, -308), Vector2(-212, -302)], "ara", {"serit": 2, "seyrek": 0.12})
	for s: Array in [["galata_vinc", -229.0, -313.5, 180.0], ["s2_yuk_e", -224.4, -313.0, 40.0], ["s2_fici_yatik", -219.5, -311.8, 95.0], ["s2_kereste", -214.0, -309.6, 60.0], ["s2_yuk_a", -235.4, -314.2, 0.0],
			["s2_yuk_c", -238.8, -312.8, 20.0], ["s2_balya", -221.8, -308.8, 70.0], ["s2_amfora_raf", -232.4, -316.0, 0.0]]:
		d.koy(s[0], s[1], s[2], s[3], {"egik": s[0] != "galata_vinc", "carp": "ekle"})
	for i in 4 if Diz.Bayrak.arsa_acik() else 0:
		var p := Vector2(-256.2 + i * 3.4, -308.2 - i * 0.5)
		d.koy("carsi_tezgah20_" + ["a", "b", "a", "c"][i], p.x, p.y, 180.0, {"carp": "ekle", "egik": true})
		d.koy("carsi_tente24_" + ["a", "c", "d", "b"][i], p.x, p.y + 0.4, 180.0, {})
		d.koy("carsi_asili_balik", p.x - 0.5, p.y - 0.5, 180.0, {"dy": 1.95})
		d.koy("esya_sepet_" + ["a", "b"][i % 2], p.x + 1.5, p.y - 0.5, 40.0 * i, {})
	d.koy("s2_tezgah_kuru", -243.0, -311.5, 60.0, {"egik": true})
	d.hayvan("esek", -240.0, -309.0, 80.0, "dur", 1)
	d.hayvan("kopek", -249.5, -311.0, 200.0, "yat")
