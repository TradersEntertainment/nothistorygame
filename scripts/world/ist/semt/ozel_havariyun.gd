extends RefCounted
## Havariyun ve nekropolü: beş kubbeli büyük kilise, caddenin karşısında yuvarlak imparator mozolesi, açıkta duran porfir lahitler;
## tören meydanında kırık geniş döşeme, devrik sütunlar ve kaideler; servili mezarlık, bekleyen yedek atları.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const SEMT := "Havariyun"
const PARCA := ["havariyun_v2", "imparator_mozolesi", "lahit_a", "lahit_b", "lahit_c", "yol_avlu25", "amastrianon_kaideler", "carsi_revak_sutun_b", "carsi_revak_sutun_a", "servi_a", "bous_kaidesi", "galata_duvar"]
const GIZLE := ["havariyun"]
const EK := {"carp": "ekle"}


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 61)
	# kilise: bugünkü katının üstünde; kuzey ve doğu yüzü eskisiyle aynı hizada, taşan kol batıya ve güneye (cadde daralmaz)
	# boyu bugünkü konma kapağının kotunu tutar (47,1 m)
	d.koy("havariyun_v2", -894.2, -418.8, 270.0, {"y": 20.73, "olcek": Vector3(0.62, 0.97, 0.62)})
	d.kati("havariyun_v2", -907.0, -418.8, 0.0, 20.0, Vector3(10.6, 15.6, 11.0))
	d.kati("havariyun_v2", -894.2, -405.5, 0.0, 20.0, Vector3(11.0, 15.6, 9.8))
	d.sokaklar(-889.0, -423.5, 78.0, "ara", {"seyrek": 0.06})
	# mozole: caddenin doğusunda, kendi setinde
	d.koy("imparator_mozolesi", -849.4, -417.3, 270.0, {"carp": "ekle", "olcek": 0.86, "otur": "min"})
	d.meydan(-858.2, -418.0, 5.0, 12.5, 0.0, {"seyrek": 0.12, "yolsuz": true})
	# tören meydanı: kilisenin batısı ve güneyi, dörtte biri sökülmüş geniş taş
	d.meydan(-920.0, -421.0, 15.0, 35.0, 0.0, {"seyrek": 0.16, "yolsuz": true})
	d.meydan(-896.0, -393.5, 35.0, 12.5, 0.0, {"seyrek": 0.2, "yolsuz": true})
	# lahitler: güneyde sıra sıra, birkaçı mozolenin çevresinde
	for v: Array in [["lahit_a", -911.0, -389.4, 4.0], ["lahit_b", -905.6, -389.0, -3.0], ["lahit_c", -899.2, -389.6, 2.0], ["lahit_a", -892.8, -389.2, 6.0], ["lahit_b", -887.0, -389.8, -5.0],
			["lahit_b", -850.0, -408.7, 4.0], ["lahit_a", -845.4, -408.4, -5.0], ["lahit_c", -845.2, -403.2, 5.0]]:
		d.koy(v[0], v[1], v[2], v[3], EK)
	# devrik sütunlar, kaideler
	d.koy("amastrianon_kaideler", -922.0, -399.0, 20.0, EK)
	d.koy("bous_kaidesi", -920.5, -437.0, 8.0, {"carp": "ekle", "olcek": 0.5})
	for i in 5:
		d.koy("carsi_revak_sutun_b" if i % 3 != 0 else "carsi_revak_sutun_a", -912.0 + i * 6.6, -395.6 + (i % 2) * 1.0, 40.0 * i, {"carp": "ekle", "olcek": 1.35})
	# mezarlık servileri
	for v: Vector2 in [Vector2(-857.6, -425.4), Vector2(-862.2, -423.4), Vector2(-846.4, -425.6), Vector2(-847.4, -404.8), Vector2(-842.6, -410.2), Vector2(-843.4, -400.2), Vector2(-877.5, -389.0), Vector2(-873.0, -391.5), Vector2(-911.5, -388.0), Vector2(-917.0, -390.0)]:
		d.bitki("servi", v.x, v.y)
	# yedek askerin atları
	for q: Array in [[-930.0, -414.0, 90.0, "dur", 0], [-930.4, -411.5, 85.0, "otla", 1], [-930.2, -409.0, 100.0, "dur", 4], [-929.8, -406.4, 95.0, "otla", 2]]:
		d.hayvan("at", q[0], q[1], q[2], q[3], q[4])
	d.koy("esya_araba_a", -927.5, -420.5, 20.0, EK)
	d.serp(["esya_cuval_a", "esya_cuval_b", "esya_sepet_a", "esya_tahta_b"], -927.0, -417.0, 2.2, 6, 0.8)
	d.serp(["ot_a", "ot_kuru", "ot_c", "gelincik", "papatya"], -847.0, -407.0, 7.0, 70, 0.6)
	d.serp(["ot_a", "ot_c", "ot_b", "papatya"], -893.0, -390.0, 14.0, 70, 0.6)
	d.serp(["ot_a", "ot_kuru", "ot_c"], -912.0, -412.0, 22.0, 90, 1.0)
	d.serp(["esya_tas_a", "esya_tas_b", "esya_tas_d", "esya_tas_e", "esya_tas_f"], -907.0, -400.0, 20.0, 34, 1.0)
	d.bitir(ebeveyn)
