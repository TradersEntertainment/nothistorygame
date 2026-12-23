extends SceneTree
func _init() -> void:
	await process_frame
	await process_frame
	var K: GDScript = load("res://scripts/world/ist/semt/semt_kit.gd")
	for ad in OS.get_environment("PARCALAR").split(","):
		for k in [0, 1, 2]:
			var m: Mesh = K.ag(ad, k)
			if m == null: continue
			var V := PackedVector3Array(); var N := PackedVector3Array(); var C := PackedColorArray(); var I := PackedInt32Array(); var Q := PackedFloat32Array()
			for s in m.get_surface_count():
				var a := m.surface_get_arrays(s); var b := V.size()
				V.append_array(a[0]); N.append_array(a[1])
				if a[3] != null: C.append_array(a[3])
				else:
					for i in a[0].size(): C.append(Color.WHITE)
				for i in a[0].size(): Q.append(s)
				if a[6] != null and a[6] is PackedFloat32Array and a[6].size() == a[0].size():
					for i in a[0].size(): Q[b + i] = a[6][i]
				for i in a[12]: I.append(b + i)
			var d := OS.get_environment("CIK")
			for q in [["v", V], ["n", N], ["i", I], ["c", C], ["q", Q]]:
				var f := FileAccess.open(d + "/" + ad + "_k" + str(k) + "." + q[0], FileAccess.WRITE); f.store_buffer(q[1].to_byte_array()); f.close()
			print(ad, " k", k, " ", I.size() / 3, " ", m.get_aabb(), " ", m.get_surface_count(), " fmt ", m.surface_get_format(0))
	quit()
