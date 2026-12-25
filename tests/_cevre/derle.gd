extends Node
## Değişen betikleri yükler, derleme hatasını yazar (kare çekmeden)
func _ready() -> void:
	var k := 0
	for f: String in OS.get_cmdline_user_args():
		var s = load("res://" + f)
		if s == null or not (s is GDScript) or not (s as GDScript).can_instantiate():
			printerr("DERLENMEDI ", f)
			k += 1
	printerr("DERLE bitti, hata=", k)
	get_tree().quit()
