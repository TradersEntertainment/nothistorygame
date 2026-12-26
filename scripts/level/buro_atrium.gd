extends RefCounted
## ASCI 44: Zaman Bürosu'nun çağlar salonu (Bureau._rc_atrium). Düz sütunlar, levha dişliler, çubuk kanatlar ve top ağaç yerine:
## yivli mermer sütunlar, pusula güllü zemin, kemerli dev pencere, gerçek dişliler, gezegen düzeneği, bobin, gramofon, kum saati.
## Çarpışmalar, etkileşimler, hareket eden düğümler Bureau'nundur.

const Ofis := preload("res://scripts/level/ofis.gd")
const D := preload("res://scripts/level/dugun.gd")
const DESEN := "res://assets/art/desen/buro_damask.png"
const PIRINC := Color("c79a45")
const PIRINC_K := Color("8f6a2c")
const CEVIZ := Color("5a3420")
const CEVIZ_K := Color("3a2114")
const MERMER := Color("d9d2c4")


static func acik() -> bool:
	return OS.get_environment("CEVRE3D") != "0" and ResourceLoader.exists(DESEN)


static func _t(p: Vector3, yaw := 0.0, egim := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, yaw) * Basis.from_euler(egim), p)


static func _mat(b: Node3D, tur: int) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/level/buro_atrium.gdshader")
	m.set_shader_parameter("tur", tur)
	m.set_shader_parameter("ofset", b.global_position if b.is_inside_tree() else b.position)
	m.set_shader_parameter("kagit", load(DESEN))
	m.set_shader_parameter("siva", Dressing.siva_doku())
	return m


## Az önce kurulan gövdelerin (duvar, tavan, zemin) malzemesi
static func yuzeyler(b: Node3D, dugumler: Array) -> void:
	var mal: Array = [_mat(b, 0), _mat(b, 1), _mat(b, 2)]
	for n: Node in dugumler:
		if not n is StaticBody3D or n.get_child_count() == 0 or not n.get_child(0) is MeshInstance3D:
			continue
		var mi: MeshInstance3D = n.get_child(0)
		if not mi.mesh is BoxMesh:
			continue
		var s: Vector3 = (mi.mesh as BoxMesh).size
		mi.material_override = mal[2] if s.y < 0.25 else (mal[1] if s.y < 0.5 else mal[0])
		mi.set_meta("no_bake", true)


# ---------------------------------------------------------------- sütun, kiriş, pencere, aplik

static var _sutun_ag: ArrayMesh

static func _yivli() -> ArrayMesh:
	if _sutun_ag:
		return _sutun_ag
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 128
	var hal: Array = [[0.36, 0.265], [1.2, 0.268], [2.2, 0.26], [2.95, 0.245]]
	for k in hal.size() - 1:
		for i in N:
			var q: Array = []
			for c: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var a: float = TAU * float(c[0]) / N
				var yiv: float = 1.0 - 0.085 * pow(absf(sin(a * 8.0)), 0.6)
				q.append(Vector3(cos(a) * float(hal[c[1]][1]) * yiv, hal[c[1]][0], sin(a) * float(hal[c[1]][1]) * yiv))
			for j: int in [0, 1, 2, 0, 2, 3]:      # ters sırayla sütunun önü görünmüyor, içinden arkası görünüyordu
				s.set_color(MERMER)
				s.add_vertex(q[j])
	s.generate_normals()
	_sutun_ag = s.commit()
	return _sutun_ag


## Akantus yaprağı: dipten yükselir, tepede dışa kıvrılıp ucunu aşağı verir. t'nin yerelinde +x dışarı. r0 dip yarıçapı, y0 dip
## yüksekliği, boy, en, cik: tepenin dışa taşması. (İki düz kutuydu: ucu aşağıdan bakınca kapkara delik gibi duruyordu.)
static func _yaprak(o: Ofis, t: Transform3D, r0: float, y0: float, boy: float, en: float, cik: float) -> void:
	var s := o._al("parlak")
	var iz: Array = []      # [yer (x, y), yarım en]
	for q: Array in [[0.0, 0.0, 0.62], [0.06, 0.22, 0.80], [0.16, 0.44, 0.98], [0.34, 0.66, 1.0], [0.62, 0.86, 0.88], [0.92, 0.98, 0.66], [1.16, 0.985, 0.48], [1.30, 0.90, 0.32], [1.28, 0.79, 0.16]]:
		iz.append([Vector2(r0 + cik * float(q[0]), y0 + boy * float(q[1])), en * 0.5 * float(q[2])])
	var sira: Array = []      # her kesit: [köşeler, ön normaller]
	for k in iz.size():
		var d: Vector2 = ((iz[mini(k + 1, iz.size() - 1)][0] as Vector2) - (iz[maxi(k - 1, 0)][0] as Vector2)).normalized()
		var n := Vector3(d.y, -d.x, 0)      # yaprağın dışa bakan yüzü
		var c := Vector3(iz[k][0].x, iz[k][0].y, 0)
		var w: float = iz[k][1]
		var ps: Array = []
		var ns: Array = []
		for u: Array in [[-1.0, -0.004, -0.75], [-0.55, 0.008, -0.45], [0.0, 0.017, 0.0], [0.55, 0.008, 0.45], [1.0, -0.004, 0.75]]:
			ps.append(t * (c + n * float(u[1]) + Vector3(0, 0, w * float(u[0]))))
			ns.append((t.basis * (n + Vector3(0, 0, float(u[2])))).normalized())
		sira.append([ps, ns, t.basis * n * 0.007])
	for k in sira.size() - 1:
		var a: Array = sira[k]
		var b: Array = sira[k + 1]
		for i in 4:
			var renk := PIRINC.lightened(0.10) if i in [1, 2] else PIRINC
			o._ucgen(s, [a[0][i], a[0][i + 1], b[0][i + 1]], [a[1][i], a[1][i + 1], b[1][i + 1]], renk)
			o._ucgen(s, [a[0][i], b[0][i + 1], b[0][i]], [a[1][i], b[1][i + 1], b[1][i]], renk)
			var ga: Vector3 = a[2]      # arka yüz
			var gb: Vector3 = b[2]
			o._ucgen(s, [a[0][i] - ga, a[0][i + 1] - ga, b[0][i + 1] - gb], [-a[1][i], -a[1][i + 1], -b[1][i + 1]], PIRINC)
			o._ucgen(s, [a[0][i] - ga, b[0][i + 1] - gb, b[0][i] - gb], [-a[1][i], -b[1][i + 1], -b[1][i]], PIRINC)


## Dişliyi tavandan taşıyan mil: tavanda bilezik, dişlinin üstünde göbek (çubuklar karanlık tavanda boşlukta bitiyor görünüyordu)
static func mil(b: Node3D, tavan: Vector3, alt: float, r: float) -> void:
	var o := Ofis.new()
	var h := tavan.y - alt
	o.boru(tavan - Vector3(0, h, 0), tavan, r, PIRINC, "parlak", 16)
	o.torna(Transform3D(Basis(Vector3.RIGHT, PI), tavan), [[r * 5.2, -0.01], [r * 5.2, 0.03], [r * 4.6, 0.05], [r * 2.6, 0.075], [r * 1.9, 0.13], [r * 1.35, 0.22], [r, 0.26]], PIRINC, 32, "parlak")
	for k in 6:      # tavana bağlayan cıvatalar
		var q := Basis(Vector3.UP, TAU * k / 6.0) * Vector3(r * 3.8, -0.055, 0)
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI), tavan + q), [[r * 0.45, 0.0], [r * 0.45, 0.02], [r * 0.25, 0.032], [0.0, 0.035]], PIRINC_K, 10, "parlak")
	o.torna(_t(tavan - Vector3(0, h, 0)), [[r * 2.4, 0.03], [r * 2.4, 0.10], [r * 1.7, 0.13], [r * 1.5, 0.20], [r, 0.22]], PIRINC, 24, "parlak")
	o.kur(b)


static func sutun(b: Node3D, o: Ofis, p: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Sutun"
	mi.mesh = _yivli()
	mi.material_override = Ofis.malzeme("parlak")
	mi.position = p
	b.add_child(mi)
	o.kutu(_t(p + Vector3(0, 0.07, 0)), Vector3(0.78, 0.14, 0.78), 0.015, Color("27304c"), "parlak")
	o.torna(_t(p), [[0.36, 0.14], [0.385, 0.17], [0.36, 0.21], [0.31, 0.225], [0.3, 0.25], [0.33, 0.275], [0.325, 0.31], [0.275, 0.33], [0.268, 0.372], [0.262, 0.378], [0.19, 0.378]], MERMER, 48, "parlak")      # üstü içe kapalı: yivlerin dibinde içi görünen yarıklar vardı
	o.torna(_t(p), [[0.36, 0.205], [0.366, 0.215], [0.36, 0.225]], PIRINC, 48, "parlak")
	# başlık: boyun halkası, akantus dilimleri, tabla
	o.torna(_t(p), [[0.19, 2.928], [0.262, 2.932], [0.284, 2.945], [0.290, 2.966], [0.284, 2.988], [0.25, 3.0]], PIRINC, 48, "parlak")
	o.torna(_t(p), [[0.24, 3.0], [0.25, 3.12], [0.31, 3.25], [0.35, 3.3]], MERMER, 48, "parlak")
	for k in 12:      # iki sıra kıvrık yaprak: içtekiler tablaya uzanır, dıştakiler alçak ve aralarda
		_yaprak(o, _t(p, TAU * k / 12.0), 0.262, 2.985, 0.262, 0.096, 0.060)
		_yaprak(o, _t(p, TAU * (k + 0.5) / 12.0), 0.272, 2.985, 0.150, 0.082, 0.045)
	o.kutu(_t(p + Vector3(0, 3.35, 0)), Vector3(0.76, 0.1, 0.76), 0.02, MERMER, "parlak")


## Kabuğun ayrıntısı: lento, korniş, tavan kirişleri, dev pencerenin doğraması, pencere altı sedir, aplikler, bankolar
static func kabuk(b: Node3D) -> void:
	var o := Ofis.new()
	o.agac = true
	for cz: float in [-38.5, -42.5, -46.5, -50.5, -54.5]:
		sutun(b, o, Vector3(2.0, 0, cz))
	# lento: üç kademe, altın çizgi
	# alt yüzü 3,36: 3,40'ta koridor tavanıyla aynı düzlemdeydi, sütunların üstünde yanıp sönüyordu (sahibi, 26 Aralık)
	o.kutu(_t(Vector3(2.0, 3.50, -46.0)), Vector3(0.7, 0.28, 19.05), 0.02, CEVIZ)      # uçları duvarın içinde
	o.kutu(_t(Vector3(2.03, 3.7, -46.0)), Vector3(0.84, 0.14, 19.07), 0.03, CEVIZ_K)
	o.kutu(_t(Vector3(2.36, 3.52, -46.0)), Vector3(0.03, 0.05, 18.9), 0.01, PIRINC, "metal")
	# korniş: dört duvar boyunca iki kademe ve diş sırası
	for w: Array in [[Vector3(9.1, 0, -36.62), Vector3(13.8, 0, 0.24), 0], [Vector3(9.1, 0, -55.38), Vector3(13.8, 0, 0.24), 0], [Vector3(15.88, 0, -46.0), Vector3(0.24, 0, 18.8), 1], [Vector3(2.32, 0, -46.0), Vector3(0.24, 0, 18.8), 1]]:
		var c: Vector3 = w[0]
		var s: Vector3 = w[1]
		o.kutu(_t(c + Vector3(0, 6.98, 0)), s + Vector3(0, 0.2, 0), 0.03, CEVIZ)
		o.kutu(_t(c + Vector3(0, 7.14, 0)), s * Vector3(1.0 if s.x > 1.0 else 1.7, 1, 1.0 if s.z > 1.0 else 1.7) + Vector3(0, 0.14, 0), 0.04, CEVIZ_K)
		o.kutu(_t(c + Vector3(0, 6.86, 0)), s * Vector3(1.0 if s.x > 1.0 else 1.12, 1, 1.0 if s.z > 1.0 else 1.12) + Vector3(0, 0.03, 0), 0.01, PIRINC, "metal")
		var boy := maxf(s.x, s.z)
		for k in int(boy / 0.3):
			var kay := -boy * 0.5 + 0.15 + k * 0.3
			o.kutu(_t(c + (Vector3(kay, 6.82, 0) if s.x > 1.0 else Vector3(0, 6.82, kay))), Vector3(0.14, 0.1, 0.262) if s.x > 1.0 else Vector3(0.262, 0.1, 0.14), 0.012, CEVIZ)
		# süpürgelik ve lambri tepesi
		if s.x > 1.0:
			var ic := signf(-46.0 - c.z)
			o.kutu(_t(c + Vector3(0, 0.1, -0.06 * ic)), Vector3(boy, 0.2, 0.08), 0.02, CEVIZ_K)
			o.kutu(_t(c + Vector3(0, 1.8, -0.05 * ic)), Vector3(boy, 0.09, 0.12), 0.025, CEVIZ)
	for z: float in [-38.55, -53.45]:
		o.kutu(_t(Vector3(15.94, 0.1, z)), Vector3(0.08, 0.2, 3.9), 0.02, CEVIZ_K)
		o.kutu(_t(Vector3(15.93, 1.8, z)), Vector3(0.12, 0.09, 3.9), 0.025, CEVIZ)
	# tavan kasetleri: yaldız kenarlı kirişler, kesişmelerde göbek
	for bx: float in [5.5, 9.0, 12.5]:
		o.kutu(_t(Vector3(bx, 7.27, -46.0)), Vector3(0.34, 0.42, 19.0), 0.03, CEVIZ)
		for e: float in [-1.0, 1.0]:
			o.kutu(_t(Vector3(bx + e * 0.175, 7.1, -46.0)), Vector3(0.02, 0.035, 18.9), 0.006, PIRINC, "metal")
	for bz: float in [-39.5, -44.0, -48.5, -53.0]:
		o.kutu(_t(Vector3(9.0, 7.29, bz)), Vector3(14.0, 0.38, 0.34), 0.03, CEVIZ)
		for e: float in [-1.0, 1.0]:
			o.kutu(_t(Vector3(9.0, 7.13, bz + e * 0.175)), Vector3(13.8, 0.035, 0.02), 0.006, PIRINC, "metal")
		for bx: float in [5.5, 9.0, 12.5]:
			o.torna(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(bx, 7.07, bz)), [[0.15, -0.01], [0.15, 0.02], [0.1, 0.04], [0.06, 0.05], [0.05, 0.1], [0.02, 0.13], [0.0, 0.135]], PIRINC, 18, "metal")
	_pencere(o)
	# bankolar: döküm ayaklı, çıtalı
	for bz: float in [-43.2, -48.8]:
		var c := Vector3(11.8, 0, bz)
		for k in 5:
			o.kutu(_t(c + Vector3(0.24 - k * 0.095, 0.455 - 0.006 * absf(k - 2.0), 0)), Vector3(0.082, 0.032, 2.96), 0.012, CEVIZ.lightened(0.06 * (k % 2)))
		for k in 4:
			o.kutu(_t(c + Vector3(-0.25 - k * 0.022, 0.6 + k * 0.105, 0), 0.0, Vector3(0, 0, 0.2)), Vector3(0.03, 0.085, 2.96), 0.012, CEVIZ.lightened(0.06 * (k % 2)))
		for z: float in [-1.36, 0.0, 1.36]:
			var g := c + Vector3(0, 0, z)
			o.boru(g + Vector3(0.24, 0.0, 0), g + Vector3(0.18, 0.42, 0), 0.022, Color("26282c"), "parlak", 8)
			o.boru(g + Vector3(-0.3, 0.0, 0), g + Vector3(-0.2, 0.42, 0), 0.022, Color("26282c"), "parlak", 8)
			o.boru(g + Vector3(-0.2, 0.42, 0), g + Vector3(-0.34, 0.98, 0), 0.02, Color("26282c"), "parlak", 8)
			o.boru(g + Vector3(-0.22, 0.42, 0), g + Vector3(0.24, 0.42, 0), 0.02, Color("26282c"), "parlak", 8)
			o.boru(g + Vector3(-0.29, 0.7, 0), g + Vector3(0.18, 0.66, 0), 0.02, Color("26282c"), "parlak", 8)
			o.boru(g + Vector3(0.18, 0.66, 0), g + Vector3(0.2, 0.42, 0), 0.02, Color("26282c"), "parlak", 8)
		o.golge(c, 0.0, 0.5, 2.8, 0.5, 0.2)
	o.kur(b)
	# aplikler
	var a := Ofis.new()
	var cam := StandardMaterial3D.new()
	cam.albedo_color = Color("ffeac0")
	cam.emission_enabled = true
	cam.emission = Color("ffc870")
	cam.emission_energy_multiplier = 1.5
	for ap: Array in [[9.2, -36.5, -1.0], [5.0, -36.5, -1.0], [13.0, -36.5, -1.0], [9.2, -55.5, 1.0], [5.0, -55.5, 1.0], [13.0, -55.5, 1.0]]:
		var c := Vector3(ap[0], 2.9, ap[1])
		var ic: float = ap[2]
		a.torna(Transform3D(Basis(Vector3.RIGHT, ic * PI * 0.5), c + Vector3(0, 0, ic * 0.0)), [[0.11, 0.0], [0.11, 0.02], [0.07, 0.035], [0.04, 0.05], [0.0, 0.055]], PIRINC, 20, "metal")
		var once := c + Vector3(0, 0, ic * 0.05)
		for k in range(1, 9):
			var t := k / 8.0
			var q := c + Vector3(0, -0.12 * sin(t * PI) + 0.06 * t, ic * (0.05 + 0.2 * t))
			a.boru(once, q, 0.013, PIRINC, "metal", 8)
			once = q
		a.torna(_t(c + Vector3(0, 0.06, ic * 0.25)), [[0.0, 0.0], [0.05, 0.01], [0.075, 0.05], [0.07, 0.06], [0.0, 0.06]], PIRINC, 18, "metal")
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.115
		sm.height = 0.23
		mi.mesh = sm
		mi.material_override = cam
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = c + Vector3(0, 0.2, ic * 0.25)
		b.add_child(mi)
	a.kur(b)


## Dev pencere: ceviz kasa, beş kemerli göz, pirinç kayıtlar; altında kapitone sedir
static func _pencere(o: Ofis) -> void:
	var x := 15.86
	var z0 := -51.5
	for e: Array in [[Vector3(x, 0.98, -46.0), Vector3(0.3, 0.16, 11.5)], [Vector3(x, 5.86, -46.0), Vector3(0.3, 0.2, 11.5)], [Vector3(x, 3.42, -40.42), Vector3(0.3, 5.1, 0.24)], [Vector3(x, 3.42, -51.58), Vector3(0.3, 5.1, 0.24)]]:
		o.kutu(_t(e[0]), e[1], 0.035, CEVIZ)
		o.kutu(_t((e[0] as Vector3) + Vector3(-0.15, 0, 0)), (e[1] as Vector3) * Vector3(0.15, 0.35 if (e[1] as Vector3).y < 1.0 else 0.985, 0.35 if (e[1] as Vector3).z < 1.0 else 0.99), 0.012, PIRINC, "metal")
	for i in 5:
		var zc := z0 + 1.1 + i * 2.2
		if i > 0:
			o.boru(Vector3(x, 1.05, zc - 1.1), Vector3(x, 5.78, zc - 1.1), 0.05, PIRINC, "metal", 12)
			o.torna(_t(Vector3(x, 1.05, zc - 1.1)), [[0.1, 0.0], [0.1, 0.05], [0.06, 0.09], [0.05, 0.14]], PIRINC, 16, "metal")
			o.torna(_t(Vector3(x, 4.56, zc - 1.1)), [[0.05, 0.0], [0.085, 0.03], [0.085, 0.07], [0.05, 0.1]], PIRINC, 16, "metal")
		o.boru(Vector3(x, 1.05, zc), Vector3(x, 4.6, zc), 0.018, PIRINC, "metal", 8)
		for y: float in [2.25, 3.42, 4.6]:
			o.boru(Vector3(x, y, zc - 1.08), Vector3(x, y, zc + 1.08), 0.022 if y > 4.0 else 0.016, PIRINC, "metal", 8)
		# kemer: iki yay ve ışın kayıtları
		for r: float in [1.06, 0.5]:
			for k in 18:
				var a0 := PI * k / 18.0
				var a1 := PI * (k + 1) / 18.0
				o.boru(Vector3(x, 4.6 + sin(a0) * r, zc - cos(a0) * r), Vector3(x, 4.6 + sin(a1) * r, zc - cos(a1) * r), 0.028 if r > 1.0 else 0.016, PIRINC, "metal", 8)
		for k in range(1, 6):
			var a := PI * k / 6.0
			o.boru(Vector3(x, 4.6 + sin(a) * 0.5, zc - cos(a) * 0.5), Vector3(x, 4.6 + sin(a) * 1.06, zc - cos(a) * 1.06), 0.013, PIRINC, "metal", 7)
		# kemer köşelikleri
		for s: float in [-1.0, 1.0]:
			for k in 6:
				var a := PI * 0.5 * (k + 0.5) / 6.0
				var zz := zc + s * cos(a) * 1.08
				var yy := 4.6 + sin(a) * 1.08
				var en := 1.1 * (sin(PI * 0.5 * (k + 1) / 6.0) - sin(PI * 0.5 * k / 6.0))
				var uz := absf(zc + s * 1.1 - zz)
				if uz > 0.02:
					o.kutu(_t(Vector3(x + 0.02, yy + 0.0, (zz + zc + s * 1.1) * 0.5)), Vector3(0.08, en + 0.01, uz + 0.01), 0.004, CEVIZ)
	# sedir: panolu taban, on kapitone minder
	o.kutu(_t(Vector3(15.7, 0.2, -46.0)), Vector3(0.52, 0.4, 10.8), 0.02, CEVIZ_K)
	for i in 9:
		o.kutu(_t(Vector3(15.435, 0.21, -50.8 + i * 1.2)), Vector3(0.03, 0.26, 1.02), 0.012, CEVIZ)
		o.kutu(_t(Vector3(15.42, 0.21, -50.8 + i * 1.2)), Vector3(0.02, 0.16, 0.86), 0.01, CEVIZ.lightened(0.08))
	for i in 9:
		var c := Vector3(15.68, 0.49, -50.8 + i * 1.2)
		o.kutu(_t(c), Vector3(0.52, 0.17, 1.17), 0.07, Color("7a2430"))
		for q: float in [-0.36, 0.0, 0.36]:
			o.torna(_t(c + Vector3(0, 0.083, q)), [[0.02, 0.0], [0.016, 0.008], [0.0, 0.01]], Color("551620"), 10)


# ---------------------------------------------------------------- dişli, gezegen düzeneği, sarkaç

static func disli(o: Ofis, r: float, dis: int, kal: float, renk: Color) -> void:
	var k := kal * 0.5
	o.torna(_t(Vector3.ZERO), [[r * 0.8, -k], [r * 0.95, -k], [r * 0.95, k], [r * 0.8, k], [r * 0.8, -k]], renk, 56, "parlak")
	o.torna(_t(Vector3.ZERO), [[r * 0.84, -k * 1.35], [r * 0.9, -k * 1.35], [r * 0.9, k * 1.35], [r * 0.84, k * 1.35], [r * 0.84, -k * 1.35]], renk.lightened(0.15), 56, "parlak")
	o.torna(_t(Vector3.ZERO), [[r * 0.34, -k * 0.8], [r * 0.4, -k * 0.8], [r * 0.4, k * 0.8], [r * 0.34, k * 0.8], [r * 0.34, -k * 0.8]], renk.darkened(0.15), 36, "parlak")
	o.torna(_t(Vector3.ZERO), [[0.0, -k * 2.2], [r * 0.1, -k * 2.2], [r * 0.13, -k * 1.4], [r * 0.16, -k], [r * 0.16, k], [r * 0.13, k * 1.4], [r * 0.1, k * 2.2], [0.0, k * 2.2]], renk.darkened(0.1), 28, "parlak")
	for i in dis:
		var y := Basis(Vector3.UP, TAU * i / dis)
		var en := TAU * r / dis
		o.kutu(Transform3D(y, y * Vector3(r * 0.985, 0, 0)), Vector3(r * 0.12, kal * 0.96, en * 0.52), kal * 0.08, renk, "parlak")
	for i in 6:
		var y := Basis(Vector3.UP, TAU * i / 6.0)
		o.kutu(Transform3D(y, y * Vector3(r * 0.47, 0, 0)), Vector3(r * 0.7, kal * 0.6, r * 0.075), kal * 0.12, renk.darkened(0.06), "parlak")
		o.torna(Transform3D(Basis(), y * Vector3(r * 0.37, 0, 0)), [[r * 0.03, -k * 1.2], [r * 0.03, k * 1.2], [0.0, k * 1.4]], renk.lightened(0.2), 10, "parlak")


## Gezegenler: güneşin çevresinde altı kol; dondurulmuş açıyla, hepsi tek düğümde döner
static func gezegenler(n: Node3D) -> void:
	var o := Ofis.new()
	for q: Array in [[0.55, 0.05, Color("a8a29a"), 0.4], [0.85, 0.085, Color("d8a860"), 2.1], [1.2, 0.1, Color("3f7fb8"), 4.0], [1.5, 0.07, Color("b85a34"), 5.3], [1.95, 0.2, Color("c8a07a"), 1.2], [2.55, 0.16, Color("d8c08a"), 3.2]]:
		var y := Basis(Vector3.UP, q[3])
		var p: Vector3 = y * Vector3(q[0], 0, 0)
		var r: float = q[1]
		o.boru(Vector3(0, -0.02, 0), p + Vector3(0, -0.02 - r, 0), 0.012, PIRINC, "metal", 7)
		o.boru(p + Vector3(0, -0.03 - r, 0), p, 0.01, PIRINC, "metal", 7)
		var pr: Array = []
		for k in 13:
			var a := -PI * 0.5 + PI * k / 12.0
			pr.append([cos(a) * r + 0.0005, sin(a) * r])
		for k in 12:      # kuşaklı küre
			o.torna(_t(p), pr.slice(k, k + 2), (q[2] as Color).lightened(0.12 * ((k * 5) % 3)), 24, "parlak")
		if r > 0.15 and q[0] > 2.0:
			o.torna(Transform3D(Basis(Vector3.BACK, 0.4), p), [[r * 1.35, -0.004], [r * 2.0, -0.004], [r * 2.0, 0.004], [r * 1.35, 0.004], [r * 1.35, -0.004]], Color("cbb48a"), 36, "parlak")
	o.kur(n)


static func sarkac(n: Node3D) -> void:
	var o := Ofis.new()
	o.torna(Transform3D(Basis(Vector3.RIGHT, PI), Vector3(0, 0.06, 0)), [[0.3, 0.0], [0.3, 0.05], [0.18, 0.1], [0.07, 0.16], [0.05, 0.24], [0.0, 0.24]], PIRINC, 24, "metal")
	o.boru(Vector3.ZERO, Vector3(0, -6.0, 0), 0.02, PIRINC_K, "metal", 10)
	o.torna(_t(Vector3(0, -6.45, 0)), [[0.0, -0.78], [0.02, -0.7], [0.05, -0.55], [0.12, -0.47], [0.21, -0.42], [0.3, -0.36], [0.37, -0.29], [0.43, -0.2], [0.465, -0.11], [0.48, -0.03]], PIRINC, 64, "metal")
	o.torna(_t(Vector3(0, -6.45, 0)), [[0.48, -0.03], [0.505, -0.02], [0.505, 0.02], [0.48, 0.03]], PIRINC_K, 40, "metal")
	o.torna(_t(Vector3(0, -6.45, 0)), [[0.48, 0.03], [0.43, 0.2], [0.37, 0.29], [0.3, 0.36], [0.21, 0.42], [0.12, 0.46], [0.05, 0.52], [0.035, 0.6], [0.0, 0.6]], PIRINC, 40, "metal")
	o.kur(n)


## Sarkacın salınım alanını çeviren alçak pirinç korkuluk (iki ucu yuvarlak): c zeminde orta, x yarım boy, r uç yarıçapı
static func sarkac_korkuluk(b: Node3D, c: Vector3, x: float, r: float) -> void:
	var o := Ofis.new()
	var iz := PackedVector3Array()
	for s: float in [1.0, -1.0]:
		for k in 13:
			var a := -PI * 0.5 + PI * k / 12.0
			iz.append(c + Vector3(s * (x + cos(a) * r), 0, s * sin(a) * r))
	for i in iz.size():
		var p := iz[i]
		var q := iz[(i + 1) % iz.size()]
		o.boru(p + Vector3(0, 0.62, 0), q + Vector3(0, 0.62, 0), 0.020, PIRINC, "metal", 12)
		o.boru(p + Vector3(0, 0.34, 0), q + Vector3(0, 0.34, 0), 0.011, PIRINC_K, "metal", 8)
	for i: int in [0, 4, 8, 12, 13, 17, 21, 25]:
		o.torna(_t(iz[i]), [[0.055, 0.0], [0.055, 0.012], [0.030, 0.030], [0.016, 0.050], [0.016, 0.585], [0.026, 0.600], [0.026, 0.640], [0.012, 0.655], [0.0, 0.660]], PIRINC, 16, "metal")
	o.golge(c, 0.0, x * 2.0 + r, r * 2.0, 0.3, 0.12)
	o.kur(b)


# ---------------------------------------------------------------- uçan makine

## Gövde: ağaç kaburgalı iğ, pilot askısı, kuyruk yelpazesi. Kanatlar kanat() ile menteşelere
static func ucan(n: Node3D) -> void:
	var o := Ofis.new()
	var ag := Color("7a5230")
	for k in 7:
		var z := -0.85 + k * 0.28
		var r := 0.2 * sin(PI * clampf((k + 1.2) / 8.4, 0.0, 1.0)) + 0.03
		o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, z)), [[r - 0.012, -0.01], [r + 0.008, -0.01], [r + 0.008, 0.01], [r - 0.012, 0.01], [r - 0.012, -0.01]], ag, 20)
		if k < 6:
			var r2 := 0.2 * sin(PI * clampf((k + 2.2) / 8.4, 0.0, 1.0)) + 0.03
			for i in 8:
				var a := TAU * i / 8.0
				o.boru(Vector3(cos(a) * r, sin(a) * r, z), Vector3(cos(a) * r2, sin(a) * r2, z + 0.28), 0.008, ag.lightened(0.1), "mat", 5)
	o.boru(Vector3(0, 0.0, -1.35), Vector3(0, 0.0, 0.95), 0.016, ag.darkened(0.2), "mat", 7)
	o.kutu(_t(Vector3(0, -0.12, 0.05)), Vector3(0.2, 0.03, 0.7), 0.01, Color("8a4a30"))
	for z: float in [-0.25, 0.35]:
		o.boru(Vector3(-0.1, -0.12, z), Vector3(-0.1, 0.12, z), 0.006, Color("3a2a1c"), "mat", 5)
		o.boru(Vector3(0.1, -0.12, z), Vector3(0.1, 0.12, z), 0.006, Color("3a2a1c"), "mat", 5)
	o.torna(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0.04, -0.02, 0.62)), [[0.12, 0.0], [0.14, 0.0], [0.14, 0.02], [0.12, 0.02], [0.12, 0.0]], PIRINC, 20, "metal")
	o.kur(n)
	n.add_child(_bez(Vector3(0, 0, -0.95), Vector3(0, 0, -1), 0.62, -0.62, 0.62, 4))


static func kanat(n: Node3D, sx: float) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var U := 30
	var V := 7
	var on := func(u: float) -> Vector3: return Vector3(sx * 1.95 * u, 0.16 * sin(u * PI * 0.8), 0.32 + 0.16 * sin(u * PI) - 0.34 * u * u)
	var nok := func(u: float, v: float) -> Vector3:
		var p: Vector3 = on.call(u)
		var dil := absf(sin(u * PI * 5.0))
		var c := (1.05 * (1.0 - 0.62 * u * u)) * (1.0 - 0.13 * dil)
		return p + Vector3(0, -0.075 * dil * sin(v * PI * 0.75) - 0.03 * v, -c * v)
	for i in U:
		for j in V:
			var q: Array = [nok.call(float(i) / U, float(j) / V), nok.call(float(i + 1) / U, float(j) / V), nok.call(float(i + 1) / U, float(j + 1) / V), nok.call(float(i) / U, float(j + 1) / V)]
			var renk := Color("e9dcbc") if i % 6 > 0 and i % 6 < 5 else Color("d8c69c")
			for k: int in [0, 1, 2, 0, 2, 3]:
				s.set_color(renk)
				s.add_vertex(q[k])
	s.generate_normals()
	n.add_child(_bez_mi(s.commit()))
	var o := Ofis.new()
	for i in 14:
		o.boru(on.call(i / 14.0), on.call((i + 1) / 14.0), 0.017 - 0.008 * i / 14.0, Color("6a4526"), "mat", 7)
	for k in 6:
		var u := k / 5.0
		for j in 5:
			o.boru((nok.call(u, j / 5.0) as Vector3) + Vector3(0, 0.008, 0), (nok.call(u, (j + 1) / 5.0) as Vector3) + Vector3(0, 0.008, 0), 0.01 - 0.001 * j, Color("7a5230"), "mat", 6)
	for k in range(1, 5):
		o.boru(Vector3(0, 0.34, 0.1), on.call(k / 5.0), 0.004, Color("4a3a28"), "mat", 4)
	o.boru(Vector3(0, 0.0, 0.1), Vector3(0, 0.34, 0.1), 0.012, Color("6a4526"), "mat", 6)
	o.kur(n)


static func _bez_mi(m: Mesh) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Bez"
	mi.mesh = m
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.vertex_color_is_srgb = true
	mt.cull_mode = BaseMaterial3D.CULL_DISABLED
	mt.roughness = 0.95
	mt.backlight_enabled = true
	mt.backlight = Color(0.35, 0.3, 0.22)
	mi.material_override = mt
	mi.set_meta("birlesik", true)
	return mi


## Yelpaze bez (kuyruk): kökten d yönüne, a0..a1 açıları arasında n dilim
static func _bez(kok: Vector3, d: Vector3, r: float, a0: float, a1: float, n: int) -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in n * 6:
		var t0 := lerpf(a0, a1, float(i) / (n * 6))
		var t1 := lerpf(a0, a1, float(i + 1) / (n * 6))
		var r0 := r * (1.0 - 0.12 * absf(sin(PI * i / 6.0)))
		var r1 := r * (1.0 - 0.12 * absf(sin(PI * (i + 1) / 6.0)))
		for p: Vector3 in [kok, kok + d.rotated(Vector3.UP, t0) * r0, kok + d.rotated(Vector3.UP, t1) * r1]:
			s.set_color(Color("e9dcbc"))
			s.add_vertex(p)
	s.generate_normals()
	return _bez_mi(s.commit())


# ---------------------------------------------------------------- bobin, gramofon, ağaç, kum saati, saatler, ip

static func bobin(b: Node3D, cp: Vector3) -> void:
	var o := Ofis.new()
	o.agac = true
	o.torna(_t(cp), [[0.52, 0.0], [0.54, 0.05], [0.5, 0.09], [0.48, 0.22], [0.52, 0.26], [0.52, 0.3], [0.0, 0.3]], CEVIZ, 36)
	o.torna(_t(cp), [[0.505, 0.1], [0.51, 0.115], [0.5, 0.13]], PIRINC, 36, "metal")
	for k in 7:      # birincil sarım: huni gibi açılan bakır boru
		var r := 0.24 + k * 0.033
		o.torna(_t(cp + Vector3(0, 0.34 + k * 0.035, 0)), [[r, -0.012], [r + 0.012, 0.0], [r, 0.012], [r - 0.012, 0.0], [r, -0.012]], Color("c4753a"), 36, "parlak")
	for k in 4:
		var y := Basis(Vector3.UP, TAU * k / 4.0 + 0.4)
		o.kutu(Transform3D(y * Basis(Vector3.BACK, 0.85), cp + y * Vector3(0.34, 0.43, 0)), Vector3(0.36, 0.02, 0.03), 0.006, Color("d8d0c0"))
	var pr: Array = [[0.11, 0.3]]      # ikincil sarım: ince tel
	for k in 56:
		pr.append([0.118 if k % 2 == 0 else 0.111, 0.34 + k * 0.0225])
	o.torna(_t(cp), pr, Color("b0642e"), 28, "parlak")
	o.torna(_t(cp), [[0.13, 0.3], [0.13, 0.34], [0.115, 0.35]], Color("26282c"), 24, "parlak")
	o.torna(_t(cp), [[0.115, 1.58], [0.14, 1.6], [0.14, 1.64], [0.06, 1.66], [0.05, 1.72]], Color("26282c"), 24, "parlak")
	var hal: Array = []
	for k in 13:
		var a := TAU * k / 12.0 - PI * 0.5
		hal.append([0.27 + cos(a) * 0.095, 1.78 + sin(a) * 0.095])
	o.torna(_t(cp), hal, Color("c4c9d0"), 40, "parlak")
	o.torna(_t(cp), [[0.0, 1.76], [0.19, 1.77]], Color("9aa0a8"), 24, "parlak")
	o.torna(_t(cp), [[0.19, 1.79], [0.0, 1.8]], Color("9aa0a8"), 24, "parlak")
	o.torna(_t(cp), [[0.03, 1.79], [0.03, 1.87], [0.06, 1.885], [0.08, 1.91], [0.092, 1.945], [0.092, 1.98], [0.08, 2.012], [0.055, 2.037], [0.025, 2.05], [0.0, 2.052]], PIRINC, 32, "metal")
	_levha(o, cp + Vector3(0.0, 0, 0.75), 0.0)
	o.golge(cp, 0.0, 0.9, 0.9, 0.5, 0.2)
	o.kur(b)


## Ayaklı küçük levha (yüzü yaw yönüne): yazıyı Bureau koyar
static func _levha(o: Ofis, p: Vector3, yaw: float) -> void:
	o.torna(_t(p), [[0.13, 0.0], [0.13, 0.015], [0.05, 0.03], [0.018, 0.06], [0.014, 0.85]], PIRINC, 20, "metal")
	o.kutu(_t(p + Vector3(0, 1.0, 0), yaw), Vector3(0.44, 0.32, 0.035), 0.012, CEVIZ_K)
	o.kutu(_t(p + Vector3(0, 1.0, 0), yaw) * _t(Vector3(0, 0, 0.018)), Vector3(0.39, 0.27, 0.006), 0.002, Color("1c2030"))


static func gramofon(b: Node3D, gp: Vector3, disk: Node3D) -> void:
	var o := Ofis.new()
	o.agac = true
	o.kutu(_t(gp + Vector3(0, 0.735, 0)), Vector3(0.66, 0.035, 0.56), 0.012, CEVIZ)
	o.kutu(_t(gp + Vector3(0, 0.67, 0)), Vector3(0.56, 0.1, 0.46), 0.012, CEVIZ_K)
	for x: float in [-0.25, 0.25]:
		for z: float in [-0.2, 0.2]:
			o.torna(_t(gp + Vector3(x, 0, z)), [[0.02, 0.0], [0.03, 0.02], [0.018, 0.06], [0.026, 0.2], [0.032, 0.32], [0.02, 0.36], [0.034, 0.4], [0.028, 0.62]], CEVIZ_K, 14)
	o.kutu(_t(gp + Vector3(0, 0.775, 0)), Vector3(0.44, 0.045, 0.44), 0.015, CEVIZ_K)
	o.kutu(_t(gp + Vector3(0, 0.85, 0)), Vector3(0.38, 0.12, 0.38), 0.012, CEVIZ, "parlak")
	o.kutu(_t(gp + Vector3(0, 0.905, 0)), Vector3(0.42, 0.02, 0.42), 0.008, CEVIZ_K, "parlak")
	o.boru(gp + Vector3(0.19, 0.84, 0.05), gp + Vector3(0.27, 0.84, 0.05), 0.008, PIRINC, "metal", 7)
	o.boru(gp + Vector3(0.27, 0.84, 0.05), gp + Vector3(0.27, 0.76, 0.05), 0.007, PIRINC, "metal", 7)
	o.boru(gp + Vector3(0.27, 0.76, 0.05), gp + Vector3(0.32, 0.76, 0.05), 0.012, CEVIZ_K, "mat", 8)
	# kol ve borazan: boynu kıvrık, ağzı lale
	var ag := gp + Vector3(0.12, 1.0, -0.13)
	o.boru(gp + Vector3(0.15, 0.91, -0.15), ag, 0.012, PIRINC, "metal", 8)
	o.boru(ag, gp + Vector3(0.03, 0.945, 0.03), 0.009, PIRINC, "metal", 8)
	o.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), gp + Vector3(0.03, 0.945, 0.03)), [[0.03, -0.01], [0.03, 0.01], [0.0, 0.012]], PIRINC, 14, "metal")
	var yon := Basis(Vector3.UP, -0.9) * Basis(Vector3.RIGHT, 1.05)
	var pr: Array = []
	for k in 15:
		var t := k / 14.0
		pr.append([0.014 + 0.04 * t + 0.235 * pow(t, 3.4), t * 0.62])
	o.torna(Transform3D(yon, ag), pr, Color("a8782e"), 32, "parlak")
	var ic: Array = []
	for k in 15:
		var e: Array = pr[14 - k]
		ic.append([maxf(float(e[0]) - 0.004, 0.0), e[1]])
	o.torna(Transform3D(yon, ag), ic, Color("6a2226"), 32, "parlak")
	_levha(o, gp + Vector3(-0.62, 0, 0.3), -PI * 0.5)
	o.golge(gp, 0.0, 0.56, 0.46, 0.45, 0.15)
	o.kur(b)
	var d := Ofis.new()
	d.torna(_t(Vector3.ZERO), [[0.155, -0.004], [0.155, 0.002], [0.05, 0.003]], Color("16161a"), 36, "parlak")
	for k in 7:
		d.torna(_t(Vector3.ZERO), [[0.06 + k * 0.013, 0.003], [0.062 + k * 0.013, 0.0038], [0.064 + k * 0.013, 0.003]], Color("2c2c32"), 36, "parlak")
	d.torna(_t(Vector3.ZERO), [[0.05, 0.0035], [0.0, 0.004]], Color("b3262d"), 24)
	d.kutu(_t(Vector3(0.025, 0.0045, 0)), Vector3(0.03, 0.001, 0.008), 0.0004, Color("f0e4c0"))
	d.kur(disk)


static func saksi(b: Node3D, tp: Vector3) -> void:
	var o := Ofis.new()
	o.torna(_t(tp), [[0.3, 0.0], [0.33, 0.03], [0.36, 0.2], [0.42, 0.42], [0.41, 0.46], [0.47, 0.47], [0.48, 0.56], [0.44, 0.58], [0.41, 0.53], [0.0, 0.53]], Color("a5563a"), 36)
	for k in 14:
		var y := Basis(Vector3.UP, TAU * k / 14.0)
		o.torna(Transform3D(y * Basis(Vector3.BACK, -1.4), tp + y * Vector3(0.375, 0.28, 0)), [[0.05, 0.0], [0.035, 0.02], [0.0, 0.026]], Color("b8684a"), 12)
	o.torna(_t(tp + Vector3(0, 0.532, 0)), [[0.4, 0.0], [0.2, 0.03], [0.0, 0.04]], Color("3a2a1e"), 24)
	o.golge(tp, 0.0, 0.7, 0.7, 0.5, 0.2)
	o.kur(b)
	Scenery.BitkiKit.ornek(b, "cinar", tp + Vector3(0, 0.5, 0), 2.35, 0, 0.6)


static func kum_kasa(b: Node3D, hp: Vector3) -> void:
	var o := Ofis.new()
	o.agac = true
	for y: float in [0.0, 2.2]:
		o.torna(_t(hp + Vector3(0, y, 0)), [[0.52, 0.0], [0.56, 0.03], [0.56, 0.06], [0.5, 0.09], [0.48, 0.11], [0.0, 0.11]], CEVIZ, 36)
		o.torna(_t(hp + Vector3(0, y + 0.045, 0)), [[0.558, -0.012], [0.57, 0.0], [0.558, 0.012]], PIRINC, 36, "metal")
	o.torna(_t(hp + Vector3(0, 2.31, 0)), [[0.2, 0.0], [0.14, 0.05], [0.05, 0.08], [0.06, 0.13], [0.0, 0.17]], PIRINC, 24, "metal")
	for k in 4:
		var a := TAU * k / 4.0 + 0.4
		o.torna(_t(hp + Vector3(cos(a) * 0.43, 0.1, sin(a) * 0.43)), [[0.035, 0.0], [0.045, 0.05], [0.025, 0.12], [0.03, 0.5], [0.045, 0.85], [0.028, 0.92], [0.055, 1.05], [0.028, 1.18], [0.045, 1.25], [0.03, 1.6], [0.025, 1.98], [0.045, 2.05], [0.035, 2.1]], CEVIZ_K, 18)
	o.golge(hp, 0.0, 0.9, 0.9, 0.5, 0.2)
	o.kur(b)


static func kum_cam(n: Node3D) -> void:
	var o := Ofis.new()
	var pr: Array = []
	for k in 33:
		var y := -0.98 + k * 0.06125
		var t := absf(y) / 0.98
		pr.append([0.028 + 0.33 * pow(sin(PI * clampf(t * 0.74, 0.0, 1.0)), 1.25) if t > 0.03 else 0.028, y])
	o.torna(_t(Vector3.ZERO), pr, Color(0.82, 0.93, 1.0, 0.2), 32, "cam")
	o.torna(_t(Vector3.ZERO), [[0.05, -0.02], [0.055, 0.0], [0.05, 0.02]], PIRINC, 20, "metal")
	o.kur(n)


static func kum(n: Node3D, ust: bool) -> void:
	var o := Ofis.new()
	if ust:
		o.torna(_t(Vector3.ZERO), [[0.0, 0.0], [0.03, 0.02], [0.12, 0.16], [0.24, 0.36], [0.3, 0.52], [0.0, 0.46]], Color("e0b468"), 28)
	else:
		o.torna(_t(Vector3.ZERO), [[0.0, 0.02], [0.24, 0.02], [0.3, 0.14], [0.31, 0.22], [0.16, 0.42], [0.0, 0.56]], Color("e0b468"), 28)
	o.kur(n)


static func duvar_saati(b: Node3D, c: Vector3, kol: Node3D, i: int) -> void:
	var o := Ofis.new()
	o.agac = true
	var y := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), c + Vector3(0, 0, -0.03))
	o.torna(y, [[0.6, 0.0], [0.62, 0.04], [0.6, 0.075], [0.55, 0.085], [0.52, 0.06], [0.505, 0.05]], [PIRINC, Color("a9743a"), Color("b9bcc0"), PIRINC, Color("8a5a34")][i], 44, "parlak")
	o.torna(y, [[0.51, 0.048], [0.0, 0.05]], Color("f3eddc"), 44)
	o.torna(y, [[0.4, 0.0505], [0.395, 0.0515], [0.39, 0.0505]], Color("8a7a5a"), 44)
	for k in 60:
		var a := TAU * k / 60.0
		var bes := k % 5 == 0
		o.kutu(Transform3D(Basis(Vector3.BACK, a), c + Vector3(-sin(a), cos(a), 0) * (0.44 if bes else 0.46) + Vector3(0, 0, 0.022)), Vector3(0.022 if bes else 0.007, 0.085 if bes else 0.03, 0.004), 0.001, Color("1c1a18"))
	o.kur(b)
	var h := Ofis.new()
	h.kutu(_t(Vector3(0, 0.15, -0.012)), Vector3(0.026, 0.42, 0.006), 0.002, Color("1a1a1a"))
	h.kutu(_t(Vector3(0, 0.33, -0.012)), Vector3(0.05, 0.05, 0.006), 0.002, Color("1a1a1a"))
	h.kutu(Transform3D(Basis(Vector3.BACK, 2.1), Vector3(0, 0, -0.006)) * _t(Vector3(0, 0.1, 0)), Vector3(0.036, 0.3, 0.006), 0.002, Color("1a1a1a"))
	h.torna(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0, -0.01)), [[0.035, 0.0], [0.03, 0.012], [0.0, 0.016]], PIRINC, 16, "metal")
	h.kur(kol)


## Kadife ip: pirinç ayaklar, sarkan kırmızı halat; ayaklar p listesinde, k. ile k−1. arasında ip (0'dan önce yok)
static func ip(b: Node3D, p: Array) -> void:
	var o := Ofis.new()
	for q: Vector3 in p:
		o.torna(_t(q), [[0.17, 0.0], [0.175, 0.02], [0.13, 0.04], [0.04, 0.06], [0.022, 0.1], [0.022, 0.9], [0.035, 0.92], [0.035, 0.96], [0.022, 0.98], [0.045, 1.01], [0.045, 1.05], [0.02, 1.08], [0.0, 1.085]], PIRINC, 22, "metal")
		o.golge(q, 0.0, 0.26, 0.26, 0.4, 0.1)
	for k in range(1, p.size()):
		D.tel(o, (p[k - 1] as Vector3) + Vector3(0, 0.94, 0), (p[k] as Vector3) + Vector3(0, 0.94, 0), 0.2, 0, 0.022, Color("8a1826"))
	o.kur(b)


## Sarmal maketin masası: oymalı ayak, kalın ceviz tabla, çuha, pirinç kenar
static func maket_masasi(b: Node3D, c: Vector3) -> void:
	var o := Ofis.new()
	o.agac = true
	o.torna(_t(c), [[1.24, 0.0], [1.26, 0.07], [1.18, 0.12], [1.12, 0.16], [1.1, 0.72], [1.18, 0.78], [1.28, 0.84], [1.3, 0.9]], CEVIZ_K, 64)
	for k in 16:
		var y := Basis(Vector3.UP, TAU * (k + 0.5) / 16.0)
		o.kutu(Transform3D(y, c + y * Vector3(1.1, 0.44, 0)), Vector3(0.05, 0.48, 0.34), 0.015, CEVIZ)
		o.kutu(Transform3D(y, c + y * Vector3(1.125, 0.44, 0)), Vector3(0.02, 0.36, 0.22), 0.008, Color("26304e"))
		var z := Basis(Vector3.UP, TAU * k / 16.0)
		o.torna(_t(c + z * Vector3(1.13, 0.16, 0)), [[0.035, 0.0], [0.028, 0.05], [0.032, 0.3], [0.028, 0.52], [0.038, 0.57]], CEVIZ, 12)
	o.torna(_t(c), [[1.3, 0.9], [1.6, 0.9], [1.64, 0.93], [1.63, 0.965], [1.6, 0.975], [1.52, 0.977]], CEVIZ, 64, "parlak")
	o.torna(_t(c), [[1.53, 0.976], [1.515, 0.984], [1.5, 0.976]], PIRINC, 64, "metal")
	o.torna(_t(c), [[1.505, 0.976], [0.0, 0.976]], Color("26304e"), 48)
	o.torna(_t(c), [[0.16, 0.976], [0.13, 1.02], [0.06, 1.06], [0.05, 1.3], [0.075, 1.33], [0.05, 1.36], [0.045, 2.0], [0.08, 2.05], [0.03, 2.12], [0.03, 2.16]], PIRINC, 24, "metal")
	o.golge(c, 0.0, 2.3, 2.3, 0.5, 0.5)
	o.kur(b)


## Eğik müze levhası (yüzü ipin dışındaki okuyana, −45°), yazıyı Bureau koyar
static func egik_levha(b: Node3D, sp: Vector3) -> void:
	var o := Ofis.new()
	o.torna(_t(sp), [[0.17, 0.0], [0.17, 0.02], [0.06, 0.04], [0.022, 0.08], [0.018, 1.02]], PIRINC, 20, "metal")
	var y := Basis.from_euler(Vector3(deg_to_rad(-15.0), deg_to_rad(-45.0), 0))
	o.kutu(Transform3D(y, sp + Vector3(0, 1.1, 0) - y.z * 0.02), Vector3(0.56, 0.38, 0.04), 0.014, CEVIZ_K)
	o.kutu(Transform3D(y, sp + Vector3(0, 1.1, 0) - y.z * 0.002), Vector3(0.5, 0.32, 0.01), 0.003, Color("1d2f52"))
	o.kur(b)


static func halka(n: Node3D, r: float, egim: Vector3) -> void:
	var o := Ofis.new()
	var pr: Array = [[r - 0.035, -0.02], [r + 0.035, -0.02], [r + 0.035, 0.02], [r - 0.035, 0.02], [r - 0.035, -0.02]]
	var y := Transform3D(Basis.from_euler(egim * PI / 180.0), Vector3.ZERO)
	o.torna(y, pr, PIRINC, 72, "metal")
	for k in 36:
		var z := y * Transform3D(Basis(Vector3.UP, TAU * k / 36.0), Vector3.ZERO)
		o.kutu(z * _t(Vector3(r + 0.045, 0, 0)), Vector3(0.03 if k % 3 else 0.07, 0.02, 0.012), 0.003, PIRINC_K, "metal")
	o.kur(n)


## Elle çizilmiş haritalı yerküre (kutup ekseni düğümün y'si)
static func yerkure(n: Node3D, r: float) -> void:
	var mi := MeshInstance3D.new()
	mi.name = "Yerkure"
	var sm := SphereMesh.new()
	sm.radius = r
	sm.height = r * 2.0
	sm.radial_segments = 40
	sm.rings = 20
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/art/desen/dunya_antika.jpg")
	m.roughness = 0.45
	m.emission_enabled = true
	m.emission_texture = m.albedo_texture
	m.emission_energy_multiplier = 0.18
	mi.material_override = m
	mi.set_meta("birlesik", true)
	n.add_child(mi)
	var o := Ofis.new()
	o.torna(_t(Vector3.ZERO), [[0.012, -r - 0.05], [0.012, -r + 0.01]], PIRINC, 10, "metal")
	o.torna(_t(Vector3.ZERO), [[0.012, r - 0.01], [0.012, r + 0.04], [0.02, r + 0.05], [0.0, r + 0.07]], PIRINC, 10, "metal")
	o.kur(n)


## Bobinden çıkan kırık şimşek kolu (−z'ye uzanır); yönünü ve görünürlüğünü Bureau değiştirir
static func simsek(b: Node3D, p: Vector3, boy: float, tohum: int) -> MeshInstance3D:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + tohum
	var kollar: Array = [[Vector3.ZERO, Vector3(0, 0, -1), boy, 0.011]]
	while not kollar.is_empty():
		var k: Array = kollar.pop_back()
		var q: Vector3 = k[0]
		var n := 7 if k[3] > 0.008 else 4
		for i in n:
			var yan := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), 0) * 0.42
			var r: Vector3 = q + ((k[1] as Vector3) + yan).normalized() * float(k[2]) / n
			var e0: float = k[3] * (1.0 - 0.75 * i / n)
			var e1: float = k[3] * (1.0 - 0.75 * (i + 1) / n)
			for u: Vector3 in [Vector3.RIGHT, Vector3.UP]:
				for v: Vector3 in [q - u * e0, q + u * e0, r + u * e1, q - u * e0, r + u * e1, r - u * e1]:
					s.add_vertex(v)
			if n == 7 and i in [2, 4]:
				kollar.append([r, ((k[1] as Vector3) + yan * 2.4).normalized(), boy * 0.32, 0.006])
			q = r
	var mi := MeshInstance3D.new()
	mi.name = "Simsek"
	mi.mesh = s.commit()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = Color(1.0, 0.94, 1.0)
	m.emission_enabled = true
	m.emission = Color("b48cff")
	m.emission_energy_multiplier = 2.4
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = p
	mi.set_meta("no_bake", true)
	b.add_child(mi)
	return mi
