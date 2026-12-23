extends Node
## Köylerin başsız ölçüsü: godot --headless --path . res://docs/_kanit_semt/s3/arac/koy/sinama.tscn -- [kit=DOSYA]
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("kit="):
			load("res://scripts/world/ist/semt/ozel_s3.gd").set("kit", load(a.trim_prefix("kit=")))
	var K: GDScript = load("res://scripts/world/ist/semt/ozel_koy.gd")
	var kok := Node3D.new()
	add_child(kok)
	var top := {"ev": 0, "cizim": 0, "ucgen": 0, "ms": 0.0}
	for ad: String in load("res://scripts/world/ist/semt/ozel_koy_veri.gd").KOY:
		var n: Node3D = K.koy(kok, ad)
		if n == null:
			print("KOY %s KURULMADI" % ad)
			continue
		var c := 0
		var u := 0
		for g in n.find_children("*", "GeometryInstance3D", true, false):
			var m: Mesh = g.multimesh.mesh if g is MultiMeshInstance3D else g.mesh
			if g.visibility_range_end > 0.0:
				continue
			c += m.get_surface_count()
			for s in m.get_surface_count():
				var ar := m.surface_get_arrays(s)
				var t: int = (ar[Mesh.ARRAY_INDEX].size() if ar[Mesh.ARRAY_INDEX] != null else ar[Mesh.ARRAY_VERTEX].size()) / 3
				u += t * (g.multimesh.instance_count if g is MultiMeshInstance3D else 1)
		var o: Dictionary = K.olcum[ad]
		print("KOY %s ev=%d atlanan=%d cizim=%d ucgen=%d ms=%.0f" % [ad, o["ev"], o["atlanan"], c, u, o["ms"]])
		top["ev"] += o["ev"]; top["cizim"] += c; top["ucgen"] += u; top["ms"] += o["ms"]
	print("KOY OZET %s" % JSON.stringify(top))
	get_tree().quit()
