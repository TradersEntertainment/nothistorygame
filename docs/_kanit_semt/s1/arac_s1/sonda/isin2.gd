extends "res://tests/_ist/semt_kare.gd"
## nokta=<ad>:x,y+x,y;<ad>:x,y (960×540 pikseli) → değen ilk üçgenler ve malzemeleri. Ekransız koşar.

func _cek(k: Dictionary, _y: String) -> void:
	await _bekle(true)
	for b: String in String(arg["nokta"]).split(";", false):
		if b.get_slice(":", 0) != k["ad"]:
			continue
		for q: String in b.get_slice(":", 1).split("+", false):
			isin(k, Vector2(float(q.get_slice(",", 0)), float(q.get_slice(",", 1))))

func isin(k: Dictionary, px: Vector2) -> void:
	var f: float = tan(deg_to_rad(cam.fov * 0.5))
	var l := Vector3((px.x / 480.0 - 1.0) * f * 960.0 / 540.0, (1.0 - px.y / 270.0) * f, -1.0).normalized()
	var o := cam.global_position
	var n := cam.global_basis * l
	var hit := []
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or g.layers == 0:
			continue
		var m: Mesh = null
		var xs: Array = []
		if g is MeshInstance3D:
			m = g.mesh
			xs = [g.global_transform]
		elif g is MultiMeshInstance3D and g.multimesh != null:
			m = g.multimesh.mesh
			for i in g.multimesh.instance_count:
				xs.append(g.global_transform * g.multimesh.get_instance_transform(i))
		if m == null:
			continue
		var kb := m.get_aabb().grow(0.05)
		var uz := o.distance_to((g.global_transform * g.get_aabb()).get_center())
		if (g.visibility_range_begin > 0.0 and uz < g.visibility_range_begin) or (g.visibility_range_end > 0.0 and uz > g.visibility_range_end):
			continue
		for x: Transform3D in xs:
			if absf(x.basis.determinant()) < 1e-9:
				continue
			var t := x.affine_inverse()
			if not kb.intersects_segment(t * o, t * (o + n * 900.0)):
				continue
			for si in m.get_surface_count():
				var ar := m.surface_get_arrays(si)
				var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
				var ix = ar[Mesh.ARRAY_INDEX]
				var vi: bool = ix != null and ix.size() > 0
				for q in (ix.size() if vi else v.size()) / 3:
					var a: int = ix[q * 3] if vi else q * 3
					var h = Geometry3D.ray_intersects_triangle(o, n, x * v[a], x * v[ix[q * 3 + 1] if vi else q * 3 + 1], x * v[ix[q * 3 + 2] if vi else q * 3 + 2])
					if h == null:
						continue
					var mt: Material = g.material_override if g.material_override != null else m.surface_get_material(si)
					var md := "-"
					if mt is ShaderMaterial:
						md = "SH " + String((mt as ShaderMaterial).shader.resource_path).get_file() + " " + str(mt.get_meta_list())
					elif mt is StandardMaterial3D:
						md = "SM %s doku=%s" % [(mt as StandardMaterial3D).albedo_color.to_html(), (mt as StandardMaterial3D).albedo_texture]
					var rk = ar[Mesh.ARRAY_COLOR]
					hit.append([o.distance_to(h), "%.1f m %s/%s renk=%s %s nokta=%s" % [o.distance_to(h), g.get_parent().name, g.name, rk[a].to_html() if rk != null and rk.size() > 0 else "-", md, h]])
	hit.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	print("ISIN2 ", k["ad"], " ", px, " adet=", hit.size())
	for q: Array in hit.slice(0, 5):
		print("ISIN2   ", q[1])
