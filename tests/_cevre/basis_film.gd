extends Node
## Sıfır taban denetimi, gerçek çekimde (ekransız): betikleri basis_dene ile sarar, sonra fragman sahnesine geçer. Çekim seçimi aynı: -- set=… only=…
const BD := preload("res://tests/_cevre/basis_dene.gd")


func _ready() -> void:
	for d: String in ["res://scripts/npc/", "res://scripts/level/"]:
		for f in DirAccess.get_files_at(d):
			if not f.ends_with(".gd") or (d.ends_with("level/") and not f in ["fig_costume.gd", "bureau.gd", "el_ik.gd"]):
				continue
			var t := FileAccess.get_file_as_string(d + f)
			if "Quaternion(" in t or "get_rotation_quaternion" in t or "interpolate_with" in t:
				BD._sar(d + f)
	var s := Timer.new()
	s.wait_time = 5.0
	s.autostart = true
	s.timeout.connect(func() -> void: print("BASIS sayim ", BD.kotu))
	get_tree().root.add_child.call_deferred(s)
	get_tree().change_scene_to_file.call_deferred("res://tests/_cevre/fragman/gameplay.tscn")
