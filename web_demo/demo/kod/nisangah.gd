class_name Nisangah
extends Node3D
## NİŞANGÂH: güllenin gideceği yay (noktalar, tek çizim), düşeceği yerin halkası, hedefin işareti ve yerdeki kızıl halka.
## goster(yol): Top.yol() sonucu · gizle() · yer_halka(p, r, oran): karşı güllenin düşeceği yer

const N := 30
var _mm: MultiMesh
var _yay: MultiMeshInstance3D
var _halka: MeshInstance3D
var _hm: ShaderMaterial
var _hedef: MeshInstance3D
var _kizil: MeshInstance3D
var _km: ShaderMaterial
var _t := 0.0


func _mal(r: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://golge/isaret.gdshader")
	m.set_shader_parameter("renk", r)
	return m


func _halka_ag(ic: float, dis: float, n := 48, kesik := false) -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	for i in n:
		if kesik and i % 6 == 0:
			continue
		var a := i / float(n) * TAU
		var b := (i + 1) / float(n) * TAU
		for p: Vector3 in [Vector3(cos(a), sin(a), 0) * ic, Vector3(cos(a), sin(a), 0) * dis, Vector3(cos(b), sin(b), 0) * dis,
				Vector3(cos(a), sin(a), 0) * ic, Vector3(cos(b), sin(b), 0) * dis, Vector3(cos(b), sin(b), 0) * ic]:
			v.append(p)
			c.append(Color.WHITE)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func _dugum(ag: Mesh, m: Material) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = ag
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.visible = false
	add_child(i)
	return i


func kur() -> void:
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.mesh = _halka_ag(0.0, 0.13, 10)
	_mm.instance_count = N
	_yay = MultiMeshInstance3D.new()
	_yay.multimesh = _mm
	_yay.material_override = _mal(Color("ffd24a"))
	_yay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_yay.visible = false
	add_child(_yay)
	_hm = _mal(Color("ffd24a"))
	_halka = _dugum(_halka_ag(0.76, 1.0), _hm)
	_hedef = _dugum(_halka_ag(0.93, 1.0, 48, true), _mal(Color(1, 1, 1, 0.85)))
	_km = _mal(Color(1.0, 0.16, 0.08, 0.85))
	_kizil = _dugum(_halka_ag(0.90, 1.0), _km)


func goster(y: Dictionary, hedef: Vector3, top: Top) -> void:
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	_yay.visible = true
	_halka.visible = true
	_hedef.visible = true
	var b := kam.global_transform.basis
	for i in N:
		var u := lerpf(0.10, 0.97, i / float(N - 1))
		var p := top.konum(y["p"], y["v"], float(y.get("t_halka", y["t"])) * u)
		var m := kam.global_position.distance_to(p)
		_mm.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * (0.35 + m * 0.017)), p))
		_mm.set_instance_color(i, Color(1, 1, 1, 0.45 + 0.5 * u))
	var iyi: bool = y["isabet"]
	_hm.set_shader_parameter("renk", Color("5fe07c") if iyi else Color("ffb03a"))
	var r := 1.9 + 0.12 * sin(_t * 7.0)
	_halka.global_transform = Transform3D(b.scaled(Vector3.ONE * r), y.get("halka", y["yer"]) + Vector3(0, 0, 0.3))
	_hedef.global_transform = Transform3D(Basis(Vector3.BACK, _t * 0.5).scaled(Vector3.ONE * float(top.a["yaricap"])), Vector3(hedef.x, hedef.y, hedef.z + 1.8))


func gizle() -> void:
	_yay.visible = false
	_halka.visible = false
	_hedef.visible = false


func yer_halka(p: Vector3, r: float, oran: float) -> void:
	_kizil.visible = r > 0.0
	if r > 0.0:
		_km.set_shader_parameter("renk", Color(1.0, 0.16, 0.08, 0.55 + 0.45 * absf(sin(_t * (6.0 + 14.0 * oran)))))
		_kizil.global_transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5).scaled(Vector3.ONE * r * lerpf(1.25, 1.0, oran)), p + Vector3(0, 0.08, 0))


func _process(dt: float) -> void:
	_t += dt
