extends RefCounted
## Ortaköy: karşı kıyı köyü. Veri ozel_koy_veri.gd, kurucu ozel_koy.gd.
const SEMT := "Ortaköy"
const PARCA := ["ev_55_sira", "ev_56_sira", "ev_13_sira", "kilise_tek", "cinar_a", "dut_a", "servi_a"]
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")


static func kur(ebeveyn: Node3D, bolum: String) -> void:
	Koy.tek(ebeveyn, "ortakoy", bolum)
