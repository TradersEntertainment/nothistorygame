extends RefCounted
## Beylerbeyi: karşı kıyı köyü. Veri ozel_koy_veri.gd, kurucu ozel_koy.gd.
const SEMT := "Beylerbeyi"
const PARCA := ["ev_13_sira", "ev_44_sira", "kilise_hac", "erguvan_a", "fistik_cami_a", "servi_a"]
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")


static func kur(ebeveyn: Node3D, bolum: String) -> void:
	Koy.tek(ebeveyn, "beylerbeyi", bolum)
