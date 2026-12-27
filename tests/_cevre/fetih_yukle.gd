extends Node
## Film senaryoları derleniyor mu (başsız): sıraya giren film açılınca söz dizimi hatasıyla boşa gitmesin
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.ends_with(".gd"):
			var s = load(a)
			print("YUKLE %s %s" % [a.get_file(), "TAMAM" if s != null and s.can_instantiate() else "HATA"])
	get_tree().quit()
