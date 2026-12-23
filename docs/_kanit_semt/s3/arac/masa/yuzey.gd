extends Node
func _ready() -> void:
	var K: GDScript = load("res://scripts/world/ist/semt/semt_kit.gd")
	for ad in ["kilise_yikik", "kilise_hac", "kilise_tek"]:
		for k in [0, 2]:
			var n: Node3D = K.dugum(ad, k)
			for g in [n] + n.find_children("*", "MeshInstance3D", true, false):
				if g is MeshInstance3D and g.mesh != null:
					var l := []
					for i in g.mesh.get_surface_count():
						var a: Array = g.mesh.surface_get_arrays(i)
						l.append("%s:%d" % [g.mesh.surface_get_material(i).shader.resource_path.get_file() + "/" + str(g.mesh.surface_get_name(i)) if g.mesh.surface_get_material(i) is ShaderMaterial else "std", (a[Mesh.ARRAY_INDEX].size() if a[Mesh.ARRAY_INDEX] != null else a[Mesh.ARRAY_VERTEX].size()) / 3])
					print("YUZEY %s k%d %s %s" % [ad, k, g.name, l])
	get_tree().quit()
