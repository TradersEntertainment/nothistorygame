extends "res://scripts/chapter3.gd"


func _run() -> void:
	pass


func _load_bureau() -> void:
	if has_meta("bos"):
		bureau = Bureau.new()
		var bd := Node3D.new()
		bd.add_child(bureau)      # ağaçta değil: kurulmaz (garaj denemesi hızlı açılsın)
		return
	super._load_bureau()
