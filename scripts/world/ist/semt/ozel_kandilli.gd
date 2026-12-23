extends RefCounted
## Kandilli: karşı kıyı köyü. Veri ozel_koy_veri.gd, kurucu ozel_koy.gd.
const SEMT := "Kandilli"
const PARCA := ["ev_31_dukkan", "ev_22_dukkan", "servi_a", "fistik_cami_a", "cali_a"]
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")


static func kur(ebeveyn: Node3D, bolum: String) -> void:
	Koy.tek(ebeveyn, "kandilli", bolum)
