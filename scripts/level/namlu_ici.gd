extends RefCounted
## Şahi namlusunun (`esya_bombard_namlu`) deliği, dibinden arkadaki kızağı gösteriyordu: topun ağzına barut sürülürken içeride
## ahşap takoz görünüyordu. Dibe koyu tunç bir yüz ve ortasına dar barut odasının karanlık ağzı konur.
## Ölçü modelin kendi biriminde (ağız z 0,499, delik z 0,339'da biter, yarıçap 0,062): model hangi boya getirilirse getirilsin yerine oturur.

const DIP_Z := 0.364      # kızağın takozu deliğin dibinden 13 cm içeri giriyor: onun önünde
const R := 0.0628
const DILIM := 28

static var _ag: ArrayMesh

static func koy(inst: Node3D) -> void:
	if inst == null:
		return
	var m := inst as MeshInstance3D
	if m == null:
		var l := inst.find_children("*", "MeshInstance3D", true, false)
		m = l[0] as MeshInstance3D if not l.is_empty() else null
	if m == null or m.has_node("NamluDibi"):
		return
	var d := MeshInstance3D.new()
	d.name = "NamluDibi"
	d.mesh = _mesh()
	d.position = Vector3(0, 0, DIP_Z)
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.add_child(d)


static func _mesh() -> ArrayMesh:
	if _ag != null:
		return _ag
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# [yarıçap, renk]: odanın karanlığı, ağzının keskin kenarı, dip yüzü, duvara inen gölge
	var k := [[0.0, Color(0.004, 0.004, 0.004)], [0.026, Color(0.006, 0.006, 0.005)], [0.0275, Color(0.05, 0.052, 0.04)], [0.045, Color(0.034, 0.036, 0.028)], [R, Color(0.012, 0.013, 0.011)]]
	for i in DILIM:
		var a0 := TAU * i / DILIM
		var a1 := TAU * (i + 1) / DILIM
		for j in k.size() - 1:
			var p := [Vector3(cos(a0), sin(a0), 0) * float(k[j][0]), Vector3(cos(a1), sin(a1), 0) * float(k[j][0]),
				Vector3(cos(a0), sin(a0), 0) * float(k[j + 1][0]), Vector3(cos(a1), sin(a1), 0) * float(k[j + 1][0])]
			for q: Array in [[2, j + 1], [3, j + 1], [0, j], [3, j + 1], [1, j], [0, j]]:
				st.set_color(k[q[1]][1])
				st.set_normal(Vector3(0, 0, 1))
				st.add_vertex(p[q[0]])
	_ag = st.commit()
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.roughness = 1.0
	mt.metallic_specular = 0.0
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	_ag.surface_set_material(0, mt)
	return _ag
