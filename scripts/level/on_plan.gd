extends RefCounted
## Ordugâh ön planı (kör oylama 3: "karenin alt yarısı boş, lekeli toprak"). Yürünen yerin hemen yanına konan alçak yerleşim;
## 24o, 28o, 43o, 8y ve ordugâhın öbür bölümleri aynısını kullanır:
##   patika(p, yol, gy, tohum)            çiğnenmiş açık toprak bant, üstünde ayak ve nal izi, kenarında ezik saman
##   mola(p, q, yon, gy, tohum, kisi)     sönmüş ocak başında kilime oturmuş er(ler), ortada ekmek, kâse, testi
##   cadir_yeri(p, q, yon, gy, tohum)     sökülmüş çadır: yerde duran kazıklar ve ipleri, dürülmüş bez, direkler, tokmak
##   yuk(p, q, yon, gy, tohum)            indirilmiş yük: çuval, sandık, soğan sepeti, hasır, ip
## q: (x, z); yon: yerel +z'nin baktığı yön (radyan); gy(x, z) → zemin y.

const Mutfak := preload("res://scripts/level/mutfak.gd")
const OvaYolu := preload("res://scripts/level/ova_yolu.gd")
const UZAK := 70.0


static func _kok(p: Node3D, ad: String, q: Vector2, yon: float, gy: Callable) -> Array:
	var g := Node3D.new()
	g.name = ad
	var y0 := float(gy.call(q.x, q.y))
	g.position = Vector3(q.x, y0, q.y)
	g.rotation.y = yon
	g.set_meta("no_walk", true)
	p.add_child(g, true)
	var c := cos(yon)
	var s := sin(yon)
	return [g, func(x: float, z: float) -> float: return float(gy.call(q.x + x * c + z * s, q.y - x * s + z * c)) - y0]


static func _uzak(g: Node3D) -> void:
	for n in g.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if gi.visibility_range_end <= 0.0:
			gi.visibility_range_end = UZAK


static func _v(yl: Callable, x: float, z: float, h := 0.0) -> Vector3:
	return Vector3(x, float(yl.call(x, z)) + h, z)


## Yatık hasır rulosu (modelin uzun ekseni y: kutusuna uzatılınca yan duran yassı bir diske dönüyordu). c: ekseninin ortası
static func _hasir(g: Node3D, c: Vector3, boy: float, r: float, derece: float) -> void:
	var y := Vector3(sin(deg_to_rad(derece)), 0, cos(deg_to_rad(derece))) * boy * 0.5
	Mutfak.coklu(g, "esya/el/esya_hasir_rulo", [Mutfak.direk(c - y, c + y, r, 0.6)])


static func patika(p: Node3D, yol: Array, gy: Callable, tohum := 1, nal := true) -> void:
	if not Mutfak.acik() or yol.size() < 2:
		return
	var c := Curve3D.new()
	for i in yol.size():
		var v: Vector2 = yol[i]
		var t: Vector2 = ((yol[mini(i + 1, yol.size() - 1)] as Vector2) - (yol[maxi(i - 1, 0)] as Vector2)) * 0.22
		c.add_point(Vector3(v.x, 0, v.y), Vector3(-t.x, 0, -t.y), Vector3(t.x, 0, t.y))
	var pts := c.tessellate_even_length(5, 0.55)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nz := OvaYolu._nz()
	for s: Array in [[0.0, 2.1, Color("8f7650"), 0.30], [0.12, 1.15, Color("a88c62"), 0.42], [-0.1, 0.62, Color("b59a70"), 0.34]]:
		OvaYolu._bant(st, pts, 0, pts.size() - 1, s[0], s[1], s[2], s[3], nz, gy, tohum, Callable())
	OvaYolu._yumusak(p, st, "OnPatika", pts[pts.size() / 2])
	var yz: Array = []
	for i in range(0, pts.size(), 3):
		yz.append(pts[i])
	Nature.trail(p, yz, "footprint", gy, 0.62, tohum * 7 + 1, 0.42)
	if nal:
		Nature.trail(p, yz, "hoofprint", gy, 1.15, tohum * 7 + 2, 0.5)


static func mola(p: Node3D, q: Vector2, yon: float, gy: Callable, tohum := 1, kisi := 2) -> Node3D:
	if not Mutfak.acik():
		return null
	var k := _kok(p, "OnMola", q, yon, gy)
	var g: Node3D = k[0]
	var yl: Callable = k[1]
	var ay := 1.0 if tohum % 2 == 0 else -1.0
	var o := Node3D.new()
	o.position = _v(yl, ay * 1.15, -0.55)
	g.add_child(o)
	Mutfak.yer_ocagi(o, 0.34, tohum % 90, false)
	Mutfak.kati(g, Vector3(0.7, 0.3, 0.7), o.position + Vector3(0, 0.15, 0))
	GModel.koy(g, "ordugah_kilim_yatak", _v(yl, -ay * 0.35, -0.1, 0.012), 12.0 * ay, {"ayak": Vector2(1.7, 1.15), "kat": "kumas", "doygunluk": 0.7})
	# Kilimin ortası: bez üstünde ekmek, iki kâse, testi
	var b := Mutfak.Boya.new()
	Mutfak.somun(b, _v(yl, -ay * 0.38, 0.02, 0.03), tohum * 1.1, 0.72)
	Mutfak.somun(b, _v(yl, -ay * 0.16, -0.16, 0.03), tohum * 0.7, 0.6)
	b.kur(g, "OnEkmek")
	Mutfak.esya(g, "esya/el/esya_corba_kasesi", _v(yl, -ay * 0.62, -0.1, 0.03), Vector3(0.17, 0.07, 0.17), 30.0)
	Mutfak.esya(g, "esya/el/esya_corba_kasesi", _v(yl, -ay * 0.1, 0.24, 0.03), Vector3(0.17, 0.07, 0.17), 140.0)
	Mutfak.esya(g, "esya/el/esya_testi", _v(yl, -ay * 1.35, -0.75), Vector3(0.22, 0.38, 0.22), tohum * 40.0)
	_hasir(g, _v(yl, -ay * 1.15, 0.85, 0.13), 1.0, 0.13, 70.0 + tohum * 9.0)
	Nature.ground_detail(g, Rect2(-1.9, -1.2, 3.8, 2.7), "straw", 6.0, tohum, yl)
	var tur: Array = [Scenery._H_ISCI, Scenery._H_YESIL, Scenery._H_AZAP, Scenery._H_KIRMIZI]
	var l: Array = []
	for i in mini(kisi, 3):
		var y: Vector2 = [Vector2(-ay * 1.25, -0.15), Vector2(ay * 0.42, 0.55), Vector2(-ay * 0.35, -1.15)][i]
		var ba := Vector2(-ay * 0.35, -0.05) - y
		l.append(OvaYolu._kisi(_v(yl, y.x, y.y), atan2(ba.x, ba.y) + [0.25, -0.3, 0.1][i], tur[(tohum + i * 3) % 4], "sit_ground"))
	if not l.is_empty():
		OvaYolu._kisiler(g, l)
	_uzak(g)
	return g


static func cadir_yeri(p: Node3D, q: Vector2, yon: float, gy: Callable, tohum := 1) -> Node3D:
	if not Mutfak.acik():
		return null
	var k := _kok(p, "OnCadirYeri", q, yon, gy)
	var g: Node3D = k[0]
	var yl: Callable = k[1]
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum * 71
	# Kazıklar hâlâ çakılı; ipleri çözülmüş, yere serili
	var kz: Array = []
	for i in 7:
		var a := TAU * (i + rn.randf_range(-0.18, 0.18)) / 7.0 + 0.3
		var r := rn.randf_range(1.75, 2.0)
		var d := Vector3(cos(a), 0, sin(a))
		var ayak := _v(yl, d.x * r, d.z * r)
		kz.append(Mutfak.direk(ayak + d * -0.05 + Vector3(0, -0.12, 0), ayak + d * 0.09 + Vector3(0, 0.26, 0), 0.04, i * 1.3))
		if i % 3 == 2:
			continue
		var yol: Array = [ayak + d * 0.05 + Vector3(0, 0.17, 0), ayak - d * 0.1 + Vector3(0, 0.05, 0)]
		var yan := Vector3(-d.z, 0, d.x) * (1.0 if i % 2 == 0 else -1.0)
		for j in 7:
			var t := (j + 1) / 7.0
			var n := ayak - d * (0.1 + 0.85 * t) + yan * (0.22 * sin(t * 5.0 + i) + 0.25 * t)
			n.y = float(yl.call(n.x, n.z)) + 0.014
			yol.append(n)
		var h := MeshInstance3D.new()
		h.mesh = Stage.rope_mesh(yol, 0.013, Color("b59a68"))
		h.material_override = Stage.rope_material()
		g.add_child(h)
	Mutfak.coklu(g, "esya/el/esya_kazik", kz)
	# Dürülmüş çadır bezi (iki yerinden bağlı) ve direkleri
	var bez := _v(yl, 0.15, -0.35, 0.2)
	Mutfak.coklu(g, "esya/el/esya_hasir_rulo", [Mutfak.direk(bez - Vector3(0.85, 0.0, 0.16), bez + Vector3(0.85, 0.0, 0.16), 0.2, 0.6)], {"ton": Color(1.12, 1.08, 1.0), "doygunluk": 0.35})
	for s: float in [-0.45, 0.42]:
		var ek := Vector3(0.85, 0, 0.16).normalized()
		var yn := Vector3.UP.cross(ek)
		var hal: Array = []
		for j in 25:
			var a := TAU * j / 12.0
			hal.append(bez + ek * (s + 0.05 * j / 24.0) + (Vector3.UP * sin(a) + yn * cos(a)) * 0.208)
		var bag := MeshInstance3D.new()
		bag.mesh = Stage.rope_mesh(hal, 0.013, Color("9c7f50"))
		bag.material_override = Stage.rope_material()
		g.add_child(bag)
	var dr: Array = []
	for i in 3:
		var z := 0.18 + i * 0.105
		dr.append([_v(yl, -0.95 + i * 0.07, z + 0.05, 0.045), _v(yl, 1.0 + i * 0.05, z + 0.22, 0.045), 0.042])
	dr.append([_v(yl, -0.85, 0.27, 0.125), _v(yl, 1.05, 0.45, 0.125), 0.042])
	Mutfak.direkler(g, dr, Color("8a6844"), tohum + 3)
	Mutfak.coklu(g, "esya_tokmak", [Mutfak.direk(_v(yl, 1.25, -0.5, 0.06), _v(yl, 1.45, -0.05, 0.09), 0.075, 0.3)])
	Nature.ground_detail(g, Rect2(-1.6, -1.5, 3.2, 3.0), "straw", 9.0, tohum + 2, yl)      # çadırın yatak samanı
	_uzak(g)
	return g


static func yuk(p: Node3D, q: Vector2, yon: float, gy: Callable, tohum := 1) -> Node3D:
	if not Mutfak.acik():
		return null
	var k := _kok(p, "OnYuk", q, yon, gy)
	var g: Node3D = k[0]
	var yl: Callable = k[1]
	var ay := 1.0 if tohum % 2 == 0 else -1.0
	for s: Array in [[-0.5, -0.2, 1.0, 20.0], [0.02, -0.42, 0.92, 95.0], [-0.2, 0.28, 0.86, 160.0]]:
		Mutfak.cuval(g, _v(yl, ay * float(s[0]), s[1]), Vector3(0.58, 0.54, 0.5) * float(s[2]), s[3])
	Mutfak.cuval(g, _v(yl, -ay * 0.22, -0.3, 0.46), Vector3(0.62, 0.3, 0.44), 60.0)
	var sy := _v(yl, ay * 0.85, -0.3)
	Mutfak.sandik(g, sy, Vector3(0.95, 0.5, 0.56), 14.0 * ay)
	Mutfak.esya(g, "esya_sepet", _v(yl, ay * 0.55, 0.52), Vector3(0.5, 0.34, 0.5), tohum * 31.0)
	var b := Mutfak.Boya.new()
	Mutfak.sepet_dolu(b, _v(yl, ay * 0.55, 0.52), 0.5, 0.34, tohum % 2)
	b.kur(g, "OnSebze")
	_hasir(g, _v(yl, ay * 0.85, -0.3, 0.75), 0.9, 0.12, 14.0 * ay + 90.0)
	load("res://scripts/level/donanma.gd").kangal(g, _v(yl, -ay * 0.75, 0.62, 0.01), 0.2, 3, 0.02)
	Mutfak.kati(g, Vector3(1.0, 0.7, 0.9), _v(yl, -ay * 0.25, -0.1, 0.35))
	Mutfak.kati(g, Vector3(0.95, 0.5, 0.56), sy + Vector3(0, 0.25, 0), 14.0 * ay)
	Nature.ground_detail(g, Rect2(-1.4, -0.9, 2.8, 2.1), "straw", 7.0, tohum + 5, yl)
	_uzak(g)
	return g
