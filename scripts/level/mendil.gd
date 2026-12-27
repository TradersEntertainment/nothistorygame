extends MeshInstance3D
## HALAYBAŞININ MENDİLİ: elde bir ucundan tutulan, yaylı ızgarayla (Verlet) sallanan gerçek kumaş. Eskiden kola yapışık düz kırmızı
## kutuydu. Köşesi her karede avucun yerine bağlanır; kalanı yerçekimiyle sarkar, kol sallanınca geride kalıp dalgalanır, kola ve
## başa girmez. Kişinin çocuğudur ama dünya uzayında çizilir (top_level). class_name YOK: preload ile
##   var m := preload("res://scripts/level/mendil.gd").new();  m.kisi = p;  p.add_child(m)

const N := 7                # kenar başına düğüm
const BOY := 0.32           # mendilin kenarı (m)
const TUR := 4              # bağ düzeltme turu

var kisi: Node3D = null
var _p := PackedVector3Array()
var _e := PackedVector3Array()
var _bag: Array = []        # [i, j, boy]
var _uv := PackedVector2Array()
var _idx := PackedInt32Array()
var _t := 0.0
var _dt := 0.0
var _ag := ArrayMesh.new()

static var _mal: StandardMaterial3D = null


func _ready() -> void:
	name = "Mendil"
	top_level = true
	global_transform = Transform3D.IDENTITY
	set_meta("no_bake", true)
	set_meta("is_golgesiz", true)   # elde sallanır: yere temas gölgesi düşürmez
	mesh = _ag
	material_override = _malzeme()
	var a := BOY / (N - 1)
	for y in N:
		for x in N:
			_uv.append(Vector2(float(x), float(y)) / (N - 1))
			if x < N - 1:
				_bag.append([y * N + x, y * N + x + 1, a])
			if y < N - 1:
				_bag.append([y * N + x, (y + 1) * N + x, a])
			if x < N - 1 and y < N - 1:
				_bag.append([y * N + x, (y + 1) * N + x + 1, a * sqrt(2.0)])
				_bag.append([y * N + x + 1, (y + 1) * N + x, a * sqrt(2.0)])
				var q := y * N + x
				_idx.append_array([q, q + 1, q + N, q + 1, q + N + 1, q + N])
	_kur(_el()[1])
	_ciz()


## [bilek, avuç, dirsek, baş] dünya uzayında
func _el() -> Array:
	var r = kisi.get("rig") if is_instance_valid(kisi) else null
	if r == null or r.arm_l == null:
		return [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.INF]
	var d: Node3D = r.elbow_l if r.elbow_l else r.arm_l
	var bilek: Vector3 = d.to_global(d.get_meta("hand", Vector3(0, -0.3, 0)))
	var avuc := bilek
	var gd: Node = kisi.get_node_or_null("GDeri")
	if gd and gd.has_method("avuc"):
		var av: Array = gd.avuc("l")
		if (av[1] as Vector3).is_finite():
			bilek = av[0]
			avuc = av[1]
	var bas: Vector3 = (r.head as Node3D).global_position + Vector3(0, 0.10, 0) if r.head else Vector3.INF
	return [bilek, avuc, d.global_position, bas]


## Köşesinden sarkan başlangıç hâli
func _kur(o: Vector3) -> void:
	_p.resize(N * N)
	var a := BOY / (N - 1)
	for y in N:
		for x in N:
			_p[y * N + x] = o + Vector3((x - y) * a * 0.45, -(x + y) * a * 0.75, 0.012 * sin(x * 1.7 + y * 1.1))
	_e = _p.duplicate()


## Derinin (g_deri.gd) el kemikleri çizimden hemen önce son yerine konur; süreç adımında okunan avuç kolun ham, aşağı sarkık
## yeriydi (mendil kalçada duruyordu). Bağlantı her karede yeniden kurulur: sıranın sonunda, deriden sonra çalışır.
func _process(dt: float) -> void:
	_dt += dt
	if is_instance_valid(kisi) and is_visible_in_tree() and not RenderingServer.frame_pre_draw.is_connected(_son):
		RenderingServer.frame_pre_draw.connect(_son, CONNECT_ONE_SHOT)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(_son):
		RenderingServer.frame_pre_draw.disconnect(_son)


func _son() -> void:
	var dt := _dt
	_dt = 0.0
	if not is_instance_valid(kisi) or not is_inside_tree():
		return
	var el := _el()
	var o: Vector3 = el[1]
	if not o.is_finite():
		return
	if _p[0].distance_squared_to(o) > 0.6:      # sahne kesmesi: kişi başka yere kondu
		_kur(o)
	_t += dt
	var kalan := minf(dt, 0.05)
	while kalan > 0.0005:
		var h := minf(kalan, 1.0 / 60.0)
		_adim(h, o, el)
		kalan -= h
	_ciz()


func _adim(h: float, o: Vector3, el: Array) -> void:
	var son := pow(0.12, h)          # hava direnci
	var ruz := Vector3(sin(_t * 2.3), 0.0, cos(_t * 1.7)) * 0.7
	for i in range(1, _p.size()):
		var c := _p[i]
		var dal := ruz * (1.0 + 0.8 * sin(_t * 9.0 + i * 0.9))
		_p[i] = c + (c - _e[i]) * son + (Vector3(0, -7.5, 0) + dal) * h * h
		_e[i] = c
	_p[0] = o
	_e[0] = o
	for tur in TUR:
		for b: Array in _bag:
			var i: int = b[0]
			var j: int = b[1]
			var f := _p[j] - _p[i]
			var u := f.length()
			if u < 0.00001:
				continue
			f *= (u - float(b[2])) / u
			if i == 0:
				_p[j] -= f
			else:
				_p[i] += f * 0.5
				_p[j] -= f * 0.5
	# Ön kol ve baş: kumaş içlerinden geçmez
	var a: Vector3 = el[2]
	var kol: Vector3 = (el[0] as Vector3) - a
	var kk := maxf(kol.length_squared(), 0.0001)
	var bas: Vector3 = el[3]
	for i in range(3, _p.size()):
		var q := a + kol * clampf((_p[i] - a).dot(kol) / kk, 0.0, 1.0)
		var f := _p[i] - q
		var u := f.length()
		if u < 0.06 and u > 0.0001:
			_p[i] = q + f * (0.06 / u)
		if bas.is_finite():
			f = _p[i] - bas
			u = f.length()
			if u < 0.17 and u > 0.0001:
				_p[i] = bas + f * (0.17 / u)


func _ciz() -> void:
	var n := PackedVector3Array()
	n.resize(_p.size())
	for y in N:
		for x in N:
			var sx := _p[y * N + mini(x + 1, N - 1)] - _p[y * N + maxi(x - 1, 0)]
			var sy := _p[mini(y + 1, N - 1) * N + x] - _p[maxi(y - 1, 0) * N + x]
			var c := sy.cross(sx)
			n[y * N + x] = c.normalized() if c.length_squared() > 1e-12 else Vector3.UP
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = _p
	d[Mesh.ARRAY_NORMAL] = n
	d[Mesh.ARRAY_TEX_UV] = _uv
	d[Mesh.ARRAY_INDEX] = _idx
	_ag.clear_surfaces()
	_ag.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, d)


## Kırmızı basma: kenarında beyaz çizgi, içinde seyrek beyaz benek
static func _malzeme() -> StandardMaterial3D:
	if _mal:
		return _mal
	var g := 128
	var im := Image.create(g, g, true, Image.FORMAT_RGB8)
	for y in g:
		for x in g:
			var k := mini(mini(x, y), mini(g - 1 - x, g - 1 - y))
			var c := Color("c4202b")
			if k >= 7 and k <= 9 or k == 13:
				c = Color("f3e6dc")
			elif k > 20:
				var s := Vector2(fposmod(x + (12.0 if int(y / 12.0) % 2 == 0 else 0.0), 24.0) - 12.0, fposmod(float(y), 12.0) - 6.0)
				if s.length() < 2.3:
					c = Color("f3e6dc")
			if (x + y) % 2 == 0:
				c = c.darkened(0.05)
			im.set_pixel(x, y, c)
	im.generate_mipmaps()
	_mal = StandardMaterial3D.new()
	_mal.albedo_texture = ImageTexture.create_from_image(im)
	_mal.roughness = 0.9
	_mal.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _mal
