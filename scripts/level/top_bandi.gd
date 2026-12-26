extends RefCounted
## Urban'ın çatlak topuna sarılan koli bandı (Bölüm 6'da ya da 10B'de): ordugâhı gösteren her bölümde top bantlı görünür.
##   const TopBandi := preload("res://scripts/level/top_bandi.gd")
##   TopBandi.sar(day.cannon, day.cannon.get_node("Crack"))      # ikinci kez çağrılırsa bir şey yapmaz


## Çatlağa sarılan koli bandı: namlunun yuvarlağına oturan dört çapraz şerit (düz levhaydı)
static func sar(top: Node3D, crack: Node3D) -> void:
	if top.has_node("KoliBandi"):
		return
	if not (GModel.acik() and GModel.var_mi("esya_bombard_namlu")):
		var kb := Props.box(top, Vector3(0.1, 0.62, 1.0), crack.position + Vector3(0.02, 0, 0), Color("c8a468"), Vector3(0, 0, 25))
		kb.name = "KoliBandi"
		return
	var ku := GModel.kutu("esya_bombard_namlu").size
	var nr: float = ku.y * 7.2 / ku.z * 0.5
	var cp := crack.position
	var a0 := asin(clampf(cp.x / nr, -0.95, 0.95))
	var ey := cp.y + 0.06 - cos(a0) * nr
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s in 5:
		var kay := -0.36 + s * 0.18
		var egri: float = [0.16, -0.2, 0.1, -0.13, 0.19][s]
		var r := nr + 0.022 + s * 0.0025
		var ba := a0 - 0.62 - 0.05 * (s % 3)
		var bb := a0 + 0.6 + 0.06 * ((s * 2) % 3)
		for i in 12:
			var p: Array = []
			for k: Array in [[i, -0.048], [i + 1, -0.048], [i + 1, 0.048], [i, 0.048]]:
				var t := lerpf(ba, bb, float(k[0]) / 12.0)
				p.append([Vector3(sin(t) * r, ey + cos(t) * r, cp.z + kay + egri * (t - a0) + float(k[1])), Vector3(sin(t), cos(t), 0)])
			for v: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(p[v][1])
				st.set_color(Color("c39a5c").lightened(0.05 * (s % 2)))
				st.add_vertex(p[v][0])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.28
	var mi := MeshInstance3D.new()
	mi.name = "KoliBandi"
	mi.mesh = st.commit()
	mi.material_override = m
	top.add_child(mi)
