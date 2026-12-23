extends RefCounted
## Rumeli Hisarı'nın v2 silueti. Zemin ozel_koy.gd, kule ve sur ozel_hisar.gd.
const SEMT := "Rumeli Hisarı"
const PARCA := ["rumeli_kule", "rumeli_bas_bitmis", "rumeli_sur", "rumeli_kapi", "cinar_a", "cali_a", "kutuk_a"]
const Koy := preload("res://scripts/world/ist/semt/ozel_koy.gd")
const Hisar := preload("res://scripts/world/ist/semt/ozel_hisar.gd")


static func kur(ebeveyn: Node3D, bolum: String) -> void:
	Koy.tek(ebeveyn, "rumeli_hisari", bolum)
	Hisar.rumeli(ebeveyn)
