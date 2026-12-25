extends RefCounted
## Tuğ: boyalı gönder, tepesinde yaldızlı top, altında ayrı boylarda bağlanmış üç at kuyruğu (üstü örgülü, ucu serbest kıl).
## Hazır model (tug2) tek parça kara bir külahtı, eğri sopada kapalı şemsiye gibi duruyordu. Tek ağ, bütün tuğlar paylaşır.

static var _ag := {}
static var _mat: StandardMaterial3D = null


static func koy(parent: Node3D, p: Vector3, boy := 3.1, yaw := 0.0, tur := 0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Tug"
	mi.mesh = ag(tur)
	mi.material_override = malzeme()
	mi.position = p
	mi.rotation.y = yaw
	mi.scale = Vector3.ONE * (boy / 3.1)
	mi.set_meta("no_walk", true)
	mi.set_meta("no_bake", true)
	parent.add_child(mi)
	return mi


static func malzeme() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat.roughness = 0.8
		_mat.metallic_specular = 0.25
	return _mat


## tur 0: doru, kır ve kına kızılı kuyruk; 1: kır, al, doru
static func ag(tur: int) -> ArrayMesh:
	if _ag.has(tur):
		return _ag[tur]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 907 + tur
	var al := Color("7a2a22")
	var altin := Color("c79a3c")
	# gönder: dipte demir pabuç, al boya, iki yaldızlı bilezik
	_boru(st, [[-0.25, 0.022, Color("3a3632")], [0.12, 0.024, Color("3a3632")], [0.12, 0.027, al], [1.35, 0.026, al], [1.35, 0.031, altin], [1.41, 0.031, altin],
		[1.41, 0.026, al], [2.72, 0.022, al], [2.72, 0.034, altin], [2.76, 0.040, altin], [2.80, 0.026, altin]])
	# top ve tepesindeki sivri alem
	var top: Array = []
	for i in 9:
		var a := PI * i / 8.0
		top.append([2.885 - cos(a) * 0.098, maxf(sin(a) * 0.104, 0.012), altin.lightened(0.12 * float(i) / 8.0)])
	top.append_array([[3.0, 0.02, altin], [3.03, 0.026, altin], [3.1, 0.002, altin]])
	_boru(st, top)
	# bağ: keçe ve renkli yün sargı
	_boru(st, [[2.5, 0.03, al.darkened(0.2)], [2.52, 0.052, al.darkened(0.1)], [2.6, 0.056, Color("c8b890")], [2.66, 0.05, al.darkened(0.1)], [2.71, 0.034, al]])
	var renk := [Color("4a2c1c"), Color("cfc4ac"), Color("8a4326")]
	if tur == 1:
		renk = [Color("d2c8b2"), Color("7c2c20"), Color("4a2c1c")]
	var boylar := [1.22, 0.98, 1.1]
	for k in 3:
		var a0 := TAU * k / 3.0 + 0.5
		var bas := Vector3(cos(a0) * 0.06, 2.54, sin(a0) * 0.06)
		_kuyruk(st, bas, a0, boylar[k], renk[k], r)
	_ag[tur] = st.commit()
	return _ag[tur]


## Döndürme yüzeyi: [[y, yarıçap, renk], …]
static func _boru(st: SurfaceTool, l: Array) -> void:
	var n := 12
	for i in l.size() - 1:
		var y0: float = l[i][0]
		var y1: float = l[i + 1][0]
		var r0: float = l[i][1]
		var r1: float = l[i + 1][1]
		var c: Color = l[i + 1][2] if i + 1 < l.size() else l[i][2]
		var nd := Vector2(y1 - y0, r0 - r1).normalized()
		if nd == Vector2.ZERO:
			nd = Vector2(1, 0)
		for s in n:
			var a := TAU * s / n
			var b := TAU * (s + 1) / n
			var d0 := Vector3(cos(a), 0, sin(a))
			var d1 := Vector3(cos(b), 0, sin(b))
			for q: Array in [[d0, r0, y0], [d1, r0, y0], [d1, r1, y1], [d0, r0, y0], [d1, r1, y1], [d0, r1, y1]]:      # ön yüz (saat yönü) dışa
				var d: Vector3 = q[0]
				st.set_color(c)
				st.set_normal((d * nd.x + Vector3.UP * nd.y).normalized())
				st.add_vertex(d * float(q[1]) + Vector3.UP * float(q[2]))


## Bir at kuyruğu: üst üçte biri örgü (boğumlu), altı serbest kıl telleri; hafif dışa açılır, uçları düzensiz
static func _kuyruk(st: SurfaceTool, bas: Vector3, aci: float, boy: float, renk: Color, r: RandomNumberGenerator) -> void:
	var dis := Vector3(cos(aci), 0, sin(aci))
	var yan := Vector3(-dis.z, 0, dis.x)
	var orgu := boy * 0.3
	var yol := func(t: float) -> Vector3:      # t: aşağı doğru metre
		return bas + dis * (0.035 * sin(minf(t / 0.25, 1.0) * PI * 0.5) + 0.05 * t * t) - Vector3.UP * t
	# örgü: üst üste binen boğumlar
	var nb := 7
	for i in nb:
		var t := orgu * (i + 0.5) / nb
		var o: Vector3 = yol.call(t) + yan * (0.008 if i % 2 else -0.008)
		_bogum(st, o, 0.034, orgu / nb * 0.82, renk.darkened(0.08 * float(i % 2)))
	_bogum(st, yol.call(orgu + 0.012), 0.039, 0.026, Color("a8842f"))      # ucu telle bağlı
	# serbest kıl
	for i in 84:
		var a := r.randf() * TAU
		var u := sqrt(r.randf())
		var ac := dis * cos(a) + yan * sin(a)
		var son := boy - orgu - absf(r.randfn(0.0, 0.09))
		var sal := yan * r.randf_range(-0.05, 0.05)
		var c := renk.darkened(r.randf() * 0.3).lightened(r.randf() * 0.1)
		var en := r.randf_range(0.0055, 0.0095)
		var tan := (yan * cos(a) - dis * sin(a)).normalized()
		var once := Vector3.ZERO
		for j in 7:
			var v := j / 6.0
			var acil := 0.024 + 0.066 * sin(minf(v * 1.5, 1.0) * PI * 0.5) - 0.03 * v * v
			var q: Vector3 = yol.call(orgu + son * v) + ac * u * acil + sal * v * v
			if j > 0:
				var e0 := en * (1.0 - 0.75 * pow((j - 1) / 6.0, 3.0))
				var e1 := en * (1.0 - 0.75 * pow(v, 3.0))
				var nn := (ac * maxf(u, 0.35) + Vector3.UP * 0.25).normalized()
				var ks := [once - tan * e0, once + tan * e0, q + tan * e1, once - tan * e0, q + tan * e1, q - tan * e1]
				if ((ks[1] - ks[0]) as Vector3).cross(ks[2] - ks[0]).dot(ac) > 0.0:      # ön yüz dışa: ters dönünce kıl kararıyor
					ks = [ks[0], ks[2], ks[1], ks[3], ks[5], ks[4]]
				for k: Vector3 in ks:
					st.set_color(c.darkened(0.12 * (1.0 - v)))
					st.set_normal(nn)
					st.add_vertex(k)
			once = q


static func _bogum(st: SurfaceTool, o: Vector3, en: float, yari: float, c: Color) -> void:
	var n := 7
	for j in 4:
		var f0 := PI * j / 4.0
		var f1 := PI * (j + 1) / 4.0
		for s in n:
			var a := TAU * s / n
			var b := TAU * (s + 1) / n
			var p := func(f: float, g: float) -> Vector3: return Vector3(sin(f) * cos(g), cos(f), sin(f) * sin(g))
			var k := [p.call(f0, a), p.call(f1, a), p.call(f1, b), p.call(f0, a), p.call(f1, b), p.call(f0, b)]
			for d: Vector3 in k:
				st.set_color(c)
				st.set_normal(d)
				st.add_vertex(o + d * Vector3(en, yari, en))
