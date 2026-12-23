extends RefCounted
## Zeugma: surun içeri kıvrıldığı koyda Karadeniz'den indirilmiş tomruk salları; sığ çamur, çekilmiş tomruklar, sal bağlanan ahşap iskele; içeride kereste avlusu.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Zeugma"
const PARCA := ["kiyi_camur60", "kiyi_gomulu60", "galata_kayik", "zincir_kazik", "ev_55_sira", "ev_50_sira", "ev_13_sira", "ev_9_sira", "koy_ahsap", "koy_samanlik", "yol_toprak25_a", "yol_ara25_a", "kiyi_dip31_a", "kiyi_ust31", "esya_kiris_a", "esya_araba_a", "galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 1650)
	_koy(d)
	_avlu(d)
	d.sokaklar(-575.0, -520.0, 44.0, "ara", {"seyrek": 0.05})
	d.bitir(ebeveyn)


static func _koy(d: Diz) -> void:
	# sallar: iki sıra, birbirine halatla bağlı; çevresinde tek tomruklar
	for q: Array in [[-527.4, -517.0, 6.0], [-521.4, -516.4, 4.0], [-526.6, -510.0, 3.0], [-520.4, -509.2, 8.0], [-526.0, -503.0, -2.0], [-514.4, -508.0, 12.0], [-519.0, -501.6, 20.0], [-508.0, -515.0, 60.0], [-512.0, -497.6, 100.0]]:
		d.koy("s2_sal", q[0], q[1], q[2], {"y": 0.0})
	for i in 15:
		var a := d.r.randf() * TAU
		d.koy("s2_tomruk", [-531.0, -523.6, -515.4, -509.6, -528.0][i % 5] + cos(a) * 1.6, [-496.0, -492.0, -488.0, -503.0, -486.0][i % 5] + sin(a) * 2.6, d.r.randf() * 180.0, {"y": -0.12, "olcek": Vector3(1, 1, d.r.randf_range(0.7, 1.0))})
	# sığ kıyı: sur dibinde çamur, üstünde çekilmiş tomruklar
	for i in 5:
		d.koy("kiyi_camur60" if i % 2 == 0 else "kiyi_gomulu60", -534.6, -519.0 + 6.0 * i, 90.0 + (6.0 if i > 2 else 0.0), {"y": 0.0})
	for q: Array in [[-536.6, -514.0, 88.0], [-536.4, -512.9, 92.0], [-536.8, -511.7, 86.0], [-536.6, -512.4, 90.0]]:
		d.koy("s2_tomruk", q[0], q[1], q[2], {"y": 0.36 if q[1] != -512.4 else 0.78, "olcek": 0.9})
	# bağlama iskelesi: koyun güneyinden sallara uzanır
	var c := Kiyi.Cer.new(Vector2(-532.0, -497.6), deg_to_rad(80.0 - 180.0))
	for i in 3:
		var p := c.p(0.0, -4.2 - 6.0 * i)
		d.koy("s2_iskele", p.x, p.y, c.yon(90.0), {"y": 0.0, "carp": "ekle", "su": true, "kimlik": "Zeugma_iskele", "olcek": Vector3(1, 1, 0.8)})
	for q: Array in [["s2_halat", 1.0, -8.0], ["s2_halat", 1.4, -14.6]]:
		var p := c.p(q[1], q[2])
		d.koy(q[0], p.x, p.y, 0.0, {"y": 0.49, "arsa": true})
	for q: Array in [[-533.0, -500.6, 100.0], [-524.8, -497.8, 85.0]]:
		d.koy("galata_kayik", q[0], q[1], q[2], {"y": 0.02})
	d.koy("zincir_kazik", -517.6, -519.8, 5.0, {"y": 0.2})
	d.koy("zincir_kazik", -505.0, -507.0, 80.0, {"y": 0.2})


## Surun içinde kereste avlusu ve evler
static func _avlu(d: Diz) -> void:
	d.meydan(-556.0, -541.0, 16.0, 12.0, 0.0, {"parca": "yol_toprak25_a", "seyrek": 0.1})
	for q: Array in [["s2_tomruk_istif", -552.6, -545.0, 8.0], ["s2_tomruk_istif", -557.4, -545.4, 4.0], ["s2_kereste", -560.0, -537.4, 60.0], ["s2_kereste", -553.6, -536.2, 5.0], ["s2_odun_istif", -550.8, -538.0, 90.0], ["s2_tomruk_istif", -554.8, -529.6, 85.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"egik": true, "carp": "ekle"})
	for q: Array in [["esya_kiris_a", -556.6, -540.0, 30.0], ["esya_kiris_b", -555.6, -539.4, 70.0], ["esya_kiris_a", -558.0, -533.6, 0.0], ["esya_tahta_b", -552.0, -541.0, 0.0], ["esya_tahta_a", -554.6, -533.0, 20.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"egik": true})
	d.koy("koy_samanlik", -551.6, -551.6, 215.0, {"carp": "ekle"})
	d.koy("esya_araba_a", -559.6, -530.2, 200.0, {"carp": "ekle"})
	for q: Array in [["ev_55_sira", -591.6, -549.4, 90.0], ["ev_50_sira", -591.4, -543.0, 90.0], ["ev_50_sira", -552.6, -489.6, 270.0]]:
		d.ev(q[0], q[1], q[2], q[3])
	for q: Array in [["incir", -565.6, -544.0], ["dut", -546.6, -533.0], ["cinar", -598.6, -534.0], ["nar", -556.0, -489.0], ["zeytin", -598.0, -515.6]]:
		d.bitki(q[0], q[1], q[2], {"olcek": 0.65 if q[0] == "cinar" else 1.0})
	d.serp(["ot_a", "ot_b", "ot_kuru", "papatya"], -561.0, -536.0, 7.0, 22, 0.9)
	d.serp(["ot_a", "ot_b", "ot_kuru", "cali"], -554.0, -492.0, 6.0, 18, 0.9)
	d.hayvan("okuz", -557.6, -536.6, 110.0, "dur")
	d.hayvan("okuz", -558.6, -535.2, 110.0, "dur", 1)
	d.suru("tavuk", -588.0, -540.0, 1.4, 4)
