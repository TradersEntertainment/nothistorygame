extends RefCounted
## Kandilli: karşı kıyı köyü. Veri ozel_koy_veri.gd, kurucu ozel_koy.gd.
const SEMT := "Kandilli"
const PARCA := ["koy_ahsap", "servi_a", "fistik_cami_a", "cali_a", "kiyi_baraka34", "kiyi_baraka42", "kiyi_fener_basi", "kayik_0", "kayik_2"]
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")


static func kur(ebeveyn: Node3D, bolum: String) -> void:
	Koy.tek(ebeveyn, "kandilli", bolum)
