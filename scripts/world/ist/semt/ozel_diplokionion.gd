extends RefCounted
## Diplokionion: karşı kıyı köyü. Veri ozel_koy_veri.gd, kurucu ozel_koy.gd.
const SEMT := "Diplokionion"
const PARCA := ["koy_balikci", "koy_balikci_bos", "incir_a", "cinar_a", "cali_a"]
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")


static func kur(ebeveyn: Node3D, bolum: String) -> void:
	Koy.tek(ebeveyn, "diplokionion", bolum)
