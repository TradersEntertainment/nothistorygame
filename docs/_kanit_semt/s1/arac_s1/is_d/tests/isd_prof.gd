extends SceneTree
func _init() -> void:
	var n: Node3D = load("res://assets/ist3d/ortak/p12/konstantin_sutunu.scn").instantiate()
	for g in n.find_children("*", "MeshInstance3D", true, false):
		print("PROF ", g.name, " ", g.transform.origin, " ", g.mesh.get_aabb())
		var t := {}
		for s in g.mesh.get_surface_count():
			for q: Vector3 in g.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var k := roundi(q.y)
				t[k] = maxf(t.get(k, -99.0), absf(q.x))
		var l := t.keys(); l.sort()
		print("PROF ", l.slice(-8).map(func(k: int) -> String: return "%d:%.2f" % [k, t[k]]))
	quit()
