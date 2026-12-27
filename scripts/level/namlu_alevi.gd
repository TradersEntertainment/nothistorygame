extends RefCounted
## Namlu ağzı ve falya tavası alevi: düzensiz dilli kısa alev (yıldız) + namlu boyunca uzayan huzme + kıvılcım.
## 27 Aralık: tüfek ateşlenince düz beyaz bir küre çıkıyordu; ordaki "alev" bir top gibi görünüyordu.
## Ortak parça: her çağda her barutlu silah kullanabilir (tüfek, tabanca, 1815). Renk ağın köşelerinde, doku yok.
##   const Alev := preload("res://scripts/level/namlu_alevi.gd")
##   Alev.namlu(dünya, ağız_yeri, ileri)          # boy: huzmenin metresi
##   Alev.tava(silah, tavanın_yerel_yeri)         # ağızotu parlaması
##   var k := Alev.kor(silah, fitil_ucu)          # için için yanan fitil ucu; Alev.kor_guc(k, 2.0) parlatır

const OZ := Color(1.0, 0.97, 0.82, 1.0)
const SARI := Color(1.0, 0.8, 0.34, 0.95)
const TURUNCU := Color(1.0, 0.46, 0.1, 0.55)
const UC := Color(0.9, 0.2, 0.04, 0.0)
const Flame := preload("res://scripts/level/flame.gd")
const TUR := 4            # hazır biçim sayısı: art arda iki atış aynı görünmez

static var _yildiz: Array[ArrayMesh] = []
static var _huzme: Array[ArrayMesh] = []
static var _mat: StandardMaterial3D
static var _sira := 0
static var _kor: SphereMesh


static func namlu(dunya: Node3D, yer: Vector3, ileri: Vector3, boy := 0.55, sure := 0.085) -> void:
	if dunya == null or not dunya.is_inside_tree():
		return
	_kur()
	ileri = ileri.normalized()
	var kok := Node3D.new()
	kok.set_meta("no_audit", true)
	dunya.add_child(kok)
	var yan := ileri.cross(Vector3.UP)
	yan = yan.normalized() if yan.length() > 0.05 else Vector3.RIGHT
	kok.global_transform = Transform3D(Basis(yan, yan.cross(ileri).normalized(), -ileri), yer)
	var h := _parca(kok, _huzme[_sira % TUR], Basis(Vector3.BACK, randf() * TAU))
	h.scale = Vector3.ONE * boy
	# Yıldız namlunun ağzında, bakana döner: arkadan bakan oyuncu huzmeyi değil bunu görür
	var goz := dunya.get_viewport().get_camera_3d()
	var bak: Vector3 = (goz.global_position - yer).normalized() if goz else -ileri
	var y := _parca(kok, _yildiz[_sira % TUR], Basis.IDENTITY)
	y.global_transform = Transform3D(_bakan(bak).rotated(bak, randf() * TAU), yer + ileri * boy * 0.16)
	y.scale = Vector3.ONE * boy * 0.5
	_sira += 1
	_son(kok, sure)
	Vfx._burst(dunya, yer + ileri * 0.05, 14, Vfx.koz(0.009, Color("ffb050"), 1.0), Vfx._grad([Color("ffc860"), Color("ff8a2a"), Color(1, 0.3, 0.05, 0.0)]),
		0.35, Vector2(4.0, 11.0), 22.0, Vector3(0, -5.0, 0), Vector2(0.5, 1.2), ileri)


## Falya tavası: ağızotu yana ve yukarı parlar, ince bir duman bırakır (yer: silahın kendi uzayında)
static func tava(silah: Node3D, yer: Vector3, boy := 0.075, sure := 0.13) -> void:
	if silah == null or not silah.is_inside_tree():
		return
	_kur()
	var kok := Node3D.new()
	kok.set_meta("no_audit", true)
	silah.add_child(kok)
	kok.position = yer
	var goz := silah.get_viewport().get_camera_3d()
	var bak: Vector3 = (goz.global_position - kok.global_position).normalized() if goz else Vector3.BACK
	var y := _parca(kok, _yildiz[_sira % TUR], Basis.IDENTITY)
	y.global_transform = Transform3D(_bakan(bak).rotated(bak, randf() * TAU), kok.global_position)
	y.scale = Vector3.ONE * boy
	var h := _parca(kok, _huzme[(_sira + 1) % TUR], Basis(Vector3.RIGHT, PI * 0.5))      # yukarı fışkıran dil
	h.scale = Vector3(1.3, 1.6, 1.3) * boy
	_sira += 1
	_son(kok, sure)
	Vfx._burst(silah, silah.global_transform * yer, 7, Vfx.koz(0.003, Color("ffb050"), 1.0), Vfx._grad([Color("ffc860"), Color("ff8a2a"), Color(1, 0.3, 0.05, 0.0)]),
		0.3, Vector2(0.5, 1.6), 60.0, Vector3(0, -2.0, 0), Vector2(0.5, 1.2), Vector3.UP)


static func _bakan(n: Vector3) -> Basis:
	var x := Vector3.UP.cross(n)
	x = x.normalized() if x.length() > 0.05 else Vector3.RIGHT
	return Basis(x, n.cross(x).normalized(), n)


static func _parca(kok: Node3D, ag: Mesh, b: Basis) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = ag
	mi.material_override = _mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.basis = b
	kok.add_child(mi)
	return mi


## Bir anda açılır, uçlarından kısalıp söner
static func _son(kok: Node3D, sure: float) -> void:
	var tw := kok.create_tween()
	for c: Node3D in kok.get_children():
		var s := c.scale
		c.scale = s * 0.55
		tw.parallel().tween_property(c, "scale", s, sure * 0.3).set_ease(Tween.EASE_OUT)
	tw.tween_interval(sure * 0.2)
	for i in kok.get_child_count():
		var c := kok.get_child(i) as Node3D
		var t := tw.tween_property(c, "scale", c.scale / 0.55 * 0.18, sure * 0.5) if i == 0 else tw.parallel().tween_property(c, "scale", c.scale / 0.55 * 0.18, sure * 0.5)
		t.set_ease(Tween.EASE_IN)
	tw.tween_callback(kok.queue_free)


static func _kur() -> void:
	if _mat != null:
		return
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat.vertex_color_use_as_albedo = true
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat.disable_fog = true
	var r := RandomNumberGenerator.new()
	for k in TUR:
		r.seed = 91 + k * 17
		_yildiz.append(_yildiz_ag(r))
		_huzme.append(_huzme_ag(r))


## XY düzleminde, yarıçapı 1: gelişigüzel yönlere fışkıran, boyu ve eni birbirine benzemeyen alev dilleri (çiçek gibi düzgün değil)
static func _yildiz_ag(r: RandomNumberGenerator) -> ArrayMesh:
	const N := 84
	const H := [0.16, 0.38, 0.6, 0.8, 1.0]
	var dil: Array[Vector3] = []             # x: yön, y: boy, z: en (radyan)
	for i in r.randi_range(9, 12):
		dil.append(Vector3(r.randf() * TAU, 0.16 + 0.62 * pow(r.randf(), 1.7), r.randf_range(0.07, 0.2)))
	dil.append(Vector3(r.randf() * TAU, 0.8, 0.13))
	var R := PackedFloat32Array()
	for i in N:
		var a := float(i) / N * TAU
		var b := 0.0
		for d in dil:
			var f := angle_difference(a, d.x) / d.z
			b = maxf(b, d.y * exp(-f * f)) + 0.12 * d.y * exp(-f * f)
		R.append(minf(0.2 + b, 1.0))
	var V := PackedVector3Array([Vector3.ZERO]); var C := PackedColorArray([OZ]); var I := PackedInt32Array()
	for h in H.size():
		for i in N:
			var a := float(i) / N * TAU
			V.append(Vector3(cos(a), sin(a), 0) * R[i] * float(H[h]))
			C.append([OZ, OZ.lerp(SARI, 0.5), SARI, TURUNCU, UC][h])
	for i in N:
		var j := (i + 1) % N
		I.append_array([0, 1 + i, 1 + j])
		for h in H.size() - 1:
			var a0 := 1 + h * N + i; var b0 := 1 + h * N + j
			I.append_array([a0, a0 + N, b0, b0, a0 + N, b0 + N])
	return _ag(V, C, I)


## -Z boyunca, boyu 1: ağızda dar, ortada geniş, ucunda çatallanan alev (üç düzlem iç içe)
static func _huzme_ag(r: RandomNumberGenerator) -> ArrayMesh:
	var V := PackedVector3Array(); var C := PackedColorArray(); var I := PackedInt32Array()
	const S := 12
	for p in 3:
		var yon := Vector3(cos(PI * p / 3.0), sin(PI * p / 3.0), 0)
		var uz := r.randf_range(0.78, 1.0); var egri := r.randf_range(-0.05, 0.05)
		var on := V.size()
		for i in S + 1:
			var s := float(i) / S
			var w := (0.045 + 0.2 * pow(sin(PI * pow(s, 0.6)), 0.8)) * r.randf_range(0.6, 1.25) * (1.0 - s * s * 0.5)
			var orta := yon * egri * s * s + Vector3(0, 0, -s * uz)
			var oc := OZ.lerp(SARI, smoothstep(0.2, 0.55, s)).lerp(UC, smoothstep(0.55, 1.0, s))
			var kc := SARI.lerp(TURUNCU, smoothstep(0.1, 0.5, s)).lerp(UC, smoothstep(0.5, 0.95, s))
			for k: Array in [[-1.0, UC], [-0.45, kc], [0.0, oc], [0.45, kc], [1.0, UC]]:
				V.append(orta + yon * w * float(k[0])); C.append(k[1])
		for i in S:
			for k in 4:
				var a := on + i * 5 + k
				I.append_array([a, a + 5, a + 1, a + 1, a + 5, a + 6])
	return _ag(V, C, I)


static func _ag(V: PackedVector3Array, C: PackedColorArray, I: PackedInt32Array) -> ArrayMesh:
	var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V; a[Mesh.ARRAY_COLOR] = C; a[Mesh.ARRAY_INDEX] = I
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Fitil koru: için için yanan ip ucunun kızıl noktası ve küçük halesi (sarı top ya da mum alevi değil). r: korun
## yarıçapı (m). Döner: kök düğüm; kor_guc(kök, g) parlatır (0: sönük, 1: dinlenme, 2: üflenmiş, 6: uzaktan görünen uyarı)
static func kor(host: Node3D, yer: Vector3, r := 0.0045) -> Node3D:
	var k := Node3D.new()
	k.name = "Kor"
	host.add_child(k)
	k.position = yer
	var t := MeshInstance3D.new()
	t.mesh = _kor_ag()
	t.scale = Vector3(1.0, 1.0, 1.5) * r
	t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	k.add_child(t)
	var h := Flame.glow(k, Vector3.ZERO, r * 11.0, 0.55, Color("ff8a3c"), Color("ff3c0c"))
	h.name = "Hale"
	k.set_meta("r", r)
	return k


static func kor_guc(k: Node3D, g: float) -> void:
	var h := k.get_node_or_null("Hale") as Node3D
	if h:
		h.scale = Vector3.ONE * float(k.get_meta("r", 0.0045)) * (5.0 + 6.0 * maxf(g, 0.0))


static func _kor_ag() -> SphereMesh:
	if _kor == null:
		_kor = SphereMesh.new()
		_kor.radius = 1.0
		_kor.height = 2.0
		_kor.radial_segments = 10
		_kor.rings = 5
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1.0, 0.36, 0.1)
		_kor.material = m
	return _kor
