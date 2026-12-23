extends RefCounted
## Anadolu Hisarı'nın v2 silueti. Zemin ozel_koy.gd, kule ve sur ozel_hisar.gd.
const SEMT := "Anadolu Hisarı"
const PARCA := ["galata_sur_kule", "galata_sur_dilim", "koy_osmanli", "koy_ahsap", "cinar_a", "ihlamur_a", "cali_a"]
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")
const Hisar := preload("res://scripts/world/ist/semt/ozel_hisar.gd")


static func kur(ebeveyn: Node3D, bolum: String) -> void:
	Koy.tek(ebeveyn, "anadolu_hisari", bolum)
	Hisar.anadolu(ebeveyn)
