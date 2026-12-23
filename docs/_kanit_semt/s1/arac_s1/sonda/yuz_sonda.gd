extends Node3D
## 1 m'lik harita: her noktada arazi/etek/dilimin en üst yüzü (duvar üstü hariç); yüz yoksa '#', yalnız derinde varsa rakam (kaç m altta)
func _ready() -> void:
	_kos.call_deferred()
func _kos() -> void:
	var R := Rect2(-1604, -536, 44, 44)
	var c := R.get_center()
	var d := IstDunya.build(self)
	var s := IstSehir.active
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(-1554, IstGeo.h(-1554, -497) + 14.0, -497)
	cam.look_at(Vector3(c.x, 15, c.y))
	cam.current = true
	d.izle = cam
	for i in 500:
		await get_tree().process_frame
	var top := {}
	var ad := {}
	for g: MeshInstance3D in d.find_children("*", "MeshInstance3D", true, false):
		if g.mesh == null or not g.is_visible_in_tree() or String(g.name).begins_with("Deniz"):
			continue
		var wb := g.global_transform * g.mesh.get_aabb()
		if not Rect2(wb.position.x, wb.position.z, wb.size.x, wb.size.z).intersects(R):
			continue
		if g.visibility_range_begin > 0.0:
			continue
		for si in g.mesh.get_surface_count():
			var ar := g.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var ix = ar[Mesh.ARRAY_INDEX]
			var var_ix: bool = ix != null and ix.size() > 0
			for k in (ix.size() if var_ix else v.size()) / 3:
				var A := g.global_transform * v[ix[k * 3] if var_ix else k * 3]
				var B := g.global_transform * v[ix[k * 3 + 1] if var_ix else k * 3 + 1]
				var C := g.global_transform * v[ix[k * 3 + 2] if var_ix else k * 3 + 2]
				var nr := (B - A).cross(C - A)
				if nr.y >= -1e-6:
					continue
				var x0 := maxi(int(R.position.x), ceili(minf(A.x, minf(B.x, C.x))))
				var x1 := mini(int(R.end.x) - 1, floori(maxf(A.x, maxf(B.x, C.x))))
				var z0 := maxi(int(R.position.y), ceili(minf(A.z, minf(B.z, C.z))))
				var z1 := mini(int(R.end.y) - 1, floori(maxf(A.z, maxf(B.z, C.z))))
				for x in range(x0, x1 + 1):
					for z in range(z0, z1 + 1):
						if Geometry2D.point_is_inside_triangle(Vector2(x, z), Vector2(A.x, A.z), Vector2(B.x, B.z), Vector2(C.x, C.z)):
							var y := A.y - (nr.x * (x - A.x) + nr.z * (z - A.z)) / nr.y
							var q := Vector2i(x, z)
							if not top.has(q) or y > top[q]:
								top[q] = y
								ad[q] = String(d.get_path_to(g)).right(60)
	for z in range(int(R.position.y), int(R.end.y)):
		var l := ""
		for x in range(int(R.position.x), int(R.end.x)):
			var q := Vector2i(x, z)
			if not top.has(q):
				l += "#"
				continue
			var f: float = IstGeo.h(x, z) - top[q]
			l += "." if absf(f) < 0.35 else ("D" if f < -2.5 else ("+" if f < 0.0 else str(mini(9, roundi(f)))))
		print("HARITA %5d %s" % [z, l])
	var say := {}
	for q: Vector2i in ad:
		if IstGeo.h(q.x, q.y) - top[q] > 0.35:
			say[ad[q]] = int(say.get(ad[q], 0)) + 1
	print("HARITA derin: ", say)
	get_tree().quit()
