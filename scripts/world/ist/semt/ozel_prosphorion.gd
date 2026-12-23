extends RefCounted
## Prosphorion: surun içinde otlu eski liman çukuru; ortasında kamışlı göl, kıyısında yarı gömülü rıhtım taşları. Zinciri bekleyen Kardinal'in askerleri:
## çadırlar, kazan, halat ve tomruk istifi; yaban zeytinleri. Eugenios kulesi, çıkrık evi ve zincir yer kaydında.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const G := preload("res://scripts/world/ist/semt/s2_galata.gd")
const SEMT := "Prosphorion"
const PARCA := ["galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek", "galata_sur_dilim", "galata_sur_kule", "kiyi_rihtim60_c", "kiyi_rihtim60_d", "yol_ara25_a", "yol_toprak25_a", "zeytin_a", "ot_d_a", "cali_a", "katirtirnagi_a",
	"ev_9_sira", "ev_13_sira", "ev_44_sira", "ceneviz_evi_c", "esya_mesale_ayak", "kiyi_dip31_a", "bag_kuru60_a", "enkaz_ara19_a", "su_kuyu_b", "bag_kuru60_b", "bag_kuru60_c", "bostan_tarh60_lahana", "bostan_tarh60_bakla", "bostan_tarh60_sogan", "bostan_tarh60_marul", "incir_a", "dut_a", "nar_a", "ayva_a", "servi_a", "ot_a_a", "ot_b_a", "ot_kuru_a", "papatya_a"]

## Arsanın güneyi ve çukurun çevresi: duvarlı bahçeler [x, z, yön, en, derinlik], ağaç ve ot kümeleri [tür, x, z, yön]
const BAHCE := [[-51.3, -222.9, 18.0, 14.0, 10.0], [-138.9, -201.8, 346.0, 11.0, 8.0], [-87.9, -201.8, 21.0, 9.0, 6.5], [-101.3, -205.4, 12.0, 9.0, 6.5], [-118.2, -197.6, 12.0, 11.0, 8.0], [-64.1, -219.6, 21.0, 9.0, 6.5], [-139.8, -240.7, 334.0, 9.0, 6.5], [-131.2, -250.4, 341.0, 7.0, 5.0], [-51.1, -212.0, 27.0, 7.0, 5.0], [-62.6, -235.4, 10.0, 7.0, 5.0], [-143.3, -216.6, 109.0, 7.0, 5.0], [-97.6, -196.9, 14.0, 7.0, 5.0], [-54.1, -188.5, 46.0, 7.0, 5.0]]
const KORU := [["tarh", -39.3, -226.1, 14.0], ["tarh", -59.2, -207.2, 38.0], ["tarh", -43.5, -215.1, 23.0], ["agac", -126.8, -201.5, 7.0], ["agac", -47.0, -193.4, 52.0], ["agac", -43.3, -234.7, 11.0], ["agac", -95.8, -217.0, 7.0], ["agac", -138.2, -225.9, 340.0], ["agac", -108.3, -196.1, 13.0], ["agac", -93.7, -210.4, 13.0], ["ot", -133.4, -245.3, 340.0], ["ot", -58.9, -229.8, 14.0], ["ot", -62.9, -212.8, 29.0], ["ot", -37.2, -216.6, 21.0], ["ot", -47.6, -208.4, 34.0], ["ot", -148.8, -201.9, 331.0], ["ot", -64.9, -197.8, 44.0], ["ot", -111.9, -235.8, 343.0], ["ot", -154.2, -203.0, 325.0]]


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	G.hazirla_liman()
	var d := Diz.new(SEMT, 149)
	# eski liman çukuru: yay çizen rıhtım taşları, yarıları toprakta
	var C := Vector2(-81.0, -236.0)
	for i in 13:
		var a := deg_to_rad(-150.0 + i * 22.0)
		if i in [4, 9]:
			continue
		var p := C + Vector2(cos(a), sin(a)) * Vector2(10.5, 13.5)
		d.koy("kiyi_rihtim60_" + ["c", "d"][i % 2], p.x, p.y, 270.0 - rad_to_deg(a) + d.r.randf_range(-6, 6), {"olcek": Vector3(0.86, 1.0, 0.42), "otur": "min", "dy": -0.12 - d.r.randf() * 0.12, "ton": 0.6})
	for i in 70:                                              # ortada kamış ve su otu
		var a: float = d.r.randf() * TAU
		var u: float = sqrt(d.r.randf())
		var p := C + Vector2(cos(a) * 6.5, sin(a) * 9.0) * u
		d.koy(["ot_d_a", "ot_b_a", "ot_d_a"][i % 3], p.x, p.y, d.r.randf() * 360.0, {"olcek": Vector3(1.4, d.r.randf_range(2.2, 4.2) * (1.15 - 0.6 * u), 1.4)})
	# nöbet yeri: kulenin batı dibinde çadırlar, ocak
	for q: Array in [["gs_cadir_a", -66.0, -249.4, 20.0], ["gs_cadir_b", -70.6, -246.0, 45.0], ["gs_cadir_b", -65.2, -243.0, 340.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"carp": "ekle", "otur": "min"})
	for q: Array in [["gs_kazan", -69.0, -250.6, 0.0], ["s2_fici", -63.6, -252.4, 0.0], ["s2_fici", -62.9, -251.7, 40.0], ["s2_balya", -64.0, -246.4, 70.0], ["s2_halat", -72.6, -250.0, 0.0], ["s2_halat", -73.6, -249.4, 50.0], ["esya_mesale_ayak", -67.8, -253.6, 0.0], ["esya_mesale_ayak", -61.4, -256.0, 0.0],
			["s2_yuk_b", -75.0, -252.6, 20.0], ["gs_capa", -77.6, -255.0, 60.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"otur": "min"})
	d.koy("s2_tomruk_istif", -83.4, -258.4, 86.0, {"carp": "ekle", "otur": "min"})
	d.koy("s2_tomruk_istif", -91.0, -258.0, 92.0, {"carp": "ekle", "otur": "min"})
	d.koy("s2_kereste", -87.0, -255.0, 4.0, {"otur": "min"})
	# yaban zeytinleri
	for q: Array in [[-94.0, -246.0], [-96.5, -231.0], [-74.0, -219.0], [-88.0, -218.0], [-52.0, -232.0], [-44.0, -246.0], [-66.0, -228.0]]:
		d.bitki("zeytin", q[0], q[1], {"olcek": 0.95})
	for q: Array in [[-80.0, -222.0, 9.0, 22], [-50.0, -240.0, 7.0, 18], [-92.0, -238.0, 6.0, 16], [-16.0, -246.0, 9.0, 18], [-70.0, -236.0, 5.0, 10]]:
		d.serp(["ot_d", "ot_a", "ot_kuru", "ot_b", "ot_d", "cali", "papatya", "katirtirnagi"], q[0], q[1], q[2], q[3], 1.0)
	for i in BAHCE.size():
		G.bahce(d, i, BAHCE[i])
	for q: Array in KORU:
		G.koru(d, q)
	d.suru("keci", -52.0, -226.0, 4.0, 4, 200.0)
	d.bitir(ebeveyn)
