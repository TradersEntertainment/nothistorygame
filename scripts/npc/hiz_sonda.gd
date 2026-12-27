extends RefCounted
## HIZ 44: yerel kitaplık GDScript örneğinin üye dizisinin yerini bu betikle bulur ve doğrular (tools/hiz/src/hiz_cekirdek.cpp,
## yerlesim_bul). İlk iki üyenin sırası ve değerleri orada sabit: değiştirme.
var a := 0x5A17C0DE1122334
var b := 1234.5678
static var sa := 0x5A17C0DE5566778
static var sb := 8765.4321


static func dugum() -> Node3D:
	return preload("res://scripts/npc/hiz_sonda_dugum.gd").new()
