extends SceneTree
func _init() -> void:
	var Kit = load("res://scripts/world/ist/semt/semt_kit.gd")
	for ad: String in ["yol_ara25_a","yol_ara25_b","yol_ara25_c","yol_avlu25","yol_mese25_a"]:
		for kd: int in Kit.kademeler(ad):
			var a: Array = (Kit.ag(ad, kd) as Mesh).surface_get_arrays(0)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var k: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
			var kat := {}
			var su := 0
			var en := 0.0
			var kutu := AABB()
			for i in v.size():
				var q := int(k[i] + 0.5)
				var nem := float((q >> 12) & 63) / 63.0
				var an := "%d/%d" % [q & 31, (q >> 5) & 127]
				kat[an] = int(kat.get(an, 0)) + 1
				if (q & 31) in [18, 19]:
					en = maxf(en, nem)
					if nem >= 0.85:
						kutu = AABB(v[i], Vector3.ZERO) if su == 0 else kutu.expand(v[i])
						su += 1
			var s := "%s kose=%d su_kose=%d en_nem=%.2f kutu=%s :: " % [ad, v.size(), su, en, kutu]
			for x: String in kat:
				if kat[x] > v.size() / 200: s += "%s=%d " % [x, kat[x]]
			print("OZ k%d " % kd, s)
	quit()
