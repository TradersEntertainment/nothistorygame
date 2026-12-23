extends RefCounted
## Trakya ovasının üç boş köyü (oyuncu varamaz; uçuşta batı ufkunun önünde). Veri ozel_koy_veri.gd, kurucu ozel_koy.gd.
const SEMT := "Trakya köyleri"
const PARCA := ["koy_kerpic_yanik", "koy_ahsap_yanik", "koy_kerpic", "koy_samanlik", "koy_ahir", "kilise_yikik", "cinar_a", "ihlamur_a", "dut_a", "servi_a", "cali_a"]
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")


static func kur(ebeveyn: Node3D, bolum: String) -> void:
	for ad: String in ["trakya_a", "trakya_b", "trakya_c"]:
		Koy.tek(ebeveyn, ad, bolum)
