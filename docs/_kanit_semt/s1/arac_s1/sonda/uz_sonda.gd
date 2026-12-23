extends Node3D
const Ev := preload("res://scripts/world/ist/semt/semt_ev.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
func _ready() -> void:
	Ev.hazir()
	var t := 0; var n := 0
	for a in [[13,"sira"],[22,"dukkan"],[50,"sira"],[55,"sira"],[9,"sira"],[32,"dukkan"],[6,"teras"],[4,"kulube"]]:
		var m := IstEvler.mesh(a[0], a[1], 2)
		var u := 0
		for si in m.get_surface_count():
			var ar := m.surface_get_arrays(si)
			u += (ar[Mesh.ARRAY_INDEX].size() if ar[Mesh.ARRAY_INDEX] != null else ar[Mesh.ARRAY_VERTEX].size()) / 3
		print("UZ ", a, " ucgen=", u, " ", Ev.adaylar(a[0], a[1])[0])
	var k := Kit.ag("ev_13_sira", 2)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.append_from(k, 0, Transform3D(Basis.IDENTITY, Vector3(5, 0, 0)))
	st.append_from(Kit.ag("ev_9_sira", 2), 0, Transform3D(Basis.IDENTITY, Vector3(-5, 0, 0)))
	var r := st.commit()
	var a0 := k.surface_get_arrays(0); var a1 := r.surface_get_arrays(0)
	print("UZ bicim ", k.surface_get_format(0), " ", r.surface_get_format(0), " c0 ", a0[Mesh.ARRAY_CUSTOM0].slice(0, 6) if a0[Mesh.ARRAY_CUSTOM0] != null else null, " ", a1[Mesh.ARRAY_CUSTOM0].slice(0, 6) if a1[Mesh.ARRAY_CUSTOM0] != null else null, " col ", a0[Mesh.ARRAY_COLOR].slice(0, 4))
	print("UZ renk ", a1[Mesh.ARRAY_COLOR].slice(0, 4))
	get_tree().quit()
