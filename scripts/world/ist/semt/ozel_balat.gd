extends RefCounted
## Balat (Kynegos kapısı): balıkçı yakası. Üç kemerli kapının önünde küçük taş rıhtım, çekilmiş kayıklar; kapının içinde kuruyan ağ direkleri, damlara serili ağlar,
## tuzlu balık fıçıları. Kynegion'daki yarım arena dönem hatasıydı: çizimi kalkar, basamaklarının üstüne yıkık kilise ve moloz seti gelir.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kiyi := preload("res://scripts/world/ist/semt/s2_kiyi.gd")
const SEMT := "Balat"
const PARCA := ["koy_balikci", "koy_agsirik", "kiyi_rihtim60_a", "kiyi_midye60", "kiyi_camur60", "kiyi_gomulu60", "kiyi_basamak20", "kiyi_baba_a", "galata_kayik", "kilise_yikik", "enkaz_ara19_a", "enkaz_on45_a", "carsi_tezgah20_a", "carsi_tente24_a",
	"carsi_asili_balik", "yol_toprak25_a", "yol_ara25_a", "kiyi_dip31_a", "kiyi_ust31", "galata_yuk_a", "galata_yuk_b", "galata_rihtim_yuk", "zincir_12m", "uskudar_cekek"]
const GIZLE := ["kynegion"]
const KAPI := Vector2(-907.2, -903.4)       # üçlü kapı; deniz yönü 124°


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Kiyi.hazirla()
	var d := Diz.new(SEMT, 2592)
	_rihtim(d)
	_avlu(d)
	_kynegion(d)
	d.sokaklar(-935.0, -905.0, 42.0, "ara", {"seyrek": 0.06})
	d.bitir(ebeveyn)


static func _rihtim(d: Diz) -> void:
	if not Diz.Bayrak.arsa_acik():
		return
	var c := Kiyi.Cer.new(KAPI, deg_to_rad(124.0 - 180.0))
	Kiyi.rihtim(d, c, -13.0, 13.0, -9.6, -2.4)
	for i in 6:
		var a := -29.0 + 6.0 * i if i < 3 else 16.0 + 6.0 * (i - 3)
		var p := c.p(a, -4.6)
		d.koy("kiyi_camur60" if i % 2 == 0 else "kiyi_gomulu60", p.x, p.y, c.yon(180.0), {"y": 0.0})
	for q: Array in [["s2_ag_direk", -8.6, -4.4, 0.0], ["s2_ag_direk", 8.8, -4.6, 4.0], ["s2_ag_kuru", 11.0, -7.6, 90.0], ["s2_fici", -4.0, -4.0, 0.0], ["s2_fici", -4.8, -4.2, 0.0], ["s2_fici_kucuk", -4.3, -4.9, 0.0], ["s2_fici_yatik", 5.0, -8.0, 0.0],
			["s2_ag_yigin", -6.6, -8.2, 30.0], ["s2_ag_yigin", 9.0, -8.6, 80.0], ["s2_halat", -10.6, -8.4, 0.0], ["s2_fici_yarim", 3.4, -4.2, 0.0], ["esya_sepet_a", -5.8, -7.0, 0.0], ["esya_sepet_b", -5.2, -7.4, 50.0], ["esya_sepet_a", 7.2, -7.6, 80.0]]:
		var p := c.p(q[1], q[2])
		d.koy(q[0], p.x, p.y, c.yon(q[3]), {"y": 0.41})
	for q: Array in [[-10.0, -13.2, 10.0], [-6.8, -13.6, -4.0], [-3.4, -13.0, 185.0], [2.6, -13.4, 3.0], [6.0, -13.8, 176.0], [10.4, -13.2, -8.0], [17.4, -11.0, 80.0], [-19.0, -14.0, 100.0]]:
		var p := c.p(q[0], q[1])
		d.koy("galata_kayik", p.x, p.y, c.yon(q[2]), {"y": 0.02})
	for q: Array in [[-18.0, -6.2, 200.0], [-22.6, -6.0, 172.0], [19.4, -6.4, 186.0]]:          # çamura çekilmiş
		var p := c.p(q[0], q[1])
		d.koy("galata_kayik", p.x, p.y, c.yon(q[2]), {"y": 0.34})
	var m := c.p(0.0, -9.6)
	d.koy("kiyi_basamak20", m.x, m.y, c.yon(180.0), {"y": 0.0})
	for a: float in [-11.0, -2.6, 2.6, 11.6]:
		var p := c.p(a, -9.0)
		d.koy("kiyi_baba_a", p.x, p.y, c.yon(180.0), {"y": 0.41})
	var h := c.p(1.6, -6.0)
	d.hayvan("kopek", h.x, h.y, 200.0, "dur")


## Kapının içi: ağ direkleri, balıkçı evleri, tuzlama tezgâhı
static func _avlu(d: Diz) -> void:
	for q: Array in [[-919.0, -885.8, 90.0], [-919.4, -878.2, 87.0], [-900.4, -872.6, 236.0]]:
		Kiyi.agli_ev(d, "koy_balikci", q[0], q[1], q[2], [0.15, 3.4, -2.3, 2.3])
	for q: Array in [[-912.6, -888.4, 56.0], [-909.0, -883.0, 58.0], [-904.6, -879.0, 54.0], [-913.4, -879.6, 60.0], [-909.6, -874.6, 57.0], [-944.0, -917.4, 20.0], [-925.4, -953.0, 84.0], [-926.0, -944.0, 88.0]]:
		d.koy("s2_ag_direk", q[0], q[1], q[2], {"otur": "min"})
	for q: Array in [["koy_agsirik", -902.4, -884.0, 56.0], ["s2_ag_kuru", -916.0, -892.4, 20.0], ["s2_ag_kuru", -898.6, -879.6, 120.0], ["s2_ag_yigin", -911.0, -891.6, 0.0], ["s2_ag_yigin", -906.0, -887.6, 70.0], ["s2_ag_yigin", -915.4, -883.4, 30.0],
			["s2_halat", -907.0, -889.8, 0.0], ["s2_fici_yarim", -904.2, -890.6, 0.0], ["s2_cember_aski", -917.4, -873.0, 0.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"egik": q[0] != "koy_agsirik", "dy": 0.25 if q[0] == "koy_agsirik" else 0.0})
	for q: Array in [["s2_fici_yatik", -914.0, -874.4, 20.0], ["s2_yuk_a", -906.6, -871.4, 190.0], ["s2_yuk_a", -901.0, -889.6, 145.0], ["s2_fici_yatik", -899.6, -884.6, 56.0], ["s2_yuk_e", -926.4, -936.6, 80.0]]:
		d.koy(q[0], q[1], q[2], q[3], {"egik": true, "carp": "ekle"})
	for i in 9:
		d.koy("s2_fici" if i % 3 != 2 else "s2_fici_kucuk", -905.4 + 0.75 * (i % 3) + 0.3 * (i / 3), -884.4 - 0.72 * (i / 3) , 30.0 * i, {})
	for i in 3 if Diz.Bayrak.arsa_acik() else 0:
		var x := -915.4 + 3.0 * i
		var z := -870.6 - 0.6 * i
		d.koy("carsi_tezgah20_" + ["a", "c", "b"][i], x, z, 190.0, {"egik": true, "carp": "ekle"})
		d.koy("carsi_tente24_" + ["c", "a", "d"][i], x, z, 190.0, {})
		d.koy("carsi_asili_balik", x - 0.3, z - 1.1, 190.0, {"dy": 2.0})
	d.serp(["esya_sepet_a", "esya_sepet_b", "esya_tahta_a"], -910.0, -880.0, 7.0, 9, 1.4)
	d.serp(["ot_a", "ot_b", "ot_kuru", "ot_c"], -920.0, -876.0, 8.0, 22, 0.9)
	d.serp(["ot_a", "ot_b", "ot_kuru", "ot_c"], -926.0, -948.0, 9.0, 18, 0.9)
	for q: Array in [["incir", -924.6, -872.4], ["dut", -940.0, -914.0], ["incir", -930.6, -926.4], ["servi", -957.0, -912.6]]:
		d.bitki(q[0], q[1], q[2])
	d.suru("tavuk", -917.6, -890.6, 1.6, 4)
	d.hayvan("esek", -908.2, -893.6, 100.0, "dur")
	d.hayvan("kopek", -906.8, -876.4, 300.0, "yat")


## Eski arenanın yerinde: çatısı çökmüş küçük kilise, çevresinde moloz ve otlu set, zeytinler
static func _kynegion(d: Diz) -> void:
	d.koy("kilise_yikik", -1120.0, -1071.4, 90.0, {"otur": "orta", "dy": 0.05})
	for i in 16:
		var a := PI * (i + 0.5) / 16.0
		var r := 1.0 + 0.16 * (i % 3)
		d.koy(["enkaz_on45_a", "enkaz_ara19_a", "enkaz_ara19_b", "enkaz_ara19_c"][i % 4], -1120.0 + cos(a) * 9.4 * r, -1071.0 + sin(a) * 7.4 * r, 47.0 * i, {"olcek": 1.5 + 0.3 * (i % 2), "dy": 0.1})
	for i in 10:
		var a := PI + PI * (i + 0.5) / 10.0
		d.tas_duvar([Vector2(-1120.0 + cos(a - 0.15) * 11.8, -1071.0 + sin(a - 0.15) * 9.0), Vector2(-1120.0 + cos(a + 0.15) * 11.8, -1071.0 + sin(a + 0.15) * 9.0)], [1.9, 1.3, 1.0, 2.2, 0.8][i % 5], 0.9, {"carp": "yok"})
	for q: Array in [["zeytin", -1128.0, -1083.0], ["zeytin", -1109.0, -1081.0], ["incir", -1106.6, -1066.0], ["servi", -1104.0, -1083.4]]:
		d.bitki(q[0], q[1], q[2])
	d.serp(["ot_a", "ot_kuru", "cali", "kapari", "papatya", "ot_b"], -1120.0, -1065.0, 10.0, 60, 0.7)
	d.suru("keci", -1114.0, -1080.0, 4.0, 4)
