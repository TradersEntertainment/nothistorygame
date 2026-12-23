extends "res://tests/_ist/semt_kare.gd"
## (is_b yerel) semt_kare + dok=1: kameranın önündeki çizimlerin dökümü

func _cek(k: Dictionary, y: String) -> void:
	await super(k, y)
	if not arg.has("dok"):
		return
	var o: Array = []
	for n: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree() or n.layers == 0:
			continue
		var ab := n.global_transform * n.get_aabb()
		var c := ab.get_center()
		var d := maxf(0.0, Vector2(c.x - cam.global_position.x, c.z - cam.global_position.z).length() - Vector2(ab.size.x, ab.size.z).length() * 0.5)
		if n.visibility_range_end > 0.0 and d > n.visibility_range_end + 5.0:
			continue
		if d > 60.0:
			continue
		var uc := 0
		var m: Mesh = null
		var ad := 1
		if n is MeshInstance3D:
			m = (n as MeshInstance3D).mesh
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			m = (n as MultiMeshInstance3D).multimesh.mesh
			ad = (n as MultiMeshInstance3D).multimesh.instance_count
			var mm := (n as MultiMeshInstance3D).multimesh
			var yk := 0
			var yer := ""
			for i in mini(ad, 4000):
				var t := n.global_transform * mm.get_instance_transform(i).origin
				if Vector2(t.x - cam.global_position.x, t.z - cam.global_position.z).length() < 26.0:
					yk += 1
					if yk < 7:
						yer += " (%.1f %.1f)" % [t.x, t.z]
			if yk > 0:
				print("YAKIN %s %s ag=%s n=%d%s" % [k["ad"], String(n.get_path()).trim_prefix("/root/").right(100), mm.mesh.resource_name if mm.mesh != null else "", yk, yer])
		if m is ArrayMesh:
			for si in m.get_surface_count():
				uc += ((m as ArrayMesh).surface_get_array_index_len(si) if (m as ArrayMesh).surface_get_array_index_len(si) > 0 else (m as ArrayMesh).surface_get_array_len(si)) / 3
		o.append([d, "%s ad=%d uc=%d d=%.0f c=(%.0f %.1f %.0f) b=(%.1f %.1f %.1f) vr=%.0f-%.0f mal=%s" % [String(n.get_path()).trim_prefix("/root/").right(90), ad, uc * ad, d, c.x, c.y, c.z, ab.size.x, ab.size.y, ab.size.z, n.visibility_range_begin, n.visibility_range_end, n.material_override.resource_name if n.material_override != null else ""]])
	o.sort_custom(func(a, b): return a[0] < b[0])
	for q in o.slice(0, 220):
		print("DOK %s %s" % [k["ad"], q[1]])
