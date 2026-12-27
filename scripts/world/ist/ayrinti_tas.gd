extends RefCounted
## Taş, mermer ve bez şehir eşyası (ayrinti_model.gd'nin devamı). class_name YOK: preload ile kullanılır.
## Lahit, vaftiz kurnası, mezar taşı, sütun başlığı, yıkık duvar düz kutu ve silindirdendi: burada kesme taş sıraları, profilli
## torna gövdeler ve oyulmuş levhalar tek ağda toplanır (öğe başına bir taş çizimi). Çarpışma ayrinti_model.giydir'de kalır.

const L := preload("res://scripts/world/ist/ayrinti_lib.gd")
const M := preload("res://scripts/level/mutfak.gd")
const MOLOZ := preload("res://scripts/level/moloz.gd")
const OFIS := preload("res://scripts/level/ofis.gd")
const CAMASIR := preload("res://scripts/level/camasir.gd")

const TAS := Color("a59b86")
const TAS_K := Color("857b68")
const MERMER := Color("cbc4b4")
const TUGLA := Color("9a5b44")
const AGAC := Color("7d5f40")
const TAHTA := Color("8f6f4a")
const PIRINC := Color("a8842e")

static var _kes := {}
static var _dokular := {}

var st := SurfaceTool.new()


func _init() -> void:
	st.begin(Mesh.PRIMITIVE_TRIANGLES)


# ---------------------------------------------------------------- taş ağı

static func _ag(kesme: bool) -> Array:
	if not _kes.has(kesme):
		var o: Array = []
		for m: Mesh in MOLOZ.taslar(kesme):
			var a := m.surface_get_arrays(0)
			o.append([a[Mesh.ARRAY_VERTEX], a[Mesh.ARRAY_NORMAL], a[Mesh.ARRAY_INDEX]])
		_kes[kesme] = o
	return _kes[kesme]


func _uc(a: Vector3, b: Vector3, c: Vector3, n: Vector3, renk: Color, na := Vector3.ZERO, nb := Vector3.ZERO, nc := Vector3.ZERO) -> void:
	if na == Vector3.ZERO:
		na = n
		nb = n
		nc = n
	st.set_color(renk)
	st.set_normal(na)
	st.add_vertex(a)
	if (b - a).cross(c - a).dot(n) > 0.0:      # Godot ön yüzü saat yönü
		st.set_normal(nc)
		st.add_vertex(c)
		st.set_normal(nb)
		st.add_vertex(b)
	else:
		st.set_normal(nb)
		st.add_vertex(b)
		st.set_normal(nc)
		st.add_vertex(c)


## Taş blok: taban = alt yüzün ortası. kesme: pahlı kesme taş; değilse kırık moloz. egim derece.
func blok(taban: Vector3, boy: Vector3, renk: Color, yaw := 0.0, egim := Vector3.ZERO, kesme := true) -> void:
	var t := posmod(hash(Vector3i((taban * 100.0).round())), 97)
	var g: Array = _ag(kesme)[t % 4]
	var b := Basis.from_euler(Vector3(deg_to_rad(egim.x), deg_to_rad(yaw + egim.y), deg_to_rad(egim.z)))
	var xb := b * Basis.from_scale(boy * 1.02)
	var nb := b * Basis.from_scale(Vector3(1.0 / boy.x, 1.0 / boy.y, 1.0 / boy.z))
	var o := taban + Vector3(0, boy.y * 0.5, 0)
	var ton := (t % 13) / 12.0
	var v: PackedVector3Array = g[0]
	var n: PackedVector3Array = g[1]
	st.set_color(renk.darkened(0.12 * ton) if t % 2 == 0 else renk.lightened(0.07 * ton))
	var sira: Variant = g[2]
	if sira != null and (sira as PackedInt32Array).size() > 0:
		for i: int in (sira as PackedInt32Array):
			st.set_normal((nb * n[i]).normalized())
			st.add_vertex(xb * v[i] + o)
	else:
		for i in v.size():
			st.set_normal((nb * n[i]).normalized())
			st.add_vertex(xb * v[i] + o)


## Profilli dönel gövde: prof [Vector2(yarıçap, y)] alttan üste. n ≤ 8: düz yüzlü (kare, sekizgen; yarıçap = yüz uzaklığı).
## oluk > 0: yiv sayısı (sütun)
func torna(xf: Transform3D, prof: Array, renk: Color, n := 20, oluk := 0) -> void:
	var duz := n <= 8
	var kk := 1.0 / cos(PI / n) if duz else 1.0
	var kay := PI / n if duz else 0.0
	var yon: Array = []
	for k in prof.size() - 1:
		var a: Vector2 = prof[k]
		var b: Vector2 = prof[k + 1]
		yon.append(Vector2(b.y - a.y, a.x - b.x).normalized())
	var bas := xf.basis.orthonormalized()
	for k in prof.size() - 1:
		var a: Vector2 = prof[k]
		var b: Vector2 = prof[k + 1]
		var e: Vector2 = yon[k]
		if a.distance_to(b) < 0.0005:
			continue
		var ea := e
		var eb := e
		if k > 0 and e.dot(yon[k - 1]) > 0.8:
			ea = (e + (yon[k - 1] as Vector2)).normalized()
		if k < yon.size() - 1 and e.dot(yon[k + 1]) > 0.8:
			eb = (e + (yon[k + 1] as Vector2)).normalized()
		for i in n:
			var t0 := TAU * i / n + kay
			var t1 := TAU * (i + 1) / n + kay
			var tm := (t0 + t1) * 0.5
			var d0 := Vector3(cos(t0), 0, sin(t0))
			var d1 := Vector3(cos(t1), 0, sin(t1))
			var dm := Vector3(cos(tm), 0, sin(tm))
			var r0 := 1.0
			var r1 := 1.0
			var kr := renk
			if oluk > 0:
				r0 = 1.0 - 0.055 * absf(sin(t0 * oluk * 0.5))
				r1 = 1.0 - 0.055 * absf(sin(t1 * oluk * 0.5))
				kr = renk.darkened(0.16 * absf(sin(tm * oluk * 0.5)))
			var p0 := xf * (d0 * a.x * kk * r0 + Vector3(0, a.y, 0))
			var p1 := xf * (d1 * a.x * kk * r1 + Vector3(0, a.y, 0))
			var p2 := xf * (d1 * b.x * kk * r1 + Vector3(0, b.y, 0))
			var p3 := xf * (d0 * b.x * kk * r0 + Vector3(0, b.y, 0))
			var nm := (bas * (dm * e.x + Vector3(0, e.y, 0))).normalized()
			if duz:
				_uc(p0, p1, p2, nm, kr)
				_uc(p0, p2, p3, nm, kr)
			else:
				var n0 := bas * (d0 * ea.x + Vector3(0, ea.y, 0))
				var n1 := bas * (d1 * ea.x + Vector3(0, ea.y, 0))
				var n2 := bas * (d1 * eb.x + Vector3(0, eb.y, 0))
				var n3 := bas * (d0 * eb.x + Vector3(0, eb.y, 0))
				_uc(p0, p1, p2, nm, kr, n0, n1, n2)
				_uc(p0, p2, p3, nm, kr, n0, n2, n3)


## Çokgen levha: xy düzleminde çokgen, z0..z1 kalınlık (kabartma, stel, alınlık, abaküs)
func levha(xf: Transform3D, cok: PackedVector2Array, z0: float, z1: float, renk: Color, yan := Color(0, 0, 0, 0)) -> void:
	var yr := renk.darkened(0.1) if yan.a == 0.0 else yan
	var bas := xf.basis.orthonormalized()
	var ix := Geometry2D.triangulate_polygon(cok)
	for t in ix.size() / 3:
		var q: Array = []
		for j in 3:
			q.append(cok[ix[t * 3 + j]])
		for s: float in [z0, z1]:
			var nn := bas * Vector3(0, 0, 1.0 if s == z1 else -1.0)
			_uc(xf * Vector3(q[0].x, q[0].y, s), xf * Vector3(q[1].x, q[1].y, s), xf * Vector3(q[2].x, q[2].y, s), nn, renk)
	var saat := 1.0 if Geometry2D.is_polygon_clockwise(cok) else -1.0
	for i in cok.size():
		var a := cok[i]
		var b := cok[(i + 1) % cok.size()]
		var e := (b - a).normalized()
		var nn := bas * Vector3(-e.y * saat, e.x * saat, 0)
		_uc(xf * Vector3(a.x, a.y, z0), xf * Vector3(b.x, b.y, z0), xf * Vector3(b.x, b.y, z1), nn, yr)
		_uc(xf * Vector3(a.x, a.y, z0), xf * Vector3(b.x, b.y, z1), xf * Vector3(a.x, a.y, z1), nn, yr)


func kur(h: Node3D, ad := "Tas_Oge") -> void:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = st.commit()
	mi.material_override = MOLOZ.tas_mat()
	mi.set_meta("no_bake", true)
	h.add_child(mi)


## Kolları uca doğru açılan Bizans haçı (kesişme noktası 0,0)
static func hac(ust: float, alt: float, kol: float, ince := 0.03, uc := 0.055) -> PackedVector2Array:
	return PackedVector2Array([Vector2(-uc, ust), Vector2(uc, ust), Vector2(ince, ince), Vector2(kol, uc), Vector2(kol, -uc), Vector2(ince, -ince),
		Vector2(uc * 1.15, -alt), Vector2(-uc * 1.15, -alt), Vector2(-ince, -ince), Vector2(-kol, -uc), Vector2(-kol, uc), Vector2(-ince, ince)])


static func kemerli(en: float, y0: float, y1: float, n := 10) -> PackedVector2Array:
	var o := PackedVector2Array([Vector2(-en * 0.5, y0), Vector2(en * 0.5, y0)])
	for i in n + 1:
		var a := PI * i / n
		o.append(Vector2(cos(a) * en * 0.5, y1 + sin(a) * en * 0.5))
	return o


static func _yer(p: Vector3, egim := Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(egim * (PI / 180.0)), p)


# ---------------------------------------------------------------- bez ve hasır

## Örme hasır dokusu (iki çözgü altı, iki üstü); perde ve yaygıda aynı
static func hasir_doku() -> Texture2D:
	if not _dokular.has("hasir"):
		var im := Image.create(64, 64, false, Image.FORMAT_RGB8)
		for y in 64:
			for x in 64:
				var sx := floori(x / 8.0)
				var sy := floori(y / 4.0)
				var ust := posmod(sx + floori(sy / 2.0), 2) == 0
				var u := fposmod(x / 8.0, 1.0)
				var w := fposmod(y / 4.0, 1.0)
				var t := posmod(hash(Vector2i(sx if ust else sy + 40, sy)), 17) / 16.0
				var c := Color("b79c63").lerp(Color("9a7d49"), t)
				c = c.darkened(0.42 * pow(absf((w if ust else u) - 0.45) * 2.0, 3.0) + (0.0 if ust else 0.1))
				c = c.darkened(0.14 * smoothstep(0.6, 1.0, absf(u - 0.5) * 2.0))
				im.set_pixel(x, y, c)
		im.generate_mipmaps()
		_dokular["hasir"] = ImageTexture.create_from_image(im)
	return _dokular["hasir"]


## Alay sancağının yüzü: erguvani ipek, sırma kenar, ortada haç, dört köşede rozet
static func sancak_doku() -> Texture2D:
	if not _dokular.has("sancak"):
		var W := 160
		var H := 256
		var im := Image.create(W, H, false, Image.FORMAT_RGB8)
		var sirma := Color("b8923e")
		for y in H:
			for x in W:
				var c := Color("5b2145").darkened(0.05 * sin(y * 1.9) + 0.05 + 0.05 * sin(x * 0.21 + y * 0.013))
				var ke := mini(mini(x, W - 1 - x), mini(y, H - 1 - y))
				var px := absf(x - 80.0)
				var py := y - 108.0
				var altin := (ke > 6 and ke < 13) or ke == 17
				# haç: kollar uca açılır
				if px < 5.0 + absf(py) * 0.09 and py > -62.0 and py < 92.0:
					altin = true
				if absf(py) < 5.0 + px * 0.1 and px < 46.0:
					altin = true
				var hl := Vector2(px, py).length()
				if hl > 30.0 and hl < 34.0:
					altin = true
				for r: Vector2 in [Vector2(44, -70), Vector2(44, 104)]:
					var d := Vector2(px, py).distance_to(r)
					if d < 4.0 or (d > 8.0 and d < 11.0):
						altin = true
				if ke > 8 and ke < 11 and posmod(x + y, 8) < 3:
					altin = false
				if altin:
					c = sirma.darkened(0.12 * (posmod(x + y * 2, 5) / 4.0))
				im.set_pixel(x, y, c)
		im.generate_mipmaps()
		_dokular["sancak"] = ImageTexture.create_from_image(im)
	return _dokular["sancak"]


static func _bez_mat(tex: Texture2D) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.roughness = 1.0
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## Dokulu dalgalı yüzey: f(u, v) → yer; uv ölçeği uvk. renk(u, v) → köşe rengi
static func _yuzey(h: Node3D, f: Callable, nu: int, nv: int, uvk: Vector2, tex: Texture2D, ad: String, renk := Callable()) -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in nv + 1:
		for i in nu + 1:
			var u := float(i) / nu
			var v := float(j) / nv
			s.set_color(renk.call(u, v) if renk.is_valid() else Color.WHITE)
			s.set_uv(Vector2(u * uvk.x, v * uvk.y))
			s.add_vertex(f.call(u, v))
	for j in nv:
		for i in nu:
			var a := j * (nu + 1) + i
			for k: int in [a, a + 1, a + nu + 1, a + 1, a + nu + 2, a + nu + 1]:
				s.add_index(k)
	s.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = s.commit()
	mi.material_override = _bez_mat(tex)
	mi.set_meta("no_bake", true)
	h.add_child(mi)


# ---------------------------------------------------------------- öğeler

static func kur_oge(id: String, h: Node3D) -> bool:
	var t = load("res://scripts/world/ist/ayrinti_tas.gd").new()
	match id:
		"yikik_duvar":
			# basamak basamak yıkılmış duvar: üstü 1,8 – 1,35 – 0,9 – 0,45 m (tırmanma yüksekliği aynı)
			var y := 0.0
			for j in 8:
				var son := [1.6, 1.6, 0.8, 0.8, 0.0, 0.0, -0.8, -0.8][j] as float
				if j == 3 or j == 6:      # tuğla hatılı: üç ince sıra
					for q in 3:
						var x := -1.6 + (0.14 if q == 1 else 0.0)
						while x < son - 0.05:
							var bo := minf(0.28, son - x)
							t.blok(Vector3(x + bo * 0.5, y + q * 0.075, 0), Vector3(bo - 0.012, 0.062, 0.7), TUGLA)
							x += 0.28
				else:
					var x := -1.6
					var k := 0
					while x < son - 0.05:
						var bo := 0.36 + 0.22 * float(posmod(hash(Vector2i(j, k)), 7)) / 6.0
						if son - x - bo < 0.24:
							bo = son - x
						for s: float in [-1.0, 1.0]:
							t.blok(Vector3(x + bo * 0.5, y, s * 0.18), Vector3(bo - 0.014, 0.214, 0.34), TAS if posmod(k + j, 3) else TAS_K)
						x += bo
						k += 1
				y += 0.225
			for m: Array in [[1.05, 0.62, 0.36, 25.0], [-0.1, 0.66, 0.3, 40.0], [0.5, 0.58, 0.22, 80.0], [1.5, -0.6, 0.28, 10.0], [-0.9, 0.55, 0.18, 60.0], [0.15, -0.6, 0.24, 130.0]]:
				t.blok(Vector3(m[0], -0.03, m[1]), Vector3(m[2] * 1.2, m[2] * 0.72, m[2]), TAS_K, m[3], Vector3(8, 0, -6), false)
			t.kur(h)
		"vaftiz_kurnasi":
			t.torna(_yer(Vector3.ZERO), [Vector2(0.5, 0.0), Vector2(0.5, 0.075), Vector2(0.43, 0.09), Vector2(0.42, 0.15), Vector2(0.0, 0.15)], MERMER.darkened(0.12), 8)
			t.torna(_yer(Vector3.ZERO), [Vector2(0.31, 0.15), Vector2(0.32, 0.18), Vector2(0.3, 0.21), Vector2(0.2, 0.26), Vector2(0.17, 0.36), Vector2(0.18, 0.5), Vector2(0.23, 0.56),
				Vector2(0.24, 0.6), Vector2(0.21, 0.63), Vector2(0.33, 0.7), Vector2(0.43, 0.79), Vector2(0.47, 0.9), Vector2(0.475, 0.93), Vector2(0.51, 0.94), Vector2(0.515, 0.99),
				Vector2(0.49, 1.01), Vector2(0.42, 1.005), Vector2(0.4, 0.96), Vector2(0.36, 0.86)], MERMER, 28)
			t.torna(_yer(Vector3(0, 0.945, 0)), [Vector2(0.402, 0.0), Vector2(0.0, 0.001)], Color("4d6466"), 28)
			for i in 4:
				var a := i * PI * 0.5
				t.levha(Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.42), Vector3(sin(a) * 0.415, 0.8, cos(a) * 0.415)), hac(0.085, 0.09, 0.075, 0.014, 0.026), -0.03, 0.022, MERMER.lightened(0.12))
			t.kur(h)
		"ikon_sehpasi":
			_ikon_sehpasi(h, t)
		"lahit":
			t.blok(Vector3.ZERO, Vector3(2.2, 0.12, 1.06), MERMER.darkened(0.14))
			t.blok(Vector3(0, 0.12, 0), Vector3(2.04, 0.54, 0.9), MERMER)
			t.blok(Vector3(0, 0.655, 0), Vector3(2.14, 0.1, 1.0), MERMER.lightened(0.05))
			# kapak: beşik çatı, dört köşede akroter
			t.levha(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), PackedVector2Array([Vector2(-0.54, 0.755), Vector2(0.54, 0.755), Vector2(0.54, 0.83), Vector2(0.46, 0.86), Vector2(0.0, 1.06),
				Vector2(-0.46, 0.86), Vector2(-0.54, 0.83)]), -1.12, 1.12, MERMER.darkened(0.05), MERMER)
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-1.0, 1.0]:
					t.levha(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(sx * 1.03, 0.82, sz * 0.4)), PackedVector2Array([Vector2(-0.13 * sz, 0.0), Vector2(-0.14 * sz, 0.2), Vector2(-0.08 * sz, 0.26), Vector2(0.02 * sz, 0.17), Vector2(0.1 * sz, 0.05)]),
						-0.09, 0.09, MERMER.lightened(0.04))
			for sz: float in [-1.0, 1.0]:
				for i in 3:
					var o := Transform3D(Basis(Vector3.UP, 0.0 if sz > 0.0 else PI), Vector3((i - 1) * 0.66, 0, sz * 0.452))
					t.levha(o, kemerli(0.5, 0.17, 0.36), -0.01, 0.014, MERMER.darkened(0.3))
					for s: float in [-1.0, 1.0]:      # gömme sütunceler
						t.torna(o * _yer(Vector3(s * 0.3, 0.13, 0.0)), [Vector2(0.055, 0.0), Vector2(0.055, 0.03), Vector2(0.036, 0.045), Vector2(0.033, 0.38), Vector2(0.055, 0.41), Vector2(0.06, 0.45)], MERMER.lightened(0.05), 10)
					if i == 1:
						t.torna(o * _yer(Vector3(0, 0.39, 0.0), Vector3(90, 0, 0)), [Vector2(0.17, 0.0), Vector2(0.17, 0.02), Vector2(0.145, 0.034), Vector2(0.13, 0.02), Vector2(0.0, 0.02)], MERMER, 22)
						t.levha(o * _yer(Vector3(0, 0.39, 0.015)), hac(0.12, 0.12, 0.12, 0.018, 0.036), 0.0, 0.025, MERMER.lightened(0.1))
					else:
						t.levha(o * _yer(Vector3(0, 0.38, 0.012)), hac(0.14, 0.2, 0.12, 0.018, 0.034), 0.0, 0.022, MERMER.lightened(0.05))
			t.kur(h)
		"mezar_tasi":
			t.blok(Vector3(-0.15, -0.03, 0), Vector3(0.34, 0.17, 0.32), TAS_K, 4.0)
			t.blok(Vector3(0.17, -0.03, 0.01), Vector3(0.3, 0.15, 0.3), TAS_K, -6.0)
			var e := _yer(Vector3(0, 0.08, 0), Vector3(-2.5, 0, 1.8))
			t.levha(e, kemerli(0.42, 0.0, 0.76, 12), -0.07, 0.07, TAS.lightened(0.06), TAS)
			t.levha(e, kemerli(0.33, 0.1, 0.74, 12), 0.068, 0.074, TAS_K)
			t.levha(e * _yer(Vector3(0, 0.66, 0.07)), hac(0.15, 0.3, 0.12, 0.02, 0.036), 0.0, 0.02, TAS.lightened(0.16))
			for m: Vector3 in [Vector3(0.33, 0.14, 40), Vector3(-0.3, 0.2, 10)]:
				t.blok(Vector3(m.x, -0.03, m.y), Vector3(0.14, 0.1, 0.12), TAS_K, m.z, Vector3.ZERO, false)
			t.kur(h)
		"hacli_tas":
			t.blok(Vector3(0, -0.02, 0), Vector3(0.74, 0.12, 0.48), TAS_K)
			t.blok(Vector3(-0.15, 0.1, 0), Vector3(0.29, 0.4, 0.35), TAS)
			t.blok(Vector3(0.15, 0.1, 0), Vector3(0.3, 0.4, 0.35), TAS_K.lightened(0.08))
			var e := _yer(Vector3(0, 0.5, 0))
			t.levha(e, PackedVector2Array([Vector2(-0.2, 0.0), Vector2(0.2, 0.0), Vector2(0.17, 0.92), Vector2(0.12, 1.0), Vector2(-0.12, 1.0), Vector2(-0.17, 0.92)]), -0.11, 0.11, TAS.lightened(0.05), TAS)
			t.torna(e * _yer(Vector3(0, 0.66, 0.108), Vector3(90, 0, 0)), [Vector2(0.155, 0.0), Vector2(0.155, 0.016), Vector2(0.135, 0.026), Vector2(0.12, 0.012), Vector2(0.0, 0.012)], TAS, 22)
			t.levha(e * _yer(Vector3(0, 0.66, 0.112)), hac(0.12, 0.5, 0.12, 0.018, 0.034), 0.0, 0.026, TAS.lightened(0.16))
			t.kur(h)
		"sutun_baslik":
			_baslik(t, Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(20.0), deg_to_rad(8.0))), Vector3(0, 0.03, 0)))
			t.blok(Vector3(0.62, -0.03, 0.42), Vector3(0.24, 0.14, 0.2), MERMER.darkened(0.15), 30.0, Vector3(6, 0, 9), false)
			t.blok(Vector3(-0.56, -0.03, 0.5), Vector3(0.18, 0.12, 0.16), MERMER.darkened(0.2), 70.0, Vector3(-9, 0, 4), false)
			t.kur(h)
		"sutun_govdesi":
			var e := Transform3D(Basis.from_euler(Vector3(0, 0, PI * 0.5)), Vector3(1.3, 0.42, 0))
			t.torna(e, [Vector2(0.0, 0.0), Vector2(0.36, 0.0), Vector2(0.4, 0.02), Vector2(0.4, 0.08), Vector2(0.37, 0.11)], MERMER.darkened(0.05), 32)
			t.torna(e, [Vector2(0.37, 0.11), Vector2(0.375, 1.0), Vector2(0.36, 2.2), Vector2(0.35, 2.52), Vector2(0.2, 2.6), Vector2(0.0, 2.55)], MERMER, 80, 20)
			for x: float in [-1.0, 0.95]:
				for s: float in [-1.0, 1.0]:
					t.blok(Vector3(x, -0.03, s * 0.3), Vector3(0.3, 0.2, 0.24), TAS_K, x * 30.0, Vector3(0, 0, 0), false)
			t.kur(h)
		"yol_tasi":
			t.blok(Vector3(0, -0.02, 0), Vector3(0.52, 0.22, 0.5), TAS_K, 3.0)
			t.torna(_yer(Vector3(0, 0.2, 0)), [Vector2(0.18, 0.0), Vector2(0.18, 0.06), Vector2(0.165, 0.08), Vector2(0.155, 0.84), Vector2(0.18, 0.88), Vector2(0.18, 0.94), Vector2(0.0, 1.06)], TAS, 4)
			t.levha(_yer(Vector3(0, 0.84, 0.158)), hac(0.1, 0.14, 0.08, 0.014, 0.024), 0.0, 0.02, TAS.lightened(0.15))
			t.kur(h)
		"tas_kaide":
			t.blok(Vector3(-0.3, 0, 0), Vector3(0.6, 0.3, 1.2), TAS_K)
			t.blok(Vector3(0.3, 0, 0), Vector3(0.6, 0.3, 1.2), TAS)
			t.torna(_yer(Vector3(0, 0.3, 0)), [Vector2(0.52, 0.0), Vector2(0.52, 0.07), Vector2(0.49, 0.1), Vector2(0.45, 0.13), Vector2(0.44, 0.16), Vector2(0.44, 0.92), Vector2(0.46, 0.95), Vector2(0.5, 0.98),
				Vector2(0.55, 1.01), Vector2(0.55, 1.13), Vector2(0.53, 1.14), Vector2(0.0, 1.14)], MERMER, 4)
			for i in 4:
				var o := Transform3D(Basis(Vector3.UP, i * PI * 0.5), Vector3.ZERO)
				t.levha(o * _yer(Vector3(0, 0, 0.436)), PackedVector2Array([Vector2(-0.33, 0.55), Vector2(0.33, 0.55), Vector2(0.33, 1.15), Vector2(-0.33, 1.15)]), 0.0, 0.012, MERMER.darkened(0.16))
				t.levha(o * _yer(Vector3(0, 0.88, 0.446)), hac(0.19, 0.22, 0.17, 0.022, 0.045), 0.0, 0.02, MERMER.lightened(0.08))
			t.kur(h)
		"sarnic_agzi":
			for sx: float in [-0.35, 0.35]:
				for sz: float in [-0.35, 0.35]:
					t.blok(Vector3(sx, 0, sz), Vector3(0.69, 0.2, 0.69), TAS_K if sx * sz > 0.0 else TAS)
			t.torna(_yer(Vector3(0, 0.2, 0)), [Vector2(0.58, 0.0), Vector2(0.58, 0.06), Vector2(0.53, 0.09), Vector2(0.5, 0.13), Vector2(0.47, 0.5), Vector2(0.5, 0.56), Vector2(0.56, 0.6), Vector2(0.57, 0.69), Vector2(0.55, 0.72),
				Vector2(0.41, 0.72), Vector2(0.39, 0.69), Vector2(0.38, 0.3)], MERMER, 28)
			t.torna(_yer(Vector3(0, 0.5, 0)), [Vector2(0.385, 0.0), Vector2(0.0, 0.0)], Color("15140f"), 28)
			for a: float in [0.5, 1.9, 3.3, 4.4]:      # ip yivleri: bileziğin iç kenarında
				t.levha(Transform3D(Basis(Vector3.UP, a), Vector3(sin(a) * 0.4, 0.9, cos(a) * 0.4)), PackedVector2Array([Vector2(-0.018, -0.12), Vector2(0.018, -0.12), Vector2(0.018, 0.025), Vector2(-0.018, 0.025)]), -0.02, 0.05, MERMER.darkened(0.45))
			t.kur(h)
		"degirmen_tasi":
			t.torna(_yer(Vector3.ZERO), [Vector2(0.6, 0.0), Vector2(0.61, 0.03), Vector2(0.605, 0.18), Vector2(0.58, 0.22), Vector2(0.0, 0.23)], TAS_K, 30)
			t.torna(_yer(Vector3(0, 0.235, 0)), [Vector2(0.55, 0.0), Vector2(0.575, 0.02), Vector2(0.565, 0.16), Vector2(0.53, 0.2), Vector2(0.2, 0.215), Vector2(0.14, 0.2), Vector2(0.11, 0.12)], TAS, 30)
			t.torna(_yer(Vector3(0, 0.36, 0)), [Vector2(0.115, 0.0), Vector2(0.0, 0.0)], Color("2a2620"), 20)
			t.kur(h)
			M.direkler(h, [[Vector3(0, 0.3, 0), Vector3(0, 0.56, 0), 0.035], [Vector3(-0.12, 0.5, 0), Vector3(0.62, 0.53, 0), 0.03], [Vector3(0.45, 0.42, 0), Vector3(0.45, 0.72, 0.01), 0.022]], AGAC, 17)
		"tas_kemer":
			_kemer(h, t)
		"sokak_basamagi":
			for i in 4:
				var z0 := -1.2 + i * 0.6
				var x := -0.8
				var k := 0
				while x < 0.78:
					var bo := 0.4 + 0.25 * float(posmod(hash(Vector2i(i, k + 3)), 5)) / 4.0
					if 0.8 - x - bo < 0.3:
						bo = 0.8 - x
					t.blok(Vector3(x + bo * 0.5, 0, z0 + 0.3), Vector3(bo - 0.01, 0.3 * (i + 1) - 0.15, 0.6), TAS_K)
					t.blok(Vector3(x + bo * 0.5, 0.3 * (i + 1) - 0.15, z0 + 0.28), Vector3(bo - 0.008, 0.15, 0.64), TAS.lightened(0.05))
					x += bo
					k += 1
			t.kur(h)
		"mermer_parca":
			var rn := RandomNumberGenerator.new()
			rn.seed = 11
			for i in 11:
				var b := Vector3(rn.randf_range(0.2, 0.55), rn.randf_range(0.08, 0.2), rn.randf_range(0.18, 0.4))
				t.blok(Vector3(rn.randf_range(-0.75, 0.75), -0.03, rn.randf_range(-0.6, 0.6)), b, MERMER.darkened(rn.randf() * 0.22), rn.randf() * 180.0, Vector3(rn.randf_range(-9, 9), 0, rn.randf_range(-9, 9)), i % 3 == 0)
			t.torna(_yer(Vector3(0.1, 0.24, 0.2), Vector3(82, 35, 0)), [Vector2(0.0, 0.0), Vector2(0.2, 0.0), Vector2(0.21, 0.03), Vector2(0.21, 0.45), Vector2(0.12, 0.52), Vector2(0.0, 0.49)], MERMER, 64, 16)
			t.kur(h)
		"kirec_ocagi":
			_kirec(h, t)
		"ayin_bayragi":
			M.direkler(h, [[Vector3(0, -0.05, 0), Vector3(0, 2.92, 0), 0.026], [Vector3(0, 2.7, -0.46), Vector3(0, 2.7, 0.46), 0.018]], AGAC.darkened(0.25), 21)
			var o := OFIS.new()
			o.torna(_yer(Vector3(0, 2.9, 0)), [[0.03, 0.0], [0.045, 0.03], [0.03, 0.06], [0.0, 0.07]], PIRINC, 14, "parlak")
			o.kutu(_yer(Vector3(0, 3.06, 0)), Vector3(0.022, 0.22, 0.026), 0.006, PIRINC, "parlak")
			o.kutu(_yer(Vector3(0, 3.08, 0)), Vector3(0.022, 0.026, 0.16), 0.006, PIRINC, "parlak")
			for s: float in [-1.0, 1.0]:
				o.torna(_yer(Vector3(0, 2.7, s * 0.46), Vector3(s * 90.0, 0, 0)), [[0.026, 0.0], [0.03, 0.02], [0.0, 0.05]], PIRINC, 12, "parlak")
			for i in 9:      # saçak püskülleri
				var z := -0.36 + i * 0.09
				o.torna(_yer(Vector3(0.03 * sin(z * 8.0), 1.27, z)), [[0.0, 0.0], [0.017, 0.0], [0.011, 0.07], [0.006, 0.1]], PIRINC.darkened(0.15), 7)
			o.kur(h)
			_yuzey(h, func(u: float, v: float) -> Vector3:
				var z := (u - 0.5) * 0.8
				return Vector3(0.03 * sin(z * 8.0) * v + 0.012 * sin(z * 21.0 + 1.0) * v, 2.68 - v * 1.32 - 0.012 * absf(sin(u * PI * 4.0)) * (1.0 - v), z), 20, 10, Vector2.ONE, sancak_doku(), "Sancak_Yuzu")
		"korkuluk":
			_korkuluk(h)
		"balik_kurutma":
			var d: Array = []
			for sx: float in [-1.0, 1.0]:
				for sz: float in [-0.28, 0.28]:
					d.append([Vector3(sx, -0.06, sz), Vector3(sx + 0.02 * sz, 1.97, -sz * 0.12), 0.034])
				d.append([Vector3(sx, 0.55, -0.24), Vector3(sx, 0.55, 0.24), 0.022])
			for y: float in [1.84, 1.18]:
				d.append([Vector3(-1.16, y, 0), Vector3(1.16, y + 0.02, 0), 0.026])
			var n := Node3D.new()
			n.rotation.x = -PI * 0.5      # balık boyu (z) dikey durur, kuyruğundan asılı
			h.add_child(n)
			var b = M.Boya.new()
			for i in 14:
				var ust := i < 7
				var x := -0.84 + (i % 7) * 0.28
				var yy := (1.84 if ust else 1.18) - 0.31
				M.balik(b, Vector3(x, -0.03, yy), PI if i % 3 else 0.12 + PI, 1.25 + 0.18 * float(posmod(i * 5, 4)))
				d.append([Vector3(x, yy + 0.18, 0.0), Vector3(x, yy + 0.34, 0.0), 0.004, 0.0, Color("b39a68")])
			b.kur(n, "Balik")
			M.direkler(h, d, AGAC, 88)
		"terazi":
			var o := OFIS.new()
			o.torna(_yer(Vector3.ZERO), [[0.11, 0.0], [0.11, 0.012], [0.09, 0.024], [0.03, 0.04], [0.016, 0.07], [0.013, 0.4], [0.02, 0.42], [0.013, 0.44], [0.012, 0.86], [0.022, 0.88], [0.016, 0.93], [0.0, 0.96]], PIRINC, 18, "parlak")
			o.boru(Vector3(-0.29, 0.885, 0), Vector3(0.0, 0.905, 0), 0.009, PIRINC, "parlak", 8)
			o.boru(Vector3(0.29, 0.885, 0), Vector3(0.0, 0.905, 0), 0.009, PIRINC, "parlak", 8)
			for sx: float in [-0.28, 0.28]:
				var py := 0.56 if sx > 0.0 else 0.6
				for i in 3:
					var a := TAU * i / 3.0 + 0.4
					o.boru(Vector3(sx, 0.885, 0), Vector3(sx + cos(a) * 0.095, py + 0.022, sin(a) * 0.095), 0.0024, PIRINC.darkened(0.3), "parlak", 5)
				o.torna(_yer(Vector3(sx, py, 0)), [[0.0, 0.0], [0.05, 0.003], [0.085, 0.012], [0.102, 0.028], [0.098, 0.028], [0.08, 0.016], [0.0, 0.008]], PIRINC, 20, "parlak")
			o.torna(_yer(Vector3(0.28, 0.57, 0)), [[0.0, 0.0], [0.028, 0.0], [0.03, 0.03], [0.02, 0.042], [0.008, 0.046], [0.012, 0.06], [0.0, 0.066]], Color("4a4a4c"), 14, "parlak")
			o.kur(h)
		"su_birikintisi":
			_su(h)
		"tabela":
			M.direkler(h, [[Vector3(-0.5, -0.08, 0), Vector3(-0.49, 2.5, 0), 0.048], [Vector3(-0.56, 2.4, 0), Vector3(0.46, 2.42, 0), 0.032], [Vector3(-0.49, 2.05, 0), Vector3(-0.2, 2.39, 0), 0.022]], AGAC.darkened(0.15), 34)
			var l: Array = []
			for i in 2:
				l.append([M.kalas_xf(Vector3(0.78, 0.2, 0.035), Vector3(0.03, 1.96 + i * 0.205, 0)), TAHTA.darkened(0.06 * i)])
			for sx: float in [-0.27, 0.33]:
				for sz: float in [-0.026, 0.026]:
					l.append([M.kalas_xf(Vector3(0.05, 0.4, 0.018), Vector3(sx, 2.06, sz)), TAHTA.darkened(0.28)])
			M.kalaslar(h, l)
			var o := OFIS.new()
			for sx: float in [-0.27, 0.33]:
				o.boru(Vector3(sx, 2.25, 0), Vector3(sx, 2.41, 0), 0.006, Color("35322e"), "parlak", 6)
			o.kur(h)
			L.yazi(h, "ΑΡΤΟΣ", Vector3(0.03, 2.06, 0.021), 32, Color("2b1a0c"))
			L.yazi(h, "ΑΡΤΟΣ", Vector3(0.03, 2.06, -0.021), 32, Color("2b1a0c"), Vector3(0, 180, 0))
		"hasir":
			_yuzey(h, func(u: float, v: float) -> Vector3:
				var kv := pow(absf(u - 0.5) * 2.0, 14.0) * 0.02 * (1.0 + sin(v * 9.0))
				return Vector3((u - 0.5) * 1.62, 0.014 + 0.006 * sin(u * 13.0 + v * 4.0) + kv, (v - 0.5) * 1.16), 18, 10, Vector2(11, 8), hasir_doku(), "Hasir",
				func(_u: float, v: float) -> Color: return Color(0.72, 0.36, 0.3) if absf(v - 0.5) > 0.41 else Color.WHITE)
		"hasir_perde":
			M.direkler(h, [[Vector3(-0.9, -0.08, 0), Vector3(-0.9, 2.02, 0), 0.042], [Vector3(0.9, -0.08, 0), Vector3(0.91, 2.02, 0), 0.042], [Vector3(-1.02, 1.96, 0), Vector3(1.02, 1.97, 0), 0.03],
				[Vector3(-0.84, 0.32, 0.02), Vector3(0.84, 0.32, 0.02), 0.018]], AGAC.darkened(0.15), 51)
			_yuzey(h, func(u: float, v: float) -> Vector3:
				return Vector3((u - 0.5) * 1.68, 1.95 - v * 1.64, 0.02 + 0.02 * sin(u * 11.0) * v + 0.03 * sin(v * PI)), 14, 10, Vector2(11, 11), hasir_doku(), "Hasir_Perde",
				func(_u: float, v: float) -> Color: return Color(0.72, 0.38, 0.32) if v > 0.86 and v < 0.93 else Color.WHITE)
		_:
			return false
	return true


## Korint başlığı: çan gövde, iki sıra akantus yaprağı, köşe volütleri, içbükey kenarlı abaküs (taban xf'in y = 0'ı)
static func _baslik(t: Variant, xf: Transform3D) -> void:
	t.torna(xf, [Vector2(0.0, 0.0), Vector2(0.29, 0.0), Vector2(0.31, 0.02), Vector2(0.31, 0.05), Vector2(0.28, 0.07), Vector2(0.28, 0.3), Vector2(0.32, 0.45), Vector2(0.4, 0.56)], MERMER.darkened(0.2), 24)
	for sira in 2:
		for i in 8:
			var a := TAU * (i + 0.5 * sira) / 8.0
			var yb := 0.07 + 0.13 * sira
			var by := 0.25
			var o := xf * Transform3D(Basis(Vector3.UP, a), Vector3.ZERO)
			var on := [] as Array
			for k in 7:
				var u := k / 6.0
				var r := 0.29 + 0.02 * sira + 0.03 * u + 0.1 * pow(u, 4.0)
				var y := yb + by * sin(minf(u * 1.25, 1.12) * PI * 0.5) - 0.05 * pow(u, 6.0)
				var w := 0.108 * sqrt(maxf(1.0 - 0.93 * u * u * u, 0.0)) * (1.0 + 0.12 * sin(k * 3.1))
				on.append([r, y, w])
			for k in 6:
				var p: Array = on[k]
				var q: Array = on[k + 1]
				for s: float in [-1.0, 1.0]:
					var a0 := Vector3(0, p[1], p[0] + 0.018)
					var a1 := Vector3(s * p[2], p[1], p[0] - 0.012)
					var b0 := Vector3(0, q[1], q[0] + 0.018)
					var b1 := Vector3(s * q[2], q[1], q[0] - 0.012)
					var nn := (o.basis * Vector3(s * 0.32, -0.25 if k > 3 else 0.12, 1.0)).normalized()
					var c := MERMER.darkened(0.08 * (1.0 - k / 6.0) + (0.06 if s > 0.0 else 0.0))
					t._uc(o * a0, o * a1, o * b1, nn, c)
					t._uc(o * a0, o * b1, o * b0, nn, c)
					t._uc(o * (a0 - Vector3(0, 0, 0.012)), o * a1, o * b1, -nn, c.darkened(0.3))
					t._uc(o * (a0 - Vector3(0, 0, 0.012)), o * b1, o * (b0 - Vector3(0, 0, 0.012)), -nn, c.darkened(0.3))
	for i in 4:
		var o := xf * Transform3D(Basis(Vector3.UP, PI * 0.25 + i * PI * 0.5), Vector3.ZERO)
		for s: float in [-1.0, 1.0]:
			t.torna(o * _yer(Vector3(s * 0.045, 0.52, 0.48), Vector3(0, 0, -s * 90.0)), [Vector2(0.075, 0.0), Vector2(0.08, 0.02), Vector2(0.06, 0.035), Vector2(0.05, 0.022), Vector2(0.025, 0.026), Vector2(0.0, 0.045)], MERMER, 14)
	var ab := PackedVector2Array()
	for i in 4:
		var a := i * PI * 0.5
		for k in 7:
			var u := (k - 3) / 3.0 * 0.92
			ab.append(Vector2(u * 0.5, 0.42 + 0.08 * u * u).rotated(-a))
	t.levha(xf * Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3.ZERO), ab, 0.58, 0.67, MERMER.lightened(0.05))


static func _kemer(h: Node3D, t: Variant) -> void:
	# ayaklar: taş sıraları; kemer taşları yarıçap 0,7'den dışa; arası örgü, üstü iki sıra taş ve saçak
	for s: float in [-1.0, 1.0]:
		for j in 5:
			var bol := 2 if j % 2 == 0 else 1
			for q in bol:
				t.blok(Vector3(s * 1.1 + (0.0 if bol == 1 else (q - 0.5) * 0.4), j * 0.32, 0), Vector3(0.8 / bol - 0.01, 0.31, 1.0), TAS if (j + q) % 2 else TAS_K)
		t.blok(Vector3(s * 1.09, 1.6, 0), Vector3(0.86, 0.09, 1.08), MERMER)
		var ic := PackedVector2Array([Vector2(1.5, 1.68), Vector2(1.5, 2.36), Vector2(0.0, 2.36)])
		for i in 9:
			var a := PI * 0.5 * (1.0 - i / 8.0)
			ic.append(Vector2(cos(a) * 0.93, 1.69 + sin(a) * 0.62))
		if s < 0.0:
			for i in ic.size():
				ic[i].x = -ic[i].x
		t.levha(Transform3D.IDENTITY, ic, -0.47, 0.47, TAS_K)
	for i in 11:
		var a := PI * (i + 0.5) / 11.0
		var o := Vector3(cos(a) * 0.84, 1.69 + sin(a) * 0.74, 0)
		t.blok(o - Vector3(0, 0.14, 0), Vector3(0.23, 0.28, 1.03), (TUGLA if i % 2 else MERMER.darkened(0.08)), 0.0, Vector3(0, 0, rad_to_deg(a) - 90.0))
	for j in 2:
		var x := -1.5
		var k := 0
		while x < 1.48:
			var bo := 0.5 + 0.2 * float(posmod(hash(Vector2i(j + 9, k)), 5)) / 4.0
			if 1.5 - x - bo < 0.35:
				bo = 1.5 - x
			t.blok(Vector3(x + bo * 0.5, 2.36 + j * 0.3, 0), Vector3(bo - 0.012, 0.29, 1.0), TAS if (j + k) % 2 else TAS_K)
			x += bo
			k += 1
	for i in 4:
		t.blok(Vector3(-1.16 + i * 0.775, 2.95, 0), Vector3(0.77, 0.12, 1.12), MERMER.darkened(0.06))
	t.kur(h)


static func _kirec(h: Node3D, t: Variant) -> void:
	# moloz taş örgülü ocak gövdesi, önde kemerli ateş ağzı, ağzında kor isi; üstünde yanmış kireç taşı yığını
	var rn := RandomNumberGenerator.new()
	rn.seed = 5
	for j in 4:
		for yuz in 4:
			var b := Basis(Vector3.UP, yuz * PI * 0.5)
			var x := -1.1
			while x < 1.05:
				var bo := rn.randf_range(0.28, 0.5)
				if 1.1 - x - bo < 0.2:
					bo = 1.1 - x
				var p := b * Vector3(x + bo * 0.5, 0, 0.93 - j * 0.02) + Vector3(0, j * 0.25, 0)
				var agiz := yuz == 0 and absf(x + bo * 0.5) < 0.42 and j < 2
				if not agiz:
					var isli := clampf(1.0 - Vector2(x + bo * 0.5, j * 0.25 - 0.5).length() * 1.1, 0.0, 1.0) if yuz == 0 else 0.0
					t.blok(p, Vector3(bo - 0.01, 0.255, 0.34), TAS.lightened(0.1).darkened(isli * 0.6), rad_to_deg(yuz * PI * 0.5) + rn.randf_range(-3, 3), Vector3.ZERO, rn.randf() < 0.55)
				x += bo
	t.blok(Vector3(0, 0, 0.62), Vector3(1.0, 0.56, 0.2), Color("15110d"))
	for i in 7:
		var a := PI * (i + 0.5) / 7.0
		t.blok(Vector3(cos(a) * 0.4, 0.26 + sin(a) * 0.32, 1.0), Vector3(0.19, 0.16, 0.36), TUGLA.darkened(0.35), 0.0, Vector3(0, 0, rad_to_deg(a) - 90.0))
	t.torna(_yer(Vector3(0, 0.9, 0)), [Vector2(1.0, 0.0), Vector2(0.75, 0.16), Vector2(0.4, 0.42), Vector2(0.12, 0.56), Vector2(0.0, 0.58)], Color("cfc6b2"), 15)
	for i in 46:
		var r := sqrt(rn.randf()) * 0.92
		var a := rn.randf() * TAU
		var b := rn.randf_range(0.12, 0.26)
		t.blok(Vector3(cos(a) * r, 0.88 + (1.0 - r) * 0.55, sin(a) * r), Vector3(b * 1.2, b * 0.8, b), Color("ddd6c4").darkened(rn.randf() * 0.18), rn.randf() * 360.0, Vector3(rn.randf_range(-20, 20), 0, rn.randf_range(-20, 20)), false)
	for i in 3:      # ağzın önündeki basamak taşları
		t.blok(Vector3(-0.31 + i * 0.31, -0.02, 1.47 + 0.03 * (i % 2)), Vector3(0.3, 0.3, 0.58), TAS_K)
	t.torna(_yer(Vector3(-1.3, -0.02, 1.3)), [Vector2(0.44, 0.0), Vector2(0.3, 0.1), Vector2(0.12, 0.2), Vector2(0.0, 0.23)], Color("ddd6c6"), 13)
	for i in 9:
		var a := i * 2.4
		t.blok(Vector3(-1.3 + cos(a) * 0.36, -0.02, 1.3 + sin(a) * 0.34), Vector3(0.14, 0.09, 0.12), Color("d6cfbd"), i * 50.0, Vector3.ZERO, false)
	t.kur(h)


static func _ikon_sehpasi(h: Node3D, t: Variant) -> void:
	# ziyaret sehpası: torna ayaklı ahşap rahle, eğik tablası, üstünde sırma şeritli örtü, ikona ve iki mum
	var o := OFIS.new()
	var K := Color("5a3a24")
	for sx: float in [-0.5, 0.5]:
		for sz: float in [-0.36, 0.36]:
			o.torna(_yer(Vector3(sx, 0, sz)), [[0.0, 0.0], [0.035, 0.0], [0.045, 0.04], [0.028, 0.08], [0.024, 0.22], [0.042, 0.3], [0.042, 0.36], [0.024, 0.42], [0.03, 0.58], [0.04, 0.62], [0.04, 0.72]], K, 14)
		o.kutu(_yer(Vector3(sx, 0.14, 0)), Vector3(0.045, 0.06, 0.72), 0.01, K)
	o.kutu(_yer(Vector3(0, 0.14, 0)), Vector3(1.0, 0.05, 0.045), 0.01, K)
	for sz: float in [-0.38, 0.38]:
		o.kutu(_yer(Vector3(0, 0.67, sz)), Vector3(1.06, 0.1, 0.035), 0.01, K)
	for sx: float in [-0.52, 0.52]:
		o.kutu(_yer(Vector3(sx, 0.67, 0)), Vector3(0.035, 0.1, 0.78), 0.01, K)
	o.kutu(_yer(Vector3(0, 0.735, 0)), Vector3(1.14, 0.035, 0.88), 0.012, K.lightened(0.08))
	var pano := _yer(Vector3(0, 0.99, -0.02), Vector3(-14, 0, 0))
	o.kutu(pano, Vector3(0.46, 0.6, 0.035), 0.008, Color("4a2e1c"))
	for s: float in [-1.0, 1.0]:
		o.kutu(pano * _yer(Vector3(s * 0.215, 0, 0.02)), Vector3(0.036, 0.6, 0.02), 0.006, PIRINC, "parlak")
		o.kutu(pano * _yer(Vector3(0, s * 0.282, 0.02)), Vector3(0.46, 0.036, 0.02), 0.006, PIRINC, "parlak")
		# pirinç şamdan ve mum
		var p := Vector3(s * 0.4, 0.752, 0.18)
		o.torna(_yer(p), [[0.0, 0.0], [0.06, 0.0], [0.055, 0.015], [0.016, 0.03], [0.013, 0.12], [0.026, 0.14], [0.03, 0.155], [0.0, 0.155]], PIRINC, 16, "parlak")
		o.torna(_yer(p + Vector3(0, 0.155, 0)), [[0.012, 0.0], [0.0115, 0.13 + 0.03 * s], [0.0, 0.135 + 0.03 * s]], Color("e2d3a6"), 10)
	# dayama ayağı
	o.kutu(_yer(Vector3(0, 0.9, -0.17), Vector3(24, 0, 0)), Vector3(0.06, 0.36, 0.02), 0.006, K)
	o.kur(h)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.4, 0.53)
	q.mesh = qm
	var m := StandardMaterial3D.new()
	m.albedo_texture = IconArt.hodegetria()
	m.roughness = 0.5
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	q.material_override = m
	q.transform = pano * _yer(Vector3(0, 0, 0.0185))
	h.add_child(q)
	# örtü: tabladan öne sarkan erguvani bez
	_yuzey(h, func(u: float, v: float) -> Vector3:
		var x := (u - 0.5) * 0.62
		var s := v * 1.2
		if s < 0.72:
			return Vector3(x, 0.757, -0.28 + s)
		return Vector3(x + 0.008 * sin(s * 9.0), 0.757 - (s - 0.72), 0.447 + 0.012 * sin(x * 24.0) * (s - 0.72) * 2.0), 16, 20, Vector2.ONE, sancak_doku(), "Sehpa_Ortusu")


static func _korkuluk(h: Node3D) -> void:
	M.direkler(h, [[Vector3(0, -0.1, 0), Vector3(0.02, 1.72, 0), 0.03], [Vector3(-0.62, 1.4, 0), Vector3(0.62, 1.43, 0), 0.022]], AGAC, 62)
	CAMASIR.asili(h, Vector3(0, 1.47, 0.03), 0.98, 0.92, Color("8a7a5a"), 0)
	CAMASIR.asili(h, Vector3(0.02, 1.45, -0.035), 0.9, 0.84, Color("7d6c4e"), 0, 180.0)
	var b = M.Boya.new()
	b.torna(_yer(Vector3(0, 1.5, 0.01)), [Vector2(0.0, 0.0), Vector2(0.06, 0.0), Vector2(0.05, 0.05), Vector2(0.1, 0.09), Vector2(0.135, 0.17), Vector2(0.13, 0.26), Vector2(0.08, 0.32), Vector2(0.0, 0.335)],
		func(y: float, a: float, g: float) -> Color:
			var c := Color("a48d62").darkened(0.12 * absf(g) + (0.35 if y > 0.27 and y < 0.31 else 0.0))
			# yüzü: kömürle çizilmiş iki göz ve ağız (+z)
			var on := sin(a)
			var yan := cos(a)
			if on > 0.6 and y > 0.62 and y < 0.8 and absf(absf(yan) - 0.34) < 0.16:
				return Color("2c241c")
			return c, 26, 0.07)
	b.torna(_yer(Vector3(0, 1.755, 0.01), Vector3(5, 0, -7)), [Vector2(0.27, 0.0), Vector2(0.24, 0.012), Vector2(0.13, 0.03), Vector2(0.115, 0.1), Vector2(0.06, 0.17), Vector2(0.0, 0.18)],
		func(_y: float, a: float, g: float) -> Color: return Color("b99a58").darkened(0.2 * absf(sin(a * 19.0)) + 0.15 * absf(g)), 40, 0.06)
	b.kur(h, "Korkuluk_Bas")
	var d: Array = []
	for i in 22:      # yenlerden ve yakadan taşan saman
		var s := -1.0 if i % 2 else 1.0
		var p := Vector3(s * 0.53, 1.38 + 0.012 * (i % 5), 0.012 * (i % 4) - 0.02)
		d.append([p, p + Vector3(s * (0.09 + 0.02 * (i % 4)), -0.05 + 0.02 * (i % 6), 0.05 * sin(i * 2.3)), 0.0045, 0.0, Color("bfa25e").darkened(0.05 * (i % 4))])
	M.direkler(h, d, Color("bfa25e"), 63)


static func _su(h: Node3D) -> void:
	if not _dokular.has("su"):
		var sh := Shader.new()
		sh.code = """shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_back, specular_schlick_ggx;
uniform sampler2D gurultu : hint_default_white, filter_linear_mipmap, repeat_enable;
varying vec3 wp;
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 g = texture(gurultu, wp.xz / 3.1).rg;
	vec2 g2 = texture(gurultu, wp.xz / 1.1 + 0.4).rg;
	float r = length(UV * 2.0 - 1.0) + (g.x - 0.5) * 0.9 + (g2.y - 0.5) * 0.3;
	float su = 1.0 - smoothstep(0.6, 0.65, r);
	float islak = 1.0 - smoothstep(0.64, 0.92, r);
	vec2 d = (g2 - 0.5) * 0.05 * su;
	NORMAL = normalize(NORMAL + (VIEW_MATRIX * vec4(d.x, 0.0, d.y, 0.0)).xyz);
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(vec3(0.07, 0.055, 0.045), mix(vec3(0.08, 0.075, 0.07), vec3(0.36, 0.42, 0.5), f), su);
	ROUGHNESS = mix(0.7, 0.05, su);
	SPECULAR = mix(0.2, 0.8, su);
	ALPHA = max(su * 0.84, islak * 0.38);
}
"""
		var m := ShaderMaterial.new()
		m.shader = sh
		m.set_shader_parameter("gurultu", load("res://assets/textures/zemin_gurultu.png"))
		_dokular["su"] = m
	var d := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(2.3, 1.7)
	d.mesh = pm
	d.material_override = _dokular["su"]
	d.position.y = 0.02
	d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(d)
