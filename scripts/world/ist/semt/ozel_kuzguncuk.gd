extends RefCounted
## Kuzguncuk: karşı kıyı köyü. Veri ozel_koy_veri.gd, kurucu ozel_koy.gd.
const SEMT := "Kuzguncuk"
const PARCA := ["ev_22_dukkan", "ev_31_dukkan", "ev_44_sira", "ev_55_sira", "kilise_yikik", "erguvan_a", "dut_a", "incir_a", "servi_a"]
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")


static func kur(ebeveyn: Node3D, bolum: String) -> void:
	Koy.tek(ebeveyn, "kuzguncuk", bolum)
