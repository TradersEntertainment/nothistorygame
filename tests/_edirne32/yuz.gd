extends Node
## G32: modelin dikey yüzlerinin konumu (rehine odalarının ön duvarı, yarasa gölgesi için). Yalnız ölçüm.
## Koşu: godot --headless --path . res://tests/_edirne32/yuz.tscn -- --ad=<model> --eksen=x

func _ready() -> void:
	var ad := "edirne_rehine_odalari"
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--ad="):
			ad = a.trim_prefix("--ad=")
	var tmp := Node3D.new()
	add_child(tmp)
	var g := GModel.koy(tmp, ad, Vector3.ZERO, 0.0, GModel.gercek_hedef(ad, {"gomme": 0.0}))
	var kova := {}
	for mi in g.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		var xf := tmp.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform
		for s in m.get_surface_count():
			var arr := m.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var idx = arr[Mesh.ARRAY_INDEX]
			var ii: PackedInt32Array = idx if idx != null else PackedInt32Array()
			if ii.is_empty():
				for q in v.size():
					ii.append(q)
			for k in range(0, ii.size() - 2, 3):
				var a := xf * v[ii[k]]
				var b := xf * v[ii[k + 1]]
				var c := xf * v[ii[k + 2]]
				var cr := (b - a).cross(c - a)
				var n := cr.normalized()
				if absf(n.x) > 0.9 and (a.y + b.y + c.y) / 3.0 > 1.0 and (a.y + b.y + c.y) / 3.0 < 3.0:
					var key := "%+.2f %s" % [snappedf((a.x + b.x + c.x) / 3.0, 0.05), "+x" if n.x > 0 else "-x"]
					kova[key] = float(kova.get(key, 0.0)) + cr.length() * 0.5
	var ks := kova.keys()
	ks.sort()
	for k in ks:
		if float(kova[k]) > 0.05:
			print("YUZ %s %s alan=%.2f" % [ad, k, kova[k]])
	print("YUZ BITTI")
	get_tree().quit()
