extends RefCounted
## ASCI 44: kuşatma siperlerinin görünüşü. class_name YOK: preload ile kullanılır. YALNIZ GÖRÜNÜŞ (çarpışma çağıranda).
##   cit()   örme çubuk siper (hasır): kazıklar, aralarından dalgalanarak geçen söğüt dalları. Eskiden tek düz levhaydı
##   deri()  kuşatma kulesinin ham deri kaplaması: hayvan postu biçimli, sarkık, kiremit gibi binen parçalar. Eskiden kare yamalardı

static var _cit_m: StandardMaterial3D = null
static var _deri_m: StandardMaterial3D = null
static var _ag := {}


static func _renkli(tex: Texture2D, olcek: Vector3, cift := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.uv1_triplanar = true
	m.uv1_world_triplanar = false
	m.uv1_scale = olcek
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.9
	m.metallic_specular = 0.2
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if cift:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func cit_mat() -> StandardMaterial3D:
	if _cit_m == null:
		_cit_m = _renkli(Dressing.siva_doku(), Vector3.ONE * 0.9)
	return _cit_m


static func deri_mat() -> StandardMaterial3D:
	if _deri_m == null:
		_deri_m = _renkli(Dressing.siva_doku(), Vector3.ONE * 0.55, true)
		_deri_m.roughness = 0.55
		_deri_m.metallic_specular = 0.4
	return _deri_m


## Eğri boyunca n kenarlı ince boru
static func _boru(st: SurfaceTool, yol: Array, r: Array, renk: Color, n := 5) -> void:
	var hal: Array = []
	for i in yol.size():
		var p: Vector3 = yol[i]
		var t: Vector3 = ((yol[mini(i + 1, yol.size() - 1)] as Vector3) - (yol[maxi(i - 1, 0)] as Vector3)).normalized()
		var u := t.cross(Vector3.BACK if absf(t.z) < 0.9 else Vector3.UP).normalized()
		var v := t.cross(u)
		var h: Array = []
		for k in n:
			var a := TAU * k / n
			var d := u * cos(a) + v * sin(a)
			h.append([p + d * float(r[i]), d])
		hal.append(h)
	for i in hal.size() - 1:
		for k in n:
			var a: Array = hal[i][k]
			var b: Array = hal[i][(k + 1) % n]
			var c: Array = hal[i + 1][(k + 1) % n]
			var e: Array = hal[i + 1][k]
			_uc(st, a, b, c, renk)
			_uc(st, a, c, e, renk)
	for uc: int in [0, hal.size() - 1]:
		var m: Vector3 = yol[uc]
		var nr: Vector3 = (m - (yol[1 if uc == 0 else yol.size() - 2] as Vector3)).normalized()
		for k in n:
			_uc(st, [m, nr], [hal[uc][k][0], nr], [hal[uc][(k + 1) % n][0], nr], renk.lightened(0.16))


static func _uc(st: SurfaceTool, a: Array, b: Array, c: Array, renk: Color) -> void:
	var n: Vector3 = (a[1] as Vector3) + (b[1] as Vector3) + (c[1] as Vector3)
	var ters := ((b[0] as Vector3) - (a[0] as Vector3)).cross((c[0] as Vector3) - (a[0] as Vector3)).dot(n) > 0.0
	for q: Array in ([a, c, b] if ters else [a, b, c]):
		st.set_color(renk)
		st.set_normal(q[1])
		st.add_vertex(q[0])


## Örme siper: en w, boy h (yerden); kök yerde, ortası 0; arkasında iki payanda (+z yanında). Dönen düğüm parent'a eklenir.
static func cit(parent: Node3D, pos: Vector3, w: float, h: float, tohum := 1, payanda := true) -> MeshInstance3D:
	var key := "cit|%.2f|%.2f|%d|%s" % [w, h, tohum, payanda]
	if not _ag.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = tohum * 31 + 7
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var kn := maxi(4, int(round(w / 0.42)))
		var kx: Array = []
		for i in kn + 1:
			var x := lerpf(-w * 0.5 + 0.06, w * 0.5 - 0.06, float(i) / kn) + rng.randf_range(-0.03, 0.03)
			kx.append(x)
			var ust := h + rng.randf_range(0.04, 0.24)
			var eg := rng.randf_range(-0.04, 0.04)
			_boru(st, [Vector3(x, -0.12, 0), Vector3(x + eg * 0.5, ust * 0.5, 0), Vector3(x + eg, ust - 0.09, 0), Vector3(x + eg, ust, 0)], [0.034, 0.031, 0.028, 0.009],
				Color("6a5034").darkened(rng.randf() * 0.2), 6)
		var y := 0.1
		var s := 0
		var tonlar := [Color("9a7e50"), Color("8a6c42"), Color("a88c5c"), Color("7a6040"), Color("927448")]
		while y < h - 0.02:
			var cap := rng.randf_range(0.021, 0.032)
			var renk: Color = (tonlar[rng.randi() % tonlar.size()] as Color).darkened(rng.randf() * 0.16 + 0.16 * smoothstep(0.35, 0.0, y))
			var yol: Array = []
			var cr: Array = []
			var x0 := -w * 0.5 - rng.randf_range(0.0, 0.09)
			var x1 := w * 0.5 + rng.randf_range(0.0, 0.09)
			var ad := kn * 3 + 2
			var faz := rng.randf() * TAU
			for i in ad + 1:
				var x := lerpf(x0, x1, float(i) / ad)
				var u := (x - float(kx[0])) / (float(kx[kn]) - float(kx[0])) * kn
				yol.append(Vector3(x, y + sin(x * 2.3 + faz) * 0.012 + rng.randf_range(-0.005, 0.005), cos(u * PI) * (0.043 if s % 2 == 0 else -0.043)))
				cr.append(cap * (0.55 if i == 0 or i == ad else 1.0))
			_boru(st, yol, cr, renk, 5)
			y += cap * 1.42 + rng.randf_range(0.0, 0.005)
			s += 1
		for sx: float in ([-0.3, 0.3] if payanda else []):            # arkadaki payandalar
			_boru(st, [Vector3(w * sx, h * 0.74, 0.03), Vector3(w * sx * 1.05, h * 0.36, h * 0.27), Vector3(w * sx * 1.1, -0.08, h * 0.55)], [0.032, 0.036, 0.038], Color("5c452e"), 6)
			_boru(st, [Vector3(w * sx - 0.05, h * 0.75, 0.02), Vector3(w * sx + 0.05, h * 0.72, 0.075)], [0.02, 0.02], Color("b09a6a"), 5)
		_ag[key] = st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "Ahsap_OrmeSiper"
	mi.mesh = _ag[key]
	mi.material_override = cit_mat()
	mi.position = pos
	parent.add_child(mi)
	return mi


## Kalın tahtalardan kapak/köprü (asma köprü, döşeme): w enine (x), boy z boyunca, tahtalar z yönünde; iki enine kuşak, demir çivi
static func tahta_kapak(parent: Node3D, pos: Vector3, w: float, boy: float, kal: float, renk: Color, rot := Vector3.ZERO, tohum := 4) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	n.rotation_degrees = rot
	parent.add_child(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = tohum
	var k := maxi(3, int(round(w / 0.27)))
	for i in k:
		var b := boy * rng.randf_range(0.965, 1.0)
		Props.box(n, Vector3(w / k - 0.014, kal * 0.66, b), Vector3(lerpf(-w * 0.5, w * 0.5, (i + 0.5) / k), rng.randf_range(-0.006, 0.006), (boy - b) * rng.randf_range(-0.5, 0.5)),
			renk.darkened(rng.randf() * 0.2).lightened(rng.randf() * 0.08))
	for z: float in [-0.36, 0.0, 0.36]:
		for s: float in [-1.0, 1.0]:
			Props.box(n, Vector3(w * 0.99, kal * 0.4, 0.13), Vector3(0, s * kal * 0.52, z * boy), renk.darkened(0.24))
	return n


## Ham deri kaplama: w × h alan, ön yüz −z. Parçalar aşağıdan yukarı kiremit gibi biner; üst kenardan çivili, eteği serbest.
static func deri(parent: Node3D, w: float, h: float, tohum := 3) -> MeshInstance3D:
	var key := "deri|%.2f|%.2f|%d" % [w, h, tohum]
	if not _ag.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = tohum
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var tonlar := [Color("6e5036"), Color("7e5e3e"), Color("604630"), Color("8a6846"), Color("5a4230"), Color("94765a")]
		var sut := maxi(2, int(round(w / 1.3)))
		var sat := maxi(2, int(round(h / 1.0)))
		var ph := h / sat
		var pw := w / sut
		var ex: Array = []
		var son := -1
		for r in sat:
			for c in sut + (r % 2):
				var cx := -w * 0.5 + (c + (0.5 if r % 2 == 0 else 0.0)) * pw + rng.randf_range(-0.06, 0.06)
				var ust := -h * 0.5 + (r + 1) * ph + rng.randf_range(0.0, 0.05)
				var boy := ph * rng.randf_range(1.3, 1.5)
				var en := pw * rng.randf_range(1.12, 1.28)
				var t := rng.randi() % tonlar.size()
				if t == son:
					t = (t + 1) % tonlar.size()
				son = t
				_post(st, rng, Vector3(cx, ust, -0.03 - 0.022 * (r % 3) - rng.randf() * 0.01), en, boy, w * 0.5 + 0.08, tonlar[t], tohum * 13 + r * 7 + c)
				ex.append([cx, ust, en])
		# üst kenar çivileri (iri baş) ve alt-üst çıta
		for e: Array in ex:
			for k in 5:
				var x: float = float(e[0]) + (k - 2) * float(e[2]) * 0.2
				if absf(x) > w * 0.5:
					continue
				var p := Vector3(x, float(e[1]) - 0.05, -0.105)
				var cv := Color("2c2826")
				for j in 6:
					var a := TAU * j / 6.0
					var b := TAU * (j + 1) / 6.0
					var pa := p + Vector3(cos(a), sin(a), 0) * 0.022 + Vector3(0, 0, 0.018)
					var pb := p + Vector3(cos(b), sin(b), 0) * 0.022 + Vector3(0, 0, 0.018)
					var nn := Vector3(cos((a + b) * 0.5), sin((a + b) * 0.5), -1.0).normalized()
					_uc(st, [p, nn], [pa, nn], [pb, nn], cv)
		for y: float in [-h * 0.5 + 0.04, h * 0.5 + 0.02]:
			_boru(st, [Vector3(-w * 0.5 - 0.08, y, -0.12), Vector3(0, y + 0.015, -0.13), Vector3(w * 0.5 + 0.08, y, -0.12)], [0.05, 0.055, 0.05], Color("4e3724"), 7)
		_ag[key] = st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "Deri_Kaplama"
	mi.mesh = _ag[key]
	mi.material_override = deri_mat()
	parent.add_child(mi)
	return mi


## Tek ham post: üst kenarı y 0, aşağı doğru boy; ön yüz −z (yere sermek için rotation.x = 90°: −z yönüne uzanır)
static func tek_post(parent: Node3D, en: float, boy: float, tohum: int) -> MeshInstance3D:
	var key := "tek|%.2f|%.2f|%d" % [en, boy, tohum]
	if not _ag.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = tohum
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_post(st, rng, Vector3.ZERO, en, boy, 9.0, [Color("6e5036"), Color("7e5e3e"), Color("604630"), Color("8a6846"), Color("94765a")][tohum % 5], tohum)
		_ag[key] = st.commit()
	var mi := MeshInstance3D.new()
	mi.name = "Post"
	mi.mesh = _ag[key]
	mi.material_override = deri_mat()
	parent.add_child(mi)
	return mi


## Tek post: üstü düz (çivili), eteği dalgalı, dört köşede bacak çıkıntısı; ortası şişkin, etek uçları kıvrık
static func _post(st: SurfaceTool, rng: RandomNumberGenerator, p: Vector3, en: float, boy: float, sinir: float, renk: Color, tohum: int) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = tohum
	nz.frequency = 1.4
	var NX := 10
	var NY := 9
	var g: Array = []
	var sag := rng.randf_range(0.02, 0.07)
	for j in NY + 1:
		var v := float(j) / NY                     # 0 üst, 1 etek
		var satir: Array = []
		# yanların biçimi: üstte ve altta bacak (geniş), belde dar
		var bel := 1.0 - 0.13 * sin(v * PI) + 0.05 * sin(v * 9.0 + tohum)
		for i in NX + 1:
			var u := lerpf(-1.0, 1.0, float(i) / NX)
			var x := u * en * 0.5 * bel
			var etek := (0.1 * nz.get_noise_1d(x * 1.6 + tohum) + 0.075 * absf(u) ** 3 - 0.05 * (1.0 - absf(u))) * boy
			var y := -v * (boy + etek)
			var z := -(sag * sin(v * PI) * (1.0 - u * u) + 0.016 * sin(u * 7.0 + tohum + v * 2.0) * v + 0.02 * nz.get_noise_2d(x * 2.0, y * 2.0)) - 0.035 * v * v * v
			var q := p + Vector3(clampf(p.x + x, -sinir, sinir) - p.x, y, z)
			var kenar := maxf(absf(u), maxf(v * 1.02, 0.0))
			var k := renk.darkened(0.26 * smoothstep(0.78, 1.0, kenar)).darkened(0.12 * exp(-u * u * 26.0))
			k = k.lightened(clampf(nz.get_noise_2d(x * 3.0 + 9.0, y * 3.0) * 0.2, 0.0, 0.2)).darkened(clampf(-nz.get_noise_2d(x * 3.0 + 9.0, y * 3.0) * 0.26, 0.0, 0.26))
			satir.append([q, k])
		g.append(satir)
	for j in NY:
		for i in NX:
			var a: Array = g[j][i]
			var b: Array = g[j][i + 1]
			var c: Array = g[j + 1][i + 1]
			var d: Array = g[j + 1][i]
			for uc: Array in [[a, b, c], [a, c, d]]:
				var n := ((uc[1][0] as Vector3) - (uc[0][0] as Vector3)).cross((uc[2][0] as Vector3) - (uc[0][0] as Vector3))
				if n.length_squared() < 1e-10:
					continue
				n = n.normalized()
				if n.z > 0.0:
					n = -n
				var ters := ((uc[1][0] as Vector3) - (uc[0][0] as Vector3)).cross((uc[2][0] as Vector3) - (uc[0][0] as Vector3)).dot(n) > 0.0
				for q: Array in ([uc[0], uc[2], uc[1]] if ters else uc):
					st.set_color(q[1])
					st.set_normal(n)
					st.add_vertex(q[0])


## Dövme demir: çekiç çukurları, isli koyu lekeler, yer yer pas; parlaklığı donuk ve kırık (parlak plastik gibi duruyordu).
## Köşe rengiyle çarpılır, kaş bandı pirinç kalır
static var _demir: StandardMaterial3D
static func _dovme_demir() -> StandardMaterial3D:
	if _demir != null:
		return _demir
	var n := 128
	var cek := FastNoiseLite.new()      # çekiç yüzünün bıraktığı yassı çukurlar
	cek.noise_type = FastNoiseLite.TYPE_CELLULAR
	cek.seed = 14
	cek.frequency = 0.075
	cek.cellular_return_type = FastNoiseLite.RETURN_DISTANCE
	var is_ := FastNoiseLite.new()
	is_.seed = 53
	is_.frequency = 0.024
	is_.fractal_octaves = 4
	var ci := cek.get_seamless_image(n, n)
	var ii := is_.get_seamless_image(n, n)
	var renk := Image.create(n, n, false, Image.FORMAT_RGB8)
	var puruz := Image.create(n, n, false, Image.FORMAT_L8)
	for y in n:
		for x in n:
			var c := ci.get_pixel(x, y).r
			var l := ii.get_pixel(x, y).r
			var pas := smoothstep(0.6, 0.78, l)
			var t := 0.44 + 0.26 * l - 0.13 * (1.0 - c)
			renk.set_pixel(x, y, Color(t, t, t * 1.02).lerp(Color(0.5, 0.33, 0.22), pas * 0.65))
			puruz.set_pixel(x, y, Color.WHITE * clampf(0.5 + 0.22 * (1.0 - c) + 0.35 * pas, 0.0, 1.0))
	renk.generate_mipmaps()
	puruz.generate_mipmaps()
	ci.convert(Image.FORMAT_RGBA8)
	ci.bump_map_to_normal_map(2.0)
	ci.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.albedo_texture = ImageTexture.create_from_image(renk)
	m.normal_enabled = true
	m.normal_texture = ImageTexture.create_from_image(ci)
	m.normal_scale = 0.55
	m.metallic = 0.8
	m.metallic_specular = 0.5
	m.roughness = 1.0
	m.roughness_texture = ImageTexture.create_from_image(puruz)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 4.5
	_demir = m
	return m


## Yere düşmüş miğfer (ASCI 44: kesik koniydi). yuvarlak: Bizans kubbesi, kaşı bantlı; değilse sivri tepeli çiçak.
## pos: miğferin karnı; rot_deg.x ~100: yan yatmış, ağzı yana bakar, içi görünür
static func migfer(parent: Node3D, pos: Vector3, rot_deg: Vector3, yuvarlak := false) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees = rot_deg
	parent.add_child(g)
	var of: RefCounted = preload("res://scripts/level/ofis.gd").new()
	var c := Color("7d828a") if yuvarlak else Color("8a8478")
	var bant := Color("8a6a34")
	var dis: Array = [[0.122, -0.07], [0.124, 0.0], [0.114, 0.05], [0.09, 0.092], [0.052, 0.122], [0.012, 0.134], [0.0, 0.135]] if yuvarlak else [
		[0.122, -0.07], [0.122, 0.0], [0.11, 0.045], [0.082, 0.095], [0.046, 0.14], [0.018, 0.175], [0.009, 0.2], [0.009, 0.225], [0.0, 0.23]]
	of.torna(Transform3D(), dis, c, 20, "parlak")
	of.torna(Transform3D(), [[0.0, 0.118], [0.045, 0.108], [0.082, 0.08], [0.106, 0.045], [0.115, 0.0], [0.115, -0.07]], Color("2c2620"), 20)      # içi: deri astar
	of.torna(Transform3D(), [[0.115, -0.071], [0.129, -0.071], [0.131, -0.055], [0.129, -0.036], [0.121, -0.034]], bant, 20, "parlak")      # kaş bandı
	for i in 10:      # perçinler
		var a := TAU * i / 10.0
		var yon := Vector3(cos(a), 0, sin(a))
		of.boru(yon * 0.127 + Vector3(0, -0.053, 0), yon * 0.1345 + Vector3(0, -0.053, 0), 0.0055, c, "parlak", 6)
	if yuvarlak:      # burunluk
		of.kutu(Transform3D(Basis(), Vector3(0, -0.115, -0.122)), Vector3(0.024, 0.1, 0.007), 0.003, c, "parlak")
	of.kur(g)
	var kabuk := g.get_node_or_null("Ofis_parlak") as MeshInstance3D
	if kabuk:
		kabuk.material_override = _dovme_demir()
	return g
