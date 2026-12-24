extends RefCounted
## ASCI 44: yaprak öbeği. class_name YOK: preload ile kullanılır.
## Saksı, sarmaşık, asma, çalı ve küçük ağaç tepeleri oyunun her yerinde düz yeşil toptu. Yeşil top aynı yer ve boyda, koyu bir
## göbek ile çevresinde ayrı ayrı yapraklar olarak çizilir (Props.ball ve Dressing.ball buraya sorar). YAPRAK0=1: eskisi

static var acik := not OS.has_environment("YAPRAK0")
static var _dizi := {}
static var _ag := {}
static var _mats := {}


## Yaprak rengi ve boyunda mı (kumaş topu, küre haritası, uzak tepe değil)
static func mi(r: float, c: Color, scl := Vector3.ONE) -> bool:
	if not acik or c.a < 1.0 or r < 0.138 or r * maxf(scl.x, maxf(scl.y, scl.z)) > 2.6:
		return false
	var t := c.h * 360.0
	return t >= 78.0 and t <= 138.0 and c.s >= 0.36 and c.v >= 0.15 and c.v <= 0.68


static func tur(r: float) -> int:
	return 0 if r < 0.34 else (1 if r < 0.85 else 2)


## [köşeler, normaller] birim yarıçap; ton 0/1: iki ayrı yaprak kümesi (ayrı renkle eklenir)
static func dizi(t: int, ton: int, cesit: int) -> Array:
	var key := t * 100 + ton * 10 + cesit
	if _dizi.has(key):
		return _dizi[key]
	var rng := RandomNumberGenerator.new()
	rng.seed = 4400 + key
	var n: int = [22, 46, 105][t]
	var boy: float = [0.52, 0.34, 0.22][t]
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	for i in n:
		var y := rng.randf_range(-0.92, 1.0)
		var a := rng.randf() * TAU
		var q := sqrt(maxf(1.0 - y * y, 0.0))
		var o := Vector3(cos(a) * q, y, sin(a) * q)
		var dip := o * rng.randf_range(0.6, 0.86)
		var yon := (o + Vector3(rng.randf_range(-0.8, 0.8), rng.randf_range(-0.9, 0.35), rng.randf_range(-0.8, 0.8))).normalized()
		var yan := yon.cross(o)
		if yan.length_squared() < 0.02:
			yan = yon.cross(Vector3.UP + Vector3(0.1, 0, 0.3))
		yan = yan.normalized()
		var ust := yan.cross(yon).normalized()
		if ust.dot(o) < 0.0:
			ust = -ust
		var L := boy * rng.randf_range(0.75, 1.2)
		var W := L * rng.randf_range(0.3, 0.42)
		var p0 := dip
		var p1 := dip + yon * L * 0.42 + yan * W - ust * L * 0.1
		var p2 := dip + yon * L - ust * L * 0.16
		var p3 := dip + yon * L * 0.42 - yan * W - ust * L * 0.1
		var orta := dip + yon * L * 0.45 + ust * L * 0.05
		for uc: Array in [[p0, p1, orta], [p1, p2, orta], [p2, p3, orta], [p3, p0, orta]]:
			var fn := ((uc[1] as Vector3) - (uc[0] as Vector3)).cross((uc[2] as Vector3) - (uc[0] as Vector3)).normalized()
			if fn.dot(o) < 0.0:
				fn = -fn
			var nn := (o * 0.75 + fn * 0.6).normalized()
			v.append_array(PackedVector3Array([uc[0], uc[1], uc[2], uc[0], uc[2], uc[1]]))      # iki yüz de
			for k in 6:
				nr.append(nn)
	_dizi[key] = [v, nr]
	return _dizi[key]


static func ag(r: float, cesit: int) -> ArrayMesh:
	var t := tur(r)
	var key := "%d|%.3f|%d" % [t, r, cesit]
	if _ag.has(key):
		return _ag[key]
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var C := PackedColorArray()
	var sm := SphereMesh.new()
	sm.radius = 0.74
	sm.height = 1.48
	sm.radial_segments = 8
	sm.rings = 4
	var arr := sm.get_mesh_arrays()
	for i: int in arr[Mesh.ARRAY_INDEX]:
		V.append((arr[Mesh.ARRAY_VERTEX][i] as Vector3) * r)
		N.append(arr[Mesh.ARRAY_NORMAL][i])
		C.append(Color(0.34, 0.36, 0.34))
	for ton in 2:
		var dz := dizi(t, ton, cesit)
		for p: Vector3 in dz[0]:
			V.append(p * r)
			C.append(Color(1.12, 1.1, 1.0) if ton == 0 else Color(0.72, 0.76, 0.72))
		N.append_array(dz[1])
	var m := ArrayMesh.new()
	var a2 := []
	a2.resize(Mesh.ARRAY_MAX)
	a2[Mesh.ARRAY_VERTEX] = V
	a2[Mesh.ARRAY_NORMAL] = N
	a2[Mesh.ARRAY_COLOR] = C
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a2)
	_ag[key] = m
	return m


static func mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.vertex_color_use_as_albedo = true
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.roughness = 1.0
		_mats[key] = m
	return _mats[key]
