class_name IstKB
extends RefCounted
## İstanbul 1453 / kiliseler: ortak yapı yardımcıları (yalnız Props ilkelleri ve MultiMesh kullanır).
## Eksen kuralı: yapının uzun ekseni z boyunca; apsis -z (kuzey, yon_derece = 0 iken), giriş +z.
## dry = true: hiçbir düğüm kurulmaz, yalnız perches / climbs hesaplanır (perches_x / climbs_x için).
## lod 0: katı + tam ayrıntı; lod 1: ana kütleler + çatı (çarpışmasız); lod 2: birkaç kutu/kubbe.

const BitkiKit := preload("res://scripts/level/bitki_kit.gd")
const STONE := Color("d6c6a2")
const STONE_D := Color("b3a280")
const BRICK := Color("b4684a")
const TILE := Color("b3552f")
const TILE_D := Color("8f4226")
const LEAD := Color("7c828b")
const MARBLE := Color("d8cdb6")
const WOOD := Color("5e4129")
const WOOD_D := Color("3e2a1a")
const DARK := Color("1f170e")
const GOLD := Color("c8a040")
const IVY := Color("4d7a38")
const IVY_D := Color("3a5e2a")
const GRASS := Color("6f8c46")
const SOIL := Color("7a6446")
const WATER := Color("4a7c96")
const CYPRESS := Color("2e4a2a")

const STEP_RISE := 0.28      # dış merdiven basamağı (STEP_H = 0,42 ve zıplama 0,66 m'nin altında)
const STEP_RUN := 0.36

var host: Node3D
var k := 0.5
var lod := 0
var dry := false
var id := ""
var rng := RandomNumberGenerator.new()
var latin := false
var temel := 0.0             # eğimli yerde yere değen kütlelerin aşağı uzadığı boy (host "temel"): alt köşede havada kalmaz
var yer := Callable()        # host "yer": arazi (yerel x, z → yerel y); dipteki ağaç ve ot buna basar
var stone: Color = STONE
var perches: Array = []
var climbs: Array = []
var top_y := 0.0             # en yüksek nokta (yerel, pivot dahil değil)
var off := Vector3.ZERO      # çıktı kaydırması (merkezi taban ortasına almak için)
var _wf: Array = []      # pencere çerçevesi (kutu)
var _wd: Array = []      # pencere karanlığı (kutu)
var _df: Array = []      # kemer çerçevesi (disk)
var _dd: Array = []      # kemer karanlığı (disk)
var _band: Array = []    # tuğla bantları
var _ivy: Array = []     # sarmaşık topakları
var _moss: Array = []    # ot / yosun yamaları
var _stone_bits: Array = []   # moloz taşları
var _tile_rows: Array = []    # kiremit mahya sıraları


func _init(h: Node3D, k_: float, lod_: int, id_: String, dry_ := false) -> void:
	host = h
	k = k_
	lod = lod_
	id = id_
	dry = dry_
	var sv := 1453
	if h != null and h.has_meta("tohum"):
		sv = int(h.get_meta("tohum"))
	rng.seed = sv * 7919 + hash(id_)
	latin = h != null and bool(h.get_meta("latin", false))
	if h != null:
		temel = float(h.get_meta("temel", 0.0))
		yer = h.get_meta("yer", Callable())
	var t := rng.randf_range(-0.07, 0.07)
	stone = STONE.lightened(t) if t > 0.0 else STONE.darkened(-t)


## Merkez kaydırması: sonraki bütün düğümler bu pivotun altına kurulur (taban ortası = yerel başlangıç).
func set_pivot(o: Vector3) -> void:
	off = o
	if dry or host == null:
		return
	var pv := Node3D.new()
	pv.position = o
	host.add_child(pv)
	host = pv


func S(v: float) -> float:
	return v * k


## Duvar yüksekliği: kütle k ile küçülür, ama kapı (2,2 m) sığsın diye en az hmin.
func Hs(v: float, hmin := 3.4) -> float:
	return maxf(v * k, hmin)


func detail() -> bool:
	return lod == 0 and not dry


func visible() -> bool:
	return not dry


# ---------------------------------------------------------------- ilkeller

## Katı kutu: taban ortası base, boyut size (lod ≥ 1: çarpışmasız görsel).
func sb(base: Vector3, size: Vector3, color: Color, pat := "", rot_y := 0.0) -> Node3D:
	top_y = maxf(top_y, base.y + size.y)
	if dry:
		return null
	if temel > 0.0 and base.y == 0.0:
		base.y -= temel
		size.y += temel
	var pos := Vector3(base.x, base.y + size.y * 0.5, base.z)
	if lod == 0:
		var body := Props.solid(host, size, pos, color, Vector3(0, rot_y, 0))
		if pat != "":
			Props.set_pattern(body, color, pat)
		return body
	var mi := Props.box(host, size, pos, color, Vector3(0, rot_y, 0))
	if pat != "":
		Props.set_pattern(mi, color, pat)
	return mi


## Dönmüş katı kutu (voussoir, eğik taş): merkez c, her eksende rot (derece).
func sr(c: Vector3, size: Vector3, color: Color, pat := "", rot := Vector3.ZERO) -> Node3D:
	top_y = maxf(top_y, c.y + size.length() * 0.5)
	if dry:
		return null
	if lod == 0:
		var body := Props.solid(host, size, c, color, rot)
		if pat != "":
			Props.set_pattern(body, color, pat)
		return body
	var mi := Props.box(host, size, c, color, rot)
	if pat != "":
		Props.set_pattern(mi, color, pat)
	return mi


## İç içe kurucu: pos / rot_y'deki alt yapı. İş bitince adopt(alt, pos, rot_y) ile perches / climbs devralınır.
func sub(sub_id: String, pos: Vector3, rot_y := 0.0) -> IstKB:
	var h: Node3D = null
	if not dry:
		h = Node3D.new()
		h.position = pos
		h.rotation_degrees = Vector3(0, rot_y, 0)
		host.add_child(h)
		for key in ["tohum", "latin"]:
			if host.has_meta(key):
				h.set_meta(key, host.get_meta(key))
	var s := IstKB.new(h, k, lod, sub_id, dry)
	s.rng.seed = rng.randi()
	return s


func adopt(s: IstKB, pos: Vector3, rot_y := 0.0) -> void:
	var rb := Basis(Vector3.UP, deg_to_rad(rot_y))
	for p: Vector3 in s.perches:
		perches.append(off + pos + rb * p)
	for c in s.climbs:
		climbs.append([off + pos + rb * (c[0] - s.off) + s.off * 0.0 + rb * s.off, off + pos + rb * (c[1] - s.off) + rb * s.off, c[2]])
	top_y = maxf(top_y, pos.y + s.top_y)


## Görsel kutu (çarpışmasız, süs). Denetimde "dekor" sayılır.
func vb(base: Vector3, size: Vector3, color: Color, pat := "", rot := Vector3.ZERO, center := false) -> MeshInstance3D:
	if dry:
		return null
	var pos := base if center else Vector3(base.x, base.y + size.y * 0.5, base.z)
	var mi := Props.box(host, size, pos, color, rot)
	if pat != "":
		Props.set_pattern(mi, color, pat)
	mi.set_meta("dekor", true)
	return mi


func vc(base: Vector3, r: float, h: float, color: Color, segs := 8, rot := Vector3.ZERO, top_r := -1.0, center := false) -> MeshInstance3D:
	if dry:
		return null
	var pos := base if center else Vector3(base.x, base.y + h * 0.5, base.z)
	var mi := Props.cyl(host, r, h, pos, color, rot, segs, top_r)
	mi.set_meta("dekor", true)
	return mi


func vball(pos: Vector3, r: float, color: Color, scl := Vector3.ONE, segs := 8) -> MeshInstance3D:
	if dry:
		return null
	var mi := Props.ball(host, r, pos, color, scl, segs)
	mi.set_meta("dekor", true)
	return mi


## Katı silindir (sütun, kule, kasnak): görünen ağın dışbükey kabuğu.
func sc(base: Vector3, r: float, h: float, color: Color, pat := "", segs := 10, top_r := -1.0) -> Node3D:
	top_y = maxf(top_y, base.y + h)
	if dry:
		return null
	if temel > 0.0 and base.y == 0.0 and top_r < 0.0:
		base.y -= temel
		h += temel
	var mi := Props.cyl(host, r, h, Vector3(base.x, base.y + h * 0.5, base.z), color, Vector3.ZERO, segs, top_r)
	if pat != "":
		Props.set_pattern(mi, color, pat)
	if lod == 0:
		Props.make_solid(mi)
	return mi


## Katı beşik çatı (üçgen prizma): w = genişlik, rise = yükseklik, len = boy. along_z: mahya z boyunca.
## base = çatı tabanının ortası. Dışbükey kabuk: çatı altı tam doludur, üstünde durulabilir.
func gable(base: Vector3, w: float, rise: float, len: float, color: Color, along_z := true, pat := "tiles") -> Node3D:
	top_y = maxf(top_y, base.y + rise)
	if dry:
		return null
	var mi := Props.prism(host, Vector3(w, rise, len), Vector3(base.x, base.y + rise * 0.5, base.z), color,
		Vector3.ZERO if along_z else Vector3(0, 90, 0))
	if pat != "":
		Props.set_pattern(mi, color, pat)
	if lod == 0:
		Props.make_solid(mi)
	return mi


## Dik üçgen prizma (tek eğimli çatı, rampa gövdesi): yükseklik +x tarafında artar (rot_y ile döner).
## base = taban dikdörtgeninin ortası; run (x), rise (y), depth (z).
func wedge(base: Vector3, run: float, rise: float, depth: float, color: Color, rot_y := 0.0, pat := "tiles") -> Node3D:
	if dry:
		return null
	var mi := MeshInstance3D.new()
	mi.mesh = wedge_mesh(run, rise, depth)
	mi.position = base
	mi.rotation_degrees = Vector3(0, rot_y, 0)
	mi.material_override = Props.mat(color, 0.0, false, pat)
	host.add_child(mi)
	if lod == 0:
		Props.make_solid(mi)
	return mi


static func wedge_mesh(run: float, rise: float, depth: float) -> ArrayMesh:
	var x0 := -run * 0.5
	var x1 := run * 0.5
	var z0 := -depth * 0.5
	var z1 := depth * 0.5
	var a0 := Vector3(x0, 0, z0)   # alçak uç
	var b0 := Vector3(x1, 0, z0)
	var c0 := Vector3(x1, rise, z0)
	var a1 := Vector3(x0, 0, z1)
	var b1 := Vector3(x1, 0, z1)
	var c1 := Vector3(x1, rise, z1)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tri(st, a0, c0, b0)   # arka uç
	_tri(st, a1, b1, c1)   # ön uç
	_tri(st, a0, b0, b1)
	_tri(st, a0, b1, a1)   # alt
	_tri(st, b0, c0, c1)
	_tri(st, b0, c1, b1)   # dik yüz
	_tri(st, a0, a1, c1)
	_tri(st, a0, c1, c0)   # eğim
	st.generate_normals()
	return st.commit()


static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	st.add_vertex(a)
	st.add_vertex(c)
	st.add_vertex(b)


## Dilimli kubbe ağı: gores dilim, her dilimin ortası çukur, kenarı (kaburga) hafif kabarık; vertex rengi dilimlere göre
## değişir (kurşun kaplama şeritleri).
static func dome_mesh(r: float, h: float, gores: int, rings: int, col_a: Color, col_b: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in gores:
		var t0 := TAU * float(j) / gores
		var t1 := TAU * float(j + 1) / gores
		var tm := (t0 + t1) * 0.5
		var col := col_a if j % 2 == 0 else col_b
		for i in rings:
			var p0 := PI * 0.5 * float(i) / rings
			var p1 := PI * 0.5 * float(i + 1) / rings
			var rr0 := r * cos(p0)
			var rr1 := r * cos(p1)
			var y0 := h * sin(p0)
			var y1 := h * sin(p1)
			var rib := 1.014
			var v00 := Vector3(rr0 * rib * cos(t0), y0, rr0 * rib * sin(t0))
			var v01 := Vector3(rr0 * rib * cos(t1), y0, rr0 * rib * sin(t1))
			var v0m := Vector3(rr0 * cos(tm), y0, rr0 * sin(tm))
			var v10 := Vector3(rr1 * rib * cos(t0), y1, rr1 * rib * sin(t0))
			var v11 := Vector3(rr1 * rib * cos(t1), y1, rr1 * rib * sin(t1))
			var v1m := Vector3(rr1 * cos(tm), y1, rr1 * sin(tm))
			if i == rings - 1:
				v10 = Vector3(0, y1, 0)
				v11 = v10
				v1m = v10
			for q in [[v00, v0m, v1m, v10], [v0m, v01, v11, v1m]]:
				var a: Vector3 = q[0]
				var b: Vector3 = q[1]
				var c: Vector3 = q[2]
				var d: Vector3 = q[3]
				_cv(st, a, c, b, col)
				if not c.is_equal_approx(d):
					_cv(st, a, d, c, col)
	st.generate_normals()
	return st.commit()


static func _cv(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, col: Color) -> void:
	if (b - a).cross(c - a).length_squared() < 1e-10:
		return
	for v in [a, c, b]:
		st.set_color(col)
		st.add_vertex(v)


## Kubbe: tabanı base'de, r yarıçap, h yükseklik. Kurşun dilimli, tepede taş kaide ve altın haç.
## Dönen: tepe noktası.
func dome(base: Vector3, r: float, h: float, gores := 12, cross_size := 1.2, tint := LEAD) -> Vector3:
	var apex := Vector3(base.x, base.y + h, base.z)
	top_y = maxf(top_y, apex.y + cross_size + 0.2)
	if dry:
		return apex
	var mi := MeshInstance3D.new()
	mi.mesh = dome_mesh(r, h, gores if lod < 2 else 8, 6 if lod == 0 else 3, tint.lightened(0.06), tint.darkened(0.10))
	var m := Props.mat(Color.WHITE).duplicate() as StandardMaterial3D
	m.vertex_color_use_as_albedo = true
	mi.material_override = m
	mi.position = base
	if tint == LEAD:
		mi.set_meta("gmodel_kat", "metal")      # kurşun: GorselDil ad aramasıyla kumaş sanıyordu
	host.add_child(mi)
	if lod == 0:
		Props.make_solid(mi)
	# tepe kaidesi ve haç
	sb(apex + Vector3(0, -0.12, 0), Vector3(0.5, 0.3, 0.5), STONE_D)
	cross(apex + Vector3(0, 0.18, 0), cross_size)
	return apex


## Bizans haçı: dikey gövde + yatay kol + alt kol (altın). Çarpışmasız süs.
func cross(base: Vector3, size: float) -> void:
	if dry or lod == 2 and size < 0.5:
		return
	vb(base, Vector3(0.1, size, 0.1), GOLD)
	vb(base + Vector3(0, size * 0.62, 0), Vector3(size * 0.55, 0.09, 0.09), GOLD)
	vb(base + Vector3(0, size * 0.3, 0), Vector3(size * 0.34, 0.08, 0.08), GOLD)


# ------------------------------------------------------- pencere ve kapı

static func face_basis(nrm: Vector3) -> Basis:
	var x := Vector3.UP.cross(nrm).normalized()
	return Basis(x, Vector3.UP, nrm)


## Kemerli dar pencere: yüzeye gömülü değil, 3-8 cm dışarıda (z-çakışması yok). base = pencere tabanı ortası.
func win(base: Vector3, nrm: Vector3, w: float, h: float, arch := true) -> void:
	if dry or lod > 0:
		return
	var bs := face_basis(nrm)
	_wf.append(Transform3D(bs * Basis.from_scale(Vector3(w + 0.26, h + 0.12, 0.04)), base + Vector3(0, h * 0.5, 0) + nrm * 0.02))
	_wd.append(Transform3D(bs * Basis.from_scale(Vector3(w, h, 0.04)), base + Vector3(0, h * 0.5, 0) + nrm * 0.045))
	if arch:
		var ax := Basis(bs.x, nrm, -Vector3.UP)
		var top := base + Vector3(0, h, 0)
		_df.append(Transform3D(ax * Basis.from_scale(Vector3((w + 0.26) * 0.5, 0.04, (w + 0.26) * 0.5)), top + nrm * 0.02))
		_dd.append(Transform3D(ax * Basis.from_scale(Vector3(w * 0.5, 0.04, w * 0.5)), top + nrm * 0.045))


## Tuğla bandı (cloisonné): duvara 3 cm yapışık ince şerit. Boyut size, taban ortası base.
func band(base: Vector3, size: Vector3) -> void:
	if dry or lod > 0:
		return
	_band.append(Transform3D(Basis.from_scale(size), base + Vector3(0, size.y * 0.5, 0)))


## Duvar çevresi boyunca tuğla bantları (4 yüz): merkez c (taban), yarı boyutlar hx, hz, bant yüksekliği y.
func band_ring(c: Vector3, hx: float, hz: float, y: float, thick := 0.14, skip_south := false) -> void:
	if dry or lod > 0:
		return
	band(c + Vector3(0, y, -hz - 0.03), Vector3(hx * 2.0 + 0.06, thick, 0.06))
	if not skip_south:
		band(c + Vector3(0, y, hz + 0.03), Vector3(hx * 2.0 + 0.06, thick, 0.06))
	band(c + Vector3(-hx - 0.03, y, 0), Vector3(0.06, thick, hz * 2.0))
	band(c + Vector3(hx + 0.03, y, 0), Vector3(0.06, thick, hz * 2.0))


## Kapı: kemerli ahşap kapı, mermer söve, eşik taşı (0,2 m; basamak). base = eşiğin duvar önündeki ortası.
func door(base: Vector3, nrm: Vector3, w := 1.5, h := 2.3) -> void:
	if dry:
		return
	var bs := face_basis(nrm)
	var right := bs.x
	# eşik taşı: alçak, katı
	var th := 0.2
	var rot := rad_to_deg(atan2(nrm.x, nrm.z))
	sb(base + nrm * 0.45, Vector3(w + 0.9, th, 0.9), STONE_D, "ashlar", rot)
	if lod > 0:
		return
	vb(base + nrm * 0.045 + Vector3(0, th, 0), Vector3(w + 0.5, h - th + 0.15, 0.06), MARBLE, "marble", Vector3(0, rot, 0))
	vb(base + nrm * 0.09 + Vector3(0, th, 0), Vector3(w, h - th, 0.06), WOOD_D, "wood", Vector3(0, rot, 0))
	# kemer başı
	var ax := Basis(right, nrm, -Vector3.UP)
	var mi := vc(base + nrm * 0.045 + Vector3(0, h + 0.15, 0), (w + 0.5) * 0.5, 0.06, MARBLE, 12, Vector3.ZERO, -1.0, true)
	if mi:
		mi.basis = ax
		mi.scale = Vector3.ONE
	var mi2 := vc(base + nrm * 0.09 + Vector3(0, h, 0), w * 0.5, 0.06, WOOD_D, 12, Vector3.ZERO, -1.0, true)
	if mi2:
		mi2.basis = ax
	# kanat ortası dikmesi ve demir halkalar
	vb(base + nrm * 0.13 + Vector3(0, th, 0), Vector3(0.05, h - th + w * 0.3, 0.04), WOOD, "", Vector3(0, rot, 0))
	for s in [-1.0, 1.0]:
		vb(base + nrm * 0.14 + right * s * 0.18 + Vector3(0, 1.1, 0), Vector3(0.1, 0.1, 0.03), DARK, "", Vector3(0, rot, 0))


# ------------------------------------------------------ merdiven ve yol

## Dış taş merdiven: dir yönünde yükselir (yatay birim vektör), taban base (en alçak basamağın ön kenarı). Her basamak
## yerden kapalı bir kütledir (altı boş değil). Dönen: [alt, ust] (zemin noktası, tepe noktası).
func stair(base: Vector3, dir: Vector3, width: float, height: float, color: Color, pat := "ashlar") -> Array:
	var n := int(ceil(height / STEP_RISE))
	var rise := height / n
	var rot := rad_to_deg(atan2(dir.x, dir.z))
	if not dry:
		for i in n:
			var hh := rise * (i + 1)
			var c := base + dir * (STEP_RUN * (i + 0.5))
			sb(Vector3(c.x, base.y, c.z), Vector3(width, hh, STEP_RUN), color.lightened(0.02 * (i % 2)), pat, rot)
	var alt := base - dir * 0.9
	var ust := base + dir * (STEP_RUN * n + 0.7) + Vector3(0, height, 0)
	return [alt, ust]


## Kenar boşluğu denetimi için: çatıya yürüyüş yolu kaydı.
func add_climb(alt: Vector3, ust: Vector3, tur: String) -> void:
	climbs.append([alt + off, ust + off, tur])


func add_perch(p: Vector3) -> void:
	perches.append(p + off)


func stair_run(height: float) -> float:
	return ceil(height / STEP_RISE) * STEP_RUN


# ------------------------------------------------------------- doğa ve süs

func tree_cypress(base: Vector3, h := 6.0) -> void:
	if dry:
		return
	if yer.is_valid() and base.y == 0.0:
		base.y = float(yer.call(base.x + off.x, base.z + off.z)) - 0.1
	# BİTKİ: ortak kit servisi (eski: iki koni)
	BitkiKit.ornek(host, "servi", base, h, mini(lod, 2), fposmod(base.x * 0.7 + base.z * 0.3, TAU))
	# gövde taban çarpışması: ince katı sütun
	if lod == 0:
		var body := StaticBody3D.new()
		body.position = base + Vector3(0, 1.0, 0)
		host.add_child(body)
		var sh := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.3
		cs.height = 2.0
		sh.shape = cs
		body.add_child(sh)


func tree_plane(base: Vector3, h := 7.0) -> void:
	if dry:
		return
	# BİTKİ: ortak kit çınarı (eski: silindir + beş top); rng çağrı sayısı korunur
	var yaw := 0.0
	for i in 4:
		yaw += rng.randf() + rng.randf() * 0.0
		rng.randf()
	BitkiKit.ornek(host, "cinar", base, h * 1.02, mini(lod, 2), fposmod(yaw, TAU))
	if lod == 0:
		var body := StaticBody3D.new()
		body.position = base + Vector3(0, 1.1, 0)
		host.add_child(body)
		var sh := CollisionShape3D.new()
		var cs := CylinderShape3D.new()
		cs.radius = 0.34
		cs.height = 2.2
		sh.shape = cs
		body.add_child(sh)


## Sarmaşık topağı (yassı yeşil top): duvara yapışık süs.
func ivy(pos: Vector3, r: float, scl := Vector3(1, 0.7, 1)) -> void:
	if dry or lod > 0:
		return
	_ivy.append(Transform3D(Basis.from_scale(scl * r), pos))


func grass_patch(pos: Vector3, sx: float, sz: float) -> void:
	if dry or lod > 0:
		return
	if yer.is_valid() and pos.y == 0.0:
		pos.y = float(yer.call(pos.x + off.x, pos.z + off.z)) + 0.01
	_moss.append(Transform3D(Basis.from_scale(Vector3(sx, 0.05, sz)), pos + Vector3(0, 0.025, 0)))


## Sarmaşık kümesi (birim yarıçap; duvara gömülü yarısı görünmez): tek tek sivri yapraklar, uçları aşağı sarkar. Eskisi üç yassı
## yaprak topağıydı: duvarda havada duran koyu çam dalı gibi okunuyordu.
static var _sarmasik_m: ArrayMesh

static func _sarmasik_ag() -> ArrayMesh:
	if _sarmasik_m != null:
		return _sarmasik_m
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 84:
		# küre yüzeyine yakın, eşit dağılan yerler (altın açı)
		var v := 1.0 - 2.0 * (i + 0.5) / 84.0
		var a := i * 2.39996
		var q := sqrt(1.0 - v * v)
		var nn := Vector3(cos(a) * q, v, sin(a) * q)
		var p := nn * r.randf_range(0.62, 1.05)
		var yan := Vector3.UP.cross(nn)
		yan = (yan if yan.length() > 0.2 else Vector3.RIGHT).normalized()
		var uc := (Vector3.DOWN + nn * r.randf_range(0.1, 0.7) + yan * r.randf_range(-0.6, 0.6)).normalized()
		yan = uc.cross(nn).normalized() if absf(uc.dot(nn)) < 0.98 else yan
		var b := r.randf_range(0.24, 0.4)
		var c0 := Color("2f4a24").lerp(Color("6f8e42"), clampf(0.45 + v * 0.35 + r.randf_range(-0.25, 0.25), 0.0, 1.0))
		c0.a = 0.97
		var kok := p - uc * b * 0.4 - nn * 0.03
		var sag := p + yan * b * 0.48
		var sol := p - yan * b * 0.48
		var uclu := p + uc * b * 0.75 - nn * 0.05
		var orta := p + nn * b * 0.14
		for t: Array in [[kok, sag, orta], [sag, uclu, orta], [uclu, sol, orta], [sol, kok, orta]]:
			var ny: Vector3 = (nn + ((t[0] as Vector3) + (t[1] as Vector3) - 2.0 * p) * 0.4 + Vector3.UP * 0.25).normalized()
			for w: Vector3 in t:
				st.set_color(c0.lightened(0.06) if w == orta else c0)
				st.set_normal(ny)
				st.add_vertex(w)
	_sarmasik_m = st.commit()
	_sarmasik_m.set_meta("bitki_kit", "sarmasik")
	return _sarmasik_m


## Moloz yığını (yürünür, katı): yarıçap r, tepe yüksekliği h. Basamak basamak yükselen kutu kümesi (alt kütle kapalı).
func rubble_heap(c: Vector3, r: float, h: float, color: Color) -> void:
	if dry:
		return
	var layers := maxi(2, int(ceil(h / 0.38)))
	top_y = maxf(top_y, c.y + h)
	if lod == 0:
		# çıkış yolu: iç içe kutular yalnız çarpışma (basamaklı kare piramit görünüyordu); görünen, aynı eğimde döküntü tümseği
		var body := StaticBody3D.new()
		body.name = "MolozCarp"
		host.add_child(body)
		for i in layers:
			var rr := r * (0.35 + 0.65 * float(layers - i) / layers)
			var hh := h * float(i + 1) / layers
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = Vector3(rr * 2.0, hh, rr * 2.0)
			cs.shape = bs
			cs.position = c + Vector3(0, hh * 0.5, 0)
			body.add_child(cs)
	_moloz_tumsek(c, r, h, layers, color)
	if lod > 0:
		return
	var taslar: Array = []
	for i in 7:
		var a := rng.randf() * TAU
		var d := r * rng.randf_range(0.7, 1.15)
		taslar.append(Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())) * Basis.from_scale(Vector3(rng.randf_range(0.25, 0.5), rng.randf_range(0.15, 0.3), rng.randf_range(0.25, 0.45))),
			c + Vector3(cos(a) * d, 0.12, sin(a) * d)))
	# yüzeyde düşmüş duvar taşları (surun döküntüsüyle aynı kaya)
	var r2 := RandomNumberGenerator.new()
	r2.seed = int(absf(c.x * 73.0 + c.z * 31.0 + r * 17.0 + h * 11.0)) + 5
	for i in int(20.0 + r * 16.0):
		var a := r2.randf() * TAU
		var ro := sqrt(r2.randf()) * 1.08
		var s := r2.randf_range(0.22, 0.52)
		var p := _moloz_nokta(ro, a, r, h, layers)
		taslar.append(Transform3D(Basis.from_euler(Vector3(r2.randf_range(-0.6, 0.6), r2.randf() * TAU, r2.randf_range(-0.6, 0.6))) * Basis.from_scale(Vector3(s * 1.3, s * 0.75, s)), c + p + Vector3(0, s * 0.08, 0)))
	_mm(host, IstSurlar.KULE.kaya_mesh(), load("res://scripts/world/ist/sur_gorunus.gd").kaya_tas_mat(), taslar)


## Tümseğin yüzeyi: ro 0 (tepe) … 1 (etek), a açı. Kesiti yuvarlak köşeli kare (çarpışma kutularını örter), eğimi basamakların ortası.
static func _moloz_nokta(ro: float, a: float, r: float, h: float, kat: int) -> Vector3:
	var ca := cos(a)
	var sa := sin(a)
	var g := r * ro / pow(pow(absf(ca), 3.2) + pow(absf(sa), 3.2), 1.0 / 3.2)
	return Vector3(ca * g, h * clampf((1.0 - ro) / 0.65 + 0.5 / kat, 0.0, 1.0), sa * g)


func _moloz_tumsek(c: Vector3, r: float, h: float, kat: int, color: Color) -> void:
	var nz := FastNoiseLite.new()
	nz.seed = int(absf(c.x * 13.0 + c.z * 29.0)) + 3
	nz.frequency = 0.55
	var na := 22 if lod == 0 else (14 if lod == 1 else 8)
	var ros: Array = [0.0, 0.2, 0.38, 0.52, 0.66, 0.8, 0.94, 1.08, 1.22] if lod < 2 else [0.0, 0.38, 0.8, 1.2]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in ros.size():
		for j in na:
			var a := TAU * j / na
			var p := _moloz_nokta(ros[i], a, r, h, kat)
			var w := smoothstep(0.0, 0.25, float(ros[i])) * smoothstep(1.25, 1.0, float(ros[i]))
			p.y += nz.get_noise_2d((c.x + p.x) * 2.2, (c.z + p.z) * 2.2) * 0.22 * w
			if i == ros.size() - 1:
				p.y = -0.12
			st.set_smooth_group(0)
			st.set_color(color)
			st.add_vertex(c + p)
	for i in ros.size() - 1:
		for j in na:
			var j2 := (j + 1) % na
			var o0 := i * na + j
			var o1 := i * na + j2
			for q: int in [o0, o1, o0 + na, o1, o1 + na, o0 + na]:
				st.add_index(q)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.name = "MolozTumsek"
	mi.mesh = st.commit()
	mi.material_override = load("res://scripts/world/ist/sur_gorunus.gd")._moloz_mat(Color("7d705c"))
	host.add_child(mi)


## Yağ kandili: bronz kâse, üç zincir, askı. `nrm` verilirse duvardan çıkan demir kola asılır (pos duvarın yüzünde, kâsenin
## yüksekliğinde); verilmezse kâse pos'ta bir rafın üstünde durur. Alev akşam ve gece yanar; ikona ve ayazma önündeki (`hep`)
## gündüz de yanar. Eskiden yalnız alev vardı: havada çıplak, gündüz de yanıyordu.
func lamp(pos: Vector3, scl := 1.0, nrm := Vector3.ZERO, hep := false) -> void:
	if dry or lod > 0:
		return
	var bronz := Color("6e5432")
	var p := pos + nrm * 0.24
	vc(p, 0.035 * scl, 0.055 * scl, bronz, 10, Vector3.ZERO, 0.075 * scl)
	vc(p + Vector3(0, 0.055 * scl, 0), 0.082 * scl, 0.012 * scl, bronz.lightened(0.12), 10)
	if nrm != Vector3.ZERO:
		var hal := p + Vector3(0, 0.36, 0)
		for i in 3:
			var a := TAU * i / 3.0 + 0.4
			var q := p + Vector3(cos(a) * 0.076 * scl, 0.06 * scl, sin(a) * 0.076 * scl)
			var y := hal - q
			var mi := vc((q + hal) * 0.5, 0.0035, y.length(), Color("4a3c28"), 4, Vector3.ZERO, -1.0, true)
			if mi != null:
				mi.quaternion = Quaternion(Vector3.UP, y.normalized())
		vball(hal, 0.014, bronz)
		vc(hal, 0.004, 0.16, Color("4a3c28"), 4)
		var rot := rad_to_deg(atan2(nrm.x, nrm.z))
		vb(pos + nrm * 0.13 + Vector3(0, 0.53, 0), Vector3(0.022, 0.022, 0.28), Color("2a2622"), "", Vector3(0, rot, 0), true)
		vb(pos + nrm * 0.012 + Vector3(0, 0.5, 0), Vector3(0.05, 0.16, 0.024), Color("2a2622"), "", Vector3(0, rot, 0), true)
	var al := p + Vector3(0, 0.05 * scl, 0)
	if hep:
		Flame.add(host, al, 0.07 * scl, 0.13 * scl)
	else:
		IstHalicKit.gece_alevi(host, al, 0.08 * scl, 0.15 * scl)


## Semantron: sundurma/duvar çıkmasından asılı tahta levha ve tokmak (Bizans çanı). Duvara yaslı, çarpışmasız.
func semantron(base: Vector3, nrm: Vector3) -> void:
	if dry or lod > 0:
		return
	var rot := rad_to_deg(atan2(nrm.x, nrm.z))
	vb(base + nrm * 0.35, Vector3(0.14, 0.14, 0.7), WOOD_D, "", Vector3(0, rot, 0), true)       # çıkma kirişi
	var bs := face_basis(nrm)
	vb(base + nrm * 0.65 + Vector3(0, -0.85, 0), Vector3(0.1, 1.5, 0.12), WOOD, "wood", Vector3(0, rot, 0), true)    # asılı levha
	vb(base + nrm * 0.65 + bs.x * 0.22 + Vector3(0, -0.9, 0), Vector3(0.05, 0.5, 0.05), WOOD_D, "", Vector3(0, rot, 0), true)   # tokmak
	for s in [-1.0, 1.0]:
		vb(base + nrm * 0.65 + Vector3(0, -0.12, 0) + bs.x * s * 0.0, Vector3(0.03, 0.2, 0.03), DARK, "", Vector3.ZERO, true)


# ---------------------------------------------------------- toplu çizim

static func _mm(host: Node3D, mesh: Mesh, mat: Material, xf: Array, shadow := true) -> void:
	if xf.is_empty():
		return
	var m := MultiMesh.new()
	m.transform_format = MultiMesh.TRANSFORM_3D
	m.mesh = mesh
	m.instance_count = xf.size()
	for i in xf.size():
		m.set_instance_transform(i, xf[i])
	var inst := MultiMeshInstance3D.new()
	inst.multimesh = m
	inst.material_override = mat
	inst.set_meta("dekor", true)
	if not shadow:
		inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(inst)


func flush() -> void:
	if dry or lod > 0:
		return
	var unit_box := BoxMesh.new()
	unit_box.size = Vector3.ONE
	var unit_cyl := CylinderMesh.new()
	unit_cyl.top_radius = 1.0
	unit_cyl.bottom_radius = 1.0
	unit_cyl.height = 1.0
	unit_cyl.radial_segments = 10
	unit_cyl.rings = 1
	var unit_ball := SphereMesh.new()
	unit_ball.radius = 1.0
	unit_ball.height = 2.0
	unit_ball.radial_segments = 6
	unit_ball.rings = 3
	_mm(host, unit_box, Props.mat(MARBLE, 0.0, false, "", false), _wf, false)
	_mm(host, unit_box, Props.mat(DARK, 0.0, false, "", false), _wd, false)
	_mm(host, unit_cyl, Props.mat(MARBLE, 0.0, false, "", false), _df, false)
	_mm(host, unit_cyl, Props.mat(DARK, 0.0, false, "", false), _dd, false)
	_mm(host, unit_box, Props.mat(BRICK, 0.0, false, "brick", false), _band)
	# BİTKİ: sarmaşık ortak kitten (yaprak kümesi; eski: yassı yeşil top)
	_mm(host, _sarmasik_ag(), BitkiKit.mat(), _ivy)
	_mm(host, unit_cyl, Props.mat(GRASS, 0.0, false, "", false), _moss, false)
	_mm(host, unit_box, Props.mat(Color("9b8c70"), 0.0, false, "rubble", false), _stone_bits)
	_mm(host, unit_box, Props.mat(TILE_D, 0.0, false, "", false), _tile_rows)
	_wf.clear()
	_wd.clear()
	_df.clear()
	_dd.clear()
	_band.clear()
	_ivy.clear()
	_moss.clear()
	_stone_bits.clear()
	_tile_rows.clear()


## Mahya taşı sırası: çatı sırtında boyunca ince kiremit sırası (süs).
func ridge(base: Vector3, len: float, along_z := true) -> void:
	if dry or lod > 0:
		return
	var bs := Basis.IDENTITY if along_z else Basis(Vector3.UP, deg_to_rad(90.0))
	_tile_rows.append(Transform3D(bs * Basis.from_scale(Vector3(0.22, 0.14, len)), base + Vector3(0, 0.05, 0)))
