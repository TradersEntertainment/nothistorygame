extends SceneTree
func _init() -> void:
	for a in ["ufuk", "ufuk_ege", "ufuk_trakya", "siluet_sur", "siluet_eski"]:
		var r: ArrayMesh = load("res://assets/ist3d/s3/%s.res" % a)
		for i in r.get_surface_count():
			var A := r.surface_get_arrays(i)
			var v: PackedVector3Array = A[0]
			var d := {}
			for p in v: d[p] = 1
			var s := ""
			for k in A.size():
				if A[k] != null: s += "%d:%s(%d) " % [k, type_string(typeof(A[k])), A[k].size()]
			print("BICIM ", a, " y", i, " fmt=", r.surface_get_format(i), " kutu=", r.get_aabb(), " ayri_nokta=", d.size(), " ", s)
	quit()
