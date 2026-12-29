extends SceneTree
func _init() -> void:
	for k in ["res://kod/", "res://kod/adim/"]:
		for f in DirAccess.get_files_at(k):
			if f.ends_with(".gd"):
				load(k + f)
	quit()
