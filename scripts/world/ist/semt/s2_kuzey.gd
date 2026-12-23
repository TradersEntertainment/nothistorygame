extends RefCounted
## S2 kuzey yaka yardımcısı (y3): Kasımpaşa, kızak yolu, Hasköy, Eyüp, Pera bağları, Haliç ucu betiklerinin ortak işleri.
##   const Kz := preload("res://scripts/world/ist/semt/s2_kuzey.gd")
##   var d := Kz.diz(SEMT, 7)                 Diz; konumlar KAYDIRMASIZ v2 metresi (bölüm dünyayı kaydırmışsa IstGeo.OX/OZ kendiliğinden eklenir)
##   Kz.karsi_temizle(ebeveyn, [[x, z, r], …])   kutu evleri ve basit ağaçları dairenin içinden kaldırır (dunya.gd kusak_maskele yolu)
##   Kz.boya(ebeveyn, "Çamur", Rect2, func(x, z) -> [Color, 0–1])   araziye boya: arazi üçgenleriyle eş düzlemli örtü, aynı zemin malzemesi
##   Kz.ayir(parca, AABB)                     çoklu kit parçasından tek eşya (fıçı, denk, sepet): aynı köşe, aynı doku; yeni dosya yok
##   Kz.yay(ebeveyn, ad, [yakın ağ, uzak ağ], [Transform3D], {uz, uz2})   hücreli MultiMesh
##   Kz.gemi / Kz.cadir                       oyunun kendi kadırgası ve çadırı (F1), karada

const Diz := preload("res://scripts/world/ist/semt/s2_diz.gd")
const Kur := preload("res://scripts/world/ist/semt/semt_kur.gd")
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
const GM := preload("res://scripts/world/ist/gemiler_mesh.gd")
const CADIR := preload("res://scripts/world/ist/ordugah_cadir.gd")
const CK := preload("res://scripts/world/ist/canli_kit.gd")

## galata_yuk_a / _b içindeki ayrı eşyaların kutuları (ölçüldü: bağlı bileşen dökümü)
const ESYA := {
	"fici_buyuk": ["galata_yuk_a", AABB(Vector3(-1.09, -0.01, 0.28), Vector3(0.69, 0.89, 0.69))],
	"fici": ["galata_yuk_a", AABB(Vector3(-1.75, -0.01, 0.25), Vector3(0.60, 0.69, 0.60))],
	"fici_yatik": ["galata_yuk_a", AABB(Vector3(-1.60, -0.05, -1.07), Vector3(0.57, 0.83, 1.16))],
	"halat": ["galata_yuk_a", AABB(Vector3(-0.30, -0.01, 0.40), Vector3(0.62, 0.25, 0.64))],
	"mezar": ["galata_mezarlik", AABB(Vector3(-9.12, -0.12, -7.15), Vector3(0.66, 1.2, 0.32))],
	"mezar_b": ["galata_mezarlik", AABB(Vector3(-1.30, -0.12, -3.38), Vector3(0.64, 1.18, 0.32))],
	"denk": ["galata_yuk_a", AABB(Vector3(0.28, -0.01, 0.10), Vector3(0.94, 0.56, 0.80))],
}
static var _ayrik := {}


static func kay() -> Vector3:
	return Vector3(IstGeo.OX, 0, IstGeo.OZ)


static func h(x: float, z: float) -> float:
	return IstGeo.h(x + IstGeo.OX, z + IstGeo.OZ)


static func su(x: float, z: float) -> bool:
	return IstGeo.su(x + IstGeo.OX, z + IstGeo.OZ)


static func diz(ad: String, tohum := 1) -> RefCounted:
	var d: RefCounted = Diz.new(ad, tohum)
	d.eski = true                                   # bitir() tabanı uygular
	d.taban = Transform3D(Basis.IDENTITY, kay())
	d.zemin = func(x: float, z: float) -> float: return h(x, z)
	return d


static func dunya(n: Node) -> Node:
	while n != null and not n is IstDunya:
		n = n.get_parent()
	return n


# ---------------------------------------------------------------- eski çizim

## daire: [x, z, r] ya da [x, z, r, ["ev", …]] (yalnız o türler: agac, servi, ev, ot, cali, kutuk)
static func karsi_temizle(ebeveyn: Node, daire: Array) -> int:
	var w := dunya(ebeveyn)
	if w == null:
		return 0
	var n := 0
	for c in w.get_children():
		if not (c is MultiMeshInstance3D) or not String(c.name).begins_with("Karsi_"):
			continue
		var kutu := String(c.name).get_slice("_", 2) + "_" + String(c.name).get_slice("_", 3)
		var ok := Vector2(float(kutu.get_slice("_", 0)) + 0.5, float(kutu.get_slice("_", 1)) + 0.5) * IstDunya.KARSI_OBEK
		if not daire.any(func(q: Array) -> bool: return absf(q[0] + IstGeo.OX - ok.x) < q[2] + 820.0 and absf(q[1] + IstGeo.OZ - ok.y) < q[2] + 820.0):
			continue
		var mm := (c as MultiMeshInstance3D).multimesh
		var tur := String(c.name).get_slice("_", 1)
		for k in mm.instance_count:
			var xf := mm.get_instance_transform(k)
			for q: Array in daire:
				if (q.size() < 4 or tur in q[3]) and Vector2(xf.origin.x - IstGeo.OX - q[0], xf.origin.z - IstGeo.OZ - q[1]).length() < q[2] and xf.origin.y > -40.0:
					mm.set_instance_transform(k, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), xf.origin - Vector3(0, 50, 0)))
					n += 1
					break
	return n


# ---------------------------------------------------------------- zemin boyası

## alan içinde arazi ağının (yakın düzey, 6 m hücre) üçgenlerini 1,5 m'ye böler; köşe rengi arazinin kendi rengi, boya işlevinin
## verdiği ağırlıkla karışır. Ağırlığı sıfır olan üçgen çizilmez: örtünün kenarı arazinin rengindedir, dikiş görünmez.
## renk: func(x, z) -> [Color, ağırlık 0–1] (kaydırmasız metre) · o: bol (6 m hücre başına bölme, 4) · y (örtü payı 0,05) · ciplak 0–1
static func boya(ebeveyn: Node3D, ad: String, alan: Rect2, renk: Callable, o := {}) -> void:
	var w: Object = dunya(ebeveyn)
	if w == null:
		return
	var c: float = IstDunya.LOD_CELL[0]
	var bol := int(o.get("bol", 4))
	var s := c / bol
	var x0: float = IstDunya.CX0 + floorf((alan.position.x + IstGeo.OX - IstDunya.CX0) / c) * c
	var z0: float = IstDunya.CZ0 + floorf((alan.position.y + IstGeo.OZ - IstDunya.CZ0) / c) * c
	var nx := ceili(alan.size.x / c) + 1
	var nz := ceili(alan.size.y / c) + 1
	var pay := float(o.get("y", 0.05))
	var cip := float(o.get("ciplak", 0.6))
	var W := nx * bol + 1
	var H := nz * bol + 1
	var kh := PackedFloat32Array()
	kh.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			kh[j * (nx + 1) + i] = IstGeo.h(x0 + i * c, z0 + j * c)
	var ag := PackedFloat32Array()
	ag.resize(W * H)
	var cr := PackedColorArray()
	cr.resize(W * H)
	for j in H:
		for i in W:
			var q: Array = renk.call(x0 + i * s - IstGeo.OX, z0 + j * s - IstGeo.OZ)
			ag[j * W + i] = clampf(q[1], 0.0, 1.0)
			cr[j * W + i] = q[0]
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var cl := PackedColorArray()
	var ix := PackedInt32Array()
	var no := {}
	var kose := func(i: int, j: int) -> int:
		var k := j * W + i
		if no.has(k):
			return no[k]
		var a := mini(i / bol, nx - 1)
		var b := mini(j / bol, nz - 1)
		var u := float(i - a * bol) / bol
		var t := float(j - b * bol) / bol
		var h00 := kh[b * (nx + 1) + a]
		var h10 := kh[b * (nx + 1) + a + 1]
		var h01 := kh[(b + 1) * (nx + 1) + a]
		var h11 := kh[(b + 1) * (nx + 1) + a + 1]
		var y := h00 + (h10 - h00) * u + (h01 - h00) * t if u + t <= 1.0 else h11 + (h01 - h11) * (1.0 - u) + (h10 - h11) * (1.0 - t)
		var x := x0 + i * s
		var z := z0 + j * s
		var g := Vector3(h00 - h10, c, h00 - h01) if u + t <= 1.0 else Vector3(h01 - h11, c, h10 - h11)
		no[k] = v.size()
		v.append(Vector3(x, y + pay, z))
		nr.append(g.normalized())
		var taban: Color = w._renk(x, z, y, 1.0 - g.normalized().y)
		var son := taban.lerp(cr[k], ag[k])
		son.a = lerpf(taban.a, 1.0 - cip, ag[k])
		cl.append(son)
		return no[k]
	for j in H - 1:
		for i in W - 1:
			var a := j * W + i
			if ag[a] + ag[a + 1] + ag[a + W] + ag[a + W + 1] <= 0.004:
				continue
			var p00: int = kose.call(i, j)
			var p10: int = kose.call(i + 1, j)
			var p01: int = kose.call(i, j + 1)
			var p11: int = kose.call(i + 1, j + 1)
			for k: int in [p00, p10, p01, p10, p11, p01]:
				ix.append(k)
	if ix.is_empty():
		return
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = cl
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = m
	mi.material_override = w._zemin_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_isaret(mi)
	ebeveyn.add_child(mi)


## Çizgiye uzaklığın yumuşak ağırlığı: yarı en içinde 1, kenar metre içinde 0'a iner
static func serit(x: float, z: float, P: PackedVector2Array, yari: float, kenar: float) -> float:
	var d := INF
	var p := Vector2(x, z)
	for i in P.size() - 1:
		d = minf(d, Geometry2D.get_closest_point_to_segment(p, P[i], P[i + 1]).distance_to(p))
	return 1.0 - smoothstep(yari, yari + kenar, d)


static func leke(x: float, z: float, c: Vector2, r: Vector2, don := 0.0) -> float:
	var q := (Vector2(x, z) - c).rotated(deg_to_rad(don)) / r
	return 1.0 - smoothstep(0.55, 1.0, q.length())


static var _gur: FastNoiseLite
static func gur(x: float, z: float, boy := 9.0) -> float:          # −1…1
	if _gur == null:
		_gur = FastNoiseLite.new()
		_gur.seed = 1453
		_gur.frequency = 1.0
		_gur.fractal_octaves = 3
	return clampf(_gur.get_noise_2d(x / boy, z / boy) * 1.8, -1.0, 1.0)


# ---------------------------------------------------------------- tek eşya, serpme ağlar

static func ayir(ad: String, k := 0) -> ArrayMesh:
	var a := "%s|%d" % [ad, k]
	if _ayrik.has(a):
		return _ayrik[a]
	var e: Array = ESYA[ad]
	var o := kes(e[0], e[1], k)
	if o == null and k > 0:
		o = ayir(ad, 0)
	_ayrik[a] = o
	return o


## Parçanın, bütün köşeleri kutuda kalan üçgenleri; kök kutunun tabanının ortasına iner
static func kes(parca: String, kutu: AABB, k := 0) -> ArrayMesh:
	var kay_ := Vector3(kutu.get_center().x, 0.0, kutu.get_center().z)
	var g := kutu.grow(0.004)
	var src := Kit.ag(parca, k)
	var o := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var no := {}
		var yi := PackedInt32Array()
		var sec := PackedInt32Array()
		for t in ix.size() / 3:
			if not (g.has_point(v[ix[t * 3]]) and g.has_point(v[ix[t * 3 + 1]]) and g.has_point(v[ix[t * 3 + 2]])):
				continue
			for q in 3:
				var i := ix[t * 3 + q]
				if not no.has(i):
					no[i] = sec.size()
					sec.append(i)
				yi.append(no[i])
		if yi.is_empty():
			continue
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		for tur: int in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_COLOR]:
			if a[tur] == null:
				continue
			var y = a[tur].duplicate()
			y.resize(sec.size())
			for i in sec.size():
				y[i] = a[tur][sec[i]] - kay_ if tur == Mesh.ARRAY_VERTEX else a[tur][sec[i]]
			b[tur] = y
		if a[Mesh.ARRAY_TANGENT] != null:
			var tn := PackedFloat32Array()
			for i in sec:
				for q in 4:
					tn.append(a[Mesh.ARRAY_TANGENT][i * 4 + q])
			b[Mesh.ARRAY_TANGENT] = tn
		b[Mesh.ARRAY_INDEX] = yi
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		o.surface_set_material(o.get_surface_count() - 1, src.surface_get_material(s))
	return o if o.get_surface_count() > 0 else null


static func _isaret(n: Node) -> void:
	for a: String in ["no_walk", "no_bake", "birlik_yok"]:
		n.set_meta(a, true)


## L: kaydırmasız dünya konumları. o: uz (yakın ağın son uzaklığı, m) · uz2 (uzak ağın sonu, 0 = hep) · hucre · golge
static func yay(ebeveyn: Node3D, ad: String, aglar: Array, L: Array, o := {}) -> void:
	var hb := float(o.get("hucre", 48.0))
	var g := {}
	for x: Transform3D in L:
		var k := Vector2i(floori(x.origin.x / hb), floori(x.origin.z / hb))
		if not g.has(k):
			g[k] = []
		g[k].append(x)
	var r := RandomNumberGenerator.new()
	r.seed = hash(ad)
	var uz := float(o.get("uz", 40.0))
	for k in g:
		var c := Vector3.ZERO
		for x: Transform3D in g[k]:
			c += x.origin
		c /= g[k].size()
		var rr := 0.0
		for x: Transform3D in g[k]:
			rr = maxf(rr, c.distance_to(x.origin))
		var tonlar: Array = g[k].map(func(_x: Transform3D) -> float: return r.randf_range(0.2, 0.8))
		for i in aglar.size():
			if aglar[i] == null:
				continue
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.use_custom_data = true
			mm.mesh = aglar[i]
			mm.instance_count = g[k].size()
			for j in g[k].size():
				var x: Transform3D = g[k][j]
				mm.set_instance_transform(j, Transform3D(x.basis, x.origin - c))
				if o.get("p11", false):                          # P11: renk bez tonu × 0,5; özel veri rüzgâr evresi, kandil, şerit, yıpranma (semt_kur._mm)
					mm.set_instance_color(j, Color(0.5, 0.5, 0.5).lightened(float(tonlar[j]) * 0.12))
					mm.set_instance_custom_data(j, Color(tonlar[j], 1.0, 0.6, 0.15 + 0.3 * float(tonlar[j])))
					continue
				mm.set_instance_color(j, Color.WHITE)
				mm.set_instance_custom_data(j, Color(tonlar[j], 0, 0, 0))
			var mi := MultiMeshInstance3D.new()
			mi.name = ("%s_%d_%d" % [ad, i, ebeveyn.get_child_count()]).validate_node_name()
			mi.multimesh = mm
			mi.position = c if o.get("ham", false) else c + kay()          # ham: ebeveynin yereli (eski dünya)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if i == 0 and o.get("golge", true) else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if aglar.size() > 1:                              # üç ağ verilirse ikincisi uz1'e kadar
				var e1 := float(o.get("uz1", uz * 3.0)) + rr
				if i == 0:
					mi.visibility_range_end = uz + rr
				else:
					mi.visibility_range_begin = uz + rr if i == 1 else e1
					if i == 1 and aglar.size() > 2:
						mi.visibility_range_end = e1
			if i == aglar.size() - 1 and float(o.get("uz2", 0.0)) > 0.0:
				mi.visibility_range_end = float(o["uz2"]) + rr
			if o.has("mal"):
				mi.material_override = o["mal"]
			_isaret(mi)
			ebeveyn.add_child(mi)


## Hayvan: canlı kitinin (canli_kit.gd) durağan gövdesi. L: [[x, z, yön°], …]; opt: poz "dur" | "otla" | "yat", takim
static func hayvan(ebeveyn: Node3D, tur: String, L: Array, opt := {"poz": "dur"}) -> void:
	yay(ebeveyn, "hayvan_" + tur, [CK.mesh(tur, 0, opt), CK.mesh(tur, 1, opt)],
		L.map(func(q: Array) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(q[2])), Vector3(q[0], h(q[0], q[1]), q[1]))), {"uz": 35.0, "uz2": 500.0, "mal": CK.mat()})


## Dere: çizgi boyunca durgun su şeridi (denizin gölgelendiricisi, dalgasız); y: zeminin üstü
static func dere(ebeveyn: Node3D, P: PackedVector2Array, en: float, y := 0.07) -> void:
	var w: Object = dunya(ebeveyn)
	if w == null or w._water_mat == null:
		return
	var m := (w._water_mat as ShaderMaterial).duplicate() as ShaderMaterial
	for a: Array in [["wave_height", 0.0], ["ripple", 0.05], ["foam_width", 0.0], ["glint", 0.12], ["shallow_color", Color(0.17, 0.24, 0.17)], ["deep_color", Color(0.09, 0.14, 0.11)],
			["sky_tint", Color(0.42, 0.52, 0.55)]]:
		m.set_shader_parameter(a[0], a[1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var L := 0.0
	for i in P.size() - 1:
		L += P[i].distance_to(P[i + 1])
	var n := ceili(L / 2.5)
	var onceki := []
	for i in n + 1:
		var a := Diz.new("", 1)._nokta(Array(P), L * i / n)
		var b := Diz.new("", 1)._nokta(Array(P), minf(L * i / n + 0.5, L))
		var c := Diz.new("", 1)._nokta(Array(P), maxf(L * i / n - 0.5, 0.0))
		var t := (b - c).normalized()
		var e := en * 0.5 * (1.0 + 0.35 * gur(a.x, a.y, 14.0))
		var yy := h(a.x, a.y) + y
		var u := Vector3(a.x + t.y * e, yy, a.y - t.x * e) + kay()
		var v := Vector3(a.x - t.y * e, yy, a.y + t.x * e) + kay()
		if not onceki.is_empty():
			for q: Vector3 in [onceki[0], u, onceki[1], u, v, onceki[1]]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(q.x, q.z) * 0.1)
				st.add_vertex(q)
		onceki = [u, v]
	var mi := MeshInstance3D.new()
	mi.name = "Dere"
	mi.mesh = st.commit()
	mi.material_override = m
	m.set_shader_parameter("cull", 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_isaret(mi)
	ebeveyn.add_child(mi)


## Yatırılacak fıçının ağı: dik fıçının yere bakan kapağı köşe renginde karanlıktır (pişmiş dip gölgesi); yatınca simsiyah delik gibi
## duruyordu. Aynı ağ, gölge kanalı (r) açılmış.
static func fici_yat(k := 0) -> ArrayMesh:
	var ad := "fici_yat|%d" % k
	if _ayrik.has(ad):
		return _ayrik[ad]
	var src := ayir("fici_buyuk", k)
	var o := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		if Array(a[Mesh.ARRAY_VERTEX]).all(func(v: Vector3) -> bool: return v.y < 0.03):
			continue                                                  # temas gölgesi diski: fıçı yatınca kapağın önünde kara delik gibi durur
		if a[Mesh.ARRAY_COLOR] != null:
			var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
			for i in c.size():
				c[i].r = clampf(maxf(c[i].r, 0.66) + 0.04, 0.0, 0.92)
			a[Mesh.ARRAY_COLOR] = c
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		o.surface_set_material(o.get_surface_count() - 1, src.surface_get_material(s))
	_ayrik[ad] = o
	return o


## Yatık fıçı ("fici_yat" ağıyla kullanılır): eksen b'nin z'si, c gövdenin ekseni; çap ve boy metre
static func yatik(b: Basis, c: Vector3, cap := 0.72, boy := 0.92) -> Transform3D:
	var k := b * Basis(Vector3.RIGHT, PI * 0.5) * Basis.from_scale(Vector3(cap / 0.69, boy / 0.88, cap / 0.69))
	return Transform3D(k, c - k * Vector3(0, 0.44, 0))


## Fıçı dağı: taban boyu × sıra; üst üste yatık fıçılar (her kat bir eksik), eksen don'a dik. L: "fici_buyuk" örnekleri
static func fici_dagi(L: Array, x: float, z: float, don: float, en: int, kat: int, der: int, r: RandomNumberGenerator) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(don))
	for k in kat:
		for i in en - k:
			for j in der:
				if k == kat - 1 and r.randf() < 0.25:
					continue
				var p := b * Vector3((i - (en - k - 1) * 0.5) * 0.73, 0, (j - (der - 1) * 0.5) * 0.98 + r.randf_range(-0.03, 0.03))
				L.append(yatik(b * Basis(Vector3.BACK, r.randf() * TAU), Vector3(x + p.x, h(x + p.x, z + p.z) * 0.3 + h(x, z) * 0.7 + 0.35 + k * 0.63, z + p.z)))


# ---------------------------------------------------------------- oyunun kendi gemisi ve çadırı

## Karaya çekilmiş gemi: xf.origin.y zemin; tekne kızak kirişlerinin üstünde durur. L: [[tip, bayrak, x, z, yön°, yatma°], …]. Yakın 0, orta 1, uzak 2 ağı
static func gemi(ebeveyn: Node3D, L: Array, kati := false) -> void:
	var yer := {}
	for i in L.size():
		var g: Array = L[i]
		var p11: Array = {"kadirga": ["kadirga_0", 1.0], "kalyata": [["kadirga_1", 0.78], ["fusta_0", 1.0]][i % 2], "fusta": ["fusta_0", 0.82]}[g[0]]
		var ol := float(p11[1])
		var y := maxf(h(g[2], g[3]), 0.3) + 1.04 * ol + 0.34
		var b := Basis(Vector3.UP, deg_to_rad(g[4]))
		var boy := float(GM.TIPLER[g[0]]["L"])
		var on := h(g[2] + b.z.x * boy * 0.4, g[3] + b.z.z * boy * 0.4)
		var ar := h(g[2] - b.z.x * boy * 0.4, g[3] - b.z.z * boy * 0.4)
		b = b * Basis(Vector3.RIGHT, -atan2(on - ar, boy * 0.8)) * Basis(Vector3.BACK, deg_to_rad(g[5]))
		var o := Vector3(g[2], y, g[3])
		if not yer.has(p11[0]):
			yer[p11[0]] = []
		(yer[p11[0]] as Array).append(Transform3D(b * Basis.from_scale(Vector3.ONE * ol), o - b.z * (2.0 * ol)))
		if kati:
			var k := Node3D.new()
			k.name = "KaraGemi_" + String(g[0])
			k.transform = Transform3D(b, o + kay())
			ebeveyn.add_child(k)
			k.add_child(IstGemiler.carpisma_govdesi(g[0]))
	for ad: String in yer:
		yay(ebeveyn, "KaraGemi_" + ad, [kureksiz(ad, 0), kureksiz(ad, 1), kureksiz(ad, 2)], yer[ad], {"p11": true, "uz": 60.0, "uz1": 260.0, "hucre": 40.0})


## P11 gemisi, kürekleri alınmış (karada kürek açılmaz): birbirine değen üçgenler bir parça sayılır; bordadan dışarı taşan parça atılır
static func kureksiz(ad: String, k := 0) -> ArrayMesh:
	var an := "kureksiz|%s|%d" % [ad, k]
	if _ayrik.has(an):
		return _ayrik[an]
	var sinir := 3.9 if ad.begins_with("kadirga") else 2.4
	var src := Kit.ag(ad, k) as ArrayMesh
	var o := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var ata: Array = range(v.size())
		var bul := func(i: int) -> int:
			while ata[i] != i:
				ata[i] = ata[ata[i]]
				i = ata[i]
			return i
		var kon := {}
		for i in v.size():
			var q := Vector3i((v[i] * 500.0).round())
			if kon.has(q):
				ata[bul.call(i)] = bul.call(kon[q])
			else:
				kon[q] = i
		for t in ix.size() / 3:
			ata[bul.call(ix[t * 3])] = bul.call(ix[t * 3 + 1])
			ata[bul.call(ix[t * 3 + 1])] = bul.call(ix[t * 3 + 2])
		var en := {}
		for i in v.size():
			var r: int = bul.call(i)
			en[r] = maxf(float(en.get(r, 0.0)), absf(v[i].x))
		var yi := PackedInt32Array()
		for t in ix.size() / 3:
			if float(en[bul.call(ix[t * 3])]) <= sinir:
				yi.append_array([ix[t * 3], ix[t * 3 + 1], ix[t * 3 + 2]])
		a[Mesh.ARRAY_INDEX] = yi
		o.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, src.surface_get_format(s) & ~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES)
		o.surface_set_material(s, src.surface_get_material(s))
	_ayrik[an] = o
	return o


## P17 köy evi: s2_diz ev() gibi, ama cephesi −z'de (P17 böyle kurulmuş); don = cephenin değil parçanın dönüşü
static func koy_evi(d: RefCounted, parca: String, x: float, z: float, don: float, o := {}) -> void:
	var e: Dictionary = Kit.ek(parca)
	var a := Vector2(float(e["alt"][0]), float(e["alt"][2]))
	var u := Vector2(float(e["ust"][0]), float(e["ust"][2]))
	var ay: Array = e.get("ayak_izi", [])
	if not ay.is_empty():
		a = Vector2(ay[0][0], ay[0][1])
		u = Vector2(ay[0][2], ay[0][3])
	else:
		a += Vector2(0.35, 0.6)                                # saçak, basamak
		u -= Vector2(0.35, 0.5)
	var b := Basis(Vector3.UP, deg_to_rad(don))
	var y := -INF
	for i in 5:
		var w := b * Vector3(lerpf(a.x, u.x, i / 4.0), 0, a.y - 0.3)
		y = maxf(y, h(x + w.x, z + w.z))
	y += 0.02
	d.koy(parca, x, z, don, {"y": y, "carp": "ekle"}.merged(o))
	d.temel(Transform3D(b, Vector3(x, y, z)), a, u)


## Oyunun asker çadırları (F1). tur: "can" yuvarlak keçe · "koni" · "catma" · "buyuk" · "kil". Birim ağ; ölçek türün kendi sx, sz'si
static func cadir(ebeveyn: Node3D, tur: String, x: float, z: float, don: float, renk := Color("e9e0cc"), olcek := 1.0) -> void:
	var o: Dictionary = CADIR._tur(tur, 0)
	var b := Basis(Vector3.UP, deg_to_rad(don)).scaled(Vector3(float(o["sx"]), 1.0, float(o["sz"])) * olcek)
	b = Basis(Vector3.UP, deg_to_rad(don)) * Basis.from_scale(Vector3(float(o["sx"]), 1.0, float(o["sz"])) * olcek)
	CADIR.ekle(ebeveyn, tur, Transform3D(b, Vector3(x, h(x, z) - 0.03, z) + kay()), renk, 0)


# ---------------------------------------------------------------- kendi ağları (kit malzemesiyle)

static var _mal_ag := {}

static func _yeni(ad: String, uret: Callable) -> ArrayMesh:
	if not _mal_ag.has(ad):
		_mal_ag[ad] = uret.call()
	return _mal_ag[ad]


## Köşe toplayıcı: her üçgenin sarımı normaline göre düzeltilir
class Yap:
	var st := SurfaceTool.new()

	func _init() -> void:
		st.begin(Mesh.PRIMITIVE_TRIANGLES)

	func uc(a: Array, b: Array, c: Array) -> void:          # köşe: [konum, normal, uv, renk]
		var nv: Vector3 = a[1] + b[1] + c[1]
		if (b[0] - a[0]).cross(c[0] - a[0]).dot(nv) > 0.0:
			var t := b
			b = c
			c = t
		for q: Array in [a, b, c]:
			st.set_color(q[3])
			st.set_uv(q[2])
			st.set_uv2(q[4] if q.size() > 4 else Vector2.ZERO)
			st.set_normal(q[1])
			st.add_vertex(q[0])

	func dort(a: Array, b: Array, c: Array, e: Array) -> void:
		uc(a, b, c)
		uc(a, c, e)

	func bitir(m: Material) -> ArrayMesh:
		st.generate_tangents()
		var o := st.commit()
		o.surface_set_material(0, m)
		return o


## Kabuklu tomruk: x ekseni boyunca, boy L, yarıçap r; uçları halkalı kesik (P9 kütük dokusu: kabuk 0,75–0,87, halka 0,88–1)
static func tomruk(L := 4.0, r := 0.16, n := 9) -> ArrayMesh:
	return _yeni("tomruk|%s|%s|%d" % [L, r, n], func() -> ArrayMesh:
		var y := Yap.new()
		var rg := RandomNumberGenerator.new()
		rg.seed = int(L * 100 + r * 1000)
		var dil := maxi(2, roundi(L / 1.4))
		var R: Array = []
		for i in dil + 1:
			R.append(r * lerpf(1.08, 0.88, float(i) / dil) * rg.randf_range(0.96, 1.04))
		var ko := func(i: int, j: int) -> Array:
			var a := TAU * j / n
			var nv := Vector3(0, sin(a), cos(a))
			return [Vector3(-L * 0.5 + L * i / dil, 0, 0) + nv * R[i], nv, Vector2(0.752 + 0.116 * absf(fposmod(float(j) / n * 2.0, 2.0) - 1.0), 0.752 + 0.116 * (i % 2)),
				Color(0.55 + 0.4 * clampf(nv.y * 0.6 + 0.4, 0.0, 1.0), 0.4, 0.0, 0.5)]
		for i in dil:
			for j in n:
				y.dort(ko.call(i, j), ko.call(i + 1, j), ko.call(i + 1, j + 1), ko.call(i, j + 1))
		for u: float in [-1.0, 1.0]:
			var i := 0 if u < 0 else dil
			var uv := func(a: float) -> Array:
				return [Vector3(u * L * 0.5, sin(a) * R[i], cos(a) * R[i]), Vector3(u, 0, 0), Vector2(0.9375 + 0.053 * cos(a), 0.8125 + 0.053 * sin(a)), Color(0.85, 0.4, 0.0, 0.6)]
			for j in n:
				y.uc([Vector3(u * L * 0.5, 0, 0), Vector3(u, 0, 0), Vector2(0.9375, 0.8125), Color(0.85, 0.4, 0.0, 0.6)], uv.call(TAU * j / n), uv.call(TAU * (j + 1) / n))
		return y.bitir(Kit.ag("kutuk_a", 0).surface_get_material(0)))


## Yontulmuş kiriş: x boyunca, dört kenarı pahlı; rumeli_kalas'ın tahta dokusu (atlasın v 0,925–0,995 şeridi, 13 m'de bir yineler)
static func kiris(L := 4.0, en := 0.24, boy := 0.24) -> ArrayMesh:
	return _yeni("kiris|%s|%s|%s" % [L, en, boy], func() -> ArrayMesh:
		var y := Yap.new()
		var p := minf(en, boy) * 0.14
		var K := [Vector2(-en * 0.5 + p, boy), Vector2(en * 0.5 - p, boy), Vector2(en * 0.5, boy - p), Vector2(en * 0.5, p), Vector2(en * 0.5 - p, 0), Vector2(-en * 0.5 + p, 0), Vector2(-en * 0.5, p), Vector2(-en * 0.5, boy - p)]
		var u0 := fposmod(L * 0.37 + en * 3.1, 0.6)
		var top := 0.0
		for i in 8:
			var a: Vector2 = K[i]
			var b: Vector2 = K[(i + 1) % 8]
			var m := (a + b) * 0.5 - Vector2(0, boy * 0.5)
			var w := a.distance_to(b)
			var nv := Vector3(0, (b - a).x, -(b - a).y).normalized()
			if nv.y * m.y + nv.z * m.x < 0.0:
				nv = -nv
			var v0 := 0.930 + fposmod(top, 0.040)
			var v1 := minf(v0 + maxf(w / 13.0, 0.006), 0.992)
			top += w / 13.0
			var c := Color(0.92 if nv.y > 0.5 else (0.45 if nv.y < -0.5 else 0.74), 0.0, 0.0, 0.0)
			y.dort([Vector3(-L * 0.5, a.y, a.x), nv, Vector2(u0, v0), c, Vector2(0, a.y)], [Vector3(L * 0.5, a.y, a.x), nv, Vector2(u0 + L / 13.0, v0), c, Vector2(L, a.y)],
				[Vector3(L * 0.5, b.y, b.x), nv, Vector2(u0 + L / 13.0, v1), c, Vector2(L, b.y)], [Vector3(-L * 0.5, b.y, b.x), nv, Vector2(u0, v1), c, Vector2(0, b.y)])
		for u: float in [-1.0, 1.0]:
			var ko := func(q: Vector2) -> Array:
				return [Vector3(u * L * 0.5, q.y, q.x), Vector3(u, 0, 0), Vector2(0.4 + q.x / 13.0, 0.95 + q.y / 13.0), Color(0.8, 0, 0, 0), q]
			for i in range(1, 7):
				y.uc(ko.call(K[0]), ko.call(K[i]), ko.call(K[i + 1]))
		return y.bitir(Kit.ag("rumeli_kalas", 0).surface_get_material(0)))


## Alttan çarpmalı su çarkı: c göbek (kaydırmasız dünya), don: çarkın baktığı eksen (0 → mil doğu-batı), R yarıçap, en kanat boyu
static func cark(ebeveyn: Node3D, c: Vector3, don: float, R := 2.1, en := 1.15) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(don))              # b.x: mil
	var jant: Array = []
	var kol: Array = []
	var kanat: Array = []
	for u: float in [-1.0, 1.0]:
		for i in 16:
			var a := TAU * (i + 0.5) / 16.0
			var k := b * Basis(Vector3.RIGHT, a)              # k.y ışınsal, k.z teğet
			jant.append(Transform3D(k * Basis(Vector3.UP, PI * 0.5), c + b.x * (u * en * 0.42) + k.y * (R * 0.9)))
		for i in 4:
			var k := b * Basis(Vector3.RIGHT, PI * i / 4.0)
			kol.append(Transform3D(k * Basis(Vector3.BACK, PI * 0.5), c + b.x * (u * en * 0.42 + 0.05)))
	for i in 16:
		var k := b * Basis(Vector3.RIGHT, TAU * i / 16.0)
		kanat.append(Transform3D(k * Basis(Vector3.RIGHT, PI * 0.5), c + k.y * R - k.z * 0.02))
	yay(ebeveyn, "CarkJant", [kiris(R * 0.9 * TAU / 16.0 + 0.06, 0.09, 0.16)], jant, {"uz2": 260.0})
	yay(ebeveyn, "CarkKol", [kiris(R * 1.86, 0.09, 0.1)], kol, {"uz2": 260.0})
	yay(ebeveyn, "CarkKanat", [kiris(en, 0.46, 0.045)], kanat, {"uz2": 260.0})
	yay(ebeveyn, "CarkMil", [tomruk(en + 4.7, 0.16, 10)], [Transform3D(b, c - b.x * 1.75)], {"uz2": 260.0})
	var ayak: Array = []                                     # dış yatak: iki eğik dikme, üstte yastık
	for u: float in [-1.0, 1.0]:
		ayak.append(Transform3D(b * Basis(Vector3.RIGHT, u * 0.34) * Basis(Vector3.BACK, PI * 0.5), c + b.x * (en * 0.5 + 0.35) + b.z * (u * 0.55) - Vector3.UP * 1.45))
	yay(ebeveyn, "CarkAyak", [kiris(3.2, 0.2, 0.2)], ayak, {"uz2": 260.0})


## Taş duvarın açık ucu: tas_duvar yalnız iki yüz ve kapak koyar, ucu boş kalır; p'de, v yönüne (duvarın gittiği yön) dik örgü yüzü
static func uc(d: RefCounted, p: Vector2, v: Vector2, boy: float, kal: float, kimlik: String, o := {}) -> void:
	var n := Vector2(-v.y, v.x).normalized() * (kal * 0.5 + 0.02)
	d.tas_duvar([p - n, p + n], boy, 0.05, {"kimlik": kimlik}.merged(o))


## Dolu taş baba (kare ayak): dört yüzü örgülü
static func baba(d: RefCounted, p: Vector2, v: Vector2, en: float, boy: float, kimlik: String, o := {}) -> void:
	var a := v.normalized() * en * 0.5
	var b := Vector2(-a.y, a.x)
	d.tas_duvar([p - a, p + a], boy, en, {"kimlik": kimlik}.merged(o))
	d.tas_duvar([p - b, p + b], boy, en, {"kimlik": kimlik}.merged(o))


## Dizimdeki sık bitkiyi kendi kademeleriyle çizer (Kur.diz'in 48 m'lik ikinci hücresi yakın ağı 60 m'ye taşıyor). bitir()'den ÖNCE.
## M: parça → [yakın ağın sonu, orta ağın sonu, uzak ağın sonu, hücre]
static func hafiflet(ebeveyn: Node3D, d: RefCounted, M: Dictionary) -> void:
	var L := {}
	var kalan: Array = []
	for q: Array in d.dizim:
		var ad := String(q[0]["parca"])
		if M.has(ad) and String(q[0].get("carp", "yok")) != "ekle":
			if not L.has(ad):
				L[ad] = []
			(L[ad] as Array).append(q[1])
		else:
			kalan.append(q)
	d.dizim = kalan
	for ad: String in L:
		var o: Array = M[ad]
		yay(ebeveyn, "Haf_" + ad, [Kit.ag(ad, 0), Kit.ag(ad, 1), Kit.ag(ad, 2)], L[ad], {"uz": o[0], "uz1": o[1], "uz2": o[2], "hucre": o[3]})


## Kuru taş kapı babası: "bag_kuru_kose"nin köşe taşları iki kez, sırt sırta (kesilen yüzler içeride kalır). L'ye ekler; katı verir
static func kuru_baba(d: RefCounted, L: Array, p: Vector2, don: float, kimlik: String, boy := 1.2) -> void:
	var y: float = h(p.x, p.y)
	for i in 2:
		L.append(Transform3D(Basis(Vector3.UP, deg_to_rad(don + 180.0 * i)) * Basis.from_scale(Vector3(1.0, boy, 1.0)), Vector3(p.x, y - 0.02 * i, p.y)))
	d.kati(kimlik, p.x, p.y, don, y - 0.3, Vector3(1.25, 1.2 * boy + 0.3, 1.4))


static func kuru_baba_ag() -> ArrayMesh:
	if not _ayrik.has("kuru_baba"):
		_ayrik["kuru_baba"] = kes("bag_kuru_kose", AABB(Vector3(-0.66, -0.4, -0.66), Vector3(1.32, 1.8, 1.5)))
	return _ayrik["kuru_baba"]


## Son konan ek kutuları suda duran yapı say (köprü ayağı, rıhtım): SEMTARSA "su" denetimi
static func suda(d: RefCounted, bas: int) -> void:
	for i in range(bas, (d.govde as Array).size()):
		(d.govde as Array)[i]["su"] = true


## Kütük yığını: yatık tomruklar, her kat bir eksik. don: tomruğun uzandığı yön (0 = doğu-batı)
static func yigin(L: Array, x: float, z: float, don: float, en: int, kat: int, r := 0.16) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(don))
	for k in kat:
		for i in en - k:
			var p := b * Vector3(0, 0, (i - (en - k - 1) * 0.5) * r * 2.06)
			L.append(Transform3D(b * Basis(Vector3.RIGHT, (i * 1.7 + k) * 1.3) * Basis(Vector3.UP, PI if (i + k) % 2 == 0 else 0.0), Vector3(x + p.x, h(x, z) + r * (0.9 + k * 1.76), z + p.z)))


## Kamış öbeği: P9 ot tutamlarının boylanmışı. Çizgi boyunca iki yana serpilir
static func kamis(d: RefCounted, P: PackedVector2Array, yari: float, adet: int, boy := 4.2, kuru := 0.35) -> void:
	var L := 0.0
	for i in P.size() - 1:
		L += P[i].distance_to(P[i + 1])
	for i in adet:
		var a: Vector2 = d._nokta(Array(P), d.r.randf() * L) + Vector2(d.r.randf_range(-1, 1), d.r.randf_range(-1, 1)) * yari
		if h(a.x, a.y) < -0.55:
			continue
		var ad: String = "ot_kuru_a" if d.r.randf() < kuru else ["ot_d_a", "ot_b_a", "ot_a_a"][d.r.randi() % 3]
		var k: float = d.r.randf_range(0.75, 1.2)
		d.koy(ad, a.x, a.y, d.r.randf() * 360.0, {"olcek": Vector3(1.9 * k, boy * k, 1.9 * k), "dy": -0.06, "ton": d.r.randf_range(0.2, 0.9)})
