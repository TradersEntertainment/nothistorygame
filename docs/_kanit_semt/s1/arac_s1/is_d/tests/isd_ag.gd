extends Node
# parça ağlarını json'a döker: parca=ad,ad out=klasör
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
func _ready() -> void:
	var arg := {}
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() == 2 else "1"
	for ad: String in String(arg["parca"]).split(","):
		var k := int(arg.get("k", "1"))
		if not Kit.var_mi(ad): print("YOK ", ad); continue
		var n := Kit.dugum(ad, k)
		var l: Array = []
		for g in [n] + n.find_children("*", "MeshInstance3D", true, false):
			if g is MeshInstance3D and g.mesh != null:
				var t := Transform3D.IDENTITY
				var q: Node = g
				while q != n and q is Node3D:
					t = (q as Node3D).transform * t
					q = q.get_parent()
				for si in g.mesh.get_surface_count():
					var a: Array = g.mesh.surface_get_arrays(si)
					var v: Array = []
					for p in a[Mesh.ARRAY_VERTEX]:
						var w: Vector3 = t * (p as Vector3)
						v.append_array([snappedf(w.x, 0.0001), snappedf(w.y, 0.0001), snappedf(w.z, 0.0001)])
					l.append({"ad": String(g.name), "v": v, "i": Array(a[Mesh.ARRAY_INDEX]) if a[Mesh.ARRAY_INDEX] != null else range(v.size() / 3)})
		var f := FileAccess.open(String(arg["out"]).path_join(ad.replace("/", "_") + "_k%d.json" % k), FileAccess.WRITE)
		f.store_string(JSON.stringify({"ek": Kit.ek(ad), "yuz": l}))
		f.close()
	print("AG BITTI")
	get_tree().quit(0)
