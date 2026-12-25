extends RefCounted
## Eski dünyanın (World1453) Marmara limanları. class_name yok: load ile kullanılır (Landmarks1453.build).
## Kontoskalion: çalışan küçük liman. Taş rıhtım zeminin denize indiği çizgide, kapıdan rıhtıma eğimli taş yol, iki taş
## dalgakıran, rıhtıma ve havuza bağlı kayıklar, sandık, fıçı, ağ.
## Theodosius: 1453'te yarısı dolmuş (Langa bostanları). Havuzun iç yarısı alüvyon düzlüğü: örme çitli bostanlar, kuyu,
## kulübe; dalgakıranın taşları yarı gömülü; açıktaki uçta üç balıkçı kayığı.
## Eskiden ikisinin de rıhtımı y 0,3'te yamacın içinde kalıyor, teknelerin bir bölümü toprağın üstünde duruyordu.
## Yerel çerçeve: başlangıç surdaki kapı; s kıyı boyunca (burna doğru +), w denize doğru +.

const DON := preload("res://scripts/level/donanma.gd")
const TAS := Color(0.86, 0.84, 0.79)
const KORDON := 0.25            # rıhtımın üstü (y); deniz −1,6
const ON := 36.0                # rıhtımın ön yüzü (w)
const DUZ := -0.85              # alüvyon düzlüğü

static var _g := Vector2.ZERO


static func _n(s: float, w: float, y := 0.0) -> Vector3:
	return Vector3(_g.x + Landmarks1453.SHORE_DIR.x * s + Landmarks1453.SEA_N.x * w, y, _g.y + Landmarks1453.SHORE_DIR.y * s + Landmarks1453.SEA_N.y * w)


static func _yer(s: float, w: float) -> float:
	var p := _n(s, w)
	return HornWorld.kiyi_surf(p.x, p.z)


static func _yon(s: float, w: float) -> Vector3:
	return Vector3(Landmarks1453.SHORE_DIR.x * s + Landmarks1453.SEA_N.x * w, 0, Landmarks1453.SHORE_DIR.y * s + Landmarks1453.SEA_N.y * w).normalized()


static func _h(a: float, b: float) -> float:
	return fposmod(sin(a * 12.9898 + b * 78.233) * 43758.5453, 1.0)


static func kur(parent: Node3D, d: Dressing, p: Vector3, calisan: bool) -> void:
	_g = Vector2(p.x, p.z) + Landmarks1453.SEA_N * 22.0
	var ag = load("res://scripts/world/ist/sur_kule.gd").Ag.new()
	var rn := RandomNumberGenerator.new()
	rn.seed = 3310 + int(calisan)
	var tas: Array = []
	if calisan:
		_kontoskalion(parent, d, ag, rn, tas)
	else:
		_theodosius(parent, d, ag, rn, tas)
	var mi: MeshInstance3D = ag.mesh_ekle(parent, load("res://scripts/world/ist/sur_doku.gd").mat(1, Color("b9ab90"), false), "LimanTasi")
	load("res://scripts/world/hipodrom1453.gd")._kati(parent, mi, "LimanKati")
	load("res://scripts/level/moloz.gd").serp(parent, tas, rn, "LimanMolozu")
	d.at(Vector3.ZERO)


## Kapıdan inen taş döşeli yol: zemine yatar, bloklar birbirinden az farklı. yol: [Vector2(s, w)…]
static func _tas_yol(ag, yol: Array, yari: float, alt: Callable) -> void:
	for i in yol.size() - 1:
		var a: Vector2 = yol[i]
		var b: Vector2 = yol[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / 1.1))
		var ya := ((b - a) if i == 0 else (b - (yol[i - 1] as Vector2))).normalized().orthogonal()
		var yb := ((b - a) if i == yol.size() - 2 else ((yol[i + 2] as Vector2) - a)).normalized().orthogonal()
		for k in n:
			for j in 4:
				var q: Array = []
				for c: Vector2 in [Vector2(k, j), Vector2(k + 1, j), Vector2(k + 1, j + 1), Vector2(k, j + 1)]:
					var t := c.x / n
					var m := a.lerp(b, t) + ya.lerp(yb, t).normalized() * lerpf(-yari, yari, c.y / 4.0)
					q.append(_n(m.x, m.y, float(alt.call(m.x, m.y)) + 0.1))
				ag.quad(q[0], q[1], q[2], q[3], Vector3.UP, TAS.darkened(0.04 + 0.16 * _h(i * 31.0 + k, j)))


## Taş dalgakıran: şevli iki yüz, düz üst, uçlar; dışına dökülmüş kaya
static func _mendirek(ag, a: Vector2, b: Vector2, yari: float, ust: float, tas: Array, rn: RandomNumberGenerator, dis: float) -> void:
	var u := (b - a).normalized()
	var v := u.orthogonal()
	var n := maxi(1, roundi(a.distance_to(b) / 5.0))
	var P := func(t: float, w: float, y: float) -> Vector3:
		var m := a + u * t + v * w
		return _n(m.x, m.y, y)
	var L := a.distance_to(b)
	for i in n:
		var t0 := L * i / n
		var t1 := L * (i + 1) / n
		for e: float in [-1.0, 1.0]:
			var nn := _yon(v.x * e, v.y * e)
			ag.quad(P.call(t0, e * (yari + 1.2), -4.6), P.call(t1, e * (yari + 1.2), -4.6), P.call(t1, e * yari, ust), P.call(t0, e * yari, ust), (nn + Vector3.UP * 0.25).normalized(), TAS.darkened(0.16 + 0.08 * _h(t0, e)))
			ag.quad(P.call(t0, e * yari, ust), P.call(t1, e * yari, ust), P.call(t1, 0.0, ust + 0.06), P.call(t0, 0.0, ust + 0.06), Vector3.UP, TAS.darkened(0.03 + 0.12 * _h(t0, e + 3.0)))
		for k in 5:
			var m := a + u * rn.randf_range(t0, t1) + v * dis * (yari + rn.randf_range(0.9, 2.8))
			tas.append([_n(m.x, m.y, rn.randf_range(-2.5, -1.7)), rn.randf_range(0.9, 2.1), false])
	for e in 2:
		var t := 0.0 if e == 0 else L
		ag.quad(P.call(t, -yari - 1.2, -4.6), P.call(t, yari + 1.2, -4.6), P.call(t, yari, ust), P.call(t, -yari, ust), _yon(u.x * (e * 2 - 1), u.y * (e * 2 - 1)), TAS.darkened(0.18))


# ---------------------------------------------------------------- Kontoskalion

static func _kontoskalion(parent: Node3D, d: Dressing, ag, rn: RandomNumberGenerator, tas: Array) -> void:
	const YARI := 36.0
	var disa := _yon(0, 1)
	# Rıhtım: ön yüz, kenar taşı, geriye doğru zeminin içine giren döşeme
	var n := 24
	var ds := YARI * 2.0 / n
	var arka: Array = []
	for i in n + 1:
		var s := -YARI + i * ds
		var w := ON - 4.0
		while w > 5.0 and _yer(s, w) < KORDON + 0.6:
			w -= 1.0
		arka.append(w)
	var doseme := func(s: float, w: float) -> float:      # çevresindeki en yüksek zeminin üstü (iki köşe arasında ot kaması çıkmasın)
		var y := KORDON
		for o: Vector2 in [Vector2.ZERO, Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.6), Vector2(0, -1.6)]:
			y = maxf(y, _yer(s + o.x, w + o.y) + 0.12)
		return y
	for i in n:
		var s0 := -YARI + i * ds
		var s1 := s0 + ds
		for r in 3:
			var y0 := lerpf(-4.6, KORDON, r / 3.0)
			var y1 := lerpf(-4.6, KORDON, (r + 1) / 3.0)
			ag.quad(_n(s0, ON, y0), _n(s1, ON, y0), _n(s1, ON, y1), _n(s0, ON, y1), disa, TAS.darkened(0.26 - 0.06 * r + 0.06 * _h(i, r)))
		ag.kutu(_n((s0 + s1) * 0.5, ON - 0.35, KORDON), _yon(1, 0), disa, ds - 0.05, 0.14, 0.7, TAS.lightened(0.05).darkened(0.08 * _h(i, 8.0)), true)
		var nw := 9
		for j in nw + 1:
			var q: Array = []
			for c: Vector2i in [Vector2i(0, j), Vector2i(1, j), Vector2i(1, j + 1), Vector2i(0, j + 1)]:
				# (döşeme zeminle yükselir: düz kurulunca kapının dibinde ot kamaları taşı deliyordu). Son sıra (nw + 1) aynı
				# yükseklikte yamacın içine girer: arka kenar yerden 1 m yukarıda bitiyor, yukarıdan altındaki su görünüyordu
				var qs := s0 + c.x * ds
				var qw := lerpf(ON, float(arka[i + c.x]) - 0.5, minf(float(c.y) / nw, 1.0))
				var qy: float = KORDON if c.y == 0 else float(doseme.call(qs, qw))
				q.append(_n(qs, qw - (2.4 if c.y > nw else 0.0), qy))
			ag.quad(q[0], q[1], q[2], q[3], Vector3.UP, TAS.darkened(0.05 + 0.15 * _h(i, j)))
			if j == nw:      # yamaç yer yer daha alçaksa boşluk kalmasın
				ag.quad(q[3] - Vector3(0, 2.2, 0), q[2] - Vector3(0, 2.2, 0), q[2], q[3], -disa, TAS.darkened(0.2))
			for e: int in [0, 1]:      # yan yüzler döşemenin kenarına kadar
				if i == (0 if e == 0 else n - 1):
					var qa: Vector3 = q[0 if e == 0 else 1]
					var qb: Vector3 = q[3 if e == 0 else 2]
					ag.quad(Vector3(qa.x, -4.6, qa.z), Vector3(qb.x, -4.6, qb.z), qb, qa, _yon(e * 2 - 1, 0), TAS.darkened(0.2))
	# Kapıdan rıhtıma: yamacı çapraz keser (dik inmez)
	_tas_yol(ag, [Vector2(0, 1.2), Vector2(4, 7), Vector2(12, 14), Vector2(18, 21), Vector2(19, 30)], 2.2,
		func(s: float, w: float) -> float: return maxf(_yer(s, w) + 0.06, KORDON - 0.02))
	# Dalgakıranlar ve ağızdaki taş babalar
	for e: float in [-1.0, 1.0]:
		_mendirek(ag, Vector2(e * (YARI + 2.4), ON - 8.0), Vector2(e * (YARI + 2.4), 80.0), 2.4, -0.35, tas, rn, -e)
		_mendirek(ag, Vector2(e * (YARI + 4.8), 80.0), Vector2(e * 13.0, 80.0), 2.4, -0.35, tas, rn, e)
		var f := _n(e * 15.2, 80.0, -0.35)
		d.at(Vector3.ZERO)
		d.cyl(1.5, 0.5, f + Vector3(0, 0.25, 0), Landmarks1453.STONE.darkened(0.2), Vector3.ZERO, 12)
		d.cyl(1.05, 3.4, f + Vector3(0, 2.1, 0), Landmarks1453.STONE.darkened(0.1), Vector3.ZERO, 12, 0.86)
		d.cyl(1.2, 0.3, f + Vector3(0, 3.9, 0), Landmarks1453.STONE, Vector3.ZERO, 12)
	# Babalar ve bağlı kayıklar
	var yaw := atan2(Landmarks1453.SHORE_DIR.x, Landmarks1453.SHORE_DIR.y)
	var baba: Array = []
	for k in 8:
		baba.append(Transform3D(Basis(Vector3.UP, yaw + PI * 0.5), _n(-31.0 + k * 9.0, ON - 1.1, KORDON)))
	DON.baba_toplu(parent, baba)
	var kay: Array = []
	for k in 6:
		if k == 3:
			continue      # basamakların önü açık
		kay.append(Transform3D(Basis(Vector3.UP, yaw + (PI if k % 2 == 0 else 0.0) + rn.randf_range(-0.07, 0.07)), _n(-28.0 + k * 11.0, ON + 2.3, World1453.SEA_Y)))
	for q: Vector3 in [Vector3(-16, 58, 0.7), Vector3(9, 64, 2.2), Vector3(25, 55, 3.9)]:
		kay.append(Transform3D(Basis(Vector3.UP, yaw + q.z), _n(q.x, q.y, World1453.SEA_Y)))
	_kayiklar(parent, kay)
	# Suya inen basamaklar
	for k in 8:
		ag.kutu(_n(5.0, ON + 0.34 * k, KORDON - 0.24 * (k + 1) - 1.2), _yon(1, 0), disa, 3.4, 1.2, 0.34, TAS.darkened(0.08 + 0.05 * (k % 2) + (0.1 if k > 4 else 0.0)))
	# Rıhtımın yükü
	var tur := 0
	for q: Vector2 in [Vector2(-30, 3.6), Vector2(-24, 5.2), Vector2(-15, 3.4), Vector2(-7, 4.2), Vector2(11, 3.4), Vector2(27, 3.8), Vector2(32, 3.0)]:
		d.at(_n(q.x, ON - q.y, KORDON), yaw + rn.randf_range(-0.5, 0.5))
		match tur % 5:
			0:
				d.crates(Vector3.ZERO)
			1:
				d.net(Vector3.ZERO)
			2:
				d.barrels(Vector3.ZERO)
			3:
				d.fish_basket(Vector3.ZERO)
			_:
				d.sacks(Vector3.ZERO)
		tur += 1


static func _kayiklar(parent: Node3D, kay: Array) -> void:
	DON.gemi_kume(parent, kay, "kayik", HornWorld.KAYIK_DUZ, Landmarks1453.ship_mesh("fisher"), Landmarks1453.ship_material(), 160.0, 900.0, 160.0, "LimanKayigi")
	DON.gemi_katisi(parent, kay.map(func(t: Transform3D) -> Transform3D: return t * HornWorld.KAYIK_DUZ), "kayik")


# ---------------------------------------------------------------- Theodosius (Langa)

## Alüvyonun yüzü: yamacın dibinde düz, w ~46'da suya iner, yanlarda eski dalgakıranın içinde biter
static func _dolgu_y(s: float, w: float) -> float:
	var kiyi := 45.0 + 5.0 * sin(s * 0.11 + 0.6) + 2.0 * sin(s * 0.31)
	var y := DUZ + 0.1 * sin(s * 0.5 + w * 0.23) + 0.05 * sin(w * 0.9 - s * 0.7)
	y = lerpf(y, -3.8, smoothstep(kiyi, kiyi + 13.0, w))
	return lerpf(y, -4.2, smoothstep(43.0, 51.0, absf(s)))


static func _bz(s: float, w: float) -> float:
	return maxf(_yer(s, w), _dolgu_y(s, w))


static func _theodosius(parent: Node3D, d: Dressing, ag, rn: RandomNumberGenerator, tas: Array) -> void:
	# Düzlük (arazi: WorldWalk "terrain" diye üçgen üçgen katılaştırır)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const DS := 2.6
	const NS := 40
	const NW := 23
	var P := func(i: int, j: int) -> Array:
		var s := -52.0 + i * DS
		var w := 4.0 + j * DS
		var y := _dolgu_y(s, w)
		var c := Color("5f6a3c").lerp(Color("7b7348"), _h(floorf(s * 0.23), floorf(w * 0.27)))
		c = c.lerp(Color("6f5f45"), 1.0 - smoothstep(-1.6, -1.05, y))      # su kenarı çamur
		return [_n(s, w, y), c]
	for i in NS:
		for j in NW:
			var a: Array = P.call(i, j)
			var b: Array = P.call(i, j + 1)
			var c: Array = P.call(i + 1, j)
			var e: Array = P.call(i + 1, j + 1)
			for u: Array in [[a, b, c], [b, e, c]]:
				var n: Vector3 = ((u[1][0] as Vector3) - u[0][0]).cross((u[2][0] as Vector3) - u[0][0])
				for k: int in ([0, 1, 2] if n.y < 0.0 else [0, 2, 1]):
					st.set_color(u[k][1])
					st.set_normal((n if n.y > 0.0 else -n).normalized())
					st.add_vertex(u[k][0])
	var mi := MeshInstance3D.new()
	mi.name = "LangaDuzlugu"
	mi.mesh = st.commit()
	mi.material_override = Nature.ground_material()
	mi.set_meta("terrain", true)
	parent.add_child(mi)
	# Kapıdan düzlüğe inen eski liman yolu
	_tas_yol(ag, [Vector2(0, 1.2), Vector2(-2, 8), Vector2(-2, 16), Vector2(1, 24)], 1.9, _bz)
	# Dalgakıranın yarı gömülü taşları: yer yer sökülmüş iki sıra blok
	for e: float in [-1.0, 1.0]:
		var w := 14.0
		while w < 62.0:
			var L := rn.randf_range(1.6, 3.2)
			for sira in 2:
				if rn.randf() < 0.34:
					continue
				var s := e * (45.0 + sira * 2.1 + rn.randf_range(-0.3, 0.3))
				var ust := -0.95 + rn.randf_range(0.0, 0.85)
				var don := rn.randf_range(-0.12, 0.12)
				ag.kutu(_n(s, w + L * 0.5, -4.4), _yon(don, 1.0), _yon(1.0, -don), L, ust + 4.4, rn.randf_range(1.4, 2.0), TAS.darkened(rn.randf_range(0.1, 0.3)))
			w += L + rn.randf_range(0.1, 1.4)
		for k in 16:
			tas.append([_n(e * rn.randf_range(43.0, 50.0), rn.randf_range(30.0, 64.0), rn.randf_range(-2.0, -1.3)), rn.randf_range(0.7, 1.8), false])
	# Bostanlar: örme çit, kabartılmış tarhlar, sıra sıra sebze
	var bitki := {"cali": [], "servi": [], "cinar": [], "defne": [], "incir": []}
	var ta := DON.Gemi.Ag.new()
	var cit: Array = []
	var kutu: Array = []
	for b: Array in [[-41.0, -13.0, 28.0, 41.0], [9.0, 39.0, 30.0, 42.0]]:
		_cit(cit, kutu, b, rn)
		var satir := 0
		var w := float(b[2]) + 1.5
		while w < float(b[3]) - 1.0:
			var s := float(b[0]) + 1.4
			while s < float(b[1]) - 4.0:
				var sm := s + 2.0
				if absf(sm - (float(b[0]) + float(b[1])) * 0.5) > 1.6:      # ortada patika
					var y := _bz(sm, w)
					var egim := atan2(_bz(s + 3.8, w) - _bz(s + 0.2, w), 3.6)
					var bas := Basis(_yon(1, 0), Vector3.UP, _yon(1, 0).cross(Vector3.UP)) * Basis(Vector3.BACK, egim)
					DON.kutu(ta, Transform3D(bas, _n(sm, w, y + 0.06)), Vector3(3.9, 0.36, 1.05), Color("4e3d29").darkened(rn.randf() * 0.14), 0.12)
					var boy := [0.34, 0.55, 0.28][(satir + int(sm / 5.0)) % 3] as float
					for m in 6:
						for yan: float in [-0.26, 0.26]:
							bitki["cali"].append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * boy * rn.randf_range(0.85, 1.2)),
								_n(sm - 1.6 + m * 0.64, w + yan, y + 0.17 + (m - 2.5) * 0.64 * tan(egim))))
				s += 4.1
			w += 1.75
			satir += 1
	load("res://scripts/level/mutfak.gd").direkler(parent, cit, Color("6d543a"), 33)
	var tm: MeshInstance3D = DON.Gemi._koy(parent, ta, DON.kiyi_mat(), "LangaTarhi")
	tm.set_meta("no_walk", true)
	# Kuyu, bostancı kulübesi, araç gereç
	d.at(_n(-7.0, 34.0, _bz(-7.0, 34.0) - 0.04), 0.4).well(Vector3.ZERO)
	var k := MeshKit.new()
	var kr := RandomNumberGenerator.new()
	kr.seed = 77
	Landmarks1453._sh_hut(k, Vector3.ZERO, kr)
	for i in k.c.size():
		k.c[i] = k.c[i].srgb_to_linear()
	var km := ArrayMesh.new()
	km.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, Landmarks1453.front_faces(k.arrays()))
	var ku := MeshInstance3D.new()
	ku.name = "BostanKulubesi"
	ku.mesh = km
	ku.material_override = DON.kiyi_mat()
	ku.set_meta("no_walk", true)
	var ky := INF
	for q: Vector2 in [Vector2(2.6, 39.6), Vector2(6.4, 39.6), Vector2(2.6, 43.0), Vector2(6.4, 43.0)]:
		ky = minf(ky, _bz(q.x, q.y))
	ku.transform = Transform3D(Basis(Vector3.UP, atan2(Landmarks1453.SHORE_DIR.x, Landmarks1453.SHORE_DIR.y) + PI * 0.5), _n(4.5, 41.3, ky + 0.02))
	parent.add_child(ku)
	kutu.append([ku.transform.translated_local(Vector3(0, 1.4, 0)), Vector3(3.1, 2.8, 3.9)])
	d.at(_n(-9.5, 38.5, _bz(-9.5, 38.5) - 0.03), 1.0).fish_basket(Vector3.ZERO)
	d.at(_n(7.0, 26.5, _bz(7.0, 26.5) - 0.03), 0.3).firewood(Vector3.ZERO)
	# Su kenarında kamışlık, bostan kıyısında incir
	for i in 70:
		var s := rn.randf_range(-42.0, 42.0)
		var w := rn.randf_range(41.0, 54.0)
		var y := _dolgu_y(s, w)
		if y < -1.95 or y > -1.15:
			continue
		var t := Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3(0.45, 1.0, 0.45) * rn.randf_range(1.1, 1.8))
		bitki["cali"].append(Transform3D(t, _n(s, w, y - 0.1)))
	for q: Vector3 in [Vector3(-43.0, 33.0, 3.4), Vector3(-11.0, 27.0, 3.9), Vector3(41.0, 33.0, 3.2), Vector3(6.5, 34.0, 3.6)]:
		bitki["incir"].append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * q.z), _n(q.x, q.y, _bz(q.x, q.y) - 0.1)))
	DON.bitkiler(parent, bitki, 600.0)
	# Açık uçta üç balıkçı kayığı; biri çamura çekili
	var kay: Array = []
	var yaw := atan2(Landmarks1453.SEA_N.x, Landmarks1453.SEA_N.y)
	for q: Vector3 in [Vector3(-27.0, 66.0, 0.5), Vector3(20.0, 64.0, -0.7)]:
		kay.append(Transform3D(Basis(Vector3.UP, yaw + q.z), _n(q.x, q.y, World1453.SEA_Y)))
	var cs := -4.0
	var cw := 45.0
	while _dolgu_y(cs, cw) > World1453.SEA_Y - 0.15 and cw < 70.0:
		cw += 0.5
	var eg := atan2(_dolgu_y(cs, cw + 3.0) - _dolgu_y(cs, cw - 3.0), 6.0)
	kay.append(Transform3D(Basis(_yon(0, 1).cross(Vector3.UP) * -1.0, Vector3.UP, _yon(0, 1)) * Basis(Vector3.RIGHT, -eg), _n(cs, cw, maxf(_dolgu_y(cs, cw), World1453.SEA_Y) + 0.12)))
	_kayiklar(parent, kay)
	d.at(_n(-9.0, 43.0, _bz(-9.0, 43.0) - 0.03), 0.7).net(Vector3.ZERO)
	_kutular(parent, kutu)


## Örme çit (kazık ve dal) b: [s0, s1, w0, w1]; kapıya bakan yanın ortası giriş, açık. Kazıklar kendi yerinin zeminine çakılı
static func _cit(l: Array, kutu: Array, b: Array, rn: RandomNumberGenerator) -> void:
	var k: Array = [Vector2(b[0], b[2]), Vector2(b[1], b[2]), Vector2(b[1], b[3]), Vector2(b[0], b[3])]
	for e in 4:
		var a: Vector2 = k[e]
		var c: Vector2 = k[(e + 1) % 4]
		var L := a.distance_to(c)
		var n := roundi(L / 0.6)
		var yer: Array = []
		for i in n + 1:
			var q := a.lerp(c, float(i) / n)
			yer.append(_n(q.x, q.y, _bz(q.x, q.y)))
		var acik := func(i: int) -> bool: return e == 0 and absf((i + 0.5) / n - 0.5) * L < 1.3
		for i in n + 1:
			var p: Vector3 = yer[i]
			l.append([p - Vector3(0, 0.25, 0), p + Vector3(rn.randf_range(-0.04, 0.04), rn.randf_range(1.0, 1.2), rn.randf_range(-0.04, 0.04)), rn.randf_range(0.03, 0.042), 0.07, Color("6d543a").darkened(rn.randf() * 0.2)])
		var yan := Vector3((yer[1] as Vector3).z - (yer[0] as Vector3).z, 0, (yer[0] as Vector3).x - (yer[1] as Vector3).x).normalized()
		for j in 7:
			for i in n:
				if acik.call(i):
					continue
				var y := 0.12 + 0.13 * j
				var o := 0.045 if (i + j) % 2 == 0 else -0.045
				var p0: Vector3 = yer[i] + Vector3(0, y, 0)
				var p1: Vector3 = yer[i + 1] + Vector3(0, y, 0)
				var pm := (p0 + p1) * 0.5 + yan * o + Vector3(0, rn.randf_range(-0.02, 0.02), 0)
				var renk := Color("7c6345").lerp(Color("574330"), rn.randf())
				l.append([p0, pm, 0.015, 0.0, renk])
				l.append([pm, p1, 0.015, 0.0, renk])
		var i0 := 0
		while i0 < n:
			var i1 := mini(i0 + 5, n)
			if e == 0:
				while i0 < i1 and acik.call(i0):
					i0 += 1
				i1 = mini(i0 + 5, n)
				for q in range(i0, i1):
					if acik.call(q):
						i1 = q
						break
			if i1 <= i0:
				break
			var p0: Vector3 = yer[i0]
			var p1: Vector3 = yer[i1]
			var u := Vector3(p1.x - p0.x, 0, p1.z - p0.z)
			kutu.append([Transform3D(Basis(Vector3.UP, atan2(u.x, u.z)), (p0 + p1) * 0.5 + Vector3(0, 0.45, 0)), Vector3(0.16, 1.1 + absf(p1.y - p0.y), u.length())])
			i0 = i1


static func _kutular(parent: Node3D, l: Array) -> void:
	var body := StaticBody3D.new()
	body.name = "LangaKati"
	body.set_meta("wall", true)
	for k: Array in l:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = k[1]
		cs.shape = bs
		cs.transform = k[0]
		body.add_child(cs)
	parent.add_child(body)
