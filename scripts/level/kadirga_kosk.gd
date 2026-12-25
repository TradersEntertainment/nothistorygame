extends RefCounted
## Karadan yürütülen kadırganın üst yapısı (slipway): kıç köşkü, küpeşte, güverte kalasları, boyalı kalkanlar. class_name YOK.
## Köşk kahverengi bir kutu ve altın levhaydı; kalkanlar düz disk, küpeşte gövdeden taşan düz çubuktu. Şimdi: oymalı korkuluklu
## kıç seddi, dört ahşap kasnağa gerili çizgili kumaş tente (kasnak aralarında sarkar, etekleri dilimli), bordayı izleyen küpeşte,
## göbekli kalkanlar. Ölçüler kadırganın gövde yerelinde (kök x,y'de 1,7 kat büyür).

const PROFIL := [[-9.6, 0.06, 2.5], [-8.0, 0.9, 2.15], [-5.0, 1.5, 1.95], [0.0, 1.72, 1.9], [4.0, 1.62, 1.95], [6.5, 1.3, 2.35], [7.7, 0.85, 2.9]]
const ALTIN := Color("c39a42")
const AHSAP := Color("7a5232")
const KIZIL := Color("a32a2a")


## z'de (yarı en, küpeşte üstü)
static func kesit(z: float) -> Vector2:
	for i in PROFIL.size() - 1:
		if z <= float(PROFIL[i + 1][0]):
			var t := clampf((z - float(PROFIL[i][0])) / (float(PROFIL[i + 1][0]) - float(PROFIL[i][0])), 0.0, 1.0)
			return Vector2(lerpf(PROFIL[i][1], PROFIL[i + 1][1], t), lerpf(PROFIL[i][2], PROFIL[i + 1][2], t))
	return Vector2(PROFIL[-1][1], PROFIL[-1][2])


static func _uc(st: SurfaceTool, p: Array, n: Array, c: Array) -> void:
	var nn: Vector3 = (n[0] as Vector3) + n[1] + n[2]
	var s: Array = [0, 1, 2] if ((p[1] as Vector3) - p[0]).cross((p[2] as Vector3) - p[0]).dot(nn) < 0.0 else [0, 2, 1]
	for i: int in s:
		st.set_normal((n[i] as Vector3).normalized())
		st.set_color(c[i])
		st.add_vertex(p[i])


## Noktalar boyunca boru (kasnak, korkuluk); r: tek sayı ya da nokta başına dizi
static func _boru(st: SurfaceTool, yol: Array, r: float, renk: Color, seg := 7) -> void:
	var hal: Array = []
	for i in yol.size():
		var a: Vector3 = yol[maxi(i - 1, 0)]
		var b: Vector3 = yol[mini(i + 1, yol.size() - 1)]
		var y := (b - a).normalized()
		var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		var h: Array = []
		for k in seg + 1:
			var an := TAU * k / seg
			var n := x * cos(an) + z * sin(an)
			h.append([(yol[i] as Vector3) + n * r, n])
		hal.append(h)
	for i in hal.size() - 1:
		for k in seg:
			var A: Array = hal[i][k]
			var B: Array = hal[i][k + 1]
			var C: Array = hal[i + 1][k + 1]
			var D: Array = hal[i + 1][k]
			_uc(st, [A[0], B[0], C[0]], [A[1], B[1], C[1]], [renk, renk, renk])
			_uc(st, [A[0], C[0], D[0]], [A[1], C[1], D[1]], [renk, renk, renk])


## Torna: tabanı p, ekseni y; profil [[r, h, renk]…]
static func _torna(st: SurfaceTool, xf: Transform3D, pr: Array, seg := 8) -> void:
	for j in pr.size() - 1:
		var r0: float = pr[j][0]
		var r1: float = pr[j + 1][0]
		var y0: float = pr[j][1]
		var y1: float = pr[j + 1][1]
		var e := Vector2(y1 - y0, r0 - r1)
		e = e.normalized() if e.length() > 0.0001 else Vector2(0, 1)
		for k in seg:
			var p: Array = []
			var n: Array = []
			for q: Array in [[r0, y0, k], [r0, y0, k + 1], [r1, y1, k + 1], [r1, y1, k]]:
				var a := TAU * int(q[2]) / seg
				p.append(xf * Vector3(cos(a) * float(q[0]), q[1], sin(a) * float(q[0])))
				n.append((xf.basis * Vector3(cos(a) * e.x, e.y, sin(a) * e.x)).normalized())
			var c0: Color = pr[j][2]
			var c1: Color = pr[j + 1][2]
			_uc(st, [p[0], p[1], p[2]], [n[0], n[1], n[2]], [c0, c0, c1])
			_uc(st, [p[0], p[2], p[3]], [n[0], n[2], n[3]], [c0, c1, c1])


static func kur(govde: Node3D) -> void:
	var mutfak: GDScript = load("res://scripts/level/mutfak.gd")
	var rng := RandomNumberGenerator.new()
	rng.seed = 2204
	# --- güverte: boyuna kalaslar, her biri bordaya kadar (tek kutu pruvada gövdeden dışarı taşıyordu)
	var ks: Array = []
	for i in 13:
		var x := (i - 6) * 0.235
		var z0 := -9.0
		while z0 < 0.0 and kesit(z0).x < absf(x) + 0.17:
			z0 += 0.1
		var z := z0
		while z < 4.75:
			var L := minf(rng.randf_range(2.2, 3.6), 4.8 - z)
			ks.append([Vector3(0.225, 0.07, L - 0.02), Vector3(x, 1.87 + rng.randf_range(-0.004, 0.004), z + L * 0.5), Color("a07c52").darkened(rng.randf_range(0.0, 0.22)).lightened(rng.randf_range(0.0, 0.08))])
			z += L
	# --- kıç seddi: iki basamak yüksek döşeme, önünde alçak alın tahtası ve basamak
	for i in 9:
		var zz := 4.92 + i * 0.27
		var hw := kesit(zz).x - 0.12
		ks.append([Vector3(hw * 2.0, 0.05, 0.255), Vector3(0, 2.2 + maxf(0.0, zz - 6.2) * 0.26, zz), Color("946c44").darkened(rng.randf_range(0.0, 0.2))])
	for i in 11:
		ks.append([Vector3(0.235, 0.33, 0.05), Vector3((i - 5) * 0.24, 2.04, 4.78), Color("7c2a24") if i % 2 == 0 else Color("8c6236")])
	ks.append([Vector3(2.75, 0.05, 0.09), Vector3(0, 2.215, 4.76), ALTIN])
	ks.append([Vector3(0.62, 0.13, 0.26), Vector3(0, 1.965, 4.6), AHSAP])
	mutfak.kalaslar(govde, ks)

	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# --- küpeşte: bordanın üst kenarını izler
	for s: float in [-1.0, 1.0]:
		var yol: Array = []
		for i in 34:
			var zz := lerpf(-8.6, 7.6, i / 33.0)
			var k := kesit(zz)
			yol.append(Vector3(s * (k.x + 0.005), k.y + 0.045, zz))
		_boru(st, yol, 0.052, ALTIN.darkened(0.08), 6)
		var alt: Array = []
		for q: Vector3 in yol:
			alt.append(q + Vector3(s * 0.02, -0.2, 0))
		_boru(st, alt, 0.026, ALTIN.darkened(0.2), 5)
		# --- kalkanlar: göbekli yuvarlak, demir çemberli, iki renk
		for i in 7:
			var zz := -5.4 + i * 1.45
			var k := kesit(zz)
			var b := Basis(Vector3.BACK, -s * (PI * 0.5 - 0.1)) * Basis(Vector3.UP, i * 0.7)
			var c: Color = [Color("a32a2a"), Color("d8bf72"), Color("2f5586"), Color("3c6e46")][i % 4]
			var c2: Color = [Color("d8bf72"), Color("a32a2a"), Color("e0d8c2"), Color("d8bf72")][i % 4]
			_torna(st, Transform3D(b, Vector3(s * (k.x + 0.035), k.y - 0.04, zz)), [[0.215, -0.012, Color("35302c")], [0.22, 0.012, Color("4a4541")], [0.192, 0.026, Color("4a4541")], [0.19, 0.026, c],
				[0.13, 0.05, c], [0.128, 0.05, c2], [0.098, 0.058, c2], [0.096, 0.058, c], [0.056, 0.066, c], [0.055, 0.07, ALTIN], [0.04, 0.102, ALTIN], [0.0, 0.114, ALTIN.lightened(0.15)]], 16)
		# --- korkuluk: tornalı babalar ve tırabzan
		var tir: Array = []
		for i in 9:
			var zz := 4.95 + i * 0.27
			var k := kesit(zz)
			var p := Vector3(s * (k.x - 0.06), k.y + 0.04, zz)
			_torna(st, Transform3D(Basis.IDENTITY, p), [[0.034, 0.0, AHSAP], [0.034, 0.03, AHSAP], [0.018, 0.05, KIZIL], [0.032, 0.12, KIZIL], [0.018, 0.2, KIZIL], [0.03, 0.225, ALTIN], [0.03, 0.25, ALTIN]], 7)
			tir.append(p + Vector3(0, 0.27, 0))
		_boru(st, tir, 0.036, AHSAP.darkened(0.1), 6)
	# --- tente kasnakları (yarım çember ahşap) ve kumaş
	var zs := [4.98, 5.62, 6.26, 6.9]
	var dip := func(z: float) -> Vector3: return Vector3(kesit(z).x - 0.1, kesit(z).y + 0.28, z)      # yarı en, etek yüksekliği
	var tepe := func(z: float) -> float: return 0.98 - 0.05 * absf(z - 5.6)
	var nokta := func(z: float, a: float, ek: float) -> Vector3:
		var d: Vector3 = dip.call(z)
		return Vector3(cos(a) * (d.x + ek), d.y + 0.06 + sin(a) * (float(tepe.call(z)) + ek), z)
	for z: float in zs:
		var yol: Array = []
		for i in 21:
			yol.append(nokta.call(z, PI * i / 20.0, -0.022))
		yol.push_front((yol[0] as Vector3) + Vector3(0, -0.3, 0))
		yol.append((yol[-1] as Vector3) + Vector3(0, -0.3, 0))
		_boru(st, yol, 0.03, AHSAP.lightened(0.05), 7)
	var NZ := 30
	var NA := 40
	var kumas := func(j: int, i: int) -> Array:
		var z := lerpf(4.9, 6.98, float(j) / NZ)
		var u := float(i) / NA
		var a := PI * u
		var enk := 1.0      # kasnaklar arasında kumaş sarkar
		for q: float in zs:
			enk = minf(enk, absf(z - q) / 0.32)
		var ek := 0.012 - 0.055 * enk * enk * (0.35 + 0.65 * sin(a)) + 0.006 * sin(z * 19.0 + a * 7.0)
		var p: Vector3 = nokta.call(z, a, ek)
		var serit := int(u * 14.0) % 2
		var c := Color("a62f2c") if serit == 0 else Color("d9b45c")
		if j < 2 or j > NZ - 2 or i < 1 or i > NA - 1:
			c = Color("7a1f22")
		c = c.darkened(0.12 * enk).lightened(0.05 * sin(z * 9.0 + u * 21.0))
		return [p, c]
	var izgara: Array = []
	for j in NZ + 1:
		var sat: Array = []
		for i in NA + 1:
			sat.append(kumas.call(j, i))
		izgara.append(sat)
	var nor := func(j: int, i: int) -> Vector3:
		var dz: Vector3 = (izgara[mini(j + 1, NZ)][i][0] as Vector3) - izgara[maxi(j - 1, 0)][i][0]
		var da: Vector3 = (izgara[j][mini(i + 1, NA)][0] as Vector3) - izgara[j][maxi(i - 1, 0)][0]
		var n := dz.cross(da).normalized()
		var m := Vector3(0, (izgara[j][0][0] as Vector3).y, (izgara[j][i][0] as Vector3).z)
		return n if n.dot((izgara[j][i][0] as Vector3) - m) > 0.0 else -n
	for yuz: float in [1.0, -1.0]:      # dış ve iç yüz: iç yüz gölgeli
		for j in NZ:
			for i in NA:
				var P: Array = []
				var N: Array = []
				var C: Array = []
				for q: Array in [[j, i], [j, i + 1], [j + 1, i + 1], [j + 1, i]]:
					var n: Vector3 = nor.call(q[0], q[1])
					P.append((izgara[q[0]][q[1]][0] as Vector3) + (Vector3.ZERO if yuz > 0.0 else -n * 0.006))
					N.append(n * yuz)
					var c: Color = izgara[q[0]][q[1]][1]
					C.append(c if yuz > 0.0 else c.darkened(0.45))
				_uc(st, [P[0], P[1], P[2]], [N[0], N[1], N[2]], [C[0], C[1], C[2]])
				_uc(st, [P[0], P[2], P[3]], [N[0], N[2], N[3]], [C[0], C[2], C[3]])
	# --- etek: iki yanda ve önde dilimli saçak
	for s: int in [0, NA]:
		for j in NZ:
			var a: Vector3 = izgara[j][s][0]
			var b: Vector3 = izgara[j + 1][s][0]
			var h0 := 0.09 + 0.045 * absf(sin(j * PI / 3.0))
			var h1 := 0.09 + 0.045 * absf(sin((j + 1) * PI / 3.0))
			for y: float in [1.0, -1.0]:
				var nn := Vector3(y * (1.0 if s == 0 else -1.0), 0, 0)
				var c := Color("c39a42") if y > 0.0 else Color("7a5a2a")
				_uc(st, [a, b, b - Vector3(0, h1, 0)], [nn, nn, nn], [c, c, c])
				_uc(st, [a, b - Vector3(0, h1, 0), a - Vector3(0, h0, 0)], [nn, nn, nn], [c, c, c])
	for i in NA:
		var a: Vector3 = izgara[0][i][0]
		var b: Vector3 = izgara[0][i + 1][0]
		var m := Vector3(0, (izgara[0][0][0] as Vector3).y, a.z)
		var h0 := 0.07 + 0.06 * absf(sin(i * PI / 4.0))
		var h1 := 0.07 + 0.06 * absf(sin((i + 1) * PI / 4.0))
		var a2 := a + (m - a).normalized() * h0
		var b2 := b + (m - b).normalized() * h1
		for y: float in [1.0, -1.0]:
			var nn := Vector3(0, 0, -y)
			var c := Color("c39a42") if y > 0.0 else Color("7a5a2a")
			_uc(st, [a, b, b2], [nn, nn, nn], [c, c, c])
			_uc(st, [a, b2, a2], [nn, nn, nn], [c, c, c])
	# --- kasnak tepelerinde altın topuz
	for z: float in [zs[0], zs[3]]:
		var p: Vector3 = nokta.call(z, PI * 0.5, 0.0)
		_torna(st, Transform3D(Basis.IDENTITY, p), [[0.03, -0.02, ALTIN], [0.05, 0.03, ALTIN], [0.02, 0.06, ALTIN], [0.045, 0.1, ALTIN.lightened(0.1)], [0.012, 0.15, ALTIN], [0.0, 0.24, ALTIN]], 9)
	var mi := MeshInstance3D.new()
	mi.name = "KicKosku"
	mi.mesh = st.commit()
	var mt := StandardMaterial3D.new()
	mt.vertex_color_use_as_albedo = true
	mt.roughness = 0.85
	mt.metallic_specular = 0.25
	mi.material_override = mt
	mi.set_meta("no_bake", true)
	mi.set_meta("no_walk", true)
	govde.add_child(mi)
