extends Node3D
## Beyaz pikselin ışını: değen bütün üçgenler, düğümün çizim ayarlarıyla
func _ready() -> void:
	_kos.call_deferred()
func _kos() -> void:
	IstDunya.butce_us = 250000
	IstSehir.on_pisirme = false
	var c := IstGeo.w2(-4440, 1420)
	var d := IstDunya.build(self, false, Vector3(c.x, 30, c.y))
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(c.x, IstGeo.h(c.x, c.y) + 14.0, c.y)
	cam.rotation = Vector3(deg_to_rad(-22), deg_to_rad(-300), 0)
	cam.current = true
	d.izle = cam
	for i in 45:
		await get_tree().process_frame
	var o := cam.position
	for px: Vector2 in [Vector2(260, 144), Vector2(300, 140), Vector2(260, 175)]:
		var f := tan(deg_to_rad(35.0))
		var l := Vector3((px.x / 240.0 - 1.0) * f * 480.0 / 270.0, (1.0 - px.y / 135.0) * f, -1.0).normalized()
		var n := cam.basis * l
		var hit := []
		for g: MeshInstance3D in get_tree().root.find_children("*", "MeshInstance3D", true, false):
			if g.mesh == null or not g.is_visible_in_tree():
				continue
			var ters := g.global_transform.affine_inverse()
			if not g.mesh.get_aabb().grow(0.3).intersects_segment(ters * o, ters * (o + n * 900.0)):
				continue
			for si in g.mesh.get_surface_count():
				var ar := g.mesh.surface_get_arrays(si)
				var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
				var ix = ar[Mesh.ARRAY_INDEX]
				var vi: bool = ix != null and ix.size() > 0
				for k in (ix.size() if vi else v.size()) / 3:
					var A := g.global_transform * v[ix[k * 3] if vi else k * 3]
					var B := g.global_transform * v[ix[k * 3 + 1] if vi else k * 3 + 1]
					var C := g.global_transform * v[ix[k * 3 + 2] if vi else k * 3 + 2]
					var h = Geometry3D.ray_intersects_triangle(o, n, A, B, C)
					if h != null:
						var on := (B - A).cross(C - A).dot(n) > 0.0
						hit.append([o.distance_to(h), "%.1f m %s %s bas=%.0f son=%.0f katman=%d aabb_merkez=%.0f y=%.2f arazi=%.2f nokta=%s" % [o.distance_to(h), "ON" if on else "ARKA", String(d.get_path_to(g)).right(70), g.visibility_range_begin, g.visibility_range_end, g.layers, o.distance_to((g.global_transform * g.get_aabb()).get_center()), h.y, IstGeo.h(h.x, h.z), h]])
		hit.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
		printerr("ISIN ", px, " adet=", hit.size())
		for q: Array in hit.slice(0, 8):
			printerr("ISIN   ", q[1])
	get_tree().quit()
