extends RefCounted
## Çömlekçi çarkından çıkma amfora ve küp (iki top, bir silindir ve iki çubuktu: yumurta gibi havada duruyor, kulpları
## gövdeye değmiyordu). Üç biçim; gövdesi tarak izli, dibi oturan ayaklı, kulpları kıvrık. Toplu çizilir.
## class_name YOK: preload ya da load ile kullanılır.

static var _agl := {}
static var _mat: StandardMaterial3D

## [yarıçap, y] yandan görünüş; son noktalar ağzın içi (koyu)
const PROFIL := [
	# sivri dipli şarap amforası (armut gövde, uzun kulp)
	[[0.0, 0.0], [0.052, 0.0], [0.060, 0.012], [0.050, 0.030], [0.066, 0.058], [0.118, 0.140], [0.166, 0.240], [0.196, 0.350], [0.204, 0.440], [0.194, 0.520],
		[0.160, 0.600], [0.108, 0.660], [0.070, 0.700], [0.058, 0.740], [0.056, 0.810], [0.062, 0.838], [0.080, 0.850], [0.084, 0.868], [0.078, 0.884], [0.062, 0.888]],
	# yuvarlak yağ amforası (Marmara işi, kısa boyunlu)
	[[0.0, 0.0], [0.074, 0.0], [0.082, 0.014], [0.074, 0.032], [0.120, 0.080], [0.186, 0.170], [0.226, 0.280], [0.234, 0.370], [0.216, 0.460], [0.168, 0.540],
		[0.112, 0.586], [0.074, 0.612], [0.062, 0.644], [0.060, 0.690], [0.066, 0.712], [0.084, 0.722], [0.088, 0.738], [0.082, 0.752], [0.066, 0.756]],
	# dar gövdeli, omuzlu
	[[0.0, 0.0], [0.056, 0.0], [0.064, 0.012], [0.056, 0.028], [0.090, 0.080], [0.124, 0.190], [0.146, 0.330], [0.160, 0.470], [0.166, 0.560], [0.148, 0.630],
		[0.104, 0.680], [0.066, 0.710], [0.054, 0.748], [0.052, 0.820], [0.058, 0.846], [0.076, 0.856], [0.080, 0.874], [0.074, 0.890], [0.058, 0.894]]]
## kulp: [boyunda çıkış y, en yüksek y, omuzda bağlandığı y, dışa açılma]
const KULP := [[0.800, 0.905, 0.612, 0.158], [0.676, 0.735, 0.545, 0.176], [0.806, 0.900, 0.640, 0.146]]


static func _r(pr: Array, y: float) -> float:
	var son := 0.0
	for i in range(1, pr.size()):
		if float(pr[i][1]) >= y:
			var a: Array = pr[i - 1]
			var b: Array = pr[i]
			return lerpf(a[0], b[0], (y - float(a[1])) / maxf(float(b[1]) - float(a[1]), 0.0001))
		son = pr[i][0]
	return son


static func ag(b: int) -> ArrayMesh:
	if _agl.has(b):
		return _agl[b]
	var pr: Array = PROFIL[b]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var S := 22
	# halkalar: gövdede tarak izi için sık
	var hl: Array = []      # [r, y, renk çarpanı]
	for i in pr.size() - 1:
		var a: Array = pr[i]
		var c: Array = pr[i + 1]
		var par := 3 if float(a[1]) > 0.13 and float(c[1]) < 0.60 else 1
		for k in par:
			var t := float(k) / par
			hl.append([lerpf(a[0], c[0], t), lerpf(a[1], c[1], t)])
	hl.append(pr[pr.size() - 1])
	var ust := float(pr[pr.size() - 1][1])
	hl.append([float(pr[pr.size() - 1][0]) * 0.80, ust - 0.030])
	hl.append([float(pr[pr.size() - 1][0]) * 0.72, ust - 0.110])
	hl.append([0.0, ust - 0.125])
	var n := hl.size()
	var renk := func(i: int, a: float) -> Color:
		if i >= n - 3:
			return Color(0.20, 0.17, 0.15)      # ağzın içi
		var y: float = hl[i][1]
		var k := 1.0
		if y > 0.14 and y < 0.60:
			k = 0.90 if i % 2 == 0 else 1.05      # tarak izi
		k *= lerpf(0.66, 1.0, smoothstep(0.0, 0.16, y + 0.03 * sin(a * 3.0 + b)))      # dibi topraklı
		var tuz := smoothstep(0.45, 0.95, sin(a * 2.0 + b * 1.7) * 0.6 + sin(y * 9.0 + a * 3.0 + b) * 0.5)      # beyaz kireç lekesi
		var c := Color(k, k, k).lerp(Color(1.22, 1.26, 1.30), 0.45 * tuz)
		if y > ust - 0.045:
			c = c.lightened(0.10)
		return c
	var nok := func(i: int, j: int) -> Vector3:
		var a := TAU * j / S
		var r: float = hl[i][0]
		if i % 2 == 0 and float(hl[i][1]) > 0.14 and float(hl[i][1]) < 0.60:
			r -= 0.0035
		return Vector3(cos(a) * r, hl[i][1], sin(a) * r)
	var nor := func(i: int, j: int) -> Vector3:
		var p: Array = hl[maxi(i - 1, 0)]
		var q: Array = hl[mini(i + 1, n - 1)]
		var a := TAU * j / S
		var dr: float = float(q[0]) - float(p[0])
		var dy: float = float(q[1]) - float(p[1])
		return Vector3(cos(a) * dy, -dr, sin(a) * dy).normalized()
	for i in n - 1:
		for j in S:
			for e: Array in [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]:
				st.set_color(renk.call(e[0], TAU * e[1] / S))
				st.set_normal(nor.call(e[0], e[1]))
				st.add_vertex(nok.call(e[0], e[1]))
	# iki kulp: boyundan çıkar, kavis yapar, omuza oturur (yassı şerit kesit)
	var kl: Array = KULP[b]
	for s: float in [-1.0, 1.0]:
		var p0 := Vector2(_r(pr, kl[0]) - 0.012, kl[0])
		var p3 := Vector2(_r(pr, kl[2]) - 0.012, kl[2])
		var p1 := Vector2(float(kl[3]) * 0.78, float(kl[1]) + 0.035)
		var p2 := Vector2(float(kl[3]) * 1.12, lerpf(kl[2], kl[1], 0.62))
		var N := 9
		var hal: Array = []
		var hn: Array = []
		for i in N + 1:
			var t := float(i) / N
			var u := 1.0 - t
			var q := p0 * u * u * u + p1 * 3.0 * u * u * t + p2 * 3.0 * u * t * t + p3 * t * t * t
			var d := ((p1 - p0) * 3.0 * u * u + (p2 - p1) * 6.0 * u * t + (p3 - p2) * 3.0 * t * t).normalized()
			var dik := Vector2(-d.y, d.x)
			var hr: Array = []
			var hq: Array = []
			for j in 8:
				var a := TAU * j / 8.0
				var v := dik * (cos(a) * 0.011)
				var nv := dik * cos(a) * 2.0
				hr.append(Vector3(s * (q.x + v.x), q.y + v.y, sin(a) * 0.021))
				hq.append(Vector3(s * nv.x, nv.y, sin(a)).normalized())
			hal.append(hr)
			hn.append(hq)
		for i in N:
			for j in 8:
				var j1 := (j + 1) % 8
				for e: Array in ([[i, j], [i + 1, j], [i + 1, j1], [i, j], [i + 1, j1], [i, j1]] if s > 0.0 else [[i, j], [i + 1, j1], [i + 1, j], [i, j], [i, j1], [i + 1, j1]]):
					st.set_color(Color(0.94, 0.93, 0.92))
					st.set_normal(hn[e[0]][e[1]])
					st.add_vertex(hal[e[0]][e[1]])
	var m := st.commit()
	_agl[b] = m
	return m


static func mat() -> StandardMaterial3D:
	if _mat == null:
		_mat = Props.mat(Color.WHITE, 0.0, false, "concrete", false).duplicate() as StandardMaterial3D
		_mat.uv1_scale = Vector3.ONE * 1.7      # pişmiş toprağın alacası (düz renk plastik gibi parlıyordu)
		_mat.rim_enabled = false
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.85
	return _mat


## l: [[Transform3D (dip ortası), Color], …]
static func toplu(parent: Node3D, l: Array) -> void:
	var ks := [[[], []], [[], []], [[], []]]
	for e: Array in l:
		var o: Vector3 = (e[0] as Transform3D).origin
		var b := posmod(int(floor(o.x * 7.3) + floor(o.z * 5.1)), 3)
		ks[b][0].append(e[0])
		# her çömlekçinin kili başka: kızıldan boza
		ks[b][1].append((e[1] as Color).lerp(Color("a8917a"), 0.18 + 0.50 * fposmod(o.x * 2.7 + o.z * 4.3, 1.0)))
	for b in 3:
		if (ks[b][0] as Array).is_empty():
			continue
		var mi: MultiMeshInstance3D = Scenery.scatter(parent, ag(b), ks[b][0], ks[b][1], mat())
		mi.name = "Amfora%d" % b
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		mi.visibility_range_end = 120.0
