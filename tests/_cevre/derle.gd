extends Node
## Değişen betikleri yükler, derleme hatasını yazar (kare çekmeden)
func _ready() -> void:
	var k := 0
	var liste: PackedStringArray = []
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("@"):
			liste.append_array(FileAccess.get_file_as_string(a.substr(1)).split("\n", false))      # uzun liste dosyadan
		else:
			liste.append(a)
	for f: String in liste:
		var s = load("res://" + f)
		if s == null or not (s is GDScript) or not (s as GDScript).can_instantiate():
			printerr("DERLENMEDI ", f)
			k += 1
	printerr("DERLE bitti, hata=", k)
	get_tree().quit()
