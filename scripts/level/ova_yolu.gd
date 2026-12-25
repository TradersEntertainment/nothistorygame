extends RefCounted
## Ordugâhın önündeki geniş toprağın eşyası: araba izi, su yolu, ip çekilmiş at yeri, yük bekleyen katır, odun yığını,
## dinlenen küme, koşumu çözülmüş kağnı, erzak. Yaklaşık 25 metrede bir göze değecek bir şey.
##   serit(p, a, b, gy, tohum, opt)   bir yolun kenarına dizer, yolun kendisi boş kalır (bölümler ve açık dünya çağırabilir)
##   ova(field)                       SiegeField'in setiyle çadırları arasındaki düzlük
##   ac(alan)                         sonradan başka şey konan yeri boşaltır (SiegeField.formation)
## Her küme ayrı düğüm (kökü yolun kenarında, yerel +z yola bakar); uzakta çizilmez. Çarpışma kendi kutularından; ağlar
## yürünen zemine katılmaz ("no_walk").

const Mutfak := preload("res://scripts/level/mutfak.gd")
const Pisir := preload("res://scripts/npc/hayvan_pisir.gd")
const GRUP := "ova_yolu"
const UZAK := 95.0
## Tür → yarıçap (m). Sıra: yan yana aynı tür gelmez.
const YER := {"at": 4.4, "odun": 2.6, "dinlenen": 3.0, "kagni": 4.2, "katir": 2.6, "erzak": 2.4}
const SIRA := ["at", "dinlenen", "odun", "katir", "erzak", "kagni", "dinlenen", "katir"]


# ---------------------------------------------------------------- dizme

## a → b: yolun ekseni (x, z). gy(x, z) → zemin y. opt: ara (m, aynı yanda iki küme arası), pay (yolun yarı eni),
## yan (0 iki yan, 1 yalnız sağ, -1 yalnız sol; sağ = a'dan b'ye bakarken), bos (Callable(x, z, r) → bool: oraya konabilir mi),
## iz (araba izi çizilsin), ark (yol boyunca su yolu)
static func serit(p: Node3D, a: Vector2, b: Vector2, gy: Callable, tohum := 1, opt := {}) -> Array:
	var out: Array = []
	if not Mutfak.acik():
		return out
	var ara: float = opt.get("ara", 25.0)
	var pay: float = opt.get("pay", 3.0)
	var yan: int = opt.get("yan", 0)
	var bos: Callable = opt.get("bos", Callable())
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum * 977 + 13
	var d := (b - a).normalized()
	var sag := Vector2(-d.y, d.x)
	var boy := a.distance_to(b)
	for s: int in ([1, -1] if yan == 0 else [yan]):
		var t := ara * (0.35 if s == 1 else 0.85)
		var i := tohum + (0 if s == 1 else 3)
		while t < boy:
			# Yer doluysa sıradaki türleri, sonra birkaç metre ötesini dener
			for k in 6:
				var tur: String = SIRA[(i + k) % SIRA.size()]
				var r: float = YER[tur]
				var kay: float = [0.0, 3.0, -3.0, 6.0, -5.0, 8.0][k]
				var q: Vector2 = a + d * (t + kay) + sag * s * (pay + r + rn.randf_range(0.2, 1.6))
				if bos.is_valid() and not bool(bos.call(q.x, q.y, r)):
					continue
				var u: Vector2 = -sag * s                      # yola bakan yön
				out.append(kume(p, tur, q, atan2(u.x, u.y) + rn.randf_range(-0.3, 0.3), tohum * 31 + i * 7 + k, gy))
				i += k + 1
				break
			t += ara * rn.randf_range(0.88, 1.12)
	if opt.get("iz", false):
		var y: Array = []
		var n := maxi(2, int(boy / 9.0))
		for k in n + 1:
			y.append(a + d * (boy * k / n) + sag * (sin(k * 1.3 + tohum) * minf(0.7, pay * 0.3)))
		iz(p, y, gy, tohum, bos)
	return out


## Tek küme. q: yeri (x, z), yon: yerel +z'nin döndüğü yön (radyan)
static func kume(p: Node3D, tur: String, q: Vector2, yon: float, tohum: int, gy: Callable) -> Node3D:
	var g := Node3D.new()
	g.name = "Ova_%s_%d" % [tur, tohum]
	var y0 := float(gy.call(q.x, q.y))
	g.position = Vector3(q.x, y0, q.y)
	g.rotation.y = yon
	g.set_meta("no_walk", true)
	g.set_meta("ova_r", float(YER[tur]))
	g.add_to_group(GRUP)
	p.add_child(g, true)
	var c := cos(yon)
	var s := sin(yon)
	var yl := func(x: float, z: float) -> float: return float(gy.call(q.x + x * c + z * s, q.y - x * s + z * c)) - y0
	match tur:
		"at":
			_at_yeri(g, yl, tohum)
		"odun":
			_odun(g, yl, tohum)
		"dinlenen":
			_dinlenen(g, yl, tohum)
		"kagni":
			_kagni(g, yl, tohum)
		"katir":
			_katir(g, yl, tohum)
		_:
			_erzak(g, yl, tohum)
	for n in g.find_children("*", "GeometryInstance3D", true, false):
		var gi := n as GeometryInstance3D
		if gi.visibility_range_end <= 0.0:
			gi.visibility_range_end = UZAK
	return g


static func _v(yl: Callable, x: float, z: float, h := 0.0) -> Vector3:
	return Vector3(x, float(yl.call(x, z)) + h, z)


## Yakından bakılan hayvan: sadeleşmemiş ağ (1.500 üçgenlik sürü ağında katırın dokusu yamuluyordu). Diskte saklanır.
static func _tam_ag(tur: String, H: float, poz: String) -> ArrayMesh:
	var key := "HVTAM|%s|%d|%s|%s" % [tur, roundi(H * 100.0), poz, Pisir.tuz()]
	if Crowd._meshes.has(key) or Crowd._from_disk(key):
		return Crowd._meshes[key]
	var arr: Array = Pisir._derile(tur, H, poz).slice(0, Mesh.ARRAY_MAX)
	var c := PackedColorArray()
	c.resize((arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	c.fill(Color.WHITE)
	arr[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	Crowd._meshes[key] = m
	Crowd._to_disk(key)
	return m


static var _agizlar := {}

## Hayvanın ağzının yeri (kendi yerelinde): ayakta duranın en ileri noktası, otlayanın öne uzanan başının en altı
static func _agiz(tur: String, H: float, poz: String) -> Vector3:
	var key := "%s|%d|%s" % [tur, roundi(H * 100.0), poz]
	if _agizlar.has(key):
		return _agizlar[key]
	var v: PackedVector3Array = _tam_ag(tur, H, poz).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var on := -INF
	for q in v:
		on = maxf(on, q.z)
	var en := Vector3(0, INF, 0)
	var top := Vector3.ZERO
	var n := 0
	for q in v:
		if poz == "otla":
			if q.z > on - 0.4 and q.y < en.y:
				en = q
		elif q.z > on - 0.05:
			top += q
			n += 1
	var o := en if poz == "otla" else top / maxf(1.0, n)
	_agizlar[key] = Vector3(0.0, o.y + 0.07, o.z - 0.1)
	return _agizlar[key]


static func _hayvan(g: Node3D, tur: String, H: float, poz: String, yer: Vector3, yaw: float, kutu := Vector3(0.8, 1.4, 2.0)) -> void:
	var o := MeshInstance3D.new()
	o.name = "Hayvan_" + tur
	o.mesh = _tam_ag(tur, H, poz)
	o.material_override = Pisir.malzeme(tur)
	o.position = yer
	o.rotation.y = yaw
	o.visibility_range_end = 38.0
	g.add_child(o)
	var u := MeshInstance3D.new()
	u.name = "HayvanUzak_" + tur
	u.mesh = Pisir.ag(tur, H, poz, 0)
	u.material_override = o.material_override
	u.transform = o.transform
	u.visibility_range_begin = 38.0
	g.add_child(u)
	Mutfak.kati(g, kutu, yer + Vector3(0, kutu.y * 0.5, 0), rad_to_deg(yaw))


static func _kisiler(g: Node3D, l: Array) -> void:
	Crowd.place(g, l, true, true)


static func _kisi(yer: Vector3, yaw: float, spec: Dictionary, poz: String) -> Array:
	var sp := spec.duplicate()
	sp["pose"] = poz
	return [Transform3D(Basis(Vector3.UP, yaw), yer), sp]


# ---------------------------------------------------------------- kümeler

## İp çekilmiş at yeri: üç kazık arasında gergin ip, ipe bağlı hayvanlar, önlerinde ot, yanda yalak
static func _at_yeri(g: Node3D, yl: Callable, tohum: int) -> void:
	var tepe: Array = []
	var kazik: Array = []
	for i in 3:
		var x := -3.1 + i * 3.1
		var alt := _v(yl, x, 0.9, -0.25)
		var ust := _v(yl, x + 0.05 * (i - 1), 0.9 + 0.04 * (i % 2), 1.32)
		kazik.append([alt, ust, 0.055])
		tepe.append(ust - Vector3(0, 0.14, 0))
		Mutfak.kati(g, Vector3(0.16, 1.3, 0.16), _v(yl, x, 0.9, 0.65))
	Mutfak.direkler(g, kazik, Color("7a5a3c"), tohum)
	for i in 2:
		Stage.rope(g, tepe[i], tepe[i + 1], 0.1, 0.016)
	for i in 3:
		Stage.rope_wrap(g, tepe[i], 0.062, 0.0, 0.07, 3.0, 0.012, Color("a08256"))
	var hay: Array = [["at", 1.45, "dur"], ["katir", 1.36, "otla"], ["at", 1.42, "otla"], ["esek", 1.08, "dur"]]
	for i in 3:
		var h: Array = hay[(tohum + i) % hay.size()]
		var x := -2.15 + i * 2.05
		var yaw: float = [0.12, -0.1, 0.16][(tohum + i) % 3]
		_hayvan(g, h[0], h[1], h[2], _v(yl, x, -0.95), yaw)
		# Yular: ipten hayvanın önüne sarkar (ot yiyende yere kadar)
		var uc := _v(yl, x, -0.95) + Basis(Vector3.UP, yaw) * _agiz(h[0], h[1], h[2])
		var ip: Vector3 = (tepe[0] as Vector3).lerp(tepe[2], (x + 3.1) / 6.2) - Vector3(0, 0.05, 0)
		Stage.rope(g, ip, uc, 0.12, 0.011)
	for i in 2:
		GModel.koy(g, "saman_yigini2", _v(yl, -1.2 + i * 2.4, 0.75, -0.04), tohum * 40.0 + i * 95.0, GModel.gercek_hedef("saman_yigini2", {"kat": "bitki", "carpan": 0.26}))
	Mutfak.yalak(g, Transform3D(Basis(Vector3.UP, 0.12), _v(yl, 3.0, 1.75)), false, Vector3(1.7, 0.44, 0.55))
	Mutfak.kati(g, Vector3(1.7, 0.45, 0.6), _v(yl, 3.0, 1.75, 0.22), 7.0)
	Nature.ground_detail(g, Rect2(-3.4, -2.2, 6.8, 4.0), "straw", 5.0, tohum, yl)
	_kisiler(g, [_kisi(_v(yl, -3.3, 2.1), 2.6, Scenery._H_ISCI, "sit_ground")])


## Odun yığını: istif, yarma kütüğü, saplı balta, yarılmış odunlar
static func _odun(g: Node3D, yl: Callable, tohum: int) -> void:
	var od := Node3D.new()
	od.position = _v(yl, 0.0, -0.9)
	g.add_child(od)
	Mutfak.odun_istifi(od, Vector3(2.7, 0.95, 0.85), tohum)
	Mutfak.kati(od, Vector3(2.7, 0.95, 0.9), Vector3(0, 0.47, 0))
	Mutfak.coklu(g, "esya/el/esya_kutuk", [Mutfak.direk(_v(yl, 0.55, 0.8, -0.03), _v(yl, 0.55, 0.8, 0.44), 0.24, tohum)])
	Mutfak.kati(g, Vector3(0.46, 0.44, 0.46), _v(yl, 0.55, 0.8, 0.22))
	Mutfak.esya(g, "esya_balta", _v(yl, 0.5, 0.86, 0.4), Vector3(0.16, 0.72, 0.09), 65.0, {"egim": Vector3(0, 0, 158)})
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum
	var yar: Array = []
	for i in 9:
		var a := rn.randf() * TAU
		var m := Vector2(0.55, 0.85) + Vector2(cos(a), sin(a)) * rn.randf_range(0.5, 1.15)
		var t := Vector3(cos(a * 2.3), 0, sin(a * 2.3)) * 0.2
		yar.append([_v(yl, m.x, m.y, 0.045) - t, _v(yl, m.x, m.y, 0.05) + t, 0.052])
	Mutfak.direkler(g, yar, Color("b08a5c"), tohum + 5)
	Nature.ground_detail(g, Rect2(-0.6, -0.1, 2.3, 1.9), "chips", 9.0, tohum, yl)
	_kisiler(g, [_kisi(_v(yl, -1.15, 0.55), 0.55, Scenery._H_ISCI, "goge_siper" if tohum % 2 else "sit_ground")])


## Dinlenen küme: sönmeye yüz tutmuş ocak, kilim, testi, iki üç er; yanda çatılmış mızraklar
static func _dinlenen(g: Node3D, yl: Callable, tohum: int) -> void:
	var o := Node3D.new()
	o.position = _v(yl, 0.0, 0.0)
	g.add_child(o)
	Mutfak.yer_ocagi(o, 0.4, tohum % 90, false)
	Mutfak.kati(g, Vector3(0.85, 0.4, 0.85), o.position + Vector3(0, 0.2, 0))
	Mutfak.ates_basi(g, o.position, PI * 0.5, tohum % 90, 3 if tohum % 3 else 2, yl)
	Mutfak.catma(g, _v(yl, 2.35, -0.9), 2 + tohum % 5)


## Koşumu çözülmüş kağnı: oku yerde, öküzler yanında yatıyor, sürücü tekerin dibinde
static func _kagni(g: Node3D, yl: Callable, tohum: int) -> void:
	var k := Node3D.new()
	k.position = _v(yl, -0.6, -0.6)
	k.rotation.y = 1.25 + 0.2 * sin(tohum * 1.7)
	g.add_child(k)
	GModel.koy(k, "kagni2", Vector3(0, 0, 0.85), 0.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.85}))
	Mutfak.kati(k, Vector3(1.7, 1.3, 2.5), Vector3(0, 0.65, 0))
	for i in 3:
		Mutfak.cuval(k, Vector3([-0.28, 0.3, 0.02][i], 0.78, [-0.55, -0.35, 0.35][i]), Vector3(0.56, 0.5, 0.46), i * 70.0 + tohum)
	for i in 2:
		_hayvan(g, "okuz", 1.38, "yat", _v(yl, 1.9 + i * 0.35, -1.2 + i * 1.95), [-0.5, -1.0][i], Vector3(0.9, 0.95, 2.0))
	GModel.koy(g, "saman_yigini2", _v(yl, 3.1, 1.6, -0.04), tohum * 50.0, GModel.gercek_hedef("saman_yigini2", {"kat": "bitki", "carpan": 0.28}))
	_kisiler(g, [_kisi(_v(yl, -1.6, 1.15), 0.3, Scenery._H_ISCI, "sit_ground"), _kisi(_v(yl, -0.7, 1.45), -0.75, Scenery._H_AZAP, "sit_ground")])


## Su arabası: kağnının kasasına iki takozla yatırılmış, halatla bağlanmış su fıçısı; arkasında musluğu, altında kovası.
## Yerel +z ok yönü. (Hazır su arabasının tekeri on iki köşeli, tahtası düz boyaydı.)
static func su_kagnisi(p: Node3D, yer: Vector3, yaw: float) -> Node3D:
	var k := Node3D.new()
	k.name = "SuKagnisi"
	k.position = yer
	k.rotation.y = yaw
	p.add_child(k)
	GModel.koy(k, "kagni2", Vector3(0, 0, 0.85), 0.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.85}))
	Mutfak.kati(k, Vector3(1.8, 1.7, 2.1), Vector3(0, 0.85, 0))
	Mutfak.kati(k, Vector3(0.3, 0.8, 1.7), Vector3(0, 0.4, 1.85))
	var r := 0.44
	var o := Vector3(0, 0.8 + r, -0.12)
	var f := MeshInstance3D.new()
	f.name = "SuFicisi"
	f.mesh = load("res://scripts/level/donanma.gd").fici_ince(0, r, 1.45, Color("6e5136"))
	f.material_override = Props.fici_mat()
	f.transform = Transform3D(Basis(Vector3.UP, Vector3.BACK, Vector3.RIGHT), o)      # tıkaç üstte, fıçı kağnı boyunca
	f.set_meta("no_walk", true)
	k.add_child(f)
	var d: Array = []
	for z: float in [-0.62, 0.38]:      # kasaya enlemesine takoz, iki yanında kama
		d.append([Vector3(-0.5, 0.79, z), Vector3(0.5, 0.79, z), 0.05])
		for sx: float in [-1.0, 1.0]:
			d.append([Vector3(sx * 0.36, 0.77, z), Vector3(sx * 0.3, 1.0, z), 0.05])
	d.append([o + Vector3(0, -0.27, -0.7), o + Vector3(0, -0.28, -0.9), 0.024])      # musluk ve kolu
	d.append([o + Vector3(0, -0.2, -0.84), o + Vector3(0, -0.36, -0.84), 0.016])
	Mutfak.direkler(k, d, Color("6b543a"), 71)
	for z: float in [-0.42, 0.18]:      # kasanın iki yanına bağlı halat
		var yol: Array = [Vector3(-0.56, 0.78, z)]
		for i in 11:
			var a := lerpf(-0.12, PI + 0.12, i / 10.0)
			yol.append(o + Vector3(-cos(a) * (r + 0.025), sin(a) * (r + 0.025), z + 0.12))
		yol.append(Vector3(0.56, 0.78, z))
		var h := MeshInstance3D.new()
		h.mesh = Stage.rope_mesh(yol, 0.016, Color("a88c5e"))
		h.material_override = Stage.rope_material()
		h.set_meta("no_walk", true)
		k.add_child(h)
	Mutfak.esya(k, "esya_kova", Vector3(0.02, 0, -1.02), Vector3(0.36, 0.42, 0.36), 40.0)
	Mutfak.esya(k, "esya/el/esya_testi", Vector3(0.46, 0, -1.2), Vector3(0.24, 0.42, 0.24), 100.0)
	return k


## Yük bekleyen katır: sırtında denk, yerde yüklenecek çuval ve hasır; katırcısı başında
static func _katir(g: Node3D, yl: Callable, tohum: int) -> void:
	var yaw := PI * 0.5 + 0.25 * sin(tohum * 2.1)
	var m := _v(yl, -0.2, -0.5)
	_hayvan(g, "katir", 1.36, "dur", m, yaw, Vector3(0.9, 1.5, 2.0))
	var d := Node3D.new()
	d.position = m
	d.rotation.y = yaw
	g.add_child(d)
	for s: float in [-1.0, 1.0]:
		Mutfak.esya(d, "esya_barut_torbasi", Vector3(s * 0.36, 0.72, -0.08), Vector3(0.36, 0.6, 0.72), 90.0 - 90.0 * s, {"doygunluk": 0.45, "ton": Color(0.9, 0.82, 0.68)})
	for z: float in [-0.28, 0.14]:
		Stage.rope(d, Vector3(-0.5, 1.12, z), Vector3(0.0, 1.45, z), -0.03, 0.013)
		Stage.rope(d, Vector3(0.0, 1.45, z), Vector3(0.5, 1.12, z), -0.03, 0.013)
	Mutfak.coklu(d, "esya/el/esya_hasir_rulo", [Mutfak.direk(Vector3(0, 1.48, -0.555), Vector3(0, 1.48, 0.395), 0.12, 0.6)])      # modelin uzun ekseni y
	for i in 3:
		Mutfak.cuval(g, _v(yl, [0.9, 1.5, 1.15][i], [1.0, 0.85, 1.5][i]), Vector3(0.58, 0.54, 0.5) * ([1.0, 0.9, 1.06][i] as float), i * 65.0 + tohum)
	Mutfak.esya(g, "esya_sepet", _v(yl, 0.25, 1.35), Vector3(0.5, 0.38, 0.5), tohum * 31.0)
	var iki := tohum % 2 == 0
	var l: Array = [_kisi(_v(yl, -1.45, 0.75), 0.9 if iki else 0.2, Scenery._H_ISCI, "sohbet_el" if iki else "goge_siper")]
	if iki:
		l.append(_kisi(_v(yl, -0.6, 1.4), -2.25, Scenery._H_AZAP, "sohbet_dinle"))
	_kisiler(g, l)


## Erzak: sandıklar, fıçılar, çuvallar, su fıçısı; üstüne oturulmuş ya da göğe bakan nöbetçi
static func _erzak(g: Node3D, yl: Callable, tohum: int) -> void:
	for s: Array in [[-0.5, -0.7, 1.0, 8.0], [0.65, -0.62, 0.88, -11.0], [-0.1, 0.25, 0.8, 32.0]]:
		Mutfak.sandik(g, _v(yl, s[0], s[1]), Vector3(1.0, 0.52, 0.6) * float(s[2]), float(s[3]) + tohum % 9)
	Mutfak.fici(g, _v(yl, -1.55, -0.55), tohum * 20.0, 0.95)
	Mutfak.fici(g, _v(yl, -1.5, 0.25), tohum * 33.0, 0.84)
	Mutfak.su_ficisi(g, _v(yl, 1.7, -0.45), 0.4, 0.92)
	for i in 2:
		Mutfak.cuval(g, _v(yl, 1.0 + i * 0.55, 0.45 + i * 0.3), Vector3(0.58, 0.52, 0.5), i * 80.0 + tohum)
	Mutfak.esya(g, "esya/el/esya_testi", _v(yl, 1.9, 0.15), Vector3(0.22, 0.38, 0.22), tohum * 50.0)
	_kisiler(g, [_kisi(_v(yl, -0.75, 1.25), 0.35, Scenery._H_KIRMIZI, "goge_bak" if tohum % 2 else "sit_ground")])


# ---------------------------------------------------------------- iz ve su yolu

static func _nz() -> FastNoiseLite:
	var nz := FastNoiseLite.new()
	nz.seed = 77
	nz.frequency = 0.11
	return nz


## Araba izi: iki dar oluk, arası çiğnenmiş açık toprak. yol: [Vector2 …]; bos(x, z, r) false ise orada kesilir.
static func iz(p: Node3D, yol: Array, gy: Callable, tohum := 1, bos := Callable()) -> void:
	var c := Curve3D.new()
	for i in yol.size():
		var v: Vector2 = yol[i]
		var t: Vector2 = ((yol[mini(i + 1, yol.size() - 1)] as Vector2) - (yol[maxi(i - 1, 0)] as Vector2)) * 0.22
		c.add_point(Vector3(v.x, 0, v.y), Vector3(-t.x, 0, -t.y), Vector3(t.x, 0, t.y))
	var pts := c.tessellate_even_length(5, 0.55)
	var nz := _nz()
	# Parça parça (her ~45 m ayrı ağ): uzaktaki iz çizilmez
	var bas := 0
	while bas < pts.size() - 2:
		var son := mini(bas + 82, pts.size() - 1)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var dolu := false
		for s: Array in [[0.0, 2.3, Color("8d7350"), 0.34], [-0.62, 0.32, Color("6f5538"), 0.6], [0.62, 0.32, Color("6f5538"), 0.6],
				[-0.62, 0.11, Color("46331f"), 0.66], [0.62, 0.11, Color("46331f"), 0.66], [-0.42, 0.1, Color("b79a70"), 0.42], [0.84, 0.1, Color("b79a70"), 0.42]]:
			dolu = _bant(st, pts, bas, son, s[0], s[1], s[2], s[3], nz, gy, tohum, bos) or dolu
		if dolu:
			_yumusak(p, st, "OvaIzi", pts[(bas + son) / 2])
		bas = son


static func _yumusak(p: Node3D, st: SurfaceTool, ad: String, orta: Vector3, parlak := false) -> void:
	var mi := MeshInstance3D.new()
	mi.name = ad
	mi.mesh = st.commit()
	mi.material_override = Nature._soft(parlak)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 120.0
	mi.set_meta("no_walk", true)
	mi.set_meta("soft", true)
	mi.set_meta("ova_orta", orta)
	p.add_child(mi)


## Yola yatık yumuşak kenarlı bant (CampDay._ribbon'un sade hâli). yan: eksenden kayma, w: en
static func _bant(st: SurfaceTool, pts: PackedVector3Array, bas: int, son: int, yan: float, w: float, col: Color, a: float, nz: FastNoiseLite,
		gy: Callable, tohum: int, bos: Callable) -> bool:
	var once: Array = []
	var cizdi := false
	var t := tohum * 13.1 + yan * 7.0
	for k in range(bas, son + 1):
		var c: Vector3 = pts[k]
		var d := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
		var lat := Vector3(-d.z, 0, d.x)
		var m := c + lat * (yan + nz.get_noise_2d(c.x * 0.7 + t, c.z * 0.7) * (0.07 if w < 1.0 else 0.4))
		var hw := w * 0.5 * clampf(1.0 + nz.get_noise_2d(c.x * 1.3, c.z * 1.3 + t) * 0.8, 0.55, 1.45)
		# İz yer yer silinir; başı ve sonu eriyip biter
		var al := a * clampf(0.75 + nz.get_noise_2d(c.x * 0.5 + 40.0, c.z * 0.5 + t) * 0.9, 0.25, 1.0) * clampf(minf(k, pts.size() - 1 - k) / 6.0, 0.0, 1.0)
		if w < 0.5:      # teker oluğu kesintisiz fırça çizgisi değil: sert yerde silinir, yumuşak yerde derinleşir (iki teker ayrı)
			al *= lerpf(0.22, 1.0, smoothstep(-0.28, 0.22, nz.get_noise_2d(c.x * 2.6 + signf(yan) * 23.0, c.z * 2.6 + 17.0)))
		if bos.is_valid() and not bool(bos.call(c.x, c.z, 0.6)):
			once = []
			continue
		var kc := col.lerp(col.darkened(0.12), nz.get_noise_2d(c.x * 3.0, c.z * 3.0 + t) * 0.5 + 0.5)
		var sira: Array = []
		for f: float in [-1.0, -0.45, 0.45, 1.0]:
			var v := m + lat * (hw * f)
			v.y = float(gy.call(v.x, v.z)) + (0.045 if w > 1.0 else 0.055)
			# Oluğun iki yanağı içe eğik ışık alır: düz boya şeridi değil çukur görünür (kör oylama 3)
			var egik := Vector3.UP if w >= 0.5 or w < 0.2 or absf(f) > 0.9 else (Vector3.UP - lat * signf(f) * 0.9).normalized()
			sira.append([v, Color(kc.r, kc.g, kc.b, al if absf(f) < 0.9 else 0.0), egik])
		_dik(st, once, sira)
		cizdi = cizdi or not once.is_empty()
		once = sira
	return cizdi


static func _dik(st: SurfaceTool, once: Array, sira: Array) -> void:
	if once.is_empty():
		return
	for f in sira.size() - 1:
		for vv: Array in [once[f], once[f + 1], sira[f], once[f + 1], sira[f + 1], sira[f]]:
			st.set_color(vv[1])
			st.set_normal(vv[2] if vv.size() > 2 else Vector3.UP)
			st.add_vertex(vv[0])


## Su yolu (yağmur suyunu akıtan ark): iki yanında kazılıp atılmış alçak toprak, dibinde sızan su, kenarında taş ve ot,
## üstünde geçmek için iki kalas. yol: [Vector2 …]
static func ark(p: Node3D, yol: Array, gy: Callable, tohum := 1) -> void:
	var c := Curve3D.new()
	for i in yol.size():
		var v: Vector2 = yol[i]
		var t: Vector2 = ((yol[mini(i + 1, yol.size() - 1)] as Vector2) - (yol[maxi(i - 1, 0)] as Vector2)) * 0.22
		c.add_point(Vector3(v.x, 0, v.y), Vector3(-t.x, 0, -t.y), Vector3(t.x, 0, t.y))
	var pts := c.tessellate_even_length(5, 0.45)
	var nz := _nz()
	var top := SurfaceTool.new()
	top.begin(Mesh.PRIMITIVE_TRIANGLES)
	var su := SurfaceTool.new()
	su.begin(Mesh.PRIMITIVE_TRIANGLES)
	var o1: Array = []
	var o2: Array = []
	var taslar: Array = []
	var rn := RandomNumberGenerator.new()
	rn.seed = tohum + 7
	for k in pts.size():
		var q: Vector3 = pts[k]
		var d := (pts[mini(k + 1, pts.size() - 1)] - pts[maxi(k - 1, 0)]).normalized()
		var lat := Vector3(-d.z, 0, d.x)
		var uc := clampf(minf(k, pts.size() - 1 - k) / 5.0, 0.0, 1.0)
		var s1: Array = []
		for e: Array in [[-1.15, 0.0, 0.0, "6b5236"], [-0.72, 0.13, 0.95, "7d6241"], [-0.42, 0.1, 1.0, "5c452c"], [-0.24, 0.02, 1.0, "35271a"], [0.24, 0.02, 1.0, "35271a"],
				[0.42, 0.09, 1.0, "5c452c"], [0.76, 0.12, 0.95, "7d6241"], [1.2, 0.0, 0.0, "6b5236"]]:
			var x: float = e[0] + nz.get_noise_2d(q.x * 1.7 + e[0] * 9.0, q.z * 1.7) * 0.16
			var v := q + lat * x
			v.y = float(gy.call(v.x, v.z)) + 0.02 + float(e[1]) * uc * (1.0 + nz.get_noise_2d(q.x * 3.1, q.z * 3.1 + e[0] * 5.0) * 0.8)
			var col := Color(e[3] as String)
			s1.append([v, Color(col.r, col.g, col.b, float(e[2]) * uc)])
		_dik(top, o1, s1)
		o1 = s1
		var gen := clampf(0.2 + nz.get_noise_2d(q.x * 0.9 + 11.0, q.z * 0.9) * 0.18, 0.08, 0.3)
		var s2: Array = []
		for f: float in [-1.0, -0.5, 0.5, 1.0]:
			var v := q + lat * (gen * f)
			v.y = float(gy.call(v.x, v.z)) + 0.05
			s2.append([v, Color(0.33, 0.4, 0.42, (0.8 if absf(f) < 0.9 else 0.0) * uc)])
		_dik(su, o2, s2)
		o2 = s2
		if rn.randf() < 0.4:
			var yan := (1.0 if rn.randf() < 0.5 else -1.0) * rn.randf_range(0.4, 0.95)
			taslar.append(q + lat * yan)
	_yumusak(p, top, "OvaArki", pts[pts.size() / 2])
	_yumusak(p, su, "OvaArkSuyu", pts[pts.size() / 2], true)
	var yakin := func(x: float, z: float) -> bool:
		for t: Vector3 in taslar:
			if absf(t.x - x) < 0.45 and absf(t.z - z) < 0.45:
				return true
		return false
	var kutu := Rect2(Vector2(pts[0].x, pts[0].z), Vector2.ZERO)
	for q: Vector3 in pts:
		kutu = kutu.expand(Vector2(q.x, q.z))
	kutu = kutu.grow(1.2)
	for tk: Array in [["pebble", 14.0], ["stone", 2.2], ["grass", 5.0]]:
		var mm := Nature.ground_detail(p, kutu, tk[0], tk[1], tohum + 3, gy, yakin, 900)
		if mm:
			mm.visibility_range_end = 60.0
			mm.set_meta("no_walk", true)
	# Geçit: ortada iki kalas
	var m: Vector3 = pts[pts.size() / 2]
	var dm := (pts[pts.size() / 2 + 1] - m).normalized()
	var lm := Vector3(-dm.z, 0, dm.x)
	var l: Array = []
	for i in 2:
		var o := m + dm * (-0.17 + i * 0.36)
		l.append([Mutfak.kalas_xf(Vector3(0.3, 0.055, 2.3), Vector3(o.x, float(gy.call(o.x, o.z)) + 0.2, o.z), Vector3(0, rad_to_deg(atan2(lm.x, lm.z)) + i * 3.0, 0)), Color("8a6a48").darkened(i * 0.12)])
	Mutfak.kalaslar(p, l)


# ---------------------------------------------------------------- SiegeField'in ovası

## Setin ardındaki yolla (LANE_Z) çadırlar arası. dolu: [[Vector3 yer, yarıçap] …] (bölükler, ateşler, topçu çadırları)
static func ova(f: Node3D, dolu: Array) -> void:
	if not Mutfak.acik() or GModel == null or not GModel.acik():
		return
	var kok := Node3D.new()
	kok.name = "OvaYolu"
	f.add_child(kok)
	var gy := func(x: float, z: float) -> float: return SiegeField.surf(x, z)
	var konan: Array = []
	var bos := func(x: float, z: float, r: float) -> bool:
		if not bool(f.call("_free", x, z, r + 1.0)) or bool(f.call("_near_gap", x, r + 2.2)):
			return false
		if absf(z - SiegeField.LANE_Z) < r + 1.4:
			return false
		for d: Array in dolu + konan:
			var o: Vector3 = d[0]
			if Vector2(o.x - x, o.z - z).length() < r + float(d[1]):
				return false
		return true
	var ekle := func(l: Array) -> void:
		for g: Node3D in l:
			konan.append([g.position, float(g.get_meta("ova_r")) + 1.5])
	# Setin ardındaki yolun ordugâh kenarı: topun iki yanında ayrı ayrı
	for s: Array in [[-165.0, -20.0, 3], [32.0, 165.0, 5]]:
		ekle.call(serit(kok, Vector2(s[0], SiegeField.LANE_Z), Vector2(s[1], SiegeField.LANE_Z), gy, s[2], {"ara": 24.0, "pay": 2.6, "yan": 1, "bos": bos}))
	# İkinci yol: bölüklerin arasından geçen araba yolu
	for s: Array in [[-165.0, -48.0, 2], [66.0, 165.0, 4]]:
		ekle.call(serit(kok, Vector2(s[0], 134.0), Vector2(s[1], 135.0), gy, s[2], {"ara": 27.0, "pay": 2.2, "bos": bos}))
	var izbos := func(x: float, z: float, r: float) -> bool: return bool(f.call("_free", x, z, r))
	iz(kok, [Vector2(-165, 117.2), Vector2(-120, 116.6), Vector2(-75, 117.1), Vector2(-40, 116.7), Vector2(-20, 117.0)], gy, 3, izbos)
	iz(kok, [Vector2(30, 117.0), Vector2(55, 116.6), Vector2(100, 117.2), Vector2(165, 116.8)], gy, 5, izbos)
	for g: float in [-70.0, 70.0]:
		var sx := signf(g)
		# Geçitten ordugâha ve setin ardındaki yoldan topçu çadırlarına sapan izler
		iz(kok, [Vector2(g, 101), Vector2(g + sx * 0.6, 117), Vector2(g - sx * 0.8, 133), Vector2(g + sx * 2.0, 150), Vector2(g + sx * 5.0, 172)], gy, 11 + int(sx), izbos)
		iz(kok, [Vector2(g - sx * 26.0, 117.2), Vector2(g - sx * 21.0, 125), Vector2(g - sx * 9.0, 131.5), Vector2(g + sx * 12.0, 134), Vector2(g + sx * 60.0, 135)], gy, 21 + int(sx), izbos)
	# Topun arkasından topçu çadırlarına giden yol: barut, gülle ve kereste buradan taşınır (iz yassı: kızak yolunu kesmez)
	iz(kok, [Vector2(9.5, 122), Vector2(10.5, 128), Vector2(15, 134), Vector2(18, 141), Vector2(15, 150), Vector2(14, 166)], gy, 41)
	iz(kok, [Vector2(10.5, 127), Vector2(2, 131.5), Vector2(-10, 133), Vector2(-26, 134.5), Vector2(-46, 135), Vector2(-62, 133)], gy, 43)
	# Topçu ordugâhının önü: elle seçilmiş dört küme (yığınların ve çadırların arası)
	for e: Array in [["dinlenen", 21.5, 132.0, PI, 52], ["odun", 36.0, 130.6, PI, 57], ["katir", -30.0, 130.8, 0.2, 60], ["erzak", -40.5, 130.9, PI, 63]]:
		if bos.call(e[1], e[2], float(YER[e[0]]) - 0.4):
			ekle.call([kume(kok, e[0], Vector2(e[1], e[2]), e[3], e[4], gy)])
	for a: Array in [[Vector2(-58, 124), Vector2(-52, 129), Vector2(-45, 131.5), Vector2(-37, 133), 31], [Vector2(80, 122), Vector2(87, 126), Vector2(95, 127.5), Vector2(104, 131), 33]]:
		if bos.call((a[1] as Vector2).x, (a[1] as Vector2).y, 2.0) and bos.call((a[2] as Vector2).x, (a[2] as Vector2).y, 2.0):
			ark(kok, a.slice(0, 4), gy, a[4])
	print("OVA_YOLU kume=%d" % konan.size())
	_ayikla(kok)


## Bölümün kendi eşyası sonradan aynı yere kurulduysa küme kalkar (zemine değmeyen kutuyla fizik sorgusu, bir kez)
static func _ayikla(kok: Node3D) -> void:
	for i in 4:
		if not is_instance_valid(kok) or not kok.is_inside_tree():
			await Engine.get_main_loop().process_frame
			continue
		await kok.get_tree().physics_frame
	if not is_instance_valid(kok) or not kok.is_inside_tree():
		return
	var uzay := kok.get_world_3d().direct_space_state
	for g in kok.get_children():
		if not g.has_meta("ova_r"):
			continue
		var r := float(g.get_meta("ova_r"))
		var haric: Array[RID] = []
		for b in g.find_children("*", "CollisionObject3D", true, false):
			haric.append((b as CollisionObject3D).get_rid())
		var sp := BoxShape3D.new()
		sp.size = Vector3(r * 1.5, 1.2, r * 1.5)
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = sp
		q.transform = (g as Node3D).global_transform * Transform3D(Basis.IDENTITY, Vector3(0, 1.25, 0))
		q.exclude = haric
		var v := uzay.intersect_shape(q, 4)
		if not v.is_empty():
			print("OVA_YOLU kalkti %s: %s" % [g.name, (v[0]["collider"] as Node).get_path() if v[0]["collider"] is Node else "?"])
			g.queue_free()


## alan (SiegeField yerel x-z): sonradan başka şey konacak yerdeki kümeler kalkar
static func ac(f: Node3D, alan: Rect2) -> void:
	var kok := f.get_node_or_null("OvaYolu")
	if kok == null:
		return
	for g in kok.get_children():
		if g.has_meta("ova_r") and alan.grow(float(g.get_meta("ova_r"))).has_point(Vector2((g as Node3D).position.x, (g as Node3D).position.z)):
			g.queue_free()
