extends Node3D
## BİRLİK: sahneye konan ve KENDİ BAŞINA savaşan asker topluluğu. Kökün yeri birliğin ortası, önü +Z.
##   const KumBirlik := preload("res://scripts/kum/birlik.gd")
##   KumBirlik.kur(self, {"tur": "yeniceri", "taraf": "a", "sayi": 60, "yer": [0, 0, 30], "yon": 180})
## Karşısına başka taraftan bir birlik daha konunca savaş kendiliğinden başlar (yönetici: birlik_savas.gd). Ayarların hepsi
## ayar_tanimi()'nda; yeni asker türü birlik_veri/ klasörüne bir .json'dur. "durgun": true → dizili durur, savaşmaz (kum havuzu).

const Veri := preload("res://scripts/kum/birlik_veri.gd")
const C := preload("res://scripts/kum/birlik_cekirdek.gd")
const Alan := preload("res://scripts/kum/birlik_alan.gd")
const Gorunus := preload("res://scripts/kum/birlik_gorunus.gd")

const VARSAYILAN := {"tur": "yeniceri", "taraf": "a", "sayi": 40, "duzen": "", "en": 0.0, "emir": "general", "ates": "", "oyuncu": "yok",
	"renk": "", "yakin": -1, "ad": "", "tohum": 1, "durgun": false, "cesit": 0, "kademeli": false}
const EN_COK := 400

signal durum_degisti(eski: String, yeni: String)
signal dagildi
signal bitti(sonuc: Dictionary)
signal hazirlaniyor(oran: float)      # "kademeli": true iken, figürler ilk kez pişerken (0…1)
signal hazir                          # görünüş yerinde

var ayar := {}
var birim: C.Birim                # savaş sürerken çekirdekteki kaydı
var savas: Node                   # KumSavas (birlik_savas.gd)
var _on: Node3D                   # durağan görünüş
var _emirler: Array = []          # savaş kurulmadan verilenler
var _pisiyor := false
var _basla_bekler := false


static func kur(host: Node3D, p_ayar := {}) -> Node3D:
	var b = new()
	b.ayar = VARSAYILAN.duplicate()
	for k: String in p_ayar:
		b.ayar[k] = p_ayar[k]
	if p_ayar.has("rol"):
		b.ayar["tur"] = str(p_ayar["rol"])
	if not str(b.ayar["tur"]) in Veri.turler():
		Veri.uyar("BIRLIK tur yok: %s yerine %s" % [b.ayar["tur"], VARSAYILAN["tur"]])
		b.ayar["tur"] = VARSAYILAN["tur"]
	b.ayar["sayi"] = clampi(int(b.ayar["sayi"]), 1, EN_COK)
	b.name = "Birlik_" + str(b.ayar["tur"])
	var y: Variant = p_ayar.get("yer")
	if y is Array and (y as Array).size() >= 3:
		b.position = Vector3(float(y[0]), float(y[1]), float(y[2]))
	elif y is Vector3:
		b.position = y
	b.rotation.y = deg_to_rad(float(p_ayar.get("yon", 0.0)))
	host.add_child(b)
	return b


# ------------------------------------------------------------------ önceden hazırlık

## Birliğin figürleri önbellekte mi (değilse kur() ilk seferde birkaç saniye tutar)
static func hazir_mi(p_ayar: Dictionary) -> bool:
	return _figurler(p_ayar).all(func(t: Dictionary) -> bool: return Gorunus.Figur.hazir_mi(t))


## Figürleri kare kare pişirir: yükleme ekranında `await KumBirlik.hazirla({"tur": "yeniceri"})`. her(oran) isteğe bağlı
static func hazirla(p_ayar: Dictionary, her := Callable()) -> void:
	var l := _figurler(p_ayar)
	for k in l.size():
		_bildir(her, float(k) / l.size())
		await Gorunus.Figur.hazirla(l[k])
	_bildir(her, 1.0)


## Pişerken soran silinmiş olabilir (editörde sil / geri al): sahibi gitmiş çağrı atlanır, pişirme sürer
static func _bildir(her: Callable, oran: float) -> void:
	if her.is_valid() and is_instance_valid(her.get_object()):
		her.call(oran)


static func _figurler(a: Dictionary) -> Array:
	var o := []
	for q: Array in Gorunus.tanimlar(Veri.tur(str(a.get("tur", a.get("rol", VARSAYILAN["tur"])))), int(a.get("cesit", 0))):
		for t: Dictionary in q:
			if not t in o:
				o.append(t)
	return o


# ------------------------------------------------------------------ katalog

static func turler() -> Array[String]:
	return Veri.turler()


static func tur_adi(t: String) -> Dictionary:
	return Veri.tur(t).get("ad", {"tr": t, "en": t})


static func ayar_tanimi() -> Dictionary:
	return {"tur": {"secenek": turler(), "varsayilan": "yeniceri"}, "taraf": {"secenek": [], "varsayilan": "a"},
		"sayi": {"secenek": [8, 16, 24, 40, 60, 90, 120, 200], "varsayilan": 40},
		"duzen": {"secenek": ["", "saf", "kol", "kare", "daginik"], "varsayilan": ""}, "en": {"secenek": [], "varsayilan": 0.0},
		"emir": {"secenek": ["general", "bekle", "tut"], "varsayilan": "general"}, "ates": {"secenek": ["", "serbest", "salvo", "yok"], "varsayilan": ""},
		"oyuncu": {"secenek": ["yok", "dusman", "dost"], "varsayilan": "yok"}, "renk": {"secenek": [], "varsayilan": ""}}


## Birliğin yerde kapladığı alan (en, derinlik; m)
static func ayak_izi(p_ayar: Dictionary) -> Vector2:
	var k := _kutu(_cekirdek(p_ayar))
	return Vector2(k.size.x, k.size.z)


static func _cekirdek(a: Dictionary) -> C:
	var c := C.new(int(a.get("tohum", 1)), Alan.duz(Rect2(-60, -60, 120, 120)))
	var b := c.birim_ekle(Veri.tur(str(a.get("tur", "yeniceri"))), str(a.get("taraf", "a")), clampi(int(a.get("sayi", 40)), 1, EN_COK), Vector2.ZERO, 0.0, _sec(a))
	gorunus_ayari(b, a)
	return c


## Görünüş seçenekleri: sancağın rengi, kaç ayrı modelle (0: türün hepsi)
static func gorunus_ayari(b: C.Birim, a: Dictionary) -> void:
	if str(a.get("renk", "")) != "":
		b.set_meta("renk", Color(str(a["renk"])))
	b.set_meta("cesit", int(a.get("cesit", 0)))


static func _sec(a: Dictionary) -> Dictionary:
	var s := {"ad": str(a.get("ad", "")), "general": str(a.get("emir", "general")) == "general", "en": float(a.get("en", 0.0)),
		"oyuncu": {"dusman": 1, "dost": -1}.get(str(a.get("oyuncu", "yok")), 0)}
	if str(a.get("duzen", "")) != "":
		s["duzen"] = str(a["duzen"])
	if str(a.get("ates", "")) != "":
		s["ates"] = str(a["ates"])
	return s


static func _kutu(c: C) -> AABB:
	var k := AABB(Vector3(c.poz[0].x, 0, c.poz[0].y), Vector3.ZERO)
	for p in c.poz:
		k = k.expand(Vector3(p.x, 0, p.y))
	k = k.grow(0.45)
	k.position.y = 0.0
	k.size.y = 2.6 if c.birimler[0].binek else 1.95
	return k


func yerel_kutu() -> AABB:
	return _kutu(_on.c) if _on != null else _kutu(_cekirdek(ayar))


# ------------------------------------------------------------------ yaşam

func _ready() -> void:
	set_notify_transform(true)
	if bool(ayar["kademeli"]) and not hazir_mi(ayar):
		_pisiyor = true
		await hazirla(ayar, _ilerle)
		_pisiyor = false
		if not is_inside_tree() or is_queued_for_deletion():
			return
	_dizil()
	hazir.emit()
	if _basla_bekler or not bool(ayar["durgun"]):
		basla()


func _ilerle(oran: float) -> void:
	hazirlaniyor.emit(oran)


func _notification(ne: int) -> void:
	if ne == NOTIFICATION_TRANSFORM_CHANGED and _on != null and _on.visible and is_inside_tree():
		_tasi.call_deferred()


## Dizili duran görünüş
func _dizil() -> void:
	if _on != null:
		_on.queue_free()
	var c := _cekirdek(ayar)
	_on = Gorunus.kur(self, c)
	_tasi()


func _tasi() -> void:
	if _on == null or not is_inside_tree() or not _on.is_inside_tree():
		return
	var kam := get_viewport().get_camera_3d()
	_on.dondur(global_transform.orthonormalized(), _zemin, kam.global_position if kam != null else Vector3.INF)


var _kademe_t := 0.0
var _kademe_yer := Vector3.INF

func _process(dt: float) -> void:
	_kademe_t += dt
	if _kademe_t < 0.2 or _on == null or not _on.visible:
		return
	_kademe_t = 0.0
	var kam := get_viewport().get_camera_3d()
	if kam != null and (_kademe_yer == Vector3.INF or kam.global_position.distance_to(_kademe_yer) > 1.0):
		_kademe_yer = kam.global_position
		_on.kademe(_kademe_yer)


func _zemin(p: Vector3) -> float:
	var d := get_world_3d().direct_space_state
	var s := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2.5, 0), p - Vector3(0, 12, 0), Alan.MASKE)
	var r := d.intersect_ray(s) if d != null else {}
	return (r["position"] as Vector3).y if not r.is_empty() else p.y


## Bütün savaşı başlatır (yanındaki birliklerle birlikte)
func basla() -> void:
	if _pisiyor:
		_basla_bekler = true      # figürler hazır olunca başlar
		return
	if savas == null or not is_instance_valid(savas):
		savas = load("res://scripts/kum/birlik_savas.gd").bul(self)
	savas.kat(self)
	savas.basla()


## Savaşı durdurur; herkes yerleştirildiği yere döner
func dur() -> void:
	_basla_bekler = false
	if savas != null and is_instance_valid(savas):
		savas.dur()


## Savaş yöneticisi çağırır: benzetim görünüşü devralır / geri verir
func devret(b: C.Birim) -> void:
	birim = b
	if _on != null:
		_on.visible = b == null
		if b == null:
			_tasi()
	if b != null:
		if str(ayar["emir"]) == "tut":
			savas.emir(self, "tut")
		for e: Array in _emirler:
			savas.emir(self, e[0], e[1], e[2])


func _exit_tree() -> void:
	if savas != null and is_instance_valid(savas):
		savas.cik(self)


# ------------------------------------------------------------------ emirler

func _emir(tip: String, a: Variant = null, ek: Variant = null) -> void:
	if birim != null and savas != null:
		savas.emir(self, tip, a, ek)
	else:
		_emirler.append([tip, a, ek])


func git(nokta: Vector3, duzen := "") -> void:
	_emir("git", Vector2(nokta.x, nokta.z), duzen)


func saldir(baska: Node) -> void:
	_emir("saldir", baska)


func tut() -> void:
	_emir("tut")


func ates(kip: String) -> void:
	_emir("ates", kip)


func cekil(nokta: Variant = null) -> void:
	_emir("cekil", Vector2(nokta.x, nokta.z) if nokta is Vector3 else null)


func general(ac: bool) -> void:
	_emir("general", ac)


func durum_adi() -> String:
	return C.DURUM_ADI[birim.durum] if birim != null else "bekle"


## Ayaktakilerin ortası (dünya)
func yeri() -> Vector3:
	return Vector3(birim.ort.x, savas.cekirdek.alan.yukseklik(birim.ort), birim.ort.y) if birim != null else global_position


func ayakta() -> int:
	return birim.ayakta if birim != null else int(ayar["sayi"])
