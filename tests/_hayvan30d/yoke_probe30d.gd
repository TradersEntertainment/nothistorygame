extends Node
## G30d: boyunduruk GLB'sinin çivileri (zeğlen başları) ve kayış doku adası (model birimi, kutu ortası 0; hayvan_model
## _boyunduruk_parcalar ile aynı uzay). godot --headless --path . res://tests/_hayvan30d/yoke_probe30d.tscn

func _ready() -> void:
	var tmp := Node3D.new()
	var gm := GModel.kur(tmp, HayvanModel.BOYUNDURUK, {"uyum": "olcek", "olcek": 1.0, "gomme": 0.0, "kabuk": true}, 0)
	var ab := AABB()
	var ilk := true
	var mis: Array = []
	for c in gm.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := HayvanModel.zincir_xf(mi, tmp)
		mis.append([mi, xf])
		var b := xf * mi.get_aabb()
		ab = b if ilk else ab.merge(b)
		ilk = false
	var merkez := ab.get_center()
	print("KUTU ", ab, " merkez ", merkez)
	for e: Array in mis:
		var mi: MeshInstance3D = e[0]
		var xf: Transform3D = e[1]
		var arr := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		# y dilimleri: kiriş üstü (çiviler)
		for yi in 16:
			var y0 := 0.10 + yi * 0.01
			var zs: Array = []
			for t in range(0, ix.size(), 3):
				var cc := (xf * v[ix[t]] + xf * v[ix[t + 1]] + xf * v[ix[t + 2]]) / 3.0 - merkez
				if cc.y >= y0 and cc.y < y0 + 0.01:
					zs.append(snappedf(cc.z, 0.02))
			var u := {}
			for z in zs:
				u[z] = int(u.get(z, 0)) + 1
			var ks := u.keys()
			ks.sort()
			print("YDILIM %.2f n=%d z=%s" % [y0, zs.size(), ks])
		# kayış doku adası
		var u0 := Vector2(INF, INF)
		var u1 := Vector2(-INF, -INF)
		var k0 := Vector2(INF, INF)
		var k1 := Vector2(-INF, -INF)
		for t in range(0, ix.size(), 3):
			var cc := (xf * v[ix[t]] + xf * v[ix[t + 1]] + xf * v[ix[t + 2]]) / 3.0 - merkez
			for j in 3:
				var q := uv[ix[t + j]]
				if absf(cc.z) > HayvanModel.BY_KAYIS_Z0 and cc.y < HayvanModel.BY_KAYIS_UST:
					u0 = Vector2(minf(u0.x, q.x), minf(u0.y, q.y))
					u1 = Vector2(maxf(u1.x, q.x), maxf(u1.y, q.y))
				else:
					k0 = Vector2(minf(k0.x, q.x), minf(k0.y, q.y))
					k1 = Vector2(maxf(k1.x, q.x), maxf(k1.y, q.y))
		print("KAYIS_UV ", u0, " ", u1, " KIRIS_UV ", k0, " ", k1)
		# çivi kümeleri: kirişin üst yüzünün üstü (y > esik): her kümenin z ortası, x ortası, y aralığı
		for esik: float in [0.17, 0.19, 0.21]:
			var kume := {}
			for t in range(0, ix.size(), 3):
				var a := xf * v[ix[t]] - merkez
				var b := xf * v[ix[t + 1]] - merkez
				var c := xf * v[ix[t + 2]] - merkez
				if a.y > esik and b.y > esik and c.y > esik:
					var cc := (a + b + c) / 3.0
					var key := roundi(cc.z / 0.1)
					var e2: Array = kume.get(key, [0, 0.0, INF, -INF, INF, -INF])
					e2[0] += 1
					e2[1] += cc.z
					e2[2] = minf(e2[2], minf(a.y, minf(b.y, c.y)))
					e2[3] = maxf(e2[3], maxf(a.y, maxf(b.y, c.y)))
					e2[4] = minf(e2[4], minf(a.z, minf(b.z, c.z)))
					e2[5] = maxf(e2[5], maxf(a.z, maxf(b.z, c.z)))
					kume[key] = e2
			for key in kume:
				var e3: Array = kume[key]
				print("CIVI esik=%.2f n=%d z_ort=%.3f y=%.3f..%.3f z=%.3f..%.3f" % [esik, e3[0], e3[1] / e3[0], e3[2], e3[3], e3[4], e3[5]])
	tmp.free()
	get_tree().quit()
