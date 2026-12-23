extends RefCounted
## Arnavutköy: karşı kıyı köyü. Veri ozel_koy_veri.gd, kurucu ozel_koy.gd.
const SEMT := "Arnavutköy"
const PARCA := ["ev_31_dukkan", "ev_22_dukkan", "kilise_yikik", "defne_a", "cali_a", "incir_a"]
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")


static func kur(ebeveyn: Node3D, bolum: String) -> void:
	Koy.tek(ebeveyn, "arnavutkoy", bolum)
