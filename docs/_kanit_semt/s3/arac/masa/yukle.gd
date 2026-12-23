extends Node
## Yalnız verilen betikleri yükler (hızlı ayrıştırma)
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var s: GDScript = load("res://" + a)
		print("YUKLE ", a, " ", s != null and s.can_instantiate())
	get_tree().quit()
