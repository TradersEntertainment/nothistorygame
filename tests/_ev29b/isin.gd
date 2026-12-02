extends RefCounted
## G29b: eksene koşut ışınlar için ızgaralı üçgen sorgusu (sonda ve eğme aracı; çalışma zamanına girmez).
## ax: 0 x, 1 y, 2 z; ışın o'dan ±ax yönünde. Üçgenler ışına dik iki eksende 0,5 m hücrelere bölünür.

const C := 0.5
var f: PackedVector3Array
var _g := {}


func _init(faces: PackedVector3Array) -> void:
	f = faces


static func _ab(ax: int, p: Vector3) -> Vector2:
	match ax:
		0: return Vector2(p.y, p.z)
		1: return Vector2(p.x, p.z)
	return Vector2(p.x, p.y)


func _izgara(ax: int) -> Dictionary:
	if _g.has(ax):
		return _g[ax]
	var d := {}
	var i := 0
	while i + 2 < f.size():
		var a := _ab(ax, f[i])
		var b := _ab(ax, f[i + 1])
		var c := _ab(ax, f[i + 2])
		var lo := Vector2(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)))
		var hi := Vector2(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)))
		for cx in range(floori(lo.x / C), floori(hi.x / C) + 1):
			for cy in range(floori(lo.y / C), floori(hi.y / C) + 1):
				var k := Vector2i(cx, cy)
				if not d.has(k):
					d[k] = []
				(d[k] as Array).append(i)
		i += 3
	_g[ax] = d
	return d


## Işının ilk çarpma uzaklığı (yoksa INF)
func isin(o: Vector3, ax: int, sgn: float) -> float:
	var d := Vector3.ZERO
	d[ax] = sgn
	var ab := _ab(ax, o)
	var lst: Array = _izgara(ax).get(Vector2i(floori(ab.x / C), floori(ab.y / C)), [])
	var en := INF
	for i: int in lst:
		var a := f[i]
		var e1 := f[i + 1] - a
		var e2 := f[i + 2] - a
		var pv := d.cross(e2)
		var det := e1.dot(pv)
		if absf(det) < 1e-12:
			continue
		var inv := 1.0 / det
		var tv := o - a
		var u := tv.dot(pv) * inv
		if u < 0.0 or u > 1.0:
			continue
		var qv := tv.cross(e1)
		var w := d.dot(qv) * inv
		if w < 0.0 or u + w > 1.0:
			continue
		var t := e2.dot(qv) * inv
		if t > 0.0 and t < en:
			en = t
	return en


## Yukarıdan aşağı: (x, z)'de y0'dan aşağı ilk yüzey (yoksa NAN)
func ust(x: float, z: float, y0 := 80.0) -> float:
	var t := isin(Vector3(x, y0, z), 1, -1.0)
	return y0 - t if t < INF else NAN


## Önden (+z'den) geriye: (x, y)'de ilk yüzeyin z'si
func on(x: float, y: float) -> float:
	var t := isin(Vector3(x, y, 60.0), 2, -1.0)
	return 60.0 - t if t < INF else NAN


## Arkadan (−z'den) öne
func arka(x: float, y: float) -> float:
	var t := isin(Vector3(x, y, -60.0), 2, 1.0)
	return -60.0 + t if t < INF else NAN


## Yandan: s = +1 sağdan (+x'ten −x'e), −1 soldan
func yan(s: float, y: float, z: float) -> float:
	var t := isin(Vector3(s * 60.0, y, z), 0, -s)
	return s * (60.0 - t) if t < INF else NAN


static func orta(a: Array) -> float:
	var b: Array = []
	for x in a:
		if x != null and not is_nan(float(x)):
			b.append(float(x))
	if b.is_empty():
		return NAN
	b.sort()
	if b.size() % 2 == 1:
		return b[b.size() / 2]
	return (b[b.size() / 2 - 1] + b[b.size() / 2]) * 0.5
