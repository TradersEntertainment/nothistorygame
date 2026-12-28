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
	"esik": 0.17,                      # su çizgisindeki eşiğin yarı boyu (m); 0: düz kumsal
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
var _izg: Array = []                   # {r, nx, nz, dx, dz, h}
var _nz := FastNoiseLite.new()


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


## Doğal girinti çıkıntısıyla su çizgisine uzaklık (çizginin yakınında geçerli)
func _cizgi(x: float, z: float) -> float:
	return uzaklik(x, z) + float(ayar["kivrim"]) * _nz.get_noise_2d(x * 1.6, z * 1.6) * 1.6


func _ham(x: float, z: float) -> float:
	var sy: float = ayar["su_y"]
	var kara: float = (ayar["kara"] as Callable).call(x, z) if ayar["kara"] is Callable else float(ayar["kara"])
	var sev: float = (ayar["sev"] as Callable).call(x, z) if ayar["sev"] is Callable else float(ayar["sev"])
	var d := uzaklik(x, z)
	d += float(ayar["kivrim"]) * _nz.get_noise_2d(x * 1.6, z * 1.6) * 1.6 * smoothstep(-sev, -sev * 0.5, d)
	var y := kara
	if d > 0.0:
		y = sy - float(ayar["egim"]) * d * d / (d + 3.0)
	elif d > -sev:
		var t := (d + sev) / sev      # üstte toprak yar, altta yatık kumluk
		y = lerpf(kara, sy, t * 0.32 + (1.0 - pow(1.0 - smoothstep(0.0, 1.0, t), 1.5)) * 0.68)
	y += float(ayar["puruz"]) * _nz.get_noise_2d(x * 5.0 + 40.0, z * 5.0) * 2.0 * smoothstep(-sev, -sev * 0.6, d) * (1.0 - smoothstep(-0.6, 0.0, d) * 0.7)
	var k0 := y - sy      # suyun yediği alçak eşik: çizgi ince ve belirgin (yatık kumlukta köpük bir iki metrelik beyaz leke oluyordu)
	y += float(ayar["esik"]) * tanh(k0 / 0.12) * exp(-k0 * k0 / 0.7)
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
	h.resize((nx + 1) * (nz + 1))
	for j in nz + 1:
		for i in nx + 1:
			h[j * (nx + 1) + i] = _ham(r.position.x + i * float(g["dx"]), r.position.y + j * float(g["dz"]))
	# Su çizgisine en yakın köşe çizginin üstüne kayar: kıyı bir metrelik ızgaranın dişleriyle testere gibi çiziliyordu
	var kay := {}
	for j in range(1, nz):
		for i in range(1, nx):
			var o := j * (nx + 1) + i
			if absf(h[o] - float(ayar["su_y"])) > 0.6:
				continue
			var x := r.position.x + i * float(g["dx"])
			var z := r.position.y + j * float(g["dz"])
			var u := _cizgi(x, z)
			if absf(u) > 0.5 * a or ((ayar["kaynas"] as Callable).is_valid() and float((ayar["kaynas"] as Callable).call(x, z)) > 0.01):
				continue
			var yon := Vector2(_cizgi(x + 0.15, z) - u, _cizgi(x, z + 0.15) - u).normalized()
			kay[o] = -yon * u
			h[o] = float(ayar["su_y"])
	g["kay"] = kay
	g["h"] = h
	_izg.append(g)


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
	var kay: Dictionary = g["kay"]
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
			if o in kay:
				p += Vector3((kay[o] as Vector2).x, 0, (kay[o] as Vector2).y)
			v.append(p)
			n.append(nn)
			c.append(_renk(p.x, p.z, p.y, 1.0 - nn.y))
			if i < nx and j < nz:
				ix.append_array([o, o + 1, o + nx + 1, o + 1, o + nx + 2, o + nx + 1])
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
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(r.size.x + sev, y1 - y0, r.size.y + sev)
	cs.shape = bs
	cs.position = Vector3(r.get_center().x, (y0 + y1) * 0.5, r.get_center().y)
	b.add_child(cs)
	return b
