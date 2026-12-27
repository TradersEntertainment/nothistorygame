extends RefCounted
## Eski dünyanın (World1453) Hipodromu ve Büyük Saray'ın denize inen terasları. class_name yok: load/preload ile kullanılır.
##
## Hipodrom 1453'te yüzyıllardır bakımsız: dış galerinin üst katı yer yer çökük, oturma sıraları sökülmüş, meydan otlu.
## Ekseni Ayasofya'nın güneybatısında, Marmara suruna koşut (gerçekte de eğik); güneybatı ucu (sphendone) yarım yuvarlak,
## deniz yanı kemerli destek duvarlarının üstünde. Eskiden kuzey-güney doğrultusunda tek düz yükseklikle konmuştu: doğu
## duvarı surun 42 m dışında, suyun 20 m üstünde asılı, kuzey ucu toprağa gömülüydü.
## Yerel çerçeve: s eksen boyunca (güneybatı +), w eksene dik (deniz +); başlangıç Mısır Dikilitaşı (yeri eskisiyle aynı).

const DON := preload("res://scripts/level/donanma.gd")
const O := Vector2(-470.0, -1470.0)
const U := Vector2(0.6070, 0.7947)
const V := Vector2(0.7947, -0.6070)
const Y := 17.75              # meydanın yüzü
const ZEMIN := 17.55          # altındaki arazi en çok bu kadar (Ayasofya meydanının düzlüğüyle aynı)
const HW := 36.0              # dış duvar yüzü (yarı en)
const IC := 23.0              # meydanın yarı eni
const S0 := -26.0             # kapılar (carceres)
const S1 := 130.0             # sphendone'nin merkezi
const TAS := Color(0.95, 0.92, 0.86)
const TUGLA := Color(0.72, 0.5, 0.42)
const KOYU := Color(0.2, 0.18, 0.17)
const TOPRAK := Color("6d6244")

## Büyük Saray terasları: [s, w, yarı boy (s), yarı en (w)]; ilki yukarıdaki, ötekiler sur boyunca
const TERAS := [[-150.0, -6.0, 18.0, 12.0], [-112.0, 25.0, 16.0, 13.0], [-150.0, 25.0, 16.0, 13.0], [-188.0, 25.0, 16.0, 13.0]]


static func nokta(s: float, w: float, y := 0.0) -> Vector3:
	return Vector3(O.x + U.x * s + V.x * w, y, O.y + U.y * s + V.y * w)


static func yerel(x: float, z: float) -> Vector2:
	var q := Vector2(x, z) - O
	return Vector2(q.dot(U), q.dot(V))


## Planın (dikdörtgen + yarım daire) dışına uzaklık (içeride 0)
static func uzaklik(x: float, z: float) -> float:
	var q := yerel(x, z)
	if q.x > S1:
		return maxf(Vector2(q.x - S1, q.y).length() - HW, 0.0)
	return Vector2(maxf(S0 - q.x, 0.0), maxf(absf(q.y) - HW, 0.0)).length()


## Arazi (HornWorld._dogu_h): meydanın altında tek yükseklik. Yalnız tepe iner; deniz yanı destek duvarının altında kalır
static func zemin(x: float, z: float, h: float) -> float:
	if h <= ZEMIN:
		return h
	var d := uzaklik(x, z)
	return h if d >= 62.0 else lerpf(ZEMIN, h, smoothstep(34.0, 62.0, d))


## Şehir planı için tabanlar (Landmarks1453.footprints): [orta, u, yarı u, yarı v]
static func taban() -> Array:
	var c := nokta((S0 + S1 + HW) * 0.5, 0.0)
	return [Vector2(c.x, c.z), U, (S1 + HW - S0) * 0.5 + 2.0, HW + 2.0]


static func saray_taban() -> Array:
	var c := nokta(-149.0, 10.0)
	return [Vector2(c.x, c.z), U, 56.0, 30.0]


static func _surf(p: Vector3) -> float:
	return HornWorld.east_surf(p.x, p.z)


static func _h(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


# ---------------------------------------------------------------- yüzler

## Bir göz: a → b arasında (yatay) yüz, ortasında yuvarlak kemerli niş. y0…y1 yükseklik, kw kemerin yarı eni, uz üzengi,
## der nişin derinliği (0: sağır duvar)
static func _goz(ag, a: Vector3, b: Vector3, n: Vector3, y0: float, y1: float, kw: float, uz: float, der: float, col: Color) -> void:
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	if L < 0.05 or y1 - y0 < 0.05:
		return
	var t := Vector3(b.x - a.x, 0, b.z - a.z) / L
	var m := Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5)
	var P := func(u: float, y: float, d: float) -> Vector3: return m + t * u - n * d + Vector3(0, y, 0)
	var h := L * 0.5
	if der <= 0.0 or kw > h - 0.3 or uz + kw > y1 - 0.25 or uz < y0 + 0.3:
		ag.quad(P.call(-h, y0, 0.0), P.call(h, y0, 0.0), P.call(h, y1, 0.0), P.call(-h, y1, 0.0), n, col)
		return
	for e: float in [-1.0, 1.0]:
		ag.quad(P.call(e * kw, y0, 0.0), P.call(e * h, y0, 0.0), P.call(e * h, y1, 0.0), P.call(e * kw, y1, 0.0), n, col)
		ag.quad(P.call(e * kw, y0, 0.0), P.call(e * kw, y0, der), P.call(e * kw, uz, der), P.call(e * kw, uz, 0.0), t * -e, col.darkened(0.25))
	const K := 8
	for i in K:
		var a0 := PI * i / K
		var a1 := PI * (i + 1) / K
		var p0 := Vector2(kw * cos(a0), uz + kw * sin(a0))
		var p1 := Vector2(kw * cos(a1), uz + kw * sin(a1))
		ag.quad(P.call(p0.x, p0.y, 0.0), P.call(p1.x, p1.y, 0.0), P.call(p1.x, y1, 0.0), P.call(p0.x, y1, 0.0), n, col)
		ag.quad(P.call(p0.x, p0.y, 0.0), P.call(p0.x, p0.y, der), P.call(p1.x, p1.y, der), P.call(p1.x, p1.y, 0.0),
			(t * -cos((a0 + a1) * 0.5) + Vector3(0, -sin((a0 + a1) * 0.5), 0)).normalized(), col.darkened(0.3))
		ag.tri(P.call(0.0, uz, der), P.call(p0.x, p0.y, der), P.call(p1.x, p1.y, der), n, KOYU)
		# kemer sırası: bir taş, bir tuğla
		var r1 := kw + 0.42
		ag.quad(P.call(p0.x, p0.y, -0.05), P.call(p1.x, p1.y, -0.05), P.call(r1 * cos(a1), uz + r1 * sin(a1), -0.05), P.call(r1 * cos(a0), uz + r1 * sin(a0), -0.05), n,
			TUGLA if i % 2 == 0 else col.lightened(0.12))
	ag.quad(P.call(-kw, y0, der), P.call(kw, y0, der), P.call(kw, uz, der), P.call(-kw, uz, der), n, KOYU)


## İçinden geçilen kemerli göz: iki yüz ve geçidin içi. dpt: duvarın kalınlığı (n'nin tersine)
static func _gecit(ag, a: Vector3, b: Vector3, n: Vector3, dpt: float, y0: float, y1: float, kw: float, uz: float, col: Color) -> void:
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	var t := Vector3(b.x - a.x, 0, b.z - a.z) / L
	var m := Vector3((a.x + b.x) * 0.5, 0, (a.z + b.z) * 0.5)
	var h := L * 0.5
	var P := func(u: float, y: float, d: float) -> Vector3: return m + t * u - n * d + Vector3(0, y, 0)
	for s in 2:
		var d := dpt * s
		var nn := n if s == 0 else -n
		for e: float in [-1.0, 1.0]:
			ag.quad(P.call(e * kw, y0, d), P.call(e * h, y0, d), P.call(e * h, y1, d), P.call(e * kw, y1, d), nn, col)
		for i in 8:
			var a0 := PI * i / 8.0
			var a1 := PI * (i + 1) / 8.0
			ag.quad(P.call(kw * cos(a0), uz + kw * sin(a0), d), P.call(kw * cos(a1), uz + kw * sin(a1), d), P.call(kw * cos(a1), y1, d), P.call(kw * cos(a0), y1, d), nn, col)
	for e: float in [-1.0, 1.0]:
		ag.quad(P.call(e * kw, y0, 0.0), P.call(e * kw, y0, dpt), P.call(e * kw, uz, dpt), P.call(e * kw, uz, 0.0), t * -e, col.darkened(0.12))
		ag.quad(P.call(e * h, y0, 0.0), P.call(e * h, y0, dpt), P.call(e * h, y1, dpt), P.call(e * h, y1, 0.0), t * e, col.darkened(0.05))
	for i in 8:
		var a0 := PI * i / 8.0
		var a1 := PI * (i + 1) / 8.0
		ag.quad(P.call(kw * cos(a0), uz + kw * sin(a0), 0.0), P.call(kw * cos(a0), uz + kw * sin(a0), dpt), P.call(kw * cos(a1), uz + kw * sin(a1), dpt), P.call(kw * cos(a1), uz + kw * sin(a1), 0.0),
			(t * -cos((a0 + a1) * 0.5) + Vector3(0, -sin((a0 + a1) * 0.5), 0)).normalized(), col.darkened(0.15))
	ag.quad(P.call(-h, y1, 0.0), P.call(h, y1, 0.0), P.call(h, y1, dpt), P.call(-h, y1, dpt), Vector3.UP, col.lightened(0.04))


## Yerden (en alçak nokta − 1 m) y1'e destek duvarı: yüksekse iki sıra, orta yükseklikte tek sıra kemerli niş, alçaksa düz
static func _destek(ag, a: Vector3, b: Vector3, n: Vector3, y1: float, col: Color) -> void:
	var g := INF
	for i in 4:
		var q := a.lerp(b, i / 3.0) + n * 0.4
		g = minf(g, _surf(q))
	var y0 := g - 1.0
	var H := y1 - g
	var L := Vector2(b.x - a.x, b.z - a.z).length()
	if H < 3.6:
		_goz(ag, a, b, n, y0, y1, 0.0, 0.0, 0.0, col)
	elif H < 9.5:
		var kw := minf(L * 0.5 - 0.9, 2.2)
		_goz(ag, a, b, n, y0, y1, kw, y1 - 1.1 - kw, 1.3, col)
	else:
		var ym := g + H * 0.52
		var kw := minf(L * 0.5 - 0.8, 2.3)
		_goz(ag, a, b, n, y0, ym, kw, ym - 1.0 - kw, 1.6, col.darkened(0.06))
		_goz(ag, a, b, n, ym, y1, kw - 0.2, y1 - 1.0 - kw, 1.2, col)


# ---------------------------------------------------------------- Hipodrom

## Dış galeri ve oturma sıralarının bir dilimi. pt(r, f): eksenden r uzakta, dilimin başında (f 0) ve sonunda (f 1) nokta;
## n: dışa bakan yön. saglam: 1 tam, daha azı çökük
static func _dilim(ag, pt: Callable, n: Vector3, saglam: float, tohum: float) -> void:
	var a: Vector3 = pt.call(HW, 0.0)
	var b: Vector3 = pt.call(HW, 1.0)
	var tam := saglam > 0.72
	var ust := Y + 9.0 if tam else Y + 3.6 + saglam * 3.0
	_destek(ag, a, b, n, Y, TAS.darkened(0.1))
	if tam:
		_goz(ag, a, b, n, Y, Y + 4.6, 1.75, Y + 2.1, 1.5, TAS)
		_goz(ag, a, b, n, Y + 4.6, ust, 1.45, Y + 6.6, 1.2, TAS.darkened(0.04))
	else:
		_goz(ag, a, b, n, Y, minf(ust, Y + 4.6), 1.75, Y + 2.1, 1.5, TAS)
	var t := (b - a).normalized()
	var L := a.distance_to(b)
	for sy: Array in ([[4.45, 0.3, 0.22], [8.75, 0.35, 0.3]] if tam else [[minf(ust - Y, 4.45), 0.25, 0.12]]):
		ag.kutu(a.lerp(b, 0.5) + Vector3(0, Y + float(sy[0]), 0), t, n, L, sy[1], sy[2], TAS.lightened(0.05), true)
	# İçteki kesit: üst yürüyüş yolu, oturma basamakları (ya da çöküntünün otlu yamacı), meydan duvarı
	var pr: Array = [Vector2(HW, ust), Vector2(HW - 2.4, ust)]
	const NB := 8
	for k in NB:
		var w := lerpf(HW - 2.4, IC, float(k + 1) / NB)
		if tam:
			var y := lerpf(ust, Y + 1.8, float(k + 1) / NB)
			pr.append(Vector2((pr[-1] as Vector2).x, y))
			pr.append(Vector2(w, y))
		else:
			pr.append(Vector2(w, lerpf(ust, Y + 0.7, pow(float(k + 1) / NB, 0.8)) + 0.5 * (_h(tohum, k) - 0.5)))
	for k in pr.size() - 1:
		var p: Vector2 = pr[k]
		var q: Vector2 = pr[k + 1]
		var c := TAS.darkened(0.02 + 0.14 * _h(tohum + 3.0, k))
		if not tam and k > 0:
			c = Color(0.52, 0.53, 0.36).lerp(Color(0.62, 0.55, 0.42), _h(tohum, k + 9.0))
		var nn := Vector3.UP if absf(p.y - q.y) < 0.05 else (-n if absf(p.x - q.x) < 0.05 else (Vector3.UP * 2.0 - n).normalized())
		ag.quad(_ek(pt.call(p.x, 0.0), p.y), _ek(pt.call(p.x, 1.0), p.y), _ek(pt.call(q.x, 1.0), q.y), _ek(pt.call(q.x, 0.0), q.y), nn, c)
	var son: Vector2 = pr[-1]
	ag.quad(_ek(pt.call(IC, 0.0), Y - 0.4), _ek(pt.call(IC, 1.0), Y - 0.4), _ek(pt.call(IC, 1.0), son.y), _ek(pt.call(IC, 0.0), son.y), -n, TAS.darkened(0.08))
	# Dilimin uçları (yandaki dilim alçaksa kesit görünür)
	for f in 2:
		var yon := t if f == 1 else -t
		for k in pr.size() - 1:
			var p: Vector2 = pr[k]
			var q: Vector2 = pr[k + 1]
			if absf(p.x - q.x) > 0.05:
				ag.quad(_ek(pt.call(p.x, f), Y - 0.4), _ek(pt.call(q.x, f), Y - 0.4), _ek(pt.call(q.x, f), q.y), _ek(pt.call(p.x, f), p.y), yon, TAS.darkened(0.22))


static func _ek(p: Vector3, y: float) -> Vector3:
	return Vector3(p.x, y, p.z)


static func kur(parent: Node3D) -> void:
	var ag = load("res://scripts/world/ist/sur_kule.gd").Ag.new()
	var bitki := {"cali": [], "servi": [], "cinar": [], "defne": [], "incir": []}
	var tas: Array = []
	var rn := RandomNumberGenerator.new()
	rn.seed = 1204
	var bas := func(boy: float) -> Basis: return Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * boy)
	# İki uzun yan: 18 dilim. Şehir yanında ortadaki dilim çökük geçit: meydana buradan da girilir
	var s0 := S0 + 9.0
	var nd := 18
	var L := (S1 - s0) / nd
	for sg: float in [-1.0, 1.0]:
		var n := Vector3(V.x, 0, V.y) * sg
		for i in nd:
			var sa := s0 + i * L
			var th := i * 1.7 + sg * 5.0
			var pt := func(r: float, f: float) -> Vector3: return nokta(sa + f * L, sg * r)
			if sg < 0.0 and i == 8:
				for k in 26:      # geçidin iki yanına yığılmış taşlar
					var e := -1.0 if k % 2 == 0 else 1.0
					tas.append([nokta(sa + L * 0.5 + e * rn.randf_range(2.4, 3.9), -rn.randf_range(IC, HW), Y - 0.1), rn.randf_range(0.35, 1.0), false])
				continue
			var sag := _h(th, 1.0)
			if sg > 0.0 and i in [3, 4, 5]:
				sag = 1.0         # imparator locasının altı ayakta
			_dilim(ag, pt, n, sag, th)
			if sag <= 0.72:
				for k in 4:
					bitki["cali" if k > 0 else ["defne", "incir"][i % 2]].append(Transform3D(bas.call(rn.randf_range(0.6, 1.5) if k > 0 else rn.randf_range(2.0, 3.4)),
						nokta(sa + rn.randf_range(0.8, L - 0.8), sg * rn.randf_range(IC + 2.0, HW - 3.0), Y + 1.2 + sag * 1.5)))
				for k in 5:
					tas.append([nokta(sa + rn.randf_range(0.0, L), sg * (IC - rn.randf_range(0.2, 2.6)), Y - 0.05), rn.randf_range(0.3, 0.9), false])
	# Sphendone: yarım yuvarlak uç
	var nk := 13
	for i in nk:
		var a0 := PI * i / nk
		var a1 := PI * (i + 1) / nk
		var am := (a0 + a1) * 0.5
		var pt := func(r: float, f: float) -> Vector3:
			var a := lerpf(a0, a1, f)
			return nokta(S1 + r * sin(a), r * cos(a))
		var n2 := U * sin(am) + V * cos(am)
		_dilim(ag, pt, Vector3(n2.x, 0, n2.y), maxf(_h(i * 2.3, 7.0), 0.45), i * 2.3 + 40.0)
	_kapilar(ag)
	_loca(ag)
	var d := Dressing.new(342)
	d.chunk = 240.0
	_spina(parent, ag, d, rn)
	# Meydanın kıyısında devrik sütunlar ve başlıklar
	for k in 9:
		var s := rn.randf_range(0.0, 125.0)
		var w := (IC - rn.randf_range(1.5, 4.5)) * (-1.0 if k % 2 == 0 else 1.0)
		var sb := rn.randf_range(1.6, 4.2)
		var yaw := rn.randf() * 360.0
		d.cyl(0.42, sb, nokta(s, w, Y + 0.3), Landmarks1453.MARBLE.darkened(rn.randf() * 0.15), Vector3(90, yaw, 0), 12)
		d.box(Vector3(1.05, 0.5, 1.05), nokta(s + 1.6, w + 0.8, Y + 0.15), Landmarks1453.MARBLE.darkened(0.12), Vector3(rn.randf_range(-14, 14), yaw * 0.7, 6))
	for k in 60:
		var s := rn.randf_range(-14.0, 150.0)
		var w := rn.randf_range(-IC + 1.0, IC - 1.0)
		if s > S1 and Vector2(s - S1, w).length() > IC - 1.5:
			continue
		if absf(w) > IC * 0.7 or absf(w) < 3.2:       # koşu yolu çıplak, kıyısı ve spinanın dibi otlu
			bitki["cali"].append(Transform3D(bas.call(rn.randf_range(0.25, 0.8)), nokta(s, w, Y - 0.05)))
	d.build(parent)
	_meydan(parent)
	var mesh: MeshInstance3D = ag.mesh_ekle(parent, load("res://scripts/world/ist/sur_doku.gd").mat(1, Color("c9b89a"), false), "Hipodrom")
	_kati(parent, mesh, "HipodromKati")
	DON.bitkiler(parent, bitki)
	var mr := RandomNumberGenerator.new()
	mr.seed = 1205
	load("res://scripts/level/moloz.gd").serp(parent, tas, mr, "HipodromTasi")


## Görünen taş ağ gölgelendirici malzemeli (WorldWalk atlar): kendi üçgenleriyle katı
static func _kati(parent: Node3D, mi: MeshInstance3D, ad: String) -> void:
	if mi == null:
		return
	var body := StaticBody3D.new()
	body.name = ad
	body.set_meta("wall", true)
	body.set_meta("ground", true)
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(mi.mesh.get_faces())
	cs.shape = sh
	body.add_child(cs)
	parent.add_child(body)


## Meydanın toprağı: ortada spinanın iki yanında aşınmış koşu yolu, kıyılarda ot (arazi malzemesi; WorldWalk "terrain" diye alır)
static func _meydan(parent: Node3D) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ns := int((S1 + HW - 4.0 - S0) / 4.0) + 1
	var nw := 16
	var P := func(i: int, j: int) -> Array:
		var s := S0 + 4.0 * i
		var yar := IC + 1.0
		if s > S1:
			yar = sqrt(maxf(yar * yar - (s - S1) * (s - S1), 0.0))
		elif s < S0 + 9.5:
			yar = HW - 9.0
		var w := lerpf(-yar, yar, float(j) / nw)
		var yol := 1.0 - smoothstep(4.0, 7.5, absf(absf(w) - 11.0))
		var g := _h(floorf(s * 0.21), floorf(w * 0.3))
		var c := Color("7c7648").lerp(Color("626a3a"), g).lerp(Color("a08e6c").darkened(0.12 * _h(s, w)), 0.85 * yol + 0.1 * g)
		return [nokta(s, w, Y + 0.07 * (_h(s * 1.3, w * 0.7) - 0.5) - 0.06 * yol), c]
	for i in ns:
		for j in nw:
			var a: Array = P.call(i, j)
			var b: Array = P.call(i, j + 1)
			var c: Array = P.call(i + 1, j)
			var e: Array = P.call(i + 1, j + 1)
			for u: Array in [[a, b, c], [b, e, c]]:
				var n: Vector3 = ((u[1][0] as Vector3) - u[0][0]).cross((u[2][0] as Vector3) - u[0][0])
				if n.length_squared() < 1e-6:
					continue
				var sira := [0, 1, 2] if n.y < 0.0 else [0, 2, 1]      # ön yüz (saat yönü) yukarı
				for k: int in sira:
					st.set_color(u[k][1])
					st.set_normal(Vector3.UP)
					st.add_vertex(u[k][0])
	var mi := MeshInstance3D.new()
	mi.name = "HipodromMeydani"
	mi.mesh = st.commit()
	mi.material_override = Nature.ground_material()
	mi.set_meta("terrain", true)
	parent.add_child(mi)


## Kapılar (carceres): on açık kemerli göz ve iki uçta kule
static func _kapilar(ag) -> void:
	var n := Vector3(-U.x, 0, -U.y)
	var dp := 7.0
	var w0 := HW - 9.0
	var gw := w0 * 2.0 / 10.0
	for i in 10:
		var a := nokta(S0, -w0 + i * gw)
		var b := nokta(S0, -w0 + (i + 1) * gw)
		var ust := Y + 7.4 if _h(i, 3.3) > 0.3 else Y + 5.7
		_gecit(ag, a, b, n, dp, Y - 0.1, ust, 1.75, Y + 3.0, TAS if i % 2 == 0 else TAS.darkened(0.05))
		_destek(ag, a, b, n, Y - 0.1, TAS.darkened(0.12))
		var ic := Vector3(U.x, 0, U.y) * dp
		ag.kutu((a + b) * 0.5 + Vector3(0, Y + 5.3, 0), (b - a).normalized(), n, gw, 0.3, 0.2, TAS.lightened(0.06), true)
		ag.kutu((a + b) * 0.5 + ic + Vector3(0, Y + 5.3, 0), (b - a).normalized(), -n, gw, 0.3, 0.2, TAS.lightened(0.06), true)
	for sg: float in [-1.0, 1.0]:
		var h := 14.0 if sg < 0.0 else 10.5             # deniz yanındaki kulenin tepesi yıkık
		var k: Array = [nokta(S0 - 1.0, sg * w0), nokta(S0 - 1.0, sg * HW), nokta(S0 + 9.0, sg * HW), nokta(S0 + 9.0, sg * w0)]
		var c: Vector3 = (k[0] + k[1] + k[2] + k[3]) * 0.25
		for i in 4:
			var a: Vector3 = k[i]
			var b: Vector3 = k[(i + 1) % 4]
			var nn := ((a + b) * 0.5 - c)
			nn = Vector3(nn.x, 0, nn.z).normalized()
			_destek(ag, a, b, nn, Y, TAS.darkened(0.12))
			_goz(ag, a, b, nn, Y, Y + 5.0, 1.3, Y + 2.3, 0.8, TAS.darkened(0.03))
			_goz(ag, a, b, nn, Y + 5.0, Y + h, 1.1, Y + 7.0, 0.8, TAS)
			ag.kutu((a + b) * 0.5 + Vector3(0, Y + 4.85, 0), (b - a).normalized(), nn, a.distance_to(b) + 0.4, 0.3, 0.2, TAS.lightened(0.06), true)
			ag.kutu((a + b) * 0.5 - nn * 0.5 + Vector3(0, Y + h, 0), (b - a).normalized(), nn, a.distance_to(b), 0.7 if sg < 0.0 or i % 2 == 0 else 0.2, 0.5, TAS.darkened(0.06))
		ag.quad(_ek(k[0], Y + h), _ek(k[1], Y + h), _ek(k[2], Y + h), _ek(k[3], Y + h), Vector3.UP, TAS.darkened(0.15))


## İmparator locası (kathisma): deniz yanında, sıraların üstünde yıkık tuğla kütle; önde üç kemer, çatısı ve kubbesi yok
static func _loca(ag) -> void:
	var s0 := 9.0
	var s1 := 31.0
	var n := Vector3(-V.x, 0, -V.y)
	var on := HW - 4.0
	for i in 3:
		var a := nokta(lerpf(s0, s1, i / 3.0), on)
		var b := nokta(lerpf(s0, s1, (i + 1) / 3.0), on)
		_gecit(ag, a, b, n, 1.4, Y + 9.0, Y + [15.2, 14.6, 12.9][i], 2.3, Y + 11.2, TUGLA)
	for e in 2:
		var a := nokta(s0 if e == 0 else s1, on)
		var b := nokta(s0 if e == 0 else s1, HW + 4.0)
		var ne := Vector3(U.x, 0, U.y) * (-1.0 if e == 0 else 1.0)
		_goz(ag, a, b, ne, Y + 9.0, Y + (13.4 if e == 0 else 11.2), 1.2, Y + 10.8, 0.7, TUGLA.darkened(0.05))
		_goz(ag, a - ne * 1.2, b - ne * 1.2, -ne, Y + 9.0, Y + (13.4 if e == 0 else 11.2), 1.2, Y + 10.8, 0.4, TUGLA.darkened(0.08))
		ag.quad(_ek(a, Y + (13.4 if e == 0 else 11.2)), _ek(b, Y + (13.4 if e == 0 else 11.2)), _ek(b - ne * 1.2, Y + (13.4 if e == 0 else 11.2)), _ek(a - ne * 1.2, Y + (13.4 if e == 0 else 11.2)), Vector3.UP, TUGLA)
	# denize bakan arka: dış galerinin önüne çıkan destek kulesi
	for i in 3:
		var a := nokta(lerpf(s0, s1, i / 3.0), HW + 4.0)
		var b := nokta(lerpf(s0, s1, (i + 1) / 3.0), HW + 4.0)
		_destek(ag, a, b, -n, Y + 4.5, TUGLA.darkened(0.08))
		_goz(ag, a, b, -n, Y + 4.5, Y + [12.4, 13.6, 11.0][i], 1.5, Y + 9.6, 0.9, TUGLA)
	for e in 2:
		var ne := Vector3(U.x, 0, U.y) * (-1.0 if e == 0 else 1.0)
		var a := nokta(s0 if e == 0 else s1, HW)
		var b := nokta(s0 if e == 0 else s1, HW + 4.0)
		_destek(ag, a, b, ne, Y + 9.0, TUGLA.darkened(0.1))
	ag.quad(nokta(s0, HW - 3.0, Y + 9.02), nokta(s1, HW - 3.0, Y + 9.02), nokta(s1, HW + 4.0, Y + 9.02), nokta(s0, HW + 4.0, Y + 9.02), Vector3.UP, TAS.darkened(0.1))


## Ortadaki alçak set (spina) ve üstündeki anıtlar: Mısır Dikilitaşı, Yılanlı Sütun, Örme Dikilitaş
static func _spina(parent: Node3D, ag, d: Dressing, rn: RandomNumberGenerator) -> void:
	var t := Vector3(U.x, 0, U.y)
	var v := Vector3(V.x, 0, V.y)
	var s := -10.0
	while s < 92.0:
		var L := rn.randf_range(3.0, 7.0)
		var h := rn.randf_range(0.35, 1.0)
		if rn.randf() > 0.18 and not (absf(s + L * 0.5) < 5.5) and not (absf(s + L * 0.5 - 34.0) < 4.0) and not (absf(s + L * 0.5 - 68.0) < 5.0):
			ag.kutu(nokta(s + L * 0.5, -1.2, Y - 0.3), t, v, L, h + 0.3, 2.4, TAS.darkened(rn.randf_range(0.02, 0.2)))
		s += L + rn.randf_range(0.0, 0.8)
	# Mısır Dikilitaşı: iki basamak, kabartmalı mermer kaide, köşelerde tunç takozlar, pembe granit tek parça taş, dört yüzünde
	# birer sıra yazı
	var o := nokta(0.0, 0.0, Y)
	var yaw := rad_to_deg(atan2(V.x, V.y))
	d.at(o, deg_to_rad(yaw))
	d.box(Vector3(6.4, 0.45, 6.4), Vector3(0, 0.15, 0), Landmarks1453.MARBLE.darkened(0.18))
	d.box(Vector3(5.2, 0.4, 5.2), Vector3(0, 0.55, 0), Landmarks1453.MARBLE.darkened(0.12))
	d.box(Vector3(3.9, 2.9, 3.9), Vector3(0, 2.2, 0), Landmarks1453.MARBLE.darkened(0.07))
	d.box(Vector3(4.2, 0.3, 4.2), Vector3(0, 3.7, 0), Landmarks1453.MARBLE)
	for e: float in [-1.0, 1.0]:
		for q in 3:      # kabartma: locada oturanlar (yüzü kaplayan alçak kabartı sıraları)
			for m in 7:
				d.box(Vector3(0.34, 0.5, 0.06), Vector3(-1.5 + m * 0.5, 1.35 + q * 0.75, e * 1.96), Landmarks1453.MARBLE.darkened(0.16 - 0.03 * (m % 3)))
				d.box(Vector3(0.06, 0.5, 0.34), Vector3(e * 1.96, 1.35 + q * 0.75, -1.5 + m * 0.5), Landmarks1453.MARBLE.darkened(0.16 - 0.03 * (m % 3)))
		for e2: float in [-1.0, 1.0]:
			d.box(Vector3(0.5, 0.45, 0.5), Vector3(e * 1.05, 4.05, e2 * 1.05), Landmarks1453.BRONZE)
	const GR := Color("b8876e")
	d.cyl(1.7, 18.6, Vector3(0, 13.6, 0), GR, Vector3(0, 45, 0), 4, 0.7)
	d.cyl(1.19, 1.5, Vector3(0, 23.65, 0), GR.lightened(0.06), Vector3(0, 45, 0), 4, 0.0)
	for f in 4:
		var bf := Basis(Vector3.UP, f * PI * 0.5)
		for q in 17:
			var y := 5.2 + q * 1.02
			var rr := lerpf(1.7, 1.19, (y - 4.3) / 18.6) * 0.7071
			var en := [0.5, 0.28, 0.62, 0.4][(q * 3 + f) % 4] as float
			var p := bf * Vector3([0.0, 0.18, -0.12][(q + f) % 3], 0, rr + 0.005)
			d.box(Vector3(en, [0.5, 0.62, 0.34][(q + 2 * f) % 3], 0.03), p + Vector3(0, y, 0), GR.darkened(0.34), Vector3(-1.57, f * 90.0, 0))
	d.solid(Vector3(5.4, 1.0, 5.4), Vector3(0, 0.4, 0))
	d.solid(Vector3(3.9, 6.0, 3.9), Vector3(0, 3.5, 0))
	# Örme Dikilitaş: kesme taş sıraları; tunç levhaları sökülmüş, çivi yerleri ve kopuk köşeler
	d.at(Vector3.ZERO)
	var m0 := nokta(68.0, 0.0)
	var n := 25
	for k in n:
		var w := lerpf(3.3, 1.5, float(k) / n)
		var c := Color(0.86, 0.76, 0.62).darkened(0.22 * _h(k, 2.0))
		ag.kutu(m0 - v * w * 0.5 + Vector3(0, Y + 1.5 + k * 1.02, 0) + t * 0.05 * (_h(k, 5.0) - 0.5), t, v, w, 1.02, w, c)
	ag.kutu(m0 - v * 2.4 + Vector3(0, Y - 0.2, 0), t, v, 4.8, 0.8, 4.8, TAS.darkened(0.1))
	ag.kutu(m0 - v * 2.0 + Vector3(0, Y + 0.6, 0), t, v, 4.0, 0.95, 4.0, TAS.darkened(0.04))
	# Yılanlı Sütun: birbirine dolanan üç tunç yılan, tepede üç yana açılan başlar
	var y0 := nokta(34.0, 0.0, Y)
	ag.kutu(y0 - v * 1.2 - Vector3(0, 0.2, 0), t, v, 2.4, 0.75, 2.4, TAS.darkened(0.08))
	var yl = load("res://scripts/world/ist/sur_kule.gd").Ag.new()
	const NN := 72
	const NR := 6
	for k in 3:
		var hat: Array = []
		for i in NN + 1:
			var f := float(i) / NN
			var a := TAU * k / 3.0 + f * TAU * 4.2
			var r := 0.27 - 0.05 * f
			var p := Vector3(cos(a) * r, 0.5 + f * 6.6, sin(a) * r)
			if f > 0.9:      # boyunlar açılır
				var g := (f - 0.9) / 0.1
				var ab := TAU * k / 3.0 + 0.9 * TAU * 4.2
				p = p.lerp(Vector3(cos(ab) * (0.3 + 0.8 * g), 0.5 + 5.94 + 0.75 * sin(g * 1.9), sin(ab) * (0.3 + 0.8 * g)), smoothstep(0.0, 0.35, g))
			hat.append(y0 + p)
		for i in NN:
			var p: Vector3 = hat[i]
			var q: Vector3 = hat[i + 1]
			var yon := (q - p).normalized()
			var e1 := yon.cross(Vector3(0.31, 0.2, 0.93)).normalized()
			var e2 := yon.cross(e1)
			for m in NR:
				var c0 := e1 * cos(TAU * m / NR) + e2 * sin(TAU * m / NR)
				var c1 := e1 * cos(TAU * (m + 1) / NR) + e2 * sin(TAU * (m + 1) / NR)
				yl.quad(p + c0 * 0.2, p + c1 * 0.2, q + c1 * 0.2, q + c0 * 0.2, c0 + c1)
		var bs: Vector3 = hat[NN]
		var bn := (bs - y0) * Vector3(1, 0, 1)
		d.ball(0.24, bs + bn.normalized() * 0.16, Color("5d6a4e"), Vector3(1.0, 0.75, 1.0), 8)
		d.box(Vector3(0.24, 0.1, 0.5), bs + bn.normalized() * 0.42 - Vector3(0, 0.05, 0), Color("5d6a4e").darkened(0.1), Vector3(12, rad_to_deg(atan2(bn.x, bn.z)), 0))
	yl.mesh_ekle(parent, Props.mat(Color("5d6a4e"), 0.0), "YilanliSutun")
	d.solid(Vector3(1.0, 7.0, 1.0), y0 + Vector3(0, 3.5, 0))


# ---------------------------------------------------------------- Büyük Saray

## Terasın boyu: üstü tabanındaki en yüksek zeminin biraz üstünde; deniz yanı kemerli destek duvarı
static func teras_ust(t: Array) -> float:
	var hi := -INF
	for i in 7:
		for j in 5:
			hi = maxf(hi, _surf(nokta(float(t[0]) + lerpf(-1.0, 1.0, i / 6.0) * float(t[2]), float(t[1]) + lerpf(-1.0, 1.0, j / 4.0) * float(t[3]))))
	return hi + 0.35


static func saray_kur(parent: Node3D, free: Callable) -> void:
	var ag = load("res://scripts/world/ist/sur_kule.gd").Ag.new()
	var d := Dressing.new(3302)
	d.chunk = 240.0
	var bitki := {"cali": [], "servi": [], "cinar": [], "defne": [], "incir": []}
	var tas: Array = []
	var rn := RandomNumberGenerator.new()
	rn.seed = 3302
	var var_mi := false
	for ti in TERAS.size():
		var t: Array = TERAS[ti]
		var c := nokta(t[0], t[1])
		if not free.call(c.x, c.z, 20.0):
			continue
		var_mi = true
		var ust := teras_ust(t)
		var hs: float = t[2]
		var hw: float = t[3]
		var kose: Array = [[-hs, -hw], [hs, -hw], [hs, hw], [-hs, hw]]
		for i in 4:
			var ka: Array = kose[i]
			var kb: Array = kose[(i + 1) % 4]
			var A := nokta(float(t[0]) + ka[0], float(t[1]) + ka[1])
			var B := nokta(float(t[0]) + kb[0], float(t[1]) + kb[1])
			var n := ((A + B) * 0.5 - c)
			n = Vector3(n.x, 0, n.z).normalized()
			var ng := maxi(1, roundi(A.distance_to(B) / 6.2))
			for k in ng:
				_destek(ag, A.lerp(B, float(k) / ng), A.lerp(B, float(k + 1) / ng), n, ust, (TAS if ti != 2 else TUGLA.lightened(0.15)).darkened(0.05))
				# korkuluk: yer yer kopuk; üst terasın şehir yanı ve alt terasların yukarı yanı giriş, açık
				var orta := A.lerp(B, (k + 0.5) / ng)
				if (i == 0 and k > 0 and k < ng - 1) or _h(ti * 7.0 + i, k) < 0.22:
					continue
				ag.kutu(orta - n * 0.45 + Vector3(0, ust, 0), (B - A).normalized(), n, A.distance_to(B) / ng, lerpf(0.5, 1.0, _h(k, ti + i * 3.0)), 0.45, TAS.darkened(0.08))
			ag.kutu(A.lerp(B, 0.5) + Vector3(0, ust - 0.35, 0), (B - A).normalized(), n, A.distance_to(B), 0.3, 0.2, TAS.lightened(0.05), true)
		_teras_ustu(parent, t, ust)
		# Girişteki basamaklar (yukarı yan, i = 0): zemine kadar
		var g0 := _surf(nokta(t[0], float(t[1]) - hw - 1.2))
		var nb := clampi(ceili((ust - g0) / 0.24), 0, 14)
		for k in nb:
			ag.kutu(nokta(t[0], float(t[1]) - hw - 0.38 * (k + 1), ust - 0.24 * (k + 1) - 0.8), Vector3(U.x, 0, U.y), Vector3(V.x, 0, V.y), 5.0, 0.8, 0.38 * (k + 1), TAS.darkened(0.06 * (k % 2)))
		# Yıkıntı: kemerli duvar parçası, sütun sırası, devrik sütun
		var P := func(u: float, w: float, y := 0.0) -> Vector3: return nokta(float(t[0]) + u, float(t[1]) + w, ust + y)
		var sv := Vector3(V.x, 0, V.y)
		var su := Vector3(U.x, 0, U.y)
		if ti in [0, 2]:
			for k in 3:
				_gecit(ag, _ek(P.call(-hs + 3.0 + k * 4.2, hw - 5.0), 0), _ek(P.call(-hs + 7.2 + k * 4.2, hw - 5.0), 0), sv, 1.1, ust - 0.3, ust + [6.4, 5.7, 4.6][k], 1.4, ust + 2.6, TUGLA)
			ag.kutu(P.call(-hs + 3.0, hw - 9.0, -0.3), sv, su, 6.0, 4.4, 1.1, TUGLA.darkened(0.06))
			ag.kutu(P.call(-hs + 3.0, hw - 14.0, -0.3), sv, su, 4.0, 2.3, 1.1, TUGLA.darkened(0.1))
			for k in 6:
				var ch := rn.randf_range(2.2, 4.6) if k % 4 != 1 else 0.7
				var q: Vector3 = P.call(2.0 + k * 2.6, hw - 5.5)
				d.cyl(0.36, ch, q + Vector3(0, ch * 0.5, 0), Landmarks1453.MARBLE.darkened(rn.randf() * 0.1), Vector3.ZERO, 14, 0.92)
				d.box(Vector3(1.0, 0.24, 1.0), q + Vector3(0, 0.1, 0), Landmarks1453.MARBLE.darkened(0.1), Vector3(0, rad_to_deg(atan2(U.x, U.y)), 0))
			d.cyl(0.36, 3.2, P.call(6.0, hw - 9.0, 0.26), Landmarks1453.MARBLE.darkened(0.1), Vector3(90, 35, 0), 14)
		else:
			for k in 3:
				_gecit(ag, _ek(P.call(hs - 14.5 + k * 4.0, 1.0), 0), _ek(P.call(hs - 10.5 + k * 4.0, 1.0), 0), sv, 1.0, ust - 0.3, ust + [3.9, 5.1, 5.4][k], 1.3, ust + 2.3, TUGLA.lightened(0.05))
			ag.kutu(P.call(hs - 2.8, -2.6, -0.3), sv, su, 7.2, 5.7, 1.0, TUGLA.darkened(0.04))
			d.at(P.call(-hs + 7.0, 0.0, -0.02))
			d.well(Vector3.ZERO)
			d.at(Vector3.ZERO)
		for k in 9:
			var q: Vector3 = P.call(rn.randf_range(-hs + 1.5, hs - 1.5), rn.randf_range(-hw + 2.0, hw - 1.5), -0.05)
			var tur: String = ["cali", "cali", "defne", "cali", "servi", "incir", "cali", "cali", "defne"][k]
			var boy := rn.randf_range(0.5, 1.2) if tur == "cali" else (rn.randf_range(5.0, 7.5) if tur == "servi" else rn.randf_range(2.0, 3.4))
			(bitki[tur] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * boy), q))
		for k in 12:
			tas.append([P.call(rn.randf_range(-hs + 2.0, hs - 2.0), rn.randf_range(-hw + 1.0, hw - 2.0), -0.05), rn.randf_range(0.25, 0.7), rn.randf() < 0.3])
	if not var_mi:
		return
	d.build(parent)
	var mesh: MeshInstance3D = ag.mesh_ekle(parent, load("res://scripts/world/ist/sur_doku.gd").mat(1, Color("c9b89a"), false), "BuyukSaray")
	_kati(parent, mesh, "SarayKati")
	DON.bitkiler(parent, bitki)
	load("res://scripts/level/moloz.gd").serp(parent, tas, rn, "SarayTasi")


## Terasın üstü: otlu toprak, ortasında eski döşemenin kalıntısı
static func _teras_ustu(parent: Node3D, t: Array, ust: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nu := 10
	var nw := 8
	var P := func(i: int, j: int) -> Array:
		var u := lerpf(-1.0, 1.0, float(i) / nu) * float(t[2])
		var w := lerpf(-1.0, 1.0, float(j) / nw) * float(t[3])
		var g := _h(u * 0.31 + float(t[0]), w * 0.53)
		var c := Color("5f6a3a").lerp(Color("7f7850"), g)
		if absf(w + 2.0) < 3.0:
			c = c.lerp(Color("a3967a"), 0.75)
		return [nokta(float(t[0]) + u, float(t[1]) + w, ust), c]
	for i in nu:
		for j in nw:
			var a: Array = P.call(i, j)
			var b: Array = P.call(i, j + 1)
			var c: Array = P.call(i + 1, j)
			var e: Array = P.call(i + 1, j + 1)
			for u: Array in [[a, b, c], [b, e, c]]:
				var n: Vector3 = ((u[1][0] as Vector3) - u[0][0]).cross((u[2][0] as Vector3) - u[0][0])
				for k: int in ([0, 1, 2] if n.y < 0.0 else [0, 2, 1]):
					st.set_color(u[k][1])
					st.set_normal(Vector3.UP)
					st.add_vertex(u[k][0])
	var mi := MeshInstance3D.new()
	mi.name = "SarayTerasi"
	mi.mesh = st.commit()
	mi.material_override = Nature.ground_material()
	mi.set_meta("terrain", true)
	parent.add_child(mi)
