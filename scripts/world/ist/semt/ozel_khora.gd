extends RefCounted
## Khora: surun içinde altı kubbeli manastır, taş-tuğla çevre duvarı ve hücre sıraları; dışı kır: çiçekli badem, bostan karığı, kuru taş çit,
## ağıl, sur dibinde mülteci sundurmaları; Kharisios Kapısı'nın eğri küçük meydanı. Kilise yer kaydındadır (yer_s2b: khora).
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const SEMT := "Khora"
const PARCA := ["kiyi_dip31_a", "kiyi_ust31", "ev_50_sira", "ev_13_sira", "yol_ara25_a", "yol_avlu25", "yol_yokus25_a", "yol_toprak25_a", "bag_kuru60_a", "bag_agil75", "uskudar_ek_b", "badem_a"]
## Eski manastır çevresi (kuzeybati_kilise.gd): görünmez duvar, hücre ve yemekhane kutularının ölçüsü
const Y := 20.89
const X0 := -1229.4
const X1 := -1181.4
const Z0 := -902.6
const Z1 := -858.6


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 71)
	_manastir(d)
	_kir(d)
	_kapi_meydani(d)
	d.bitir(ebeveyn)


static func _manastir(d: Diz) -> void:
	for q: Array in [[Vector2(X0, Z0), Vector2(X1, Z0)], [Vector2(X0, Z1), Vector2(X1, Z1)], [Vector2(X1, Z0), Vector2(X1, -882.4)], [Vector2(X1, -878.8), Vector2(X1, Z1)],
			[Vector2(X0, Z0), Vector2(X0, -882.9)], [Vector2(X0, -878.3), Vector2(X0, Z1)]]:
		d.tas_duvar(q, 3.6, 0.8, {"carp": "yok", "y": Y})
	for z: float in [-882.9, -878.3]:
		d.tas_duvar([Vector2(X0 - 0.8, z), Vector2(X0 + 0.8, z)], 5.0, 1.0, {"carp": "yok", "y": Y})
	for i in 6:
		var x := -1223.4 + (i + 0.5) * 38.0 / 6.0
		var ad: String = ["ev_50_sira", "ev_13_sira"][i % 2]
		var s := Vector3(38.0 / 6.0 / (6.0 if i % 2 == 0 else 5.1), 0.86, 0.56)
		d.koy(ad, x, -900.1, 0.0, {"y": Y, "olcek": s})
		d.koy(ad, x, -861.1, 180.0, {"y": Y, "olcek": s})
	for i in 4:
		d.koy("ev_13_sira", -1184.8, -892.7 + (i + 0.5) * 6.05, 270.0, {"y": Y, "olcek": Vector3(1.18, 1.15, 0.72)})
	d.meydan(-1222.0, -880.6, 13.0, 9.0, 0.0, {"seyrek": 0.12})
	d.meydan(-1205.0, -894.0, 32.0, 5.0, 0.0, {"seyrek": 0.35})
	d.meydan(-1205.0, -867.0, 32.0, 5.0, 0.0, {"seyrek": 0.35})
	for p: Vector2 in [Vector2(-1225.6, -893.5), Vector2(-1225.4, -868.0), Vector2(-1190.6, -895.0)]:
		d.bitki("servi", p.x, p.y)
	d.bitki("asma", -1212.0, -895.8, {"don": 0.0})
	d.serp(["ot_a", "ot_c", "papatya", "ot_b"], -1220.0, -893.0, 7.0, 26, 0.7)
	d.serp(["ot_a", "ot_c", "gelincik"], -1219.0, -867.0, 7.0, 22, 0.7)
	d.koy("esya_kup_b", -1214.5, -896.9, 30.0)
	d.koy("esya_sepet_a", -1213.4, -897.0, 0.0)


static func _kir(d: Diz) -> void:
	# doğudaki bostan: karıklar, badem sıraları, kuru taş çit
	d.duvar([Vector2(-1176.5, -902.0), Vector2(-1160.0, -896.0), Vector2(-1157.0, -880.0)], ["bag_kuru60_a", "bag_kuru60_b", "bag_kuru60_yikik"], 6.0)
	d.duvar([Vector2(-1176.5, -855.0), Vector2(-1170.0, -849.0)], ["bag_kuru60_a", "bag_kuru60_c"], 6.0)
	for i in 7:
		for k in 9:
			var x := -1177.0 + i * 2.6
			var z := -893.0 + k * 2.1 + i * 0.5
			d.bitki(["ot_b", "ot_a", "ot_d"][k % 3], x, z, {"olcek": 0.9})
	for p: Vector2 in [Vector2(-1173, -897), Vector2(-1166, -892), Vector2(-1163, -884), Vector2(-1172, -872), Vector2(-1165, -868), Vector2(-1174, -861), Vector2(-1204, -851), Vector2(-1195, -846),
			Vector2(-1212, -849), Vector2(-1187, -851), Vector2(-1216, -911), Vector2(-1206, -908)]:
		d.bitki("badem", p.x, p.y)
	# sur dibi: ağıl ve mülteci sundurmaları
	d.koy("bag_agil75", -1222.0, -913.0, 60.0, {"carp": "ekle", "otur": "min"})
	d.koy("uskudar_ek_b", -1205.5, -921.5, 60.0, {"carp": "ekle", "otur": "min"})
	d.koy("uskudar_ek_b", -1212.0, -917.5, 60.0, {"carp": "ekle", "otur": "min"})
	d.serp(["esya_cuval_a", "esya_cuval_b", "esya_bez_mavi", "esya_sepet_b", "esya_kup_a", "esya_bez_kirmizi"], -1206.0, -916.0, 5.0, 9, 0.9)
	d.serp(["ot_kuru", "ot_a", "cali", "gelincik", "papatya"], -1200.0, -850.0, 15.0, 40, 1.0)
	d.serp(["ot_kuru", "ot_a", "gelincik", "papatya"], -1168.0, -880.0, 12.0, 40, 1.0)


static func _kapi_meydani(d: Diz) -> void:
	d.sokaklar(-1236.0, -868.0, 42.0, "ara", {"seyrek": 0.04})
	d.koy("esya_araba_a", -1241.0, -871.5, 215.0, {"carp": "ekle"})
	d.koy("esya_teker_yatik", -1243.2, -869.6, 20.0)
	d.serp(["esya_tas_d", "esya_tas_e", "esya_tahta_b", "esya_cuval_c"], -1243.0, -873.0, 3.0, 6, 1.0)
