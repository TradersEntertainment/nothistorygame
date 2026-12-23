extends SceneTree
func _init() -> void:
	var Kit = load("res://scripts/world/ist/semt/semt_kit.gd")
	for ad: String in ["ev_44_sira","ev_55_sira","ev_56_sira"]:
		for kd in 3:
			var a: Array = (Kit.ag(ad, kd) as Mesh).surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var h := {}
			for t in range(0, ix.size(), 3):
				var ust := maxf(v[ix[t]].y, maxf(v[ix[t + 1]].y, v[ix[t + 2]].y))
				var dis := maxf(v[ix[t]].x, maxf(v[ix[t + 1]].x, v[ix[t + 2]].x))
				if ust < 1.15 and dis > 2.3:
					var q := snappedf(dis, 0.02)
					h[q] = int(h.get(q, 0)) + 1
			var s := h.keys(); s.sort()
			var o := "%s k%d " % [ad, kd]
			for q: float in s: o += "%.2f:%d " % [q, h[q]]
			print(o)
	quit()
