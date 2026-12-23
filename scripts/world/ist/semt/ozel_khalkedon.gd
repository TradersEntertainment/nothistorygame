extends RefCounted
## Khalkedon: karşı kıyı köyü. Veri ozel_koy_veri.gd, kurucu ozel_koy.gd.
const SEMT := "Khalkedon"
const PARCA := ["ev_13_sira", "ev_50_sira", "ev_56_sira", "ev_9_sira", "kilise_yikik", "zeytin_a", "servi_a", "incir_a"]
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")


static func kur(ebeveyn: Node3D, bolum: String) -> void:
	Koy.tek(ebeveyn, "khalkedon", bolum)
