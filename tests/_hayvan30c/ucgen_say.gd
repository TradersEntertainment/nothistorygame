extends Node
## G30c: 28o uzak sürü ağlarının üçgen sayıları (başsız): öküz pişmiş ağı (katman 0/1), boyunduruk ağı, eski köşe renkli çift
const HP := preload("res://scripts/npc/hayvan_pisir.gd")

func _ready() -> void:
	for tur in ["okuz", "at", "deve", "koyun"]:
		for poz in ["dur", "yat"]:
			if poz == "yat" and tur == "at":
				continue
			var s := ""
			for k in 3:
				var acc = HP.renkli(tur, 1.5, poz, k)
				s += " k%d=%d" % [k, acc.v.size() / 3]
			print("UCGEN renkli %s %s:%s" % [tur, poz, s])
	var y := HayvanModel.boyunduruk_ag(1.5)
	var t := 0
	for si in y.get_surface_count():
		var n := y.surface_get_array_index_len(si)
		t += (n if n > 0 else y.surface_get_array_len(si)) / 3
	print("UCGEN boyunduruk_ag yuzey=%d ucgen=%d" % [y.get_surface_count(), t])
	var acc = HayvanModel.boyunduruk_acc(1.5, Vector3.ZERO)
	print("UCGEN boyunduruk_acc %d" % [acc.v.size() / 3])
	get_tree().quit()
