extends Node3D
## AÇIK DÜNYA · HALİÇ'İN KUZEY YOLU (17o Pınarlar Vadisi → 18 fıçı köprü, ~1,1 km). Eski dünya (World1453) kuzey kıyısı:
## çiğnenmiş yol ve teker izi, yol boyunca göze değecek yerler, ortada konak, at bağlanan direkler, yolda yürüyenler.
##
##   Yol = preload("res://scripts/acikdunya/halic_yolu.gd")
##   var y := Yol.kur(self, player, "springs")          17o: yolun ilk yarısı (konağa dek)
##   var y := Yol.kur(self, player, "horn_bridge")      18: ikinci yarısı (konaktan köprünün alanına)
##   y.dunya(Vector3) -> Vector3      yol (dünya) konumu → sahne konumu;  y.nokta("konak") -> {"yer","yon"} sahne konumu
##   y.baglar -> Array[Node3D]        at bağlama yerleri (binek.gd: at.bagla(b)); küme "at_baglama"
##   Yol.SATIR                        yol tablosuna girecek satır (yol_tablo.gd biçimi, yerler o sahnenin SAHNE konumu)
##
## Bütün yerler dünya (x, z) konumudur: iki bölgede de aynı yol aynı yerdedir, uyunup öbür sahnede uyanılınca konak değişmez.
## Kurulum karelere yayılır (karede tek parça); yer uzaksa çizilmez ve işlenmez.

const OY := preload("res://scripts/level/ova_yolu.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const Kir := preload("res://scripts/level/kir_esya.gd")
const DON := preload("res://scripts/level/donanma.gd")
const Karadan := preload("res://scripts/level/karadan_kit.gd")
const Pisir := preload("res://scripts/npc/hayvan_pisir.gd")
const YolYeri := preload("res://scripts/acikdunya/yol_yeri.gd")      # büyük yerlerin arasındaki küçük yerler
const YolKenari := preload("res://scripts/acikdunya/yol_kenari.gd")
const VERI := preload("res://scripts/acikdunya/halic_eksen.gd")
const Is := preload("res://scripts/acikdunya/yol_isi.gd")
const Kutuk := preload("res://scripts/level/kutuk.gd")
const TOMRUK := Color("a98056")      # kızak döşemesi: soyulmuş, yağlı

## Yolun ekseni (dünya x, z); z artar. Kadırgaların mahmuzlarının önünden, kıyının otuz metre içinden geçer
const EKSEN := VERI.EKSEN      # kıyı yolunun ekseni; yol ağı da onu kullanır
const KONAK_Z := -620.0
const GOR := 175.0        # yer bu uzaklıktan içeride görünür
const UYAN := 120.0       # ve kişileri canlanır
const UYAN_ARA := 75.0    # küçük yerlerde daha yakından: keçi ve işçi bu uzaklıkta birkaç pikseldir, on iki yer kareyi yormasın

## Konak iki sahnede de aynı dünya yerinde: 17o'da yerel (−1150 − z, x + 920), 18'de (−90 − z, x + 762). y 0: yol.gd zemini bulur.
## Çadırın kapısı yola (yerel +z) bakar: yon PI. "yer" kapının 2,5 m önü (z yanlışlıkla çadırın içiydi, uyanan da çadıra bakıyordu)
const SATIR := [{
	"id": "17o>18", "m": "chapter17o", "sonuc": [], "n": "chapter18", "bitis": [28, 4, 4.0],
	"durak": {"tur": "cadir", "yer": Vector3(-530.0, 0.0, -40.3), "yon": PI, "r": 2.2, "hazir": true},
	"emanet": "", "cikis": {"yer": Vector3(530.0, 3.78, -198.3), "yon": PI},
	"varis": {"yer": Vector3(0.8, 0.0, -3.5), "r": 3.0, "kart": "varis", "in": {"yer": Vector3(29.5, 0.0, -38.5), "r": 7.0}},      # fıçı yığınlarının önü
	"kip": "yaya", "icerik": ["at", "iz", "yan_is", "karsilasma"], "kapi": ["kopru"],
	"karsilasma": {"yer": "CAMP", "donem": "siege", "gece": false, "ilk": Vector2(5.0, 10.0)},
	"yazi_m": "UI_YOL_18|UI_YOL_REST", "yazi_n": "UI_YOL_18N|UI_OBJ18_BARREL", "ek": {}}]

const YOL_BOS := 2.7      # m: yolun ekseninden iki yana boş kalan
var bolge := "springs"
var gece := false
var _sabah_oldu := false
var _parlak: Array = []             # gece aydınlatılan dünya çalıları: [HornWorld, MultiMesh, örnek, kendi rengi]
var _yaprakli: Array = []           # yolun kendi çalıları
var oyuncu: Player
var baglar: Array = []
var at: Node3D                    # yolun atı (binek.gd): bağlı ve kilitli durur, oyuncu serbest kalınca yol.gd açar
var yerler: Array = []            # [{ad, dugum, r}]
var hazir := false
var en_uzun_ms := 0.0             # kurulumun en uzun tek parçası
var olcum: Array = []             # [[ad, ms]…]
signal kuruldu

var _isler: Array = []
var _adlar := {}
var _yuruyen: Array = []
var _bekle := 0.0
var _arazi: Array = []            # bölümün kendi arazisinin gövdeleri (RID)
var _kendi := Rect2()             # ve dünyadaki kutusu
var _uzay: PhysicsDirectSpaceState3D
var _z0 := -1112.0
var _z1 := KONAK_Z


## ata: bölümün kökü. opt: gece (bool), z0, z1 (yolun kurulacak aralığı, dünya z), hemen (hepsi tek karede)
static func kur(ata: Node3D, p_oyuncu: Player, p_bolge: String, opt := {}) -> Node3D:
	var k: Node3D = (load("res://scripts/acikdunya/halic_yolu.gd") as GDScript).new()
	k.name = "HalicYolu"
	k.set("bolge", p_bolge)
	k.set("oyuncu", p_oyuncu)
	k.set("gece", bool(opt.get("gece", p_bolge == "springs")))
	var ilk := p_bolge == "springs"
	k.set("_z0", float(opt.get("z0", EKSEN[0].y if ilk else -760.0)))
	k.set("_z1", float(opt.get("z1", -480.0 if ilk else EKSEN[-1].y)))
	k.transform = World1453.region(p_bolge).affine_inverse()
	ata.add_child(k)
	k.call("_basla", bool(opt.get("hemen", false)))
	return k


## Bölüm yamaçlara çadır ve ağaç serpmeden ÖNCE çağırır: yolun geçtiği yer çadır defterine yazılır. Yola değen çadır yandaki
## boş yere geçer, gövdesi yola düşen ağaç ve ateş konmaz; öbürleri eski yerinde kalır (yolun ortasında çadır duruyordu)
static func yer_ac(ata: Node3D, p_bolge: String) -> void:
	if (load("res://scripts/acikdunya/yol_tablo.gd").kimlik("17o>18") as Dictionary).is_empty():
		return
	var xf := World1453.region(p_bolge).affine_inverse()
	var z: float = EKSEN[0].y
	while z < EKSEN[-1].y:
		Scenery.cadir_kaydet(ata, xf * Vector3(eksen_x(z), 0, z), YOL_BOS)
		z += 2.0


## Bölümün _build'inden çağrılır: yol tablosunda bu geçişin satırı yoksa hiçbir şey kurmaz (bölüm bugünkü gibi)
static func gerekirse(ata: Node3D, p_oyuncu: Player, p_bolge: String, opt := {}) -> Node3D:
	if (load("res://scripts/acikdunya/yol_tablo.gd").kimlik("17o>18") as Dictionary).is_empty():
		return null
	if p_bolge == "horn_bridge" and not load("res://scripts/acikdunya/yol.gd").yolda():
		return null      # 18 menüden açıldı: bu yol yürünmeyecek, açılışı uzatmasın
	return kur(ata, p_oyuncu, p_bolge, opt)


func dunya(p: Vector3) -> Vector3:
	return global_transform * p


func nokta(ad: String) -> Dictionary:
	var a: Array = _adlar.get(ad, [])
	return {} if a.is_empty() else {"yer": global_transform * (a[0] as Vector3), "yon": float(a[1]) + global_rotation.y}


# ---------------------------------------------------------------- zemin ve eksen

static func eksen_x(z: float) -> float:
	var n := EKSEN.size()
	if z <= EKSEN[0].y:
		return EKSEN[0].x
	if z >= EKSEN[n - 1].y:
		return EKSEN[n - 1].x
	for i in n - 1:
		if z <= EKSEN[i + 1].y:
			var a: Vector2 = EKSEN[maxi(i - 1, 0)]
			var b: Vector2 = EKSEN[i]
			var c: Vector2 = EKSEN[i + 1]
			var d: Vector2 = EKSEN[mini(i + 2, n - 1)]
			return cubic_interpolate_in_time(b.x, c.x, a.x, d.x, (z - b.y) / (c.y - b.y), c.y - b.y, a.y - b.y if i > 0 else -(c.y - b.y), d.y - b.y if i < n - 2 else 2.0 * (c.y - b.y))
	return EKSEN[n - 1].x


## Ortak parçalara verilen zemin: dünya (x, z) → dünya y (YerSor biçimi)
func y_dunya(x: float, z: float) -> float:
	var p := global_transform.affine_inverse() * Vector3(x, 0, z)
	return (global_transform * Vector3(p.x, y_al(p.x, p.z), p.z)).y


## Dünya (x, z) → görünen zeminin dünya y'si: bölümün kendi arazisinin üstünde ışın, ötesinde dünyanın görünen yüzeyi
func y_al(x: float, z: float) -> float:
	if _uzay and _kendi.has_point(Vector2(x, z)):
		var p := global_transform * Vector3(x, 0, z)
		var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 70.0, p.z), Vector3(p.x, p.y - 12.0, p.z), 1)
		for i in 10:
			var h := _uzay.intersect_ray(q)
			if h.is_empty():
				break
			if h["rid"] in _arazi:
				return maxf((h["position"] as Vector3).y - global_position.y, HornWorld.north_surf(x, z))      # kuşağın dış ucu dünyanın altında biter
			q.exclude = q.exclude + [h["rid"]]
	return HornWorld.north_surf(x, z)


func _yer(z: float, yan := 0.0) -> Vector3:
	var x := eksen_x(z) + yan
	return Vector3(x, y_al(x, z), z)


# ---------------------------------------------------------------- kurulum

func _basla(hemen: bool) -> void:
	LoadingScreen.is_basladi(self)      # yükleme perdesi yolu da bekler
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not is_inside_tree():
		return
	_uzay = get_world_3d().direct_space_state
	for m: Node in get_parent().find_children("*", "MeshInstance3D", true, false):
		if m.has_meta("solid_terrain") and not is_ancestor_of(m):
			var ab := global_transform.affine_inverse() * (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			var r := Rect2(ab.position.x, ab.position.z, ab.size.x, ab.size.z).abs()
			_kendi = r if _arazi.is_empty() else _kendi.merge(r)
			for b in m.find_children("*", "StaticBody3D", true, false):
				_arazi.append((b as StaticBody3D).get_rid())
	var z := _z0
	while z < _z1:
		_isler.append(["yol", _yol_parca.bind(z, minf(z + 24.0, _z1))])
		z += 24.0
	for s: Array in [[-1106.0, "bas", _bas], [-957.0, "kalafat", _kalafat], [-925.0, "kizak", _kizak], [-850.0, "pinar", _pinar],
			[-770.0, "otlak", _otlak], [-695.0, "kaza", _kaza], [KONAK_Z, "konak", _konak], [-540.0, "mezar", _mezar],
			[-455.0, "balikci", _balikci], [-385.0, "tabya", _tabya], [-318.0, "kereste", _kereste], [-140.0, "varis", _varis]]:
		if float(s[0]) >= _z0 - 5.0 and float(s[0]) <= _z1 + 5.0:
			_isler.append([s[1], s[2]])
	for s: Array in VERI.YERLER:
		if s[3] == bolge:
			_isler.append([s[0], _ara_yer.bind(s)])
	_isler.append(["bitki", _bitkiler])
	_isler.append(["bahar", _bahar])
	_isler.append(["yuruyen", _yuruyenler])
	if hemen or LoadingScreen.nabiz_acik():      # perde açıkken hepsi: oyun içinde takılma olmasın
		while not _isler.is_empty():
			_bir_is()
			LoadingScreen.nabiz("halic_yolu")
		_bitti()


func _bir_is() -> void:
	var j: Array = _isler.pop_front()
	var t := Time.get_ticks_usec()
	(j[1] as Callable).call()
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	olcum.append([j[0], ms])
	en_uzun_ms = maxf(en_uzun_ms, ms)


func _bitti() -> void:
	hazir = true
	LoadingScreen.is_bitti(self)
	get_tree().create_timer(1.0).timeout.connect(_dunya_calisi)
	_uyku()
	kuruldu.emit()


func _process(dt: float) -> void:
	if not _isler.is_empty():
		var t := Time.get_ticks_msec()
		while not _isler.is_empty() and Time.get_ticks_msec() - t < 6:
			_bir_is()
		if _isler.is_empty():
			_bitti()
		return
	if not hazir:
		return
	_yurut(dt)
	_bekle -= dt
	if _bekle <= 0.0:
		_bekle = 0.35
		_uyku()
		if gece and not _sabah_oldu:
			_sabah_bak()


func _goz() -> Vector3:
	var c := get_viewport().get_camera_3d()
	var p := c.global_position if c else (oyuncu.global_position if oyuncu else Vector3.ZERO)
	return global_transform.affine_inverse() * p


func _uyku() -> void:
	var o := _goz()
	for y: Dictionary in yerler:
		var g: Node3D = y["dugum"]
		if not is_instance_valid(g):
			continue
		var u := Vector2(g.position.x - o.x, g.position.z - o.z).length() - float(y["r"])
		g.visible = u < GOR
		g.process_mode = Node.PROCESS_MODE_INHERIT if u < UYAN else Node.PROCESS_MODE_DISABLED


## Yolun kenarında bir yer: kökü yolda değil yanında (yan > 0 deniz), yerel +z yola bakar
func _alan(ad: String, z: float, yan: float, r: float) -> Array:
	var g := Node3D.new()
	g.name = "Yer_" + ad
	g.position = _yer(z, yan)
	g.rotation.y = -PI * 0.5 if yan > 0.0 else PI * 0.5
	g.set_meta("no_walk", true)
	add_child(g)
	yerler.append({"ad": ad, "dugum": g, "r": r})
	var q := Vector2(g.position.x, g.position.z)
	var y0 := g.position.y
	var c := cos(g.rotation.y)
	var s := sin(g.rotation.y)
	var yl := func(lx: float, lz: float) -> float: return y_al(q.x + lx * c + lz * s, q.y - lx * s + lz * c) - y0
	return [g, yl]


## Yolun çapraz gittiği yerde de kenarda durur: yan, yolun o noktadaki yönüne dik
func _ara_yer(s: Array) -> void:
	var z: float = s[1]
	var yan: float = s[2]
	var dx := eksen_x(z + 0.5) - eksen_x(z - 0.5)
	var n := sqrt(1.0 + dx * dx)
	var q := Vector2(eksen_x(z) + yan / n, z - yan * dx / n)
	LoadingScreen.nabiz("halic_yolu")
	var g := YolYeri.kur(self, s[0], Vector3(q.x, y_al(q.x, q.y), q.y),
		{"yon": (-PI * 0.5 if yan > 0.0 else PI * 0.5) + atan(dx), "zemin": y_dunya, "gece": gece, "gor": GOR, "uyan": UYAN_ARA})
	yerler.append({"ad": s[0], "dugum": g, "r": YolYeri.yaricap(s[0])})


static func _v(yl: Callable, x: float, z: float, h := 0.0) -> Vector3:
	return Vector3(x, float(yl.call(x, z)) + h, z)


## Stage.station sahne koordinatı ister
func _isci(g: Node3D, yl: Callable, tur: String, x: float, z: float, bak: Vector3, opts := {}) -> Node3D:
	var o := opts.duplicate()
	var gx := global_transform
	var ters := gx.affine_inverse()
	o["ground"] = func(ax: float, az: float) -> float:
		var p := ters * Vector3(ax, gx.origin.y, az)
		return (gx * Vector3(p.x, y_al(p.x, p.z), p.z)).y
	LoadingScreen.nabiz("halic_yolu")      # kişi kişi: yükleme perdesi donmasın
	return Stage.station(g, tur, g.global_transform * _v(yl, x, z), g.global_transform.basis * bak, o)


func _kisi(g: Node3D, yl: Callable, x: float, z: float, yaw: float, is_ := "", renk := Color("7a5232"), basl := "turban") -> Person:
	var p := Person.new({"coat": renk, "pants": Color("3a3028"), "hat": basl, "mustache": true, "beard": posmod(int(x * 10.0), 2) == 0, "skin": Color("d9a07a")})
	p.set_meta("gderi_tip", "osm_isci" if basl == "turban" else "osm_asker")
	p.set_meta("no_talk", true)
	g.add_child(p)
	p.position = _v(yl, x, z)
	p.rotation.y = yaw
	if is_ != "":
		p.set_activity(is_)
	return p


func _bag(p: Vector3, yon: float, ad := "") -> Node3D:
	var b: Node3D = load("res://scripts/acikdunya/binek.gd").baglama_yeri(self, p, yon)
	baglar.append(b)
	if ad != "":
		_adlar[ad] = [p, yon]
	return b


# ---------------------------------------------------------------- yol

static var _nz: FastNoiseLite

## Çiğnenmiş toprak, iki teker oluğu ve aralarında ezilmiş ot: parçalar uç uca aynı gürültüyle birleşir
func _yol_parca(za: float, zb: float) -> void:
	if _nz == null:
		_nz = FastNoiseLite.new()
		_nz.seed = 1853
		_nz.frequency = 0.11
	var n := maxi(2, int(ceilf((zb - za) / 0.6)))
	var satir: Array = []
	const YAN := [-1.9, -0.95, 0.0, 0.95, 1.9]
	for i in n + 1:
		var z := za + (zb - za) * i / n
		var x := eksen_x(z)
		var d := Vector2(eksen_x(z + 0.5) - eksen_x(z - 0.5), 1.0).normalized()
		var lat := Vector2(-d.y, d.x)
		var ys: Array = []
		for y: float in YAN:
			ys.append(y_al(x + lat.x * y, z + lat.y * y))
		satir.append([Vector2(x, z), lat, ys])
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for s: Array in [[0.0, 2.9, Color("9a8058"), 0.66], [-0.62, 0.52, Color("7a6040"), 0.45], [0.62, 0.52, Color("7a6040"), 0.45],
			[-0.62, 0.2, Color("5a4530"), 0.36], [0.62, 0.2, Color("5a4530"), 0.36], [-0.32, 0.16, Color("b79a70"), 0.34], [0.94, 0.16, Color("b79a70"), 0.34]]:
		var yan: float = s[0]
		var w: float = s[1]
		var t := yan * 7.0
		for i in n + 1:
			var o: Vector2 = satir[i][0]
			var lat: Vector2 = satir[i][1]
			var ys: Array = satir[i][2]
			var ort := yan + _nz.get_noise_2d(o.x * 0.7 + t, o.y * 0.7) * (0.07 if w < 1.0 else 0.35)
			var hw := w * 0.5 * clampf(1.0 + _nz.get_noise_2d(o.x * 1.3, o.y * 1.3 + t) * 0.8, 0.6, 1.4)
			var al := float(s[3]) * clampf(0.82 + _nz.get_noise_2d(o.x * 0.5 + 40.0, o.y * 0.5 + t) * 0.8, 0.35, 1.0)
			al *= clampf(minf(o.y - EKSEN[0].y, EKSEN[-1].y - o.y) / 5.0, 0.0, 1.0)      # yolun iki ucu erir
			var kc := (s[2] as Color).darkened(0.12 * (_nz.get_noise_2d(o.x * 3.0, o.y * 3.0 + t) * 0.5 + 0.5))
			var i0 := v.size()
			for f: float in [-1.0, -0.45, 0.45, 1.0]:
				var u := ort + hw * f
				var k := clampf((u + 1.9) / 0.95, 0.0, 3.999)
				var y := lerpf(ys[int(k)], ys[int(k) + 1], k - int(k)) + (0.045 if w > 1.0 else 0.055)
				v.append(Vector3(o.x + lat.x * u, y, o.y + lat.y * u))
				c.append(Color(kc.r, kc.g, kc.b, al if absf(f) < 0.9 else 0.0))
			if i > 0:
				for f in 3:
					for e: int in [i0 - 4 + f, i0 - 3 + f, i0 + f, i0 - 3 + f, i0 + f + 1, i0 + f]:
						ix.append(e)
	var nr := PackedVector3Array()
	nr.resize(v.size())
	nr.fill(Vector3.UP)
	var arr: Array = []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = nr
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "HalicYolIzi"
	mi.mesh = m
	mi.material_override = Nature._soft()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 130.0
	mi.set_meta("no_walk", true)
	mi.set_meta("soft", true)
	add_child(mi)
	# Yol kenarında taş ve ot tutamları
	var kutu := Rect2(minf(eksen_x(za), eksen_x(zb)) - 5.0, za, absf(eksen_x(za) - eksen_x(zb)) + 10.0, zb - za)
	var disari := func(x: float, z: float) -> bool: return absf(x - eksen_x(z)) > 1.5
	for k: Array in [["grass", 1.6, 70.0], ["pebble", 1.1, 45.0], ["stone", 0.10, 80.0]]:
		var g := Nature.ground_detail(self, kutu, k[0], k[1], int(za) + 5000, y_al, disari, 900)
		if g:
			g.visibility_range_end = k[2]


# ---------------------------------------------------------------- yerler: ilk yarı (17o)

func _bas() -> void:
	var b := _bag(_yer(-1106.0, 4.4), -PI * 0.5, "at_17o")      # ordugâhın ucu, düz yer (öbür yanı dik yamaç)
	if bolge == "springs":
		_at_koy(b)


## Yolun atı. Burada, yükleme perdesinin altında kurulur: Tolga'nın eyerdeki gövdesi ilk kurulumda saniyeler sürebilir
func _at_koy(bag: Node3D) -> void:
	if oyuncu == null:      # bölüm yolu oyuncudan önce kurduysa
		oyuncu = get_tree().get_first_node_in_group("player") as Player
	if oyuncu == null:
		return
	LoadingScreen.nabiz("yol_ati")
	at = load("res://scripts/acikdunya/binek.gd").kur(get_parent(), oyuncu, bag.global_transform * (bag.get_meta("bag_yer") as Vector3),
		bag.global_rotation.y, {"don": Color("7a4a2c"), "ortu": Color("6a2a26")})
	at.set("kilit", true)
	at.add_to_group("yol_ati")
	at.call("bagla", bag)
	LoadingScreen.nabiz("yol_ati")


## Kadırga bakımı: kaynayan zift, kıtık, tokmak; kaldırılmış tekneler yolun hemen yanında
func _kalafat() -> void:
	var a := _alan("kalafat", -955.0, 7.0, 10.0)
	var g: Node3D = a[0]
	var yl: Callable = a[1]
	Mutfak.kazan(g, _v(yl, 0.0, 0.0), 0.95, 0.0, {"icerik": Color("17130f"), "ton": Color(0.45, 0.42, 0.4), "doygunluk": 0.3})
	Mutfak.kati(g, Vector3(1.1, 1.0, 1.1), _v(yl, 0, 0, 0.5))
	Scenery.smoke_column(g, _v(yl, 0.0, 0.0, 0.9), gece)
	for i in 3:
		Mutfak.fici(g, _v(yl, 1.9 + (i % 2) * 0.75, -0.9 + i * 0.5), i * 40.0, [0.9, 0.82, 0.88][i])
	DON.kangal(g, _v(yl, -1.8, 0.9), 0.34, 5, 0.03, Color("b89a6a"), 0.3)
	Mutfak.odun_istifi(_alt(g, _v(yl, -2.6, -1.4), 0.3), Vector3(1.8, 0.7, 0.7), 71)
	var k := _kisi(g, yl, 0.05, -1.05, 0.0, "stir")
	k.give_tool("ladle", {"activity": "stir", "aim": g.global_transform * _v(yl, 0, 0, 0.75), "aim_world": true})
	_isci(g, yl, "hammer_log", 4.4, -1.8, Vector3(-0.2, 0, 1), {"live": true, "hat": "turban"})
	_kisi(g, yl, -1.6, 2.0, 0.6, "arms_folded", Color("3f7a3a"), "bork")


func _alt(g: Node3D, p: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	g.add_child(n)
	return n


## Gemilerin indiği yağlı kızak: tepeden gelen kütükler yolda kesilir; sökülenler köprüye gitmek üzere istifli
func _kizak() -> void:
	var a := _alan("kizak", -926.0, -7.0, 60.0)
	var g: Node3D = a[0]
	var yl: Callable = a[1]
	var kk := _alt(g, Vector3.ZERO)
	Slipway.kutuk_ertele = true
	var rn := RandomNumberGenerator.new()
	rn.seed = 922
	for i in 58:
		var z := -2.0 - i * 1.45 + rn.randf_range(-0.12, 0.12)
		if i < 9 and i % 3 == 1:
			continue      # yola yakın olanlar sökülmeye başlanmış
		var r := rn.randf_range(0.15, 0.2)
		var x := rn.randf_range(-0.25, 0.25)
		var p := _v(yl, x, z, r * 0.35)
		var e := (_v(yl, x + 1.5, z) - _v(yl, x - 1.5, z)).normalized()
		var b := Basis(Quaternion(Vector3.UP, e)) * Basis(Vector3.UP, rn.randf() * TAU)
		Slipway.kutuk_xf(kk, r, rn.randf_range(4.2, 5.0), Transform3D(b, p), TOMRUK.darkened(rn.randf() * 0.18))
	# İstif: sökülen kütükler
	var ist := _alt(g, _v(yl, 5.6, -1.6), 0.15)
	ist.rotation.y += PI * 0.5
	Kutuk.istif(ist, {"alt": 4, "kat": 4, "r": 0.175, "boy": 4.6}, 21)
	Slipway.kutuk_bitir(kk)
	Mutfak.kati(g, Vector3(4.7, 1.3, 1.6), ist.position + Vector3(0, 0.6, 0), rad_to_deg(ist.rotation.y))
	var yag: Array = []
	for i in 16:
		yag.append([_v(yl, rn.randf_range(-1.4, 1.4), -4.0 - i * 4.4, 0.05), Vector2(rn.randf_range(1.4, 2.8), rn.randf_range(3.0, 6.0)), Color(0.16, 0.13, 0.09, 0.55), rn.randf() * 0.4])
	Karadan.lekeler(g, yag)
	_isci(g, yl, "log_pair", 2.9, 1.4, Vector3(1, 0, 0.1), {"live": true})
	OY.kume(self, "kagni", Vector2(eksen_x(-914.0) - 8.5, -914.0), PI * 0.5 + 0.2, 41, y_al)
	yerler.append({"ad": "kizak_kagni", "dugum": get_child(-1), "r": 5.0})


## Vadinin pınarı: taştan inen su, yalakta su içen hayvanlar, tulum ve fıçı dolduran sakalar, çınar gölgesi
func _pinar() -> void:
	var a := _alan("pinar", -850.0, -10.5, 14.0)
	var g: Node3D = a[0]
	var yl: Callable = a[1]
	Kir.pinar(g, _v(yl, 0.0, -1.2, -0.05), 0.0, true, 1453)
	var yx := Transform3D(Basis(Vector3.UP, 0.1), _v(yl, 3.6, 1.4))
	Mutfak.yalak(g, yx, true, Vector3(2.4, 0.5, 0.7))
	Mutfak.kati(g, Vector3(2.4, 0.5, 0.7), yx.origin + Vector3(0, 0.25, 0), 5.7)
	for i in 2:
		OY._hayvan(g, ["at", "katir"][i], [1.45, 1.36][i], "otla", _v(yl, 3.0 + i * 1.5, -0.55), 0.05 - i * 0.12)
	Mutfak.su_ficisi(g, _v(yl, -2.4, 0.4), 0.46, 0.98)
	Mutfak.fici(g, _v(yl, -3.4, 0.1), 30.0, 0.95)
	Mutfak.fici(g, _v(yl, -3.1, 1.05), 70.0, 0.9)
	for i in 3:
		Mutfak.esya(g, "esya/el/esya_testi", _v(yl, -1.35 + i * 0.32, 0.55 + 0.2 * (i % 2)), Vector3(0.24, 0.42, 0.24), i * 70.0)
	Is.kur(g, "su", _v(yl, 0.0, -1.08, 0.14), {"kutu": Vector3(1.3, 0.5, 1.0)})
	var sk := _kisi(g, yl, 0.9, 0.55, -2.5, "crouch", Color("4a6a7a"))
	sk.set_meta("ad_", "saka")
	_isci(g, yl, "carry_basket", -1.4, 2.4, Vector3(-0.7, 0, 0.7))
	Crowd.place(g, [OY._kisi(_v(yl, -5.2, -1.2), 0.9, Scenery._H_AZAP, "sit_ground"), OY._kisi(_v(yl, -5.9, -0.2), 1.3, Scenery._H_KIRMIZI, "sit_ground"),
		OY._kisi(_v(yl, 6.6, 1.2), -1.4, Scenery._H_ISCI, "goge_siper")], false, true)
	DON.bitkiler(g, {"cinar": [Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * 9.5), _v(yl, -6.6, -2.6, -0.15))],
		"cali": [Transform3D(Basis(Vector3.UP, 0.2).scaled(Vector3.ONE * 1.5), _v(yl, 2.2, -2.6)), Transform3D(Basis(Vector3.UP, 1.2).scaled(Vector3.ONE * 1.2), _v(yl, -2.2, -2.2))]}, 260.0)
	Mutfak.kati(g, Vector3(0.9, 3.0, 0.9), _v(yl, -6.6, -2.6, 1.5))
	Karadan.lekeler(g, [[_v(yl, 0.2, 1.6, 0.04), Vector2(2.6, 3.4), Color(0.2, 0.16, 0.1, 0.6), 0.2], [_v(yl, 3.6, 0.5, 0.045), Vector2(3.6, 2.0), Color(0.22, 0.17, 0.11, 0.55), 0.1]])
	_bag(_yer(-838.0, -5.0), PI * 0.5, "at_pinar")


## Otlak: başıboş bırakılmış yük hayvanları, çoban, uzakta çadırlar
func _otlak() -> void:
	var a := _alan("otlak", -770.0, -16.0, 22.0)
	var g: Node3D = a[0]
	var yl: Callable = a[1]
	var l := [["at", 1.45, "otla", -6.0, -3.0, 0.7], ["at", 1.42, "otla", -2.6, 2.6, 2.3], ["at", 1.48, "dur", 2.2, -4.2, -0.6], ["katir", 1.36, "otla", 6.6, 0.8, 1.6],
		["katir", 1.34, "dur", 9.4, -5.5, 0.2], ["esek", 1.08, "otla", -9.8, 1.5, -1.1], ["okuz", 1.4, "otla", 0.6, -10.5, 1.1], ["okuz", 1.38, "yat", 4.2, -9.0, 0.5]]
	for h: Array in l:
		OY._hayvan(g, h[0], h[1], h[2], _v(yl, h[3], h[4]), h[5], Vector3(0.8, 1.4, 2.0) if h[2] != "yat" else Vector3(0.9, 0.9, 2.0))
	Crowd.place(g, [OY._kisi(_v(yl, 0.2, 5.2), 0.5, Scenery._H_ISCI, "sit_ground"), OY._kisi(_v(yl, 5.0, 4.0), -2.2, Scenery._H_AZAP, "sohbet_el")], false, true)
	DON.bitkiler(g, {"cinar": [Transform3D(Basis(Vector3.UP, 1.7).scaled(Vector3.ONE * 8.0), _v(yl, 1.4, 3.2, -0.15))]}, 260.0)
	Mutfak.kati(g, Vector3(0.8, 3.0, 0.8), _v(yl, 1.4, 3.2, 1.5))


## Köprüye giden fıçı kağnısının tekeri çamura batmış; fıçılar kıyıya yuvarlanmış
func _kaza() -> void:
	var a := _alan("kaza", -695.0, 5.2, 16.0)
	var g: Node3D = a[0]
	var yl: Callable = a[1]
	var k := _alt(g, _v(yl, 0.0, 0.0, -0.16), PI * 0.5 - 0.35)
	k.rotation.z = 0.17
	GModel.koy(k, "kagni2", Vector3(0, 0, 0.85), 0.0, GModel.gercek_hedef("kagni2", {"kat": "ahsap", "carpan": 0.85}))
	Mutfak.kati(k, Vector3(1.7, 1.3, 2.5), Vector3(0, 0.65, 0))
	for i in 2:
		Mutfak.fici(k, Vector3(-0.32 + i * 0.6, 0.95, -0.3 + i * 0.1), i * 50.0, 0.9)
	Karadan.lekeler(g, [[_v(yl, -0.4, 0.5, 0.05), Vector2(4.6, 3.2), Color(0.17, 0.13, 0.09, 0.8), 0.3], [_v(yl, 1.8, 1.4, 0.05), Vector2(2.6, 1.8), Color(0.2, 0.15, 0.1, 0.6), 1.0]])
	var yat: Array = [Vector3(3.6, 0, -2.0), Vector3(-2.8, 0, -6.4), Vector3(1.2, 0, -12.5), Vector3(4.9, 0, -14.6), Vector3(-3.6, 0, 1.9)]
	for i in yat.size():
		var n := _alt(g, _v(yl, yat[i].x, yat[i].z), i * 1.3 + 0.4)
		DON.fici_yatik(n, Vector3(0, 0.34, 0), 0.34, 0.95, Color("7a5634").darkened(0.05 * (i % 3)))
		Mutfak.kati(n, Vector3(0.68, 0.68, 0.95), Vector3(0, 0.34, 0))
	for i in 2:
		OY._hayvan(g, "okuz", 1.4, "dur", _v(yl, -4.4 - 0.1 * i, -0.9 + i * 1.5), -PI * 0.5 + 0.1 * i, Vector3(0.9, 1.4, 2.2))
	_isci(g, yl, "carry_barrel", 0.6, -7.6, Vector3(0.1, 0, 1))
	_kisi(g, yl, 1.5, 0.9, -1.9, "push")
	_kisi(g, yl, -2.0, 1.9, 1.9, "sohbet_iki_el", Color("8a6a4a"))


## Konak: yolun yarısı. Oyuncunun yattığı çadır, ateş, atın bağlandığı direk; iki sahnede de aynı
func _konak() -> void:
	var a := _alan("konak", KONAK_Z, -13.0, 16.0)
	var g: Node3D = a[0]
	var yl: Callable = a[1]
	Night.tent(g, _v(yl, 0.0, 0.0), 2.1, Color("e0d4b8"), Color("8a2b22"))
	Night.tent(g, _v(yl, -7.6, -1.8), 1.85, Color("d8c8a0"), Color("3a5a3a")).rotation.y = 0.35
	Night.tent(g, _v(yl, 6.9, -3.2), 1.9, Color("e8dcc0"), Color("8a2b22")).rotation.y = -0.3
	if gece:
		Night.campfire(g, _v(yl, -3.1, 4.6), 0.95)
	else:
		var o := _alt(g, _v(yl, -3.1, 4.6))
		Mutfak.yer_ocagi(o, 0.42, 62, true)
		Mutfak.kati(g, Vector3(0.85, 0.4, 0.85), o.position + Vector3(0, 0.2, 0))
	Mutfak.ates_basi(g, _v(yl, -3.1, 4.6), PI * 0.5, 62, 2, yl)
	Mutfak.catma(g, _v(yl, 3.5, 1.9), 5)
	Mutfak.su_ficisi(g, _v(yl, 2.7, -0.7), 0.42, 0.95)
	Mutfak.cuval(g, _v(yl, -3.9, -0.6), Vector3(0.62, 0.55, 0.52), 20.0)
	Mutfak.cuval(g, _v(yl, -3.4, -1.1), Vector3(0.58, 0.52, 0.5), 80.0)
	Mutfak.odun_istifi(_alt(g, _v(yl, 4.6, -1.5), -0.4), Vector3(1.9, 0.8, 0.75), 63)
	_kisi(g, yl, 7.6, 4.2, -2.6, "arms_folded", Color("6a4a3a"))
	OY._hayvan(g, "at", 1.45, "otla", _v(yl, 9.6, 1.4), 0.3)
	var ka := global_transform.affine_inverse() * g.global_transform
	_adlar["konak"] = [ka * _v(yl, 0.0, 2.9), g.rotation.y]
	_adlar["cadir"] = [ka * _v(yl, 0.0, 0.0), g.rotation.y]
	var b := _bag(ka * _v(yl, 6.4, 5.4), g.rotation.y + PI, "at_konak")
	if bolge == "horn_bridge":
		_at_koy(b)      # gece burada bağlı kalan at


# ---------------------------------------------------------------- yerler: ikinci yarı (18)

## Denizde ve sur dibinde ölenlerin taze mezarları: toprak tümsek, başında tahta; servi, başında bekleyenler
func _mezar() -> void:
	var a := _alan("mezar", -540.0, -14.0, 12.0)
	var g: Node3D = a[0]
	var yl: Callable = a[1]
	var t: Array = []
	var tahta: Array = []
	for i in 11:
		var x := -5.4 + (i % 6) * 2.1 + 0.15 * sin(i * 3.1)
		var z := -0.6 - (i / 6) * 3.4 + 0.12 * cos(i * 2.0)
		t.append([_v(yl, x, z), Vector2(0.5, 1.2), 0.24 + 0.03 * (i % 3), 0.06 * sin(i * 1.7), Color("93754f").darkened(0.05 * (i % 3))])
		tahta.append([_v(yl, x, z - 1.22, -0.25), _v(yl, x + 0.03 * sin(i * 5.0), z - 1.25, 0.72 + 0.08 * (i % 3)), 0.06])
	Kir.tumsekler(g, t, 54)
	Mutfak.direkler(g, tahta, Color("8a7458"), 54)
	DON.bitkiler(g, {"servi": [Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3(0.9, 1.0, 0.9) * 8.4), _v(yl, -7.6, -3.4, -0.1)), Transform3D(Basis(Vector3.UP, 2.0).scaled(Vector3(0.85, 1.0, 0.85) * 7.2), _v(yl, 8.2, -2.4, -0.1)),
		Transform3D(Basis(Vector3.UP, 1.0).scaled(Vector3(0.9, 1.0, 0.9) * 9.2), _v(yl, 2.2, -7.4, -0.1))]}, 420.0)
	Crowd.place(g, [OY._kisi(_v(yl, -1.2, 1.6), PI + 0.1, Scenery._H_KIRMIZI, ""), OY._kisi(_v(yl, 0.1, 1.9), PI - 0.1, Scenery._H_AZAP, ""),
		OY._kisi(_v(yl, 1.6, 1.5), PI - 0.3, Scenery._H_ISCI, "")], false, true)
	_isci(g, yl, "dig", 6.4, 0.4, Vector3(-0.5, 0, -1))


## Kayıkçıların yeri: kumsala çekilmiş kayıklar, kuruyan ağ, ağ onaranlar
func _balikci() -> void:
	var a := _alan("balikci", -455.0, 17.0, 14.0)
	var g: Node3D = a[0]
	var yl: Callable = a[1]
	for k: Array in [[-3.6, -3.2, 2.9], [1.0, -4.0, 3.35], [7.2, -3.0, 2.7]]:
		var n := _alt(g, _v(yl, k[0], k[1], 0.14), k[2])
		n.rotation.z = 0.12
		DON.kayik(n, Vector3.ZERO, 0.0, 1.0, Color("5a4028"), [Color("7a5a34"), Color("3f5f86"), Color("7e2420")][int(absf(k[0])) % 3], {"tohum": int(k[0] * 7.0)})
		Mutfak.kati(n, Vector3(1.4, 0.8, 4.3), Vector3(0, 0.4, 0))
	var dir: Array = []
	for x: float in [-6.4, -2.8, 0.8]:
		dir.append([_v(yl, x, 2.0, -0.3), _v(yl, x, 2.0, 1.95), 0.06])
		Mutfak.kati(g, Vector3(0.16, 1.9, 0.16), _v(yl, x, 2.0, 0.95))
	Mutfak.direkler(g, dir, Color("7a5a3c"), 45)
	for i in 2:
		DON.balik_agi(g, _v(yl, -6.4 + i * 3.6, 2.0, 1.86), _v(yl, -2.8 + i * 3.6, 2.0, 1.86), 1.35, 45 + i)
	DON.ag_yigini(g, _v(yl, 3.6, 0.6), Vector3(1.4, 0.45, 1.0), 46)
	Mutfak.esya(g, "esya_sepet", _v(yl, 2.4, 1.4), Vector3(0.55, 0.4, 0.55), 20.0)
	Crowd.place(g, [OY._kisi(_v(yl, 4.7, 0.9), -1.2, Scenery._H_ISCI, "sit_ground"), OY._kisi(_v(yl, 2.9, 2.2), 2.6, Scenery._H_ESNAF, "sit_ground"),
		OY._kisi(_v(yl, -0.9, -1.4), 2.8, Scenery._H_ISCI, "goge_siper")], false, true)


## Kıyı bataryası: Haliç surlarına çevrili iki bombard, toprak siper, gülle yığını, topçular
func _tabya() -> void:
	var a := _alan("tabya", -385.0, 14.0, 12.0)
	var g: Node3D = a[0]
	var yl: Callable = a[1]
	preload("res://scripts/level/moloz.gd").toprak_set(g, 11.0, 1.1, 1.7, _v(yl, 0.0, -5.0), Color("6a5a40"), 38)
	Mutfak.kati(g, Vector3(11.0, 1.1, 1.6), _v(yl, 0.0, -5.0, 0.55))
	for i in 2:
		var x := -2.6 + i * 5.2
		EsyaModel.bombard(g, _v(yl, x, -2.6, 0.02), 180.0 + (4.0 if i == 0 else -5.0))
		Mutfak.kati(g, Vector3(1.4, 1.3, 2.9), _v(yl, x, -2.6, 0.6))
	for k in 10:
		var lay := 0 if k < 6 else (1 if k < 9 else 2)
		var idx := k if lay == 0 else (k - 6 if lay == 1 else 0)
		EsyaModel.gulle(Props.ball(g, 0.22, _v(yl, 5.4 + (idx % 3) * 0.44 + lay * 0.22, -1.6 + (idx / 3) * 0.44 + lay * 0.22, 0.22 + lay * 0.36), Color("4e4c4a"), Vector3.ONE, 8))
	Mutfak.kati(g, Vector3(1.5, 0.9, 1.1), _v(yl, 5.9, -1.3, 0.45))
	for i in 3:
		if not Mutfak.esya(g, "esya_barut_fici", _v(yl, -6.2 + i * 0.7, -0.9 + 0.2 * (i % 2)), Vector3(0.62, 0.74, 0.62), i * 80.0):
			Mutfak.fici(g, _v(yl, -6.2 + i * 0.7, -0.9), i * 80.0, 0.7)
	Crowd.place(g, [OY._kisi(_v(yl, -4.3, -2.0), PI - 0.4, Scenery._H_KIRMIZI, "goge_siper"), OY._kisi(_v(yl, 0.1, -1.8), 1.9, Scenery._H_MAVI, "sohbet_el"),
		OY._kisi(_v(yl, 1.0, -1.1), -2.0, Scenery._H_AZAP, "sohbet_dinle"), OY._kisi(_v(yl, 4.4, 0.4), 0.3, Scenery._H_KIRMIZI, "sit_ground")], false, true)


## Köprüye giden kereste: ağaç biçenler, yontanlar, istif ve bekleyen kağnı
func _kereste() -> void:
	var a := _alan("kereste", -318.0, -9.0, 14.0)
	var g: Node3D = a[0]
	var yl: Callable = a[1]
	var ist := _alt(g, _v(yl, -5.4, -2.6), 0.12 + PI * 0.5)
	Kutuk.istif(ist, {"alt": 4, "kat": 4, "r": 0.19, "boy": 5.0}, 22)
	Mutfak.kati(g, Vector3(5.1, 1.4, 1.8), ist.position + Vector3(0, 0.65, 0), rad_to_deg(ist.rotation.y))
	_isci(g, yl, "saw_log", -1.6, 0.4, Vector3(0.1, 0, 1), {"live": true})
	_isci(g, yl, "hammer_log", 2.0, -0.6, Vector3(-0.2, 0, 1), {"live": true, "hat": "turban"})
	_isci(g, yl, "chop_log", 5.0, 0.7, Vector3(-0.5, 0, 1), {"live": true})
	_isci(g, yl, "carry_plank", 0.4, 4.4, Vector3(1, 0, 0.1))
	Mutfak.odun_istifi(_alt(g, _v(yl, 7.4, -2.4), -0.5), Vector3(2.2, 0.9, 0.8), 318)
	OY.kume(self, "kagni", Vector2(eksen_x(-341.0) - 8.0, -341.0), PI * 0.5 + 0.35, 58, y_al)
	yerler.append({"ad": "kereste_kagni", "dugum": get_child(-1), "r": 5.0})


## Köprü alanının girişi: atın bırakıldığı direk
func _varis() -> void:
	_bag(_yer(-140.0, -4.0), PI * 0.5, "at_18")


# ---------------------------------------------------------------- bitki ve yürüyenler

func _bitkiler() -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 1718
	var yer := {"cali": [], "defne": [], "cinar": [], "servi": []}
	var z := _z0
	while z < _z1:
		z += rn.randf_range(5.0, 12.0)
		for i in rn.randi_range(1, 3):
			var yan := (rn.randf_range(4.5, 16.0) if rn.randf() < 0.3 else -rn.randf_range(4.0, 55.0))
			var x := eksen_x(z) + yan
			var y := y_al(x, z)
			if y < 0.4 or not _bos(x, z, 3.0):
				continue
			var r := rn.randf()
			var tur := "cali" if r < 0.7 or yan > -9.0 else ("defne" if r < 0.86 else ("cinar" if r < 0.94 else "servi"))
			var boy: float = {"cali": rn.randf_range(0.6, 1.7), "defne": rn.randf_range(1.8, 3.4), "cinar": rn.randf_range(6.0, 9.0), "servi": rn.randf_range(6.0, 9.0)}[tur]
			(yer[tur] as Array).append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3.ONE * boy), Vector3(x, y - 0.1, z)))
	DON.bitkiler(self, {"cinar": yer["cinar"], "servi": yer["servi"]}, 320.0)      # örnek rengi gövdeyi de boyar: ağaçlara verilmez
	var once := get_children()
	DON.bitkiler(self, {"cali": yer["cali"], "defne": yer["defne"]}, 320.0, _yaprak())
	for c in get_children():
		if c is MultiMeshInstance3D and c not in once:
			_yaprakli.append(c)


## Baharın kendisi: Haliç'in yamacında açmış erguvanlar (nisan sonu, mayıs başı), yolun iki yanında ot, gelincik, papatya öbekleri.
## Çiçekler yakında görünür, parça parça çizilir; ağaçlar uzaktan da seçilir
func _bahar() -> void:
	var c := PackedVector2Array()
	var z := _z0
	while z <= _z1:
		c.append(Vector2(eksen_x(z), z))
		z += 4.0
	YolKenari.kur(self, c, {"zemin": y_dunya, "bos": _bos, "agac_en_az_y": 0.6, "parlak": 1.25 if gece else 1.0, "tohum": 1453})


## Dünyanın kendi çalıları yolun ve yerlerin önünü kapatmasın; gece kapkara kalan çalılar yolunkilerle aynı aydınlığa gelir.
## Dünya gece yaprağını açılıştan 0,3 sn sonra boyar (HornWorld._gece_yapragi): ondan sonra çağrılır
func _dunya_calisi() -> void:
	var ters := global_transform.affine_inverse()
	for w: Node in get_parent().find_children("*", "HornWorld", true, false):
		for c in w.get_children():
			var mi := c as MultiMeshInstance3D
			if mi == null or mi.multimesh == null:
				continue
			if String(mi.name).begins_with("Cadirlar"):
				_yakin_cadir(mi, ters)
			if not String(mi.name).begins_with("Kiyi_"):
				continue
			var cali := String(mi.name).begins_with("Kiyi_cali") or String(mi.name).begins_with("Kiyi_defne")
			var mm := mi.multimesh
			var xf := ters * mi.global_transform
			for i in mm.instance_count:
				var t := mm.get_instance_transform(i)
				var p := xf * t.origin
				if p.z < _z0 - 60.0 or p.z > _z1 + 60.0:
					continue
				if p.z > _z0 and p.z < _z1 and (absf(p.x - eksen_x(p.z)) < 4.4 or not _bos(p.x, p.z, 2.0)):
					mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), t.origin - Vector3(0, 4.0, 0)))
				elif gece and not _sabah_oldu and cali and mm.use_colors:
					_parlak.append([w, mm, i, mm.get_instance_color(i)])
					mm.set_instance_color(i, mm.get_instance_color(i) * Color(1.75, 1.85, 1.7))


## Gece için parlatılan yapraklar şafakta kendi rengine döner (17o biterken güneş doğuyor, çalılar neon yeşili kalıyordu).
## Dünya kendi gece rengini sakladığı listeden geri yazar (HornWorld._yaprak): doğru renk o listede varsa oradan alınır
func _sabah_bak() -> void:
	var e := get_viewport().find_world_3d().environment
	var gok := e.sky.sky_material as ProceduralSkyMaterial if e and e.sky else null
	if gok == null or gok.sky_top_color.get_luminance() < 0.2:
		return
	_sabah_oldu = true
	for p: Array in _parlak:
		if not is_instance_valid(p[0]):
			continue
		var c: Color = p[3]
		for y: Array in p[0].get("_yaprak"):
			if y[0] == p[1]:
				var r: PackedColorArray = y[1]
				if r[p[2]].r > c.r * 1.5:      # liste parlatılmış rengi saklamış
					r[p[2]] = c
					y[1] = r
				else:
					c = r[p[2]]
		(p[1] as MultiMesh).set_instance_color(p[2], c)
	_parlak.clear()
	for mi: MultiMeshInstance3D in _yaprakli:
		if is_instance_valid(mi) and mi.multimesh.use_colors:
			for i in mi.multimesh.instance_count:
				mi.multimesh.set_instance_color(i, Color.WHITE)


## Dünyanın uzaktan bakılsın diye yapılmış sade çadırlarından yola 34 m'den yakın olanın yerine gerçek (katı) çadır gelir
func _yakin_cadir(mi: MultiMeshInstance3D, ters: Transform3D) -> void:
	var mm := mi.multimesh
	var xf := ters * mi.global_transform
	for i in mm.instance_count:
		var t := xf * mm.get_instance_transform(i)
		var p := t.origin
		var yan := p.x - eksen_x(p.z)
		if p.z < _z0 or p.z > _z1 or absf(yan) > 34.0 or t.basis.get_scale().x < 0.1:
			continue
		var c := mm.get_instance_color(i) if mm.use_colors else Color("e0d4b8")
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.001), mm.get_instance_transform(i).origin - Vector3(0, 6.0, 0)))
		if absf(yan) < 7.0 or not _bos(p.x, p.z, 1.0):
			continue
		var dip := Scenery.cadir_zemini(y_al, p, 2.1)
		if dip == INF:
			continue
		var kirmizi := c.r > c.g * 2.0
		Night.tent(self, Vector3(p.x, dip - 0.06, p.z), 2.35, Color("e0d4b8") if kirmizi else c, Color("8a2b22")).rotation.y = -PI * 0.5 * signf(yan)      # kapı yola


## Karşılaşmanın denenecek yerleri: oyuncunun gittiği yönde, yolun kenarında (ortası ata açık kalır). İki yanı deniz ve
## yamaç: önündeki yelpazeden rastgele seçilen nokta yola düşmüyor, 100 m yürüyen kimseyle karşılaşmıyordu
func olay_yerleri(p: Vector3, ileri: Vector3, yakin: float, uzak: float) -> Array:
	var l := global_transform.affine_inverse() * p
	var s := signf((global_transform.basis.inverse() * ileri).z)
	var out: Array = []
	for k in 4:
		var z := l.z + s * randf_range(lerpf(yakin, uzak, 0.55), uzak)      # yol boydan boya görünür: yakında beliren olmaz
		if z < _z0 + 6.0 or z > _z1 - 6.0:
			continue
		var x := eksen_x(z) + randf_range(2.4, 3.8) * (1.0 if randf() < 0.5 else -1.0)      # yolun kenarı: at ortadan geçer
		if _bos(x, z, 3.0):
			out.append(global_transform * Vector3(x, y_al(x, z), z))
	return out


func _bos(x: float, z: float, pay: float) -> bool:
	for y: Dictionary in yerler:
		var g: Node3D = y["dugum"]
		if Vector2(g.position.x - x, g.position.z - z).length() < minf(float(y["r"]), 22.0) + pay:
			return false
		# Yoldan bakınca yerin önünü kapatmasın
		if absf(z - g.position.z) < 13.0 and (x - eksen_x(z)) * (g.position.x - eksen_x(g.position.z)) > 0.0 and absf(x - eksen_x(z)) < absf(g.position.x - eksen_x(g.position.z)):
			return false
	return true


## Yaprağın örnek rengi: gece ortam ışığı yaprağın koyu yeşilini kapkara bırakıyor, yakındaki çalı kesilmiş kâğıt gibi duruyordu
func _yaprak() -> Array:
	return [Color(1.12, 1.07, 1.1), Color(1.04, 1.03, 1.08), Color(1.18, 1.09, 1.06)] if gece else []


## Yolda gidenler: köprüye yük götüren üç hamal ve karşıdan gelen atlı
func _yuruyenler() -> void:
	var l: Array = []
	for i in 3:
		var p := Person.new({"coat": [Color("7a5232"), Color("4a6a7a"), Color("8a6a4a")][i], "pants": Color("3a3028"), "hat": "turban", "mustache": true, "beard": i == 1, "skin": Color("d9a07a")})
		p.set_meta("gderi_tip", "osm_isci")
		p.set_meta("no_talk", true)
		add_child(p)
		p.carry(["sack", "basket", "plank"][i])
		l.append({"d": p, "ara": i * 2.1, "yan": 0.55 * sin(i * 2.2) - 1.3})
	_yuruyen.append({"kisi": l, "z": _z0 + 60.0 if bolge == "springs" else KONAK_Z + 70.0, "hiz": 1.15, "yon": 1.0, "a": _z0 + 30.0, "b": _z1 - 10.0})
	# Karşıdan gelen ulak
	var at := Horse.new(Color("5a3a24"), Color("7e2420"))
	add_child(at)
	var ul := Person.new({"coat": Color("7e2420"), "pants": Color("3a3028"), "hat": "turban", "mustache": true, "beard": false, "skin": Color("d9a07a")})
	ul.set_meta("no_talk", true)
	add_child(ul)
	at.mount(ul)
	at.speed = 3.3
	_yuruyen.append({"kisi": [{"d": at, "ara": 0.0, "yan": 1.25}], "z": _z0 + (_z1 - _z0) * 0.55, "hiz": 3.3, "yon": -1.0, "a": _z0 + 30.0, "b": _z1 - 10.0})
	_kutuk_ceken()
	for k: Dictionary in _yuruyen:
		_kafile_koy(k)


## Köprüye kütük çeken bir çift öküz: önde yedekçi, arkada kütüğü kollayan. Kütük zincirle boyunduruğa bağlı, yerde sürünür
func _kutuk_ceken() -> void:
	const YAN := -3.0
	var l: Array = []
	for i in 2:
		var o := Ox.new([Color("8a5a36"), Color("6e4a30")][i])
		add_child(o)
		l.append({"d": o, "ara": 0.0, "yan": YAN - 0.62 + i * 1.24, "cekil_yan": YAN - 0.62 + i * 1.24})
	var b := Node3D.new()
	add_child(b)
	Mutfak.direkler(b, [[Vector3(-1.05, 1.32, 0.0), Vector3(1.05, 1.32, 0.0), 0.06]], Color("6b4a2e"), 65)
	Stage.rope(b, Vector3(0, 1.26, 0), Vector3(0, 0.36, -2.75), 0.1, 0.022)
	l.append({"d": b, "ara": -0.62, "yan": YAN, "cekil_yan": YAN})
	var k := Node3D.new()
	add_child(k)
	Kutuk.kur(k, [[Vector3(0, 0.22, -2.2), Vector3(0, 0.22, 2.2), 0.23]], 23)
	Mutfak.kati(k, Vector3(0.46, 0.46, 4.4), Vector3(0, 0.23, 0))
	l.append({"d": k, "ara": 4.35, "yan": YAN, "cekil_yan": YAN})
	for i in 2:
		var p := Person.new({"coat": [Color("7a5232"), Color("8a6a4a")][i], "pants": Color("3a3028"), "hat": "turban", "mustache": true, "beard": i == 0, "skin": Color("d9a07a")})
		p.set_meta("gderi_tip", "osm_isci")
		p.set_meta("no_talk", true)
		add_child(p)
		var yn: float = YAN - [0.1, 0.65][i]
		l.append({"d": p, "ara": [-2.5, 5.6][i], "yan": yn, "cekil_yan": yn})
	_yuruyen.append({"kisi": l, "z": -1035.0 if bolge == "springs" else KONAK_Z + 165.0, "hiz": 0.75, "yon": 1.0, "a": _z0 + 30.0, "b": _z1 - 16.0})


const CEKIL_YAN := 3.0      # m: atlı gelince yolun kıyısına bu kadar açılırlar (atın "önümde insan var" payı 2,8)

func _yurut(dt: float) -> void:
	var o := _goz()
	# Atlı yaklaşınca yoldan çekilirler: at, aynı yöne yürüyen hamalların ardında 175 m boyunca adım adım gidiyordu
	var atli := Vector3.INF
	if is_instance_valid(at) and at.call("binili"):
		atli = global_transform.affine_inverse() * (at.call("yer") as Vector3)
	for k: Dictionary in _yuruyen:
		for i: Dictionary in k["kisi"]:
			var kz := float(k["z"]) - float(i["ara"]) * float(k["yon"])
			var yakin := atli != Vector3.INF and absf(kz - atli.z) < 20.0 and absf(atli.x - eksen_x(atli.z)) < 4.0
			i["cekil"] = move_toward(float(i.get("cekil", 0.0)), 1.0 if yakin else 0.0, dt * (0.9 if yakin else 0.4))
		k["z"] = float(k["z"]) + float(k["hiz"]) * float(k["yon"]) * dt
		if float(k["z"]) > float(k["b"]) or float(k["z"]) < float(k["a"]):
			var bas: float = k["a"] if float(k["yon"]) > 0.0 else k["b"]
			if absf(o.z - bas) > 90.0 and absf(o.z - float(k["z"])) > 90.0:
				k["z"] = bas      # kimse görmezken yolun başına döner
			else:
				k["z"] = clampf(float(k["z"]), float(k["a"]), float(k["b"]))      # yük bırakılacak yerde bekler
		_kafile_koy(k, absf(o.z - float(k["z"])))


func _kafile_koy(k: Dictionary, uz := 0.0) -> void:
	for i: Dictionary in k["kisi"]:
		var d: Node3D = i["d"]
		d.visible = uz < GOR
		d.process_mode = Node.PROCESS_MODE_INHERIT if uz < UYAN else Node.PROCESS_MODE_DISABLED
		if uz > GOR:
			continue
		var z := float(k["z"]) - float(i["ara"]) * float(k["yon"])
		var yan := float(i["yan"])
		var p := _yer(z, lerpf(yan, float(i.get("cekil_yan", signf(yan) * CEKIL_YAN)), smoothstep(0.0, 1.0, float(i.get("cekil", 0.0)))))
		if d is Horse:
			(d as Horse).speed = 3.3 if z > float(k["a"]) + 0.5 else 0.0
		d.position = p
		d.rotation.y = atan2(eksen_x(z + 0.5) - eksen_x(z - 0.5), 1.0) + (0.0 if float(k["yon"]) > 0.0 else PI)
