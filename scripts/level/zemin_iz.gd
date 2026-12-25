extends RefCounted
## TOPRAKTA YAŞAM İZİ: çarık, nal, kuş ve kedi izi, araba tekerleği, saman çöpü, taş, kırık testi, ip parçası, ezilmiş ot.
## Her tür tek çizim, çarpışmasız, gölge düşürmez. class_name YOK: preload ile.

const Ofis := preload("res://scripts/level/ofis.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const IZ := preload("res://scripts/level/zemin_iz.gdshader")

static var _mat := {}
static var _cop: ArrayMesh


## Sahnenin güneşi: ışığa doğru yön (yoksa tepeden eğik)
static func gunes(kok: Node) -> Vector3:
	for l in kok.find_children("*", "DirectionalLight3D", true, false):
		if (l as DirectionalLight3D).visible:
			return (l as DirectionalLight3D).global_transform.basis.z.normalized()
	return Vector3(0.45, 0.8, 0.35).normalized()


static func _iz_mat(serit: bool, g: Vector3) -> ShaderMaterial:
	var key := "%s%s" % [serit, g.snapped(Vector3.ONE * 0.05)]
	if not _mat.has(key):
		var m := ShaderMaterial.new()
		m.shader = IZ
		m.set_shader_parameter("serit", 1.0 if serit else 0.0)
		m.set_shader_parameter("zi_isik", g)
		m.set_shader_parameter("doku", Dressing.siva_doku())
		m.render_priority = -2
		_mat[key] = m
	return _mat[key]


## Bir yürüyüşün izleri l'ye eklenir: sol sağ sırayla, yola dönük. tur: 0 çarık, 1 nal, 2 kuş, 3 kedi
static func yuru(l: Array, yol: Array, tur: int, tohum: int, guc := 0.8) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var adim: float = [0.62, 0.42, 0.13, 0.16][tur]
	var ara: float = [0.10, 0.13, 0.028, 0.026][tur]
	var s := 1.0
	for i in yol.size() - 1:
		var a: Vector3 = yol[i]
		var b: Vector3 = yol[i + 1]
		var d := ((b - a) * Vector3(1, 0, 1)).normalized()
		var y := Vector3(-d.z, 0, d.x)
		var n := maxi(1, int(a.distance_to(b) / adim))
		for k in n:
			s = -s
			if rn.randf() < 0.1:
				continue      # sert yerde iz kalmamış
			var p := a.lerp(b, (k + rn.randf_range(0.3, 0.7)) / n) + y * (s * ara + rn.randf_range(-0.02, 0.02) * minf(1.0, adim * 2.0))
			l.append([p, atan2(d.x, d.z) + s * (0.12 if tur == 0 else 0.0) + rn.randf_range(-0.12, 0.12), tur, guc * rn.randf_range(0.55, 1.0)])


## l: [[yer, yön (rad), tür, güç], …]
static func izler(ata: Node3D, l: Array, g: Vector3, h := Callable()) -> MultiMeshInstance3D:
	var q := PlaneMesh.new()
	q.size = Vector2(0.36, 0.36)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = l.size()
	for i in l.size():
		var p: Vector3 = l[i][0]
		var y := (float(h.call(p.x, p.z)) if h.is_valid() else p.y) + 0.010 + 0.0004 * (i % 9)
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, float(l[i][1])), Vector3(p.x, y, p.z)))
		mm.set_instance_custom_data(i, Color(float(l[i][2]), float(l[i][3]), 0, 0))
	return _koy(ata, mm, _iz_mat(false, g), "Izler", 32.0)


static func _koy(ata: Node3D, mm: MultiMesh, m: Material, ad: String, uzak: float) -> MultiMeshInstance3D:
	var mi := MultiMeshInstance3D.new()
	mi.name = ad
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = uzak
	mi.set_meta("no_walk", true)
	mi.set_meta("is_golgesiz", true)
	ata.add_child(mi)
	return mi


## Araba izi: iki dar teker (ara 1,25 m), yer yer silik, uçlarda kaybolur
static func teker(ata: Node3D, yol: Array, g: Vector3, h := Callable(), ara := 1.25) -> MeshInstance3D:
	var eg := Curve3D.new()
	for i in yol.size():
		var t: Vector3 = ((yol[mini(i + 1, yol.size() - 1)] as Vector3) - (yol[maxi(i - 1, 0)] as Vector3)) * 0.17
		eg.add_point(yol[i], -t, t)
	var boy := eg.get_baked_length()
	var n := maxi(4, int(boy / 0.25))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-0.5, 0.5]:
		for i in n:
			var kose: Array = []
			for e: int in [0, 1]:
				var u := boy * (i + e) / n
				var p := eg.sample_baked(u)
				var d := ((eg.sample_baked(minf(u + 0.15, boy)) - eg.sample_baked(maxf(u - 0.15, 0.0))) * Vector3(1, 0, 1)).normalized()
				var y := Vector3(-d.z, 0, d.x)
				var a := smoothstep(0.0, 1.6, u) * smoothstep(0.0, 1.6, boy - u)
				for x: float in [-0.15, 0.15]:
					var w := p + y * (s * ara + x)
					w.y = (float(h.call(w.x, w.z)) if h.is_valid() else p.y) + 0.008
					kose.append([w, Vector2(0.0 if x < 0.0 else 1.0, u + s * 7.0), a])
			for k: int in [0, 1, 2, 1, 3, 2]:
				st.set_color(Color(1, 1, 1, kose[k][2]))
				st.set_uv(kose[k][1])
				st.set_normal(Vector3.UP)
				st.add_vertex(kose[k][0])
	var mi := MeshInstance3D.new()
	mi.name = "TekerIzi"
	mi.mesh = st.commit()
	mi.material_override = _iz_mat(true, g)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	mi.set_meta("is_golgesiz", true)
	ata.add_child(mi)
	return mi


## İnce, kıvrık tek sap (boyu 1, z boyunca)
static func _sap() -> ArrayMesh:
	if _cop:
		return _cop
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var q: Array = []
		for e: int in [0, 1]:
			var t := (i + e) / 4.0
			var w := 0.022 * (1.0 - 0.55 * t)
			var o := Vector3(0.05 * sin(t * 2.6), 0.10 * sin(t * PI) * (1.0 - 0.3 * t), t - 0.5)
			q.append([o + Vector3(-w, 0, 0), Vector3(-0.5, 0.86, 0)])
			q.append([o + Vector3(w, 0, 0), Vector3(0.5, 0.86, 0)])
		for k: int in [0, 1, 2, 1, 3, 2]:
			st.set_normal(q[k][1])
			st.add_vertex(q[k][0])
	_cop = st.commit()
	return _cop


static func _sap_mat() -> StandardMaterial3D:
	if not _mat.has("sap"):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.roughness = 0.9
		m.metallic_specular = 0.2
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat["sap"] = m
	return _mat["sap"]


## Dökülmüş saman. kume: [[merkez, yarıçap, adet], …]; isinsal: saplar merkezden dışa yatar (ezilmiş ot)
static func saman(ata: Node3D, kume: Array, tohum: int, renk0 := Color("b08f52"), renk1 := Color("d8bf84"), boy := Vector2(0.05, 0.15),
		h := Callable(), isinsal := false, ic := 0.0) -> MultiMeshInstance3D:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var xs: Array = []
	for k: Array in kume:
		for i in int(k[2]):
			var a := rn.randf() * TAU
			var r: float = lerpf(ic, 1.0, pow(rn.randf(), 0.8)) * float(k[1])
			var p: Vector3 = (k[0] as Vector3) + Vector3(cos(a), 0, sin(a)) * r
			p.y = (float(h.call(p.x, p.z)) if h.is_valid() else p.y) + rn.randf_range(0.002, 0.012)
			var yaw := (atan2(cos(a), sin(a)) + rn.randf_range(-0.55, 0.55)) if isinsal else rn.randf() * TAU
			var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rn.randf_range(-0.10, 0.06) - (0.10 if isinsal else 0.0)) * Basis(Vector3.BACK, rn.randf_range(-0.5, 0.5))
			var u := rn.randf_range(boy.x, boy.y)
			xs.append([Transform3D(b * Basis.from_scale(Vector3(u * rn.randf_range(0.7, 1.3), u, u)), p), renk0.lerp(renk1, rn.randf()).darkened(rn.randf() * 0.18)])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = _sap()
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i][0])
		mm.set_instance_color(i, xs[i][1])
	return _koy(ata, mm, _sap_mat(), "Saplar", 26.0)


## Yarı gömülü irili ufaklı taş. kume: [[merkez, yarıçap, adet, en küçük, en büyük], …]
static func tas(ata: Node3D, kume: Array, tohum: int, h := Callable()) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var yer: Array = []
	for k: Array in kume:
		for i in int(k[2]):
			var a := rn.randf() * TAU
			var r := sqrt(rn.randf()) * float(k[1])
			var p: Vector3 = (k[0] as Vector3) + Vector3(cos(a), 0, sin(a)) * r
			var s := lerpf(float(k[3]), float(k[4]), pow(rn.randf(), 2.4))
			p.y = (float(h.call(p.x, p.z)) if h.is_valid() else p.y) - s * 0.22
			yer.append([p, s, false])
	Moloz.serp(ata, yer, rn, "Tas_Iz")


## Küçük çöp: kırılmış testi, ip parçası, düşmüş nal, kemirilmiş kemik
static func dokuntu(ata: Node3D, p: Vector3, tohum: int) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var o := Ofis.new()
	var kil := Color("a8623c")
	for i in 8:      # testi kırıkları: hafif bombeli, kenarı kalın parçalar
		var a := rn.randf() * TAU
		var r := 0.05 + 0.30 * rn.randf()
		var s := rn.randf_range(0.035, 0.085)
		var b := Basis(Vector3.UP, rn.randf() * TAU) * Basis(Vector3.RIGHT, rn.randf_range(-0.35, 0.35)) * Basis.from_scale(Vector3(1.0, 1.0, rn.randf_range(0.55, 0.9)))
		o.torna(Transform3D(b, p + Vector3(cos(a) * r, 0.004, sin(a) * r)), [[s, 0.0], [s * 0.96, 0.007], [s * 0.6, 0.007 + s * 0.16], [0.001, 0.007 + s * 0.24]],
			kil.darkened(rn.randf() * 0.3), rn.randi_range(4, 6))
	var ip := p + Vector3(0.55, 0.008, 0.28)      # ucu saçaklı kendir ip
	var on := ip
	for i in 15:
		var t := (i + 1) / 15.0
		var y := ip + Vector3(0.34 * t, 0.0, 0.10 * sin(t * 7.0) + 0.05 * sin(t * 15.0))
		o.boru(on, y, 0.0068, Color("a78f63").darkened(0.16 * (i % 2)), "mat", 6)
		on = y
	for i in 5:
		o.boru(on, on + Vector3(0.03 + 0.012 * rn.randf(), 0.0, (i - 2) * 0.008), 0.0018, Color("b8a274"), "mat", 4)
	var nl := p + Vector3(-0.62, 0.006, 0.40)      # paslı nal
	for i in 11:
		var a0 := -0.35 + (PI + 0.7) * i / 11.0
		var a1 := -0.35 + (PI + 0.7) * (i + 1) / 11.0
		o.boru(nl + Vector3(cos(a0) * 0.055, 0, sin(a0) * 0.062), nl + Vector3(cos(a1) * 0.055, 0, sin(a1) * 0.062), 0.0085, Color("5e4436"), "mat", 6)
	var km := p + Vector3(0.18, 0.012, -0.55)      # kemik
	o.boru(km, km + Vector3(0.13, 0.002, 0.05), 0.0085, Color("d9cdb0"), "mat", 8)
	for u: float in [0.0, 1.0]:
		for e: float in [-1.0, 1.0]:
			o.torna(Transform3D(Basis.IDENTITY, km + Vector3(0.13, 0.0, 0.05) * u + Vector3(-0.006, -0.011, 0.012) * Vector3(e, 1, e)), [[0.001, 0.0], [0.011, 0.006], [0.012, 0.014], [0.001, 0.022]], Color("d3c6a8"), 8)
	o.kur(ata)


## Bir şey yere oturunca çevresine itilmiş toprak: ortası boş, kesekli alçak sırt. ic: boşluğun yarı eni ve yarı derinliği
static func itilmis(ata: Node3D, p: Vector3, ic: Vector2, en: float, boy: float, renk: Color, tohum := 3) -> MeshInstance3D:
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 2.4
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 96
	var M := 9
	for i in N + 1:
		var a := TAU * (i % N) / N
		var u := Vector2(cos(a), sin(a))
		var k := 1.0 / maxf(absf(u.x) / ic.x, absf(u.y) / ic.y)      # dikdörtgen eşiğin kenarı
		var taban := u * minf(k, ic.length() * 0.96)
		var yer := 0.55 + 0.45 * nz.get_noise_2d(u.x * 0.9 + 7.0, u.y * 0.9) + 0.25 * nz.get_noise_2d(u.x * 3.0, u.y * 3.0 + 9.0)
		var e := en * clampf(0.55 + yer * 0.75, 0.35, 1.3)
		for j in M + 1:
			var t := float(j) / M
			var q := taban + u * e * t
			var sekil := pow(sin(PI * pow(t, 0.62)), 1.25)
			var kes := absf(nz.get_noise_2d(q.x * 3.1, q.y * 3.1)) * 0.75 + nz.get_noise_2d(q.x * 8.0 + 30.0, q.y * 8.0) * 0.35
			var y := boy * clampf(yer, 0.15, 1.2) * sekil * (0.65 + kes) - 0.012 * smoothstep(0.86, 1.0, t)
			st.add_vertex(Vector3(q.x, y, q.y))
	for i in N:
		for j in M:
			var a := i * (M + 1) + j
			var b := a + M + 1
			for v: int in [a, a + 1, b, a + 1, b + 1, b]:
				st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "ItilmisToprak"
	mi.mesh = st.commit()
	mi.material_override = Moloz.toprak_mat(renk)
	mi.position = p
	mi.set_meta("no_walk", true)
	mi.set_meta("is_golgesiz", true)
	ata.add_child(mi)
	return mi
