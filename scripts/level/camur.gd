extends Node3D
## ÇAMUR TARLASI: yağmurdan sonra ıslak, dakikalar içinde kuruyabilen zemin. Tek sayı (`islak`, 1 ıslak … 0 kuru) rengi, parlaklığı,
##   birikintilerin boyunu, yürüyüşü, ayak sesini ve seken gülleyi birlikte yönetir. Oyuncuyu kendisi bulur, bölümden değişken istemez.
## Kurulum: var c := Camur.kur(host, Vector3.ZERO, {"su": [{"c": Vector2(0, -11), "yari": Vector2(4, 3)}], "tumsek": [...]})  ·  c.islak = 0.2
##   c.yuzey(x, z) -> {"tur": "su"|"camur"|"cim"|"toprak", "y": yükseklik}  (dünya koordinatı; Sekme.yol bunu okur)  ·  c.yer_y(x, z)
## Ayarlar: AYAR tablosu. su: c merkez, yari yarı boy, yaw derece, derin m. tumsek: c, r0 (düz üst), r1 (eteğin sonu), h, ot (true: çimli).

const GOLGE := preload("res://scripts/level/camur.gdshader")
const AYAR := {
	"islak": 1.0,
	"ince": Rect2(-13.0, -20.0, 28.0, 42.0),        # sık ağ (0,4 m): oyuncunun gezdiği yer ve yakın izler
	"alan": Rect2(-700.0, -1100.0, 1400.0, 1500.0),
	"gez": Rect2(-24.0, -26.0, 50.0, 52.0),         # çarpışmanın kurulduğu yer
	"cignenmis": Vector3(0.0, 0.0, 26.0),           # x, z, yarıçap: burada ot kalmamış
	"su": [], "tumsek": [], "sirt": [],             # sirt: {"z", "h", "en"}: uzaktaki uzun tepeler
	"tekerlek": [], "ayak": 0.0,                    # tekerlek izi parçaları [x, z, x, z] (en çok 16) · çiğnenmiş yerde ayak izi yoğunluğu 0..1
	"dalga": 0.05, "uzak_dalga": 0.7,              # yer yer engebe; 60 m ötesinde geniş dalgalanma (m)
	"kuru_tur": "toprak",                           # kuruyunca çamurun yerine geçen yüzey
	"kuruma": 0.45,                                 # bundan kuruysa zemin artık seker
	"yuru_su": 0.72, "yuru_camur": 0.62, "yuru_cim": 1.0,      # ıslakken yürüyüş çarpanı
	"ortu": true,                                   # ot tutamları, taşlar
}

var a: Dictionary
var islak := 1.0:
	set(v):
		islak = clampf(v, 0.0, 1.0)
		if _m:
			_m.set_shader_parameter("islak", islak)
## Bulut gölgeleri: x koyuluk (0 yok), y kaydıkları yol (m). Saat hızlanınca y artırılır, gölgeler tarlada koşar
var bulut := Vector2.ZERO:
	set(v):
		bulut = v
		if _m:
			_m.set_shader_parameter("bulut", v.x)
			_m.set_shader_parameter("bulut_yer", v.y)
var _m: ShaderMaterial
var _su: Array = []
var _pl: Player
var _altta := ""
var _adim_yol := 0.0
var _son := Vector3.INF


static func kur(host: Node3D, yer := Vector3.ZERO, ayar := {}) -> Node3D:
	var n: Node3D = (load("res://scripts/level/camur.gd") as GDScript).new()
	n.name = "Camur"
	n.a = AYAR.merged(ayar, true)
	n.position = yer
	host.add_child(n)
	n._kur()
	return n


func _kur() -> void:
	for s: Dictionary in a["su"]:
		var yw := deg_to_rad(float(s.get("yaw", 0.0)))
		var yari: Vector2 = s["yari"]
		_su.append({"c": s["c"], "yari": yari, "cos": cos(yw), "sin": sin(yw), "kose": minf(yari.x, yari.y) * float(s.get("kose", 0.92)),
			"derin": float(s.get("derin", 0.10)), "cekil": minf(yari.x, yari.y) * 1.05, "uz": yari.length() + 1.2})
	_ag()
	islak = float(a["islak"])


# ---------------------------------------------------------------- biçim

## Birikintiye işaretli uzaklık (içi eksi), en yakınınınki; w: hangisi (-1 yok)
func _su_uzak(x: float, z: float) -> Vector2:
	var en := Vector2(100.0, -1.0)
	for i in _su.size():
		var s: Dictionary = _su[i]
		var c: Vector2 = s["c"]
		var dx := x - c.x
		var dz := z - c.y
		if absf(dx) > float(s["uz"]) or absf(dz) > float(s["uz"]):
			continue
		var qx: float = dx * float(s["cos"]) - dz * float(s["sin"])
		var qz: float = dx * float(s["sin"]) + dz * float(s["cos"])
		var y: Vector2 = s["yari"]
		var k: float = s["kose"]
		var ex := absf(qx) - y.x + k
		var ez := absf(qz) - y.y + k
		var d := Vector2(maxf(ex, 0.0), maxf(ez, 0.0)).length() + minf(maxf(ex, ez), 0.0) - k
		if d < en.x:
			en = Vector2(d, i)
	return en


func _tumsek(x: float, z: float) -> Vector2:      # yükseklik, çimlik
	var h := 0.0
	var ot := 0.0
	for t: Dictionary in a["tumsek"]:
		var c: Vector2 = t["c"]
		var r1: float = t["r1"]
		var d := Vector2(x - c.x, (z - c.y) * float(t.get("basik", 1.0))).length()
		if d < r1:
			var k := 1.0 - smoothstep(float(t["r0"]), r1, d)
			h += float(t["h"]) * k
			if bool(t.get("ot", true)):
				ot = maxf(ot, k)
	return Vector2(h, ot)


func _taban_y(x: float, z: float) -> float:
	var h := float(a["dalga"]) * (sin(x * 0.71 + z * 0.33) * 0.5 + sin(z * 0.93 - x * 0.41 + 1.7) * 0.35 + sin(x * 1.9 + z * 2.3) * 0.15)
	var u := Vector2(x, z).length()
	if u > 60.0:
		h += (sin(x * 0.011 + 0.6) + sin(z * 0.017 + x * 0.006)) * float(a["uzak_dalga"]) * smoothstep(60.0, 240.0, u)
	for s: Dictionary in a["sirt"]:
		var k := (z - float(s["z"]) + sin(x * 0.0061 + float(s["z"])) * 40.0) / float(s["en"])
		h += float(s["h"]) * exp(-k * k) * (0.86 + 0.14 * sin(x * 0.0093 + 2.0))
	return h


## Yerel yükseklik: birikintide su düzdür
func _y(x: float, z: float) -> float:
	var h := _taban_y(x, z) + _tumsek(x, z).x
	var su := _su_uzak(x, z)
	if su.y >= 0.0 and su.x < 0.9:
		var s: Dictionary = _su[int(su.y)]
		var c: Vector2 = s["c"]
		var duz := _taban_y(c.x, c.y) - float(s["derin"]) * 0.5
		h = lerpf(duz, h, smoothstep(0.0, 0.9, su.x))
	return h


func yer_y(x: float, z: float) -> float:
	var o := global_position
	return o.y + _y(x - o.x, z - o.z)


## Dünya noktasındaki yüzey. Birikinti kurudukça küçülür; çamur `kuruma`nın altında sertleşir
func yuzey(x: float, z: float) -> Dictionary:
	var o := global_position
	var lx := x - o.x
	var lz := z - o.z
	var su := _su_uzak(lx, lz)
	var tur := "camur" if islak > float(a["kuruma"]) else String(a["kuru_tur"])
	if su.y >= 0.0 and su.x + (1.0 - islak) * float(_su[int(su.y)]["cekil"]) < 0.0:
		tur = "su"
	elif _tumsek(lx, lz).y > 0.5:
		tur = "cim"
	return {"tur": tur, "y": o.y + _y(lx, lz)}


# ---------------------------------------------------------------- ağ

## Eksen durakları: ince bölgede sık, dışarı doğru seyrelir
static func _duraklar(a0: float, a1: float, i0: float, i1: float, adim: float, buyu: float) -> PackedFloat32Array:
	var sol := PackedFloat32Array()
	var x := i0
	var ad := adim
	while x > a0:
		ad *= buyu
		x -= ad
		sol.append(maxf(x, a0))
	sol.reverse()
	x = i0
	while x < i1:
		sol.append(x)
		x += adim
	ad = adim
	x = i1
	while x < a1:
		sol.append(x)
		ad *= buyu
		x += ad
	sol.append(a1)
	return sol


func _ag() -> void:
	var al: Rect2 = a["alan"]
	var ic: Rect2 = a["ince"]
	var xs := _duraklar(al.position.x, al.end.x, ic.position.x, ic.end.x, 0.4, 1.10)
	var zs := _duraklar(al.position.y, al.end.y, ic.position.y, ic.end.y, 0.4, 1.045)
	var nx := xs.size()
	var nz := zs.size()
	var v := PackedVector3Array()
	var c := PackedColorArray()
	v.resize(nx * nz)
	c.resize(nx * nz)
	var cg: Vector3 = a["cignenmis"]
	for j in nz:
		var z := zs[j]
		for i in nx:
			var x := xs[i]
			v[j * nx + i] = Vector3(x, _y(x, z), z)
			var u := Vector2(x - cg.x, z - cg.y).length()
			c[j * nx + i] = Color(_tumsek(x, z).y, 1.0 - smoothstep(cg.z * 0.7, cg.z * 1.8, u), smoothstep(90.0, 260.0, u))
	var n := PackedVector3Array()
	n.resize(nx * nz)
	for j in nz:
		for i in nx:
			var l := v[j * nx + maxi(i - 1, 0)]
			var r := v[j * nx + mini(i + 1, nx - 1)]
			var u := v[maxi(j - 1, 0) * nx + i]
			var d := v[mini(j + 1, nz - 1) * nx + i]
			n[j * nx + i] = (d - u).cross(r - l).normalized()
	var ix := PackedInt32Array()
	ix.resize((nx - 1) * (nz - 1) * 6)
	var k := 0
	for j in nz - 1:
		for i in nx - 1:
			var p := j * nx + i
			for q: int in [p, p + 1, p + nx, p + 1, p + nx + 1, p + nx]:
				ix[k] = q
				k += 1
	var ar := []
	ar.resize(Mesh.ARRAY_MAX)
	ar[Mesh.ARRAY_VERTEX] = v
	ar[Mesh.ARRAY_NORMAL] = n
	ar[Mesh.ARRAY_COLOR] = c
	ar[Mesh.ARRAY_INDEX] = ix
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ar)
	_m = ShaderMaterial.new()
	_m.shader = GOLGE
	_m.set_shader_parameter("d_renk", load("res://assets/textures/zemin_el/zemin_renk.jpg"))
	_m.set_shader_parameter("d_normal", load("res://assets/textures/zemin_el/zemin_normal.jpg"))
	_m.set_shader_parameter("gurultu", load("res://assets/textures/zemin_gurultu.png"))
	var sa := PackedVector4Array()
	var sb := PackedVector4Array()
	for s: Dictionary in _su:
		sa.append(Vector4(s["c"].x, s["c"].y, s["yari"].x, s["yari"].y))
		sb.append(Vector4(s["cos"], s["sin"], s["kose"], s["cekil"]))
	_m.set_shader_parameter("su_n", sa.size())
	while sa.size() < 24:
		sa.append(Vector4.ZERO)
		sb.append(Vector4.ZERO)
	_m.set_shader_parameter("su_a", sa)
	var tk := PackedVector4Array()
	for t: Array in a["tekerlek"]:
		tk.append(Vector4(t[0], t[1], t[2], t[3]))
	_m.set_shader_parameter("tek_n", mini(tk.size(), 16))
	tk.resize(16)
	_m.set_shader_parameter("tek", tk)
	_m.set_shader_parameter("ayak", float(a["ayak"]))
	_m.set_shader_parameter("su_b", sb)
	am.surface_set_material(0, _m)
	var mi := MeshInstance3D.new()
	mi.name = "Zemin"
	mi.mesh = am
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_cull", true)
	add_child(mi)
	_carpisma(xs, zs, v, nx)


func _carpisma(xs: PackedFloat32Array, zs: PackedFloat32Array, v: PackedVector3Array, nx: int) -> void:
	var gz: Rect2 = a["gez"]
	var f := PackedVector3Array()
	for j in zs.size() - 1:
		if zs[j + 1] < gz.position.y or zs[j] > gz.end.y:
			continue
		for i in xs.size() - 1:
			if xs[i + 1] < gz.position.x or xs[i] > gz.end.x:
				continue
			var p := j * nx + i
			f.append_array([v[p], v[p + 1], v[p + nx], v[p + 1], v[p + nx + 1], v[p + nx]])
	var g := StaticBody3D.new()
	g.name = "Yer"
	var cs := CollisionShape3D.new()
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(f)
	cs.shape = sh
	g.add_child(cs)
	add_child(g)


# ---------------------------------------------------------------- yürüyüş ve ses

## Oyuncunun ayağının altındaki yüzey (yoksa ""): bölüm "tümseğe çıktı mı" diye bunu okur
func altta() -> String:
	return _altta


func _physics_process(_d: float) -> void:
	if _pl == null or not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player") as Player
		if _pl == null:
			return
	var p := _pl.global_position
	var z := yuzey(p.x, p.z)
	var yakin := p.y - float(z["y"]) < 0.35 and p.distance_to(global_position) < 400.0
	_altta = String(z["tur"]) if yakin else ""
	var c := 1.0
	match _altta:
		"su": c = lerpf(1.0, a["yuru_su"], islak)
		"camur": c = lerpf(1.0, a["yuru_camur"], islak)
		"cim": c = a["yuru_cim"]
	_pl.hiz_ver("zemin", c)      # adlı çarpan: gülle taşımak, yaralı omuzlamak gibi başka yavaşlıklarla çarpılır
	if _son == Vector3.INF or _son.distance_to(p) > 3.0:
		_son = p
	_adim_yol += Vector2(p.x - _son.x, p.z - _son.z).length()
	_son = p
	if _adim_yol > 0.85:
		_adim_yol = 0.0
		if _altta == "su":
			Audio.sfx("splash", -21.0 + randf_range(-1.5, 0.5), randf_range(1.35, 1.7))
			Vfx.water_drops(get_parent(), p + Vector3(randf_range(-0.2, 0.2), 0.02, randf_range(-0.2, 0.2)), float(z["y"]), 5, 1.3, 0.014)
		elif _altta == "camur":
			Audio.sfx("camur", -29.0 + randf_range(-1.5, 0.5) + 5.5, randf_range(0.87, 0.93))      # şap: çamurdan sökülen ayak


func _exit_tree() -> void:
	if is_instance_valid(_pl):
		_pl.hiz_al("zemin")


# ---------------------------------------------------------------- çamur sıvama

const SIVAMA := preload("res://scripts/level/camur_sivama.gd")

## Suya batan bez, çamura bulanan el: leke değil, bütünü yumuşak geçişle koyulaşır (sn: suyu çekme süresi). ayar: gölgelendiricinin
## renk (Vector3), taban ve oynak'ı. Dönen malzemenin "kuru"su sonradan oynatılabilir; temizle() kaldırır
## ayar: islak_bez.gdshader değerleri; "yalniz": yalnız bu damgayı (meta) taşıyan ağlar
static func islat(kok: Node3D, koyu := 0.62, sn := 0.5, ayar := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/level/islak_bez.gdshader")
	m.set_shader_parameter("gurultu", load("res://assets/textures/zemin_gurultu.png"))
	var yalniz := String(ayar.get("yalniz", ""))
	for g in kok.find_children("*", "MeshInstance3D", true, false):
		if yalniz != "" and not g.has_meta(yalniz):      # elin tuttuğu eşya boyanmaz (dokusu da ele karışmaz)
			continue
		(g as MeshInstance3D).material_overlay = m
		var am := (g as MeshInstance3D).get_active_material(0) as BaseMaterial3D if (g as MeshInstance3D).mesh != null else null
		if yalniz != "" and am != null and am.albedo_texture != null:
			m.set_shader_parameter("desen", am.albedo_texture)
	for k: String in ayar:
		if k != "yalniz":
			m.set_shader_parameter(k, ayar[k])
	kok.create_tween().tween_method(func(v: float) -> void: m.set_shader_parameter("koyu", v), 0.0, koyu, sn)
	return m


static func temizle(kok: Node3D) -> void:
	SIVAMA.sil(kok)
	for g in kok.find_children("*", "MeshInstance3D", true, false):
		var m := (g as MeshInstance3D).material_overlay as ShaderMaterial
		if m and m.shader.resource_path.ends_with("islak_bez.gdshader"):
			(g as MeshInstance3D).material_overlay = null


## Kişiye ya da eşyaya çamur sıçratır (altındaki doku durur; ayar: camur_sivama.gd). Dönen malzemenin "oran" ve "kuru"su sonradan oynatılabilir
static func sivan(kok: Node3D, oran := 1.0, ayar := {}) -> ShaderMaterial:
	return SIVAMA.kur(kok, oran, ayar)
