extends RefCounted
## Geçici: verilen dünya noktasının r metre çevresindeki ateş, lamba ve çoklu ağ parçalarını yazar
static func bul(kok: Node, m: Vector3, r: float) -> void:
	for n in kok.find_children("*", "", true, false):
		if n is Light3D and (n as Node3D).global_position.distance_to(m) < r:
			print("ATESBUL lamba ", kok.get_path_to(n), " ", (n as Node3D).global_position)
		if n is MultiMeshInstance3D and n.multimesh != null:
			var mm: MultiMesh = n.multimesh
			if mm.transform_format != MultiMesh.TRANSFORM_3D or mm.instance_count > 6000:
				continue
			for i in mm.instance_count:
				var q: Vector3 = n.global_transform * mm.get_instance_transform(i).origin
				if Vector2(q.x - m.x, q.z - m.z).length() < r and (str(n.name) + str(n.get_parent().name)).to_lower().contains("fl"):
					print("ATESBUL mm ", kok.get_path_to(n), " ", i, "/", mm.instance_count, " ", q)
	for n in kok.find_children("*", "SiegeField", true, false):
		for d: Array in n._ova_dolu:
			var o: Vector3 = n.global_transform * (d[0] as Vector3)
			if Vector2(o.x - m.x, o.z - m.z).length() < r + float(d[1]):
				print("ATESBUL ova_dolu ", o, " r=", d[1])
		var k = n.get_node_or_null("OvaYolu")
		if k:
			for g in k.get_children():
				if g is Node3D and Vector2(g.global_position.x - m.x, g.global_position.z - m.z).length() < r + 4.0:
					print("ATESBUL ova ", g.name, " ", g.global_position, " ", g.get_meta_list())
