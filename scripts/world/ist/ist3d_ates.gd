extends RefCounted
## IST3D ateşi ve dumanı (P6; doku P5: alev.png, puf_a/b.png). Bugünkü ateşlerin yerinde (FallenCity._street_clutter), aynı lambayla:
## balon duman, damla alev ve siyah yuvarlak yerine çizilmiş alev dili, kabarık puf ve küçük kıvılcım. Parçacıklar CPU'da (Compatibility), az sayıda.

const Doku := "res://assets/ist3d/doku/"
static var _mal := {}
static var _ag: QuadMesh


static func _m(ad: String) -> ShaderMaterial:
	if not _mal.has(ad):
		var m := ShaderMaterial.new()
		m.resource_name = "ist3d_" + ad
		m.shader = load("res://scripts/world/ist/%s.gdshader" % ("ist3d_alev" if ad == "alev" else "ist3d_duman"))
		m.set_shader_parameter("alev" if ad == "alev" else "puf", load(Doku + ad + ".png"))
		_mal[ad] = m
	return _mal[ad]


## GÜN kipinin dumanı: ışık = güneş + gök, gölge = gök + yer (doğrusal → sRGB)
static func saat(g: Dictionary) -> void:
	var gr: Color = (g["gunes_renk"] as Color).srgb_to_linear()
	var gun := Vector3(gr.r, gr.g, gr.b) * float(g["gunes_enerji"]) * 0.16
	var gok := ((g["gok_ust"] as Vector3) + (g["gok_ufuk"] as Vector3)) * 0.5
	var isik := (gun + gok * 0.32) * 0.62
	var golge := (gok * 0.55 + (g["yer_sekme"] as Vector3) * 0.35 + (g["yangin"] as Vector3)) * 0.17
	for ad in ["puf_a", "puf_b"]:
		_m(ad).set_shader_parameter("isik", _s(isik))
		_m(ad).set_shader_parameter("golge", _s(golge))


static func _s(v: Vector3) -> Vector3:
	var c := Color(v.x, v.y, v.z).linear_to_srgb()
	return Vector3(c.r, c.g, c.b)


static func _isaret(n: Node3D) -> void:
	n.set_meta("ist3d", "ates")
	n.set_meta("no_bake", true)
	n.set_meta("birlik_yok", true)
	if n is GeometryInstance3D:
		(n as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func ates(parent: Node3D, yer: Vector3, boy := 1.0, tohum := 0) -> Node3D:
	var kok := Node3D.new()
	kok.position = yer
	_isaret(kok)
	parent.add_child(kok)
	if _ag == null:
		_ag = QuadMesh.new()
		_ag.size = Vector2(1, 1)
		_ag.center_offset = Vector3(0, 0.5, 0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _ag
	var dil := [[Vector3(0.0, 0.0, 0.0), 0.52, 0.98], [Vector3(-0.17, -0.02, 0.10), 0.36, 0.66], [Vector3(0.19, -0.02, -0.07), 0.38, 0.74], [Vector3(0.05, -0.03, 0.18), 0.30, 0.48]]
	mm.instance_count = dil.size()
	for i in dil.size():
		var d: Array = dil[i]
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(d[1], d[2], 1.0) * boy), (d[0] as Vector3) * boy))
		mm.set_instance_custom_data(i, Color(fposmod(0.37 * i + 0.21 * tohum, 1.0), float((i + tohum) % 2), 0, 0))
	var a := MultiMeshInstance3D.new()
	a.multimesh = mm
	a.material_override = _m("alev")
	a.custom_aabb = AABB(Vector3(-0.8, -0.1, -0.8) * boy, Vector3(1.6, 1.4, 1.6) * boy)
	_isaret(a)
	kok.add_child(a)
	var k := _parcacik(kok, "alev", 7, 0.9)
	k.mesh = SphereMesh.new()
	(k.mesh as SphereMesh).radius = 0.008
	(k.mesh as SphereMesh).height = 0.016
	(k.mesh as SphereMesh).radial_segments = 5
	(k.mesh as SphereMesh).rings = 3
	var km := StandardMaterial3D.new()
	km.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	km.albedo_color = Color("ffb45a")
	k.material_override = km
	k.emission_sphere_radius = 0.18 * boy
	k.position = Vector3(0, 0.35 * boy, 0)
	k.direction = Vector3(0.15, 1, 0.05)
	k.spread = 24.0
	k.initial_velocity_min = 0.7
	k.initial_velocity_max = 1.6
	k.gravity = Vector3(0.15, 0.3, 0)
	k.scale_amount_curve = _egri([Vector2(0, 1), Vector2(0.7, 0.8), Vector2(1, 0)])
	k.emitting = true
	duman(kok, Vector3(0.05, 0.75 * boy, 0), 0.42 * boy, 11, 4.2, 0.34, "puf_b")
	var l := OmniLight3D.new()
	l.light_color = Color("ff8a3a")
	l.light_energy = 1.2
	l.omni_range = 5.0
	l.position = Vector3(0, 0.85, 0)
	_isaret(l)
	kok.add_child(l)
	return kok


## Tüten yer (yanık ev, köz): puflar doğduğu yerde küçük ve koyu, yükseldikçe büyür, açılır, söner
static func duman(parent: Node3D, yer: Vector3, boy := 1.0, adet := 14, omur := 6.0, ortme := 0.45, doku := "puf_a") -> CPUParticles3D:
	var p := _parcacik(parent, doku, adet, omur)
	p.position = yer
	var q := QuadMesh.new()
	q.size = Vector2(1, 1)
	p.mesh = q
	p.material_override = _m(doku)
	p.emission_sphere_radius = 0.35 * boy
	p.direction = Vector3(0.28, 1, 0.06)
	p.spread = 9.0
	p.initial_velocity_min = 0.65
	p.initial_velocity_max = 1.0
	p.gravity = Vector3(0.10, 0.05, 0.02)
	p.angle_min = 0.0
	p.angle_max = 360.0
	p.angular_velocity_min = -9.0
	p.angular_velocity_max = 9.0
	p.scale_amount_min = 1.5 * boy
	p.scale_amount_max = 2.3 * boy
	p.scale_amount_curve = _egri([Vector2(0, 0.35), Vector2(0.4, 0.8), Vector2(1, 1.7)])
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.10, 0.45, 1.0])
	g.colors = PackedColorArray([Color(0.70, 0.68, 0.66, 0.0), Color(0.75, 0.73, 0.71, ortme), Color(0.95, 0.94, 0.93, ortme * 0.55), Color(1, 1, 1, 0.0)])
	p.color_ramp = g
	p.emitting = true
	return p


static func _parcacik(parent: Node3D, ad: String, adet: int, omur: float) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.name = "Ist3d_" + ad
	p.amount = adet
	p.lifetime = omur
	p.preprocess = omur
	p.randomness = 0.3
	p.lifetime_randomness = 0.25
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_isaret(p)
	parent.add_child(p)
	return p


static func _egri(n: Array) -> Curve:
	var c := Curve.new()
	c.max_value = 2.0
	for q: Vector2 in n:
		c.add_point(q)
	return c
