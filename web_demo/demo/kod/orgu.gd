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
