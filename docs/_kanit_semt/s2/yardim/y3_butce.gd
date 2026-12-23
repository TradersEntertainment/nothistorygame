extends Node
## kendi payım: kamera başına görünen üçgen (görüş konisi + görünürlük aralığı), dünya açılmadan
func _ready() -> void:
	var K: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://docs/_kanit_semt/s2/kamera_y3.json"))
	for q: Array in [["ozel_eyup", "eyup"], ["ozel_haskoy", "haskoy"], ["ozel_kasimpasa", "kasimpasa"], ["ozel_kizak", "kizak"], ["ozel_pera_bag", "pera_bag"], ["ozel_halic_ucu", "halic_ucu"]]:
		var kok := Node3D.new()
		add_child(kok)
		load("res://scripts/world/ist/semt/%s.gd" % q[0]).kur(kok, "")
		await get_tree().process_frame
		var L: Array = kok.find_children("*", "GeometryInstance3D", true, false)
		for ad: String in ["g1", "g2", "g3"]:
			var c: Dictionary = K[q[1]][ad]
			var o := Vector3(c["x"], 0, c["z"])
			o.y = maxf(IstGeo.h(o.x + IstGeo.OX, o.z + IstGeo.OZ), 0.0) + float(c.get("h", 1.7))
			var b := Vector3(c["bak"][0], o.y, c["bak"][1])
			var yon := (b - o); yon.y = 0; yon = yon.normalized()
			var tp := {}
			var top := 0
			var ciz := 0
			for n in L:
				var g := n as GeometryInstance3D
				var m: Mesh = null
				var ad_ := ""
				var T: Array = []
				if g is MultiMeshInstance3D and g.multimesh != null:
					m = g.multimesh.mesh
					T = [g.global_position]
				elif g is MeshInstance3D:
					m = g.mesh
				if m == null: continue
				var uc := 0
				for s in m.get_surface_count():
					uc += (m.surface_get_array_index_len(s) if m is ArrayMesh and m.surface_get_array_index_len(s) > 0 else (m.surface_get_array_len(s) if m is ArrayMesh else 0)) / 3
				if g is MultiMeshInstance3D: uc *= g.multimesh.instance_count
				var merkez: Vector3 = g.global_transform * g.get_aabb().get_center() - Vector3(IstGeo.OX, 0, IstGeo.OZ)
				var r := g.get_aabb().size.length() * 0.5
				var u := merkez - o; u.y = 0
				var uz := u.length()
				if g.visibility_range_end > 0.0 and uz > g.visibility_range_end: continue
				if g.visibility_range_begin > 0.0 and uz < g.visibility_range_begin: continue
				if g.visibility_parent != NodePath(""):
					var u1 := g.get_node_or_null(g.visibility_parent) as GeometryInstance3D
					if u1 != null:
						var m1: Vector3 = u1.global_transform * u1.get_aabb().get_center() - Vector3(IstGeo.OX, 0, IstGeo.OZ)
						if Vector2(m1.x - o.x, m1.z - o.z).length() > u1.visibility_range_begin: continue
				if uz > r and u.dot(yon) < -r: continue
				if uz > r + 1.0 and rad_to_deg(acos(clampf(u.normalized().dot(yon), -1, 1))) > 52.0 + rad_to_deg(asin(clampf(r / uz, 0, 1))): continue
				var kk := String(g.name).rstrip("0123456789").rstrip("_")
				if not tp.has(kk): tp[kk] = 0
				tp[kk] += uc
				top += uc
				ciz += m.get_surface_count()
			var A: Array = tp.keys()
			A.sort_custom(func(x, y): return tp[x] > tp[y])
			print("KG %s_%s cizim=%d ucgen=%d  %s" % [q[1], ad, ciz, top, ", ".join(A.slice(0, 9).map(func(x): return "%s=%dk" % [x, tp[x] / 1000]))])
		print("KG   dugum=", L.size())
		kok.queue_free()
	get_tree().quit()
