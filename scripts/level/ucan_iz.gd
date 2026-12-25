extends MeshInstance3D
## Uçan gülle ya da taşın hız bulanıklığı: üst düğümün geldiği yöne uzanıp sönen iz; istenirse kopan korlar.
## (Gülleler gökte iz bırakmadan duran kahverengi yumurtalar gibi okunuyordu.) Kullanım: gulle.add_child(UcanIz.new(0.35, true))

const Vfx := preload("res://scripts/level/vfx.gd")

static var _ag: ArrayMesh
var r := 0.35
var kor := false
var _son := Vector3.INF
var _boy := 0.0


func _init(yaricap := 0.35, korlu := false) -> void:
	r = yaricap
	kor = korlu
	top_level = true
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mesh = _iz_agi()
	visible = false
	set_meta("transient", true)


func _ready() -> void:
	if not kor:
		return
	var p := CPUParticles3D.new()
	p.amount = 12
	p.lifetime = 0.55
	p.local_coords = false
	p.mesh = Vfx.koz(0.035, Color("ffc070"))
	p.color_ramp = Vfx._grad([Color("fff0c0"), Color("ffa040"), Color(0.9, 0.3, 0.05, 0.0)])
	p.spread = 180.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.4
	p.gravity = Vector3(0, -5.0, 0)
	p.set_meta("transient", true)
	get_parent().add_child.call_deferred(p)


func _process(delta: float) -> void:
	var u := get_parent() as Node3D
	if u == null or delta <= 0.0:
		return
	var p := u.global_position
	var d := p - _son
	if _son != Vector3.INF and d.length() / delta > 4.0:
		var y := d.normalized()
		_boy = lerpf(_boy, clampf(d.length() / delta * 0.04, r * 1.5, 3.4), 0.4)
		global_transform = Transform3D(Basis.looking_at(y, Vector3.UP if absf(y.y) < 0.98 else Vector3.RIGHT) * Basis.from_scale(Vector3(r, r, maxf(_boy, 0.01))), p)
		visible = true
	else:
		visible = false
	_son = p


## +z boyunca 1 birim: gövdenin eninde başlar, daralarak söner
static func _iz_agi() -> ArrayMesh:
	if _ag:
		return _ag
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var kes := [[0.0, 0.94, 0.62], [0.12, 0.96, 0.5], [0.4, 0.8, 0.24], [1.0, 0.42, 0.0]]
	const M := 10
	for i in kes.size():
		for j in M:
			var a := TAU * j / M
			st.set_color(Color(0.24, 0.21, 0.18, float(kes[i][2])))
			st.add_vertex(Vector3(cos(a) * float(kes[i][1]), sin(a) * float(kes[i][1]), float(kes[i][0])))
	for i in kes.size() - 1:
		for j in M:
			var a := i * M + j
			var b := i * M + (j + 1) % M
			for q: int in [a, b, a + M, b, b + M, a + M]:
				st.add_index(q)
	_ag = st.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_ag.surface_set_material(0, m)
	return _ag
