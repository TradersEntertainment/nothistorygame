extends Node3D
## Dinlenme derisinden gerçek avuç ekseni: bilek kesiti ağırlık merkezi -> boğum kesiti ağırlık merkezi, kemik ekseni ile kıyas
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("model="):
			for m in a.substr(6).split(","):
				_bir(m)
	get_tree().quit()

func _bir(ad: String) -> void:
	var yol := "res://assets/models/g/kadro/%s.glb" % ad
	if not ResourceLoader.exists(yol):
		print("YOK ", ad); return
	var n := (load(yol) as PackedScene).instantiate() as Node3D
	var sk := n.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for y in ["L_", "R_"]:
		var G := func(b: String) -> Vector3: return sk.get_bone_global_rest(sk.find_bone(y + b)).origin
		var hi := sk.find_bone(y + "Hand")
		var h: Vector3 = G.call("Hand")
		var e := sk.get_bone_global_rest(sk.get_bone_parent(hi)).origin
		var p2 := sk.get_bone_parent(hi)
		while (e - h).length() < 0.08 and p2 >= 0:
			p2 = sk.get_bone_parent(p2)
			e = sk.get_bone_global_rest(p2).origin
		var m1: Vector3 = G.call("Middle1")
		var m4: Vector3 = G.call("Middle4") if sk.find_bone(y + "Middle4") >= 0 else G.call("Middle3")
		var f0 := (m4 - m1).normalized()
		var ko := (h - e).normalized()
		var ax := (m1 - h).normalized()
		var k0: Vector3 = (G.call("Index1") as Vector3) - (G.call("Pinky1") as Vector3)
		k0 = (k0 - f0 * k0.dot(f0)).normalized()
		var nn := f0.cross(k0).normalized()
		if nn.y > 0: nn = -nn
		# köşeler (dinlenme, iskelet uzayı)
		var pts: Array = []
		for mi: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
			if mi.skin == null: continue
			var bg := {}
			for b in mi.skin.get_bind_count():
				var bi := mi.skin.get_bind_bone(b)
				if bi < 0: bi = sk.find_bone(mi.skin.get_bind_name(b))
				bg[b] = [bi, sk.get_bone_global_rest(bi) * mi.skin.get_bind_pose(b)]
			for s in mi.mesh.get_surface_count():
				var ar := mi.mesh.surface_get_arrays(s)
				var V: PackedVector3Array = ar[0]
				var B = ar[Mesh.ARRAY_BONES]; var W = ar[Mesh.ARRAY_WEIGHTS]
				var bpv: int = B.size() / V.size()
				for i in V.size():
					var eb := -1; var ew := 0.0
					for j in bpv:
						if W[i * bpv + j] > ew: ew = W[i * bpv + j]; eb = B[i * bpv + j]
					var nm := sk.get_bone_name(bg[eb][0])
					if nm.begins_with(y) and not "Thumb" in nm:
						pts.append([(bg[eb][1] as Transform3D) * V[i], nm.substr(2)])
		var L := (m1 - h).length()
		var kes := func(t0: float, t1: float, taban: Vector3, yon: Vector3, izin: Array) -> Vector3:
			var lo := Vector2(INF, INF); var hi2 := Vector2(-INF, -INF)
			var say := 0
			for q in pts:
				if not izin.is_empty() and not q[1] in izin: continue
				var t: float = ((q[0] as Vector3) - taban).dot(yon)
				if t < t0 or t > t1: continue
				var r: Vector3 = (q[0] as Vector3) - taban
				var uv := Vector2(r.dot(nn), r.dot(k0))
				lo = lo.min(uv); hi2 = hi2.max(uv); say += 1
			return Vector3((lo.x + hi2.x) * 0.5, hi2.x - lo.x, say)
		# avuç: Hand eksen boyunca f0 yönünde, n ofseti (avuç yanına +)
		var ks := []
		var yon := (f0 - nn * 0).normalized()
		for t in [-0.6, -0.3, 0.0, 0.25, 0.5, 0.75, 1.0, 1.3]:
			var r: Vector3 = kes.call((t - 0.1) * L, (t + 0.1) * L, h, yon, [])
			ks.append("%.1f:%.1f/%.1f(%d)" % [t, r.x / L * 100, r.y / L * 100, int(r.z)])
		print("ELAG %s %s ax^f0 (nax) %.0f ko^f0(n) %.0f ko^ax(n) %.0f | m1 n ofs %.0f%% | orta n/kalınlık %% L: %s" % [ad, y, rad_to_deg(asin(ax.dot(nn))), rad_to_deg(asin(ko.dot(nn))),
			rad_to_deg(asin(ax.dot(nn)) - asin(ko.dot(nn))), (m1 - h).dot(nn) / L * 100, " ".join(ks)])
	n.free()
