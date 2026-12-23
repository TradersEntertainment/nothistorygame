extends SceneTree
func _init() -> void:
	var Kit = load("res://scripts/world/ist/semt/semt_kit.gd")
	for ad: String in ["ev_55_sira"]:
		var m: Mesh = Kit.ag(ad, 0)
		var a: Array = m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var cu: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		print("CK ", ad, " ek=", Kit.ek(ad))
		var ata := {}
		var bul := func(q):
			while ata[q] != q: q = ata[q]
			return q
		for p in v: ata[p.snappedf(0.001)] = p.snappedf(0.001)
		for t in range(0, ix.size(), 3):
			for j in [1, 2]:
				var r0 = bul.call(v[ix[t]].snappedf(0.001))
				var r1 = bul.call(v[ix[t + j]].snappedf(0.001))
				if r0 != r1: ata[r1] = r0
		var h := {}
		var kt := {}
		for i in v.size():
			var r = bul.call(v[i].snappedf(0.001))
			h[r] = h.get(r, AABB(v[i], Vector3.ZERO)).expand(v[i])
			kt[r] = int(cu[i] + 0.5) & 31
		for r in h:
			var b: AABB = h[r]
			if b.end.z > 3.64 and b.position.y < 3.3 and absf(b.position.x) < 2.45:
				print("CK   x %.2f..%.2f | y %.2f..%.2f | z %.2f..%.2f katman=%d" % [b.position.x, b.end.x, b.position.y, b.end.y, b.position.z, b.end.z, kt[r]])
	quit()
