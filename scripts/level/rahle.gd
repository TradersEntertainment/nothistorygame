extends RefCounted
## Rahle ve üstünde açık kitap: birbirine geçme iki ceviz kanat (alttan ayak kemeri oyulmuş, yüzünde açık renk kakma), V'nin içinde
## deri ciltli yazma. Hazır "otag_ici_rahle" modelinin altı yırtık, saçaklı bir ağdı. Okuyan −z yanında oturur.
## GModel.koy o adı buraya yönlendirir. boy: rahlenin yüksekliği (m).

static var _sayfa: StandardMaterial3D


static func kur(parent: Node3D, pos: Vector3, yaw := 0.0, boy := 0.35) -> Node3D:
	var g := Node3D.new()
	g.name = "Rahle"
	g.position = pos
	g.rotation_degrees.y = yaw
	parent.add_child(g)
	var h := boy
	var pv := Vector2(0.0, 0.40 * h)              # kanatların geçtiği yer (x, y)
	var der := 0.36 * h                             # derinliğin yarısı (z)
	var kal := 0.034 * h + 0.004
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for s: float in [-1.0, 1.0]:
		var ust := Vector2(s * 0.62 * h, h)
		var alt := Vector2(-s * 0.42 * h, 0.0)
		var yon := (ust - alt).normalized()
		var L := alt.distance_to(ust)
		var nrm := Vector2(-yon.y, yon.x) * s        # kanadın iç (kitap) yüzü
		# Kanadın kendi düzlemi: (z, boyuna). Altta sivri kemer iki ayak bırakır, tepesi hafif dalgalı
		var pol := PackedVector2Array()
		pol.append(Vector2(-der, 0.0))
		pol.append(Vector2(-der * 0.66, 0.0))
		for i in 9:
			var t := i / 8.0
			var k := absf(t * 2.0 - 1.0)
			pol.append(Vector2(lerpf(-der * 0.6, der * 0.6, t), L * (0.05 + 0.19 * (1.0 - pow(k, 1.7)))))
		pol.append(Vector2(der * 0.66, 0.0))
		pol.append(Vector2(der, 0.0))
		pol.append(Vector2(der, L * 0.95))
		for i in 9:
			var t := i / 8.0
			pol.append(Vector2(lerpf(der * 0.96, -der * 0.96, t), L * (0.965 + 0.035 * sin(t * PI) + 0.012 * absf(sin(t * TAU)))))
		pol.append(Vector2(-der, L * 0.95))
		var yer := func(q: Vector2, off: float) -> Vector3:
			var p := alt + yon * q.y + nrm * off
			return Vector3(p.x, p.y, q.x)
		var ix := Geometry2D.triangulate_polygon(pol)
		for yz: float in [0.5, -0.5]:
			var nn := Vector3(nrm.x, nrm.y, 0.0) * signf(yz)
			for i in ix.size():
				var q: Vector2 = pol[ix[i]]
				st.set_color(Color("6b4426").lightened(0.07 * q.y / L) if yz > 0.0 else Color("5f3c22"))
				st.set_uv(Vector2(q.x / 0.22 + 0.3 * s, q.y / 1.1))
				st.set_normal(nn)
				st.add_vertex(yer.call(q, kal * yz))
			# Kakma: kenar çerçevesi ve ortada baklava (kemik ve pirinç rengi ince şerit)
			var c := Vector2(0.0, L * 0.66)
			var bk: Array = [c + Vector2(0, L * 0.13), c + Vector2(der * 0.42, 0), c - Vector2(0, L * 0.13), c - Vector2(der * 0.42, 0)]
			var cr: Array = [Vector2(-der * 0.88, L * 0.34), Vector2(der * 0.88, L * 0.34), Vector2(der * 0.88, L * 0.9), Vector2(-der * 0.88, L * 0.9)]
			for sek: Array in [[bk, 0.010 * h + 0.0012, Color("d9c79a")], [cr, 0.009 * h + 0.001, Color("b8924e")]]:
				for e in 4:
					var a: Vector2 = sek[0][e]
					var b: Vector2 = sek[0][(e + 1) % 4]
					var w: Vector2 = (b - a).normalized().orthogonal() * float(sek[1])
					var u := (b - a).normalized() * float(sek[1])
					for q: Vector2 in [a - w - u, b - w + u, b + w + u, a - w - u, b + w + u, a + w - u]:
						st.set_color(sek[2])
						st.set_uv(Vector2(0.5, 0.5))
						st.set_normal(nn)
						st.add_vertex(yer.call(q, kal * yz + 0.0012 * signf(yz)))
		for i in pol.size():      # kalınlık
			var a: Vector2 = pol[i]
			var b: Vector2 = pol[(i + 1) % pol.size()]
			var d2 := (b - a).normalized()
			var nk := Vector3(yon.x * -d2.x, yon.y * -d2.x, d2.y)
			for q: Array in [[a, 0.5], [b, 0.5], [b, -0.5], [a, 0.5], [b, -0.5], [a, -0.5]]:
				st.set_color(Color("553420"))
				st.set_uv(Vector2((q[0] as Vector2).x / 0.22, (q[0] as Vector2).y / 1.1))
				st.set_normal(nk)
				st.add_vertex(yer.call(q[0], kal * float(q[1])))
	var mi := MeshInstance3D.new()
	mi.name = "RahleAgac"
	mi.mesh = _yonlu(st)
	var m := (preload("res://scripts/level/mutfak.gd").damar_mat() as StandardMaterial3D).duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	g.add_child(mi)
	_kitap(g, pv, h, der * 0.86, kal)
	return g


## Üçgenlerin dönüş yönü verilen normale uydurulur (iki yüzlü malzemede ters dönen yüzün ışığı da ters oluyor)
static func _yonlu(st: SurfaceTool) -> ArrayMesh:
	var a := st.commit_to_arrays()
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix := PackedInt32Array()
	ix.resize(v.size())
	for t in range(0, v.size(), 3):
		var ters := (v[t + 2] - v[t]).cross(v[t + 1] - v[t]).dot(n[t]) < 0.0
		ix[t] = t
		ix[t + 1] = t + (2 if ters else 1)
		ix[t + 2] = t + (1 if ters else 2)
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


## Açık yazma: her yarısı kanada yatar, sırta yakın kabarır; altında deri cilt, yan yüzünde yaprak çizgileri
static func _kitap(g: Node3D, pv: Vector2, h: float, dz: float, kal: float) -> void:
	var st := SurfaceTool.new()
	var ci := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ci.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 12
	for s: float in [-1.0, 1.0]:
		var ust := Vector2(s * 0.62 * h, h)
		var alt := Vector2(-s * 0.42 * h, 0.0)
		var yon := (ust - alt).normalized()
		var nr := Vector2(-yon.y, yon.x) * s
		var bas := pv + yon * (0.05 * h) + nr * (kal * 0.6)
		var W := (ust - pv).length() * 0.86
		var kes: Array = []      # [alt kenar, üst yüz]
		for i in N + 1:
			var t := float(i) / N
			var kabar := 0.085 * h * (1.0 - 0.5 * t) * smoothstep(-0.05, 0.22, t) + 0.018 * h * sin(t * PI)
			kes.append([bas + yon * (W * t) + nr * 0.004, bas + yon * (W * t) + nr * (0.006 + kabar)])
		for i in N:
			var a: Vector2 = kes[i][1]
			var b: Vector2 = kes[i + 1][1]
			var d := (b - a).normalized()
			var nn := Vector3(-d.y * s, d.x * s, 0.0)
			var ua := 0.5 + s * 0.5 * i / N
			var ub := 0.5 + s * 0.5 * (i + 1) / N
			for q: Array in [[a, -dz, ua, 1.0], [b, -dz, ub, 1.0], [b, dz, ub, 0.0], [a, -dz, ua, 1.0], [b, dz, ub, 0.0], [a, dz, ua, 0.0]]:
				var p: Vector2 = q[0]
				st.set_color(Color.WHITE.darkened(0.3 * smoothstep(0.2, 0.0, float(i) / N)))
				st.set_uv(Vector2(1.0 - float(q[2]), float(q[3])))      # okuyana (−z) göre düz
				st.set_normal(nn)
				st.add_vertex(Vector3(p.x, p.y, q[1]))
			for ys: float in [-1.0, 1.0]:      # yaprakların kesiği
				var a0: Vector2 = kes[i][0]
				var b0: Vector2 = kes[i + 1][0]
				for q: Array in [[a0, 0.72], [b0, 0.72], [b, 0.92], [a0, 0.72], [b, 0.92], [a, 0.92]]:
					ci.set_color(Color("cbb98f") * float(q[1]))
					ci.set_normal(Vector3(0, 0, ys))
					ci.add_vertex(Vector3((q[0] as Vector2).x, (q[0] as Vector2).y, ys * dz))
		var s0: Vector2 = kes[N][0]
		var s1: Vector2 = kes[N][1]
		for q: Array in [[s0, -dz], [s0, dz], [s1, dz], [s0, -dz], [s1, dz], [s1, -dz]]:
			ci.set_color(Color("c2ae82"))
			ci.set_normal(Vector3(yon.x, yon.y, 0))
			ci.add_vertex(Vector3((q[0] as Vector2).x, (q[0] as Vector2).y, q[1]))
		# Cilt: yapraklardan az taşan deri
		var c0 := bas - yon * 0.05 * h
		var c1 := bas + yon * (W + 0.025 * h)
		for kt: Array in [[0.0025, 1.0], [0.0005, -1.0]]:
			for q: Array in [[c0, -1.05], [c1, -1.05], [c1, 1.05], [c0, -1.05], [c1, 1.05], [c0, 1.05]]:
				var p: Vector2 = (q[0] as Vector2) + nr * float(kt[0])
				ci.set_color(Color("5c1f1a"))
				ci.set_normal(Vector3(nr.x, nr.y, 0) * float(kt[1]))
				ci.add_vertex(Vector3(p.x, p.y, float(q[1]) * dz))
	var sf := MeshInstance3D.new()
	sf.name = "Sayfalar"
	sf.mesh = _yonlu(st)
	sf.material_override = _sayfa_mat()
	g.add_child(sf)
	var cm := MeshInstance3D.new()
	cm.name = "Cilt"
	cm.mesh = _yonlu(ci)
	cm.material_override = preload("res://scripts/level/kutuk.gd")._uc_mat()
	g.add_child(cm)


## İki sayfa: cetvelli satırlar, sağdan sola akan yazı kümeleri, kırmızı başlık, sırma çerçeve
static func _sayfa_mat() -> StandardMaterial3D:
	if _sayfa != null:
		return _sayfa
	const W := 256
	const H := 192
	var im := Image.create(W, H, true, Image.FORMAT_RGB8)
	var nz := FastNoiseLite.new()
	nz.seed = 9
	nz.frequency = 0.03
	for y in H:
		for x in W:
			im.set_pixel(x, y, Color("eadfc0").lerp(Color("cfbd92"), clampf(0.4 + nz.get_noise_2d(x, y) * 0.8, 0.0, 1.0)))
	var rn := RandomNumberGenerator.new()
	rn.seed = 1453
	for s in 2:
		var x0 := 18 + s * 128
		var x1 := x0 + 92
		for x in range(x0 - 5, x1 + 6):
			for y: int in [18, 19, 173, 174]:
				im.set_pixel(x, y, Color("a8803a"))
		for y in range(18, 175):
			for x: int in [x0 - 5, x0 - 4, x1 + 4, x1 + 5]:
				im.set_pixel(x, y, Color("a8803a"))
		for r in 11:
			var y0 := 32 + r * 13
			var x := x1 - 2
			var kir := r == 0 and s == 1
			while x > x0 + 4:
				var u := mini(rn.randi_range(6, 17), x - x0 - 2)
				for i in u:      # bir kelime: taban çizgisi, dalgalı gövde, tek tük uzun elif, nokta
					var yy := y0 + int(roundf(1.4 * sin(i * 0.9 + x) + 0.6 * sin(i * 0.37)))
					for k in 2:
						im.set_pixel(x - i, yy + k, Color("8a1f1a") if kir else Color("2c2018"))
					if rn.randf() < 0.13:
						for k in 6:
							im.set_pixel(x - i, yy - k, Color("8a1f1a") if kir else Color("2c2018"))
					elif rn.randf() < 0.1:
						im.set_pixel(x - i, yy + 4, Color("3a2a1e"))
				x -= u + rn.randi_range(3, 5)
	im.generate_mipmaps()
	_sayfa = StandardMaterial3D.new()
	_sayfa.albedo_texture = ImageTexture.create_from_image(im)
	_sayfa.vertex_color_use_as_albedo = true
	_sayfa.roughness = 1.0
	_sayfa.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_sayfa.cull_mode = BaseMaterial3D.CULL_DISABLED
	_sayfa.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _sayfa
