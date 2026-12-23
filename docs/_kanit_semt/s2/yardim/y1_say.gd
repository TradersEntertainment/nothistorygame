extends SceneTree
func _init() -> void:
	await process_frame
	await process_frame
	for ad in OS.get_environment("BETIK").split(","):
		var b: GDScript = load("res://scripts/world/ist/semt/%s.gd" % ad)
		var k := Node3D.new(); root.add_child(k)
		b.kur(k, "")
		var T := {}
		for c in k.get_children():
			var n := 0; var g := 1
			var m: Mesh = null
			if c is MeshInstance3D: m = c.mesh
			elif c is MultiMeshInstance3D: m = c.multimesh.mesh; g = c.multimesh.instance_count
			if m == null: continue
			for s in m.get_surface_count():
				n += (m.surface_get_array_index_len(s) if m is ArrayMesh else 0) / 3
			var kk := "%s b%.0f e%.0f g%d" % [String(c.name).rstrip("0123456789").left(26), c.visibility_range_begin, c.visibility_range_end, c.cast_shadow]
			if not T.has(kk): T[kk] = [0, 0]
			T[kk][0] += 1; T[kk][1] += n * g
		var L := T.keys(); L.sort_custom(func(a, c2): return T[a][1] > T[c2][1])
		print("== ", ad)
		for x in L.slice(0, 26): print(x, " dugum=", T[x][0], " ucgen=", T[x][1])
		k.free()
	quit()
