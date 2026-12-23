extends SceneTree
func _init() -> void:
	for a in ["ufuk", "ufuk_ege", "ufuk_trakya"]:
		var r: ArrayMesh = load("res://assets/ist3d/s3/%s.res" % a)
		var m := ArrayMesh.new()
		for k in r.get_meta_list(): m.set_meta(k, r.get_meta(k))
		m.resource_name = r.resource_name
		for i in r.get_surface_count():
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, r.surface_get_arrays(i), [], {}, Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
			m.surface_set_name(i, r.surface_get_name(i)); m.surface_set_material(i, r.surface_get_material(i))
		var h := "/tmp/claude-0/s/883452612122/scratchpad/sik/%s.res" % a
		var e := ResourceSaver.save(m, h, ResourceSaver.FLAG_COMPRESS)
		var q: ArrayMesh = ResourceLoader.load(h, "", ResourceLoader.CACHE_MODE_IGNORE)
		for i in r.get_surface_count():
			var A := r.surface_get_arrays(i); var B := q.surface_get_arrays(i)
			var dv := Vector3.ZERO; var dn := 0.0; var dc := 0.0; var du := 0.0
			var v0: PackedVector3Array = A[0]; var v1: PackedVector3Array = B[0]
			var n0 := PackedVector3Array(); var n1 := PackedVector3Array()
			if A[1] is PackedVector3Array: n0 = A[1]; n1 = B[1]
			var c0: PackedColorArray = A[3]; var c1: PackedColorArray = B[3]
			var u0 := PackedVector2Array(); var u1 := PackedVector2Array()
			if A[4] is PackedVector2Array: u0 = A[4]; u1 = B[4]
			for j in v0.size():
				dv = dv.max((v0[j] - v1[j]).abs())
				if n0.size(): dn = maxf(dn, rad_to_deg(n0[j].angle_to(n1[j])))
				dc = maxf(dc, absf(c0[j].r - c1[j].r) + absf(c0[j].g - c1[j].g) + absf(c0[j].b - c1[j].b) + absf(c0[j].a - c1[j].a))
				if u0.size(): du = maxf(du, (u0[j] - u1[j]).length())
			print("UFSIK ", a, " y", i, " err=", e, " bayt=", FileAccess.get_file_as_bytes(h).size(), " sapma=", dv, " normal=%.2f renk=%.4f uv=%.5f" % [dn, dc, du], " indeks_ayni=", A[12] == B[12], " meta=", r.get_meta_list(), " ad=", r.surface_get_name(i), " mat=", r.surface_get_material(i))
	quit()
