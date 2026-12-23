extends RefCounted
## Prosphorion: surun içinde otlu eski liman çukuru; ortasında kamışlı göl, kıyısında yarı gömülü rıhtım taşları. Zinciri bekleyen Kardinal'in askerleri:
## çadırlar, kazan, halat ve tomruk istifi; yaban zeytinleri. Eugenios kulesi, çıkrık evi ve zincir yer kaydında.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const G := preload("res://scripts/world/ist/semt/s2_galata.gd")
const SEMT := "Prosphorion"
const PARCA := ["galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek", "galata_sur_dilim", "galata_sur_kule", "kiyi_rihtim60_c", "kiyi_rihtim60_d", "yol_ara25_a", "yol_toprak25_a", "zeytin_a", "ot_d_a", "cali_a", "katirtirnagi_a",
	"ev_9_sira", "ev_13_sira", "ev_44_sira", "ceneviz_evi_c", "esya_mesale_ayak", "kiyi_dip31_a", "bag_kuru60_a", "enkaz_ara19_a", "su_kuyu_b"]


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
	# yol: kuleden güneye, çukurun doğu kıyısından
	d.sokak([Vector2(-40.0, -261.0), Vector2(-34.0, -255.0), Vector2(-30.0, -240.0), Vector2(-26.0, -224.0), Vector2(-21.0, -206.0)], "ara", {"seyrek": 0.1})
	d.sokak([Vector2(-64.0, -256.0), Vector2(-62.0, -238.0), Vector2(-60.0, -222.0), Vector2(-52.0, -212.0)], "toprak", {"serit": 1, "seyrek": 0.1})
	for q: Array in [[-94.0, -246.0], [-96.5, -231.0], [-74.0, -219.0], [-88.0, -218.0], [-52.0, -232.0], [-44.0, -246.0], [-66.0, -228.0]]:
		d.bitki("zeytin", q[0], q[1], {"olcek": 0.95})
	for q: Array in [[-80.0, -222.0, 9.0, 22], [-50.0, -240.0, 7.0, 18], [-92.0, -238.0, 6.0, 16], [-16.0, -246.0, 9.0, 18], [-70.0, -236.0, 5.0, 10]]:
		d.serp(["ot_d", "ot_a", "ot_kuru", "ot_b", "ot_d", "cali", "papatya", "katirtirnagi"], q[0], q[1], q[2], q[3], 1.0)
	d.suru("keci", -52.0, -226.0, 4.0, 4, 200.0)
	d.bitir(ebeveyn)
