extends Node3D
## Büro'nun kurulumu kaç ms, ne kadarı eşya aracından (ofis.gd) geliyor. OFIS_SINA=1: hazır ağ, örülenle aynı mı
const Ofis := preload("res://scripts/level/ofis.gd")

func _ready() -> void:
	for ad: String in ["Bureau", "Cadde77", "HirdavatShop"]:
		for q: Dictionary in ProjectSettings.get_global_class_list():
			if q["class"] != ad:
				continue
			for k in Ofis.say:
				Ofis.say[k] = 0
			var t := Time.get_ticks_msec()
			var b: Node = load(q["path"]).new()
			add_child(b)
			print("BUROSURE %s %d ms parca=%d ofis=%s" % [ad, Time.get_ticks_msec() - t, b.find_children("*", "", true, false).size(), Ofis.say])
			b.queue_free()
	load("res://scripts/world/ist/sokak.gd").onbellek_bekle()
	print("BUROSURE BITTI")
	get_tree().quit()
