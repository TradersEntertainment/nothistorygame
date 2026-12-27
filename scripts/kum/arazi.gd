extends RefCounted
## KUM ZEMİNİ: belgedeki "zemin" ayarından yükseklik işlevi (düz, tepeli, sırt, kıyı, vadi), varlıkların istediği düzlük ve oyuklar,
## görünen arazi ağı ve çarpışması. Düz ve oyuksuz zeminde kurulmaz (KumOva levhası yeter).
## Kurulum: const KumArazi := preload("res://scripts/kum/arazi.gd"); var a := KumArazi.new(); a.ayarla({"tur": "tepeli", "yukseklik": 6, "tohum": 3}, duzler, oyuklar); a.kur(host)  ·  a.y(x, z)
## Adlı zemin (zemin_parca.gd): `dis` verilirse yükseklik o parçadan okunur, bu dosya ağ kurmaz.
## Ayarlar: tur, yukseklik (m), tohum, siklik (tepe genişliği m), yore (Zemin.YORELER), ot (true: yer örtüsü). duz/oyuk: bkz. ekle_duz

const Zemin := preload("res://scripts/level/zemin.gd")
const TURLER := ["duz", "tepeli", "sirt", "vadi", "kiyi"]
const VARSAYILAN := {"tur": "duz", "yukseklik": 5.0, "tohum": 1, "siklik": 70.0, "yore": "ordugah", "ot": true}
const YARI := 150.0          # sık ızgaranın yarı eni (m); dışı seyrek halka
const UZAK := 800.0
const UZAK_ADIM := 25.0
const SU_Y := -0.7           # kıyıda su düzeyi
const OT := Color("5f6e36")
const TOPRAK := Color("7a6650")
const KUM := Color("a89468")

var ayar := VARSAYILAN.duplicate()
var duzler: Array = []       # {c: Vector2, yari: Vector2, yaw, pay, y}
var oyuklar: Array = []      # {c, yari, yaw, derinlik, sev, uc, toprak}
var _nz := FastNoiseLite.new()
const KOVA := 20.0
var _kova_d := {}            # Vector2i -> [duz sıra no]: yüzlerce yapıda her nokta bütün listeyi gezmesin
var _kova_o := {}
var dis := Callable()       # adlı zemin parçasının yükseklik işlevi (x, z) -> float; boşsa zemini bu dosya hesaplar


func ayarla(p: Dictionary, p_duz: Array = [], p_oyuk: Array = []) -> void:
	ayar = VARSAYILAN.duplicate()
	ayar.merge(p, true)
	if not dis.is_valid() and not TURLER.has(String(ayar["tur"])):
		push_error("KUMREF zemin=%s" % ayar["tur"])
		print("KUMREF zemin=%s" % ayar["tur"])
	_nz.seed = int(ayar["tohum"])
	_nz.frequency = 1.0 / maxf(float(ayar["siklik"]) * 1.6, 8.0)
	_nz.fractal_octaves = 3
	oyuklar = p_oyuk
	duzler = []
	_kova_d.clear()
	_kova_o.clear()
	for i in oyuklar.size():
		_kovala(_kova_o, oyuklar[i], i, 0.0)
	if String(ayar["tur"]) != "duz" and not dis.is_valid():
		for d: Dictionary in p_duz:
			ekle_duz(d)


static func _kovala(kova: Dictionary, d: Dictionary, no: int, pay: float) -> void:
	var r := (d["yari"] as Vector2).length() + pay
	var c: Vector2 = d["c"]
	for j in range(floori((c.y - r) / KOVA), floori((c.y + r) / KOVA) + 1):
		for i in range(floori((c.x - r) / KOVA), floori((c.x + r) / KOVA) + 1):
			var k := Vector2i(i, j)
			if not kova.has(k):
				kova[k] = []
			(kova[k] as Array).append(no)


## Düzlük: içi tek yükseklik (köşe ve ortanın ortalaması), dışında `pay` metrede araziye karışır
func ekle_duz(d: Dictionary) -> void:
	var o := d.duplicate()
	if not o.has("y"):
		var t := 0.0
		for k: Vector2 in [Vector2.ZERO, Vector2(1, 1), Vector2(1, -1), Vector2(-1, 1), Vector2(-1, -1)]:
			var w := (o["c"] as Vector2) + ((o["yari"] as Vector2) * k).rotated(-float(o.get("yaw", 0.0)))
			t += _ham(w.x, w.y)
		o["y"] = t / 5.0
	duzler.append(o)
	_kovala(_kova_d, o, duzler.size() - 1, float(o.get("pay", 6.0)))


func duz_mu() -> bool:
	return String(ayar["tur"]) == "duz" and oyuklar.is_empty() and not dis.is_valid()


func su_var() -> bool:
	return String(ayar["tur"]) == "kiyi"


func su_y() -> float:
	return SU_Y if su_var() else -INF


func _ham(x: float, z: float) -> float:
	var h := float(ayar["yukseklik"])
	match String(ayar["tur"]):
		"tepeli":
			return h * (_nz.get_noise_2d(x, z) * 1.5 + 0.25 * _nz.get_noise_2d(x * 2.7 + 90.0, z * 2.7))
		"sirt":      # kuzeyde (−z) doğu-batı uzanan sırt
			var t := (z + 55.0 + 16.0 * _nz.get_noise_1d(x * 0.8)) / 34.0
			return h * exp(-t * t) * (1.0 + 0.35 * _nz.get_noise_2d(x, 40.0)) + 0.35 * _nz.get_noise_2d(x * 2.0, z * 2.0)
		"vadi":
			var t := absf(z + 14.0 * _nz.get_noise_1d(x * 0.7)) / 60.0
			return h * smoothstep(0.15, 1.0, t) + 0.8 * _nz.get_noise_2d(x * 1.6, z * 1.6)
		"kiyi":      # güney (+z) su
			var k := z + 9.0 * _nz.get_noise_1d(x * 1.1)
			return 0.5 * _nz.get_noise_2d(x * 1.5, z * 1.5) * smoothstep(38.0, 10.0, k) + h * 0.5 * smoothstep(-40.0, -140.0, k) - 5.0 * smoothstep(34.0, 70.0, k)
	return 0.0


## Yerel (dönük) koordinat: varlığın yaw'ı ile aynı yön (Basis(UP, yaw))
static func _yerel(p: Vector2, d: Dictionary) -> Vector2:
	return (p - (d["c"] as Vector2)).rotated(float(d.get("yaw", 0.0)))


func y(x: float, z: float) -> float:
	if dis.is_valid():
		return dis.call(x, z)
	var h := _ham(x, z)
	var kv: Array = _kova_d.get(Vector2i(floori(x / KOVA), floori(z / KOVA)), [])
	if not kv.is_empty():
		var p := Vector2(x, z)
		var top := 0.0
		var ag := 0.0
		var enb := 0.0
		for no: int in kv:
			var d: Dictionary = duzler[no]
			var l := _yerel(p, d).abs() - (d["yari"] as Vector2)
			var uz := Vector2(maxf(l.x, 0.0), maxf(l.y, 0.0)).length()
			var pay := float(d.get("pay", 6.0))
			if uz >= pay:
				continue
			var w := 1.0 - smoothstep(0.0, pay, uz)
			w = maxf(w * w, 0.0001)
			top += w * float(d["y"])
			ag += w
			enb = maxf(enb, w)
		if ag > 0.0:
			h = lerpf(h, top / ag, enb)
	return h - oyuk_derinlik(x, z)


func oyuk_derinlik(x: float, z: float) -> float:
	var en := 0.0
	for no: int in _kova_o.get(Vector2i(floori(x / KOVA), floori(z / KOVA)), []):
		var o: Dictionary = oyuklar[no]
		var l := _yerel(Vector2(x, z), o)
		var yari: Vector2 = o["yari"]
		var a := absf(l.x) - yari.x
		var b := absf(l.y) - yari.y
		if a > 0.0 or b > 0.0:
			continue
		var k := smoothstep(0.0, maxf(float(o.get("sev", 1.0)), 0.05), -b) * smoothstep(0.0, maxf(float(o.get("uc", 1.0)), 0.05), -a)
		en = maxf(en, k * float(o["derinlik"]))
	return en


func _renk(x: float, z: float, h: float, egim: float) -> Color:
	var c := OT.lerp(Color("7c7444"), clampf(0.5 + 0.8 * _nz.get_noise_2d(x * 1.9 + 300.0, z * 1.9), 0.0, 1.0) * 0.55)
	c = c.lerp(TOPRAK, smoothstep(0.1, 0.3, egim))
	if oyuk_derinlik(x, z) > 0.15:
		c = TOPRAK.darkened(0.12)
	if su_var():
		c = c.lerp(KUM, smoothstep(0.75, 0.15, h - SU_Y))
	return c


## Görünen arazi + çarpışma + (kıyıda) su. Döner: kök düğüm (StaticBody3D, katman 1)
## sinir: Vector2(en, boy) → yalnız bu dikdörtgen kurulur, uzak halka yok (başka sahnenin içine gömülen saha)
func kur(host: Node3D, adim := 0.0, sinir := Vector2.ZERO) -> Node3D:
	if sinir != Vector2.ZERO:
		return _kur_sinirli(host, sinir, adim if adim > 0.0 else 1.0)
	if adim <= 0.0:
		adim = 1.0 if not oyuklar.is_empty() else 1.5
	var kok := StaticBody3D.new()
	kok.name = "Arazi"
	kok.set_meta("solid_terrain", true)
	host.add_child(kok)
	var n := int(round(YARI * 2.0 / adim))
	var hs := PackedFloat32Array()
	hs.resize((n + 1) * (n + 1))
	for j in n + 1:
		var z := -YARI + j * adim
		for i in n + 1:
			var x := -YARI + i * adim
			hs[j * (n + 1) + i] = _kenarli(x, z)
	var mi := MeshInstance3D.new()
	mi.name = "AraziAg"
	mi.mesh = _ag(hs, n, adim)
	mi.material_override = Zemin.malzeme()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if float(ayar["yukseklik"]) > 3.0 and String(ayar["tur"]) != "duz" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kok.add_child(mi)
	var hm := HeightMapShape3D.new()
	hm.map_width = n + 1
	hm.map_depth = n + 1
	var olc := PackedFloat32Array()
	olc.resize(hs.size())
	for i in hs.size():
		olc[i] = hs[i] / adim
	hm.map_data = olc
	var cs := CollisionShape3D.new()
	cs.shape = hm
	cs.scale = Vector3.ONE * adim
	kok.add_child(cs)
	# Uzak halka: seyrek ızgara, ortası boş (aynı işlev; kenarda sık ızgara seyreğin doğrusuna oturur)
	var hf := func(x: float, z: float) -> float: return _uzak(x, z)
	var cf := func(x: float, z: float, h: float, e: float) -> Color: return _renk(x, z, h, e)
	for r: Array in [[-UZAK, UZAK, -UZAK, -YARI], [-UZAK, UZAK, YARI, UZAK], [-UZAK, -YARI, -YARI, YARI], [YARI, UZAK, -YARI, YARI]]:
		var m := LowPoly.terrain(r[0], r[1], r[2], r[3], int(round((r[1] - r[0]) / UZAK_ADIM)), int(round((r[3] - r[2]) / UZAK_ADIM)), hf, cf, 1.0)
		m.material_override = Zemin.malzeme()
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		kok.add_child(m)
		var u := CollisionShape3D.new()
		u.shape = m.mesh.create_trimesh_shape()
		kok.add_child(u)
	if su_var():
		kok.add_child(_su())
	return kok


func _kur_sinirli(host: Node3D, sinir: Vector2, adim: float) -> Node3D:
	var hf := func(x: float, z: float) -> float: return y(x, z)
	var cf := func(x: float, z: float, h: float, e: float) -> Color: return _renk(x, z, h, e)
	var m := LowPoly.terrain(-sinir.x * 0.5, sinir.x * 0.5, -sinir.y * 0.5, sinir.y * 0.5, int(ceil(sinir.x / adim)), int(ceil(sinir.y / adim)), hf, cf, 1.0)
	m.name = "Arazi"
	m.material_override = Zemin.kopya(String(ayar["yore"]))
	host.add_child(m)
	LowPoly.solid(m)
	return m


func _uzak(x: float, z: float) -> float:
	return _ham(x, z) if not su_var() else maxf(_ham(x, z), -6.0)


## Sık ızgaranın son 20 metresi seyrek ızgaranın doğrusal yüzeyine oturur: iki ağın arasından gök görünmez
func _kenarli(x: float, z: float) -> float:
	var k := maxf(absf(x), absf(z)) - (YARI - 20.0)
	var h := y(x, z)
	if k <= 0.0:
		return h
	var a := UZAK_ADIM
	var gx := floorf(x / a) * a
	var gz := floorf(z / a) * a
	var u := (x - gx) / a
	var v := (z - gz) / a
	var s := lerpf(lerpf(_uzak(gx, gz), _uzak(gx + a, gz), u), lerpf(_uzak(gx, gz + a), _uzak(gx + a, gz + a), u), v)
	return lerpf(h, s, smoothstep(0.0, 19.0, k))


func _ag(hs: PackedFloat32Array, n: int, adim: float) -> ArrayMesh:
	var m := n + 1
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var col := PackedColorArray()
	var uv := PackedVector2Array()
	pos.resize(m * m)
	nor.resize(m * m)
	col.resize(m * m)
	uv.resize(m * m)
	for j in m:
		var z := -YARI + j * adim
		for i in m:
			var x := -YARI + i * adim
			var k := j * m + i
			var h := hs[k]
			var gx := (hs[j * m + mini(i + 1, n)] - hs[j * m + maxi(i - 1, 0)]) / (2.0 * adim)
			var gz := (hs[mini(j + 1, n) * m + i] - hs[maxi(j - 1, 0) * m + i]) / (2.0 * adim)
			var ny := 1.0 / sqrt(1.0 + gx * gx + gz * gz)
			pos[k] = Vector3(x, h, z)
			nor[k] = Vector3(-gx, 1.0, -gz) * ny
			col[k] = _renk(x, z, h, 1.0 - ny)
			uv[k] = Vector2(x, z) * 0.1
	var idx := PackedInt32Array()
	idx.resize(n * n * 6)
	var q := 0
	for j in n:
		for i in n:
			var a := j * m + i
			idx[q] = a
			idx[q + 1] = a + 1
			idx[q + 2] = a + m
			idx[q + 3] = a + 1
			idx[q + 4] = a + m + 1
			idx[q + 5] = a + m
			q += 6
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pos
	arr[Mesh.ARRAY_NORMAL] = nor
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_INDEX] = idx
	var am := ArrayMesh.new()
	am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return am


func _su() -> MeshInstance3D:
	var w := MeshInstance3D.new()
	w.name = "Water"
	var pm := PlaneMesh.new()
	pm.size = Vector2(UZAK * 2.0, UZAK)
	pm.subdivide_width = 300
	pm.subdivide_depth = 150
	w.mesh = pm
	var sh := ShaderMaterial.new()
	sh.shader = load("res://assets/shaders/water.gdshader")
	w.material_override = sh
	w.position = Vector3(0, SU_Y, UZAK * 0.5 + 20.0)
	w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return w
