extends Node3D
## KIYI: denize açılan zemin levhasının gerçek kıyısı: suya inen, dibe kadar süren görünür ve KATI arazi (altından geçilmez, yüzen çıkar), su
## çizgisinde ıslak kum ve köpük (kiyi_zemin), taş, kaya, saz ve yüzme (player/su.gd). Bölüm yalnız su çizgisini ve sınırı verir.
##   var k := (load("res://scripts/level/kiyi.gd") as GDScript).call("kur", self, {"alan": [Rect2(-93, 4.5, 57, 64.5)], "hat": [Vector2(-65, 8), …]})
##   k.y(x, z) -> zeminin yüksekliği, alanın dışında NAN (asker, siper, ot buna oturur) · KIYI.temel(…): surun, rıhtımın suya inen katı taş ayağı

const AYAR := {
	"alan": [],                        # Rect2 (x, z) dizisi (ev sahibinin yereli): arazinin kurulduğu yerler; kenarları birbirine değebilir
	"hat": [],                         # su çizgisi (Vector2: x, z); iki ucu alanın dışına taşsın
	"deniz": Vector2(-1, 0),           # deniz ne yanda
	"su_y": -1.6,
	"kara": 0.0,                       # yamacın üstündeki zemin: sayı ya da (x, z) -> y
	"sev": 9.0,                        # üst zeminden su çizgisine inen yamacın eni (m): sayı ya da (x, z) -> m
	"egim": 0.34,                      # su altında dibin inişi
	"dip": -6.5,
	"adim": 1.0,                       # ızgara (m)
	"kivrim": 1.1,                     # su çizgisinin doğal girinti çıkıntısı (m)
	"puruz": 0.09,                     # yamacın tümseği (m)
	"esik": 0.17,                      # suyun yediği alçak eşiğin yarı boyu (m); 0: düz kumsal
	"dunya": Callable(),               # (x, z) -> komşu arazinin görünen yüksekliği: sınırda ona kaynaşır
	"kaynas": Callable(),              # (x, z) -> 0..1 ne kadar komşu (1: tam onun yüksekliği)
	"kuru": Color("5f5139"), "yamac": Color("57492f"), "islak": Color("4a3d2b"),
	"komsu_renk": Color("5a4a34"),     # kaynaşılan arazinin rengi
	"tas": 0.10,                       # yamaçta metrekareye düşen taş
	"kaya": 0,                         # su çizgisinde iri (katı) kaya sayısı
	"saz": 0,                          # su kenarında saz öbeği
	"bos": Callable(),                 # (x, z) -> true: oraya taş, saz konmaz (kapı önü, merdiven ayağı)
	"ot": true,
	"su": {},                          # su.gd ayarının üstüne yazılacaklar; null: yüzme kurulmaz (bölümün kendi suyu var)
	"tohum": 7,
}

var ayar := {}
var su: Node                           # player/su.gd
var _hat := PackedVector2Array()
var _cokgen := PackedVector2Array()
var _izg: Array = []                   # {r, nx, nz, dx, dz, h, d, kes}
var _nz := FastNoiseLite.new()
var _nk := FastNoiseLite.new()         # su çizgisinin girintisi: ızgaradan kısa dalgası yok


static func kur(host: Node, p_ayar: Dictionary) -> Node3D:
	var k: Node3D = (load("res://scripts/level/kiyi.gd") as GDScript).new()
	k.name = "Kiyi"
	k.set("ayar", (AYAR as Dictionary).merged(p_ayar, true))
	k.call("_hazirla")
	host.add_child(k)
	return k


func _hazirla() -> void:
	_hat = PackedVector2Array(ayar["hat"])
	_nz.seed = int(ayar["tohum"])
	_nz.frequency = 0.05
	_nk.seed = int(ayar["tohum"])
	_nk.frequency = 0.08
	_nk.fractal_octaves = 2
	var d: Vector2 = (ayar["deniz"] as Vector2).normalized() * 4000.0
	_cokgen = _hat.duplicate()
	_cokgen.append(_hat[_hat.size() - 1] + d)
	_cokgen.append(_hat[0] + d)
	for r: Rect2 in ayar["alan"]:
		_izgara(r)


func _ready() -> void:
	var mat: ShaderMaterial = load("res://scripts/level/kiyi_zemin.gd").kur(self, {"su_y": float(ayar["su_y"])})
	var govde := StaticBody3D.new()
	govde.name = "KiyiKati"
	govde.set_meta("ground", true)
	add_child(govde)
	for g: Dictionary in _izg:
		_ag(g, mat, govde)
	_ortu(govde)
	if ayar["su"] != null:
		_yuzme()


# ================================================================ yükseklik

## Su çizgisine uzaklık (m): denizde artı, karada eksi
func uzaklik(x: float, z: float) -> float:
	var q := Vector2(x, z)
	var en := INF
	for i in _hat.size() - 1:
		en = minf(en, q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q, _hat[i], _hat[i + 1])))
	return sqrt(en) * (1.0 if Geometry2D.is_point_in_polygon(q, _cokgen) else -1.0)


## Doğal girinti çıkıntısıyla su çizgisine uzaklık: denizde artı, karada eksi; 0'ı görünen kıyı
func _cizgi(x: float, z: float) -> float:
	var d := uzaklik(x, z)
	var sev := _sev(x, z)
	return d + float(ayar["kivrim"]) * _nk.get_noise_2d(x, z) * 1.6 * smoothstep(-sev, -sev * 0.5, d)


func _sev(x: float, z: float) -> float:
	return (ayar["sev"] as Callable).call(x, z) if ayar["sev"] is Callable else float(ayar["sev"])


## Yüzey; d: _cizgi(x, z). Suyun üstünde mi altında mı olduğunu yalnız d söyler: tümsekler kumsalda üçgen su gölcükleri, suda
## adacıklar bırakıyordu
func _ham(x: float, z: float, d: float) -> float:
	var sy: float = ayar["su_y"]
	var kara: float = (ayar["kara"] as Callable).call(x, z) if ayar["kara"] is Callable else float(ayar["kara"])
	var sev := _sev(x, z)
	var y := kara
	if d > 0.0:
		y = sy - float(ayar["egim"]) * d * d / (d + 3.0)
	elif d > -sev:
		var t := (d + sev) / sev      # üstte toprak yar, altta yatık kumluk
		y = lerpf(kara, sy, t * 0.32 + (1.0 - pow(1.0 - smoothstep(0.0, 1.0, t), 1.5)) * 0.68)
	y += float(ayar["puruz"]) * _nz.get_noise_2d(x * 5.0 + 40.0, z * 5.0) * 2.0 * smoothstep(-sev, -sev * 0.6, d) * (1.0 - smoothstep(-0.6, 0.0, d) * 0.7) * smoothstep(0.0, 1.8, absf(d))
	var k0 := y - sy      # suyun yediği alçak eşik: çizgi ince ve belirgin (yatık kumlukta köpük bir iki metrelik beyaz leke oluyordu)
	y += float(ayar["esik"]) * tanh(-d / 0.4) * exp(-k0 * k0 / 0.7)
	y = sy + (minf(y - sy, -0.05 * minf(d, 1.0)) if d > 0.0 else maxf(y - sy, 0.05 * minf(-d, 1.0)))
	y = maxf(y, float(ayar["dip"]))
	if (ayar["kaynas"] as Callable).is_valid():
		var k: float = (ayar["kaynas"] as Callable).call(x, z)
		if k > 0.0:
			y = lerpf(y, (ayar["dunya"] as Callable).call(x, z), k)
	return y


func _izgara(r: Rect2) -> void:
	var a: float = ayar["adim"]
	var nx := maxi(1, roundi(r.size.x / a))
	var nz := maxi(1, roundi(r.size.y / a))
	var g := {"r": r, "nx": nx, "nz": nz, "dx": r.size.x / nx, "dz": r.size.y / nz}
	var h := PackedFloat32Array()
	var d := PackedFloat32Array()
	h.resize((nx + 1) * (nz + 1))
	d.resize(h.size())
	for j in nz + 1:
		for i in nx + 1:
			var o := j * (nx + 1) + i
			var x := r.position.x + i * float(g["dx"])
			var z := r.position.y + j * float(g["dz"])
			d[o] = _cizgi(x, z)
			h[o] = _ham(x, z, d[o])
	g["h"] = h
	g["d"] = d
	_kes(g)
	_izg.append(g)


## Su çizgisinin geçtiği gözler çizgi boyunca kesilir (eşiğin üstü, orta çizgi, dibi): kıyı bir metrelik ızgaranın dişleriyle testere gibi
## çiziliyordu. g["ek"]: yeni köşeler [konum, d, komşu köşe, komşu köşe, t]; g["kes"]: göz -> üçgenler (köşe numaraları); g["yuz"]: aynı üçgenlerin
## konumları
const KATLAR := [-0.95, -0.3, 0.0, 0.35]

func _kes(g: Dictionary) -> void:
	var nx: int = g["nx"]
	var h: PackedFloat32Array = g["h"]
	var d: PackedFloat32Array = g["d"]
	var r: Rect2 = g["r"]
	var ek: Array = []
	var kes := {}
	for j in int(g["nz"]):
		for i in nx:
			var o := j * (nx + 1) + i
			var en := minf(minf(d[o], d[o + 1]), minf(d[o + nx + 1], d[o + nx + 2]))
			var ust := maxf(maxf(d[o], d[o + 1]), maxf(d[o + nx + 1], d[o + nx + 2]))
			if ust > KATLAR[0] and en < KATLAR[3]:
				kes[j * nx + i] = [[o, o + 1, o + nx + 1], [o + 1, o + nx + 2, o + nx + 1]]
	var son := h.size()
	var dd := func(o: int) -> float: return d[o] if o < son else float(ek[o - son][1])
	var yer := func(o: int) -> Vector3:
		return ek[o - son][0] if o >= son else Vector3(r.position.x + (o % (nx + 1)) * float(g["dx"]), h[o], r.position.y + (o / (nx + 1)) * float(g["dz"]))
	for L: float in KATLAR:
		var kenar := {}
		var orta := func(a: int, b: int) -> int:
			var k := Vector2i(mini(a, b), maxi(a, b))
			if not kenar.has(k):
				var t: float = (L - float(dd.call(k.x))) / (float(dd.call(k.y)) - float(dd.call(k.x)))
				var p: Vector3 = (yer.call(k.x) as Vector3).lerp(yer.call(k.y), t)
				p.y = _ham(p.x, p.z, L)
				kenar[k] = son + ek.size()
				ek.append([p, L, k.x, k.y, t])
			return kenar[k]
		for goz: int in kes:
			var yeni: Array = []
			for u: Array in kes[goz]:
				var s: Array = []
				for o: int in u:
					var f: float = float(dd.call(o)) - L
					s.append(0 if absf(f) < 0.004 else signi(int(signf(f))))
				var bas := -1      # öbür ikisinden ayrı yanda kalan köşe
				for k in 3:
					if s[k] != 0 and s[k] != s[(k + 1) % 3] and s[k] != s[(k + 2) % 3]:
						bas = k
				if bas < 0 or not (-int(s[bas]) in s):
					yeni.append(u)
					continue
				var a: int = u[bas]
				var b: int = u[(bas + 1) % 3]
				var c: int = u[(bas + 2) % 3]
				var sb: int = s[(bas + 1) % 3]
				var sc: int = s[(bas + 2) % 3]
				if sb == 0:
					var q: int = orta.call(a, c)
					yeni.append_array([[a, b, q], [b, c, q]])
				elif sc == 0:
					var q: int = orta.call(a, b)
					yeni.append_array([[a, q, c], [q, b, c]])
				else:
					var q1: int = orta.call(a, b)
					var q2: int = orta.call(a, c)
					yeni.append_array([[a, q1, q2], [q1, b, c], [q1, c, q2]])
			kes[goz] = yeni
	var yuz := {}
	for goz: int in kes:
		var f := PackedVector3Array()
		for u: Array in kes[goz]:
			for o: int in u:
				f.append(yer.call(o))
		yuz[goz] = f
	g["ek"] = ek
	g["kes"] = kes
	g["yuz"] = yuz


## Görünen ve katı yüzey (aynı üçgenler), ev sahibinin yerelinde; alanın dışında NAN
func y(x: float, z: float) -> float:
	for g: Dictionary in _izg:
		var r: Rect2 = g["r"]
		if x < r.position.x or z < r.position.y or x > r.end.x or z > r.end.y:
			continue
		var nx: int = g["nx"]
		var h: PackedFloat32Array = g["h"]
		var fx := (x - r.position.x) / float(g["dx"])
		var fz := (z - r.position.y) / float(g["dz"])
		var i := mini(int(fx), nx - 1)
		var j := mini(int(fz), int(g["nz"]) - 1)
		var u := fx - i
		var v := fz - j
		var o := j * (nx + 1) + i
		if g["yuz"].has(j * nx + i):
			var yuz: PackedVector3Array = g["yuz"][j * nx + i]
			var en := -INF
			var yy := NAN
			for k in range(0, yuz.size(), 3):      # noktayı içeren üçgen (kenarda en içerdeki)
				var a := yuz[k]
				var e1 := yuz[k + 1] - a
				var e2 := yuz[k + 2] - a
				var al := e1.x * e2.z - e2.x * e1.z
				if absf(al) < 1e-7:
					continue
				var s := ((x - a.x) * e2.z - e2.x * (z - a.z)) / al
				var t := (e1.x * (z - a.z) - (x - a.x) * e1.z) / al
				var ic := minf(minf(s, t), 1.0 - s - t)
				if ic > en:
					en = ic
					yy = a.y + e1.y * s + e2.y * t
			return yy
		if u + v <= 1.0:
			return h[o] + (h[o + 1] - h[o]) * u + (h[o + nx + 1] - h[o]) * v
		var hd := h[o + nx + 2]
		return hd + (h[o + nx + 1] - hd) * (1.0 - u) + (h[o + 1] - hd) * (1.0 - v)
	return NAN


## Kuru çıkış yerleri (dünya): su çizgisi boyunca, yamacın üstünde
func cikislar() -> Array:
	var l: Array = []
	var n := Vector2(ayar["deniz"]).normalized()
	for i in _hat.size() - 1:
		var boy := _hat[i].distance_to(_hat[i + 1])
		for s in range(0, maxi(1, int(boy / 7.0))):
			var p := _hat[i].lerp(_hat[i + 1], (s + 0.5) / maxi(1, int(boy / 7.0))) - n * 3.2
			var yy := y(p.x, p.y)
			if not is_nan(yy) and yy > float(ayar["su_y"]) + 0.15 and yy < float(ayar["su_y"]) + 3.0 and not _engel(Vector3(p.x, yy, p.y)):
				l.append(to_global(Vector3(p.x, yy + 0.05, p.y)))
	return l


func _engel(p: Vector3) -> bool:
	if not is_inside_tree():
		return false
	var s := PhysicsShapeQueryParameters3D.new()
	var k := CapsuleShape3D.new()
	k.radius = 0.3
	k.height = 1.4
	s.shape = k
	s.transform = Transform3D(Basis(), to_global(p + Vector3(0, 1.1, 0)))
	s.collision_mask = 1
	return not get_world_3d().direct_space_state.intersect_shape(s, 1).is_empty()


# ================================================================ görünüş ve çarpışma

func _renk(x: float, z: float, yy: float, dik: float) -> Color:
	var sy: float = ayar["su_y"]
	var c: Color = (ayar["kuru"] as Color).lerp(ayar["yamac"], smoothstep(0.06, 0.45, -yy + (float(ayar["kara"]) if not ayar["kara"] is Callable else 0.0)))
	c = c.lerp(ayar["islak"], 1.0 - smoothstep(sy + 0.1, sy + 0.7, yy))
	if (ayar["kaynas"] as Callable).is_valid():
		c = c.lerp(ayar["komsu_renk"], (ayar["kaynas"] as Callable).call(x, z))
	return c.darkened(clampf(dik * 0.8, 0.0, 0.3) + 0.05 + 0.05 * _nz.get_noise_2d(x * 9.0, z * 9.0))


func _ag(g: Dictionary, mat: Material, govde: StaticBody3D) -> void:
	var r: Rect2 = g["r"]
	var nx: int = g["nx"]
	var nz: int = g["nz"]
	var dx: float = g["dx"]
	var dz: float = g["dz"]
	var h: PackedFloat32Array = g["h"]
	var kes: Dictionary = g["kes"]
	var son := h.size()
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for j in nz + 1:
		for i in nx + 1:
			var o := j * (nx + 1) + i
			var gx := (h[mini(i + 1, nx) + j * (nx + 1)] - h[maxi(i - 1, 0) + j * (nx + 1)]) / (dx * (mini(i + 1, nx) - maxi(i - 1, 0)))
			var gz := (h[i + mini(j + 1, nz) * (nx + 1)] - h[i + maxi(j - 1, 0) * (nx + 1)]) / (dz * (mini(j + 1, nz) - maxi(j - 1, 0)))
			var nn := Vector3(-gx, 1.0, -gz).normalized()
			var p := Vector3(r.position.x + i * dx, h[o], r.position.y + j * dz)
			v.append(p)
			n.append(nn)
			c.append(_renk(p.x, p.z, p.y, 1.0 - nn.y))
			if i < nx and j < nz and not kes.has(j * nx + i):
				ix.append_array([o, o + 1, o + nx + 1, o + 1, o + nx + 2, o + nx + 1])
	for e: Array in g["ek"]:
		var nn := n[e[2]].lerp(n[e[3]], e[4]).normalized()
		v.append(e[0])
		n.append(nn)
		c.append(_renk(e[0].x, e[0].z, e[0].y, 1.0 - nn.y))
	for goz: int in kes:
		for u: Array in kes[goz]:
			ix.append_array(u)
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mi := MeshInstance3D.new()
	mi.name = "KiyiArazi"
	mi.mesh = m
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_bake", true)
	mi.set_meta("no_walk", true)
	add_child(mi)
	var yuz := PackedVector3Array()
	yuz.resize(ix.size())
	for i in ix.size():
		yuz[i] = v[ix[i]]
	var cp := ConcavePolygonShape3D.new()
	cp.backface_collision = true      # altından yüzen de geçemez
	cp.set_faces(yuz)
	var cs := CollisionShape3D.new()
	cs.shape = cp
	govde.add_child(cs)
	if ayar["ot"]:
		var sy: float = ayar["su_y"]
		load("res://scripts/level/zemin.gd").ortu_ekle(self, r, func(x: float, z: float) -> float: return y(x, z),
			func(_x: float, _z: float) -> Color: return ayar["yamac"], {"birikinti": 0.0, "temas": false,
			"tut": func(x: float, z: float) -> bool: return y(x, z) > sy + 0.45 and not _dolu(x, z)})


func _dolu(x: float, z: float) -> bool:
	return (ayar["bos"] as Callable).is_valid() and bool((ayar["bos"] as Callable).call(x, z))


func _ortu(govde: StaticBody3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + int(ayar["tohum"])
	var sy: float = ayar["su_y"]
	var ts: Array = []
	for g: Dictionary in _izg:
		var r: Rect2 = g["r"]
		for i in int(r.size.x * r.size.y * float(ayar["tas"])):
			var x := rng.randf_range(r.position.x + 0.3, r.end.x - 0.3)
			var z := rng.randf_range(r.position.y + 0.3, r.end.y - 0.3)
			var b := pow(rng.randf(), 3.0)
			var yy := y(x, z)
			# Taş su çizgisinde toplanır, yukarıda tek tük
			if yy < sy - 1.4 or _dolu(x, z) or rng.randf() > lerpf(1.0, 0.22, smoothstep(0.3, 1.3, absf(yy - sy))):
				continue
			ts.append([Vector3(x, yy, z), 0.07 + 0.34 * b, false])
	var n := Vector2(ayar["deniz"]).normalized()
	for i in int(ayar["kaya"]):
		var q := _hatta(rng.randf()) + n * rng.randf_range(-1.6, 1.8)
		var yy := y(q.x, q.y)
		if is_nan(yy) or _dolu(q.x, q.y):
			continue
		var b := rng.randf_range(0.65, 1.35)
		ts.append([Vector3(q.x, yy, q.y), b, false])
		if b < 0.95:      # küçüğünün üstünden adım atılır (ayağa takılıp kıyıda durduruyordu)
			continue
		var cs := CollisionShape3D.new()
		var ks := SphereShape3D.new()
		ks.radius = b * 0.46
		cs.shape = ks
		cs.position = Vector3(q.x, yy + b * 0.12, q.y)
		govde.add_child(cs)
	if not ts.is_empty():
		preload("res://scripts/level/moloz.gd").serp(self, ts, rng, "Tas_Kiyi", Color(0.86, 0.83, 0.76))
	if int(ayar["saz"]) > 0:
		_saz(rng, sy, n)


## Su kenarında saz öbekleri: seyrek kümeler hâlinde (kıyıyı boydan boya kapatmaz); ince saplar, kahverengi başaklar (Haliç'in ucundakilerle aynı)
func _saz(rng: RandomNumberGenerator, sy: float, n: Vector2) -> void:
	var sl: Array = []
	for i in int(ayar["saz"]):
		var o := rng.randf()
		for j in rng.randi_range(3, 7):
			var ob := _hatta(clampf(o + rng.randf_range(-0.018, 0.018), 0.0, 1.0)) + n * rng.randf_range(-0.6, 1.5)
			for m in rng.randi_range(9, 16):
				var q := ob + Vector2.from_angle(rng.randf() * TAU) * 0.7 * sqrt(rng.randf())
				var yy := y(q.x, q.y)
				if is_nan(yy) or yy < sy - 0.6 or yy > sy + 0.4 or _dolu(q.x, q.y):
					continue
				var h := rng.randf_range(1.2, 2.3)
				var u := Vector3(q.x, yy + h, q.y) + Vector3(rng.randf_range(-0.16, 0.2), 0, rng.randf_range(-0.16, 0.16)) * h
				sl.append([Vector3(q.x, yy - 0.1, q.y), u, rng.randf_range(0.0055, 0.0105), 0.05, Color("8a8a4c").lerp(Color("a89a5e"), rng.randf())])
				if m % 3 == 0:
					sl.append([u - Vector3(0, 0.02, 0), u + Vector3(0, 0.17, 0), 0.0145, 0.03, Color("6a4a2e")])
	if sl.is_empty():
		return
	var mi := MeshInstance3D.new()
	mi.name = "KiyiSaz"
	for ad: String in ["birlesik", "no_bake", "no_walk"]:
		mi.set_meta(ad, true)
	mi.material_override = preload("res://scripts/level/mutfak.gd").damar_mat()
	var tohum := 1000 + int(ayar["tohum"])
	preload("res://scripts/level/ag_is.gd").aga(mi, func() -> Array:
		var rn := RandomNumberGenerator.new()
		rn.seed = tohum
		return sap_dizileri(sl, 0, sl.size(), rn))
	add_child(mi)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 220.0


## İnce saplar tek yüzey: liste [alt uç, üst uç, yarıçap, sivrinin boyu, renk]. Bir santimlik sap üç yüzlü, hafif eğri, ucu sivri (sap başına 18
## üçgen; baltayla yontulmuş kazık örgüsüyle 330'du: bir tutam saz 440 bin, Haliç'in ucundaki sazlık milyon üçgendi). İş parçacığında da olur
static func sap_dizileri(liste: Array, bas: int, son: int, rn: RandomNumberGenerator) -> Array:
	var n := son - bas
	var v := PackedVector3Array()
	var nr := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var ix := PackedInt32Array()
	v.resize(n * 16)
	nr.resize(n * 16)
	c.resize(n * 16)
	u.resize(n * 16)
	ix.resize(n * 54)
	var p := 0
	var w := 0
	for k in range(bas, son):
		var l: Array = liste[k]
		var a: Vector3 = l[0]
		var b: Vector3 = l[1]
		var r: float = l[2]
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.UP).normalized()
		var z := x.cross(y)
		var uz := a.distance_to(b)
		var egri := (x * rn.randf_range(-1, 1) + z * rn.randf_range(-1, 1)) * uz * 0.035
		var don := rn.randf() * TAU
		var ton: Color = (l[4] as Color).lightened(rn.randf_range(0.0, 0.12)).darkened(rn.randf_range(0.0, 0.2))
		var ts: Array[float] = [0.0, 0.5, 1.0 - clampf(float(l[3]) / uz, 0.05, 0.4), 1.0]
		for j in 4:
			var t := ts[j]
			var m := a.lerp(b, t) + egri * sin(t * PI)
			var rr: float = r * [1.06, 1.0, 0.94, 0.14][j]
			for i in 4:
				var an := TAU * i / 3.0 + don
				var h := x * cos(an) + z * sin(an)
				v[p] = m + h * rr
				nr[p] = h
				c[p] = ton if j > 0 else ton.darkened(0.3)
				u[p] = Vector2(i / 3.0 + don, t * uz / 1.3 + don)
				p += 1
		for j in 3:
			for i in 3:
				var q := p - 16 + j * 4 + i
				ix[w] = q
				ix[w + 1] = q + 1
				ix[w + 2] = q + 4
				ix[w + 3] = q + 1
				ix[w + 4] = q + 5
				ix[w + 5] = q + 4
				w += 6
	var d := []
	d.resize(Mesh.ARRAY_MAX)
	d[Mesh.ARRAY_VERTEX] = v
	d[Mesh.ARRAY_NORMAL] = nr
	d[Mesh.ARRAY_COLOR] = c
	d[Mesh.ARRAY_TEX_UV] = u
	d[Mesh.ARRAY_INDEX] = ix
	return d


## Su çizgisinin üstünde, boyunun t (0..1) kesri kadar ilerideki nokta
func _hatta(t: float) -> Vector2:
	var boy := 0.0
	for i in _hat.size() - 1:
		boy += _hat[i].distance_to(_hat[i + 1])
	var k := t * boy
	for i in _hat.size() - 1:
		var b := _hat[i].distance_to(_hat[i + 1])
		if k <= b:
			return _hat[i].lerp(_hat[i + 1], k / maxf(b, 0.001))
		k -= b
	return _hat[_hat.size() - 1]


# ================================================================ yüzme

## Kıyının denizinde yüzme (dünyanın kendi suyu bölümün oynanış alanında çalışmaz)
func _yuzme() -> void:
	var yer: Array = []
	for r: Rect2 in ayar["alan"]:
		var a := to_global(Vector3(r.position.x, 0, r.position.y))
		var b := to_global(Vector3(r.end.x, 0, r.end.y))
		yer.append(Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z)))
	var sa := {"alan": yer, "cikis": cikislar, "menzil": 110.0}
	sa.merge(ayar["su"], true)
	su = (load("res://scripts/player/su.gd") as GDScript).call("kur", self, to_global(Vector3(0, float(ayar["su_y"]), 0)).y, sa)


# ================================================================ taş ayak

## Surun, kulenin, rıhtımın suya inen ayağı: r (x, z), y0 dip, y1 üst; tek ağ + kutu çarpışma. sev: dibe doğru dışa açılma (m). Üst yüzü
## kapalıdır. mat: duvarın kendi taşı (sur_kule._tas_mat); verilmezse kesme taş.
static func temel(parent: Node3D, r: Rect2, y0: float, y1: float, mat: Material = null, sev := 0.35) -> StaticBody3D:
	var ag = load("res://scripts/world/ist/sur_kule.gd").Ag.new()
	var u := [Vector3(r.position.x, y1, r.position.y), Vector3(r.end.x, y1, r.position.y), Vector3(r.end.x, y1, r.end.y), Vector3(r.position.x, y1, r.end.y)]
	var g := r.grow(sev)
	var a := [Vector3(g.position.x, y0, g.position.y), Vector3(g.end.x, y0, g.position.y), Vector3(g.end.x, y0, g.end.y), Vector3(g.position.x, y0, g.end.y)]
	for i in 4:
		var j := (i + 1) % 4
		var nr: Vector3 = [Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK, Vector3.LEFT][i]
		ag.quad(a[i], a[j], u[j], u[i], nr)
	ag.quad(u[0], u[1], u[2], u[3], Vector3.UP)
	var b := StaticBody3D.new()
	b.name = "KiyiTemel"
	b.set_meta("wall", true)
	b.set_meta("no_climb", true)
	parent.add_child(b)
	var mi: MeshInstance3D = ag.mesh_ekle(b, mat if mat else load("res://scripts/world/ist/sur_doku.gd").mat(1, Color("c9b89a"), false), "TasAyak")
	if mi:
		mi.set_meta("no_walk", true)
	var alt := PackedVector2Array()
	var ust := PackedVector2Array()
	for i in 4:
		alt.append(Vector2(a[i].x, a[i].z))
		ust.append(Vector2(u[i].x, u[i].z))
	_kat(b, alt, y0, ust, y1)
	return b


## Bir dışbükey kat: alt (x, z) çokgeni y0'da, ust y1'de
static func _kat(b: StaticBody3D, alt: PackedVector2Array, y0: float, ust: PackedVector2Array, y1: float) -> void:
	var p := PackedVector3Array()
	for q in alt:
		p.append(Vector3(q.x, y0, q.y))
	for q in ust:
		p.append(Vector3(q.x, y1, q.y))
	var sh := ConvexPolygonShape3D.new()
	sh.points = p
	var cs := CollisionShape3D.new()
	cs.shape = sh
	b.add_child(cs)


## Görünen taşın, kabuğun düz kutusundan taşan ayağı (kaide basamağı, şev) da katıdır: duvara yaslananın gözü ağın içine giriyor, sur bir
## anda yok olup ardındaki saray görünüyordu. plan: gövdenin (x, z) çokgeni; profil: [[y, dışa taşma], …] aşağıdan yukarı, görünenin aynısı
static func kaide_kati(parent: Node3D, plan: PackedVector2Array, profil: Array) -> StaticBody3D:
	var SUR = load("res://scripts/world/ist/sur_kule.gd")
	var b := StaticBody3D.new()
	b.name = "KaideKati"
	b.set_meta("wall", true)
	b.set_meta("no_climb", true)
	for i in profil.size() - 1:
		if float(profil[i + 1][0]) - float(profil[i][0]) > 0.01:
			_kat(b, SUR._otele(plan, profil[i][1]), profil[i][0], SUR._otele(plan, profil[i + 1][1]), profil[i + 1][0])
	parent.add_child(b)
	return b


## Şehrin iç sur kulesi kaleminin (sur_kule.ic_kule) ayağı: kaide 0,65 m, üstünde sur yoluna (yf) dek eriyen 0,3 m şev
static func kule_kaidesi(parent: Node3D, cx: float, w: float, zb: float, zf: float, yf: float, tur: int) -> StaticBody3D:
	return kaide_kati(parent, load("res://scripts/world/ist/sur_kule.gd").plan_ic(cx, w, zb, zf, tur), [[-2.0, 0.65], [0.7, 0.65], [1.1, 0.3], [yf, 0.0]])


## Deniz suru kulesinin (deniz_set.kule; k, g oradaki sözlükler) ayağı: su üstünde 0,3 m kaide, üstünde sur yoluna dek eriyen şev (bat)
static func deniz_kaidesi(parent: Node3D, k: Dictionary, g: Dictionary) -> StaticBody3D:
	var bat: float = k.get("bat", 0.0)
	var kd := float(g.get("kaide", 0.3)) + bat
	var ky := float(g["su"]) + float(g.get("kaide_y", 0.45))
	var pr := [[g["dip"], kd], [ky, kd], [ky + 0.22, bat], [k["yb"], 0.0]]
	return kaide_kati(parent, load("res://scripts/world/ist/deniz_set.gd")._plan(k["cx"], k["w"], k["zi"], k["zo"], k.get("pah", 0.45)), pr)


## Deniz surunun (deniz_set.govde; g oradaki sözlük) su üstündeki ayağı, x0…x1: yalnız suya bakan yüze taşar
static func deniz_ayagi(parent: Node3D, x0: float, x1: float, g: Dictionary) -> StaticBody3D:
	var kd := float(g.get("kaide", 0.3))
	var ky := float(g["su"]) + float(g.get("kaide_y", 0.45))
	var zf := float(g["zf"])
	var yon := float(g["s"])
	var b := StaticBody3D.new()
	b.name = "KaideKati"
	b.set_meta("wall", true)
	b.set_meta("no_climb", true)
	var kat := func(d: float) -> PackedVector2Array:
		return PackedVector2Array([Vector2(x0, zf - yon), Vector2(x1, zf - yon), Vector2(x1, zf + yon * d), Vector2(x0, zf + yon * d)])
	_kat(b, kat.call(kd), g["dip"], kat.call(kd), ky)
	_kat(b, kat.call(kd), ky, kat.call(0.0), ky + 0.22)
	parent.add_child(b)
	return b
