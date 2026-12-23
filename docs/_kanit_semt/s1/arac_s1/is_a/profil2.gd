extends SceneTree
func _init() -> void:
	var Kit = load("res://scripts/world/ist/semt/semt_kit.gd")
	for ad: String in ["ev_9_sira","ev_13_sira","ev_44_sira","ev_50_sira","ev_55_sira","ev_56_sira","ev_22_dukkan","ev_31_dukkan","ev_32_dukkan","ev_49_firin"]:
		var m: Mesh = Kit.ag(ad, 0)
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var k: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var ix = a[Mesh.ARRAY_INDEX]
		var h := {}
		for i in v.size():
			if (int(k[i] + 0.5) & 31) == 17:
				var z := snappedf(v[i].z, 0.25)
				h[z] = maxf(h.get(z, -9.0), v[i].y)
		var zs := h.keys(); zs.sort()
		var s := "%s verts=%d ix=%d uv2=%s kiremit: " % [ad, v.size(), ix.size() if ix != null else 0, a[Mesh.ARRAY_TEX_UV2] != null]
		for z: float in zs: s += "%.2f:%.2f " % [z, h[z]]
		print(s)
		# cikma alti: n.y<-0.7 olan koseler (y, z araligi)
		var al := {}
		var ak := {}
		for i in v.size():
			if n[i].y < -0.7 and v[i].y > 1.8 and v[i].z > 2.0:
				var y := snappedf(v[i].y, 0.1)
				al[y] = int(al.get(y, 0)) + 1
				ak[y] = [minf(ak.get(y, [9, -9])[0], v[i].z), maxf(ak.get(y, [9, -9])[1], v[i].z)]
		var ys := al.keys(); ys.sort()
		s = "   alt yuz: "
		for y: float in ys: s += "y%.1f=%d(z%.1f..%.1f) " % [y, al[y], ak[y][0], ak[y][1]]
		print(s)
		# arka yuzde ve yanlarda acikliklar: pencere/kapi icin z<-D
		var ark := 0; var tepe := -9.0; var enz := 9.0
		for i in v.size():
			if v[i].z < 0.0 and (int(k[i] + 0.5) & 31) in [14, 15, 21]: ark += 1
		print("   arkada ahsap/demir kose=", ark)
	quit()
