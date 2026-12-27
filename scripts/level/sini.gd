extends RefCounted
## Sofra sinisi: dövme bakır, içi kalaylı. Hazır modelin dokusu ortadan ışınsal sünüyor, kenarı köşeli duruyordu (kör oylama 3).
## 144 köşeli torna; dövme izi düzlemsel dokudan, kazıma halkaları ve kenar bordürü köşe renginden. Üst yüzü y = 0,012.

static var _mat: StandardMaterial3D


static func kur(parent: Node3D, pos: Vector3, R := 0.57) -> MeshInstance3D:
	const SEG := 144
	# [yarıçap oranı, yükseklik m]
	var pr: Array = []
	for i in 30:
		var t := i / 29.0
		pr.append([0.86 * t, 0.012 + 0.0035 * pow(t, 3.0)])
	for q: Array in [[0.885, 0.0168], [0.905, 0.0205], [0.925, 0.0255], [0.945, 0.0315], [0.958, 0.0355], [0.968, 0.0372], [0.98, 0.0376], [0.99, 0.0366], [0.997, 0.034], [1.0, 0.030],
			[0.996, 0.0265], [0.984, 0.025], [0.968, 0.0235], [0.94, 0.0165], [0.91, 0.008], [0.87, 0.002], [0.8, 0.0], [0.0, 0.0]]:
		pr.append(q)
	var nz := FastNoiseLite.new()
	nz.seed = 31
	nz.frequency = 5.0
	var kalay := Color("a79f92")
	var bakir := Color("a8683f")
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in pr.size():
		var f: float = pr[j][0]
		for i in SEG + 1:
			var a := TAU * (i % SEG) / SEG
			var p := Vector3(cos(a) * f * R, pr[j][1], sin(a) * f * R)
			var g := nz.get_noise_2d(p.x, p.z)
			var g2 := nz.get_noise_2d(p.x * 3.1 + 7.0, p.z * 3.1)
			var c := kalay.lerp(Color("8b8274"), clampf(0.45 + g * 0.9, 0.0, 1.0))
			if j < 30:
				# Kalayı aşınmış yer bakıra döner; ortası çok ovulmuş
				c = c.lerp(bakir, clampf(smoothstep(0.18, 0.5, g2 + 0.25 * g) * 0.55 + 0.22 * smoothstep(0.3, 0.0, f), 0.0, 1.0))
			else:
				c = c.lerp(bakir, smoothstep(0.93, 0.985, f) * 0.85 if j < 40 else 0.95)
				if j >= 42:
					c = c.darkened(0.35)                                           # dışı isli
			st.set_color(c)
			st.set_uv(Vector2(p.x, p.z) / 0.34)
			st.add_vertex(p)
	for j in pr.size() - 1:
		for i in SEG:
			var q := j * (SEG + 1) + i
			for v: int in [q, q + SEG + 1, q + 1, q + 1, q + SEG + 1, q + SEG + 2]:
				st.add_index(v)
	_kazima(st, pr.size() * (SEG + 1), R)
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.name = "Sini"
	mi.mesh = st.commit()
	mi.material_override = malzeme()
	mi.position = pos
	parent.add_child(mi)
	return mi


## Kalemle açılmış bezek: göbekte on iki yapraklı gül, iki çift halka, aralarında badem kuşağı. İnce, içi kararmış çizgiler
static func _kazima(st: SurfaceTool, n: int, R: float) -> void:
	var cizgi: Array = []      # [noktalar (oran), en (m)]
	for f: Array in [[0.045, 0.0012], [0.235, 0.0016], [0.25, 0.0009], [0.655, 0.0009], [0.67, 0.0016], [0.765, 0.0016], [0.78, 0.0009]]:
		var h: Array = []
		for i in 97:
			var a := TAU * i / 96.0
			h.append(Vector2(cos(a), sin(a)) * float(f[0]))
		cizgi.append([h, f[1]])
	for i in 12:
		cizgi.append([_badem(TAU * i / 12.0, 0.05, 0.225, 0.042), 0.0011])
		cizgi.append([_badem(TAU * (i + 0.5) / 12.0, 0.13, 0.228, 0.02), 0.0009])
	for i in 36:
		cizgi.append([_badem(TAU * i / 36.0, 0.683, 0.752, 0.027), 0.001])
	for l: Array in cizgi:
		var p: Array = l[0]
		for i in p.size():
			var q: Vector2 = p[i]
			var d := ((p[mini(i + 1, p.size() - 1)] as Vector2) - (p[maxi(i - 1, 0)] as Vector2)).normalized()
			var y := 0.0126 + 0.0035 * pow(q.length() / 0.86, 3.0)
			for s: float in [-1.0, 1.0]:
				var v := q * R + Vector2(-d.y, d.x) * float(l[1]) * s
				st.set_color(Color("4d4236"))
				st.set_uv(v / 0.34)
				st.add_vertex(Vector3(v.x, y, v.y))
		for i in p.size() - 1:
			for k: int in [0, 2, 1, 1, 2, 3]:
				st.add_index(n + i * 2 + k)
		n += p.size() * 2


## Yarıçap boyunca uzanan sivri uçlu badem (a: açısı, r0…r1: iki ucu, w: yarı eni)
static func _badem(a: float, r0: float, r1: float, w: float) -> Array:
	var u := Vector2(cos(a), sin(a))
	var v := Vector2(-u.y, u.x)
	var o: Array = []
	for i in 19:
		var t := i / 9.0
		var s := 1.0 if t <= 1.0 else -1.0
		var k := t if t <= 1.0 else 2.0 - t
		o.append(u * lerpf(r0, r1, k) + v * s * w * pow(sin(PI * k), 0.8))
	return o


static func malzeme() -> StandardMaterial3D:
	if _mat != null:
		return _mat
	var nz := FastNoiseLite.new()
	nz.noise_type = FastNoiseLite.TYPE_CELLULAR
	nz.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	nz.fractal_type = FastNoiseLite.FRACTAL_NONE
	nz.frequency = 0.06
	nz.seed = 5
	var im := nz.get_seamless_image(256, 256)
	im.convert(Image.FORMAT_RGBA8)
	im.bump_map_to_normal_map(1.6)
	im.generate_mipmaps()
	_mat = StandardMaterial3D.new()
	_mat.vertex_color_use_as_albedo = true
	_mat.vertex_color_is_srgb = true
	_mat.normal_enabled = true
	_mat.normal_texture = ImageTexture.create_from_image(im)
	_mat.normal_scale = 0.45
	_mat.metallic = 0.35
	_mat.metallic_specular = 0.5
	_mat.roughness = 0.42
	_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _mat
