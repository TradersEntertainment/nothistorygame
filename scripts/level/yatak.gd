extends RefCounted
## Ordugâhta yere serilen yatak: enine çizgili, baklavalı dokuma kilim, uçlarında saçak, baş ucunda iki yerinden bağlı dürülmüş
## battaniye. Hazır "ordugah_kilim_yatak" modeli bir oda takımıydı; yere serilince kırmızı topaklar, devrik sehpa ve fener
## parçaları görünüyordu (kör oylama 3: "şekilsiz minderler"). GModel.koy o adı buraya yönlendirir.

const PALET := [
	[Color("7a2f26"), Color("c9b48a"), Color("34405a"), Color("a8762f")],
	[Color("5b4a34"), Color("d0bf9a"), Color("7a2f26"), Color("4c5a3c")],
	[Color("384a5e"), Color("cbb88f"), Color("8a4a2a"), Color("2c2a2a")],
]
static var _mats: Array = []


static func kur(parent: Node3D, pos: Vector3, yaw := 0.0, ayak := Vector2(0.85, 1.6)) -> Node3D:
	var g := Node3D.new()
	g.name = "Yatak"
	g.position = pos
	g.rotation_degrees.y = yaw
	g.set_meta("no_walk", true)
	parent.add_child(g)
	var en := minf(ayak.x, ayak.y)
	var boy := maxf(ayak.x, ayak.y)
	var don := Basis(Vector3.UP, PI * 0.5) if ayak.x > ayak.y else Basis.IDENTITY
	var tohum := absi(int(pos.x * 37.0) + int(pos.z * 91.0))
	var pal := tohum % PALET.size()
	var nz := FastNoiseLite.new()
	nz.seed = tohum % 997
	nz.frequency = 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 14
	const NZ := 26
	var yuz := func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * en
		var z := (v - 0.5) * boy
		var k := 1.0 + 0.035 * nz.get_noise_2d(v * 2.0, 3.0)
		var h := 0.012 + 0.016 * maxf(0.0, nz.get_noise_2d(x * 2.6, z * 1.9)) + 0.012 * maxf(0.0, nz.get_noise_2d(x * 1.2 + 9.0, z * 6.5))
		return don * Vector3(x * k + 0.02 * nz.get_noise_2d(v * 1.6, 11.0), h, z + 0.025 * nz.get_noise_2d(u * 1.8, 21.0))
	for j in NZ + 1:
		for i in NX + 1:
			var u := float(i) / NX
			var v := float(j) / NZ
			var p: Vector3 = yuz.call(u, v)
			if i == 0 or i == NX or j == 0 or j == NZ:
				p.y = 0.004
			st.set_color(Color.WHITE.darkened(0.16 * (0.5 + 0.5 * nz.get_noise_2d(u * 3.0, v * 5.0))))
			st.set_uv(Vector2(u, v * boy / 1.1))
			st.add_vertex(p)
	for j in NZ:
		for i in NX:
			var q := j * (NX + 1) + i
			for k: int in [q, q + 1, q + NX + 1, q + 1, q + NX + 2, q + NX + 1]:
				st.add_index(k)
	var n := (NX + 1) * (NZ + 1)
	# Saçak
	for uc in 2:
		for i in 30:
			var u := (i + 0.5) / 30.0
			var p: Vector3 = yuz.call(u, float(uc))
			p.y = 0.007
			var yon := don * Vector3(0.25 * nz.get_noise_2d(i * 0.9, uc * 5.0), 0, -1.0 if uc == 0 else 1.0).normalized()
			var yan := yon.cross(Vector3.UP) * en / 30.0 * 0.32
			var l := 0.05 + 0.02 * nz.get_noise_2d(i * 1.7, 3.0 + uc)
			for v: Vector3 in [p - yan, p + yan, p + yon * l]:
				st.set_color(Color(1, 1, 1))
				st.set_uv(Vector2(0.5, 0.02))
				st.add_vertex(v)
			for k in ([0, 1, 2, 0, 2, 1]):
				st.add_index(n + k)
			n += 3
	# Dürülmüş battaniye (baş ucunda, öbür dokumadan)
	var r := 0.098
	var w := en * 0.42
	var m := don * Vector3(0.0, r + 0.012, -boy * 0.5 + r + 0.05)
	var ex := don * Vector3.RIGHT
	var ez := don * Vector3.BACK
	const SG := 18
	for j in 9:
		var t := j / 8.0 * 2.0 - 1.0
		for i in SG + 1:
			var a := TAU * (i % SG) / SG
			var rr := r * (1.0 + 0.07 * nz.get_noise_2d(cos(a) * 2.0 + t * 3.0, sin(a) * 2.0)) * (1.0 - 0.13 * exp(-pow((absf(t) - 0.55) / 0.09, 2.0)))
			var p := m + ex * (t * w) + (Vector3.UP * sin(a) * 0.92 + ez * cos(a)) * rr
			st.set_color(Color(0.92, 0.88, 0.8).darkened(0.25 * (0.5 - 0.5 * sin(a))))
			st.set_uv(Vector2(0.06 + 0.1 * a / TAU, 0.5 + t * 0.6))
			st.add_vertex(p)
	for j in 8:
		for i in SG:
			var q := n + j * (SG + 1) + i
			for k: int in [q, q + 1, q + SG + 1, q + 1, q + SG + 2, q + SG + 1]:
				st.add_index(k)
	n += 9 * (SG + 1)
	for uc in 2:      # dürgünün ağzı: sarmal kat izleri
		var s := -1.0 if uc == 0 else 1.0
		for h in 6:
			for i in SG + 1:
				var a := TAU * (i % SG) / SG
				var rr := r * 0.985 * h / 5.0
				var ko := 0.5 + 0.5 * sin((h + float(i) / SG) * TAU * 0.5)
				st.set_color(Color(0.8, 0.74, 0.64).darkened(0.62 * ko))
				st.set_uv(Vector2(0.08, 0.5))
				st.add_vertex(m + ex * (s * (w + 0.004 - 0.02 * (1.0 - h / 5.0))) + (Vector3.UP * sin(a) * 0.92 + ez * cos(a)) * rr)
		for h in 5:
			for i in SG:
				var q := n + h * (SG + 1) + i
				var uclu := [q, q + 1, q + SG + 1, q + 1, q + SG + 2, q + SG + 1]
				if uc == 1:
					uclu.reverse()
				for k: int in uclu:
					st.add_index(k)
		n += 6 * (SG + 1)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "YatakBezi"
	mi.mesh = st.commit()
	mi.material_override = _mat(pal)
	mi.visibility_range_end = 80.0
	g.add_child(mi)
	for s: float in [-0.55, 0.55]:
		var hal: Array = []
		for j in 19:
			var a := TAU * j / 9.0
			hal.append(m + ex * (s * w + 0.012 * j / 18.0) + (Vector3.UP * sin(a) * 0.92 + ez * cos(a)) * (r * 0.92))
		var ip := MeshInstance3D.new()
		ip.mesh = Stage.rope_mesh(hal, 0.008, Color("a08256"))
		ip.material_override = Stage.rope_material()
		ip.visibility_range_end = 30.0
		g.add_child(ip)
	return g


## Kilim dokuması: enine renk kuşakları, kuşak içinde basamaklı baklava, kenarda düz şerit; atkı çizgisi kabartma verir
static func _mat(pal: int) -> StandardMaterial3D:
	if _mats.is_empty():
		_mats.resize(PALET.size())
	if _mats[pal] != null:
		return _mats[pal]
	const W := 96
	const H := 160
	var p: Array = PALET[pal]
	var im := Image.create(W, H, true, Image.FORMAT_RGB8)
	var yk := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var kus := [0, 14, 20, 44, 50, 66, 72, 100, 106, 120, 126, 150, 160]
	var ren := [0, 1, 2, 1, 0, 3, 0, 1, 2, 1, 0, 3]
	var rn := RandomNumberGenerator.new()
	rn.seed = 40 + pal
	for y in H:
		var k := 0
		while y >= int(kus[k + 1]):
			k += 1
		var a: Color = p[ren[k]]
		var b: Color = p[(int(ren[k]) + 1) % 4]
		var ort := (float(kus[k]) + float(kus[k + 1])) * 0.5
		var yari := (float(kus[k + 1]) - float(kus[k])) * 0.5
		var solma := rn.randf_range(0.88, 1.06)
		for x in W:
			var c := a
			if yari > 7.0:
				var bx := absf(fposmod(float(x), 24.0) - 12.0)
				var d := floorf(bx / 2.0) * 2.0 + floorf(absf(y - ort) / 2.0) * 2.0 * (12.0 / yari)
				if d < 5.0:
					c = p[3]
				elif d < 10.0:
					c = b
			if x < 5 or x >= W - 5:
				c = p[2] if x > 1 and x < W - 2 else p[1]
			c = c * solma * (0.86 + 0.14 * float((x + y) % 2)) * rn.randf_range(0.93, 1.05)
			im.set_pixel(x, y, Color(c.r, c.g, c.b).clamp())
			var h := 0.5 + 0.35 * (1.0 if (y / 2 + x / 3) % 2 == 0 else -1.0)
			yk.set_pixel(x, y, Color(h, h, h))
	im.generate_mipmaps()
	yk.bump_map_to_normal_map(1.2)
	yk.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.vertex_color_use_as_albedo = true
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(yk)
	m.normal_scale = 0.35
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_mats[pal] = m
	return m
