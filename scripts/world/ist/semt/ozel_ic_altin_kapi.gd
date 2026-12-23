extends RefCounted
## Altın Kapı bostanları: yer örtüsü. Veri ozel_ic_veri.gd, kurucu ozel_ic.gd.
const SEMT := "Altın Kapı bostanları"
const Ic := preload("res://scripts/world/ist/semt/ozel_ic.gd")


static func kur(ebeveyn: Node3D, _bolum: String) -> void:
	Ic.tek(ebeveyn, "altin_kapi")
