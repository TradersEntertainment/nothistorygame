extends SceneTree
func _init() -> void:
	var Kit = load("res://scripts/world/ist/semt/semt_kit.gd")
	for ad: String in ["ev_9_sira","ev_13_sira","ev_44_sira","ev_50_sira","ev_55_sira","ev_56_sira","ev_22_dukkan","ev_31_dukkan","ev_32_dukkan","ev_49_firin"]:
		var m: Mesh = Kit.ag(ad, 0)
		var a := m.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var k: PackedFloat32Array = a[Mesh.ARRAY_CUSTOM0]
		var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		var s: String = ad + " tepe(z): "
		var pz := {}
		var px := {}
		var katlar := {}
		var yan := {-1: 0, 1: 0}
		for i in v.size():
			var z := snappedf(v[i].z, 0.5)
			pz[z] = maxf(pz.get(z, -9.0), v[i].y)
			var x := snappedf(v[i].x, 0.5)
			px[x] = maxf(px.get(x, -9.0), v[i].y)
			var kk := int(k[i] + 0.5) & 31
			katlar[kk] = int(katlar.get(kk, 0)) + 1
		var zs := pz.keys(); zs.sort()
		for z: float in zs: s += "%.1f:%.2f " % [z, pz[z]]
		print(s)
		var xs := px.keys(); xs.sort()
		s = "   tepe(x): "
		for x: float in xs: s += "%.1f:%.2f " % [x, px[x]]
		print(s, " kat=", katlar)
		# on yuz: normal +z baskin koselerin z dagilimi, kat kat
		for by: Array in [[0.0, 2.6], [3.2, 9.0]]:
			var h := {}
			for i in v.size():
				if n[i].z > 0.8 and v[i].y > by[0] and v[i].y < by[1]:
					var z := snappedf(v[i].z, 0.1)
					h[z] = int(h.get(z, 0)) + 1
			var l := h.keys(); l.sort_custom(func(p, q): return h[p] > h[q])
			s = "   on yuz y%s: " % [by]
			for z: float in l.slice(0, 5): s += "z%.1f=%d " % [z, h[z]]
			var hx := {}
			for i in v.size():
				if absf(n[i].x) > 0.8 and v[i].y > by[0] and v[i].y < by[1]:
					var x := snappedf(v[i].x, 0.1)
					hx[x] = int(hx.get(x, 0)) + 1
			l = hx.keys(); l.sort_custom(func(p, q): return hx[p] > hx[q])
			s += " yan: "
			for x: float in l.slice(0, 5): s += "x%.1f=%d " % [x, hx[x]]
			var hb := {}
			for i in v.size():
				if n[i].z < -0.8 and v[i].y > by[0] and v[i].y < by[1]:
					var z := snappedf(v[i].z, 0.1)
					hb[z] = int(hb.get(z, 0)) + 1
			l = hb.keys(); l.sort_custom(func(p, q): return hb[p] > hb[q])
			s += " arka: "
			for z: float in l.slice(0, 3): s += "z%.1f=%d " % [z, hb[z]]
			print(s)
	quit()
