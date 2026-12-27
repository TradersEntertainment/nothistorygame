extends Node
## W19-M adım 8: sahne notu gecikmesi birim denetimi (hud._not_gecikme)

func _ready() -> void:
	var H = load("res://scripts/ui/hud.gd")
	var h = H.new()
	for c in [["Kimsiniz? Saat üç buçuk! (Donup kalır.)", "donup kal"], ["(Güler.) Ne diyorsun?", "güler"],
			["Bu ne böyle? (Güler.) Olur mu hiç?", "güler"], ["Yok.", ""]]:
		print("NOTGEC %s -> %.3f" % [c[0], h._not_gecikme(c[0], c[1], "YOK_ANAHTAR")])
	h.free()
	get_tree().quit()
