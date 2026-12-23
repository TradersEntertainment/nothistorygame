extends "res://tests/_ist/is_b_tur.gd"
## (is_b yerel) başsız: ışın ve döküm. isin=json [[ad,x,z,dx,dz,uzunluk],…] ; kamera satırları yer yüklemek için

func _cek(k: Dictionary, _y: String) -> void:
	await _bekle(true)
	for i in 20:
		await get_tree().physics_frame
	var w := get_world_3d().direct_space_state
	for q: Array in JSON.parse_string(FileAccess.get_file_as_string(arg["isin"])):
		if String(q[0]) != String(k["ad"]):
			continue
		var s := ""
		for h: float in [0.6, 1.6, 3.5, 7.0]:
			var a := Vector3(q[1], IstGeo.h(q[1], q[2]) + h, q[2])
			var d := Vector3(q[3], 0, q[4]).normalized()
			var p := PhysicsRayQueryParameters3D.create(a, a + d * float(q[5]))
			var r := w.intersect_ray(p)
			s += " %.1f=%s" % [h, "%.2f(%s n=%.2f,%.2f)" % [a.distance_to(r["position"]), String((r["collider"] as Node).name).left(24), r["normal"].x, r["normal"].z] if not r.is_empty() else "-"]
		print("ISIN %s x=%.1f z=%.1f h=%.2f%s" % [k["ad"], q[1], q[2], IstGeo.h(q[1], q[2]), s])
	if arg.has("dok"):
		_dok(k)


func _dok(k: Dictionary) -> void:
	for n: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree() or n.layers == 0:
			continue
		var ab := n.global_transform * n.get_aabb()
		var c := ab.get_center()
		var d := maxf(0.0, Vector2(c.x - cam.global_position.x, c.z - cam.global_position.z).length() - Vector2(ab.size.x, ab.size.z).length() * 0.5)
		if d > float(arg["dok"]) or (n.visibility_range_end > 0.0 and d > n.visibility_range_end + 5.0) or n.visibility_range_begin > 60.0:
			continue
		var m: Mesh = null
		var ad := 1
		if n is MeshInstance3D:
			m = (n as MeshInstance3D).mesh
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh != null:
			m = (n as MultiMeshInstance3D).multimesh.mesh
			ad = (n as MultiMeshInstance3D).multimesh.instance_count
		var uc := 0
		var mt := ""
		if m is ArrayMesh:
			for si in m.get_surface_count():
				uc += ((m as ArrayMesh).surface_get_array_index_len(si) if (m as ArrayMesh).surface_get_array_index_len(si) > 0 else (m as ArrayMesh).surface_get_array_len(si)) / 3
				var ma := n.material_override if n.material_override != null else m.surface_get_material(si)
				mt = str(ma).left(40) + ("|" + ma.resource_path.get_file() if ma != null else "")
		print("DOK %s %s ad=%d uc=%d d=%.0f c=(%.0f %.1f %.0f) b=(%.1f %.1f %.1f) vr=%.0f-%.0f %s" % [k["ad"], String(n.get_path()).trim_prefix("/root/SemtKare/").right(80), ad, uc * ad, d, c.x, c.y, c.z, ab.size.x, ab.size.y, ab.size.z, n.visibility_range_begin, n.visibility_range_end, mt])
