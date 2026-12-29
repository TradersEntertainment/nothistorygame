class_name Orgu
extends RefCounted
## AĞ ÖRÜCÜ (yer tutucular için): kutu, dörtgen ve kaya ekler, hepsini TEK ağda birleştirir (tek çizim). Köşe rengi 0,5 = dokunun kendisi.

var v := PackedVector3Array()
var n := PackedVector3Array()
var uv := PackedVector2Array()
var c := PackedColorArray()
var olcek := 4.5          # dokunun bir kez döndüğü boy (m)
var kay := Vector2.ZERO


static func ton(k: float, sicak := 0.0) -> Color:
	return Color(0.5 * k * (1.0 + sicak), 0.5 * k, 0.5 * k * (1.0 - sicak))


## a-b-c-d saat yönünün tersine (dışarıdan bakınca); doku düzlemi normale göre dünya konumundan gelir
func dort(a: Vector3, b: Vector3, d: Vector3, e: Vector3, r0: Color, r1 := Color(-1, 0, 0), ters := false) -> void:
	var nr := (b - a).cross(e - a).normalized()
	if ters:
		nr = -nr
	if r1.r < 0.0:
		r1 = r0
	for k: Array in [[a, r0], [d, r1], [b, r0], [a, r0], [e, r1], [d, r1]]:
		var p: Vector3 = k[0]
		v.append(p)
		n.append(nr)
		c.append(k[1])
		var an := nr.abs()
		uv.append((Vector2(p.x, -p.y) if an.z >= an.x and an.z >= an.y else Vector2(p.z, -p.y) if an.x >= an.y else Vector2(p.x, p.z)) / olcek + kay)


## yuz: hangi yüzler (x- x+ y- y+ z- z+ → 1 2 4 8 16 32); alt ve üst için ayrı renk verilebilir
func kutu(o: Vector3, b: Vector3, renk: Color, yuz := 63, t := Transform3D.IDENTITY, altrenk := Color(-1, 0, 0)) -> void:
	var k := b * 0.5
	var p: Array[Vector3] = []
	for i in 8:
		p.append(t * (o + Vector3(k.x if i & 1 else -k.x, k.y if i & 2 else -k.y, k.z if i & 4 else -k.z)))
	var al := renk if altrenk.r < 0.0 else altrenk
	if yuz & 1: dort(p[0], p[4], p[6], p[2], al, renk)
	if yuz & 2: dort(p[5], p[1], p[3], p[7], al, renk)
	if yuz & 4: dort(p[0], p[1], p[5], p[4], al, al)
	if yuz & 8: dort(p[6], p[7], p[3], p[2], renk, renk)
	if yuz & 16: dort(p[1], p[0], p[2], p[3], al, renk)
	if yuz & 32: dort(p[4], p[5], p[7], p[6], al, renk)


## Kırık taş: köşeleri rasgele itilmiş kutu. tas: dokuda tek bir taşın alanı (0..1); verilirse her yüz o taşla kaplanır
## (verilmezse duvar deseni taşın üstünden geçer, kopan taşta derz ve tuğla şeridi görünür)
func kaya(o: Vector3, b: float, rng: RandomNumberGenerator, renk: Color, tas := Rect2()) -> void:
	var t := Basis.from_euler(Vector3(rng.randf() * TAU, rng.randf() * TAU, rng.randf() * TAU))
	var p: Array[Vector3] = []
	for i in 8:
		p.append(o + t * (Vector3(0.5 if i & 1 else -0.5, 0.38 if i & 2 else -0.38, 0.45 if i & 4 else -0.45) * b
			* Vector3(rng.randf_range(0.6, 1.1), rng.randf_range(0.6, 1.1), rng.randf_range(0.6, 1.1))))
	for f: Array in [[0, 4, 6, 2], [5, 1, 3, 7], [0, 1, 5, 4], [6, 7, 3, 2], [1, 0, 2, 3], [4, 5, 7, 6]]:
		dort(p[f[0]], p[f[1]], p[f[2]], p[f[3]], renk)
		if tas.has_area():
			var u := uv.size() - 6
			for q: Array in [[0, Vector2(0, 0)], [1, Vector2(1, 1)], [2, Vector2(1, 0)], [3, Vector2(0, 0)], [4, Vector2(0, 1)], [5, Vector2(1, 1)]]:
				uv[u + int(q[0])] = tas.position + tas.size * (q[1] as Vector2)


## Kopmuş taş parçası: köşeleri kırılmış, eğri büğrü çokyüzlü (80 yüz, düz yüzey). tas: dokuda tek taşın alanı
func kirik(o: Vector3, b: float, rng: RandomNumberGenerator, renk: Color, tas: Rect2) -> void:
	var g := (1.0 + sqrt(5.0)) * 0.5
	var k: Array[Vector3] = [Vector3(-1, g, 0), Vector3(1, g, 0), Vector3(-1, -g, 0), Vector3(1, -g, 0), Vector3(0, -1, g), Vector3(0, 1, g), Vector3(0, -1, -g), Vector3(0, 1, -g), Vector3(g, 0, -1), Vector3(g, 0, 1), Vector3(-g, 0, -1), Vector3(-g, 0, 1)]
	var y: Array = [[0, 11, 5], [0, 5, 1], [0, 1, 7], [0, 7, 10], [0, 10, 11], [1, 5, 9], [5, 11, 4], [11, 10, 2], [10, 7, 6], [7, 1, 8], [3, 9, 4], [3, 4, 2], [3, 2, 6], [3, 6, 8], [3, 8, 9], [4, 9, 5], [2, 4, 11], [6, 2, 10], [8, 6, 7], [9, 8, 1]]
	var kes: Array = []      # kırılma yüzeyleri: taş bu düzlemlerden kopmuş, iri düz yüzleri var
	for i in 9:
		kes.append([Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.30, 0.46)])
	var ye := func(p: Vector3) -> Vector3:
		var d := p.normalized()
		var r := 0.62
		for q: Array in kes:
			var c: float = d.dot(q[0])
			if c > 0.05:
				r = minf(r, float(q[1]) / c)
		return o + d * r * b * Vector3(1.15, 0.82, 0.95)
	for f: Array in y:
		var a: Vector3 = k[f[0]].normalized()
		var c2: Vector3 = k[f[1]].normalized()
		var d2: Vector3 = k[f[2]].normalized()
		var m: Array = [(a + c2).normalized(), (c2 + d2).normalized(), (d2 + a).normalized()]
		for u: Array in [[a, m[0], m[2]], [m[0], c2, m[1]], [m[2], m[1], d2], [m[0], m[1], m[2]]]:
			var p0: Vector3 = ye.call(u[0])
			var p1: Vector3 = ye.call(u[1])
			var p2: Vector3 = ye.call(u[2])
			var nr := (p2 - p0).cross(p1 - p0).normalized()
			if nr.dot(p0 - o) < 0.0:
				nr = -nr
			var an := nr.abs()
			for p: Vector3 in [p0, p1, p2]:
				v.append(p)
				n.append(nr)
				c.append(renk)
				var h := (p - o) / b
				var w := Vector2(h.x, -h.y) if an.z >= an.x and an.z >= an.y else Vector2(h.z, -h.y) if an.x >= an.y else Vector2(h.x, h.z)
				uv.append(tas.position + tas.size * (w * 0.8 + Vector2(0.5, 0.5)).clamp(Vector2.ZERO, Vector2.ONE))


func ag(m: Material) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_COLOR] = c
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	am.surface_set_material(0, m)
	return am


func dugum(m: Material, golge := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ag(m)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if golge else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
