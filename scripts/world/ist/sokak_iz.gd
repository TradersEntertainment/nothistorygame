extends Node3D
## Mahalle zemininin yakın ayrıntısı (izleyicinin çevresinde akışlı, çarpışmasız). class_name YOK: preload ile kullanılır.
## Zemin tek ton düz levhaydı: toprak yolda tekerlek izleri, döşemenin kenarında taşa yayılan toprak, sürülmüş bostan
## parselleri, sebze tarhları, kuru taş duvar, çalı ve yerleşik mahallenin otu/çakılı. Uzakta IstMahalleDoku'nun kutu
## ağı görünür (o ağ kameraya UZAK_BAS m'den yakınken silinir). SOKAKIZ0=1: kapalı

const HUCRE := 32.0
const YARICAP := 88.0
const UZAK_BAS := 60.0
const ZEMIN := preload("res://scripts/level/zemin.gd")

var md: Node3D                    # IstMahalleDoku
var sk: IstSokak
var _parca := {}                  # Vector2i → [[a, b, da, db, w, tur, s0]]
var _tarh := {}                   # Vector2i → [[c, hsh]]
var _dugum := {}                  # Vector2i → Node3D
var _disk := {}                   # Vector2i → [[c, r]]
var _son := 0.0
var _sira: Array = []

static var _mats: Array = []
static var _sablon: Array = []


static func acik() -> bool:
	return not OS.has_environment("SOKAKIZ0")


func kur(doku: Node3D, tarh: Dictionary) -> void:
	md = doku
	sk = doku.sk
	name = "SokakIz"
	add_to_group("zemin_ustu")
	for s: Dictionary in sk.streets:
		var tur := String(s["tur"])
		if tur == "basamak":
			continue
		var pl: PackedVector2Array = s["pts"]
		var yol := 0.0
		for i in pl.size() - 1:
			var a := pl[i]
			var b := pl[i + 1]
			var L := a.distance_to(b)
			if L < 0.05:
				continue
			var d := (b - a) / L
			var da := d if i == 0 else ((a - pl[i - 1]).normalized() + d).normalized()
			var db := d if i + 2 >= pl.size() else ((pl[i + 2] - b).normalized() + d).normalized()
			var n := maxi(1, ceili(L / 12.0))
			for q in n:
				var t0 := float(q) / n
				var t1 := float(q + 1) / n
				var m := a.lerp(b, (t0 + t1) * 0.5)
				var ck := Vector2i(floori(m.x / HUCRE), floori(m.y / HUCRE))
				if not _parca.has(ck):
					_parca[ck] = []
				_parca[ck].append([a.lerp(b, t0), a.lerp(b, t1), da if q == 0 else d, db if q == n - 1 else d, float(s["w"]), tur, yol + L * t0])
			yol += L
	for tk: Vector2i in tarh:
		for e: Array in tarh[tk]:
			var c: Vector2 = e[0]
			var ck := Vector2i(floori(c.x / HUCRE), floori(c.y / HUCRE))
			if not _tarh.has(ck):
				_tarh[ck] = []
			_tarh[ck].append(e)
	for z: Dictionary in sk.zemin_ek:
		var c: Vector2 = z["c"]
		var r := float(z["r"])
		for j in range(floori((c.y - r) / HUCRE), floori((c.y + r) / HUCRE) + 1):
			for i in range(floori((c.x - r) / HUCRE), floori((c.x + r) / HUCRE) + 1):
				var k := Vector2i(i, j)
				if not _disk.has(k):
					_disk[k] = []
				_disk[k].append([c, r])
	_mat(0)
	_sablonlar()


var _ortu_kuruldu := false

## Yerleşik mahallenin otu, çakılı, dalı (açık arazininki IstDunya'dan)
func _ortu() -> void:
	_ortu_kuruldu = true
	var yerlesik := ["carsi", "sik", "liman", "sur_dibi", "koy", "hipodrom", "saray"]
	var dunya := get_parent()
	while dunya != null and not dunya.has_method("_mah"):
		dunya = dunya.get_parent()
	if dunya != null and dunya.has_method("_mah"):
		ZEMIN.ortu_ekle(self, Rect2(-100000.0, -100000.0, 200000.0, 200000.0),
			func(x: float, z: float) -> float: return _y(x, z) if _tur(x, z) > 0 else IstGeo.h(x, z),
			func(x: float, z: float) -> Color: return Color("8a785c") if _tur(x, z) in [3, 4] else Color("6f7d48"),
			{"temas": false, "yogunluk": 0.75, "tas": 1.25, "cicek": 0.35, "tut": func(x: float, z: float) -> bool:
				return (String(dunya._mah(x, z).get("tur", "")) in yerlesik) and _tur(x, z) in [0, 3, 4, 5] and not dunya._sur_kusak(x, z)})


## Hücre türü: −1 ev/yasak, 0 boş, 1 taş döşeme, 2 kaldırım, 3 toprak, 4 savunma yolu, 5 avlu
func _tur(x: float, z: float) -> int:
	var i := floori((x - sk.x0) / IstSokak.G)
	var j := floori((z - sk.z0) / IstSokak.G)
	if i < 0 or j < 0 or i >= sk.nx or j >= sk.nz:
		return -1
	var k := j * sk.nx + i
	for d: Array in _disk.get(Vector2i(floori(x / HUCRE), floori(z / HUCRE)), []):
		if (d[0] as Vector2).distance_squared_to(Vector2(x, z)) < float(d[1]) * float(d[1]):
			return 2
	match sk.occ[k]:
		0: return 0
		1:
			var r := sk.rid[k]
			if r < 0:
				return 3
			return {"mese": 1, "yol": 2, "savunma": 4}.get(String(sk.streets[r]["tur"]), 3)
		2: return 3
		5: return 0
		6: return 5
	return -1


## Mahalle zemini ağının (2 m ızgara, hücre ortaları) yüzeyi
func _y(x: float, z: float) -> float:
	var G := IstSokak.G
	var fx := (x - sk.x0) / G - 0.5
	var fz := (z - sk.z0) / G - 0.5
	var i := floori(fx)
	var j := floori(fz)
	var u := fx - i
	var v := fz - j
	return lerpf(lerpf(_yk(i, j), _yk(i + 1, j), u), lerpf(_yk(i, j + 1), _yk(i + 1, j + 1), u), v)


## Sokak döşemesinin bu noktadaki yüksekliği, genel konumda; nokta döşemenin dışındaysa NAN (IstDunya.gorunen_y okur)
func yuzey_y(p: Vector3) -> float:
	var l := (md as Node3D).to_local(p)
	if _tur(l.x, l.z) <= 0:
		return NAN
	return md.to_global(Vector3(l.x, _y(l.x, l.z), l.z)).y


var _yb := {}
func _yk(i: int, j: int) -> float:
	var k := j * sk.nx + i
	var y = _yb.get(k)
	if y == null:
		y = md.zemin_y(k, sk.x0 + (i + 0.5) * IstSokak.G, sk.z0 + (j + 0.5) * IstSokak.G) + 0.012
		_yb[k] = y
	return y


func _exit_tree() -> void:
	if preload("res://scripts/acikdunya/emanet.gd").tasinir(self):
		return            # şehir sıradaki bölüme taşınıyor
	set_process(false)
	if GameState.autotest or OS.has_environment("SOKAKIZ1"):
		print("SOKAKIZ parca=%d tarh=%d kurulu=%d" % [_parca.size(), _tarh.size(), _dugum.size()])


func _process(dt: float) -> void:
	_son -= dt
	if not _ortu_kuruldu:
		_ortu()
	if _son <= 0.0:
		_son = 0.3
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		var p := to_local(cam.global_position)
		var c := Vector2(p.x, p.z)
		var m := Vector2i(floori(c.x / HUCRE), floori(c.y / HUCRE))
		var n := ceili(YARICAP / HUCRE)
		_sira.clear()
		for j in range(-n, n + 1):
			for i in range(-n, n + 1):
				var k := m + Vector2i(i, j)
				var u := ((Vector2(k) + Vector2(0.5, 0.5)) * HUCRE).distance_to(c)
				if u < YARICAP and not _dugum.has(k) and (_parca.has(k) or _tarh.has(k)):
					_sira.append([u, k])
		_sira.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
		for k: Vector2i in _dugum.keys():
			if ((Vector2(k) + Vector2(0.5, 0.5)) * HUCRE).distance_to(c) > YARICAP + HUCRE:
				(_dugum[k] as Node).queue_free()
				_dugum.erase(k)
		if _yb.size() > 40000:
			_yb.clear()
	# kare başına en çok ~2 ms
	var t0 := Time.get_ticks_usec()
	while not _sira.is_empty() and Time.get_ticks_usec() - t0 < 2000:
		var k: Vector2i = _sira.pop_front()[1]
		if not _dugum.has(k):
			_dugum[k] = _hucre(k)


func _hucre(ck: Vector2i) -> Node3D:
	var h := Node3D.new()
	h.position = Vector3((ck.x + 0.5) * HUCRE, 0, (ck.y + 0.5) * HUCRE)
	var ag := [[], [], []]           # her biri [köşe, renk, uv]
	for i in 3:
		ag[i] = [PackedVector3Array(), PackedColorArray(), PackedVector2Array()]
	for e: Array in _parca.get(ck, []):
		var w := float(e[4])
		var tur := String(e[5])
		var tas := tur in ["mese", "yol"]
		if w >= 2.4:
			_serit(ag[0], h.position, e, 0.0, 2.5 if w < 5.0 else 2.9, 0.38 if tas else 0.95, 4.0)
			if w > 6.0:
				_serit(ag[0], h.position, e, w * 0.24, 2.7, 0.24 if tas else 0.6, 4.4)
		for sd: float in [-1.0, 1.0]:
			_serit(ag[1], h.position, e, sd * (w * 0.5 + (0.12 if tas else 0.3)), 1.9 if tas else 1.5, 1.0 if tas else 0.55, 3.4)
	var xf := {}
	for e: Array in _tarh.get(ck, []):
		_oge(e, h.position, ag, xf)
	for i in 3:
		if (ag[i][0] as PackedVector3Array).is_empty():
			continue
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		var nn := PackedVector3Array()
		nn.resize((ag[i][0] as PackedVector3Array).size())
		nn.fill(Vector3.UP)
		arr[Mesh.ARRAY_VERTEX] = ag[i][0]
		arr[Mesh.ARRAY_NORMAL] = nn
		arr[Mesh.ARRAY_COLOR] = ag[i][1]
		arr[Mesh.ARRAY_TEX_UV] = ag[i][2]
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		var mi := MeshInstance3D.new()
		mi.mesh = am
		mi.material_override = _mat(i)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.set_meta("no_walk", true)
		h.add_child(mi)
	if xf.has("kati"):
		var bd := StaticBody3D.new()
		bd.name = "KuruDuvarKati"
		for e: Array in xf["kati"]:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = e[1]
			cs.shape = bs
			cs.transform = e[0]
			bd.add_child(cs)
		h.add_child(bd)
		xf.erase("kati")
	for s: int in xf:
		for m: Mesh in _sablon[s]:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = m
			mm.instance_count = (xf[s] as Array).size()
			for i in mm.instance_count:
				mm.set_instance_transform(i, xf[s][i])
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			mi.set_meta("no_walk", true)
			h.add_child(mi)
	add_child(h)
	return h


## Yol boyunca yere yatık şerit (1 m adım, enine 4 parça)
func _serit(ag: Array, o: Vector3, e: Array, kay: float, en: float, alfa: float, doku: float) -> void:
	var a: Vector2 = e[0]
	var b: Vector2 = e[1]
	var L := a.distance_to(b)
	var n := maxi(1, roundi(L / 1.5))
	var on: Array = []
	for i in n + 1:
		var t := float(i) / n
		var p := a.lerp(b, t)
		var d := (e[2] as Vector2).lerp(e[3], t).normalized()
		if i > 0 and i < n:
			d = (b - a) / L
		var y := Vector2(-d.y, d.x)
		var bu: Array = []
		for q in 5:
			var u := q / 4.0
			var w := p + y * (kay + (u - 0.5) * en)
			var ty := _tur(w.x, w.y)
			bu.append([Vector3(w.x - o.x, (_y(w.x, w.y) if ty > 0 else maxf(_y(w.x, w.y), IstGeo.h(w.x, w.y))) + 0.022, w.y - o.z), Vector2(u, (float(e[6]) + L * t) / doku), 0.0 if ty < 0 else alfa])
		if i > 0:
			for q in 4:
				for r: Array in [on[q], on[q + 1], bu[q + 1], on[q], bu[q + 1], bu[q]]:
					ag[0].append(r[0])          # `as` paketli dizinin KOPYASINI verir: üç katman da hiç çizilmiyordu
					ag[1].append(Color(1, 1, 1, r[2]))
					ag[2].append(r[1])
		on = bu


func _yama(ag: Array, o: Vector3, c: Vector2, aci: float, sz: Vector2, renk: Color, n: int) -> void:
	var P := func(i: int, j: int) -> Array:
		var w := c + (Vector2(float(i) / n - 0.5, float(j) / n - 0.5) * sz).rotated(aci)
		return [Vector3(w.x - o.x, maxf(IstGeo.h(w.x, w.y), _y(w.x, w.y) - 0.05) + 0.035, w.y - o.z), Vector2(float(i) / n, float(j) / n)]
	for j in n:
		for i in n:
			for r: Array in [P.call(i, j), P.call(i + 1, j), P.call(i + 1, j + 1), P.call(i, j), P.call(i + 1, j + 1), P.call(i, j + 1)]:
				ag[0].append(r[0])
				ag[1].append(renk)
				ag[2].append(r[1])


## Tarh, çalı, parsel, kuru duvar (aynı yer ve tohum: uzaktaki kutu ağıyla çakışır)
func _oge(e: Array, o: Vector3, ag: Array, xf: Dictionary) -> void:
	var c: Vector2 = e[0]
	var hsh := float(e[1])
	var y := IstGeo.h(c.x, c.y)
	var ekle := func(s: int, p: Vector2, yaw: float, k: Vector3) -> void:
		if s >= _sablon.size() or (_sablon[s] as Array).is_empty():
			return
		if not xf.has(s):
			xf[s] = []
		xf[s].append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(k), Vector3(p.x - o.x, IstGeo.h(p.x, p.y), p.y - o.z)))
	if hsh < 0.52:
		_yama(ag[2], o, c, -hsh * 23.0, Vector2(4.4, 4.0), Color("7a6248"), 2)
		ekle.call(int(hsh * 100.0) % 3, c, hsh * 23.0, Vector3.ONE)
	elif hsh < 0.62:
		for r in 3:
			var q := c + Vector2((r - 1) * 0.95, (r % 2) * 0.7).rotated(-hsh * 23.0)
			var s := 0.8 + 0.4 * fposmod(hsh * 91.0 + r * 0.37, 1.0)
			ekle.call(4, q, hsh * 40.0 + r * 2.1, Vector3(s, s, s))
	else:
		var bp := roundf(hsh * 7.0) * 0.08
		var t := fposmod(hsh * 37.0, 1.0)
		if t < 0.5:
			_yama(ag[2], o, c, -bp, Vector2(6.2, 5.8), Color(["7a6248", "82694a", "6e583e", "866e50", "725f42", "7a6a4a"][int(t * 8.0) % 6]), 3)
		elif t < 0.78:
			_duvar(Vector2(c.x, c.y + 2.6), bp, Vector3(1, 1, 1), o, xf)
			_duvar(Vector2(c.x + 2.6, c.y), bp + PI * 0.5, Vector3(0.9, 0.95, 1), o, xf)
			ekle.call(5, c + Vector2(-1.5, 1.6), hsh * 50.0, Vector3.ONE)
		else:
			var d := Vector2(0, 1).rotated(-(bp + 0.6))
			_serit(ag[1], o, [c - d * 3.2, c + d * 3.2, d, d, 1.4, "sokak", hsh * 90.0], 0.0, 1.9, 0.75, 3.4)
			for r in 3:
				ekle.call(5 if r != 1 else 4, c + Vector2((r - 1) * 1.7 + 1.6, (r % 2) * 1.3 - 0.6), hsh * 70.0 + r, Vector3.ONE * (0.8 + 0.2 * r))


## Kuru taş duvar dört parçada kurulur: her parça kendi zeminine oturur, eğimi izler (tek parçayken eğimde bir ucu havada,
## öbürü toprakta kalıyordu). Çarpışması var (içinden geçiliyordu).
const DUVAR_BOY := 5.8
const DUVAR_N := 4

static func duvar_parca(p: Vector2, yaw: float, boy: float) -> Array:
	var out: Array = []
	var d := Vector2(cos(yaw), -sin(yaw))
	var L := boy / DUVAR_N
	for j in DUVAR_N:
		var a := p + d * (-boy * 0.5 + j * L)
		var b := a + d * L
		var ya := IstGeo.h(a.x, a.y)
		var yb := IstGeo.h(b.x, b.y)
		var m := (a + b) * 0.5
		# yamultma: taş yüzleri dik kalır, sıra eğimi izler
		out.append(Transform3D(Basis(Vector3(d.x, (yb - ya) / L, d.y), Vector3.UP, Vector3(-d.y, 0.0, d.x)), Vector3(m.x, (ya + yb) * 0.5, m.y)))
	return out


func _duvar(p: Vector2, yaw: float, k: Vector3, o: Vector3, xf: Dictionary) -> void:
	var l := duvar_parca(p, yaw, DUVAR_BOY * k.x)
	if not xf.has("kati"):
		xf["kati"] = []
	for j in l.size():
		var t: Transform3D = l[j]
		var s := 3 if j == 0 else 5 + j
		if not xf.has(s):
			xf[s] = []
		xf[s].append(Transform3D(t.basis * Basis.from_scale(k), t.origin - o))
		var L := DUVAR_BOY * k.x / DUVAR_N
		xf["kati"].append([Transform3D(Basis(Vector3.UP, yaw), t.origin - o + Vector3(0, 0.34 * k.y, 0)), Vector3(L, 0.7 * k.y, 0.46)])


# ---------------------------------------------------------------- malzeme ve şablonlar

## 0 tekerlek izi, 1 yol kenarı toprağı, 2 sürülmüş parsel
static func _mat(i: int) -> StandardMaterial3D:
	if _mats.is_empty():
		for t in 3:
			var m := StandardMaterial3D.new()
			m.albedo_texture = _doku(t)
			m.vertex_color_use_as_albedo = true
			m.vertex_color_is_srgb = true
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
			m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
			m.roughness = 1.0
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.render_priority = -6 + t
			_mats.append(m)
	return _mats[i]


static func _doku(t: int) -> ImageTexture:
	var W := 96 if t < 2 else 128
	var H := 192 if t < 2 else 128
	var nz := FastNoiseLite.new()
	nz.seed = 1453 + t
	nz.frequency = 1.0
	nz.fractal_octaves = 3
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		var v := (y + 0.5) / H
		var cv := cos(v * TAU)
		var sv := sin(v * TAU)
		for x in W:
			var u := (x + 0.5) / W
			# v yönünde dikişsiz gürültü
			var g := nz.get_noise_3d(u * 5.0, cv * 1.6, sv * 1.6) * 0.5 + 0.5
			var ince := nz.get_noise_3d(u * 26.0 + 40.0, cv * 9.0, sv * 9.0) * 0.5 + 0.5
			var c := Color(0.50, 0.42, 0.32)
			var a := 0.0
			if t == 0:
				var kay := nz.get_noise_2d(cv * 0.8 + 7.0, sv * 0.8) * 0.05
				var iz := 0.0
				var sirt := 0.0
				for rc: float in [0.24, 0.76]:
					var d := absf(u - rc - kay)
					iz = maxf(iz, exp(-pow(d / 0.045, 2.0)))
					sirt = maxf(sirt, exp(-pow((d - 0.095) / 0.035, 2.0)))
				var orta := exp(-pow((u - 0.5) / 0.13, 2.0)) * smoothstep(0.45, 0.75, ince)
				c = c.lerp(Color(0.25, 0.20, 0.15), iz).lerp(Color(0.62, 0.53, 0.41), sirt * 0.8).lerp(Color(0.36, 0.30, 0.22), orta * 0.7)
				a = maxf(maxf(iz * 0.85, sirt * 0.6), orta * 0.5) * (0.45 + 0.75 * g)
			elif t == 1:
				var can := smoothstep(0.0, 0.4, u) * smoothstep(1.0, 0.6, u)
				a = smoothstep(0.42, 0.72, can * 0.85 + (g - 0.5) * 0.9 + (ince - 0.5) * 0.35) * 0.95 * smoothstep(0.0, 0.08, can)
				c = c.darkened(0.12).lerp(Color(0.58, 0.50, 0.39), g * 0.6)
				if ince > 0.72:
					c = Color(0.62, 0.58, 0.50)
				elif ince < 0.3:
					c = c.darkened(0.25)
			else:
				var kn := minf(minf(u, 1.0 - u), minf(v, 1.0 - v))
				a = smoothstep(0.03, 0.17, kn + (g - 0.5) * 0.16)
				var kar := sin((v + (g - 0.5) * 0.02) * TAU * 9.0) * 0.5 + 0.5
				c = Color(0.62, 0.62, 0.62).lerp(Color(1, 1, 1), kar)
				c = c.darkened((1.0 - ince) * 0.35)
			c.a = clampf(a, 0.0, 1.0)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _bitki_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	return m


## 0-2 sebze tarhı (lahana, pırasa, bakla), 3 kuru taş duvar (5,8 m), 4 çalı, 5 kuru ot
static func _sablonlar() -> void:
	if not _sablon.is_empty():
		return
	var bm := _bitki_mat()
	for t in 3:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for r in 3:
			_sirt(st, (r - 1) * 1.0, 3.1, r * 7 + t)
			var n := [7, 14, 9][t] as int
			for i in n:
				var h := fposmod(sin(i * 12.9 + r * 41.0 + t * 7.0) * 4375.5, 1.0)
				if h < 0.08:
					continue      # sökülmüş
				_sebze(st, t, Vector3(-1.45 + 2.9 * (i + 0.5) / n + (h - 0.5) * 0.08, 0.13, (r - 1) * 1.0 + (h - 0.5) * 0.12), 0.8 + h * 0.4, h * TAU)
		st.set_material(bm)
		_sablon.append([st.commit()])
	var duvar: Array = []
	var yari := DUVAR_BOY / DUVAR_N * 0.5
	for j in DUVAR_N:
		var sd := SurfaceTool.new()
		sd.begin(Mesh.PRIMITIVE_TRIANGLES)
		var rn := RandomNumberGenerator.new()
		rn.seed = 53 + j * 11
		for kat in 3:
			var x := -yari
			while x < yari - 0.05:
				var b := minf(rn.randf_range(0.26, 0.56), yari + 0.04 - x)
				if kat == 2 and rn.randf() < 0.16:
					x += b
					continue
				_tas(sd, Vector3(x + b * 0.5, 0.11 + kat * 0.235, rn.randf_range(-0.04, 0.04)), Vector3(b * 1.06, rn.randf_range(0.25, 0.31), rn.randf_range(0.4, 0.52) - kat * 0.05),
					Color("847b6b").darkened(rn.randf() * 0.24).lightened(rn.randf() * 0.08), rn)
				x += b
		for i in 2 + j % 2:      # dibine düşmüş taşlar
			var s := rn.randf_range(0.12, 0.24)
			_tas(sd, Vector3(rn.randf_range(-yari, yari), s * 0.3, rn.randf_range(0.3, 0.6) * (1 if i % 2 == 0 else -1)), Vector3(s, s * 0.7, s * 1.1), Color("7d7464"), rn)
		sd.set_material(_bitki_mat())
		duvar.append([sd.commit()])
	_sablon.append(duvar[0])
	for e: Array in [["ortu_cali_1", 0.95], ["ortu_kuru_ot_tutami", 0.5]]:
		var ags: Array = []
		if GModel.acik() and GModel.var_mi(String(e[0])):
			ags = GModel.pismis_ag(String(e[0]), {"uyum": "boy", "boy": float(e[1]), "kat": "bitki", "gomme": 0.05, "doygunluk": 0.58, "ton": Color(0.82, 0.8, 0.74)}, false)
		for ag: ArrayMesh in ags:
			for si in ag.get_surface_count():
				var m := ag.surface_get_material(si) as BaseMaterial3D
				if m:
					m.emission_enabled = false
		_sablon.append(ags)
	for j in range(1, DUVAR_N):          # 6, 7, 8: duvarın öbür parçaları
		_sablon.append(duvar[j])


static func _uc(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ca: Color, cb: Color, cc: Color, n: Vector3) -> void:
	st.set_normal(n)
	for q: Array in [[a, ca], [b, cb], [c, cc]]:
		st.set_color(q[1])
		st.add_vertex(q[0])


## Kabartılmış toprak sırtı (x boyunca, uçları sönen)
static func _sirt(st: SurfaceTool, z: float, boy: float, tohum: int) -> void:
	var col := Color("6b543c")
	var P := func(i: int, q: int) -> Vector3:
		var t := i / 12.0
		var uc := sin(PI * clampf(t, 0.0, 1.0))
		var k := pow(uc, 0.35)
		var g := fposmod(sin(i * 7.7 + q * 3.1 + tohum) * 917.3, 1.0) - 0.5
		var a := PI * q / 4.0
		return Vector3((t - 0.5) * boy, -0.02 + sin(a) * (0.17 + g * 0.05) * k, z + cos(a) * (0.33 + g * 0.06) * k)
	for i in 12:
		for q in 4:
			var a: Vector3 = P.call(i, q)
			var b: Vector3 = P.call(i + 1, q)
			var c: Vector3 = P.call(i + 1, q + 1)
			var d: Vector3 = P.call(i, q + 1)
			var n := Vector3(0, sin(PI * (q + 0.5) / 4.0) + 0.3, cos(PI * (q + 0.5) / 4.0)).normalized()
			var k := col.darkened(0.12 * fposmod(sin(i * 5.3 + q * 9.1 + tohum) * 77.7, 1.0))
			_uc(st, a, b, c, k, k, k, n)
			_uc(st, a, c, d, k, k, k, n)


## t: 0 lahana (açık rozet), 1 pırasa (dik yaprak), 2 bakla (dallı öbek)
static func _sebze(st: SurfaceTool, t: int, p: Vector3, k: float, yon: float) -> void:
	var yaprak := func(kok: Vector3, a: float, boy: float, en: float, kalk: float, sark: float, c0: Color, c1: Color) -> void:
		var d := Vector3(cos(a), 0, sin(a))
		var y := Vector3(-d.z, 0, d.x) * en * 0.5
		var m := kok + d * boy * 0.55 * cos(kalk) + Vector3.UP * boy * 0.55 * sin(kalk)
		var u := m + d * boy * 0.5 * cos(sark) + Vector3.UP * boy * 0.5 * sin(sark)
		var n := (Vector3.UP + d * 0.35).normalized()
		_uc(st, kok, m - y, m + y, c0, c1, c1, n)
		_uc(st, m - y, u, m + y, c1, c1.lightened(0.1), c1, n)
	match t:
		0:
			for i in 11:
				var ic := i >= 6
				yaprak.call(p, yon + i * 2.4, (0.2 if not ic else 0.13) * k, (0.17 if not ic else 0.13) * k, 0.45 if not ic else 1.1, 0.1 if not ic else 1.5,
					Color("76865a"), Color("5f7a4e") if not ic else Color("8d9c68"))
		1:
			for i in 6:
				yaprak.call(p, yon + i * 1.05, 0.42 * k, 0.045 * k, 1.25, 0.25 + 0.2 * (i % 3), Color("a8ad84"), Color("4d6b45"))
		_:
			for i in 14:
				var a := yon + i * 2.4
				var kok := p + Vector3(cos(a) * 0.05, 0.03 + 0.024 * i, sin(a) * 0.05) * k
				yaprak.call(kok, a, 0.17 * k, 0.09 * k, 0.5, -0.2, Color("5a6b3a"), Color("67803f").darkened(0.1 * (i % 3)))


## Yuvarlatılmış kaba taş (6 yüz × 2 × 2)
static func _tas(st: SurfaceTool, m: Vector3, boy: Vector3, col: Color, rn: RandomNumberGenerator) -> void:
	var b := Basis.from_euler(Vector3(rn.randf_range(-0.06, 0.06), rn.randf_range(-0.12, 0.12), rn.randf_range(-0.07, 0.07)))
	var tohum := rn.randf() * 100.0
	var P := func(c: Vector3) -> Vector3:
		var uc := absf(c.x) + absf(c.y) + absf(c.z)
		var s := 1.0 if uc < 1.5 else (0.94 if uc < 2.5 else 0.83)
		s += (fposmod(sin(c.x * 12.7 + c.y * 31.1 + c.z * 57.3 + tohum) * 4375.5, 1.0) - 0.5) * 0.13
		return m + b * (c * s * boy * 0.5)
	for ek in 3:
		var u := Vector3.ZERO
		var v := Vector3.ZERO
		var n := Vector3.ZERO
		n[ek] = 1.0
		u[(ek + 1) % 3] = 1.0
		v[(ek + 2) % 3] = 1.0
		for s: float in [-1.0, 1.0]:
			for i in 2:
				for j in 2:
					var q: Array = []
					for w: Vector2 in [Vector2(i - 1, j - 1), Vector2(i, j - 1), Vector2(i, j), Vector2(i - 1, j)]:
						q.append(n * s + u * w.x + v * w.y)
					var nn: Vector3 = b * ((q[0] + q[1] + q[2] + q[3]) * 0.25 + n * s * 0.6).normalized()
					var k := col.darkened(0.18 if n.y * s < -0.5 else 0.0)
					var a: Vector3 = P.call(q[0])
					var c: Vector3 = P.call(q[2])
					_uc(st, a, P.call(q[1]), c, k, k, k, nn)
					_uc(st, a, c, P.call(q[3]), k, k, k, nn)
