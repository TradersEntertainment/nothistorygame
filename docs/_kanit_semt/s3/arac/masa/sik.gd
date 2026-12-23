extends SceneTree
func _init() -> void:
	for a in ["ufuk", "ufuk_ege", "ufuk_trakya", "siluet_sur", "siluet_eski"]:
		var y := "res://assets/ist3d/s3/%s.res" % a
		var r: Resource = ResourceLoader.load(y, "", ResourceLoader.CACHE_MODE_IGNORE)
		var h := "/tmp/claude-0/s/883452612122/scratchpad/sik/%s.res" % a
		var e := ResourceSaver.save(r, h, ResourceSaver.FLAG_COMPRESS)
		var r2: Resource = ResourceLoader.load(h, "", ResourceLoader.CACHE_MODE_IGNORE)
		var ayni := true
		var n := 0
		if r is ArrayMesh:
			for i in r.get_surface_count():
				n += r.surface_get_array_len(i)
				ayni = ayni and var_to_bytes(r.surface_get_arrays(i)) == var_to_bytes(r2.surface_get_arrays(i)) and r.surface_get_format(i) == r2.surface_get_format(i)
		print("SIK ", a, " ", r.get_class(), " err=", e, " kose=", n, " eski=", FileAccess.get_file_as_bytes(y).size(), " yeni=", FileAccess.get_file_as_bytes(h).size(), " ayni=", ayni, " meta=", r.get_meta_list() == r2.get_meta_list(), " bas=", FileAccess.get_file_as_bytes(y).slice(0, 4).get_string_from_ascii())
	quit()
