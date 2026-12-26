extends RefCounted
## EKMEK: ortak somunun (Mutfak.somun) bütünü ve elle koparılmış hâli; kopan yüzden gözenekli ekmek içi görünür.
##   var e := Ekmek.kur("yarim")      # "butun", "yarim" (+x yanı kalır), "ceyrek" (+x ve +z yanı kalır); altı y = 0'da, ortası somunun ortası
##   Ekmek.kur("yarim", 0.72, PI)      # ikinci değer ölçek (1: 29 cm somun), üçüncü dönüklük: iki yarım yan yana bütün somun olur

const Mutfak := preload("res://scripts/level/mutfak.gd")
const IC := Color("cdb283")
const KESIK := {"butun": [], "yarim": [Vector3.LEFT], "ceyrek": [Vector3.LEFT, Vector3.FORWARD]}      # kopan yanlar


static func kur(tur: String, k := 0.72, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.name = "Ekmek"
	var b := Mutfak.Boya.new()
	Mutfak.somun(b, Vector3.ZERO, 0.0, k)
	var mi: MeshInstance3D = b.kur(n, "Somun")
	mi.rotation.y = yaw
	var yanlar: Array = KESIK[tur]
	if yanlar.is_empty():
		return n
	var dz := mi.mesh.surface_get_arrays(0)
	var ver: PackedVector3Array = dz[Mesh.ARRAY_VERTEX]
	var rk: PackedColorArray = dz[Mesh.ARRAY_COLOR]
	var nz := FastNoiseLite.new()
	nz.seed = 11
	nz.frequency = 1.0
	for i in ver.size():
		for y: Vector3 in yanlar:      # kopan yandaki köşeler kırık yüzüne iner: yüz kabarık, delikli
			var d := ver[i].dot(y)
			if d <= 0.0:
				continue
			var g := nz.get_noise_3dv(ver[i] * 60.0 / k)
			var ic := clampf(d / (0.012 * k), 0.0, 1.0)
			ver[i] -= y * (d - g * 0.016 * k * ic)
			rk[i] = rk[i].lerp(IC.darkened(0.32 * maxf(0.0, -g * 2.0)), ic)
	dz[Mesh.ARRAY_VERTEX] = ver
	dz[Mesh.ARRAY_COLOR] = rk
	dz[Mesh.ARRAY_NORMAL] = null
	var ham := ArrayMesh.new()
	ham.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, dz)
	var st := SurfaceTool.new()
	st.create_from(ham, 0)
	st.generate_normals()
	mi.mesh = st.commit()
	return n
