extends SceneTree
func _init() -> void:
	var Kit = load("res://scripts/world/ist/semt/semt_kit.gd")
	var K := [AABB(Vector3(-20, -2, 2.6), Vector3(20 - 5.47, 7.0, 3.6)), AABB(Vector3(-4, -1, 6.58), Vector3(8, 1.05, 4)), AABB(Vector3(-7, -1, -4.75), Vector3(1.7, 1.3, 0.91))]
	for k in 2:
		var m: Mesh = Kit.ag("kilise_hac", k)
		for i in m.get_surface_count():
			var a: Array = m.surface_get_arrays(i)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for t in range(0, ix.size(), 3):
				var b := AABB(v[ix[t]], Vector3.ZERO).expand(v[ix[t + 1]]).expand(v[ix[t + 2]])
				var at := false
				for q: AABB in K: at = at or (q.has_point(v[ix[t]]) and q.has_point(v[ix[t + 1]]) and q.has_point(v[ix[t + 2]]))
				if at: continue
				if b.position.x < -5.75 or (b.end.x > 5.75 and b.end.y < 0.6):
					print("KL k%d s%d x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f" % [k, i, b.position.x, b.end.x, b.position.y, b.end.y, b.position.z, b.end.z])
				elif b.position.x < -5.4 and b.size.y > 1.5 and b.position.z > 2.0:
					print("KD k%d s%d x %.2f..%.2f y %.2f..%.2f z %.2f..%.2f" % [k, i, b.position.x, b.end.x, b.position.y, b.end.y, b.position.z, b.end.z])
	quit()
