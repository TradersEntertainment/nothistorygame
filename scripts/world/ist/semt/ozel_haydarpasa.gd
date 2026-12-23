extends RefCounted
## Haydarpaşa koyu: karşı kıyı köyü. Veri ozel_koy_veri.gd, kurucu ozel_koy.gd.
const SEMT := "Haydarpaşa koyu"
const PARCA := ["koy_ahsap", "koy_samanlik", "bag_agil75", "cinar_a", "dut_a", "cali_a"]
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")


static func kur(ebeveyn: Node3D, bolum: String) -> void:
	Koy.tek(ebeveyn, "haydarpasa", bolum)
