extends SceneTree
func _init() -> void:
	await process_frame
	await process_frame
	var b: GDScript = load("res://scripts/world/ist/semt/ozel_blakhernai.gd")
	var k := Node3D.new(); root.add_child(k)
	b.kur(k, "")
	var L := Transform3D(Basis(Vector3.UP, b.SARAY_YON), b.SARAY)
	for h: Vector3 in [L * Vector3(5.4, 10.6, -27.2), L * Vector3(-5.4, 10.6, -27.2)]:
		print("== ", h)
		for c in k.get_children():
			if c is MultiMeshInstance3D:
				for i in c.multimesh.instance_count:
					var t: Transform3D = c.transform * c.multimesh.get_instance_transform(i)
					var bb: AABB = t * c.multimesh.mesh.get_aabb()
					if bb.has_point(h): print(c.name, " ", t.origin, " ", bb)
			elif c is MeshInstance3D and (c.transform * c.mesh.get_aabb()).has_point(h): print(c.name, " ", c.position, " ", c.transform * c.mesh.get_aabb())
	quit()
