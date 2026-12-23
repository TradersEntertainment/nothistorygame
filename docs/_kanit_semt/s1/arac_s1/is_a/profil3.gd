extends SceneTree
func _init() -> void:
	var Kit = load("res://scripts/world/ist/semt/semt_kit.gd")
	for ad: String in ["dini_duvar25_a", "dini_duvar25_b", "carsi_revak30_a", "carsi_revak_uc", "carsi_revak_sutun_a", "kilise_hac"]:
		var a: Array = (Kit.ag(ad, 0) as Mesh).surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		if ad == "kilise_hac":
			var kk := 0
			for i in v.size():
				if v[i].x < -5.47: kk += 1
			print("PR kilise kose=", v.size(), " x<-5.47: ", kk)
			var h2 := {}
			for i in v.size():
				if v[i].x < -5.3:
					var q := "%.1f" % snappedf(v[i].x, 0.3)
					h2[q] = h2.get(q, AABB(v[i], Vector3.ZERO)).expand(v[i])
			for q: String in h2: print("PR   x", q, " ", h2[q])
			continue
		# y dilimi başına öne bakan yüzün z aralığı
		var h := {}
		for i in v.size():
			if n[i].z > 0.7:
				var y := snappedf(v[i].y, 0.5)
				h[y] = [minf(h.get(y, [9, -9])[0], v[i].z), maxf(h.get(y, [9, -9])[1], v[i].z)]
		var ys := h.keys(); ys.sort()
		var s := "PR %s ucgen=%d :: " % [ad, (a[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3]
		for y: float in ys: s += "y%.1f z%.2f..%.2f · " % [y, h[y][0], h[y][1]]
		print(s, " ek=", Kit.ek(ad))
	quit()
