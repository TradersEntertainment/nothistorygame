extends Node
## G30d (DÜZELTME 5): kağnı modelinin (kagni2) okunun yeri (model birimi; ağın kendi uzayı). z dilimlerinde |x| < 0,2
## üçgenlerin x ve y aralığı: kasanın ön yüzü, okun kökü ve ucu, ucundaki ayak.
## godot --headless --path . res://tests/_hayvan30d/kagni_probe.tscn

func _ready() -> void:
	var ab := GModel.kutu("kagni2")
	print("KUTU ", ab)
	var tmp := Node3D.new()
	var m := GModel.kur(tmp, "kagni2", {"uyum": "olcek", "olcek": 1.0, "kabuk": true}, 0)
	for c in m.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var xf := HayvanModel.zincir_xf(mi, tmp)
		print("MI ", mi.name, " xf=", xf, " aabb=", mi.get_aabb(), " yuzey=", mi.mesh.get_surface_count())
		var arr := mi.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var ma := mi.get_aabb()
		print("V=%d T=%d" % [v.size(), ix.size() / 3])
		for zi in 40:
			var z0 := ma.position.z + ma.size.z * zi / 40.0
			var z1 := z0 + ma.size.z / 40.0
			var n := 0
			var x0 := INF
			var x1 := -INF
			var y0 := INF
			var y1 := -INF
			var nd := 0
			for t in range(0, ix.size(), 3):
				var cc := (v[ix[t]] + v[ix[t + 1]] + v[ix[t + 2]]) / 3.0
				if cc.z < z0 or cc.z >= z1:
					continue
				n += 1
				x0 = minf(x0, cc.x)
				x1 = maxf(x1, cc.x)
				y0 = minf(y0, cc.y)
				y1 = maxf(y1, cc.y)
				if absf(cc.x - ma.get_center().x) < 0.06 * ma.size.x:
					nd += 1
			print("Z %.3f..%.3f n=%d dar=%d x=%.3f..%.3f y=%.3f..%.3f" % [z0, z1, n, nd, x0, x1, y0, y1])
	tmp.free()
	get_tree().quit()
