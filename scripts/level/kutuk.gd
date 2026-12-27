extends RefCounted
## Oturma ve yarma kütüğü: boyu ne olursa olsun kabuğu sünmez (doku metreye göre döşenir), uçlarında yıl halkaları ve ışınsal
## çatlak görünür. Hazır kütük modeli uzatılınca kabuğu bulanık bir boru oluyordu (kör oylama 3).

static var _kabuk: StandardMaterial3D
static var _uc: StandardMaterial3D


## liste: [[a, b, r], …] uç noktaları ve yarıçap. Tek ağ, iki yüzey.
static func kur(parent: Node3D, liste: Array, tohum := 1) -> MeshInstance3D:
	var st := SurfaceTool.new()
	var su := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	su.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nz := FastNoiseLite.new()
	nz.frequency = 1.0
	const SEG := 22
	const HAL := 9
	var n := 0
	var m := 0
	for li in liste.size():
		nz.seed = tohum * 17 + li * 5
		var a: Vector3 = liste[li][0]
		var b: Vector3 = liste[li][1]
		var r: float = liste[li][2]
		var y := (b - a).normalized()
		var boy := a.distance_to(b)
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
		var z := x.cross(y)
		var sira := maxi(5, int(boy / 0.085))
		var budak := Vector2(nz.get_noise_1d(3.3) * PI, 0.35 + 0.3 * nz.get_noise_1d(7.7))
		var yari := func(t: float, ac: float) -> float:
			var p := Vector3(cos(ac) * 1.9, t * boy * 2.4, sin(ac) * 1.9)
			var f := 1.0 + 0.085 * nz.get_noise_3dv(p) + 0.05 * nz.get_noise_3dv(p * 2.7) + 0.035 * absf(nz.get_noise_2d(cos(ac) * 5.0 + sin(ac) * 3.0, t * boy * 1.1))
			var db := Vector2(wrapf(ac - budak.x, -PI, PI) * r, (t - budak.y) * boy).length()
			f += 0.16 * exp(-pow(db / 0.055, 2.0))                      # kesilmiş dal budağı
			return r * f * (1.0 + 0.06 * absf(t - 0.5))
		for j in sira + 1:
			var t := float(j) / sira
			for i in SEG + 1:
				var ac := TAU * (i % SEG) / SEG
				var R: float = yari.call(t, ac)
				var o := a + y * (t * boy) + (x * cos(ac) + z * sin(ac)) * R
				var g := 0.5 + 0.5 * nz.get_noise_3d(cos(ac) * 1.2, t * boy * 1.4 + 9.0, sin(ac) * 1.2)
				var c := Color(0.80, 0.70, 0.58).lerp(Color(1.0, 0.92, 0.80), g)
				if o.y < a.y and o.y < b.y and absf(y.y) < 0.5:                      # yere bakan yanı nemli ve koyu
					c = c.darkened(0.38 * clampf((minf(a.y, b.y) - o.y) / r, 0.0, 1.0))
				st.set_color(c)
				st.set_uv(Vector2(float(i) / SEG * maxf(1.0, roundf(TAU * r / 0.42)), t * boy / 0.62))
				st.add_vertex(o)
		for j in sira:
			for i in SEG:
				var q := n + j * (SEG + 1) + i
				for v: int in [q, q + 1, q + SEG + 1, q + 1, q + SEG + 2, q + SEG + 1]:
					st.add_index(v)
		n += (sira + 1) * (SEG + 1)
		for uc in 2:      # kesik yüz: halkalar
			var t := float(uc)
			var yo := y * (-1.0 if uc == 0 else 1.0)
			var mer := (a if uc == 0 else b) + yo * 0.004 + (x * nz.get_noise_1d(1.0 + uc) + z * nz.get_noise_1d(5.0 + uc)) * r * 0.3
			var hc := HAL * 2
			for h in hc + 1:
				var k := float(h) / hc
				for i in SEG + 1:
					var ac := TAU * (i % SEG) / SEG
					var ke := a + y * (t * boy) + (x * cos(ac) + z * sin(ac)) * (float(yari.call(t, ac)) * 0.995) + yo * 0.003
					var c := Color("cda06a") if h % 2 == 0 else Color("a87843")
					c = c.lerp(Color("8c5c30"), smoothstep(0.35, 0.0, k) * 0.7).lerp(Color("e0bd88"), smoothstep(0.68, 0.86, k) * 0.45)
					if h == hc:
						c = Color("3e2c1c")
					if i % 7 == (li + uc) % 7 and k > 0.08 and k < 0.9:
						c = c.darkened(0.55)                                       # kuruma çatlağı
					c = c.darkened(0.18 * (0.5 + 0.5 * nz.get_noise_2d(i * 0.9, h * 0.8)))
					su.set_color(c)
					su.set_normal(yo)
					su.add_vertex(mer.lerp(ke, k))
			for h in hc:
				for i in SEG:
					var q := m + h * (SEG + 1) + i
					# iki ucun dış yüzü ters yönde: b ucunun kesiği görünmüyor, kütüğün içi boş duruyordu
					for v: int in ([q, q + 1, q + SEG + 1, q + 1, q + SEG + 2, q + SEG + 1] if uc == 0 else [q, q + SEG + 1, q + 1, q + 1, q + SEG + 1, q + SEG + 2]):
						su.add_index(v)
			m += (hc + 1) * (SEG + 1)
	st.generate_normals()
	st.generate_tangents()
	var am := st.commit()
	su.commit(am)
	var mi := MeshInstance3D.new()
	mi.name = "Kutuk"
	mi.mesh = am
	mi.set_surface_override_material(0, kabuk())
	mi.set_surface_override_material(1, _uc_mat())
	mi.visibility_range_end = 90.0
	mi.set_meta("no_bake", true)
	parent.add_child(mi)
	return mi


## Yığılmış tomruklar (ekseni yerel x, dibi y = 0). Her birinin çapı, boyu, dönüşü ve ucunun kayması ayrıdır; üstteki altındaki
## ikisinin arasına oturur. Kurulur: Kutuk.istif(ata, {"alt": 4, "kat": 3, "r": 0.21, "boy": 3.5}, tohum)
## Ayarlar: alt (en alt sıra) · kat (sıra sayısı) · r, boy (ortalama) · fark (çap ve boy oynaması, oran) · gor (m)
static func istif(parent: Node3D, ayar := {}, tohum := 1) -> MeshInstance3D:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum * 31 + 5
	var alt: int = ayar.get("alt", 4)
	var fark: float = ayar.get("fark", 0.16)
	var ro: float = ayar.get("r", 0.21)
	var boy: float = ayar.get("boy", 3.5)
	var sira: Array = []      # Vector3(z, y, r)
	var z := 0.0
	for i in alt:
		var r := ro * rn.randf_range(1.0 - fark, 1.0 + fark)
		z += r if i == 0 else r + (sira[-1] as Vector3).z
		sira.append(Vector3(z, r, r))
	var orta := z * 0.5 + ro * 0.5
	var liste: Array = []
	for k in int(ayar.get("kat", 3)):
		for s: Vector3 in sira:
			var u := boy * 0.5 * rn.randf_range(1.0 - fark, 1.0 + fark * 0.4)
			var kay := rn.randf_range(-0.14, 0.14)
			var don := rn.randf_range(-0.035, 0.035)
			var uclar := [Vector3(kay - u, s.y, s.x - orta - don), Vector3(kay + u, s.y, s.x - orta + don)]
			if rn.randf() < 0.5:
				uclar.reverse()      # kök ucu bir o yana, bir bu yana
			liste.append([uclar[0], uclar[1], s.z])
		var ust: Array = []
		for i in sira.size() - 1:
			var a: Vector3 = sira[i]
			var b: Vector3 = sira[i + 1]
			var r := ro * rn.randf_range(1.0 - fark, 1.0 + fark * 0.5)
			# İki daireye birden değen daire: alttakilerin arasına oturur
			var pa := Vector2(a.x, a.y)
			var ab := Vector2(b.x, b.y) - pa
			var d := ab.length()
			var da := (r + a.z) * 0.97
			var db := (r + b.z) * 0.97
			var t := (da * da - db * db + d * d) / (2.0 * d)
			var h := sqrt(maxf(da * da - t * t, 0.0))
			var q := pa + ab / d * t + Vector2(-ab.y, ab.x) / d * h
			ust.append(Vector3(q.x, q.y, r))
		sira = ust
		if sira.is_empty():
			break
	var mi := kur(parent, liste, tohum)
	mi.visibility_range_end = ayar.get("gor", 175.0)
	return mi


static func _uc_mat() -> StandardMaterial3D:
	if _uc == null:
		_uc = StandardMaterial3D.new()
		_uc.vertex_color_use_as_albedo = true
		_uc.vertex_color_is_srgb = true
		_uc.roughness = 1.0
		_uc.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_uc.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _uc


## Kabuk: boyuna derin yarıklar, aralarında pul pul sırtlar. Doku bir kez üretilir (dikişsiz).
static func kabuk() -> StandardMaterial3D:
	if _kabuk != null:
		return _kabuk
	const W := 256
	const H := 256
	var nz := FastNoiseLite.new()
	nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	nz.fractal_type = FastNoiseLite.FRACTAL_NONE
	nz.seed = 4
	nz.frequency = 0.045
	var yar := nz.get_seamless_image(W, 56)       # boyuna uzun yarık
	nz.seed = 12
	nz.frequency = 0.075
	var pul := nz.get_seamless_image(W, H)        # enine kırık pullar
	nz.seed = 23
	nz.frequency = 0.22
	var ince := nz.get_seamless_image(W, H)
	for im: Image in [yar, pul, ince]:
		im.convert(Image.FORMAT_L8)
	yar.resize(W, H, Image.INTERPOLATE_CUBIC)
	var a := yar.get_data()
	var b := pul.get_data()
	var c := ince.get_data()
	var yuk := PackedByteArray()
	yuk.resize(W * H)
	var renk := PackedByteArray()
	renk.resize(W * H * 3)
	for i in W * H:
		var v := absf(a[i] / 127.5 - 1.0 + (b[i] / 127.5 - 1.0) * 0.32)
		var y := clampf(v * 3.4, 0.0, 1.0)                                    # 0: yarığın dibi
		y *= 1.0 - 0.24 * clampf(1.0 - absf(b[i] / 127.5 - 1.0) * 7.0, 0.0, 1.0)
		y = clampf(y * (0.78 + c[i] * 0.0016), 0.0, 1.0)
		yuk[i] = int(y * 255.0)
		var k := 0.16 + 0.84 * y
		renk[i * 3] = int(clampf((0.47 + c[i] * 0.0005) * k, 0.0, 1.0) * 255.0)
		renk[i * 3 + 1] = int(clampf((0.375 + c[i] * 0.0005) * k, 0.0, 1.0) * 255.0)
		renk[i * 3 + 2] = int(clampf((0.29 + b[i] * 0.0003) * k, 0.0, 1.0) * 255.0)
	var ri := Image.create_from_data(W, H, false, Image.FORMAT_RGB8, renk)
	ri.generate_mipmaps()
	var ni := Image.create_from_data(W, H, false, Image.FORMAT_L8, yuk)
	ni.convert(Image.FORMAT_RGBA8)
	ni.bump_map_to_normal_map(5.0)
	ni.generate_mipmaps()
	_kabuk = StandardMaterial3D.new()
	_kabuk.albedo_texture = ImageTexture.create_from_image(ri)
	_kabuk.normal_enabled = true
	_kabuk.normal_texture = ImageTexture.create_from_image(ni)
	_kabuk.normal_scale = 0.9
	_kabuk.vertex_color_use_as_albedo = true
	_kabuk.vertex_color_is_srgb = true
	_kabuk.roughness = 1.0
	_kabuk.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	_kabuk.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return _kabuk
