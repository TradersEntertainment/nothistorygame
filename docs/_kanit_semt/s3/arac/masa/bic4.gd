extends Node3D
func _ready() -> void:
	for a in ["kandilli", "haydarpasa", "diplokionion", "khalkedon", "trakya", "kuzguncuk", "ortakoy", "beylerbeyi", "arnavutkoy", "anadolu_hisari", "rumeli_hisari"]:
		load("res://scripts/world/ist/semt/ozel_%s.gd" % a).kur(self, "")
	for n in get_children():
		var u := 0; var c := 0
		for m in n.find_children("*", "GeometryInstance3D", true, false):
			c += 1
			var ms: Mesh = m.multimesh.mesh if m is MultiMeshInstance3D else (m.mesh if m is MeshInstance3D else null)
			var k: int = m.multimesh.instance_count if m is MultiMeshInstance3D else 1
			if ms != null and not String(m.name).begins_with("Zemin"):
				for i in ms.get_surface_count(): u += ms.surface_get_array_index_len(i) / 3 * k if ms.surface_get_array_index_len(i) > 0 else ms.surface_get_array_len(i) / 3 * k
		print("KOY ", n.name, " dugum=", c, " ucgen=", u, " suru=", n.find_children("Suru*", "", true, false).size(), " yapi=", n.find_children("Yapi*", "", true, false).size())
	print("KOY ", load("res://scripts/world/ist/semt/ozel_koy.gd").olcum)
	get_tree().quit()
