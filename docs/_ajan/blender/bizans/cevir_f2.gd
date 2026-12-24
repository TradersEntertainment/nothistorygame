extends SceneTree
## F2: ara klasördeki .i3d ağları → assets/ist3d/bizans/<ad>.res   (tools/ist3d/cevir.gd okuyucusu)
##   godot --headless --path . -s docs/_ajan/blender/bizans/cevir_f2.gd -- ara=/klasör [sec=avlu_]
const Cevir := preload("res://tools/ist3d/cevir.gd")


func _init() -> void:
	var a := {}
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		a[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://assets/ist3d/bizans"))
	for f in DirAccess.get_files_at(a["ara"]):
		if f.ends_with(".i3d") and f.begins_with(a.get("sec", "")):
			var m := Cevir.oku(String(a["ara"]).path_join(f), f.ends_with("_g.i3d"))
			var y := "res://assets/ist3d/bizans/" + f.get_basename() + ".res"
			var h := ResourceSaver.save(m, y, ResourceSaver.FLAG_COMPRESS)
			print("F2CEVIR %s %s %d KB hata=%d" % [f, m.get_aabb(), FileAccess.get_file_as_bytes(y).size() / 1024, h])
	quit()
