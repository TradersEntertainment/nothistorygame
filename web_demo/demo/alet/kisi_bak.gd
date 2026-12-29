extends SceneTree
## Pişmiş kişilerin dökümü: üçgen basamakları, klipler, eldeki uzun eşyanın ucu var mı. godot --headless --path <demo> -s alet/kisi_bak.gd
func _init() -> void:
	for y in DirAccess.get_files_at("res://pismis/kisi"):
		if not y.ends_with(".res"):
			continue
		var d: Dictionary = load("res://pismis/kisi/" + y).get_meta("figur")
		var u: PackedVector3Array = d.get("uc", PackedVector3Array())
		print("KISI %s ucgen=%s uc=%d%s klip=%s" % [y.get_basename(), d["ucgen"], u.size(), " ilk=%s" % u[0] if u.size() > 0 else "", " ".join(d["klip"].keys())])
	quit()
