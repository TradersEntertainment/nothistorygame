extends RefCounted
## Ters sarımlı ağ taraması: yüzünün yönü ile normali çelişen (arkası çizilen) ağları yazar
static func tara(kok: Node) -> void:
	var gor := {}
	var top := 0
	for n in kok.find_children("*", "GeometryInstance3D", true, false):
		var me: Mesh = null
		if n is MeshInstance3D:
			me = n.mesh
		elif n is MultiMeshInstance3D and n.multimesh:
			me = n.multimesh.mesh
		if not me is ArrayMesh or gor.has(me.get_instance_id()):
			continue
		gor[me.get_instance_id()] = true
		if n is MeshInstance3D and n.skeleton != NodePath() and n.skin != null:
			continue
		for s in me.get_surface_count():
			if me.surface_get_primitive_type(s) != Mesh.PRIMITIVE_TRIANGLES:
				continue
			var m: Material = n.material_override if n.material_override else me.surface_get_material(s)
			if m is BaseMaterial3D and (m as BaseMaterial3D).cull_mode != BaseMaterial3D.CULL_BACK:
				continue
			if m is ShaderMaterial and m.shader and ("cull_disabled" in m.shader.code or "cull_front" in m.shader.code):
				continue
			var a := me.surface_get_arrays(s)
			var v = a[Mesh.ARRAY_VERTEX]
			var nr = a[Mesh.ARRAY_NORMAL]
			var ix = a[Mesh.ARRAY_INDEX]
			if v == null or nr == null or (nr as PackedVector3Array).is_empty():
				continue
			var k: int = (ix.size() if ix != null and ix.size() > 0 else v.size()) / 3
			var adim := maxi(1, k / 400)
			var ters := 0
			var say := 0
			var i := 0
			while i < k:
				var q := [i * 3, i * 3 + 1, i * 3 + 2]
				if ix != null and ix.size() > 0:
					q = [ix[q[0]], ix[q[1]], ix[q[2]]]
				var c: Vector3 = (v[q[1]] - v[q[0]]).cross(v[q[2]] - v[q[0]])
				if c.length_squared() > 1e-14:
					say += 1
					if c.normalized().dot(nr[q[0]] + nr[q[1]] + nr[q[2]]) > 0.3:
						ters += 1
				i += adim
			top += 1
			if say >= 4 and ters > say * 0.25:
				var yer: Vector3 = (n as Node3D).global_position if n.is_inside_tree() else Vector3.ZERO
				print("TERS %d/%d ucgen=%d %s y=%s" % [ters, say, k, str(n.get_path()).right(110), yer.snappedf(0.1)])
	print("TERS bitti ag=%d" % top)
