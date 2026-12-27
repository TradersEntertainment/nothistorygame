extends RefCounted
## Kır eşyası (Bölüm 31o Eyüp yamacı): pınar (kaya, taştan inen su, taş göze), kuru yalak, yıldırım yarığı çınar, eski mezar
## taşları, el izli dikili taş, kazı çukuru, kök, yazılı taş levha, yeşil bezli işaret kazığı, çiçek ve ot kümeleri.
## preload ile kullanılır (class_name yok). Bütün ağlar tek yüzey; doku Moloz.tas_mat (tepe rengi + taş dokusu).

const Moloz := preload("res://scripts/level/moloz.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const KUMAS := preload("res://scripts/world/ist/kumas.gd")
const BitkiKit := preload("res://scripts/level/bitki_kit.gd")
const SU := preload("res://scripts/level/pinar_su.gdshader")
const ALEV := preload("res://scripts/level/yangin_alevi.gdshader")
const KUMAS_YER := preload("res://scripts/level/yer_kumasi.gdshader")
const AtesSesi := preload("res://scripts/ses/ates_sesi.gd")
const TAS := Color("a29a88")
const YOSUN := Color("5e6a3c")


static func _nz(tohum: int, sik := 1.0) -> FastNoiseLite:
	var n := FastNoiseLite.new()
	n.seed = tohum
	n.frequency = sik
	n.fractal_octaves = 3
	return n


static func _ag(parent: Node3D, st: SurfaceTool, m: Material, ad: String) -> MeshInstance3D:
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = st.commit()
	mi.material_override = m
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	return mi


## Kaya: rastgele düzlemlerin kestiği kütle (kırık yüzlü, kenarları hafif yuvarlak); üstü yosunlu, dibi koyu.
## islak: x,z düzleminde [Vector2 merkez, yarıçap]; o çevrede taş ıslanıp koyulaşır
static func kaya(st: SurfaceTool, n0: Array, c: Vector3, r: Vector3, tohum: int, islak: Array = []) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var nz := _nz(tohum, 1.6)
	var dz: Array = []
	for i in 17:
		var v := Vector3(rn.randf_range(-1, 1), rn.randf_range(-0.7, 1), rn.randf_range(-1, 1)).normalized()
		dz.append([v, rn.randf_range(0.70, 0.98)])
	var H := 18
	var S := 28
	var ton := TAS.darkened(rn.randf_range(0.0, 0.14)).lerp(Color("8d8a80"), rn.randf() * 0.6)
	for h in H + 1:
		var f := PI * h / H
		for k in S + 1:
			var a := TAU * (k % S) / S
			var d := Vector3(sin(f) * cos(a), cos(f), sin(f) * sin(a))
			var u := 1.08
			for p: Array in dz:
				var q := d.dot(p[0])
				if q > 0.05:
					u = minf(u, float(p[1]) / q)
			var g := nz.get_noise_3dv(d * 2.4 + c)
			var v := d * (u + 0.05 * g) * r
			var ust := smoothstep(0.35, 0.95, d.y + 0.45 * g)
			var co := ton.lightened(0.10 * maxf(0.0, g)).lerp(YOSUN, 0.62 * ust)
			co = co.darkened(0.30 * smoothstep(0.25, -0.35, v.y / r.y + 0.2) + 0.12 * maxf(0.0, -g))
			var w := c + v
			for s: Array in islak:
				var uz := Vector2(w.x, w.z).distance_to(s[0])
				co = co.darkened(0.42 * smoothstep(float(s[1]), float(s[1]) * 0.35, uz))
			st.set_color(co)
			st.add_vertex(w)
	for h in H:
		for k in S:
			var q: int = int(n0[0]) + h * (S + 1) + k
			for i: int in [q, q + S + 1, q + 1, q + 1, q + S + 1, q + S + 2]:
				st.add_index(i)
	n0[0] = int(n0[0]) + (H + 1) * (S + 1)


static func _su_mat(akis: float, dusme := Vector2.ZERO) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SU
	m.set_shader_parameter("akis", akis)
	m.set_shader_parameter("dusme", dusme)
	return m


## Yuvarlak su yüzü (UV: metre, merkezden). sig 1: avuç derinliğinde duru su, dibindeki çakıl görünür; 0: derin, koyu su
static func su_yuzu(parent: Node3D, p: Vector3, r: Vector2, dusme := Vector2.ZERO, sig := 1.0) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var S := 30
	st.set_color(Color.WHITE)
	st.set_uv(Vector2.ZERO)
	st.add_vertex(Vector3.ZERO)
	for k in S + 1:
		var a := TAU * k / S
		var b := 1.0 + 0.05 * sin(a * 3.0 + 1.0) + 0.03 * sin(a * 7.0)
		st.set_color(Color(1, 1, 1, 0.9))
		st.set_uv(Vector2(cos(a) * r.x, sin(a) * r.y) * b)
		st.add_vertex(Vector3(cos(a) * r.x * b, 0, sin(a) * r.y * b))
	for k in S:
		for i: int in [0, k + 1, k + 2]:
			st.add_index(i)
	var su := _su_mat(0.0, dusme)
	su.set_shader_parameter("sig", sig)
	var mi := _ag(parent, st, su, "Su_Yuzu")
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Taştan inen su: noktalar yolun ortası; en: genişlik (uçta açılır)
static func su_seridi(parent: Node3D, yol: Array, en: float, on: Vector3) -> MeshInstance3D:
	var c := Curve3D.new()
	for i in yol.size():
		var t: Vector3 = ((yol[mini(i + 1, yol.size() - 1)] as Vector3) - (yol[maxi(i - 1, 0)] as Vector3)) * 0.22
		c.add_point(yol[i], -t, t)
	var L := c.get_baked_length()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 22
	for j in N + 1:
		var t := float(j) / N
		var p := c.sample_baked(t * L)
		var q := c.sample_baked(minf(t * L + 0.03, L)) - c.sample_baked(maxf(t * L - 0.03, 0.0))
		var y := q.normalized().cross(on).normalized()
		var w := en * (0.72 + 0.5 * t + 0.08 * sin(j * 1.9))
		for i in 5:
			var u := i / 4.0
			st.set_color(Color(1, 1, 1, smoothstep(0.0, 0.08, t)))
			st.set_uv(Vector2(u, t * L))
			st.add_vertex(p + y * (u - 0.5) * w + on * 0.05 * (1.0 - pow(u * 2.0 - 1.0, 2.0)) * w / 0.2)
	for j in N:
		for i in 4:
			var q := j * 5 + i
			for k: int in [q, q + 1, q + 5, q + 1, q + 6, q + 5]:
				st.add_index(k)
	var mi := _ag(parent, st, _su_mat(1.0), "Su_Serit")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Pınar. canli: kayanın çatlağından su iner, taş gözede toplanır, bir dere çimene akar; değilse kuru yalak, çatlak çamur.
## Yerel ön yüz +Z (oyuncunun geldiği yan). Çarpışma: kaya ve göze
static func pinar(parent: Node3D, at: Vector3, yaw: float, canli: bool, tohum: int) -> Node3D:
	var n := Node3D.new()
	n.name = "Pinar"
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n0 := [0]
	var isl: Array = [[Vector2(0.05, -0.1), 0.62]] if canli else []
	kaya(st, n0, Vector3(-0.42, 0.55, -0.86), Vector3(0.98, 1.05, 0.66), tohum, isl)
	kaya(st, n0, Vector3(0.72, 0.38, -0.80), Vector3(0.74, 0.78, 0.58), tohum + 1, isl)
	kaya(st, n0, Vector3(0.12, 1.02, -1.06), Vector3(0.62, 0.62, 0.52), tohum + 2, isl)
	kaya(st, n0, Vector3(-1.32, 0.16, -0.42), Vector3(0.46, 0.38, 0.42), tohum + 3)
	kaya(st, n0, Vector3(1.38, 0.12, -0.30), Vector3(0.38, 0.32, 0.40), tohum + 4)
	_ag(n, st, Moloz.tas_mat(), "Kaya")
	Mutfak.kati(n, Vector3(2.5, 1.7, 1.0), Vector3(0.1, 0.8, -0.95))
	if canli:
		# taş göze: kaba yontulmuş halka, içinde su; dudağından dere
		var bl: Array = []
		for k in 13:
			var a := TAU * k / 13.0
			if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.26:
				continue      # akış dudağı
			bl.append([Vector3(cos(a) * 0.72, -0.06, 0.12 + sin(a) * 0.5), Vector3(0.36, 0.26 + 0.07 * rn.randf(), 0.22), rad_to_deg(-a) + 90.0 + rn.randf_range(-7, 7), TAS.darkened(0.06 + rn.randf() * 0.18).lerp(YOSUN, rn.randf() * 0.3)])
		Moloz.blok(n, bl, "Goze")
		Mutfak.kati(n, Vector3(1.6, 0.3, 1.2), Vector3(0, 0.13, 0.12))
		su_yuzu(n, Vector3(0, 0.17, 0.12), Vector2(0.64, 0.43), Vector2(0.06, -0.28))
		preload("res://scripts/ses/su_sesi.gd").koy(n, Vector3(0.06, 0.4, 0.0))      # canlı pınar şırıldar (kuru yalak susar)
		su_seridi(n, [Vector3(0.12, 0.96, -0.50), Vector3(0.10, 0.80, -0.37), Vector3(0.07, 0.48, -0.25), Vector3(0.06, 0.17, -0.17)], 0.17, Vector3(0, 0.25, 0.97))
		su_seridi(n, [Vector3(0.0, 0.18, 0.50), Vector3(0.02, 0.10, 0.68), Vector3(0.08, 0.035, 0.86), Vector3(-0.06, 0.03, 1.5), Vector3(0.22, 0.028, 2.2)], 0.24, Vector3.UP)
	else:
		Mutfak.yalak(n, Transform3D(Basis(Vector3.UP, 0.12), Vector3(0.0, 0.0, 0.12)), true, Vector3(1.5, 0.46, 0.62))
		Moloz.dolgu(n, Vector3(0.0, 0.24, 0.12), 0.22, -0.02, Color("6e5a40"), 6, tohum)
		Mutfak.kati(n, Vector3(1.5, 0.46, 0.62), Vector3(0, 0.23, 0.12))
	var yer: Array = []
	for k in 26:
		var a := rn.randf() * TAU
		var u := rn.randf_range(0.95, 2.1)
		yer.append([Vector3(cos(a) * u * 1.05, 0.0, sin(a) * u * 0.8 - 0.1), rn.randf_range(0.05, 0.17), false])
	Moloz.serp(n, yer, rn, "Tas_Pinar")
	return n


## Dikili taş: w × h × t; tip 0 yuvarlak tepeli, 1 üçgen alınlıklı, 2 kırık, 3 düz. Dibi toprağa gömülü, yüzü aşınmış, yosunlu
static func dikme(st: SurfaceTool, n0: Array, xf: Transform3D, w: float, h: float, t: float, tip: int, tohum: int, ton := TAS) -> void:
	var nz := _nz(tohum, 1.0)
	var N := 14
	var M := 18
	var tepe := func(x: float) -> float:
		var u := x / (w * 0.5)
		match tip:
			0: return h - w * 0.5 * (1.0 - sqrt(maxf(0.0, 1.0 - u * u * 0.96)))
			1: return h - absf(u) * w * 0.32
			2: return h * (0.72 + 0.2 * u) + 0.05 * nz.get_noise_1d(x * 9.0) * h
		return h - 0.02 * absf(u)
	for yz: float in [1.0, -1.0]:
		for j in M + 1:
			for i in N + 1:
				var x := (float(i) / N - 0.5) * w
				var ty: float = tepe.call(x)
				var y := ty * float(j) / M
				var ke := minf(w * 0.5 - absf(x), ty - y)      # kenara uzaklık: pah
				var g := nz.get_noise_3d(x * 5.0, y * 5.0, yz * 3.0)
				var z := yz * (t * 0.5 - 0.028 * smoothstep(0.045, 0.0, ke) + 0.012 * g)
				# çerçeve oyuğu
				var ic := smoothstep(0.055, 0.075, ke) * smoothstep(0.115, 0.095, ke) * (1.0 if y > h * 0.34 else 0.0)
				z -= yz * 0.012 * ic
				var c := ton.lightened(0.12 * maxf(0.0, g)).darkened(0.14 * maxf(0.0, -g) + 0.24 * ic + 0.34 * smoothstep(0.24, 0.0, y))
				c = c.lerp(YOSUN, 0.55 * smoothstep(0.1, 0.42, nz.get_noise_2d(x * 3.0 + 7.0, y * 2.6)) + 0.35 * smoothstep(0.06, 0.0, ty - y))
				st.set_color(c)
				st.add_vertex(xf * Vector3(x, y - 0.12, z))
		var b: int = int(n0[0]) + (0 if yz > 0.0 else (M + 1) * (N + 1))
		for j in M:
			for i in N:
				var q := b + j * (N + 1) + i
				for k: int in ([q, q + N + 1, q + 1, q + 1, q + N + 1, q + N + 2] if yz > 0.0 else [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]):
					st.add_index(k)
	# kenar yüzü: iki yüzün çevresi birleşir (yan ve tepe)
	var F: int = n0[0]
	var A := (M + 1) * (N + 1)
	var cev: Array = []
	for j in M + 1:
		cev.append(j * (N + 1))
	for i in range(1, N + 1):
		cev.append(M * (N + 1) + i)
	for j in range(M - 1, -1, -1):
		cev.append(j * (N + 1) + N)
	for i in cev.size() - 1:
		var p: int = F + int(cev[i])
		var q: int = F + int(cev[i + 1])
		for k: int in [p, p + A, q, q, p + A, q + A]:
			st.add_index(k)
	n0[0] = F + A * 2


## Eski mezarlık: yer = [[Vector3, yaw°, boy, tip], …]; tek ağ; her taşa çarpışma
static func mezarlar(parent: Node3D, yer: Array, tohum: int) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n0 := [0]
	for i in yer.size():
		var y: Array = yer[i]
		var h: float = y[2]
		var w := h * rn.randf_range(0.42, 0.56)
		var b := Basis.from_euler(Vector3(deg_to_rad(rn.randf_range(-11, 8)), deg_to_rad(float(y[1])), deg_to_rad(rn.randf_range(-8, 8))))
		dikme(st, n0, Transform3D(b, y[0]), w, h, 0.13 + rn.randf() * 0.05, int(y[3]), tohum + i, Color("b3ab99").darkened(rn.randf() * 0.25).lerp(Color("a6a29a"), rn.randf()))
		Mutfak.kati(parent, Vector3(w, h * 0.9, 0.2), (y[0] as Vector3) + Vector3(0, h * 0.42, 0), float(y[1]))
	_ag(parent, st, Moloz.tas_mat(), "Mezar_Taslari")


## Avuç izi: taşa oyulmuş gibi (alttan ışık alan kenarı açık, içi koyu). Çalışırken çizilir, dosya yok
static func el_izi(parent: Node3D, xf: Transform3D, boy: float) -> void:
	var W := 96
	var H := 120
	var im := Image.create(W, H, true, Image.FORMAT_RGBA8)
	# [a, b, yarıçap] (birim: 0..1, y aşağı)
	var kap := [[Vector2(0.44, 0.70), Vector2(0.62, 0.70), 0.165], [Vector2(0.42, 0.80), Vector2(0.58, 0.82), 0.14],
		[Vector2(0.36, 0.56), Vector2(0.30, 0.27), 0.052], [Vector2(0.48, 0.52), Vector2(0.46, 0.15), 0.056],
		[Vector2(0.60, 0.53), Vector2(0.62, 0.19), 0.054], [Vector2(0.71, 0.60), Vector2(0.78, 0.33), 0.046],
		[Vector2(0.32, 0.76), Vector2(0.12, 0.56), 0.058]]
	var uz := func(p: Vector2) -> float:
		var e := 9.0
		for k: Array in kap:
			var a: Vector2 = k[0]
			var ab: Vector2 = (k[1] as Vector2) - a
			var t := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
			e = minf(e, (p - a - ab * t).length() - float(k[2]))
		return e
	for y in H:
		for x in W:
			var p := Vector2(float(x) / W, float(y) / H * 1.02)
			var d: float = uz.call(p)
			if d > 0.035:
				im.set_pixel(x, y, Color(0.3, 0.27, 0.22, 0.0))
				continue
			var ic := smoothstep(0.012, -0.03, d)
			var isik: float = float(uz.call(p + Vector2(0.012, 0.016))) - d      # sağ alt kenar ışık alır
			var kn := smoothstep(0.035, 0.0, absf(d))
			var c := Color("544a3c").lerp(Color("d8cfba"), clampf(0.12 + isik * 42.0 * kn, 0.0, 0.9)).darkened(0.18 * ic)
			c.a = clampf(maxf(ic * 0.86, kn * 0.55), 0.0, 1.0)
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(im)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	var q := QuadMesh.new()
	q.size = Vector2(boy * 0.8, boy)
	var mi := MeshInstance3D.new()
	mi.name = "El_Izi"
	mi.mesh = q
	mi.material_override = m
	mi.transform = xf
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	parent.add_child(mi)


## İşaret taşı. dogru: üstünde el izi. Yüzü yerel +Z
static func isaret_tasi(parent: Node3D, at: Vector3, yaw: float, dogru: bool, tohum: int) -> void:
	var n := Node3D.new()
	n.name = "Isaret_Tasi"
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n0 := [0]
	var eg := Basis.from_euler(Vector3(deg_to_rad(-7.0), 0, deg_to_rad(4.0)))
	dikme(st, n0, Transform3D(eg, Vector3.ZERO), 0.78, 1.42, 0.26, 0 if dogru else 2, tohum, Color("aba392") if dogru else Color("9b9486"))
	kaya(st, n0, Vector3(-0.52, 0.06, 0.12), Vector3(0.26, 0.2, 0.24), tohum + 1)
	kaya(st, n0, Vector3(0.50, 0.04, 0.2), Vector3(0.22, 0.16, 0.2), tohum + 2)
	_ag(n, st, Moloz.tas_mat(), "Tas")
	Mutfak.kati(n, Vector3(0.8, 1.3, 0.34), Vector3(0, 0.62, 0))
	if dogru:
		el_izi(n, Transform3D(eg, eg * Vector3(0.0, 0.80, 0.146)), 0.40)


## Yıldırımın yardığı çınar: tek dipten iki yana ayrılmış gövde, ortası kömür, iki yanda sağ kalan taç
static func yarik_cinar(parent: Node3D, at: Vector3, tohum: int) -> void:
	for sx: float in [-1.0, 1.0]:
		var a := BitkiKit.ornek(parent, "cinar", at + Vector3(sx * 0.42, -0.1, 0), 8.4 if sx < 0.0 else 7.2, 0, 0.6 + sx * 1.3)
		if a:
			a.rotate(Vector3.BACK, -sx * deg_to_rad(13.0))
	var nz := _nz(tohum, 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var S := 36
	var kabuk := Color("85786a")
	var komur := Color("15110e")
	# katlar: dış dip, dış bel, dış kırık ağız, iç ağız, iç bel, iç dip
	var yuk := func(a: float) -> float:
		return 0.55 + 1.75 * pow(absf(cos(a)), 1.6) + 0.34 * nz.get_noise_1d(a * 40.0) + 0.16 * sin(a * 11.0)
	for k in S + 1:
		var a := TAU * (k % S) / S
		var y: float = yuk.call(a)
		var g := nz.get_noise_2d(cos(a) * 3.0, sin(a) * 3.0)
		var kok := 1.0 + 0.22 * maxf(0.0, sin(a * 5.0 + 0.7))
		var e := Vector3(cos(a), 0, sin(a) * 0.8)
		var ac := e.x * 0.22      # yukarı doğru yanlara açılır
		for q: Array in [[e * 0.96 * kok, -0.15, kabuk.darkened(0.42)], [e * 0.74, 0.35, kabuk.darkened(0.12)], [e * (0.64 + 0.05 * g) + Vector3(ac * y * 0.5, 0, 0), y, kabuk.lerp(komur, 0.72)],
				[e * 0.46 + Vector3(ac * y * 0.5, 0, 0), y - 0.05, komur], [e * 0.40, 0.45, komur.lightened(0.05)], [Vector3.ZERO, 0.28, Color("2a211a")]]:
			var c: Color = q[2]
			st.set_color(c.lightened(0.08 * maxf(0.0, g)).darkened(0.15 * maxf(0.0, sin(a * 23.0))))
			st.add_vertex((q[0] as Vector3) + Vector3(0, q[1], 0))
	for k in S:
		for j in 5:
			var q := k * 6 + j
			for i: int in [q, q + 6, q + 1, q + 1, q + 6, q + 7]:
				st.add_index(i)
	var mi := _ag(parent, st, Mutfak.damar_mat(), "Yarik_Dip")
	mi.position = at
	# kopup düşmüş dal ve kömür parçaları
	Mutfak.direkler(parent, [[at + Vector3(0.9, 0.12, 1.5), at + Vector3(3.3, 0.16, 2.2), 0.13], [at + Vector3(2.3, 0.2, 1.95), at + Vector3(2.9, 0.75, 2.9), 0.05],
		[at + Vector3(-0.8, 0.06, 0.9), at + Vector3(-1.5, 0.08, 1.5), 0.06, 0.2, Color("2a2420")], [at + Vector3(0.3, 0.05, 1.1), at + Vector3(-0.2, 0.07, 1.7), 0.045, 0.2, Color("2a2420")]], Color("7d6f5e"), tohum)
	BitkiKit.govde(parent, at, 0.85, 3.0)


## Kazı çukuru: çevresi yığılmış toprak, içi koyu ıslak. scale.y ilerlemeyle büyür (0,12 → 1)
static func cukur(parent: Node3D, at: Vector3, tohum: int) -> MeshInstance3D:
	var nz := _nz(tohum, 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var S := 40
	var H := 12
	for h in H + 1:
		var u := float(h) / H
		for k in S + 1:
			var a := TAU * (k % S) / S
			var g := nz.get_noise_3d(cos(a) * 2.2, sin(a) * 2.2, u * 3.0)
			var rr := u * 1.55 * (1.0 + 0.09 * g)
			# 0–0,55 çukurun dibi ve yanı, 0,62 sırt, sonra dışa inen şev
			var y := 0.02
			if u > 0.62:
				y = 0.30 * pow(1.0 - (u - 0.62) / 0.38, 1.3) - 0.03 * smoothstep(0.9, 1.0, u)
			elif u > 0.34:
				y = lerpf(0.02, 0.30, smoothstep(0.34, 0.62, u))
			y += 0.05 * g * smoothstep(0.2, 0.6, u) * smoothstep(1.0, 0.8, u)
			var c := Color("2c2018").lerp(Color("6e5336"), smoothstep(0.32, 0.72, u)).lightened(0.1 * maxf(0.0, g)).darkened(0.2 * maxf(0.0, -g))
			st.set_color(c)
			st.add_vertex(Vector3(cos(a) * rr, y, sin(a) * rr * 0.86))
	for h in H:
		for k in S:
			var q := h * (S + 1) + k
			for i: int in [q, q + S + 1, q + 1, q + 1, q + S + 1, q + S + 2]:
				st.add_index(i)
	var mi := _ag(parent, st, Moloz.tas_mat(), "Kazi_Cukuru")
	mi.position = at
	return mi


## Çukurun dibinden geçen kök; kes() ile ikiye ayrılır. Döner: kök düğümü (iki yarı çocuk)
static func kok(parent: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Kok"
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	for sx: float in [-1.0, 1.0]:
		var y := Node3D.new()
		y.position = Vector3(sx * 0.72, 0.16, 0)
		n.add_child(y)
		Mutfak.direkler(y, [[Vector3(sx * 0.25, -0.03, 0.02), Vector3(-sx * 0.28, 0.0, 0.03), 0.05], [Vector3(-sx * 0.24, 0.0, 0.03), Vector3(-sx * 0.73, -0.03, -0.02), 0.042],
			[Vector3(-sx * 0.2, 0.0, 0.03), Vector3(-sx * 0.42, -0.06, 0.24), 0.018], [Vector3(-sx * 0.4, 0.0, 0.0), Vector3(-sx * 0.55, -0.05, -0.2), 0.014]], Color("6a4c30"), 5 + int(sx))
	return n


static func kok_kes(n: Node3D) -> void:
	for i in n.get_child_count():
		var y := n.get_child(i) as Node3D
		var sx := signf(y.position.x)
		var tw := y.create_tween()
		tw.tween_property(y, "rotation:z", sx * 0.24, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(y, "position:x", y.position.x + sx * 0.10, 0.35)


## Yazılı eski taş levha: aşınmış mermer, üç satır noktasız kûfî oyma ("hâzâ kabru Ebî Eyyûb"). Yatık durur, yüzü yukarı; okunuş yönü -Z yukarı
static func kitabe(parent: Node3D, at: Vector3, yaw: float) -> Node3D:
	var n := Node3D.new()
	n.name = "Kitabe"
	n.position = at
	n.rotation.y = yaw
	parent.add_child(n)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n0 := [0]
	# dikme yerelde dik: yatır (yüz +Z → +Y)
	dikme(st, n0, Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 0.0, 0.42)), 1.02, 0.86, 0.12, 0, 77, Color("d9d3c4"))
	_ag(n, st, Moloz.tas_mat(), "Levha")
	# harfler (sağdan sola; birim: satır yüksekliği ~3). Çizgiler taşa oyulmuş koyu şerit, alt kenarında ışık
	var HE := [[Vector2(0, 0), Vector2(0, 1.3), Vector2(-1.5, 0.5), Vector2(-1.5, 0), Vector2(0, 0)], [Vector2(-1.5, 0), Vector2(-2.1, 0)]]
	var DAL := [[Vector2(-1.5, 1.7), Vector2(-1.3, 1.2), Vector2(0, 1.0), Vector2(0, 0), Vector2(-1.7, 0)]]
	var ELIF := [[Vector2(0.45, 0), Vector2(0, 0), Vector2(0, 2.7)]]
	var KAF := [[Vector2(0, 0), Vector2(0, 1.4), Vector2(-0.9, 1.4), Vector2(-0.9, 0.65), Vector2(0, 0.65)], [Vector2(0, 0), Vector2(-1.4, 0)]]
	var DIS := [[Vector2(0, 0), Vector2(0, 1.0)], [Vector2(0, 0), Vector2(-0.8, 0)]]
	var RE := [[Vector2(0, 0), Vector2(-0.4, 0), Vector2(-0.8, -0.6), Vector2(-1.5, -0.8)]]
	var YE := [[Vector2(0, 0), Vector2(-0.3, 0.8), Vector2(-1.1, 0.8), Vector2(-1.1, 0.1), Vector2(-0.2, -0.45), Vector2(0.9, -0.55)]]
	var VAV := [[Vector2(0, 0), Vector2(-0.9, 0), Vector2(-0.9, 0.9), Vector2(-0.1, 0.9), Vector2(-0.1, 0.1)], [Vector2(-0.9, 0), Vector2(-1.1, -0.55), Vector2(-1.8, -0.7)]]
	var BE := [[Vector2(0, 0.9), Vector2(0, 0), Vector2(-2.3, 0), Vector2(-2.3, 0.9)]]
	var SATIR := [
		[[HE, 2.1], [DAL, 2.3], [ELIF, 1.0]],
		[[KAF, 1.4], [DIS, 0.8], [RE, 2.4], [ELIF, 0.9], [DIS, 0.8], [YE, 1.4]],
		[[ELIF, 0.9], [DIS, 0.8], [VAV, 2.4], [BE, 2.4]]]
	var s2 := SurfaceTool.new()
	s2.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ciz := func(a: Vector2, b: Vector2, w: float, y: float, c: Color) -> void:
		var d := (b - a).normalized()
		var p := Vector2(-d.y, d.x) * w * 0.5
		var u := d * w * 0.45
		var k := [a - u + p, b + u + p, b + u - p, a - u - p]
		for i: int in [0, 1, 2, 0, 2, 3]:
			s2.set_color(c)
			s2.set_normal(Vector3.UP)
			s2.add_vertex(Vector3((k[i] as Vector2).x, y, (k[i] as Vector2).y))
	var K := 0.066
	for si in 3:
		var top := 0.0
		for h: Array in SATIR[si]:
			top += float(h[1])
		var x := top * K * 0.5
		var z0 := -0.13 + si * 0.225
		for h: Array in SATIR[si]:
			for cz: Array in h[0]:
				for i in cz.size() - 1:
					var a := Vector2(x + (cz[i] as Vector2).x * K, z0 - (cz[i] as Vector2).y * K * 0.8)
					var b := Vector2(x + (cz[i + 1] as Vector2).x * K, z0 - (cz[i + 1] as Vector2).y * K * 0.8)
					ciz.call(a + Vector2(0.003, 0.006), b + Vector2(0.003, 0.006), 0.021, 0.0735, Color("f3eee2"))
					ciz.call(a, b, 0.018, 0.0745, Color("4e4436"))
			x -= float(h[1]) * K
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var yi := MeshInstance3D.new()
	yi.name = "Yazi"
	yi.mesh = s2.commit()
	yi.material_override = m
	yi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(yi)
	return n


## Bulunan işarete çakılan kazık: ucunda yeşil bez
static func bezli_kazik(parent: Node3D, at: Vector3) -> Node3D:
	var n := Node3D.new()
	n.name = "Isaret_Kazigi"
	n.position = at
	parent.add_child(n)
	Mutfak.direkler(n, [[Vector3(0.03, -0.2, 0), Vector3(0, 1.75, 0.02), 0.026]], Color("7a5c3c"), 3)
	Mutfak.direkler(n, [[Vector3(0, 1.6, 0.018), Vector3(0, 1.66, 0.019), 0.04]], Color("3d7446"), 5)      # düğüm
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b0 := 0
	const N := 14
	const M := 12
	# iki uç: düğümden sarkan, kıvrımlı, ucu yırtık bez (düz üçgen flamaydı)
	for uc: Array in [[Vector3(0.8, 0, 0.6), 0.62, 0.36, 0.0], [Vector3(-0.5, 0, 0.86), 0.44, 0.26, 1.7]]:
		var y: Vector3 = uc[0]
		var yan := y.cross(Vector3.UP)
		for j in M + 1:
			for i in N + 1:
				var u := float(j) / M
				var v := float(i) / N - 0.5
				var boy: float = float(uc[1]) * (1.0 - 0.13 * absf(sin(v * 9.0 + float(uc[3]))) * u)
				var ac := 0.16 + 0.84 * smoothstep(0.0, 0.55, u)
				var kv := sin(v * 15.0 + u * 2.2 + float(uc[3]))
				st.set_color(Color("4b8a55").darkened(0.24 - 0.2 * kv).lerp(Color("b9a76a"), 0.55 if u > 0.86 and u < 0.92 else 0.0))
				st.set_uv(Vector2(v, u) * 1.4)
				st.add_vertex(Vector3(0, 1.64, 0.02) + y * (0.035 + 0.2 * sin(u * 1.9) * float(uc[1]) + 0.032 * kv * ac * u) + yan * (v * float(uc[2]) * ac) - Vector3(0, u * boy, 0))
		for j in M:
			for i in N:
				var q := b0 + j * (N + 1) + i
				for k: int in [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]:
					st.add_index(k)
		b0 += (N + 1) * (M + 1)
	_ag(n, st, Mutfak.bez_mat(true), "Isaret_Bezi")
	return n


## Ot ve çiçek örtüsü (hazır modeller, tür başına çoklu ağ): yerler Callable(x,z)→bool ile elenir
static func ortu(parent: Node3D, alan: Rect2, y: float, tohum: int, bos: Callable, kat := 1.0) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	# [tür, gerçek BOY (m), sayı]. Eskiden modelin eni veriliyordu: dar uzun gelincik 1,1 m'yi, başaklı ot 1,4 m'yi buluyordu.
	# "*": kendi ince saplı ağımız (1:1 ölçülü; hazır modelin sapı parmak, çiçeği tabak kadardı)
	# Kekik ve yonca da öyle: hazır modeller iri köşeli yapraklı marul gibi duruyordu.
	for t: Array in [["*yonca", 1.0, 70], ["*ot", 1.0, 620], ["*papatya", 1.0, 90], ["*gelincik", 1.0, 80],
			["*kekik", 1.0, 46], ["tas_grubu_gri", 0.2, 12], ["ortu_yabani_gul", 1.1, 6]]:
		var kendi := String(t[0]).begins_with("*")
		if not kendi and not GModel.var_mi(t[0]):
			continue
		var k := 1.0 if kendi else float(t[1]) / maxf(GModel.kutu(t[0]).size.y, 0.001)
		var xf: Array = []
		# kümeli: iki üç öbek merkezi çevresinde
		var mer := Vector2.ZERO
		for i in int(int(t[2]) * kat):
			if i % 5 == 0:
				mer = Vector2(rn.randf_range(alan.position.x, alan.end.x), rn.randf_range(alan.position.y, alan.end.y))
			var p := mer + Vector2(rn.randfn(0.0, 1.5), rn.randfn(0.0, 1.5))
			if not alan.has_point(p) or not bool(bos.call(p.x, p.y)):
				continue
			xf.append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * rn.randf_range(0.75, 1.3)), Vector3(p.x, y, p.y)))
		if kendi and not xf.is_empty():
			var mi := Scenery.scatter(parent, cicek_ag(String(t[0]).substr(1)), xf, [], cicek_mat())
			mi.name = "Kir_" + String(t[0]).substr(1)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.set_meta("no_walk", true)
			mi.set_meta("no_bake", true)
		elif not xf.is_empty():
			GModel.coklu(parent, t[0], {"uyum": "olcek", "olcek": k, "gomme": 0.03, "ton": Color(0.62, 0.57, 0.5) if t[0] == "tas_grubu_gri" else Color(0.74, 0.71, 0.62), "doygunluk": 0.52}, xf, false, false, "", 30.0)      # çiğ limon yeşiliydi


## Yere atılmış kumaşlar (yağmadan saçılan top kumaş, örtü, kilim): düz serili dokuma, birkaç uzun kıvrım, bir köşesi üstüne
## katlanmış, uçları saçaklı; tek ağ. Baştan başa buruşuk ve düz kızıldı: çiğ ete benziyordu. 1,8 m'den uzunu kilim desenli.
## liste: [[Vector3 yer, float yaw, Vector2 boy, Color], …]
static func yer_bezleri(parent: Node3D, liste: Array, tohum := 1) -> void:
	if liste.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 40
	const M := 28
	const KR := 0.014      # katın yuvarlağı
	var b0 := 0
	for li in liste.size():
		var l: Array = liste[li]
		var nz := _nz(tohum + li * 7, 1.0)
		var rn := RandomNumberGenerator.new()
		rn.seed = tohum * 31 + li
		var boy: Vector2 = l[2]
		var kilim := boy.x > 1.8
		var xf := Transform3D(Basis(Vector3.UP, float(l[1])), l[0])
		var renk: Color = l[3]
		renk = renk.lerp(Color.from_hsv(0.09, 0.18, renk.v), 0.3)
		renk.a = 1.0 if kilim else 0.0
		var kiv: Array = []      # [yön, uzaklık, yükseklik, en]
		for k in (2 if kilim else 4):
			var a := rn.randf_range(-0.5, 0.5) + (PI * 0.5 if k % 2 == 1 else 0.0)
			kiv.append([Vector2(cos(a), sin(a)), rn.randf_range(-0.32, 0.32) * (boy.x if k % 2 == 0 else boy.y), rn.randf_range(0.6, 1.0) * (0.02 if kilim else 0.042), rn.randf_range(0.03, 0.05)])
		var kn := Vector2(-1.0 if rn.randf() < 0.5 else 1.0, (-1.0 if rn.randf() < 0.5 else 1.0) * rn.randf_range(0.7, 1.5)).normalized()
		var kc := (absf(kn.x) * boy.x + absf(kn.y) * boy.y) * 0.5 - (0.3 if kilim else 0.36) * boy.y
		var yer := func(u: float, v: float) -> Vector3:
			var p := Vector2(u * boy.x + 0.02 * nz.get_noise_2d(v * 3.0, li * 9.0), v * boy.y + 0.02 * nz.get_noise_2d(u * 4.0 + 20.0, li * 9.0))
			var y := 0.012 + 0.008 * (nz.get_noise_2d(p.x * 2.2, p.y * 2.2) + 0.4)
			var it := Vector2.ZERO
			for k: Array in kiv:
				var d: float = p.dot(k[0]) - float(k[1])
				var boyu: float = p.dot((k[0] as Vector2).orthogonal())
				var g: float = float(k[2]) * clampf(0.75 + 1.3 * nz.get_noise_2d(boyu * 1.1 + 40.0, float(k[1]) * 9.0), 0.0, 1.3)
				y += g * exp(-pow(d / float(k[3]), 2.0))
				it -= (k[0] as Vector2) * g * 0.8 * tanh(d / 0.08)
			p += it
			var kd := p.dot(kn) - kc
			if kd > 0.0:      # köşe üstüne katlı
				var ac := minf(kd / KR, PI)
				p += kn * (-kd + KR * sin(ac) - maxf(kd - PI * KR, 0.0))
				y += KR * (1.0 - cos(ac)) + 0.02 * smoothstep(0.0, 0.2, kd)
			return xf * Vector3(p.x, y, p.y)
		var koy := func(u: float, v: float) -> void:
			st.set_color(renk)
			st.set_uv(Vector2(u + 0.5, v + 0.5))
			st.set_uv2(Vector2(u + 0.5, v + 0.5) * boy)
			st.add_vertex(yer.call(u, v))
		for j in M + 1:
			for i in N + 1:
				koy.call(float(i) / N - 0.5, float(j) / M - 0.5)
		for j in M:
			for i in N:
				var q := b0 + j * (N + 1) + i
				for k: int in [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]:
					st.add_index(k)
		b0 += (N + 1) * (M + 1)
		var tel := int(boy.y / 0.028)      # iki kısa uçta saçak telleri
		for uc: float in [-1.0, 1.0]:
			for i in tel:
				var v0 := (i + 0.5) / tel - 0.5
				var kay := rn.randf_range(-0.012, 0.012) / boy.y
				var u1 := uc * (0.5 + rn.randf_range(0.045, 0.07) / boy.x)
				koy.call(uc * 0.5, v0 - 0.006 / boy.y)
				koy.call(uc * 0.5, v0 + 0.006 / boy.y)
				koy.call(u1, v0 + kay)
				for k: int in ([0, 1, 2] if uc < 0.0 else [1, 0, 2]):
					st.add_index(b0 + k)
				b0 += 3
	var m := ShaderMaterial.new()
	m.shader = KUMAS_YER
	_ag(parent, st, m, "Yer_Bezi")


## Yakından bakılan ateş: Mutfak.ates_kume'nin yerine geçer (aynı ölçüler), tek çoklu ağ; on dar dil yerine iç içe beş geniş alev
static var _alev_mat := {}

static func yangin(kok: Node3D, y: float, r: float, h: float, energy := 1.15) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Flame.flame_mesh()
	var l := [[0.55, 2.4, 0.62, 1.4], [0.6, 5.1, 0.7, 1.25], [0.0, 0.0, 1.05, 1.7], [0.5, 0.9, 0.5, 1.15], [0.62, 3.7, 0.42, 1.0]]      # [uzaklık, açı, boy, en]
	mm.instance_count = l.size()
	for i in l.size():
		var en := r * float(l[i][3]) * 1.25
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(en, h * float(l[i][2]), en)), Vector3(cos(l[i][1]) * r * l[i][0], y - 0.03 * h, sin(l[i][1]) * r * l[i][0])))
	mm.custom_aabb = AABB(Vector3(-r * 2.2, y - 0.1, -r * 2.2), Vector3(r * 4.4, h * 1.3 + 0.2, r * 4.4))
	var mi := MultiMeshInstance3D.new()
	mi.name = "Yangin"
	mi.multimesh = mm
	if not _alev_mat.has(energy):
		var m := ShaderMaterial.new()
		m.shader = ALEV
		m.set_shader_parameter("energy", energy)
		_alev_mat[energy] = m
	mi.material_override = _alev_mat[energy]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	kok.add_child(mi)
	AtesSesi.kaydet(mi, [[Vector3(0, y + h * 0.3, 0), h]])
	return mi


## Çok kaynaklı yangın tek ağda (tek çizim). liste: [[yer, yarıçap, boy], …]
static func yangin_coklu(kok: Node3D, liste: Array, energy := 1.15) -> MultiMeshInstance3D:
	var mi := yangin(kok, 0.0, 1.0, 1.0, energy)
	var bir: Array = []
	for i in mi.multimesh.instance_count:
		bir.append(mi.multimesh.get_instance_transform(i))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Flame.flame_mesh()
	mm.instance_count = liste.size() * bir.size()
	var kt := AABB(liste[0][0], Vector3.ZERO)
	for j in liste.size():
		var l: Array = liste[j]
		var o := Vector3(l[1], l[2], l[1])
		for i in bir.size():
			var t: Transform3D = bir[i]
			mm.set_instance_transform(j * bir.size() + i, Transform3D(Basis.from_scale(Vector3(t.basis.x.x, t.basis.y.y, t.basis.z.z) * o), (l[0] as Vector3) + t.origin.rotated(Vector3.UP, j * 1.3) * o))
		kt = kt.merge(AABB((l[0] as Vector3) - Vector3(o.x * 2.2, 0.1, o.x * 2.2), Vector3(o.x * 4.4, o.y * 1.3 + 0.2, o.x * 4.4)))
	mm.custom_aabb = kt
	mi.multimesh = mm
	AtesSesi.kaydet(mi, liste.map(func(l: Array) -> Array: return [l[0], float(l[2])]))
	return mi


## Eşyanın dibine yumuşak temas gölgesi (duman ışığında sandık havada duruyor gibiydi). liste: [[yer, en, boy, dönüş], …]
static var _golge_mat: StandardMaterial3D = null
static func dip_golgesi(parent: Node3D, liste: Array) -> void:
	if _golge_mat == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
		g.colors = PackedColorArray([Color(0, 0, 0, 0.78), Color(0, 0, 0, 0.62), Color(0, 0, 0, 0)])
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_golge_mat = StandardMaterial3D.new()
		_golge_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_golge_mat.albedo_texture = t
		_golge_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_golge_mat.render_priority = -1
	var xf: Array = []
	for l: Array in liste:
		xf.append(Transform3D(Basis(Vector3.UP, float(l[3])) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis.from_scale(Vector3(l[1], l[2], 1.0)), l[0]))
	var mi := Scenery.scatter(parent, QuadMesh.new(), xf, [], _golge_mat)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)


## Kişinin yüzüne ve giysisine is bulaştırır (üstüne ince lekeli bir kat; kendi malzemesi değişmez)
static func isle(kisi: Node3D, koyu := 0.72) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = 71
	nz.frequency = 0.012
	nz.fractal_octaves = 4
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.34, 0.62])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.16), Color(1, 1, 1, koyu)])
	var t := NoiseTexture2D.new()
	t.width = 256
	t.height = 256
	t.seamless = true
	t.noise = nz
	t.color_ramp = g
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.055, 0.045, 0.04)
	m.albedo_texture = t
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 2.2
	m.roughness = 1.0
	m.metallic_specular = 0.0
	for q in kisi.find_children("*", "MeshInstance3D", true, false):
		if (q as MeshInstance3D).is_visible_in_tree():
			(q as MeshInstance3D).material_overlay = m


## Kişinin elindeki meşaleyi yakar: eşyanın düz alevinin yerine yakından bakılan, kıvrılan alev (ikisi üst üste binmesin)
static func mesale(kisi: Node3D) -> void:
	var t := kisi.find_child("Torch", true, false) as Node3D
	if t == null:
		return
	for c in t.get_children():
		if c.has_meta("flame"):
			c.queue_free()
	var mi := yangin(t, 0.8, 0.055, 0.34)
	var m := (mi.material_override as ShaderMaterial).duplicate() as ShaderMaterial
	m.set_shader_parameter("gezer", 1.0)
	mi.material_override = m


## Hazır kurulmuş ateşin (Night.campfire) dar dillerini yakın aleve çevirir
static func alev_yenile(kok: Node, energy := 1.15) -> void:
	for n in kok.find_children("*", "MultiMeshInstance3D", true, false):
		var mi := n as MultiMeshInstance3D
		var sm := mi.material_override as ShaderMaterial
		if sm == null or sm.shader != Flame.SHADER or int(sm.get_shader_parameter("mode")) != 0 or mi.multimesh.instance_count != 10:
			continue
		var h := 0.0
		var r := 0.0
		var y := INF
		for i in 10:
			var t := mi.multimesh.get_instance_transform(i)
			h = maxf(h, t.basis.y.length())
			r = maxf(r, Vector2(t.origin.x, t.origin.z).length())
			y = minf(y, t.origin.y)
		yangin(mi.get_parent(), y, r, h * 1.1, energy)
		mi.queue_free()


## Ot döşek, üstünde yarı açılmış yorgan ve yastık (yuvarlak kenarlı, buruşuk; tek ağ). xf: döşeğin alt ortası, boyu Z
static func dosek(parent: Node3D, xf: Transform3D, boy: Vector3, yorgan: Color, tohum := 1) -> void:
	var nz := _nz(tohum, 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var b0 := 0
	const N := 20
	const M := 30
	# [orta, boy, renk, kırışık]: döşek, yorgan (ayak ucunda), yastık
	for l: Array in [[Vector3.ZERO, boy, Color("b8a88a"), 0.012], [Vector3(0.02, boy.y * 0.3, boy.z * 0.17), Vector3(boy.x * 1.1, boy.y * 0.98, boy.z * 0.66), yorgan, 0.04], [Vector3(0, boy.y * 0.86, -boy.z * 0.39), Vector3(boy.x * 0.66, 0.13, 0.34), Color("c9bca0"), 0.014]]:
		var s: Vector3 = l[1]
		for j in M + 1:
			for i in N + 1:
				var u := float(i) / N * 2.0 - 1.0
				var v := float(j) / M * 2.0 - 1.0
				var ks := (1.0 - pow(absf(u), 7.0)) * (1.0 - pow(absf(v), 9.0))
				var g := nz.get_noise_2d(u * 2.4 + b0, v * 4.0 + u * 1.3)
				var yan := 0.93 + 0.07 * sqrt(maxf(0.0, ks))
				var y := s.y * pow(maxf(0.0, ks), 0.42) + float(l[3]) * g * 2.0 * minf(1.0, ks * 3.0)
				var c: Color = l[2]
				if l[1] != boy and s.z > 0.5:
					c = c.lerp(Color("cdb584"), 0.7 if absf(absf(v) - 0.8) < 0.05 else 0.0)
				st.set_color(c.darkened(clampf(0.14 - g * 0.5, 0.0, 0.4)))
				st.set_uv(Vector2(u * s.x, v * s.z) * 1.2)
				st.add_vertex(xf * ((l[0] as Vector3) + Vector3(u * s.x * 0.5 * yan, y, v * s.z * 0.5 * yan)))
		for j in M:
			for i in N:
				var q := b0 + j * (N + 1) + i
				for k: int in [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]:
					st.add_index(k)
		b0 += (N + 1) * (M + 1)
	_ag(parent, st, Mutfak.bez_mat(false), "Dosek")


## Dökülmüş kitap yaprakları: ucu kalkık, üstünde satır izleri; tek ağ. liste: [[Vector3 yer, float yaw], …]
static func sayfalar(parent: Node3D, liste: Array, tohum := 1) -> void:
	if liste.is_empty():
		return
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 5
	var M := 24
	var b0 := 0
	for l: Array in liste:
		var xf := Transform3D(Basis(Vector3.UP, float(l[1])), l[0])
		var kal := rn.randf_range(0.02, 0.07)
		var ton := Color("e6dabc").darkened(rn.randf() * 0.18)
		for j in M + 1:
			for i in N + 1:
				var u := float(i) / N
				var v := float(j) / M
				var y := 0.006 + kal * pow(u, 2.2) + 0.012 * sin(v * 5.0 + kal * 90.0) * u
				var satir := j % 2 == 1 and j > 2 and j < M - 2 and i > 0 and i < N
				st.set_color(ton.lerp(Color("54432f"), 0.55 if satir else 0.0).darkened(0.12 * (1.0 - u)))
				st.set_uv(Vector2(u, v) * 0.3)
				st.add_vertex(xf * Vector3((u - 0.5) * 0.23, y, (v - 0.5) * 0.31))
		for j in M:
			for i in N:
				var q := b0 + j * (N + 1) + i
				for k: int in [q, q + 1, q + N + 1, q + 1, q + N + 2, q + N + 1]:
					st.add_index(k)
		b0 += (N + 1) * (M + 1)
	_ag(parent, st, Mutfak.bez_mat(false), "Sayfalar")


## Kapı kanadında balta yarığı: dişli koyu boşluk, çevresinde taze açık ağaç kıymıkları. xf: +Z kapıdan dışarı, Y yukarı
static func balta_yarigi(parent: Node3D, xf: Transform3D, h: float, tohum: int) -> Node3D:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var N := 11
	var sol: Array = []
	var sag: Array = []
	for i in N + 1:
		var u := float(i) / N
		var w := sin(u * PI) * (0.045 + rn.randf() * 0.05) + 0.004
		var kay := 0.05 * sin(u * 4.0 + tohum)
		sol.append(Vector3(kay - w, (u - 0.5) * h, 0))
		sag.append(Vector3(kay + w * rn.randf_range(0.7, 1.2), (u - 0.5) * h + rn.randf_range(-0.02, 0.02), 0))
	var ucgen := func(a: Vector3, b: Vector3, c: Vector3, r: Color) -> void:
		for p: Vector3 in [a, b, c]:
			st.set_color(r)
			st.add_vertex(p)
	for i in N:
		ucgen.call(sol[i], sag[i], sol[i + 1], Color("0f0c0a"))
		ucgen.call(sol[i + 1], sag[i], sag[i + 1], Color("0f0c0a"))
		for y: Array in [[sol, -1.0], [sag, 1.0]]:
			# kıymık: yarığın kenarından dışa kalkmış ince dil
			var a: Vector3 = y[0][i]
			var b: Vector3 = y[0][i + 1]
			var dis := Vector3(float(y[1]) * rn.randf_range(0.03, 0.09), rn.randf_range(-0.03, 0.07), rn.randf_range(0.015, 0.06))
			ucgen.call(a, b, (a + b) * 0.5 + dis, Color("c49a66").darkened(rn.randf() * 0.35))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Yarik"
	mi.mesh = st.commit()
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.transform = xf
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	return mi


## Oluklu kiremit (alaturka): kesik yarım boru, kalınlığı var. Boyu X yönünde
static func kiremit(parent: Node3D, renk := Color("9a4e38")) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var S := 9
	var B := 6
	var q0 := 0
	for ic: int in [0, 1]:
		for j in B + 1:
			var u := float(j) / B
			var r := lerpf(0.105, 0.078, u) - 0.014 * ic
			for i in S + 1:
				var a := PI * float(i) / S
				st.set_color(renk.lightened(0.06 * sin(u * 17.0 + i)).darkened(0.35 * ic + 0.1 * u))
				st.add_vertex(Vector3((u - 0.5) * 0.4, sin(a) * r, cos(a) * r))
		for j in B:
			for i in S:
				var q := q0 + j * (S + 1) + i
				for k: int in ([q, q + S + 1, q + 1, q + 1, q + S + 1, q + S + 2] if ic == 0 else [q, q + 1, q + S + 1, q + 1, q + S + 2, q + S + 1]):
					st.add_index(k)
		q0 += (B + 1) * (S + 1)
	# ağız ve uzun kenarların kalınlığı
	var A := (B + 1) * (S + 1)
	var cev: Array = []
	for i in S + 1:
		cev.append(i)
	for j in range(1, B + 1):
		cev.append(j * (S + 1) + S)
	for i in range(S - 1, -1, -1):
		cev.append(B * (S + 1) + i)
	for j in range(B - 1, 0, -1):
		cev.append(j * (S + 1))
	for i in cev.size():
		var p: int = cev[i]
		var q: int = cev[(i + 1) % cev.size()]
		for k: int in [p, p + A, q, q, p + A, q + A, p, q, p + A, q, q + A, p + A]:
			st.add_index(k)
	return _ag(parent, st, Moloz.tas_mat(), "Kiremit")


## Yonga: ucu sivri, ince ağaç kıymığı (boy 1 m, X yönünde)
static var _yonga: ArrayMesh
static func yonga_ag() -> ArrayMesh:
	if _yonga != null:
		return _yonga
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hal: Array = []
	for d: Array in [[-0.5, 0.02, 0.10], [-0.2, 0.055, 0.17], [0.2, 0.05, 0.13], [0.5, 0.008, 0.015]]:
		hal.append([Vector3(d[0], 0, -float(d[2])), Vector3(d[0], d[1], 0.02), Vector3(d[0], -float(d[1]) * 0.4, float(d[2]))])
	for i in 3:
		for k in 3:
			var a: Vector3 = hal[i][k]
			var b: Vector3 = hal[i][(k + 1) % 3]
			var c: Vector3 = hal[i + 1][k]
			var e: Vector3 = hal[i + 1][(k + 1) % 3]
			for p: Vector3 in [a, c, b, b, c, e]:
				st.set_color(Color.WHITE)
				st.add_vertex(p)
	st.generate_normals()
	_yonga = st.commit()
	return _yonga


static func yonga_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	return m


## Balta vurulan kapının dibinde biriken yongalar: çoklu ağ; görünen sayı visible_instance_count ile artırılır
static func yongalar(parent: Node3D, merkez: Vector3, alan: Vector2, adet: int, tohum: int) -> MultiMeshInstance3D:
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = yonga_ag()
	mm.instance_count = adet
	for i in adet:
		var b := rn.randf_range(0.05, 0.19)
		mm.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(rn.randf_range(-0.3, 0.3), rn.randf() * TAU, rn.randf_range(-0.16, 0.16))) * Basis.from_scale(Vector3(b, b * 0.8, b)),
			merkez + Vector3(rn.randfn(0.0, 0.4) * alan.x, 0.012 + rn.randf() * 0.02, rn.randfn(0.0, 0.45) * alan.y)))
		mm.set_instance_color(i, Color("c89c66").lerp(Color("7a5636"), rn.randf()))
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.name = "Yongalar"
	mi.multimesh = mm
	mi.material_override = yonga_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	return mi


## Vuruşta sıçrayan yongalar (tek atımlık; her vuruşta restart)
static func yonga_sicrat(parent: Node3D, yon: Vector3) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 9
	p.lifetime = 0.75
	p.mesh = yonga_ag()
	p.material_override = yonga_mat()
	p.direction = yon
	p.spread = 38.0
	p.initial_velocity_min = 1.2
	p.initial_velocity_max = 3.0
	p.gravity = Vector3(0, -9.0, 0)
	p.angular_velocity_min = -500.0
	p.angular_velocity_max = 500.0
	p.scale_amount_min = 0.05
	p.scale_amount_max = 0.14
	p.color = Color("c49862")
	parent.add_child(p)
	return p


## Moloz tümseği yüksekliği (birim çemberde u: merkezden uzaklık 0–1)
static func tumsek_h(u: float) -> float:
	return pow(maxf(0.0, 1.0 - u * u), 1.35)


## Yıkıntı tümsekleri: taşların altını dolduran toz-harç-kırık karışımı kütle (taşlar havada diziliyordu). liste:
## [[Vector3 dip ortası, Vector2 yarıçap (x,z), yükseklik, yaw, Color], …]; hepsi tek ağ
static func tumsekler(parent: Node3D, liste: Array, tohum := 1) -> void:
	if liste.is_empty():
		return
	var nz := _nz(tohum, 1.9)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n0 := 0
	const H := 7
	const S := 22
	for l: Array in liste:
		var p: Vector3 = l[0]
		var ry: Vector2 = l[1]
		var h: float = l[2]
		var b := Basis(Vector3.UP, float(l[3]))
		var ton: Color = l[4]
		for i in H + 1:
			var u := float(i) / H
			for j in S + 1:
				var a := TAU * (j % S) / S
				var ken := 1.0 + 0.16 * nz.get_noise_3d(p.x + cos(a) * 1.3, 4.0, p.z + sin(a) * 1.3)
				var q := b * Vector3(cos(a) * u * ry.x * ken, 0, sin(a) * u * ry.y * ken)
				var g := nz.get_noise_3d((p.x + q.x) * 2.2, 0.0, (p.z + q.z) * 2.2)
				st.set_color(ton.lightened(maxf(0.0, g) * 0.28).darkened(maxf(0.0, -g) * 0.4 + 0.18 * u))
				st.add_vertex(p + q + Vector3(0, tumsek_h(u) * h * (1.0 + 0.35 * g) + (0.012 if i < H else -0.03), 0))
		for i in H:
			for j in S:
				var a := n0 + i * (S + 1) + j
				for v: int in [a, a + S + 1, a + 1, a + 1, a + S + 1, a + S + 2]:      # üstü görünür (tersti: tümsek görünmüyor, taşlar havada duruyordu)
					st.add_index(v)
		n0 += (H + 1) * (S + 1)
	_ag(parent, st, Moloz.tas_mat(), "MolozTumsek")


static var _kup := {}

## Sivri dipli küp (amfora): çarkta çekilmiş gövde, boyun, dudak, iki kulp. kirik: omzundan yukarısı kopmuş, içi görünür
static func kup_ag(kirik: bool) -> ArrayMesh:
	if _kup.has(kirik):
		return _kup[kirik]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nz := _nz(77, 2.6)
	var S := 20
	# [yarıçap, y] dipten dudağa; boy 0,74
	var pr: Array = [[0.0, 0.0], [0.028, 0.012], [0.034, 0.05], [0.085, 0.11], [0.142, 0.20], [0.172, 0.31], [0.176, 0.41], [0.158, 0.49], [0.115, 0.55]]
	if not kirik:
		pr += [[0.066, 0.585], [0.052, 0.62], [0.05, 0.69], [0.058, 0.705], [0.07, 0.715], [0.07, 0.738], [0.05, 0.74], [0.044, 0.70]]
	var n := [0]      # dizi: lambda düz sayının kopyasını alıyor, iç yüz dış yüzün köşelerine bağlanıyordu
	var yuz := func(dis: bool) -> void:
		for i in pr.size():
			for j in S + 1:
				var a := TAU * (j % S) / S
				var r: float = pr[i][0]
				var y: float = pr[i][1]
				if kirik:      # kırık ağız: dişli, bir yanı daha aşağıdan kopuk
					var kes := 0.41 + 0.09 * sin(a + 0.6) + 0.045 * nz.get_noise_2d(cos(a) * 3.0, sin(a) * 3.0) * 3.0
					if y > kes:
						var t := clampf((kes - 0.31) / 0.18, 0.0, 1.0)
						r = lerpf(0.172, 0.158, t)
						y = kes
				if not dis:
					r = maxf(0.0, r - 0.013)
					y += 0.012 if i == 0 else 0.0
				var g := nz.get_noise_3d(cos(a) * 0.28, y * 1.3, sin(a) * 0.28)      # yumuşak pişme lekesi (sık gürültü top çizgisi gibi duruyordu)
				var c := Color("a06440").lerp(Color("b47c50"), clampf(0.5 + g, 0.0, 1.0)).darkened(0.12 * float(i % 3 == 1) if dis else 0.45)
				st.set_color(c)
				st.add_vertex(Vector3(cos(a) * r, y, sin(a) * r))
		for i in pr.size() - 1:
			for j in S:
				var a: int = n[0] + i * (S + 1) + j
				for v: int in ([a, a + S + 1, a + 1, a + 1, a + S + 1, a + S + 2] if not dis else [a, a + 1, a + S + 1, a + 1, a + S + 2, a + S + 1]):
					st.add_index(v)
		n[0] += pr.size() * (S + 1)
	yuz.call(true)
	if kirik:
		yuz.call(false)
	else:
		for sx: float in [-1.0, 1.0]:      # kulplar: boyundan omza kavis
			var yol: Array = [Vector3(0.05, 0.675, 0), Vector3(0.098, 0.68, 0), Vector3(0.125, 0.64, 0), Vector3(0.128, 0.59, 0), Vector3(0.118, 0.54, 0)]
			for i in yol.size():
				var o: Vector3 = yol[i]
				var t: Vector3 = ((yol[mini(i + 1, 4)] as Vector3) - (yol[maxi(i - 1, 0)] as Vector3)).normalized()
				var yan := t.cross(Vector3.BACK).normalized()
				for j in 7:
					var a := TAU * j / 6.0
					var v := o + yan * cos(a) * 0.012 + Vector3.BACK * sin(a) * 0.018
					st.set_color(Color("9a5e3a"))
					st.add_vertex(Vector3(v.x * sx, v.y, v.z * sx))
			for i in yol.size() - 1:
				for j in 6:
					var a: int = n[0] + i * 7 + j
					for v: int in [a, a + 1, a + 7, a + 1, a + 8, a + 7]:
						st.add_index(v)
			n[0] += yol.size() * 7
	st.generate_normals()
	_kup[kirik] = st.commit()
	return _kup[kirik]


static var _kup_mat: StandardMaterial3D

## Devrilmiş küpler: yan yatmış (yere değer), üçte biri kırık ve önünde kırıkları. liste: [[Vector3 yer, yaw, ölçek], …]
static func kupler(parent: Node3D, liste: Array, tohum := 1) -> void:
	if liste.is_empty():
		return
	if _kup_mat == null:
		_kup_mat = StandardMaterial3D.new()
		_kup_mat.vertex_color_use_as_albedo = true
		_kup_mat.vertex_color_is_srgb = true
		_kup_mat.roughness = 0.86
		_kup_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var xf := [[], []]
	var rk := [[], []]
	var par: Array = []
	for i in liste.size():
		var l: Array = liste[i]
		var kr := i % 3 != 2
		var o: float = l[2]
		# yan yatık: gövdenin en şişkin yeri (0,176) ve dudağı yere değer
		var b := Basis(Vector3.UP, float(l[1])) * Basis(Vector3.RIGHT, PI * 0.5 - (0.0 if kr else -0.2)) * Basis(Vector3.UP, rn.randf() * TAU)
		var p: Vector3 = l[0]
		var n := int(kr)
		(xf[n] as Array).append(Transform3D(b * Basis.from_scale(Vector3.ONE * o), p + Vector3(0, 0.172 * o, 0) + Basis(Vector3.UP, float(l[1])) * Vector3(0, 0, -0.36 * o)))
		(rk[n] as Array).append(Color.WHITE.darkened(rn.randf() * 0.25))
		if kr:
			for q in 7:
				var a := float(l[1]) + rn.randf_range(-0.9, 0.9)
				par.append([p + Vector3(sin(a), 0, cos(a)) * rn.randf_range(0.12, 0.62) * o, rn.randf_range(0.06, 0.13), true])
	for n in 2:
		if not (xf[n] as Array).is_empty():
			Scenery.scatter(parent, kup_ag(n == 1), xf[n], rk[n], _kup_mat).set_meta("no_walk", true)
	Moloz.serp(parent, par, rn, "KupKirigi")


## Açık kapıların ardı: her kapı boşluğuna oda derinliği (duvar, döşeme, masa, raf; kilisede sütunlar, ikonalar, kandil).
## Hepsi tek ağ. girdi: [Transform3D (eşiğin ortası, z dışarı), en, boy, kemer yüksekliği (0 düz), 0 ev / 1 kilise, sayı 0–63]
static func ic_derinlik(parent: Node3D, liste: Array, guc := 2.4) -> void:
	if liste.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q: Array in liste:
		var xf: Transform3D = q[0]
		var w: float = q[1]
		var h: float = q[2]
		var k: float = q[3]
		var dis: Array[Vector2] = [Vector2(-w * 0.5, 0), Vector2(-w * 0.5, h)]
		if k > 0.0:
			for i in range(1, 10):
				var a := PI - PI * i / 10.0
				dis.append(Vector2(cos(a) * w * 0.5, h + sin(a) * k))
		dis.append(Vector2(w * 0.5, h))
		dis.append(Vector2(w * 0.5, 0))
		for i in range(1, dis.size() - 1):
			for v: Vector2 in [dis[0], dis[i], dis[i + 1]]:
				st.set_color(Color(q[4], float(q[5]) / 63.0, 0))
				st.set_normal((xf.basis * Vector3(0, 0, 1)).normalized())
				st.set_uv(v)
				st.set_uv2(Vector2(w, h + k))
				st.add_vertex(xf * Vector3(v.x, v.y, 0))
	var mi := MeshInstance3D.new()
	mi.name = "KapiArdi"
	mi.mesh = st.commit()
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/level/ic_derinlik.gdshader")
	m.set_shader_parameter("guc", guc)
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_bake", true)
	mi.set_meta("no_walk", true)
	parent.add_child(mi)


static var _cicekler := {}
static var _cicek_mat: StandardMaterial3D


static func cicek_mat() -> StandardMaterial3D:
	if _cicek_mat == null:
		_cicek_mat = StandardMaterial3D.new()
		_cicek_mat.vertex_color_use_as_albedo = true
		_cicek_mat.vertex_color_is_srgb = true
		_cicek_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_cicek_mat.roughness = 1.0
		_cicek_mat.metallic_specular = 0.0
	return _cicek_mat


## İnce saplı kır bitkisi öbeği (1:1 ölçülü, tepe renkli tek ağ): "gelincik" 26-48 cm, "papatya" 14-32 cm, "ot" 12-42 cm
static func cicek_ag(tur: String) -> ArrayMesh:
	if _cicekler.has(tur):
		return _cicekler[tur]
	var rn := RandomNumberGenerator.new()
	rn.seed = 4400 + tur.length()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Kavisli ince şerit; döner: [ucu, ucun yönü]
	var serit := func(p: Vector3, yon: Vector3, boy: float, en: float, egil: float, c0: Color, c1: Color, sivri: float, n: int) -> Array:
		var yan := yon.cross(Vector3.UP).normalized().rotated(Vector3.UP, rn.randf_range(-0.7, 0.7))
		var nr := (Vector3.UP + yon * 0.35).normalized()
		var on := Vector3.ZERO
		var son := p
		var yn := Vector3.UP
		for i in n + 1:
			var t := float(i) / n
			var q := p + Vector3.UP * boy * (t - 0.3 * egil * t * t) + yon * boy * egil * t * t
			if i > 0:
				yn = (q - son).normalized()
				var w0 := yan * en * 0.5 * (1.0 - (t - 1.0 / n) * sivri)
				var w1 := yan * en * 0.5 * (1.0 - t * sivri)
				var a0 := c0.lerp(c1, t - 1.0 / n)
				var a1 := c0.lerp(c1, t)
				for v: Array in [[son - w0, a0], [son + w0, a0], [q + w1, a1], [son - w0, a0], [q + w1, a1], [q - w1, a1]]:
					st.set_normal(nr)
					st.set_color(v[1])
					st.add_vertex(v[0])
			son = q
			on = q
		return [on, yn]
	var ucgen := func(a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, nr: Vector3) -> void:
		for v: Array in [[a, ca], [b, cb], [c, cc]]:
			st.set_normal(nr)
			st.set_color(v[1])
			st.add_vertex(v[0])
	var yer := func(yari: float) -> Array:
		var a := rn.randf() * TAU
		return [Vector3(cos(a), 0, sin(a)) * yari * sqrt(rn.randf()), Vector3(cos(a + rn.randfn(0.0, 0.8)), 0, sin(a + rn.randfn(0.0, 0.8))).normalized()]
	match tur:
		"kekik":      # odunsu ince dallı, minik yapraklı alçak öbek
			for i in 30:
				var y: Array = yer.call(0.17)
				var dip: Vector3 = (y[0] as Vector3) - Vector3(0, 0.02, 0)
				var boy := rn.randf_range(0.1, 0.21) * (1.1 - 1.6 * (y[0] as Vector3).length())
				var u: Array = serit.call(dip, ((y[0] as Vector3) + (y[1] as Vector3) * 0.05).normalized(), boy, 0.004, rn.randf_range(0.3, 0.8), Color("4d4030"), Color("6a6a44"), 0.4, 2)
				for k in 9:
					var t := 0.25 + 0.75 * k / 8.0
					var p := dip.lerp(u[0], t) + Vector3(0, boy * 0.1 * sin(t * PI), 0)
					var a := k * 2.4 + i
					var d := Vector3(cos(a), rn.randf_range(0.1, 0.7), sin(a)) * rn.randf_range(0.02, 0.033)
					var e := Vector3(-sin(a), 0, cos(a)) * 0.0085
					var c := Color("4c5a38").lerp(Color("8b956a"), t * rn.randf_range(0.6, 1.0))
					if k > 6 and i % 3 == 0:
						c = Color("a98aa2")
					ucgen.call(p + d * 0.45 - e, p + d, p + d * 0.45 + e, c, c.lightened(0.08), c, (Vector3.UP + d.normalized() * 0.4).normalized())
					ucgen.call(p, p + d * 0.45 - e, p + d * 0.45 + e, c.darkened(0.2), c, c, (Vector3.UP + d.normalized() * 0.4).normalized())
		"yonca":      # yere yapışık üçlü yapraklar
			for i in 56:
				var y: Array = yer.call(0.24)
				var h := rn.randf_range(0.015, 0.06) * (1.25 - 3.0 * (y[0] as Vector3).length())
				var o: Vector3 = (y[0] as Vector3) + Vector3(0, maxf(h, 0.008), 0)
				var a0 := rn.randf() * TAU
				var c := Color("55663a").lerp(Color("7f8f55"), rn.randf())
				for k in 3:
					var a := a0 + TAU * k / 3.0
					var d := Vector3(cos(a), 0.12, sin(a)) * rn.randf_range(0.015, 0.022)
					var e := Vector3(-sin(a), 0, cos(a)) * 0.0085
					ucgen.call(o, o + d + e, o + d * 1.1, c.darkened(0.14), c, c.lightened(0.06), Vector3.UP)
					ucgen.call(o, o + d * 1.1, o + d - e, c.darkened(0.14), c.lightened(0.06), c, Vector3.UP)
		"ot":
			for i in 26:
				var y: Array = yer.call(0.15)
				var basak := i % 6 == 0
				var u: Array = serit.call(y[0] - Vector3(0, 0.02, 0), y[1], rn.randf_range(0.3, 0.42) if basak else rn.randf_range(0.12, 0.3), 0.004 if basak else rn.randf_range(0.007, 0.013),
					rn.randf_range(0.1, 0.25) if basak else rn.randf_range(0.2, 0.75), Color("4c5a2e"), Color("8f9a55").lerp(Color("b3a56c"), rn.randf() * 0.7), 0.4 if basak else 0.95, 3)
				if basak:
					var bc := Color("a3966a").darkened(rn.randf() * 0.2)
					serit.call(u[0], y[1], 0.05, 0.011, 0.5, bc.darkened(0.15), bc, 0.8, 2)
		"papatya":
			for i in 9:
				var y: Array = yer.call(0.13)
				var u: Array = serit.call(y[0] - Vector3(0, 0.02, 0), y[1], rn.randf_range(0.16, 0.32), 0.004, rn.randf_range(0.08, 0.3), Color("4a5c30"), Color("6d7f44"), 0.3, 3)
				var e := ((u[1] as Vector3) + Vector3(rn.randfn(0.0, 0.25), 0.4, rn.randfn(0.0, 0.25))).normalized()
				var ex := e.cross(Vector3.RIGHT).normalized()
				var ez := ex.cross(e)
				var r := rn.randf_range(0.017, 0.024)
				for k in 9:
					var a := TAU * k / 9.0
					var d := ex * cos(a) + ez * sin(a)
					var yn2 := ex * -sin(a) + ez * cos(a)
					var ak := Color("f1ede0").darkened(rn.randf() * 0.08)
					ucgen.call(u[0] + d * r * 0.2, u[0] + d * r * 0.85 + yn2 * r * 0.27 - e * 0.002, u[0] + d * r * 0.85 - yn2 * r * 0.27 - e * 0.002, ak.darkened(0.12), ak, ak, e)
				for k in 6:
					var a := TAU * k / 6.0
					var b := TAU * (k + 1) / 6.0
					ucgen.call(u[0] + e * 0.006, u[0] + (ex * cos(a) + ez * sin(a)) * r * 0.36 + e * 0.001, u[0] + (ex * cos(b) + ez * sin(b)) * r * 0.36 + e * 0.001, Color("e2b53a"), Color("c08a24"), Color("c08a24"), e)
			for i in 14:      # tüy gibi ince yaprak
				var y: Array = yer.call(0.12)
				serit.call(y[0] - Vector3(0, 0.01, 0), y[1], rn.randf_range(0.06, 0.14), 0.007, rn.randf_range(0.4, 1.0), Color("44552b"), Color("74854a"), 0.8, 2)
		"gelincik":
			for i in 6:
				var y: Array = yer.call(0.15)
				var tomur := i == 5
				var u: Array = serit.call(y[0] - Vector3(0, 0.02, 0), y[1], rn.randf_range(0.26, 0.36) if tomur else rn.randf_range(0.28, 0.48), 0.0045, rn.randf_range(0.06, 0.26), Color("4a5a30"), Color("6c7a45"), 0.2, 4)
				if tomur:      # boynu bükük tomurcuk
					var uc: Vector3 = u[0]
					serit.call(uc, y[1], -0.028, 0.013, -0.7, Color("5f6f3c"), Color("7b8a50"), 0.5, 2)
					continue
				var e := ((u[1] as Vector3) + Vector3(rn.randfn(0.0, 0.3), 0.5, rn.randfn(0.0, 0.3))).normalized()
				var ex := e.cross(Vector3.RIGHT).normalized()
				var ez := ex.cross(e)
				var r := rn.randf_range(0.028, 0.041)
				var kz := Color("b92a1c").lerp(Color("cf4526"), rn.randf())
				for k in 4:      # iki sıra kâğıt gibi taç yaprağı
					var a0 := TAU * k / 4.0 + (0.2 if k % 2 else 0.0)
					var ic := 0.9 if k % 2 else 1.0
					var ps: Array = []
					for h in 2:
						for s in 3:
							var a := a0 + (s - 1) * 0.82
							var rr: float = r * ic * [0.5, 1.0][h] * (1.0 + 0.1 * sin(s * 2.4 + k * 1.7 + i))
							var yk: float = r * ([0.2, 0.62][h] + 0.12 * sin(s * 3.1 + k * 2.0 + i * 1.3) * h)
							ps.append((u[0] as Vector3) + (ex * cos(a) + ez * sin(a)) * rr + e * yk)
					var dip: Vector3 = u[0]
					var kk := kz.darkened(0.55)
					var ko := kz.darkened(0.16)
					var kd := kz.lightened(0.07 * (k % 2))
					for s in 2:
						ucgen.call(dip, ps[s], ps[s + 1], kk, ko, ko, e)
						ucgen.call(ps[s], ps[s + 3], ps[s + 4], ko, kd, kd, e)
						ucgen.call(ps[s], ps[s + 4], ps[s + 1], ko, kd, ko, e)
				for k in 5:      # koyu göbek
					var a := TAU * k / 5.0
					var b := TAU * (k + 1) / 5.0
					ucgen.call(u[0] + e * 0.014, u[0] + (ex * cos(a) + ez * sin(a)) * 0.007 + e * 0.004, u[0] + (ex * cos(b) + ez * sin(b)) * 0.007 + e * 0.004, Color("4a5236"), Color("1c1614"), Color("1c1614"), e)
			for i in 11:      # dipte parçalı yaprak (gelincik)
				var y: Array = yer.call(0.11)
				serit.call(y[0] - Vector3(0, 0.01, 0), y[1], rn.randf_range(0.08, 0.17), 0.014, rn.randf_range(0.5, 1.1), Color("43542c"), Color("73834a"), 0.9, 2)
	var m := st.commit()
	_cicekler[tur] = m
	return m


## Yontma basamak taşları: pahı ölçüsüne göre değil gerçek ölçüde (2 cm), üstü ve önü aşınmış, kenarı yer yer kopuk; tek ağ.
## liste: [[Vector3 taban ortası, Vector3 boy, float yaw°, Color], …]
static func basamak(parent: Node3D, liste: Array, tohum := 1) -> MeshInstance3D:
	var nz := _nz(tohum, 1.0)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const R := 0.024
	for l: Array in liste:
		var h: Vector3 = (l[1] as Vector3) * 0.5
		var ba := Basis(Vector3.UP, deg_to_rad(float(l[2])))
		var o: Vector3 = (l[0] as Vector3) + Vector3(0, h.y, 0)
		var ren: Color = l[3]
		var iz: Array = []      # eksen başına ızgara: kenarda sık, ortada seyrek
		for e in 3:
			var a := h[e]
			var s: Array = [-a, -a + R * 0.45, -a + R * 1.5]
			var n := maxi(1, int(a * 2.0 / 0.16))
			for i in range(1, n):
				s.append(lerpf(-a + R * 1.5, a - R * 1.5, float(i) / n))
			s.append_array([a - R * 1.5, a - R * 0.45, a])
			iz.append(s)
		var nokta := func(p: Vector3) -> Vector3:
			var w := o + ba * p
			var kop := smoothstep(0.12, 0.5, nz.get_noise_3dv(w * 5.0))
			var r := R * (1.0 + 1.3 * kop)
			var ic := p.clamp(-(h - Vector3.ONE * r), h - Vector3.ONE * r)
			var dd := p - ic
			if dd.length() > 0.0001:
				p = ic + dd.normalized() * minf(r, dd.length())
			var ust := clampf(p.y / h.y, 0.0, 1.0)
			p.y -= ust * (0.004 + 0.012 * maxf(0.0, nz.get_noise_3dv(w * 1.4)) + 0.004 * nz.get_noise_3dv(w * 9.0))
			return p
		for e in 3:
			var a1 := (e + 1) % 3
			var a2 := (e + 2) % 3
			for s: float in [-1.0, 1.0]:
				if e == 1 and s < 0.0:
					continue
				var g: Array = []
				for v: float in iz[a2]:
					var sat: Array = []
					for u: float in iz[a1]:
						var p := Vector3.ZERO
						p[e] = h[e] * s
						p[a1] = u
						p[a2] = v
						sat.append(nokta.call(p))
					g.append(sat)
				var dis := Vector3.ZERO
				dis[e] = s
				for j in g.size() - 1:
					for i in (g[0] as Array).size() - 1:
						var a: Vector3 = g[j][i]
						var b: Vector3 = g[j][i + 1]
						var c: Vector3 = g[j + 1][i + 1]
						var d: Vector3 = g[j + 1][i]
						var u3: Array = [a, b, c, a, c, d]
						if (c - a).cross(d - b).dot(dis) < 0.0:
							u3 = [a, c, b, a, d, c]
						# Godot ön yüzü saat yönü
						for q: int in [0, 2, 1, 3, 5, 4]:
							var p: Vector3 = u3[q]
							var w := o + ba * p
							var kir := (1.0 - clampf((p.y + h.y) / 0.12, 0.0, 1.0)) * 0.4 + 0.16 * clampf(nz.get_noise_3dv(w * 2.2) * 2.0, 0.0, 1.0)
							st.set_color(ren.lightened(maxf(0.0, nz.get_noise_3dv(w * 6.0)) * 0.12).lerp(Color("6b6152"), kir))
							st.add_vertex(w)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "Basamak"
	mi.mesh = st.commit()
	mi.material_override = Moloz.tas_mat()
	mi.set_meta("no_walk", true)
	parent.add_child(mi)
	return mi


static var _sebzeler := {}


## Bostan sebzesi (1:1 ölçülü, uzaktan bakılan az üçgenli öbek): "lahana", "sogan", "bakla"
static func sebze_ag(tur: String) -> ArrayMesh:
	if _sebzeler.has(tur):
		return _sebzeler[tur]
	var rn := RandomNumberGenerator.new()
	rn.seed = 6100 + tur.length() * 7
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yaprak := func(p: Vector3, yon: float, boy: float, en: float, dik: float, sark: float, c0: Color, c1: Color) -> void:
		var d := Vector3(sin(yon), 0, cos(yon))
		var y := Vector3(d.z, 0, -d.x)
		var orta := p + d * boy * 0.55 * cos(dik) + Vector3.UP * boy * 0.55 * sin(dik)
		var uc := orta + d * boy * 0.45 * cos(dik - sark) + Vector3.UP * boy * 0.45 * sin(dik - sark)
		var n := (Vector3.UP * cos(dik) - d * sin(dik) + Vector3.UP * 0.6).normalized()
		for q: Array in [[p - y * en * 0.12, c0], [orta - y * en * 0.5, c1], [orta + y * en * 0.5, c1], [p - y * en * 0.12, c0], [orta + y * en * 0.5, c1], [p + y * en * 0.12, c0],
				[orta - y * en * 0.5, c1], [uc - y * en * 0.12, c1.lightened(0.1)], [uc + y * en * 0.12, c1.lightened(0.1)], [orta - y * en * 0.5, c1], [uc + y * en * 0.12, c1.lightened(0.1)], [orta + y * en * 0.5, c1]]:
			st.set_color(q[1])
			st.set_normal(n)
			st.add_vertex(q[0])
	match tur:
		"lahana":
			for k in 15:
				var ic := k / 15.0
				yaprak.call(Vector3(0, 0.03 + 0.05 * ic, 0), k * 2.399, lerpf(0.3, 0.17, ic) * rn.randf_range(0.9, 1.1), lerpf(0.24, 0.17, ic), lerpf(0.25, 1.25, ic), lerpf(0.5, -0.9, ic),
					Color("7f9a72").darkened(0.2), Color("55744f").lerp(Color("93a86a"), ic).darkened(rn.randf() * 0.12))
		"sogan":
			for k in 12:
				yaprak.call(Vector3(rn.randf_range(-0.03, 0.03), 0, rn.randf_range(-0.03, 0.03)), rn.randf() * TAU, rn.randf_range(0.28, 0.46), 0.022, rn.randf_range(1.1, 1.5), rn.randf_range(0.2, 1.1),
					Color("a8b48a"), Color("4c7040").lightened(rn.randf() * 0.12))
		"bakla":
			for s in 4:
				var kok := Vector3(rn.randf_range(-0.07, 0.07), 0, rn.randf_range(-0.07, 0.07))
				var h := rn.randf_range(0.5, 0.75)
				var eg := Vector3(rn.randf_range(-0.12, 0.12), 0, rn.randf_range(-0.12, 0.12))
				yaprak.call(kok, atan2(eg.x, eg.z), h, 0.03, 1.4, 0.05, Color("5c7444"), Color("5c7444"))
				for k in 8:
					var t := 0.2 + 0.8 * k / 8.0
					yaprak.call(kok + eg * t + Vector3(0, h * t * 0.95, 0), k * 2.399 + s, rn.randf_range(0.13, 0.19), 0.09, rn.randf_range(0.2, 0.7), 0.6, Color("5f7d4c"), Color("6b8a58").darkened(rn.randf() * 0.2))
	_sebzeler[tur] = st.commit()
	return _sebzeler[tur]
