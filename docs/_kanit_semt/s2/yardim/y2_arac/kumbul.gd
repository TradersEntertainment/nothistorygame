extends Node
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.autotest = false
	_k.call_deferred()
func _k() -> void:
	var ch := (load("res://scenes/chapter19.tscn") as PackedScene).instantiate() as Node3D
	get_tree().root.add_child(ch); get_tree().current_scene = ch
	for i in 30: await get_tree().physics_frame
	var sw: Node3D
	for c in ch.find_children("*", "Node3D", true, false):
		if c is SeaWalls: sw = c
	for mi: MeshInstance3D in ch.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.layers == 0: continue
		var X := sw.global_transform.affine_inverse() * mi.global_transform
		var bb := X * mi.mesh.get_aabb()
		if bb.size.x < 20.0 and bb.size.z < 20.0: continue
		for q: Vector2 in [Vector2(3, -1.5), Vector2(10, -1.5), Vector2(10, -2.8), Vector2(18, -1.5), Vector2(28, 1.0)]:
			if q.x < bb.position.x or q.x > bb.end.x or q.y < bb.position.z or q.y > bb.end.z: continue
			var f := mi.mesh.get_faces()
			for i in range(0, f.size(), 3):
				var h = Geometry3D.segment_intersects_triangle(Vector3(q.x, 6.0, q.y), Vector3(q.x, 0.2, q.y), X * f[i], X * f[i + 1], X * f[i + 2])
				if h != null:
					print("KUMBUL ", q, " y=", snappedf(h.y, 0.01), " ", mi.name, " ust=", mi.get_parent().name, " ", mi.get_parent().get_script().resource_path if mi.get_parent().get_script() else "", " boy=", bb.size.snapped(Vector3.ONE))
	get_tree().quit()
