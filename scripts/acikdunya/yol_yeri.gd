extends Node3D
## ORTAK PARÇA · YOL KENARINDA BİR YER: iki durak arasındaki boş mesafeye bakılacak ya da kısa süre uğranacak bir yer koyar.
## Kurulur:  YolYeri.kur(host, "kuyu", Vector3(4, 0, 10), {"yon": 0.6})      türler: YolYeri.TURLER
## Yeni tür kod istemez: ad yerine Kum Havuzu belgesinin yolu verilir, kur(host, "res://…/yer.kum", yer, {"r": 6.0}); belgedeki her
##           varlık kendi altındaki zemine oturur (belgenin ortası yerin kökü, yolu +z yanı)
## Ayarlar:  yon (yaw; yerin yüzü yerel +z, yola bakar) · zemin (x, z) → y, dünya (YerSor; verilmezse bölümün zemini, o da yoksa ışın)
##           gece (ateş yanar, yaprak rengi) · kadro {"isci", "esnaf", "nefer", "er", "er2": kişi tarifi} · sancak (model adı)
##           is (false: E ile yapılan iş konmaz) · gor, uyan (m: bu uzaklıktan içeride görünür, kişileri canlanır; gor 0 = hep açık)
## Uzaktan görünenler pişmiş ağdır (Crowd.place, OY._hayvan); canlı kişi yalnız işi olanda.

const OY := preload("res://scripts/level/ova_yolu.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")
const DON := preload("res://scripts/level/donanma.gd")
const Karadan := preload("res://scripts/level/karadan_kit.gd")
const Moloz := preload("res://scripts/level/moloz.gd")
const Is := preload("res://scripts/acikdunya/yol_isi.gd")
const YerSor := preload("res://scripts/level/yer_sor.gd")
const Kutuk := preload("res://scripts/level/kutuk.gd")
const KOMUR := Color("1d1815")

## tür: [yarıçap (m), ad]
const TURLER := {"deve": [8.0, "Deve konağı"], "nobet": [6.0, "Sancaklı nöbet yeri"], "bag": [9.0, "Yanık bağ evi"], "keci": [7.0, "Keçi güden çoban"],
	"istif": [6.0, "Kütük istifi"], "kuyu": [6.0, "Yol kuyusu"], "fici": [7.0, "Fıçı yığını"]}
const AYAR := {"yon": 0.0, "gece": false, "sancak": "sancak2", "is": true, "gor": 175.0, "uyan": 120.0,
	"kadro": {"isci": Scenery._H_ISCI, "esnaf": Scenery._H_ESNAF, "nefer": Scenery._H_AZAP, "er": Scenery._H_KIRMIZI, "er2": Scenery._H_MAVI}}
const YAPRAK_GECE := [Color(1.12, 1.07, 1.1), Color(1.04, 1.03, 1.08), Color(1.18, 1.09, 1.06)]

var tur := ""
var ayar := {}
var _dunya_y := Callable()      # (x, z) → y, dünya
var _ic: Node3D
var _bekle := 0.0


static func kur(host: Node3D, p_tur: String, yer: Vector3, p_ayar := {}) -> Node3D:
	if not TURLER.has(p_tur) and not p_tur.ends_with(".kum"):
		push_error("YolYeri: bilinmeyen tür '%s'" % p_tur)
		return null
	var n: Node3D = (load("res://scripts/acikdunya/yol_yeri.gd") as GDScript).new()
	n.name = "YolYeri_%s" % p_tur.get_file().get_basename()
	var a := AYAR.duplicate(true)
	a.merge(p_ayar, true)
	var k: Dictionary = AYAR["kadro"].duplicate()
	k.merge(p_ayar.get("kadro", {}), true)
	a["kadro"] = k
	n.set("tur", p_tur)
	n.set("ayar", a)
	n.position = yer
	n.rotation.y = float(a["yon"])
	n.set_meta("no_walk", true)
	host.add_child(n, true)
	return n


func _ready() -> void:
	_ic = Node3D.new()
	_ic.set_meta("no_walk", true)
	add_child(_ic)
	_dunya_y = YerSor.bic(ayar.get("zemin", Callable()))
	var yl: Callable = _yerel_zemin if _dunya_y.is_valid() else _isinla
	if TURLER.has(tur):
		(get_script() as Object).call(tur, _ic, yl, ayar)
	else:
		_belgeden(_ic, yl)
	set_process(float(ayar["gor"]) > 0.0)


## Yolun kenarından ya da ortasından bu yerin kapladığı yarıçap (m)
static func yaricap(p_tur: String, p_ayar := {}) -> float:
	return float(TURLER[p_tur][0]) if TURLER.has(p_tur) else float(p_ayar.get("r", 8.0))


## Kum Havuzu belgesi: varlıklar katalogdan kurulur. Betikler yalnız burada yüklenir (belge kullanmayan yol onlara bağlı kalmasın)
func _belgeden(g: Node3D, yl: Callable) -> void:
	var b: Object = load("res://scripts/kum/belge.gd").oku(tur)
	var katalog: GDScript = load("res://scripts/kum/katalog.gd")
	for v: Dictionary in b.get("varliklar"):
		var n: Node3D = katalog.kur(g, String(v["kayit"]), v["ayar"], int(v["tohum"]), float(v["olcek"]))
		if n == null:
			continue
		var p: Vector3 = v["konum"]
		n.position = _v(yl, p.x, p.z, p.y)
		n.rotation.y = deg_to_rad(float(v["yaw"]))
		LoadingScreen.nabiz("yol_yeri")


## Yerin kendi yerelindeki (x, z) → zeminin kök düğüme göre yüksekliği
func _yerel_zemin(x: float, z: float) -> float:
	var p := global_transform * Vector3(x, 0, z)
	return float(_dunya_y.call(p.x, p.z)) - global_position.y


func _isinla(x: float, z: float) -> float:
	var p := global_transform * Vector3(x, 0, z)
	var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 12, 0), p - Vector3(0, 12, 0), 1)
	for i in 6:
		var h := get_world_3d().direct_space_state.intersect_ray(q)
		if h.is_empty():
			break
		if not is_ancestor_of(h["collider"]) and Unclip.standable(h["collider"], h["shape"]):      # yerin kendi eşyası, oyuncu ve kişiler zemin değil
			return (h["position"] as Vector3).y - global_position.y
		q.exclude = q.exclude + [h["rid"]]
	return 0.0


func _process(dt: float) -> void:
	_bekle -= dt
	if _bekle > 0.0:
		return
	_bekle = 0.35
	var c := get_viewport().get_camera_3d()
	if c == null:
		return
	var u := Vector2(c.global_position.x - global_position.x, c.global_position.z - global_position.z).length() - yaricap(tur, ayar)
	_ic.visible = u < float(ayar["gor"])
	_ic.process_mode = Node.PROCESS_MODE_INHERIT if u < float(ayar["uyan"]) else Node.PROCESS_MODE_DISABLED


# ---------------------------------------------------------------- türler: g = iç kök, yl = yerin zemini, a = ayarlar

static func _v(yl: Callable, x: float, z: float, h := 0.0) -> Vector3:
	return Vector3(x, float(yl.call(x, z)) + h, z)


static func _alt(g: Node3D, p: Vector3, yaw := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = yaw
	g.add_child(n)
	return n


## Çalışan canlı kişi (Stage.station): zemini yerin zeminidir
static func _isci(g: Node3D, yl: Callable, is_: String, x: float, z: float, bak: Vector3, opts := {}) -> Node3D:
	var o := opts.duplicate()
	var gx := g.global_transform
	var ters := gx.affine_inverse()
	o["ground"] = func(ax: float, az: float) -> float:
		var p := ters * Vector3(ax, gx.origin.y, az)
		return (gx * _v(yl, p.x, p.z)).y
	LoadingScreen.nabiz("yol_yeri")      # kişi kişi: yükleme perdesi donmasın
	return Stage.station(g, is_, gx * _v(yl, x, z), gx.basis * bak, o)


## Çökmüş yük develeri: yükü inmiş, ot yiyen; deveciler ateşin başında
static func deve(g: Node3D, yl: Callable, a: Dictionary) -> void:
	for d: Array in [["yat", -4.6, -1.6, 0.55], ["yat", -1.5, -3.4, 0.15], ["yat", 4.4, -2.6, -0.5]]:
		OY._hayvan(g, "deve", 1.78, d[0], _v(yl, d[1], d[2]), d[3], Vector3(1.2, 1.3, 2.4))
	OY._hayvan(g, "deve", 1.78, "dur", _v(yl, 1.7, -4.4), -0.25, Vector3(1.0, 2.0, 2.4))
	for k: Array in [[-2.7, 0.9, 20.0], [-2.1, 1.3, 75.0], [-2.5, 1.7, 130.0], [2.6, 0.2, 40.0], [3.2, 0.6, 100.0]]:
		Mutfak.cuval(g, _v(yl, k[0], k[1]), Vector3(0.6, 0.5, 0.5), k[2])
	Mutfak.sandik(g, _v(yl, 3.3, -0.4), Vector3(0.7, 0.45, 0.5), 25.0)
	GModel.koy(g, "saman_yigini2", _v(yl, -3.6, -4.6, -0.04), 60.0, GModel.gercek_hedef("saman_yigini2", {"kat": "bitki", "carpan": 0.3}))
	_ates(g, _v(yl, 0.4, 1.6), 21, a["gece"])
	Crowd.place(g, [OY._kisi(_v(yl, 1.6, 2.2), -2.0, a["kadro"]["isci"], "sit_ground"), OY._kisi(_v(yl, -0.9, 2.1), 2.2, a["kadro"]["esnaf"], "sit_ground"),
		OY._kisi(_v(yl, -3.2, 0.0), 2.4, a["kadro"]["isci"], "goge_siper")], false, true)
	Nature.ground_detail(g, Rect2(-5.0, -5.0, 10.0, 6.0), "straw", 2.4, 91, yl)


static func _ates(g: Node3D, p: Vector3, tohum: int, gece: bool) -> void:
	if gece:
		Night.campfire(g, p, 0.7)
	else:
		var o := Node3D.new()
		o.position = p
		g.add_child(o)
		Mutfak.yer_ocagi(o, 0.36, tohum, true)
	Mutfak.kati(g, Vector3(0.8, 0.4, 0.8), p + Vector3(0, 0.2, 0))


## Sancaklı nöbet yeri: kıyıyı gözleyen erler, çatılmış mızraklar, çekilirken yolu yarıp geçmiş kalkan arabası ve izi
static func nobet(g: Node3D, yl: Callable, a: Dictionary) -> void:
	var hd := GModel.gercek_hedef(a["sancak"], {"kat": "kumas", "yaw": 90.0})
	if GModel.koy(g, a["sancak"], _v(yl, 0.0, -0.8), 0.0, hd) != null:
		Mutfak.kati(g, Vector3(0.16, 3.0, 0.16), _v(yl, 0.0, -0.8, 1.5))
	Mutfak.catma(g, _v(yl, -2.2, -0.6), 7)
	_ates(g, _v(yl, 2.0, 0.3), 33, a["gece"])
	Mutfak.odun_istifi(_alt(g, _v(yl, 3.6, -0.9), 0.4), Vector3(1.3, 0.55, 0.6), 34)
	var m := _alt(g, _v(yl, -4.6, -1.2), 0.35)      # yüzü karşı kıyıya, desteği yola
	Mutfak.manto(m, 2.4, 1.9, true, 5)
	Mutfak.kati(m, Vector3(2.5, 2.0, 1.2), Vector3(0, 1.0, 0.45))
	# İki tekerin izi: perdeden yola, eğrilerek
	var iz: Array = []
	for i in 13:
		var u := i / 12.0
		var o := Vector2(-4.7 + 2.6 * u * u, 0.1 + 6.6 * u)
		var yon := atan2(5.2 * u, 6.6)
		for s: float in [-1.27, 1.27]:
			var q := o + Vector2(cos(yon), -sin(yon)) * s
			iz.append([_v(yl, q.x, q.y, 0.035), Vector2(0.3, 0.72), Color(0.2, 0.15, 0.1, 0.62), yon])
	Karadan.lekeler(g, iz)
	var mz: Dictionary = a["kadro"]["er"].duplicate()
	mz["arm"] = "spear"
	Crowd.place(g, [OY._kisi(_v(yl, 0.9, -1.5), PI + 0.2, mz, ""), OY._kisi(_v(yl, -1.0, 1.0), 0.15, mz, ""),
		OY._kisi(_v(yl, 2.9, 1.0), -2.3, a["kadro"]["nefer"], "sit_ground"), OY._kisi(_v(yl, 1.2, 1.3), 2.4, a["kadro"]["er2"], "sit_ground")], false, true)


## Yanık bağ evi: çatısı içine çökmüş taş duvarlar, kömür mertekler, hâlâ tüten yığın; önünde çiğnenmiş bağ
static func bag(g: Node3D, yl: Callable, a: Dictionary) -> void:
	# Ayakta kalan duvar parçaları: tek tek moloz taş, tepesi yıkıldığı yerden kırık; üst sıralar isli
	var rt := RandomNumberGenerator.new()
	rt.seed = 87
	var tasl: Array = []
	for d: Array in [[Vector2(-2.2, -4.4), 90.0, 2.4, 2.3], [Vector2(0.6, -4.4), 90.0, 3.4, 1.4], [Vector2(-3.2, -2.7), 0.0, 3.4, 1.7],
			[Vector2(2.6, -3.3), 0.0, 2.6, 2.6], [Vector2(-2.1, -1.1), 90.0, 1.9, 0.8], [Vector2(1.7, -1.1), 90.0, 1.8, 1.9]]:
		var u := Vector2(0, 1) if d[1] == 0.0 else Vector2(1, 0)      # duvarın boyunca
		var boy: float = d[2]
		var yuk: float = d[3]
		var h := 0.0
		var sira := 0
		while h < yuk:
			var sh := rt.randf_range(0.17, 0.25)
			var t := -boy * 0.5 - (0.18 if sira % 2 else 0.0)
			while t < boy * 0.5:
				var en := rt.randf_range(0.26, 0.5)
				var m: float = t + en * 0.5
				var tepe := yuk * (0.62 + 0.38 * sin(m * 2.1 + yuk * 3.0) * cos(m * 0.9)) + 0.12
				if h < tepe:
					var q: Vector2 = d[0] + u * m + Vector2(u.y, u.x) * rt.randf_range(-0.03, 0.03)
					var isli := smoothstep(0.5, 1.7, h) * 0.55 + rt.randf() * 0.16
					tasl.append([_v(yl, q.x, q.y, h - 0.06), Vector3(en, sh + 0.02, rt.randf_range(0.4, 0.48)), float(d[1]) - 90.0 + rt.randf_range(-4.0, 4.0),
						Color("9c8f7a").darkened(rt.randf() * 0.18).lerp(KOMUR, isli)])
				t += en
			h += sh
			sira += 1
		var z0 := float(yl.call((d[0] as Vector2).x, (d[0] as Vector2).y))
		Mutfak.kati(g, Vector3(0.5, yuk, boy), Vector3((d[0] as Vector2).x, z0 + yuk * 0.5, (d[0] as Vector2).y), d[1])
	Karadan.kaba(g, tasl, "BagEvi_Duvar")
	var c := _v(yl, -0.2, -2.8)
	Moloz.dolgu(g, c + Vector3(0, -0.04, 0), 2.1, 0.5, Color("2c2520"), 14, 88)
	var rn := RandomNumberGenerator.new()
	rn.seed = 88
	var tas: Array = []
	for i in 46:
		var aci := rn.randf() * TAU
		var d := rn.randf_range(1.6, 4.4)
		var q := Vector2(c.x + cos(aci) * d, c.z + sin(aci) * d * 0.8)
		tas.append([_v(yl, q.x, q.y, 0.03), rn.randf_range(0.1, 0.32), i % 4 == 0])
	Moloz.serp(g, tas, rn, "BagEvi_Tas")
	# Mertekler: ucu yığında, öbür ucu ayakta kalan duvarda; ikisi düşmüş
	Mutfak.direkler(g, [[c + Vector3(-0.4, 0.3, 0.6), _v(yl, -2.3, -4.3, 2.32), 0.09], [c + Vector3(0.7, 0.25, -0.3), _v(yl, 2.55, -3.9, 2.55), 0.1],
		[c + Vector3(-0.2, 0.35, 0.9), _v(yl, 2.6, -2.7, 2.5), 0.08], [c + Vector3(-1.3, 0.42, -0.6), c + Vector3(1.5, 0.55, 0.9), 0.1],
		[_v(yl, -0.7, -0.9, -0.2), _v(yl, -0.72, -0.92, 1.75), 0.09], [_v(yl, 0.55, -0.7, 0.07), _v(yl, 1.9, 0.9, 0.09), 0.08]], KOMUR, 89)
	Karadan.lekeler(g, [[c + Vector3(0, 0.03, 0.4), Vector2(8.6, 7.4), Color(0.06, 0.05, 0.045, 0.72), 0.3], [_v(yl, 1.3, 0.6, 0.045), Vector2(3.4, 2.4), Color(0.08, 0.07, 0.06, 0.5), 0.9]])
	Vfx.smolder(g, c + Vector3(0.2, 0.5, 0.2), 0.8, a["gece"])
	# Bağ: herekler ve bağ kütükleri, sıra sıra; yarısı devrilmiş
	var her: Array = []
	var kut: Array = []
	var yap: Array = []
	for s in 3:
		for i in 7:
			var x := 4.6 + s * 1.7 + rn.randf_range(-0.12, 0.12)
			var z := -5.2 + i * 1.35 + rn.randf_range(-0.12, 0.12)
			var p := _v(yl, x, z)
			var yat := rn.randf() < 0.35
			her.append([p - Vector3(0, 0.1, 0), p + (Vector3(rn.randf_range(-1, 1), 0.12, rn.randf_range(-1, 1)) if yat else Vector3(rn.randf_range(-0.12, 0.12), 1.25, rn.randf_range(-0.1, 0.1))), 0.024])
			var u := p + Vector3(0.09, 0.42, 0.05)
			kut.append([p + Vector3(0.06, -0.06, 0), u, 0.045])
			kut.append([u, u + Vector3(rn.randf_range(-0.3, 0.3), 0.3, rn.randf_range(-0.25, 0.25)), 0.02])
			if not yat:
				yap.append(Transform3D(Basis(Vector3.UP, rn.randf() * TAU).scaled(Vector3(0.42, 0.5, 0.42) * rn.randf_range(0.8, 1.2)), p + Vector3(0, 0.34, 0)))
	Mutfak.direkler(g, her, Color("7d6a50"), 90)
	Mutfak.direkler(g, kut, Color("4a3a2b"), 92)
	DON.bitkiler(g, {"cali": yap}, 140.0, YAPRAK_GECE if a["gece"] else [])


## Keçi güden çoban: üç keçi dolaşır, biri yatar; çoban değneğine dayanmış, köpeksiz
static func keci(g: Node3D, yl: Callable, a: Dictionary) -> void:
	for i in 4:
		var k := Goat.new()
		k.bounds = Rect2(-6.0, -4.5, 12.0, 7.0)
		k.zemin = yl
		k.position = _v(yl, [-3.4, 0.8, 4.0, -0.8][i], [-1.4, 0.6, -2.2, -3.4][i])
		k.rotation.y = i * 1.9
		g.add_child(k)
	var p := _v(yl, 1.4, 2.9)
	Crowd.place(g, [OY._kisi(p, PI - 0.3, a["kadro"]["isci"], "goge_siper"), OY._kisi(_v(yl, -4.6, 1.8), 1.2, a["kadro"]["isci"], "sit_ground")], false, true)
	Mutfak.direkler(g, [[_v(yl, -4.05, 2.15, 0.02), _v(yl, -5.35, 1.35, 0.06), 0.02]], Color("6b4e32"), 77)      # oturanın yanında yerde değnek
	DON.bitkiler(g, {"defne": [Transform3D(Basis(Vector3.UP, 0.8).scaled(Vector3.ONE * 2.6), _v(yl, -5.6, -0.4, -0.1))]}, 260.0, YAPRAK_GECE if a["gece"] else [])


## Kızağa ve köprüye kesilmiş kütükler: istif, don yağı fıçıları, kütük yağlayan. Yolda kalan son kütüğü oyuncu itebilir
static func istif(g: Node3D, yl: Callable, a: Dictionary) -> void:
	var ist := _alt(g, _v(yl, 0.0, -1.9, -0.03))
	Kutuk.istif(ist, {"alt": 4, "kat": 3, "r": 0.21, "boy": 3.5}, 12)
	Mutfak.kati(g, Vector3(3.6, 1.1, 1.9), ist.position + Vector3(0, 0.55, 0))
	for i in 4:
		Mutfak.fici(g, _v(yl, 3.0 + (i % 2) * 0.76, -2.4 + (i / 2) * 0.78), i * 50.0, [0.95, 0.9, 0.88, 0.94][i])
	Karadan.lekeler(g, [[_v(yl, 3.3, -1.0, 0.04), Vector2(2.4, 1.6), Color(0.16, 0.13, 0.09, 0.6), 0.2], [_v(yl, -3.4, -0.6, 0.045), Vector2(2.4, 1.8), Color(0.16, 0.13, 0.09, 0.5), 0.8]])
	Nature.ground_detail(g, Rect2(-3.0, -1.2, 6.0, 3.6), "chips", 5.0, 93, yl)
	var st: Node3D = _isci(g, yl, "grease_log", -3.5, -1.6, Vector3(0.3, 0, 1), {"live": true, "hat": "turban"})
	Crowd.place(g, [OY._kisi(_v(yl, 4.6, -0.6), -1.9, a["kadro"]["isci"], "sit_ground")], false, true)
	if not a["is"]:
		return
	var kim: Array = st.get_meta("who", [])
	var ters := g.global_transform.affine_inverse()
	Is.kur(g, "kutuk", _v(yl, 0.0, 1.75), {"r": 0.24, "boy": 3.2, "yon": PI, "yol": 2.45, "isci": kim[0] if not kim.is_empty() else null,
		"zemin": func(x: float, z: float) -> float:
			var q := ters * Vector3(x, g.global_position.y, z)
			return (g.global_transform * _v(yl, q.x, q.z)).y})


## Yol kuyusu: taş bilezik, çıkrık, yalak, ağzına dek dolu fıçı; su içen nöbetçi. Fıçıdan oyuncu da içer
static func kuyu(g: Node3D, yl: Callable, a: Dictionary) -> void:
	var k := _v(yl, 0.0, -1.2)
	IstHalicKit.kuyu_bilezigi(g, k + Vector3(0, -0.1, 0), 0.78, 0.92, Color("b4a384"))
	Mutfak.kati(g, Vector3(1.5, 0.85, 1.5), k + Vector3(0, 0.42, 0))
	Mutfak.direkler(g, [[k + Vector3(-1.0, -0.4, 0), k + Vector3(-0.98, 2.05, 0), 0.075], [k + Vector3(1.0, -0.4, 0), k + Vector3(0.98, 2.05, 0), 0.075],
		[k + Vector3(-1.25, 1.95, 0), k + Vector3(1.25, 1.95, 0), 0.085]], Color("6e5238"), 71)
	Stage.rope_wrap(g, k + Vector3(0, 1.95, 0), 0.09, 0.0, 0.3, 6.0, 0.013, Color("a08256"))
	Stage.rope(g, k + Vector3(0.05, 1.87, 0), k + Vector3(0.05, 0.98, 0), 0.0, 0.013)
	Mutfak.kova(g, k + Vector3(0.05, 0.72, 0), 0.15, 0.27, Color("3f5a5c"))
	var yx := Transform3D(Basis(Vector3.UP, 0.08), _v(yl, -2.9, -0.5))
	Mutfak.yalak(g, yx, true, Vector3(2.0, 0.5, 0.7))
	Mutfak.kati(g, Vector3(2.0, 0.5, 0.7), yx.origin + Vector3(0, 0.25, 0), 4.6)
	OY._hayvan(g, "at", 1.45, "otla", _v(yl, -3.1, -2.45), 0.05)
	var f := _v(yl, 1.9, 0.5)
	Mutfak.su_ficisi(g, f, 0.44, 0.92)
	if a["is"]:
		Is.kur(g, "su", f + Vector3(0, 0.92, 0), {"kutu": Vector3(0.86, 0.4, 0.86)})
	_isci(g, yl, "drink", 0.15, 1.05, Vector3(-0.5, 0, 1))      # fıçıya yaklaşan oyuncunun önünü kesmesin
	for i in 2:
		Mutfak.esya(g, "esya/el/esya_testi", _v(yl, 2.75, 0.2 + i * 0.36), Vector3(0.24, 0.42, 0.24), i * 80.0)
	Karadan.lekeler(g, [[_v(yl, 1.2, 0.6, 0.04), Vector2(3.0, 2.2), Color(0.2, 0.16, 0.1, 0.6), 0.3], [_v(yl, -2.8, 0.2, 0.045), Vector2(3.0, 1.6), Color(0.22, 0.17, 0.11, 0.55), 0.1]])
	DON.bitkiler(g, {"incir": [Transform3D(Basis(Vector3.UP, 0.9).scaled(Vector3.ONE * 4.6), _v(yl, 3.9, -2.6, -0.1))]}, 260.0)


## Köprünün boş fıçıları: 18'de suya inecek fıçılar burada bekler; halat saran işçi, yük bekleyen kağnı
static func fici(g: Node3D, yl: Callable, a: Dictionary) -> void:
	for s in 2:
		var n := _alt(g, _v(yl, -3.0 + s * 4.6, -2.0), 0.06 - s * 0.14)
		for i in 9:
			var kat := 0 if i < 4 else (1 if i < 7 else 2)
			var k: int = i - [0, 4, 7][kat]
			DON.fici_yatik(n, Vector3((k - (3 - kat) * 0.5) * 0.72, 0.36 + kat * 0.62, 0.05 * sin(i * 2.2)), 0.36, 0.98, Color("7a5634").darkened(0.05 * (i % 3)))
		Mutfak.kati(n, Vector3(2.9, 1.7, 1.05), Vector3(0, 0.85, 0))
	for i in 3:
		Mutfak.fici(g, _v(yl, 4.6 + (i % 2) * 0.8, -1.0 + i * 0.5), i * 60.0, 1.0)
	DON.kangal(g, _v(yl, -0.7, 0.4), 0.4, 6, 0.032, Color("b89a6a"), 0.5)
	_isci(g, yl, "coil_rope", 0.9, 0.7, Vector3(-0.3, 0, 1))
	Crowd.place(g, [OY._kisi(_v(yl, -3.0, 0.4), 0.7, a["kadro"]["isci"], "sohbet_el"), OY._kisi(_v(yl, -2.1, 1.0), -2.3, a["kadro"]["nefer"], "sohbet_dinle")], false, true)
