extends RefCounted
## ÜÇGEN IZGARASI (ortak parça): büyük bir ağa kısa bir çizgi çarpıyor mu? Fizik gövdesi kurmadan, ağır iş iş parçacığında.
##   const UcgenIzgara := preload("res://scripts/level/ucgen_izgara.gd")
##   var u := UcgenIzgara.iste(mesh)          ana iş parçacığı yalnız ağın ham baytlarını okur (~0,2-1 ms), gerisi arkada
##   if u.carpar(a, b): …                     a, b ağın yerelinde; hazır değilse bitmesini bekler. Üçgenin iki yüzü de sayılır
## Mesh.create_trimesh_shape aynı ağda 4-120 ms'lik işi ana iş parçacığında yapıyordu (30o: 366 ağ, 2,8 sn).

const Bekle := preload("res://scripts/veri/bekle.gd")

const GOZ := 0.5              # m: ızgara gözü (ağın yerel birimi)
const COK := 96               # bundan çok göze değen üçgen (duvar yüzü) ızgaraya dağıtılmaz, her çizgide denenir

var ucgen := 0
var _is := -1
var _kose := PackedVector3Array()       # üçgen başına üç köşe
var _dizi := PackedInt64Array()         # göz anahtarı << 24 | üçgen; sıralı
var _goz := {}                          # göz anahtarı -> Vector2i(ilk, son)
var _iri := PackedInt32Array()


## Üçgen sayısı (ağa dokunmadan)
static func say(me: Mesh) -> int:
	var n := 0
	if me is ArrayMesh:
		for si in me.get_surface_count():
			var i := (me as ArrayMesh).surface_get_array_index_len(si)
			n += (i if i > 0 else (me as ArrayMesh).surface_get_array_len(si)) / 3
	return n


static func iste(me: ArrayMesh) -> RefCounted:
	var u := new()
	var ham: Array = []
	for si in me.get_surface_count():
		if me.surface_get_primitive_type(si) == Mesh.PRIMITIVE_TRIANGLES:
			var s := RenderingServer.mesh_get_surface(me.get_rid(), si)
			ham.append([s["vertex_data"], int(s["vertex_count"]), s.get("index_data", PackedByteArray()), int(s.get("index_count", 0)), int(s["format"]), s["aabb"]])
	u._is = WorkerThreadPool.add_task(u._kur.bind(ham), false, "ucgen_izgara")
	return u


func hazir() -> bool:
	return _is < 0 or WorkerThreadPool.is_task_completed(_is)


func bekle() -> void:
	if _is >= 0:
		Bekle.gorev(_is)
		_is = -1


## (iş parçacığında) ham baytlardan köşeler, sonra gözler
func _kur(ham: Array) -> void:
	for h: Array in ham:
		var vb: PackedByteArray = h[0]
		var n: int = h[1]
		var yer := PackedVector3Array()
		yer.resize(n)
		if int(h[4]) & Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES:
			var k: AABB = h[5]
			for i in n:
				yer[i] = k.position + k.size * Vector3(vb.decode_u16(i * 8), vb.decode_u16(i * 8 + 2), vb.decode_u16(i * 8 + 4)) / 65535.0
		else:
			var f := vb.slice(0, n * 12).to_float32_array()
			for i in n:
				yer[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
		var ib: PackedByteArray = h[2]
		var m: int = h[3]
		if m <= 0:
			_kose.append_array(yer.slice(0, n - n % 3))
			continue
		var bas := _kose.size()
		_kose.resize(bas + m - m % 3)
		if n <= 65536:
			for i in m - m % 3:
				_kose[bas + i] = yer[ib.decode_u16(i * 2)]
		else:
			var ii := ib.to_int32_array()
			for i in m - m % 3:
				_kose[bas + i] = yer[ii[i]]
	ucgen = _kose.size() / 3
	for t in ucgen:
		var a := _kose[t * 3]
		var b := _kose[t * 3 + 1]
		var c := _kose[t * 3 + 2]
		var p := (a.min(b).min(c) / GOZ).floor()
		var q := (a.max(b).max(c) / GOZ).floor()
		var d := q - p + Vector3.ONE
		if d.x * d.y * d.z > COK:
			_iri.append(t)
			continue
		for x in range(int(p.x), int(q.x) + 1):
			for y in range(int(p.y), int(q.y) + 1):
				for z in range(int(p.z), int(q.z) + 1):
					_dizi.append(_anahtar(x, y, z) << 24 | t)
	_dizi.sort()
	var once := -1
	var ilk := 0
	for i in _dizi.size():
		var k := _dizi[i] >> 24
		if k != once:
			if once >= 0:
				_goz[once] = Vector2i(ilk, i)
			once = k
			ilk = i
	if once >= 0:
		_goz[once] = Vector2i(ilk, _dizi.size())


## Göz numarası: eksen başına 13 bit (±2 km); çakışan uzak gözler yalnız boşuna denenir, sonucu değiştirmez
static func _anahtar(x: int, y: int, z: int) -> int:
	return (x & 8191) << 26 | (y & 8191) << 13 | (z & 8191)


func carpar(a: Vector3, b: Vector3) -> bool:
	bekle()
	for t in _iri:
		if Geometry3D.segment_intersects_triangle(a, b, _kose[t * 3], _kose[t * 3 + 1], _kose[t * 3 + 2]) != null:
			return true
	var p := (a.min(b) / GOZ - Vector3.ONE * 0.001).floor()
	var q := (a.max(b) / GOZ + Vector3.ONE * 0.001).floor()
	for x in range(int(p.x), int(q.x) + 1):
		for y in range(int(p.y), int(q.y) + 1):
			for z in range(int(p.z), int(q.z) + 1):
				var g: Variant = _goz.get(_anahtar(x, y, z))
				if g == null:
					continue
				for i in range((g as Vector2i).x, (g as Vector2i).y):
					var t := _dizi[i] & 0xFFFFFF
					if Geometry3D.segment_intersects_triangle(a, b, _kose[t * 3], _kose[t * 3 + 1], _kose[t * 3 + 2]) != null:
						return true
	return false
