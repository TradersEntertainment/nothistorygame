extends SceneTree
## Bir .scn'nin içini yazar (düğüm, yer, kutu, malzeme): godot --headless --path C:/oyun/web/demo -s alet/bak_scn.gd -- res://pismis/batarya.scn …
func _init() -> void:
	for y in OS.get_cmdline_user_args():
		var n := (load(y) as PackedScene).instantiate()
		print("== ", y)
		_yaz(n, 0)
		n.free()
	quit()

func _yaz(n: Node, d: int) -> void:
	var s := "  ".repeat(d) + n.name + " " + n.get_class()
	if n is Node3D:
		s += " yer=%s don=%s" % [(n as Node3D).position, (n as Node3D).rotation_degrees]
	if n is MeshInstance3D and (n as MeshInstance3D).mesh:
		var m := (n as MeshInstance3D).mesh
		s += " kutu=%s yuzey=%d golge=%d uc=" % [m.get_aabb(), m.get_surface_count(), (n as MeshInstance3D).cast_shadow]
		for i in m.get_surface_count():
			var mt: Material = (n as MeshInstance3D).get_active_material(i)
			s += "%d(%s) " % [(m as ArrayMesh).surface_get_array_index_len(i) / 3, mt.resource_path.get_file() if mt else "-"]
	print(s)
	for c in n.get_children():
		_yaz(c, d + 1)
