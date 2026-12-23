extends SceneTree
func _init() -> void:
	var Kit = load("res://scripts/world/ist/semt/semt_kit.gd")
	for ad: String in ["ev_55_sira", "yol_avlu25", "dini_duvar25_a"]:
		var m: Mesh = Kit.ag(ad, 0)
		var a: Array = m.surface_get_arrays(0)
		print("ML ", ad, " mal=", m.surface_get_material(0), " ", (m.surface_get_material(0) as Resource).resource_name if m.surface_get_material(0) else "", " uv2=", a[Mesh.ARRAY_TEX_UV2] != null)
	quit()
