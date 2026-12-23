extends RefCounted
## Havariyun ve nekropolü: tören meydanında kırık geniş döşeme, devrik sütunlar ve kaideler; kilisenin doğusunda servili mezarlık, açıkta duran lahitler;
## evlere devşirilmiş mermer; bekleyen yedek atları. Kilisenin gövdesi P17'nin ikinci sürümünü bekler.
const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const SEMT := "Havariyun"
const PARCA := ["yol_mese25_a", "yol_mese25_kr1", "yol_mese25_kr2", "yol_avlu25", "amastrianon_kaideler", "carsi_revak_sutun_b", "carsi_revak_sutun_a", "servi_a", "su_yalak_a", "bous_kaidesi", "galata_duvar"]
const EK := {"carp": "ekle"}


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	var d := Diz.new(SEMT, 61)
	# tören meydanı: kilisenin batısı ve güneyi, dörtte biri sökülmüş geniş taş
	d.meydan(-916.0, -424.0, 18.0, 34.0, 0.0, {"seyrek": 0.26, "delik": 0.0})
	d.meydan(-893.0, -398.0, 34.0, 15.0, 0.0, {"seyrek": 0.3})
	d.meydan(-866.0, -424.0, 14.0, 30.0, 0.0, {"seyrek": 0.35})
	# devrik sütunlar, kaideler
	d.koy("amastrianon_kaideler", -921.0, -402.0, 20.0, EK)
	d.koy("bous_kaidesi", -921.5, -437.0, 8.0, {"carp": "ekle", "olcek": 0.62})
	for i in 7:
		d.koy("carsi_revak_sutun_b" if i % 3 != 0 else "carsi_revak_sutun_a", -911.0 + i * 5.6, -392.5 + (i % 2) * 1.2, 40.0 * i, {"carp": "ekle", "olcek": 1.35})
	# nekropol: servi kümesi, lahitler sıra sıra
	for v: Vector2 in [Vector2(-851.0, -433.0), Vector2(-846.5, -428.0), Vector2(-852.5, -424.5), Vector2(-843.0, -421.0), Vector2(-847.5, -414.0), Vector2(-853.5, -411.5), Vector2(-841.5, -432.0), Vector2(-858.0, -440.0), Vector2(-851.0, -441.0)]:
		d.bitki("servi", v.x, v.y)
	for v: Array in [[-855.5, -431.0, 80.0], [-855.0, -427.0, 92.0], [-848.5, -423.5, 85.0], [-849.0, -418.5, 95.0], [-844.5, -425.5, 88.0], [-845.0, -412.0, 70.0], [-857.0, -436.0, 100.0]]:
		d.koy("su_yalak_a", v[0], v[1], v[2], {"carp": "ekle", "olcek": Vector3(1.05, 1.5, 1.05)})
	d.tas_duvar([Vector2(-861.0, -445.0), Vector2(-840.0, -444.0)], 1.3, 0.5, EK)
	d.tas_duvar([Vector2(-838.5, -443.0), Vector2(-838.5, -424.0)], 1.3, 0.5, EK)
	# yedek askerin atları
	for q: Array in [[-930.0, -414.0, 90.0, "dur", 0], [-930.4, -411.5, 85.0, "otla", 1], [-930.2, -409.0, 100.0, "dur", 4], [-929.8, -406.4, 95.0, "otla", 2]]:
		d.hayvan("at", q[0], q[1], q[2], q[3], q[4])
	d.koy("esya_araba_a", -927.0, -418.5, 20.0, EK)
	d.serp(["esya_cuval_a", "esya_cuval_b", "esya_sepet_a", "esya_tahta_b"], -926.0, -415.0, 2.6, 6, 0.8)
	d.serp(["ot_a", "ot_kuru", "ot_c", "gelincik", "papatya"], -848.0, -426.0, 12.0, 80, 0.7)
	d.serp(["ot_a", "ot_kuru", "ot_c"], -905.0, -405.0, 26.0, 90, 1.0)
	d.serp(["esya_tas_a", "esya_tas_b", "esya_tas_d", "esya_tas_e", "esya_tas_f"], -905.0, -400.0, 22.0, 40, 1.0)
	d.bitir(ebeveyn)
