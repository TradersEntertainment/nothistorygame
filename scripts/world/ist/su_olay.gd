extends Node3D
## Haliç suyunun olaylara cevabı (yalnız görünüş): suya saplı okun çevresinde sürekli küçük halkalar, suya düşen taşta damla sıçraması ve
## büyüyen halka. Okları ve taşları ArcherLoop / SpearLoop yürütür, burada yalnız okunur; hız, isabet ve ses onlarındır.

const EN_COK := 24
const OKCU := preload("res://scripts/npc/archer_loop.gd")
var bant := Rect2(-130, 0.5, 400, 61.3)      # su: x, z
var gunes := Vector3(0, -1, 0)
var _mm: MultiMesh
var okcu: Array = []      # sahnedeki ArcherLoop düğümleri
var _vurus: Array = []      # [yer, doğuş anı]
var _t := 0.0
var _damla: QuadMesh


func _ready() -> void:
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, depth_draw_never, shadows_disabled, cull_disabled;
uniform vec2 gun = vec2(0.0, 1.0);
varying vec4 ozel;
void vertex() { ozel = INSTANCE_CUSTOM; vec4 v = MODELVIEW_MATRIX * vec4(VERTEX, 1.0); v.xyz *= 1.0 - 0.35 / max(length(v.xyz), 0.5); POSITION = PROJECTION_MATRIX * v; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0; float r = length(p); vec2 y = p / max(r, 1e-3);
	float a = ozel.y > 0.5 ? atan(p.y, p.x) : 0.0; r *= 1.0 + 0.09 * sin(a * 3.0 + ozel.z * 6.28) + 0.05 * sin(a * 5.0 - TIME * 0.6);
	float dalga, guc;
	if (ozel.x < 0.0) { float s = r * 22.0 - TIME * 4.0 + ozel.z * 6.28 + 0.9 * sin(p.x * 7.0 + TIME * 1.3) * sin(p.y * 9.0 - TIME); dalga = cos(s); guc = smoothstep(0.02, 0.10, r) * (1.0 - smoothstep(0.18, 0.85, r)) * (0.38 + 0.22 * sin(a * 2.0 + TIME * 0.7 + ozel.z * 20.0)); }
	else { float o = clamp(ozel.x, 0.0, 1.0), c = sqrt(o) * 0.92; dalga = cos((r - c) * 34.0); guc = exp(-pow((r - c) / 0.11, 2.0)) * (1.0 - o) * 1.6; }
	float e = dalga * (0.35 + 0.65 * dot(y, gun)); ALBEDO = e > 0.0 ? vec3(0.165, 0.245, 0.285) : vec3(0.012, 0.035, 0.055); ALPHA = clamp(abs(e) * guc * 0.42, 0.0, 0.42) * (1.0 - ozel.w) * (1.0 - 0.9 * smoothstep(0.02, 0.07, fwidth(r)));      // yatık bakışta halka iki üç piksele iniyor, basamaklı beyaz benek okunuyordu
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	var g := Vector2(-gunes.x, -gunes.z).normalized()
	m.set_shader_parameter("gun", g)
	m.render_priority = -5
	var pm := PlaneMesh.new()
	pm.size = Vector2(1, 1)
	pm.material = m
	_mm = MultiMesh.new()
	_mm.transform_format = MultiMesh.TRANSFORM_3D
	_mm.use_custom_data = true
	_mm.mesh = pm
	_mm.instance_count = EN_COK
	_mm.visible_instance_count = 0
	_mm.custom_aabb = AABB(Vector3(bant.position.x, -1, bant.position.y), Vector3(bant.size.x, 2, bant.size.y))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = _mm
	mi.name = "SuHalka"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	_damla = QuadMesh.new()
	_damla.size = Vector2(0.11, 0.11)
	var gr := Gradient.new()
	gr.set_color(0, Color(1, 1, 1, 1))
	gr.set_color(1, Color(1, 1, 1, 0))
	gr.add_point(0.45, Color(1, 1, 1, 0.7))
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.width = 32
	gt.height = 32
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.0, 0.5)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	dm.vertex_color_use_as_albedo = true
	dm.albedo_texture = gt
	_damla.material = dm
	get_tree().node_added.connect(_eklendi)


func _exit_tree() -> void:
	if get_tree().node_added.is_connected(_eklendi):
		get_tree().node_added.disconnect(_eklendi)


func _suda(p: Vector3) -> bool:
	return p.y < 0.5 and p.y > -1.0 and bant.has_point(Vector2(p.x, p.z))


## Savunanın attığı taş altı dilimli, güneşte bembeyaz bir küreydi: yontulmuş, köşeli moloz (yalnız ağ; uçuşu SpearLoop'un)
var _tas: ArrayMesh
func _moloz() -> ArrayMesh:
	if _tas:
		return _tas
	var sm := SphereMesh.new()
	sm.radius = 0.16
	sm.height = 0.27
	sm.radial_segments = 14
	sm.rings = 9
	var A := sm.get_mesh_arrays()
	var V: PackedVector3Array = A[Mesh.ARRAY_VERTEX]
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	var duz: Array = []      # kırık yüzler: küreyi rastgele düzlemlerle tıraşla
	for i in 11:
		duz.append([Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized(), r.randf_range(0.085, 0.13)])
	var C := PackedColorArray()
	for i in V.size():
		for q: Array in duz:
			var u := V[i].dot(q[0]) - float(q[1])
			if u > 0.0:
				V[i] -= (q[0] as Vector3) * u
		C.append(Color(1, 1, 1) * (0.86 + 0.14 * sin(V[i].x * 90.0 + V[i].z * 70.0) * cos(V[i].y * 80.0)))
	A[Mesh.ARRAY_VERTEX] = V
	A[Mesh.ARRAY_COLOR] = C
	var st := SurfaceTool.new()
	st.create_from_arrays(A)
	st.deindex()
	st.generate_normals()
	st.generate_tangents()
	_tas = st.commit()
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("6e6350")
	m.vertex_color_use_as_albedo = true
	m.roughness = 0.95
	_tas.surface_set_material(0, m)
	return _tas


## Suya düşen şeyin çıkardığı kuru toz küresi → damla ve halka
func _eklendi(n: Node) -> void:
	if n is MeshInstance3D and (n as MeshInstance3D).mesh is SphereMesh and ((n as MeshInstance3D).mesh as SphereMesh).radial_segments == 6 and n.get_parent() == get_tree().current_scene:
		(n as MeshInstance3D).mesh = _moloz()
		return
	if not (n is CPUParticles3D and (n as CPUParticles3D).one_shot and (n as CPUParticles3D).mesh is SphereMesh):
		return
	var p := n as CPUParticles3D
	await get_tree().process_frame
	if not is_instance_valid(p) or not p.is_inside_tree() or not _suda(p.global_position):
		return
	p.mesh = _damla
	p.color_ramp = null
	p.color = Color(0.80, 0.88, 0.92, 0.6)
	p.spread = 24.0
	p.initial_velocity_min = 1.4
	p.initial_velocity_max = 3.6
	p.damping_min = 0.0
	p.damping_max = 0.3
	p.gravity = Vector3(0, -9.0, 0)
	p.lifetime = 0.75
	p.amount = 34
	p.global_position.y = 0.02
	p.restart()
	_vurus.append([p.global_position, _t])


## Uçan ok bakana doğru gelirken havada asılı bir çöp gibi okunuyordu: ardında sönen ince bir hız izi. Saplanınca kalkar.
var _iz_ag: ArrayMesh
func _iz_tak(n: Node3D, ucuyor: bool) -> void:
	if not n.has_meta("iz"):
		if not ucuyor:
			return
		if _iz_ag == null:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for e: Vector3 in [Vector3(1, 0, 0), Vector3(0, 1, 0)]:
				for q: Array in [[1.0, -0.5], [-1.0, -0.5], [0.0, -3.4]]:
					st.set_color(Color(0.86, 0.88, 0.90, 0.20 if q[1] > -1.0 else 0.0))
					st.add_vertex(e * float(q[0]) * 0.016 + Vector3(0, 0, q[1]))
			var m := StandardMaterial3D.new()
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # uzakta gökte uçak izi gibi okunuyordu: yalnız yakından geçen okta
			m.distance_fade_min_distance = 26.0
			m.distance_fade_max_distance = 14.0
			m.vertex_color_use_as_albedo = true
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			st.set_material(m)
			_iz_ag = st.commit()
		var mi := MeshInstance3D.new()
		mi.mesh = _iz_ag
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(mi)
		n.set_meta("iz", mi)
	(n.get_meta("iz") as Node3D).visible = ucuyor


func _process(delta: float) -> void:
	_t += delta
	var k := 0
	for o: Variant in okcu:
		if not is_instance_valid(o):
			continue
		for a: Array in (o as Node).get("_arrows"):
			if k >= EN_COK - 6 or not is_instance_valid(a[0]):
				continue
			var n := a[0] as Node3D
			_iz_tak(n, (a[1] as Vector3).length() > 0.01)
			if not n.visible or not _suda(n.global_position) or (a[1] as Vector3).length() > 0.01:
				continue
			var e := n.global_basis.z.normalized()      # sapın yüzeyi deldiği yer
			if not n.has_meta("batti") and e.y < -0.05:      # yer gibi saplanmış, boyunun dörtte üçü havada duruyordu: demir ucu aşağı çeker, dikleşir ve yarısına dek batar
				n.set_meta("batti", true)
				var ya := Vector3(e.x, 0, e.z).normalized() * 0.52
				var ye := (ya + Vector3.DOWN * 0.854).normalized()
				var d0 := n.global_position - e * (n.global_position.y / e.y)
				var xx := Vector3.UP.cross(ye).normalized()
				n.global_transform = Transform3D(Basis(xx, ye.cross(xx), ye), d0 + ye * 0.16)
				n.set_meta("battigi", _t)
				_vurus.append([Vector3(d0.x, 0.02, d0.z), _t, 0.42])
				e = ye
			elif n.has_meta("batti") and _t - float(n.get_meta("battigi", _t)) > 0.12:      # demir uç aşağı çeker: dalıp gider, suya dikilmiş işaret levhası gibi durmaz; halkası yüzeyde kalır
				n.global_position.y -= delta * 1.1
				if n.global_position.y < -0.9:
					n.visible = false
				if n.global_position.y < -0.22:
					continue
			var d := n.global_position - e * (n.global_position.y / e.y if absf(e.y) > 0.15 else 0.0)
			_mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(1.35, 1, 1.35)), Vector3(d.x, 0.03, d.z)))
			_mm.set_instance_custom_data(k, Color(-1.0, 1.0, fposmod(n.global_position.x * 7.3, 1.0), 0))
			k += 1
	for i in range(_vurus.size() - 1, -1, -1):
		var v: Array = _vurus[i]
		var yas := (_t - float(v[1])) / 2.4
		if yas >= 1.0:
			_vurus.remove_at(i)
		elif k < EN_COK:
			_mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3(4.4, 1, 4.4) * (float(v[2]) if v.size() > 2 else 1.0)), Vector3(v[0].x, 0.06, v[0].z)))
			_mm.set_instance_custom_data(k, Color(yas, 1.0, 0.3, 0.68 if v.size() > 2 else 0.0))      # w: okun halkası taşınkinden zayıf
			k += 1
	_mm.visible_instance_count = k
