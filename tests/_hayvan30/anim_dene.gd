extends Node3D
## G30 geçici yoklama: dinlenme ve yürüyüş pozunda toynak köşelerinin (y < 4 cm) x aralığı, host uzayında
func _ready() -> void:
	for tur in ["okuz", "at"]:
		var hm := HayvanModel.yeni(tur, 1.48 if tur == "okuz" else 1.66, {})
		add_child(hm)
		for k in 2:
			if k == 1:
				hm.poz_hemen("yuru", 0.3)
			var HP = load("res://scripts/npc/hayvan_pisir.gd")
			var arr: Array = HP._derile(tur, hm.H, "dur" if k == 0 else "yuru0")
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var xs := []
			var lo := INF
			for p in v:
				lo = minf(lo, p.y)
			var ab := AABB(v[0], Vector3.ZERO)
			var kume := {}
			for p in v:
				ab = ab.expand(p)
				if p.y < lo + 0.04:
					xs.append(snappedf(p.x, 0.05))
					var key := Vector2i(roundi(p.x / 0.15), roundi(p.z / 0.15))
					kume[key] = int(kume.get(key, 0)) + 1
			print("KUME ", tur, " ", kume)
			var u := {}
			for x in xs:
				u[x] = true
			print("TOYNAK %s %s lo=%.3f xs=%s kutu=%s" % [tur, "dur" if k == 0 else "yuru", lo, str(u.keys()), ab])
	get_tree().quit()
