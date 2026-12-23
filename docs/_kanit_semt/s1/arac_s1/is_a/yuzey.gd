extends SceneTree
func _init() -> void:
	var Kit = load("res://scripts/world/ist/semt/semt_kit.gd")
	print("YZ ek ", Kit.ek("kilise_hac"))
	var m: Mesh = Kit.ag("kilise_hac", 0)
	for i in m.get_surface_count():
		var a: Array = m.surface_get_arrays(i)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		# bağlı parçalar (konuma göre)
		var ata := {}
		var bul := func(q): 
			while ata[q] != q: q = ata[q]
			return q
		for p in v: ata[p.snappedf(0.001)] = p.snappedf(0.001)
		for t in range(0, ix.size(), 3):
			var r0 = bul.call(v[ix[t]].snappedf(0.001))
			for j in [1, 2]:
				var r1 = bul.call(v[ix[t + j]].snappedf(0.001))
				if r0 != r1: ata[r1] = r0
		var h := {}
		for p in v:
			var r = bul.call(p.snappedf(0.001))
			h[r] = h.get(r, AABB(p, Vector3.ZERO)).expand(p)
		for r in h:
			var b: AABB = h[r]
			if b.end.z > 5.9 or b.position.x < -5.9:
				print("YZ s", i, " %.2f..%.2f | %.2f..%.2f | %.2f..%.2f" % [b.position.x, b.end.x, b.position.y, b.end.y, b.position.z, b.end.z])
	quit()
