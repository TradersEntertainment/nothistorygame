class_name IstOrdugahKit
extends RefCounted
## Ordugâh için ortak araçlar: tek ağda birleştiren "Bld" (köşe renkli, düz gölgeli), çarpışma, çoklu ağ, renkler.
## Bütün yapı dosyaları (ordugah_yapi/kanat/donanma) bunu kullanır. İnsan ölçüsü k'den bağımsızdır.

# Renkler (Nisan 1453 ordugâhı: keten, keçe, bitki boyası, toprak, ahşap)
const BEZ := Color("d9ccaa")        # keten çadır
const BEZ2 := Color("cdbf9a")
const KECE := Color("a89a78")
const KIRMIZI := Color("b3262d")    # otağ çuhası
const KIRMIZI2 := Color("9a2a26")
const ALTIN := Color("d6a93c")
const KREM := Color("f1e6c8")
const LACI := Color("28366a")
const YESIL := Color("3f6b3d")
const TOPRAK := Color("7a6446")
const TOPRAK2 := Color("6a563c")
const CAMUR := Color("5c4a34")
const AHSAP := Color("7a5634")
const AHSAP2 := Color("5e4228")
const AHSAP_A := Color("8c6a40")
const SEPET := Color("a58a54")      # hasır sepet (gabion)
const BRONZ := Color("6e5226")
const DEMIR := Color("3a3a3e")
const TAS := Color("968c78")
const KOYU := Color("1c1814")
const SAMAN := Color("c8ac5c")
const DERI := Color("8c6a46")

## Zemin yüksekliği (yerel x,z → y). Boşken düz zemin (önizleme). attach() konumlandırmadan önce doldurur.
const KUMAS = preload("res://scripts/world/ist/kumas.gd")

static var zemin := Callable()
static var filtre := Callable()          # (x,z yerel) → bu noktaya çadır konabilir mi (attach doldurur)
static var gece := false

static func gy(x: float, z: float) -> float:
	if zemin.is_valid():
		return float(zemin.call(x, z))
	return 0.0

static func rr(seed_: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	return r

static func ton(c: Color, r: RandomNumberGenerator, a := 0.06) -> Color:
	var d := r.randf_range(-a, a)
	return Color(clampf(c.r + d, 0, 1), clampf(c.g + d, 0, 1), clampf(c.b + d, 0, 1))


static func mat(pattern := "") -> StandardMaterial3D:
	return Bld.vmat(pattern)


## Köşe renkli, düz yüzlü birleşik ağ. Çarpışma: solid_box / solid_cyl.
class Bld:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var tris := 0
	var pattern := ""
	var body: StaticBody3D
	var no_climb := false
	var cast := true
	## TUR-12 KUMAŞ: bayrak()/sarkik() ile kumaş eklenmişse done() kumaş malzemesiyle (dalgalanır) kurar; uv/uv2
	## yalnız o zaman dolar (öbür köşeler kip 0 = sabit)
	var kumas := false
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	## kip 1 bayrakların en uzun boyu: sınır kutusu payı (gölgelendirici bayrağı rüzgâr yönüne çevirir)
	var kumas_pay := 0.0
	var hayvan_noktalari: Array = []    # yalnız testte: pişen canlıların [ayak noktası, tür] listesi (zemin denetimi)
	static var _mats := {}

	static func vmat(pattern := "") -> StandardMaterial3D:
		if _mats.has(pattern):
			return _mats[pattern]
		var m := Props.mat(Color.WHITE, 0.0, false, pattern, true).duplicate() as StandardMaterial3D
		m.vertex_color_use_as_albedo = true
		m.albedo_color = Color(0.78, 0.76, 0.72) if pattern != "wood" else Color(0.56, 0.52, 0.48)
		m.cull_mode = BaseMaterial3D.CULL_BACK
		if pattern == "rubble":          # ordugâhta bu desen hep toprak iş (set, tabya, sepet dolgusu): kesme taş örgü okunuyordu
			m.albedo_texture = toprak_doku()
			m.uv1_scale = Vector3.ONE * 0.42
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mats[pattern] = m
		return m

	## Çiğnenmiş toprak: zeminin el boyaması toprak katmanı (zemin_renk 2), griye yakın ve açık; asıl rengi köşe rengi verir.
	## Okunamazsa (görüntüsüz koşu) kaba gürültü.
	static var _toprak: ImageTexture = null

	static func toprak_doku() -> ImageTexture:
		if _toprak != null:
			return _toprak
		var img: Image = null
		var yol := "res://assets/textures/zemin_el/zemin_renk.jpg"
		if DisplayServer.get_name() != "headless" and ResourceLoader.exists(yol):
			var da := load(yol) as TextureLayered
			if da != null and da.get_layers() > 2:
				img = da.get_layer_data(2)
		if img != null and not img.is_empty() and (not img.is_compressed() or img.decompress() == OK):
			img.clear_mipmaps()
			img.convert(Image.FORMAT_RGB8)
			img.resize(512, 512, Image.INTERPOLATE_LANCZOS)
			img.adjust_bcs(1.95, 1.0, 0.3)
		else:
			var nz := FastNoiseLite.new()
			nz.seed = 1453
			nz.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			nz.frequency = 0.03
			nz.fractal_octaves = 6
			nz.fractal_gain = 0.7
			img = nz.get_seamless_image(256, 256)
			img.convert(Image.FORMAT_RGB8)
			img.adjust_bcs(1.5, 0.6, 1.0)
		img.generate_mipmaps()
		_toprak = ImageTexture.create_from_image(img)
		return _toprak

	func _init(p := "") -> void:
		pattern = p

	## TUR-12: ince çift yüzlü, rüzgârda dalgalanan bayrak (kip 1). ust: direk ekseninde üst köşe; yon: dinlenme yönü;
	## yamalar: [u0, v0, u1, v1, renk] (u direkten uca, v üstten alta). sabit: dalgasız ince çift yüz (uzak LOD)
	func bayrak(ust: Vector3, yon: Vector3, L: float, H: float, col: Color, yamalar: Array = [], nx := 7, sabit := false, catal := 0.0) -> void:
		var i0 := v.size()
		if sabit:
			var tmp_uv := PackedVector2Array()
			var tmp_uv2 := PackedVector2Array()
			KUMAS.bayrak_diz(v, n, c, tmp_uv, tmp_uv2, ust, yon, L, H, col, yamalar, nx, true, true, catal)
			if kumas:
				KUMAS.esitle(v, uv, uv2)
		else:
			kumas = true
			KUMAS.esitle(v, uv, uv2, i0)
			KUMAS.bayrak_diz(v, n, c, uv, uv2, ust, yon, L, H, col, yamalar, nx, false, false, catal)
			kumas_pay = maxf(kumas_pay, L + 0.3)
		tris += (v.size() - i0) / 3

	## TUR-12: i0'dan bu yana eklenen köşeler sarkık kumaş (kip 2; tente, perde, püskül): agirlik(Vector3) -> 0…1
	func sarkik(i0: int, agirlik: Callable, evre := 0.0, genlik := 1.0) -> void:
		kumas = true
		KUMAS.sarkik_isaretle(v, uv, uv2, i0, agirlik, evre, genlik)

	## Dışbükey çokgen (saat yönü ters sıralı olması gerekmez), out = dış yön
	func poly(pts: Array, out: Vector3, col: Color) -> void:
		if pts.size() < 3:
			return
		var nn: Vector3 = ((pts[1] as Vector3) - (pts[0] as Vector3)).cross((pts[2] as Vector3) - (pts[0] as Vector3))
		if nn.length() < 0.000001:
			return
		var flip := nn.dot(out) > 0.0
		var nrm := nn.normalized() if flip else -nn.normalized()
		for i in range(1, pts.size() - 1):
			var a: Vector3 = pts[0]
			var b: Vector3 = pts[i]
			var d: Vector3 = pts[i + 1]
			if flip:
				v.append(a); v.append(d); v.append(b)
			else:
				v.append(a); v.append(b); v.append(d)
			n.append(nrm); n.append(nrm); n.append(nrm)
			c.append(col); c.append(col); c.append(col)
			tris += 1

	static func xf(pos: Vector3, yaw_deg := 0.0, rot_deg := Vector3.ZERO) -> Transform3D:
		var b := Basis.from_euler(Vector3(deg_to_rad(rot_deg.x), deg_to_rad(yaw_deg + rot_deg.y), deg_to_rad(rot_deg.z)))
		return Transform3D(b, pos)

	## Kutu: merkez pos, size = (en x, boy y, derinlik z)
	func box(pos: Vector3, size: Vector3, col: Color, yaw_deg := 0.0, rot_deg := Vector3.ZERO) -> void:
		tbox(xf(pos, yaw_deg, rot_deg), size, col)

	func tbox(t: Transform3D, size: Vector3, col: Color) -> void:
		var h := size * 0.5
		var P := func(sx: float, sy: float, sz: float) -> Vector3:
			return t * Vector3(h.x * sx, h.y * sy, h.z * sz)
		var p000: Vector3 = P.call(-1, -1, -1)
		var p100: Vector3 = P.call(1, -1, -1)
		var p110: Vector3 = P.call(1, 1, -1)
		var p010: Vector3 = P.call(-1, 1, -1)
		var p001: Vector3 = P.call(-1, -1, 1)
		var p101: Vector3 = P.call(1, -1, 1)
		var p111: Vector3 = P.call(1, 1, 1)
		var p011: Vector3 = P.call(-1, 1, 1)
		var bs := t.basis
		poly([p001, p101, p111, p011], bs.z, col)
		poly([p100, p000, p010, p110], -bs.z, col)
		poly([p101, p100, p110, p111], bs.x, col)
		poly([p000, p001, p011, p010], -bs.x, col)
		poly([p011, p111, p110, p010], bs.y, col.lightened(0.06))
		poly([p000, p100, p101, p001], -bs.y, col.darkened(0.2))

	## Silindir/koni (y ekseni, merkez ortada): r alt, rt üst (−1 = r)
	func cyl(t: Transform3D, r: float, h: float, col: Color, segs := 8, rt := -1.0, cap := true) -> void:
		if rt < 0.0:
			rt = r
		var hh := h * 0.5
		var bot: Array = []
		var top: Array = []
		for i in segs:
			var a := TAU * i / segs
			bot.append(t * Vector3(cos(a) * r, -hh, sin(a) * r))
			top.append(t * Vector3(cos(a) * rt, hh, sin(a) * rt))
		for i in segs:
			var j := (i + 1) % segs
			var am := TAU * (i + 0.5) / segs
			var out := t.basis * Vector3(cos(am), (r - rt) / maxf(h, 0.001), sin(am))
			var q: Array = [bot[i], bot[j], top[j], top[i]]
			if rt <= 0.0001:
				q = [bot[i], bot[j], top[0]]
			var shade := 0.0 if i % 2 == 0 else 0.05
			poly(q, out, col.darkened(shade))
		if cap:
			if rt > 0.0001:
				var tp := top.duplicate()
				poly(tp, t.basis.y, col.lightened(0.08))
			if r > 0.0001:
				poly(bot, -t.basis.y, col.darkened(0.25))

	func cylp(pos: Vector3, r: float, h: float, col: Color, segs := 8, rt := -1.0, rot_deg := Vector3.ZERO, yaw_deg := 0.0) -> void:
		cyl(xf(pos, yaw_deg, rot_deg), r, h, col, segs, rt)

	## Küre (alçak çokgen)
	func sph(pos: Vector3, r: float, col: Color, segs := 6, scale := Vector3.ONE) -> void:
		var rings := maxi(segs / 2, 2)
		for ri in rings:
			var a0 := PI * ri / rings
			var a1 := PI * (ri + 1) / rings
			for i in segs:
				var b0 := TAU * i / segs
				var b1 := TAU * (i + 1) / segs
				var P := func(a: float, b: float) -> Vector3:
					return pos + Vector3(sin(a) * cos(b) * r * scale.x, cos(a) * r * scale.y, sin(a) * sin(b) * r * scale.z)
				var p00: Vector3 = P.call(a0, b0)
				var p01: Vector3 = P.call(a0, b1)
				var p10: Vector3 = P.call(a1, b0)
				var p11: Vector3 = P.call(a1, b1)
				var out := (p00 + p01 + p10 + p11) * 0.25 - pos
				if ri == 0:
					poly([p00, p10, p11], out, col)
				elif ri == rings - 1:
					poly([p00, p01, p10], out, col)
				else:
					poly([p00, p01, p11, p10], out, col)

	## Üçgen kesitli çatı/sırt: tabanda (size.x boy, size.z en), tepe size.y; sırt x boyunca
	func prism(t: Transform3D, size: Vector3, col: Color) -> void:
		var hx := size.x * 0.5
		var hz := size.z * 0.5
		var a0 := t * Vector3(-hx, 0, -hz)
		var a1 := t * Vector3(hx, 0, -hz)
		var b0 := t * Vector3(-hx, 0, hz)
		var b1 := t * Vector3(hx, 0, hz)
		var r0 := t * Vector3(-hx, size.y, 0)
		var r1 := t * Vector3(hx, size.y, 0)
		var bs := t.basis
		poly([b0, b1, r1, r0], bs.z * size.y + bs.y * hz, col)
		poly([a1, a0, r0, r1], -bs.z * size.y + bs.y * hz, col.darkened(0.06))
		poly([a0, b0, r0], -bs.x, col.darkened(0.12))
		poly([b1, a1, r1], bs.x, col.darkened(0.12))
		poly([a0, a1, b1, b0], -bs.y, col.darkened(0.3))

	## Eğik düz levha: p0'dan p1'e (uzun eksen), genişlik w, kalınlık th (rampa, merdiven kolu, direk)
	func rod(p0: Vector3, p1: Vector3, th: float, col: Color, w := -1.0) -> void:
		var d := p1 - p0
		var l := d.length()
		if l < 0.001:
			return
		var y := d / l
		var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.UP)) > 0.9 else Vector3.UP).normalized()
		var z := x.cross(y).normalized()
		tbox(Transform3D(Basis(x, y, z), (p0 + p1) * 0.5), Vector3(th if w < 0.0 else w, l, th), col)

	func _body() -> StaticBody3D:
		if body == null:
			body = StaticBody3D.new()
			if no_climb:
				body.set_meta("no_climb", true)
		return body

	func solid_box(pos: Vector3, size: Vector3, yaw_deg := 0.0, rot_deg := Vector3.ZERO) -> void:
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		cs.transform = xf(pos, yaw_deg, rot_deg)
		_body().add_child(cs)

	func solid_cyl(pos: Vector3, r: float, h: float) -> void:
		var cs := CollisionShape3D.new()
		var sh := CylinderShape3D.new()
		sh.radius = r
		sh.height = h
		cs.shape = sh
		cs.position = pos
		_body().add_child(cs)

	## Eğik direğin katısı (rod ile aynı uçlar)
	func solid_rod(p0: Vector3, p1: Vector3, th: float) -> void:
		var y := (p1 - p0).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.UP)) > 0.9 else Vector3.UP).normalized()
		var z := x.cross(y).normalized()
		var pts := PackedVector3Array()
		for p: Vector3 in [p0, p1]:
			for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				pts.append(p + (x * s.x + z * s.y) * th * 0.5)
		solid_hull(pts)

	## Eğimli katı yüzey (rampa): dışbükey gövde
	func solid_hull(pts: PackedVector3Array) -> void:
		var cs := CollisionShape3D.new()
		var sh := ConvexPolygonShape3D.new()
		sh.points = pts
		cs.shape = sh
		_body().add_child(cs)

	func done(host: Node3D, nm := "") -> MeshInstance3D:
		var mi: MeshInstance3D = null
		if v.size() > 0:
			var arr := []
			arr.resize(Mesh.ARRAY_MAX)
			arr[Mesh.ARRAY_VERTEX] = v
			arr[Mesh.ARRAY_NORMAL] = n
			arr[Mesh.ARRAY_COLOR] = c
			if kumas:
				KUMAS.esitle(v, uv, uv2)
				arr[Mesh.ARRAY_TEX_UV] = uv
				arr[Mesh.ARRAY_TEX_UV2] = uv2
			var m := ArrayMesh.new()
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
			mi = MeshInstance3D.new()
			mi.mesh = m
			mi.material_override = KUMAS.mat(false) if kumas else Bld.vmat(pattern)
			if kumas and kumas_pay > 0.0:
				mi.extra_cull_margin = kumas_pay
			if not cast:
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			if nm != "":
				mi.name = nm
			host.add_child(mi)
		if body != null:
			if nm != "":
				body.name = nm + "_katı"
			for ch in body.get_children():
				if ch.has_meta("canli_acc"):          # canli_kit.bld_ekle'nin biriktirdiği hayvanlar
					(ch as MeshInstance3D).mesh = ch.get_meta("canli_acc").mesh()
			host.add_child(body)
		if not hayvan_noktalari.is_empty() and (mi != null or body != null):
			var dn: Node3D = mi if mi != null else body
			dn.set_meta("hayvan_noktalari", hayvan_noktalari)
			dn.add_to_group("pismis_hayvan")
		return mi


## Çoklu ağ: aynı ağdan çok kopya. xfs: Array[Transform3D] (host yerel), cols: renk dizisi (boş = beyaz)
static func mm(host: Node3D, mesh: Mesh, xfs: Array, cols: Array = [], nm := "", pattern := "", shadow := false) -> MultiMeshInstance3D:
	if xfs.is_empty():
		return null
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.use_colors = not cols.is_empty()
	m.mesh = mesh
	m.instance_count = xfs.size()
	for i in xfs.size():
		m.set_instance_transform(i, xfs[i])
		if not cols.is_empty():
			m.set_instance_color(i, cols[i % cols.size()])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = m
	# TUR-12: nefesli yakın çadır ağı (ordugah_cadir._nefesli_ag) kumaş gölgelendiricisiyle (köşe × örnek rengi, vmat çarpanı)
	mi.material_override = KUMAS.mat(false) if mesh.has_meta("kumas") else mat(pattern)
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if nm != "":
		mi.name = nm
	mi.set_meta("no_walk", true)
	host.add_child(mi)
	return mi


static func bld_mesh(b: Bld) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = b.v
	arr[Mesh.ARRAY_NORMAL] = b.n
	arr[Mesh.ARRAY_COLOR] = b.c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static var _mesh_cache := {}
const CADIR = preload("res://scripts/world/ist/ordugah_cadir.gd")

## Çadır ağları (birim ölçek, taban y = 0,1): ORDUGÂH-5'ten beri KUMAŞ çadırlar ordugah_cadir.gd'de (sarkık çatı,
## taraklı saçak, ip-kazık, toplanmış kapı perdesi, iç). Eski adlar eşlenir: "yuvarlak" → koni, "cati" → çatma,
## "bark" → barınak, "sade"/"sade_cati" → orta katman. Yeni adlar: koni, can, catma, buyuk, pasa, kil, barinak
## (önekler "orta_", "uzak_"). Uzak (pişmiş) katman için tent_lod(tür, lod).
const _ESKI := {"yuvarlak": "koni", "cati": "catma", "bark": "barinak", "sade": "orta_koni", "sade_cati": "orta_catma"}

static func tent_mesh(kind: String) -> ArrayMesh:
	if _mesh_cache.has(kind):
		return _mesh_cache[kind]
	var m: ArrayMesh = CADIR.mesh(String(_ESKI.get(kind, kind)))
	_mesh_cache[kind] = m
	return m


## Katmana göre çadır ağı: lod 0 yakın (≤ 900 üçgen), 1 orta (≤ 120), 2 uzak (≤ 40; hücre ağına pişer)
static func tent_lod(kind: String, lod: int) -> ArrayMesh:
	var k: String = _ESKI.get(kind, kind)
	if k.begins_with("orta_"):
		k = k.substr(5)
	return tent_mesh(k if lod == 0 else (("orta_" if lod == 1 else "uzak_") + k))


## Ağ üçgen sayısı (denetim için)
static func mesh_tris(m: Mesh) -> int:
	var t := 0
	for s in m.get_surface_count():
		var a := m.surface_get_arrays(s)
		var idx = a[Mesh.ARRAY_INDEX]
		if idx != null and (idx as PackedInt32Array).size() > 0:
			t += (idx as PackedInt32Array).size() / 3
		else:
			t += (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
	return t


static func in_poly(p: Vector2, poly_: PackedVector2Array) -> bool:
	return Geometry2D.is_point_in_polygon(p, poly_)


static func poly_bounds(poly_: PackedVector2Array) -> Rect2:
	var r := Rect2(poly_[0], Vector2.ZERO)
	for p in poly_:
		r = r.expand(p)
	return r


## Çokgenin ağırlık merkezi (basit ortalama; dışbükeye yakın alanlar için yeter)
static func centroid(poly_: PackedVector2Array) -> Vector2:
	var s := Vector2.ZERO
	for p in poly_:
		s += p
	return s / maxf(poly_.size(), 1)


## Ateşler TOPLU (ORDUGÂH-4: Flame.add ateş başına 3 çizimdi; gece 8 956 çizimin kaynağı): host başına tek çoklu ağ alev,
## yakın katmanda (lod 0) bir de tek çoklu ağ hale. pts: yerel (x, z); yuk: zeminden alev dibi. Her saatte kurulur: haleler, gunduz
## değilse alevler de gündüz gizli durur (gece_dugum).
static func ateslar(host: Node3D, pts: Array, lod: int, yuk := 0.22, gunduz := false, w := 0.5, h := 0.8) -> void:
	if pts.is_empty() or lod >= 2:
		return
	var fx: Array = []
	var gx: Array = []
	for p: Vector2 in pts:
		var y := gy(p.x, p.y) + yuk
		fx.append(Transform3D(Basis().scaled(Vector3(w, h, w)), Vector3(p.x, y, p.y)))
		gx.append(Transform3D(Basis().scaled(Vector3.ONE * maxf(w, h) * (2.6 if lod == 0 else 4.5)), Vector3(p.x, y + h * 0.4, p.y)))
	var f := Flame.scatter_flames(host, fx)
	f.name = "atesler"
	if not gunduz:
		gece_dugum(f)
	# ORDUGÂH-5: orta katmanda da hale (70 m'den gece ateş noktaları seçilsin)
	var g := Flame.scatter_glows(host, gx, 0.55)
	g.name = "haleler"
	gece_dugum(g)


## Yalnız gece görünen düğüm (meşale alevi, hale, ocak ışığı): dünya hangi saatte kurulursa kurulsun hazırdır, gündüz gizli durur.
## "gece_alevi" imini gün akışı (acikdunya/gun_cevre.gd) tanır, akşam açar, sabah kapar
static func gece_dugum(n: Node3D) -> void:
	n.set_meta("gece_alevi", true)
	n.visible = gece


## Ateş: yalnız gece ya da istenirse (Flame ile)
static func ates(host: Node3D, pos: Vector3, w := 0.5, h := 0.8) -> void:
	Flame.add(host, pos, w, h)
