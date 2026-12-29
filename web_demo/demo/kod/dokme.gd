class_name Dokme
extends Node3D
## DÖKME: bir kaptan namluya dökülen yağ, değdiği yerden süzülen tabaka, namlunun buharı ve kızgın tuncun çevresine vuran ışıma.
## Top'a bağlanır (namlunun yarıçapını ve duruşunu ondan okur); üç çizim, ışık almaz.
##   vurus(agiz, ileri) → yağın namluya değdiği yer {} ya da {"yer", "aci", "z", "sure", "hiz"}
##   dok(agiz, v) her karede: v = vurus() sonucu · kes(): ip kopar, tabaka kurur · buhar(yer, boy) · isima(0..1) · golge(yer, r, koyuluk)

const N := 44               # buhar (son ISIMA tanesi ışıma)
const ISIMA := 5
const HIZ := 0.85           # testiden çıkan yağın ileri hızı (m/sn)
const TABAKA := 1.15        # süzülen tabakanın namlu çevresindeki açısı (radyan)

var top: Top
var _mm: MultiMesh
var _mal: ShaderMaterial
var _ip: ShaderMaterial
var _tab: ShaderMaterial
var _gol: ShaderMaterial
var _mm_d: Node3D
var _ip_d: Node3D
var _tab_d: Node3D
var _gol_d: MeshInstance3D
var _b: Array = []           # [yer, hız, boy0, boy1, ömür, yaş, yoğunluk, dönme, dönme hızı, çeşit]
var _isima := 0.0
var _pay := Vector2(0, 0)
var _acik := false
var _doldu := 0.0
var _kuru := 1.0
var _guc := 0.0
var _r := RandomNumberGenerator.new()


func kur(t: Top) -> void:
	top = t
	name = "Dokme"
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_mal = ShaderMaterial.new()
	_mal.shader = load("res://golge/buhar.gdshader")
	_mal.set_shader_parameter("doku", load("res://doku/duman.png"))
	q.material = _mal
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_colors = true
	_mm.use_custom_data = true
	_mm.mesh = q
	_mm.instance_count = N
	_mm.visible_instance_count = 0
	_mm_d = _ekle(_mm, self)
	_mm_d.visible = false      # boş topluluk da çiziliyor: gizlenir
	_ip = _sivi(0)
	_ip_d = _ekle(_izgara(10, 16, _ip), self)
	_tab = _sivi(1)
	_tab_d = _ekle(_izgara(10, 14, _tab), top.pivot)
	_gol = _sivi(2)
	var d := QuadMesh.new()
	d.orientation = PlaneMesh.FACE_Y
	d.size = Vector2(2, 2)
	d.material = _gol
	_gol_d = _ekle(d, self) as MeshInstance3D
	_gol_d.visible = false


func _sivi(tur: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://golge/sivi.gdshader")
	m.set_shader_parameter("tur", tur)
	m.set_shader_parameter("guc", 0.0)
	return m


func _ekle(m: Resource, kok: Node3D) -> GeometryInstance3D:
	var g: GeometryInstance3D
	if m is MultiMesh:
		g = MultiMeshInstance3D.new()
		(g as MultiMeshInstance3D).multimesh = m
	else:
		g = MeshInstance3D.new()
		(g as MeshInstance3D).mesh = m
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 60, 120))
	kok.add_child(g)
	return g


## UV'si 0..1 ızgara: yerini gölgelendirici verir
func _izgara(sx: int, sy: int, m: Material) -> ArrayMesh:
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var ix := PackedInt32Array()
	for j in sy + 1:
		for i in sx + 1:
			uv.append(Vector2(i / float(sx), j / float(sy)))
			v.append(Vector3(i / float(sx), j / float(sy), 0))
	for j in sy:
		for i in sx:
			var a := j * (sx + 1) + i
			ix.append_array([a, a + 1, a + sx + 1, a + 1, a + sx + 2, a + sx + 1])
	var l := []
	l.resize(Mesh.ARRAY_MAX)
	l[Mesh.ARRAY_VERTEX] = v
	l[Mesh.ARRAY_TEX_UV] = uv
	l[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, l)
	am.surface_set_material(0, m)
	return am


## Ağızdan ileri doğru bırakılan yağ namluya nerede değer (değmezse {}: yağ boşa akar)
func vurus(ag: Vector3, ileri: Vector3) -> Dictionary:
	var ters := top.pivot.global_transform.affine_inverse()
	var h := Vector3(ileri.x, 0, ileri.z).normalized() * HIZ + Vector3(0, -0.25, 0)
	var t := 0.0
	while t < 0.55:
		t += 0.01
		var p := ters * (ag + h * t + Vector3(0, -4.9 * t * t, 0))
		if p.z > -4.62 and p.z < 3.0 and Vector2(p.x, p.y).length() < top.yaricap(minf(p.z, -0.05)):
			var ac := atan2(p.x, p.y)
			return {"yer": top.pivot.global_transform * top.yuzey(ac, p.z, 0.01), "aci": ac, "z": p.z, "sure": t, "hiz": h} if absf(ac) < 1.75 else {}
	return {}


func dok(ag: Vector3, v: Dictionary, dt: float) -> void:
	_acik = true
	_ip.set_shader_parameter("bas", Vector4(ag.x, ag.y, ag.z, 0))
	_ip.set_shader_parameter("hizi", Vector4(v["hiz"].x, v["hiz"].y, v["hiz"].z, v["sure"]))
	_pay = Vector2(0.0, minf(1.0, _pay.y + dt / maxf(0.05, v["sure"])))
	_ip.set_shader_parameter("pay", _pay)
	_ip.set_shader_parameter("guc", 1.0)
	if _pay.y >= 1.0:
		_doldu = minf(1.25, _doldu + dt * 2.2)
	_kuru = 0.0
	_guc = 1.0
	_tab.set_shader_parameter("bas", Vector4(absf(v["aci"]), v["z"], top.yaricap(v["z"]), TABAKA))
	_tab_yan = signf(v["aci"])


var _tab_yan := 1.0


func kes() -> void:
	_acik = false


func buhar(p: Vector3, boy := 1.0, yogun := 0.42) -> void:
	if _b.size() >= N - ISIMA:
		_b.pop_front()
	var m := top.pivot.global_position
	var dis := Vector3(p.x - m.x, 0, 0).normalized()
	_b.append([p, dis * _r.randf_range(0.10, 0.45) + Vector3(_r.randf_range(-0.12, 0.12), _r.randf_range(0.7, 1.35), _r.randf_range(-0.2, 0.2)), 0.30 * boy, _r.randf_range(1.2, 2.0) * boy, _r.randf_range(1.4, 2.4), 0.0,
		yogun, _r.randf() * TAU, _r.randf_range(-0.4, 0.4), _r.randi() % 4])


func isima(x: float) -> void:
	_isima = x


## Tepeden düşen şeyin yerdeki gölgesi (r 0: kalkar)
func golge(p: Vector3, r: float, koyu: float) -> void:
	_gol_d.visible = r > 0.0
	_gol.set_shader_parameter("guc", koyu)
	if r > 0.0:
		_gol_d.global_transform = Transform3D(Basis.from_scale(Vector3(r, 1, r)), p + Vector3(0, 0.05, 0))


func _process(dt: float) -> void:
	if not _acik and _pay.y > 0.0:      # ip kesildi: kuyruğu da iner
		_pay.x = minf(1.0, _pay.x + dt * 5.0)
		_ip.set_shader_parameter("pay", _pay)
		if _pay.x >= 1.0:
			_pay = Vector2.ZERO
			_ip.set_shader_parameter("guc", 0.0)
	if not _acik and _guc > 0.0:
		_kuru += dt * 0.8
		_guc = maxf(0.0, _guc - dt * 0.55)
		if _guc <= 0.0:
			_doldu = 0.0
	_tab.set_shader_parameter("hizi", Vector4(0.26, _tab_yan, _doldu, _kuru))
	_tab.set_shader_parameter("guc", _guc)
	_acik = false      # her karede yeniden istenir
	_tab_d.visible = _guc > 0.0
	_ip_d.visible = _pay.y > 0.0
	var n := 0
	for i in range(_b.size() - 1, -1, -1):
		var q: Array = _b[i]
		q[5] += dt
		if q[5] >= q[4]:
			_b.remove_at(i)
			continue
		var h: Vector3 = q[1]
		h *= exp(-0.8 * dt)
		h.y += 0.35 * dt
		q[1] = h
		q[0] += h * dt
		q[7] += q[8] * dt
	if _b.is_empty() and _isima <= 0.01:
		if _mm.visible_instance_count != 0:
			_mm.visible_instance_count = 0
			_mm_d.visible = false
		return
	var kam := get_viewport().get_camera_3d()
	var kp := kam.global_position if kam else Vector3.ZERO
	_mal.set_shader_parameter("namlu", top.pivot.global_transform.affine_inverse())
	if _isima > 0.01:
		for i in ISIMA:
			var z := lerpf(-4.55, -1.4, i / float(ISIMA - 1))
			var b := 3.5 - 0.22 * i
			_mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * b), top.pivot.global_transform * Vector3(0, 0, z)))
			_mm.set_instance_color(n, Color(1.0, 0.30, 0.07, _isima * lerpf(0.20, 0.06, i / float(ISIMA - 1))))
			_mm.set_instance_custom_data(n, Color(0, 9, 0, 0))
			n += 1
	var s := _b.duplicate()
	s.sort_custom(func(a: Array, b: Array) -> bool: return kp.distance_squared_to(a[0]) > kp.distance_squared_to(b[0]))
	for q: Array in s:
		var u: float = q[5] / q[4]
		var boy := lerpf(q[2], q[3], 1.0 - pow(1.0 - u, 2.0))
		_mm.set_instance_transform(n, Transform3D(Basis.from_scale(Vector3.ONE * boy), q[0]))
		_mm.set_instance_color(n, Color(1.05, 1.05, 1.07, q[6] * smoothstep(0.0, 0.10, u) * (1.0 - smoothstep(0.35, 1.0, u))))
		_mm.set_instance_custom_data(n, Color(q[7], q[9], u * 0.5, top.saha.zemin_y(q[0].x, q[0].z)))
		n += 1
	_mm.visible_instance_count = n
	_mm_d.visible = n > 0
