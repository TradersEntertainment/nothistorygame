extends Node3D
## BİRLİK MERMİLERİ: havadaki oklar (kavisle uçar, yere saplanır kalır) ve seken gülleler; yüzlercesi tek çizim.
##   const Mermi := preload("res://scripts/kum/birlik_mermi.gd")
##   var m := Mermi.kur(dugum); m.ok(nereden, nereye, sn)  ·  m.gulle(nereden, nereye, sn)  ·  m.sek(yer, yon, yol, zemin)
## Yalnız görünüş: isabeti çekirdek hesaplar. Ayar: HAVADA, SAPLI (en çok), KAVIS.

const HAVADA := 420
const SAPLI := 700
const KAVIS := 0.16          # tepe yüksekliği / uzaklık
const GULLE_R := 0.062

var _ok: MultiMesh
var _sapli: MultiMesh
var _uc: Array = []           # [a, b, t, sn, tepe]
var _s := 0
var _gl: Array = []           # [düğüm, a, b, t, sn, sonra: Callable]
var hiz := 1.0


static func kur(host: Node3D) -> Node3D:
	var m = new()
	m.name = "BirlikMermi"
	m.top_level = true
	m.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # satırlar ara değerini kendi taşır
	host.add_child(m)
	m.global_transform = Transform3D.IDENTITY
	return m


func _ready() -> void:
	_ok = _mm(HAVADA)
	_sapli = _mm(SAPLI)


func _mm(n: int) -> MultiMesh:
	var q := MultiMesh.new()
	q.transform_format = MultiMesh.TRANSFORM_3D
	q.mesh = Assault.arrow_mesh()
	q.instance_count = n
	q.visible_instance_count = 0
	q.custom_aabb = AABB(Vector3(-600, -60, -600), Vector3(1200, 260, 1200))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = q
	mi.material_override = Crowd.material()
	mi.set_meta("no_walk", true)
	add_child(mi)
	return q


func ok(a: Vector3, b: Vector3, sn: float) -> void:
	if _uc.size() < HAVADA:
		_uc.append([a, b, 0.0, maxf(sn, 0.1), a.distance_to(b) * KAVIS])


func gulle(a: Vector3, b: Vector3, sn: float) -> void:
	var m := MeshInstance3D.new()
	var k := SphereMesh.new()
	k.radius = GULLE_R
	k.height = GULLE_R * 2.0
	k.radial_segments = 14
	k.rings = 8
	m.mesh = k
	var mt := StandardMaterial3D.new()
	mt.albedo_color = Color("26262a")
	mt.metallic = 0.6
	mt.roughness = 0.55
	m.material_override = mt
	m.position = a
	add_child(m)
	_gl.append([m, a, b, 0.0, maxf(sn, 0.1), a.distance_to(b) * 0.012])


## Yere değen gülle seker: her sekişte toz kaldırır, yolu bitince durur
func sek(yer: Vector3, yon: Vector3, yol: float) -> void:
	Vfx.dust_puff(self, yer, 1.5)
	if yol < 1.0:
		return
	var son := yer + yon * yol
	var m := MeshInstance3D.new()
	for g: Array in _gl:
		if g[3] >= g[4] or (g[2] as Vector3).distance_to(yer) < 1.5:
			(g[0] as Node3D).queue_free()
			_gl.erase(g)
			break
	m.queue_free()
	gulle(yer + Vector3(0, GULLE_R, 0), son + Vector3(0, GULLE_R, 0), yol / 42.0)
	_gl[-1][5] = yol * 0.09


func _process(dt: float) -> void:
	dt *= hiz
	var n := 0
	var i := 0
	while i < _uc.size():
		var o: Array = _uc[i]
		o[2] += dt
		var u: float = o[2] / o[3]
		var a: Vector3 = o[0]
		var b: Vector3 = o[1]
		var h: float = o[4]
		var son := u >= 1.0
		u = minf(u, 1.0)
		var p := a.lerp(b, u) + Vector3(0, 4.0 * h * u * (1.0 - u), 0)
		var y := (b - a) + Vector3(0, 4.0 * h * (1.0 - 2.0 * u), 0)
		var x := _bak(p, y)
		if son:
			_sapla(x)
			_uc[i] = _uc[-1]
			_uc.pop_back()
			continue
		if n < HAVADA:
			_ok.set_instance_transform(n, x)
			n += 1
		i += 1
	_ok.visible_instance_count = n
	for g: Array in _gl.duplicate():
		g[3] += dt
		var u := minf(float(g[3]) / float(g[4]), 1.0)
		(g[0] as Node3D).global_position = (g[1] as Vector3).lerp(g[2], u) + Vector3(0, 4.0 * float(g[5]) * u * (1.0 - u), 0)
		if u >= 1.0 and float(g[3]) > float(g[4]) + 25.0:
			(g[0] as Node3D).queue_free()
			_gl.erase(g)


static func _bak(p: Vector3, y: Vector3) -> Transform3D:
	var z := y.normalized()
	var x := Vector3.UP.cross(z)
	x = x.normalized() if x.length() > 0.01 else Vector3.RIGHT
	return Transform3D(Basis(x, z.cross(x), z), p)


## Yere (ya da vurduğu yere) saplanır: ucu 12 cm girer
func _sapla(x: Transform3D) -> void:
	x.origin -= x.basis.z * 0.36
	_sapli.set_instance_transform(_s % SAPLI, x)
	_s += 1
	_sapli.visible_instance_count = mini(_s, SAPLI)


func temizle() -> void:
	_uc.clear()
	_s = 0
	_sapli.visible_instance_count = 0
	for g: Array in _gl:
		(g[0] as Node3D).queue_free()
	_gl.clear()
