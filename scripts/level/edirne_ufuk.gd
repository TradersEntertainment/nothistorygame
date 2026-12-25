extends RefCounted
## Edirne'nin karlı ufku (34o, Ocak 1453): Üç Şerefeli Cami (1438–47) ve yapımı süren Yeni Saray. class_name YOK: preload ile.
## Düz kutu, küre ve silindirdiler. Şimdi: altıgen kasnaklı büyük kubbe, dört yan kubbe, revaklı avlu, pencere sıraları; dört ayrı
## minare (üç şerefeli zikzak kuşaklı, burmalı, baklavalı, düz), kurşun külah ve alem; sarayda mazgallı duvar, külahlı burçlar,
## Cihannüma kulesi ve yapı iskelesi. Hepsi tek ağ, tek çizim. Uzak dekor: çarpışmasız, gölgesiz.

const TAS := Color("d2c8b2")
const TAS_K := Color("b3a78e")
const KURSUN := Color("77828e")
const KAR := Color("e4eaf0")
const KIZIL := Color("9c5a46")
const CAM := Color("4a4640")


class Ag:
	var st := SurfaceTool.new()

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func uc(a: Vector3, b: Vector3, c: Vector3, nn: Vector3, ra: Color, rb: Color, rc: Color, na := Vector3.ZERO, nb := Vector3.ZERO, nc := Vector3.ZERO) -> void:
		if (b - a).cross(c - a).dot(nn) > 0.0:      # Godot ön yüzü saat yönü
			var t := b
			b = c
			c = t
			var tr := rb
			rb = rc
			rc = tr
			var tn := nb
			nb = nc
			nc = tn
		for q: Array in [[a, ra, na], [b, rb, nb], [c, rc, nc]]:
			st.set_normal(q[2] if q[2] != Vector3.ZERO else nn)
			st.set_color(q[1])
			st.add_vertex(q[0])

	func dort(a: Vector3, b: Vector3, c: Vector3, d: Vector3, nn: Vector3, alt: Color, ust: Color) -> void:
		uc(a, b, c, nn, alt, alt, ust)
		uc(a, c, d, nn, alt, ust, ust)

	## Dik prizma: taban köşeleri (xz), y0..y1; altı koyu, üstü açık (duvar dibi gölgesi); üstü karla örtülü
	func prizma(k: Array, y0: float, y1: float, renk: Color, ust: Color) -> void:
		var m := Vector3.ZERO
		for p: Vector2 in k:
			m += Vector3(p.x, 0, p.y)
		m /= k.size()
		for i in k.size():
			var p: Vector2 = k[i]
			var q: Vector2 = k[(i + 1) % k.size()]
			var nn := Vector3(q.y - p.y, 0, p.x - q.x).normalized()
			if nn.dot(Vector3(p.x, 0, p.y) - m) < 0.0:
				nn = -nn
			dort(Vector3(p.x, y0, p.y), Vector3(q.x, y0, q.y), Vector3(q.x, y1, q.y), Vector3(p.x, y1, p.y), nn, renk.darkened(0.16), renk)
			uc(Vector3(p.x, y1, p.y), Vector3(q.x, y1, q.y), Vector3(m.x, y1, m.z), Vector3.UP, ust, ust, ust)

	func kutu(c: Vector3, s: Vector3, renk: Color, ust := KAR) -> void:
		var h := s * 0.5
		prizma([Vector2(c.x - h.x, c.z - h.z), Vector2(c.x + h.x, c.z - h.z), Vector2(c.x + h.x, c.z + h.z), Vector2(c.x - h.x, c.z + h.z)], c.y - h.y, c.y + h.y, renk, ust)

	func cokgen(c: Vector3, r: float, n: int, y0: float, y1: float, renk: Color, don := 0.0) -> void:
		var k: Array = []
		for i in n:
			var a := TAU * i / n + don
			k.append(Vector2(c.x + cos(a) * r, c.z + sin(a) * r))
		prizma(k, y0, y1, renk, KAR)

	## Dönel yüzey: profil [[yarıçap, y, renk], …]; dis(açı, y) yarıçap çarpanı, boya(açı, y, renk) renk
	func torna(c: Vector3, pr: Array, seg: int, dis := Callable(), boya := Callable()) -> void:
		var hal: Array = []
		for p: Array in pr:
			var h: Array = []
			for i in seg + 1:
				var a := TAU * i / seg
				var r: float = p[0]
				if dis.is_valid():
					r *= float(dis.call(a, float(p[1])))
				var rk: Color = p[2]
				if boya.is_valid():
					rk = boya.call(a, float(p[1]), rk)
				h.append([c + Vector3(cos(a) * r, float(p[1]), sin(a) * r), rk])
			hal.append(h)
		for j in hal.size() - 1:
			var dr := float(pr[j][0]) - float(pr[j + 1][0])
			var dy := float(pr[j + 1][1]) - float(pr[j][1])
			var eg := Vector2(dy, dr).normalized() if Vector2(dy, dr).length() > 0.0001 else Vector2(1, 0)
			for i in seg:
				var a0 := TAU * i / seg
				var a1 := TAU * (i + 1) / seg
				var n0 := Vector3(cos(a0) * eg.x, eg.y, sin(a0) * eg.x)
				var n1 := Vector3(cos(a1) * eg.x, eg.y, sin(a1) * eg.x)
				var A: Array = hal[j][i]
				var B: Array = hal[j][i + 1]
				var C: Array = hal[j + 1][i + 1]
				var D: Array = hal[j + 1][i]
				var nn := (n0 + n1).normalized()
				uc(A[0], B[0], C[0], nn, A[1], B[1], C[1], n0, n1, n1)
				uc(A[0], C[0], D[0], nn, A[1], C[1], D[1], n0, n1, n0)

	## Kurşun kubbe: kasnak, saçak, yarım küreden biraz basık kabuk; sırtında kar, tepesinde alem
	func kubbe(c: Vector3, r: float, kasnak: float, seg := 28, alem := 2.2) -> void:
		var pr: Array = [[r * 1.03, 0.0, TAS_K], [r * 1.03, kasnak, TAS], [r * 1.09, kasnak + 0.12, TAS], [r * 1.09, kasnak + r * 0.05, TAS_K]]
		for i in 10:
			var a := PI * 0.5 * i / 9.0
			var k := smoothstep(0.35, 0.8, sin(a))
			pr.append([maxf(cos(a) * r, 0.02), kasnak + r * 0.05 + sin(a) * r * 0.82, KURSUN.darkened(0.12 * (1.0 - sin(a))).lerp(KAR, k * 0.85)])
		var ty := kasnak + r * 0.87
		var altin := Color("b8924a")
		pr.append_array([[alem * 0.05, ty, altin], [alem * 0.14, ty + alem * 0.22, altin], [alem * 0.04, ty + alem * 0.4, altin], [alem * 0.09, ty + alem * 0.55, altin], [0.01, ty + alem, altin]])
		torna(c, pr, seg, Callable(), func(a: float, y: float, rk: Color) -> Color:
			if y > kasnak + r * 0.06 and y < ty - 0.05:      # kurşun levha dikişleri ve rüzgârın savurduğu kar
				return rk.darkened(0.1 * float(int(a / TAU * seg + 0.5) % 2)).lerp(KAR, 0.35 * maxf(0.0, sin(a * 1.0 + 0.8)) * smoothstep(kasnak, ty, y))
			return rk)

	## Duvar yüzünde sivri kemerli pencere sırası. o: ilk pencerenin alt ortası, u: sıra yönü, nn: dış normal
	func pencere(o: Vector3, u: Vector3, nn: Vector3, adet: int, ara: float, w: float, h: float, renk := CAM) -> void:
		for i in adet:
			var p := o + u * (ara * i) + nn * 0.35
			var a := p - u * w * 0.5
			var b := p + u * w * 0.5
			var cc := b + Vector3.UP * h * 0.72
			var dd := a + Vector3.UP * h * 0.72
			dort(a, b, cc, dd, nn, renk.darkened(0.25), renk)
			uc(dd, cc, p + Vector3.UP * h, nn, renk, renk, renk)
			# söve: açık taş çerçeve
			for s: float in [-1.0, 1.0]:
				var e := p + u * s * (w * 0.5 + 0.18) + nn * 0.05
				dort(e - u * 0.18, e + u * 0.18, e + u * 0.18 + Vector3.UP * h * 0.78, e - u * 0.18 + Vector3.UP * h * 0.78, nn, TAS.lightened(0.18), TAS.lightened(0.22))


## tur: 0 zikzak (üç şerefeli), 1 burmalı, 2 baklavalı, 3 düz yivli
static func _minare(g: Ag, c: Vector3, h: float, serefe: int, tur: int) -> void:
	var r := 1.75 if serefe == 3 else 1.45
	# kaide: kare kürsü, pahlı geçiş
	g.kutu(c + Vector3(0, 9.0, 0), Vector3(r * 3.1, 18.0, r * 3.1), TAS_K)
	var pr: Array = [[r * 1.75, 18.0, TAS_K], [r * 1.12, 22.0, TAS]]
	var ys: Array = []
	for b in serefe:
		ys.append(h * (0.62 + b * 0.13) if serefe > 1 else h * 0.74)
	var y := 22.0
	var rr := r
	for s in serefe + 1:
		var yu: float = ys[s] if s < serefe else h
		var n := maxi(3, int((yu - y) / 1.1))
		for i in n + 1:
			pr.append([rr, lerpf(y, yu - (1.7 if s < serefe else 0.0), float(i) / n), TAS])
		if s < serefe:      # mukarnas konsol, döşeme, korkuluk
			var t := yu - 1.7
			pr.append_array([[rr * 1.12, t + 0.35, TAS_K], [rr * 1.3, t + 0.8, TAS], [rr * 1.5, t + 1.2, TAS_K], [rr * 1.68, t + 1.7, TAS.lightened(0.1)], [rr * 1.72, t + 2.9, TAS.lightened(0.16)],
				[rr * 1.6, t + 2.95, KAR], [rr * 1.55, t + 1.75, TAS_K.darkened(0.3)], [rr * 0.86, t + 1.8, KAR]])
			rr *= 0.86
			y = t + 1.85
	pr.append_array([[rr * 1.22, h + 0.1, TAS_K], [rr * 1.24, h + 0.5, KURSUN]])
	for i in 6:
		pr.append([rr * 1.2 * (1.0 - (i + 1) / 6.4), h + 0.5 + (i + 1) * 1.25, KURSUN.lerp(KAR, 0.1 * i)])
	pr.append_array([[0.12, h + 8.4, Color("b8924a")], [0.3, h + 8.9, Color("b8924a")], [0.02, h + 10.2, Color("b8924a")]])
	var govde := func(yy: float) -> bool: return yy > 22.0 and yy < h - 0.2
	var dis := func(a: float, yy: float) -> float:
		if not govde.call(yy):
			return 1.0
		return 1.0 + (0.075 * cos(a * 6.0 + yy * 0.33) if tur == 1 else 0.04 * cos(a * 8.0) if tur == 3 else 0.0)
	var boya := func(a: float, yy: float, rk: Color) -> Color:
		if not govde.call(yy) or rk != TAS:
			return rk
		var k := a / TAU
		match tur:
			0:
				var z := absf(fposmod(k * 6.0, 1.0) - 0.5) * 2.0
				return KIZIL if fposmod(yy / 4.4 + z * 0.5, 1.0) < 0.42 else TAS
			1:
				return TAS if cos(a * 6.0 + yy * 0.33) > -0.1 else KIZIL.lerp(TAS, 0.25)
			2:
				var p := fposmod(k * 6.0 + yy / 4.4, 1.0)
				var q := fposmod(k * 6.0 - yy / 4.4, 1.0)
				return KIZIL.lerp(TAS, 0.15) if absf(p - 0.5) + absf(q - 0.5) < 0.42 else TAS
		return TAS.darkened(0.12 * maxf(0.0, -cos(a * 8.0)))
	g.torna(c, pr, 24, dis, boya)


static func uc_serefeli(parent: Node3D, pos: Vector3) -> void:
	var g := Ag.new()
	# harim: enine dikdörtgen, güney yarısında (z −); önünde (z +) revaklı avlu
	g.kutu(Vector3(0, 6.5, -13.0), Vector3(60.0, 13.0, 25.0), TAS)
	g.kutu(Vector3(0, 13.4, -13.0), Vector3(61.0, 0.8, 26.0), TAS_K)      # saçak silmesi
	# büyük kubbe: altıgen kaide, payandalı kasnak
	g.cokgen(Vector3(0, 0, -13.0), 12.4, 6, 13.0, 17.2, TAS, PI / 6.0)      # harimin yarı derinliği 12,5: taşan köşelerin altı boştu
	g.cokgen(Vector3(0, 0, -13.0), 11.9, 12, 17.2, 20.2, TAS_K, 0.0)
	for i in 12:
		var a := TAU * i / 12.0
		g.cokgen(Vector3(cos(a) * 11.5, 0, -13.0 + sin(a) * 11.5), 0.9, 6, 14.0, 21.4, TAS.lightened(0.05))
	for i in 24:
		var a := TAU * (i + 0.5) / 24.0
		var nn := Vector3(cos(a), 0, sin(a))
		g.pencere(Vector3(0, 17.8, -13.0) + nn * 11.65, Vector3(-nn.z, 0, nn.x), nn, 1, 0.0, 1.0, 2.0)
	g.kubbe(Vector3(0, 19.6, -13.0), 11.0, 1.4, 36, 4.0)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-19.4, -6.6]:
			g.cokgen(Vector3(sx * 22.6, 0, z), 6.2, 8, 13.0, 14.8, TAS_K, PI / 8.0)
			g.kubbe(Vector3(sx * 22.6, 14.6, z), 5.5, 0.9, 20, 2.2)
	# ağırlık kuleleri (küçük kubbecikler)
	for sx: float in [-1.0, 1.0]:
		for z: float in [-24.0, -2.0]:
			g.cokgen(Vector3(sx * 13.6, 0, z), 1.6, 8, 13.0, 17.6, TAS)
			g.kubbe(Vector3(sx * 13.6, 17.5, z), 1.6, 0.2, 10, 1.0)
	# avlu: duvar ve revak kubbeleri
	g.kutu(Vector3(0, 4.6, 17.5), Vector3(60.0, 9.2, 36.0), TAS)
	g.kutu(Vector3(0, 9.4, 17.5), Vector3(60.8, 0.5, 36.8), TAS_K)
	for i in 9:
		var x := -26.6 + i * 6.65
		for z: float in [3.0, 32.0]:
			g.kubbe(Vector3(x, 9.4, z), 2.75, 0.5, 14, 1.1)
	for i in 4:
		for sx: float in [-1.0, 1.0]:
			g.kubbe(Vector3(sx * 26.6, 9.4, 8.8 + i * 5.8), 2.6, 0.5, 14, 1.1)
	# avlunun kuzey taçkapısı
	g.kutu(Vector3(0, 6.6, 36.2), Vector3(9.0, 13.2, 2.4), TAS.lightened(0.08))
	g.pencere(Vector3(0, 0.6, 37.4), Vector3.RIGHT, Vector3.BACK, 1, 0.0, 4.4, 9.0, Color("3c332a"))
	# pencere sıraları
	for sx: float in [-1.0, 1.0]:
		var nn := Vector3(sx, 0, 0)
		g.pencere(Vector3(sx * 30.0, 2.0, -23.0), Vector3.BACK, nn, 5, 5.0, 1.7, 3.4)
		g.pencere(Vector3(sx * 30.0, 8.0, -23.0), Vector3.BACK, nn, 5, 5.0, 1.3, 2.8)
		g.pencere(Vector3(sx * 30.0, 2.2, 3.4), Vector3.BACK, nn, 7, 4.8, 1.5, 3.2)
	g.pencere(Vector3(-24.0, 2.2, 35.5), Vector3.RIGHT, Vector3.BACK, 4, 5.0, 1.5, 3.2)
	g.pencere(Vector3(9.0, 2.2, 35.5), Vector3.RIGHT, Vector3.BACK, 4, 5.0, 1.5, 3.2)
	# dört minare avlunun dört köşesinde; hepsi ayrı
	_minare(g, Vector3(-31.5, 0, 1.0), 67.0, 3, 0)
	_minare(g, Vector3(31.5, 0, 1.0), 56.0, 2, 2)
	_minare(g, Vector3(-31.5, 0, 34.0), 49.0, 1, 1)
	_minare(g, Vector3(31.5, 0, 34.0), 46.0, 1, 3)
	_bitir(parent, g, pos, "UcSerefeli")


## Yeni Saray: mazgallı duvar, külahlı burçlar, ortada Cihannüma kulesi ve yarım kalmış bir kanat (iskeleli)
static func saray(parent: Node3D, pos: Vector3) -> void:
	var g := Ag.new()
	var tas := Color("c4b79f")
	g.kutu(Vector3(0, 4.2, 0), Vector3(160.0, 8.4, 3.0), tas)
	for i in 62:
		if i % 10 != 9:
			g.kutu(Vector3(-79.0 + i * 2.58, 9.2, 0.9), Vector3(1.35, 1.7, 0.8), tas.darkened(0.04 * (i % 3)))
	for k in 6:
		var c := Vector3(-80.0 + k * 32.0, 0, 0)
		g.torna(c, [[4.4, 0.0, tas.darkened(0.16)], [4.0, 3.0, tas], [4.0, 11.4, tas], [4.5, 12.0, tas.darkened(0.1)], [4.5, 13.2, tas], [4.9, 13.3, KURSUN.darkened(0.15)], [2.6, 16.6, KURSUN.lerp(KAR, 0.45)],
			[0.1, 20.4, KAR.darkened(0.1)], [0.02, 22.0, Color("b8924a")]], 18)
		for i in 3:
			var a := PI * 0.5 + (i - 1) * 0.7
			var nn := Vector3(cos(a), 0, sin(a))
			g.pencere(c + nn * 3.85 + Vector3(0, 7.6, 0), Vector3(-nn.z, 0, nn.x), nn, 1, 0.0, 0.7, 1.8)
	# Cihannüma: kademeli taş kule, kurşun çatılı köşk
	g.kutu(Vector3(10.0, 7.5, -30.0), Vector3(30.0, 15.0, 22.0), tas)
	g.kutu(Vector3(10.0, 15.3, -30.0), Vector3(31.0, 0.7, 23.0), tas.darkened(0.15))
	g.kutu(Vector3(10.0, 20.5, -30.0), Vector3(13.0, 11.0, 13.0), tas.lightened(0.06))
	g.pencere(Vector3(-2.0, 8.4, -19.0), Vector3.RIGHT, Vector3.BACK, 6, 4.8, 1.5, 3.4)
	g.pencere(Vector3(5.8, 20.6, -23.5), Vector3.RIGHT, Vector3.BACK, 3, 4.2, 1.4, 3.2)
	g.torna(Vector3(10.0, 0, -30.0), [[9.8, 25.9, Color("5e4630")], [10.0, 26.4, KURSUN.darkened(0.1)], [5.2, 30.4, KURSUN.lerp(KAR, 0.6)], [0.3, 34.6, KAR], [0.02, 37.2, Color("b8924a")]], 8)
	# yarım kanat: boyları ayrı duvar parçaları, önünde ahşap iskele
	for i in 7:
		g.kutu(Vector3(40.0 + i * 3.0, 3.0 + [2.6, 3.6, 2.2, 3.1, 1.4, 2.0, 0.8][i], -24.0), Vector3(3.02, 6.0 + [5.2, 7.2, 4.4, 6.2, 2.8, 4.0, 1.6][i], 2.0), tas.lightened(0.05))
	var odun := Color("6e5236")
	for i in 8:
		g.kutu(Vector3(38.8 + i * 3.1, 6.6, -21.0), Vector3(0.32, 13.2, 0.32), odun)
	for y: float in [4.2, 8.2, 12.0]:
		g.kutu(Vector3(49.6, y, -21.0), Vector3(23.0, 0.26, 1.6), odun.lightened(0.08))
	_bitir(parent, g, pos, "YeniSaray")


static func _bitir(parent: Node3D, g: Ag, pos: Vector3, ad: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = g.st.commit()
	mi.material_override = preload("res://scripts/level/moloz.gd").tas_mat()
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)
