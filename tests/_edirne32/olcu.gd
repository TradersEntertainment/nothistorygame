extends Node
## G32 Faz 0: Edirne sarayı modellerinin ölçü tablosu (model yerel kutusu, katalog gerçek ölçüsüyle ölçek, sonuç boyutu).
## Koşu: godot --headless --path . res://tests/_edirne32/olcu.tscn

const ADLAR := ["edirne_cinar", "edirne_servi", "edirne_elma_agaci", "edirne_simsir_bordur", "edirne_lale_tarhi",
	"edirne_gul_tarhi", "edirne_asma_cardagi", "edirne_tas_seki", "edirne_fiskiye", "edirne_bakir_sini",
	"edirne_kitaplik", "edirne_yazi_masasi", "edirne_gok_kuresi", "edirne_usturlap_askisi", "edirne_kandillik",
	"edirne_harita_levhasi", "edirne_kursu_mushaf", "edirne_divit_hokka", "edirne_minder", "edirne_sedir_yastikli",
	"edirne_hat_levhasi", "otag_ici_rahle", "otag_ici_buyuk_hali", "otag_ici_hali2", "otag_ici_sedir",
	"edirne_kutuk_tabure", "edirne_yontma_kutugu", "edirne_sopa_demeti", "edirne_ok_sadagi", "esya_nisan_hedefi",
	"otag_ici_mangal", "edirne_avlu_duvari", "edirne_rehine_odalari", "edirne_eski_cami", "edirne_uc_serefeli_insaat",
	"edirne_saray_kapisi", "edirne_edirne_evi"]


func _ready() -> void:
	for ad: String in ADLAR:
		if not GModel.var_mi(ad):
			print("OLCU %s YOK" % ad)
			continue
		var ab := GModel.kutu(ad)
		var h := GModel.gercek_hedef(ad)
		var s := float(h["olcek"])
		var sz := ab.size * s
		var k: Dictionary = GModel.katalog().get(ad, {})
		print("OLCU %s kutu=(%.3f %.3f %.3f) gercek=%s ref=%s olcek=%.4f oyunda=(%.2f x %.2f x %.2f) taban_y=%.3f" % [ad,
			ab.size.x, ab.size.y, ab.size.z, str(k.get("gercek", {})), str(k.get("ref", "")), s, sz.x, sz.y, sz.z, ab.position.y])
	for ad: String in ["esya_kitap", "esya_sehzade_defteri", "esya_acik_kitap_kirmizi"]:
		print("OLCU_ESYA %s var=%s" % [ad, EsyaModel.var_mi(ad)])
	print("OLCU BITTI")
	get_tree().quit()
