extends Node
## Ağları diske döker (ekransız denetim): tuğ, uzak kilise, siluet Ayasofya, uzak hücre kilisesi
func _yaz(ad: String, list: Array) -> void:
	var f := FileAccess.open("C:/oyun/kare/ajan/fetih/ag_%s.bin" % ad, FileAccess.WRITE)
	for e: Array in list:
		var v: PackedVector3Array = e[0]
		var n: PackedVector3Array = e[1]
		var c: PackedColorArray = e[2]
		for i in v.size():
			f.store_buffer(PackedFloat32Array([v[i].x, v[i].y, v[i].z, n[i].x, n[i].y, n[i].z, c[i].r, c[i].g, c[i].b]).to_byte_array())
	f.close()
	print("AG ", ad)


func _acik(a: Array, x: Transform3D, renk = null) -> Array:
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var c = a[Mesh.ARRAY_COLOR]
	var ix = a[Mesh.ARRAY_INDEX]
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var say: int = ix.size() if ix != null and ix.size() > 0 else v.size()
	for i in say:
		var k: int = ix[i] if ix != null and ix.size() > 0 else i
		V.append(x * v[k])
		N.append((x.basis * n[k]).normalized())
		C.append(renk if renk != null else (c[k] if c != null and c.size() > 0 else Color(0.6, 0.55, 0.5)))
	return [V, N, C]


func _topla(kok: Node) -> Array:
	var l: Array = []
	for mi: MeshInstance3D in kok.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as BaseMaterial3D
			var r = null
			if m != null and not m.vertex_color_use_as_albedo:
				r = m.albedo_color
			l.append(_acik(mi.mesh.surface_get_arrays(i), mi.global_transform, r))
	return l


func _ready() -> void:
	for t in 2:
		_yaz("tug%d" % t, [_acik(load("res://scripts/level/tug.gd").ag(t).surface_get_arrays(0), Transform3D())])
	var d := Dressing.new(1)
	d.chunk = 1000.0
	load("res://scripts/level/uzak_anit.gd").kilise(d, Vector3(1, 0, 1), 7.0, 0.0)
	var h := Node3D.new()
	add_child(h)
	d.build(h)
	_yaz("kilise", _topla(h))
	var k := MeshKit.new()
	Landmarks1453._sk_ayasofya(k, Transform3D())
	_yaz("aya", [[k.v, k.n, k.c]])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var Sehir = load("res://scripts/world/ist/sehir.gd")
	Sehir._uzak_kilise(st, Vector3.ZERO, Basis(), Vector3(10, 9, 15))
	_yaz("uzakkilise", [_acik(st.commit().surface_get_arrays(0), Transform3D())])
	var a: Node3D = load("res://scripts/level/uzak_anit.gd").ayasofya(self, Vector3.ZERO, 1.0, true, 0.0)
	print("AYA ", a, " ", a.get_child_count() if a else -1)
	if a:
		for c in a.get_children():
			print(c, c.transform, c.get_children())
	get_tree().quit()
