extends Node
## Semt klasörünün betikleri ayrışıyor ve ozel_* parçaları kitte var mı (hızlı; tam denetim: tests/parse_check.tscn)
func _ready() -> void:
	var K := "res://scripts/world/ist/semt/"
	var Kit = load(K + "semt_kit.gd")
	var n := 0
	var kotu := 0
	for f: String in DirAccess.get_files_at(K):
		if not f.ends_with(".gd"):
			continue
		n += 1
		var s := load(K + f) as GDScript
		if s == null or not s.can_instantiate():
			kotu += 1
			print("AYRIS HATA " + f)
		elif f.begins_with("ozel_"):
			for p: String in s.get_script_constant_map().get("PARCA", []):
				if not Kit.var_mi(p):
					print("AYRIS PARCA YOK %s %s" % [f, p])
	print("AYRIS OZET betik=%d hata=%d" % [n, kotu])
	get_tree().quit()
