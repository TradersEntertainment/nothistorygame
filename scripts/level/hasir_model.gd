extends RefCounted
## Saz hasır: serili levha (hafif dalgalı, kenar şeritli, uçları püsküllü) ve dürülmüş rulo (sarmal uçlu).
## CEVRE3D=0 iken çağıran eski ilkeli kurar. preload ile kullanılır (class_name yok).

const OLCEK := 0.62      # bir doku karesi kaç metre
static var _m: StandardMaterial3D


static func mal() -> StandardMaterial3D:
	if _m == null:
		_m = StandardMaterial3D.new()
		_m.albedo_texture = load("res://assets/art/desen/hasir.webp")
		_m.normal_enabled = true
		_m.normal_texture = load("res://assets/art/desen/hasir_n.webp")
		_m.normal_scale = 0.9
		_m.roughness = 0.92
		_m.vertex_color_use_as_albedo = true
		_m.vertex_color_is_srgb = true
		_m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _m


## en: x boyu, boy: z boyu; merkez orijinde, y=0 zemin
static func serili(en: float, boy: float, tohum := 1) -> MeshInstance3D:
	var r := RandomNumberGenerator.new()
	r.seed = tohum * 131 + 7
	var f1 := r.randf() * TAU
	var f2 := r.randf() * TAU
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# kenar şeritleri kendi şeridinde bitsin: x ve z durakları
	var xs: Array = _durak(en, 0.10, 18)
	var zs: Array = _durak(boy, 0.10, 10)
	var y := func(x: float, z: float) -> float:
		var k := smoothstep(0.0, 0.16, minf(en * 0.5 - absf(x), boy * 0.5 - absf(z)))
		return 0.012 + k * 0.006 * (1.0 + sin(x * 4.1 + f1) * cos(z * 5.3 + f2)) + (1.0 - k) * 0.010 * maxf(0.0, sin(x * 2.3 + z * 1.7 + f2))
	for i in xs.size() - 1:
		for j in zs.size() - 1:
			var mx: float = (float(xs[i]) + float(xs[i + 1])) * 0.5
			var mz: float = (float(zs[j]) + float(zs[j + 1])) * 0.5
			var serit := en * 0.5 - absf(mx) < 0.10 or boy * 0.5 - absf(mz) < 0.10
			var c := Color("a4543a") if serit else Color.WHITE
			var q := [Vector2(xs[i], zs[j]), Vector2(xs[i + 1], zs[j]), Vector2(xs[i + 1], zs[j + 1]), Vector2(xs[i], zs[j + 1])]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var p: Vector2 = q[k]
				st.set_color(c)
				st.set_uv(p / OLCEK)
				st.add_vertex(Vector3(p.x, y.call(p.x, p.y), p.y))
	# kısa uçlarda püskül
	for s: float in [-1.0, 1.0]:
		var z := -boy * 0.5 + 0.01
		while z < boy * 0.5 - 0.01:
			var w := r.randf_range(0.007, 0.013)
			var l := r.randf_range(0.035, 0.07)
			var e := r.randf_range(-0.015, 0.015)
			var a := Vector3(s * en * 0.5, 0.013, z)
			var ton := Color("d8c896").darkened(r.randf_range(0.0, 0.3))
			for p: Vector3 in [a, a + Vector3(0, 0, w), a + Vector3(s * l, -0.008, e + w * 0.5)]:
				st.set_color(ton)
				st.set_uv(Vector2(p.x, p.z) / OLCEK)
				st.add_vertex(p)
			z += w + r.randf_range(0.002, 0.010)
	return _ag(st, "Hasir")


## Ekseni x boyunca; merkez orijinde
static func rulo(boy: float, rr: float, tohum := 1) -> MeshInstance3D:
	var r := RandomNumberGenerator.new()
	r.seed = tohum * 97 + 3
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tur := 5.0
	var n := 110
	var a0 := r.randf() * TAU
	var nokta := func(u: float) -> Vector2:      # sarmal: içten dışa, hafif basık
		var a := a0 + u * tur * TAU
		var q := lerpf(rr * 0.16, rr, u) * (1.0 + 0.02 * sin(a * 3.0))
		return Vector2(cos(a) * q, sin(a) * q * 0.94)
	var yol := 0.0
	for i in n:
		var p0: Vector2 = nokta.call(float(i) / n)
		var p1: Vector2 = nokta.call(float(i + 1) / n)
		var l := p0.distance_to(p1)
		for b: Array in [[-0.5, -0.41], [-0.41, 0.41], [0.41, 0.5]]:
			var c := (Color("a4543a") if absf(float(b[0]) + float(b[1])) > 0.5 else Color.WHITE).darkened(0.45 * (1.0 - smoothstep(0.55, 0.95, float(i) / n)))
			var x0: float = float(b[0]) * boy
			var x1: float = float(b[1]) * boy
			var v := [Vector3(x0, p0.x, p0.y), Vector3(x1, p0.x, p0.y), Vector3(x1, p1.x, p1.y), Vector3(x0, p1.x, p1.y)]
			var uv := [Vector2(x0, yol), Vector2(x1, yol), Vector2(x1, yol + l), Vector2(x0, yol + l)]
			for k: int in [0, 2, 1, 0, 3, 2]:
				st.set_color(c)
				st.set_uv((uv[k] as Vector2) / OLCEK)
				st.add_vertex(v[k])
		yol += l
	# bağ ipleri
	for s: float in [-0.28, 0.28]:
		for i in 20:
			var a := i * TAU / 20.0
			var b := (i + 1) * TAU / 20.0
			var q := rr * 1.03
			var v := [Vector3(s * boy - 0.007, cos(a) * q, sin(a) * q * 0.94), Vector3(s * boy + 0.007, cos(a) * q, sin(a) * q * 0.94), Vector3(s * boy + 0.007, cos(b) * q, sin(b) * q * 0.94), Vector3(s * boy - 0.007, cos(b) * q, sin(b) * q * 0.94)]
			for k: int in [0, 2, 1, 0, 3, 2]:
				st.set_color(Color("6a4a30"))
				st.set_uv(Vector2(0.1, 0.1))
				st.add_vertex(v[k])
	return _ag(st, "HasirRulo")


static func _ag(st: SurfaceTool, ad: String) -> MeshInstance3D:
	st.index()
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = st.commit()
	mi.material_override = mal()
	return mi


static func _durak(boy: float, kenar: float, n: int) -> Array:
	var r: Array = [-boy * 0.5, -boy * 0.5 + kenar]
	for i in range(1, n):
		r.append(lerpf(-boy * 0.5 + kenar, boy * 0.5 - kenar, float(i) / n))
	r.append(boy * 0.5 - kenar)
	r.append(boy * 0.5)
	return r
