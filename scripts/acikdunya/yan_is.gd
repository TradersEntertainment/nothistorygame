extends Node3D
## Haritadaki yan işler: mini oyunları açık dünyada yerinde oynatır. Yaklaşınca seyircisi, ustası, davulcusu kurulur (karelere
## yayılı), E ile başlar; bitince ödül (akçe), rekor, yıldız; oyuncu başladığı yere döner. Uzaklaşınca ortam silinir.
## Kullanım: const YanIs := preload("res://scripts/acikdunya/yan_is.gd");  YanIs.kur(dunya, "kilic", Transform3D(...), {"ad": "ordugah_kilic"})
##   türler: okculuk, kazan, pazarlik, mangala (var olan MiniGame'ler) · kilic, top, tufek (Duel, CannonCrew, GunRange) · ekle_tur ile yenisi
##   sinyaller: basladi(tur) · bitti(tur, puan, kazandi, odul)     harita/pusula: YanIs.noktalar(get_tree()), .oynaniyor(get_tree())
##   seçenek: ad (kayıt adı; aynı türden ikinci nokta için), taraf "O"/"B", satici "urban|niko|wine|double", mevcut (dekoru zaten var),
##            hedef (top: dünya noktası), odul (akçe), saat (Callable() -> bool: o an açık mı)

signal basladi(tur: String)
signal bitti(tur: String, puan: int, kazandi: bool, odul: int)

const Ortam := preload("res://scripts/acikdunya/yan_is_ortam.gd")
const GRUP := "yan_is"
const KUR_M := 62.0         # bu kadar yaklaşınca ortam kurulur
const BOZ_M := 95.0         # bu kadar uzaklaşınca silinir
const YAKIN_M := 9.0        # mini oyunun başlaması yalnız bu yakınlıkta dinlenir
const ARA := 0.3            # yoklama aralığı (sn); her karede iş yok

enum Hal { UZAK, KURULU, OYUN }

## mg: MiniGame kimliği (E ve istem Player'da hazır). gecer: kazanma puanı. yildiz: iki ve üç yıldız puanı. govde/boy: E alanı.
const TURLER := {
	"okculuk": {"mg": "archery", "baslik": "MG_ARC_TITLE", "gecer": 50, "yildiz": [58, 70], "odul": 6, "govde": Vector3(2.6, 1.0, 2.6), "boy": Vector3(1.8, 2.0, 1.4)},
	"kazan": {"mg": "cauldron", "baslik": "MG_CAUL_TITLE", "gecer": 80, "yildiz": [88, 95], "odul": 6, "govde": Vector3(0, 0.8, 0), "boy": Vector3(1.8, 1.6, 1.8)},
	"mangala": {"mg": "mangala", "baslik": "MG_MAN_TITLE", "gecer": 25, "yildiz": [29, 34], "odul": 8, "govde": Vector3(0, 0.8, 0), "boy": Vector3(1.4, 1.2, 1.4), "mevcut": true},
	"pazarlik": {"mg": "haggle_urban", "gecer": 1, "yildiz": [30, 42], "odul": 4, "govde": Vector3(0, 1.0, 0), "boy": Vector3(1.8, 1.8, 1.4)},
	"kilic": {"baslik": "UI_DRILL_SPAR", "gecer": 1, "yildiz": [55, 78], "odul": 8, "govde": Vector3(0, 1.0, -0.9), "boy": Vector3(1.4, 2.0, 1.4)},
	"top": {"baslik": "UI_ARENA_CANNON", "gecer": 50, "yildiz": [70, 90], "odul": 10, "govde": Vector3(0, 0.8, 0.5), "boy": Vector3(1.4, 1.5, 1.8), "atis": 3},
	"tufek": {"baslik": "UI_ARENA_GUN", "gecer": 40, "yildiz": [60, 100], "odul": 8, "govde": Vector3(3.9, 0.9, 2.6), "boy": Vector3(1.9, 1.6, 1.4), "atis": 5},
}
static var _ek := {}        # ekle_tur ile gelen türler

var tur := ""
var ad := ""
var taraf := "O"
var satici := "urban"
var top_hedef := Ortam.TOP_HEDEF      # yerel
var acik := true
# ortamın doldurdukları (yan_is_ortam.gd)
var seyirci: Array = []
var yer_acan: Array = []              # oyun sürerken gizlenenler
var hedefler: Array = []
var davul: DrumBeat
var rakip: Duelist
var top: Node3D

var _t := {}                # türün tanımı
var _sec := {}
var _hal := Hal.UZAK
var _ortam: Node3D
var _govde: StaticBody3D
var _kimlik := ""
var _ozgun := true          # E alanı bizim (var olan noktaya bağlanmadık)
var _pl: Player
var _hud: Hud
var _son := Vector3.INF
var _istem := ""
var _vazgec := false
var _adsiz: Array = []      # aynı mini oyunun başka noktaları: oyun bizimkini bulsun diye kimliği geçici alınır [gövde, kimlik]
var _bas := Transform3D.IDENTITY
var _eski_rekor := 0


# ---------------------------------------------------------------- dışarıya açık

## Bir yan iş noktası kurar. yer: noktanın dünya dönüşümü (−Z atış yönü, +Z oyuncunun geldiği yan); yükseklik zemine oturur.
static func kur(ebeveyn: Node, p_tur: String, yer: Transform3D, secenek := {}) -> Node3D:
	if not (TURLER.has(p_tur) or _ek.has(p_tur)):
		push_warning("YanIs: bilinmeyen tür " + p_tur)
		return null
	var n: Node3D = (load("res://scripts/acikdunya/yan_is.gd") as GDScript).new()
	n.tur = p_tur
	n._sec = secenek
	n.name = "YanIs_" + str(secenek.get("ad", p_tur))
	ebeveyn.add_child(n)
	n.global_transform = yer.orthonormalized()
	return n


## Yeni tür (güreş, at yarışı gibi ayrı yazılacaklar): {"oyna": Callable(yi) -> {"puan": int, "kazandi": bool} (beklenebilir),
## "kur": Callable(yi, ortam) -> Array[Callable], "istem": String, "ad": String, "gecer", "yildiz", "odul", "govde", "boy"}
static func ekle_tur(p_ad: String, tanim: Dictionary) -> void:
	_ek[p_ad] = tanim


## Haritaya ve pusulaya: [{tur, ad, isim, yer, yildiz, rekor, acik, dugum}]
static func noktalar(agac: SceneTree) -> Array:
	return agac.get_nodes_in_group(GRUP).map(func(n: Node) -> Dictionary: return n.bilgi())


static func oynaniyor(agac: SceneTree) -> bool:
	return agac.get_nodes_in_group(GRUP).any(func(n: Node) -> bool: return n._hal == Hal.OYUN)


## Kesedeki akçe (bayrakta: bölüm geri sarılınca o bölümde kazanılan da geri gider)
static func kese() -> int:
	return int(GameState.flags.get("kese", 0))


static func kese_ver(n: int) -> void:
	GameState.flags["kese"] = maxi(0, kese() + n)


## Çevresinde r metre boş ve düz bir yer arar (halka halka, en çok uzak metre); yoksa INF. Nokta yerleştirirken kullanılır.
static func bos_yer(kok: Node3D, merkez: Vector3, r: float, uzak := 60.0) -> Vector3:
	var kisi := _kisiler(kok)
	for p in _halkalar(merkez, uzak):
		var z := _bos_zemin(kok, p, r)
		if z != Vector3.INF and not _kisi_var(kisi, z, Vector3.ZERO, r):
			return z
	return Vector3.INF


## Boş yeri açık atış hattıyla birlikte arar (boy 0: hat aranmaz, giriş merkeze bakar): kur()'a verilecek dönüşüm; yoksa null
static func yer_ara(kok: Node3D, merkez: Vector3, r: float, boy := 0.0, uzak := 90.0) -> Variant:
	var kisi := _kisiler(kok)
	for p in _halkalar(merkez, uzak):
		var z := _bos_zemin(kok, p, r)
		if z == Vector3.INF or _kisi_var(kisi, z, Vector3.ZERO, r):
			continue
		var y := atan2(merkez.x - z.x, merkez.z - z.z) if boy <= 0.0 else yon_bul(kok, z, boy, kisi)
		if not is_nan(y):
			return Transform3D(Basis(Vector3.UP, y), z)
	return null


## Ayaktaki herkes: tek tek kişiler ve donmuş kalabalık (ikisinin de katı gövdesi yok, ışın görmez)
static func _kisiler(kok: Node3D) -> PackedVector3Array:
	var l := PackedVector3Array()
	for n in kok.get_tree().get_nodes_in_group("persons"):
		if n is Node3D and (n as Node3D).is_visible_in_tree():
			l.append((n as Node3D).global_position)
	for n in kok.get_tree().get_nodes_in_group("crowd_block"):
		if n is Node3D and (n as Node3D).is_visible_in_tree() and n.get("_hucre") is Dictionary:
			for h: PackedVector3Array in (n.get("_hucre") as Dictionary).values():
				l.append_array((n as Node3D).global_transform * h)
	return l


## p'den hat boyunca (hat sıfırsa yalnız p çevresinde) r metre içinde biri var mı
static func _kisi_var(kisi: PackedVector3Array, p: Vector3, hat: Vector3, r: float) -> bool:
	for k in kisi:
		var u := Geometry3D.get_closest_point_to_segment(k, p, p + hat) if hat != Vector3.ZERO else p
		if absf(k.y - u.y) < 4.0 and Vector2(k.x - u.x, k.z - u.z).length_squared() < r * r:
			return true
	return false


static func _halkalar(merkez: Vector3, uzak: float) -> Array[Vector3]:
	var l: Array[Vector3] = []
	for h in range(0, int(uzak / 4.0) + 1):
		for k in maxi(1, h * 5):
			var a := TAU * k / maxi(1, h * 5)
			l.append(merkez + Vector3(cos(a), 0, sin(a)) * h * 4.0)
	return l


## p'nin altındaki zemin, r metre çevresi düz ve boşsa; değilse INF
static func _bos_zemin(kok: Node3D, p: Vector3, r: float) -> Vector3:
	for n in kok.get_tree().get_nodes_in_group(GRUP):      # uzaktayken dekoru kurulu değildir: üstüne ikinci nokta gelmesin
		var f: Vector3 = n.global_position - p
		if Vector2(f.x, f.z).length() < r + 9.0:
			return Vector3.INF
	var uzay := kok.get_world_3d().direct_space_state
	var z := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 30, 0), p - Vector3(0, 30, 0), 1))
	if z.is_empty():
		return Vector3.INF
	p = z["position"]
	for i in 8:
		var u := p + Vector3(cos(TAU * i / 8.0), 0, sin(TAU * i / 8.0)) * r
		var y := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(u + Vector3(0, 3, 0), u - Vector3(0, 3, 0), 1))
		if y.is_empty() or absf((y["position"] as Vector3).y - p.y) > 0.35:
			return Vector3.INF
	var sekil := CylinderShape3D.new()
	sekil.radius = r
	sekil.height = 2.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sekil
	q.collision_mask = 1
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.75, 0))
	return p if uzay.intersect_shape(q, 1).is_empty() else Vector3.INF


## p'den boy metre önü açık ve düze yakın bir yön arar (top, tüfek, okçuluk hattı): noktanın y dönüşü; yoksa NAN
static func yon_bul(kok: Node3D, p: Vector3, boy: float, kisi := PackedVector3Array()) -> float:
	var uzay := kok.get_world_3d().direct_space_state
	for i in 16:
		var a := TAU * i / 16.0
		var ileri := Basis(Vector3.UP, a) * Vector3.FORWARD
		var uygun := true
		for x: float in [-3.0, 0.0, 3.0]:
			var b := p + Basis(Vector3.UP, a) * Vector3(x, 1.2, 0)
			if not uzay.intersect_ray(PhysicsRayQueryParameters3D.create(b, b + ileri * boy, 1)).is_empty():
				uygun = false
				break
		if uygun and not _kisi_var(kisi, p, ileri * boy, 3.0):      # atış hattında adam durmasın
			var u := p + ileri * boy
			var y := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(u + Vector3(0, 20, 0), u - Vector3(0, 20, 0), 1))
			if not y.is_empty() and absf((y["position"] as Vector3).y - p.y) < maxf(1.0, boy * 0.06):
				return a
	return NAN


## Nokta açık mı (gece, hikâye sahnesi, savaş): kapanınca ortamı toplanır, haritada kapalı görünür
func ac(on: bool) -> void:
	acik = on
	_son = Vector3.INF
	if not on:
		if _hal == Hal.OYUN:
			iptal()
		else:
			_boz()


## Süren oyunu bırakır (ödül yok). MiniGame türleri kendi E'siyle kapanır: onlara dokunmaz.
func iptal() -> void:
	_vazgec = true


## E'ye basılmış gibi başlatır (deneme, konuşmadan başlatma). Başlayamazsa false.
func oyna() -> bool:
	if _hal != Hal.KURULU or _pl == null or _pl.frozen or oynaniyor(get_tree()) or not is_instance_valid(_govde):
		return false
	if _t.has("mg"):
		_pl._start_minigame(_mg())
		return _hal == Hal.OYUN
	_baslat()
	return true


func isim() -> String:
	if _t.has("ad"):
		return str(_t["ad"])
	var y := _yazi("ad_yan_" + tur)
	if y != "":
		return y
	y = tr("MG_HAG_TITLE_" + satici.to_upper() if tur == "pazarlik" else str(_t.get("baslik", "")))
	if y.contains("%"):
		y = y.get_slice(":", 0) if y.contains(":") else y.get_slice(" · ", 0)
	return y


func rekor() -> int:
	return int(GameState.stats.get("yi_" + ad, 0))


func yildiz() -> int:
	return int(GameState.stats.get("yi_yildiz_" + ad, 0))


func bilgi() -> Dictionary:
	return {"tur": tur, "ad": ad, "isim": isim(), "yer": global_position, "yildiz": yildiz(), "rekor": rekor(), "acik": _acik_mi(), "dugum": self}


# ---------------------------------------------------------------- yoklama, kurma, bozma

func _ready() -> void:
	_t = _ek[tur] if _ek.has(tur) else TURLER[tur]
	ad = str(_sec.get("ad", tur))
	taraf = str(_sec.get("taraf", "O"))
	satici = str(_sec.get("satici", "urban"))
	_ozgun = not bool(_sec.get("mevcut", _t.get("mevcut", false)))
	add_to_group(GRUP)
	var z := Timer.new()
	z.wait_time = ARA
	z.autostart = true
	z.timeout.connect(_yokla)
	add_child(z)


func _exit_tree() -> void:
	_kimlikleri_ver()


func _mg() -> String:
	return "haggle_" + satici if tur == "pazarlik" else str(_t["mg"])


func _acik_mi() -> bool:
	if not acik:
		return false
	var s: Callable = _sec.get("saat", Callable())
	return not s.is_valid() or bool(s.call())


func _yokla() -> void:
	if _hal == Hal.OYUN:
		return
	if not is_instance_valid(_pl):
		_pl = get_tree().get_first_node_in_group("player") as Player
		_hud = get_tree().get_first_node_in_group("hud") as Hud
		if _pl == null or _hud == null:
			_pl = null
			return
		_pl.focus_changed.connect(_odak)
		_pl.interacted.connect(_etkilesim)
		_hud.child_entered_tree.connect(_hud_cocuk)
	var p := _pl.global_position
	if p.distance_squared_to(_son) < 0.25:      # duran oyuncu: iş yok
		return
	_son = p
	var u := p.distance_to(global_position)
	if _hal == Hal.UZAK and u < KUR_M and _acik_mi():
		_kur()
	elif _hal == Hal.KURULU and (u > BOZ_M or not _acik_mi() and u > YAKIN_M):
		_boz()


## Ortamı karelere yayarak kurar; E alanı en son gelir (yarım kurulmuş noktada oyun başlamaz)
func _kur() -> void:
	_hal = Hal.KURULU
	global_position.y = to_global(Ortam.yer(self, 0, 0)).y
	var o := Node3D.new()
	o.name = "Ortam"
	add_child(o)
	_ortam = o
	if _sec.has("hedef"):
		top_hedef = to_local(_sec["hedef"])
	var g: Vector3 = _t.get("govde", Vector3(0, 1, 0))
	g = Ortam.yer(self, g.x, g.z, g.y)      # dekordan ÖNCE: sonra sorulursa zemin yerine kazanın ağzı bulunuyor
	if _ozgun:
		var adimlar: Array = _t["kur"].call(self, o) if _t.has("kur") else Ortam.adimlar(self, tur, o)
		for is_: Callable in adimlar:
			is_.call()
			await get_tree().process_frame
			if not is_instance_valid(o) or o.is_queued_for_deletion() or not is_inside_tree():
				return
	if _t.has("mg"):
		_kimlik = "mg:" + _mg()
	else:
		_kimlik = "yi:%s:%d" % [tur, get_instance_id()]
	if _ozgun:
		_govde = Props.interactable(self, _kimlik, _t.get("boy", Vector3(1.6, 1.8, 1.6)), g)
	else:
		_govde = _en_yakin(global_position)


func _boz() -> void:
	if _hal != Hal.KURULU:
		return
	_hal = Hal.UZAK
	if is_instance_valid(_ortam):
		_ortam.queue_free()
	_ortam = null
	if _ozgun and is_instance_valid(_govde):
		_govde.queue_free()
	_govde = null
	seyirci.clear()
	yer_acan.clear()
	hedefler.clear()
	davul = null
	rakip = null
	top = null
	_istem_sil()


## Bu mini oyunun p'ye en yakın E alanı
func _en_yakin(p: Vector3) -> StaticBody3D:
	var en: StaticBody3D = null
	for b in get_tree().get_nodes_in_group("interact_govde"):
		if str(b.get_meta("interact_id", "")) == "mg:" + _mg() and (b as Node3D).is_visible_in_tree() \
				and (en == null or (b as Node3D).global_position.distance_squared_to(p) < en.global_position.distance_squared_to(p)):
			en = b as StaticBody3D
	return en


# ---------------------------------------------------------------- E ve istem

func _odak(id: String) -> void:
	if _hal == Hal.KURULU and not _t.has("mg") and id == _kimlik:
		_istem_yaz.call_deferred()      # bölümün kendi odak dinleyicisi bilinmeyen kimlikte istemi siliyor
	else:
		_istem_sil()


func _istem_yaz() -> void:
	if not is_instance_valid(_pl) or _pl.focus_id != _kimlik or _hal != Hal.KURULU:
		return
	var y := str(_t.get("istem", ""))
	if y == "":
		y = _yazi("ui_prompt_yi_" + tur)
	if y == "":
		y = "E · " + (tr(str(_t["baslik"])) % int(_t["atis"]) if _t.has("atis") else isim())
	if rekor() > 0:
		y += "  (%s %d)" % ["★".repeat(yildiz()) + "☆".repeat(3 - yildiz()), rekor()]
	_hud.set_prompt(y)
	_istem = _hud.prompt_text()


func _istem_sil() -> void:
	if _istem != "" and is_instance_valid(_hud) and _hud.prompt_text() == _istem:
		_hud.set_prompt("")
	_istem = ""


## strings.csv'ye eklenirse yeni metin, yoksa boş (log/acikdunya/yazi_yan_is.csv)
func _yazi(anahtar: String) -> String:
	var a := anahtar.to_upper()
	var y := tr(a)
	return "" if y == a else y


func _etkilesim(id: String) -> void:
	if id == _kimlik and _hal == Hal.KURULU and not _t.has("mg") and not _pl.frozen and not _pl.combat \
			and not _hud.line_open and not _hud.chain_busy() and not _hud.is_choosing():
		_baslat()


# ---------------------------------------------------------------- var olan mini oyunlar (MiniGame)

## Player E'de mini oyunu hud'a ekler. Bu sinyal oyunun kurulumundan (_ready) önce gelir: noktamızsa yolu açarız.
func _hud_cocuk(n: Node) -> void:
	if not (n is MiniGame) or _hal != Hal.KURULU or not _t.has("mg") or not is_instance_valid(_govde) or not _oyunumuz(n):
		return
	if _en_yakin(_pl.global_position) != _govde or _pl.global_position.distance_to(_govde.global_position) > YAKIN_M:
		return
	_hal = Hal.OYUN
	_bas = _pl.global_transform
	_eski_rekor = rekor()
	for b in get_tree().get_nodes_in_group("interact_govde"):
		if b != _govde and str(b.get_meta("interact_id", "")) == _kimlik:
			_adsiz.append([b, _kimlik])
			b.set_meta("interact_id", "")
	if n is MiniGameCauldron and _ozgun:      # kazanın yeri: oyun kendi bulunca zemini yarım metreye yuvarlıyor
		(n as MiniGameCauldron).merkez = global_position
	_yer_ac(true)
	_istem_sil()
	(n as MiniGame).finished.connect(_mg_bitti, CONNECT_ONE_SHOT)
	basladi.emit(tur)


func _oyunumuz(n: Node) -> bool:
	match str(_t["mg"]):
		"archery": return n is MiniGameArchery
		"cauldron": return n is MiniGameCauldron
		"mangala": return n is MiniGameMangala
	return n is MiniGameHaggle and (n as MiniGameHaggle).merchant == satici


func _mg_bitti(puan: int, kazandi: bool) -> void:
	_kimlikleri_ver()
	_yer_ac(false)
	await get_tree().process_frame      # Player elini ve fareyi geri versin
	if is_inside_tree():
		_bitir(puan, kazandi)


func _kimlikleri_ver() -> void:
	for a: Array in _adsiz:
		if is_instance_valid(a[0]):
			a[0].set_meta("interact_id", a[1])
	_adsiz.clear()


func _yer_ac(on: bool) -> void:
	for n in yer_acan:
		if is_instance_valid(n):
			(n as Node3D).visible = not on
	if is_instance_valid(davul):      # sözlü oyunda davul sesi susar, davulcu çalmayı sürdürür
		davul.sound = not on


# ---------------------------------------------------------------- kendi oyunlarımız (kılıç, top, tüfek, ek türler)

func _baslat() -> void:
	_hal = Hal.OYUN
	_vazgec = false
	_bas = _pl.global_transform
	_eski_rekor = rekor()
	_istem_sil()
	if is_instance_valid(_govde):
		_govde.collision_layer = 0
	var hd := [_hud._hedef_ham, _hud.marker.target, _hud.marker.height, _hud.marker.choices.duplicate(), _hud.marker.main_label]
	basladi.emit(tur)
	var r := {}
	if _t.has("oyna"):
		r = await _t["oyna"].call(self)
	else:
		match tur:
			"kilic": r = await _kilic()
			"top": r = await _top_atis()
			"tufek": r = await _tufek()
	if not is_inside_tree() or not is_instance_valid(_pl) or not is_instance_valid(_hud):
		return
	if is_instance_valid(_govde):
		_govde.collision_layer = 2
	if typeof(hd[1]) == TYPE_OBJECT and not is_instance_valid(hd[1]):
		hd[1] = null
	_hud.set_objective(hd[0], hd[1], hd[2], hd[3], hd[4])      # hikâyenin hedefi ve oku geri gelir
	if r.is_empty() or _vazgec:      # yürüyüp gitti ya da oyalandı: ödül yok, yerinden de oynatılmaz
		_hal = Hal.KURULU
		_son = Vector3.INF
		_pl.frozen = false
		return
	_bitir(int(r["puan"]), bool(r["kazandi"]))


## Oyuncu alandan çıktı ya da oyun bırakıldı
func _birakti(menzil: float) -> bool:
	return _vazgec or not is_inside_tree() or not is_instance_valid(_pl) or _pl.is_down \
		or Vector2(_pl.global_position.x - global_position.x, _pl.global_position.z - global_position.z).length() > menzil


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, false).timeout


## Kısa kararmayla oyuncuyu yerine koyar (yerel konum, baktığı yerel nokta)
func _yerlestir(p: Vector3, bak: Vector3) -> void:
	_pl.frozen = true
	await _hud.fade_to(1.0, 0.18)
	_pl.global_position = to_global(p) + Vector3(0, 0.03, 0)
	_pl.velocity = Vector3.ZERO
	_pl.face(to_global(bak))
	await _hud.fade_to(0.0, 0.25)


## Tahta kılıçla serbest talim: dört temiz darbe ya da bir bitirici; yedi darbe yiyen, 75 sn'yi dolduran ya da ipten çıkan kaybeder
func _kilic() -> Dictionary:
	var ev: Vector3 = rakip.get_meta("ev")
	await _yerlestir(Ortam.yer(self, 0, 1.6), ev + Vector3(0, 1.45, 0))
	rakip.drill = false
	rakip.drill_guard = -1
	rakip.skill = 0.4
	rakip.windup_time = lerpf(0.95, 0.5, rakip.skill)
	rakip.damage = 7.0
	var d := Duel.new()
	d.god = true
	d.wooden = true
	_hud.add_child(d)
	d.start(_pl, [rakip] as Array[Duelist], "spathion" if taraf == "B" else "kilij")
	if d.sword and not d.sword.has_node("GModel"):
		TrainingYard.woodify(d.sword)
	_pl.frozen = false
	var s := {"vurus": 0, "son": ""}
	var yaz := func() -> void: _hud.set_objective(tr("UI_DRILL_SPAR") % [mini(s.vurus, 4), 4], rakip, 2.2)
	d.swung.connect(func(_yon: int, sonuc: String, e: Duelist) -> void:
		if e == rakip and sonuc in ["hit", "kill"]:
			s.vurus += 1
			yaz.call()
			_tepki("clap" if s.vurus < 4 else "cheer", 1))
	d.finished_move.connect(func(k: String, _e: Duelist) -> void: s.son = k)
	yaz.call()
	Audio.sfx("war_cry", -10.0, 1.1)
	var yenen := d.hits_taken
	var t0 := Time.get_ticks_msec()
	var t := 0.0
	while s.vurus < 4 and s.son == "" and d.hits_taken - yenen < 7 and t < 75.0:
		if _birakti(Ortam.HALKA + 2.5):      # ipi geçip gitti
			_vazgec = true
			break
		await _bekle(0.1)
		if not is_instance_valid(d) or not is_instance_valid(rakip):
			return {}
		t += 0.1
	yenen = d.hits_taken - yenen
	while d.killcam and Time.get_ticks_msec() - t0 < 120000:
		await get_tree().process_frame
	rakip.drill = true
	var elde := _pl.keep_blade
	_pl.keep_blade = false      # talim kılıcı geri verilir, elde kalmaz
	d.stop()
	_pl.keep_blade = elde
	d.queue_free()
	rakip.duel = null
	rakip.target = null
	for _i in 40:      # yere serildiyse kalksın
		if rakip.state == Duelist.St.IDLE or not is_instance_valid(rakip):
			break
		await _bekle(0.1)
	var kazandi: bool = s.vurus >= 4 or s.son != ""
	if not is_inside_tree():
		return {}
	if is_instance_valid(rakip):
		var tw := create_tween()
		tw.tween_property(rakip, "position", ev, clampf(rakip.position.distance_to(ev) / 1.6, 0.05, 2.0))
		tw.tween_callback(func() -> void: rakip.rotation.y = 0.0)
	if taraf != "B" and _pl.hand_style == "tolga" and not _vazgec:
		if kazandi:
			_hud.bark("SPK_AZAP", "D41O_P_SPAR_WIN", 4.0)
		elif yenen >= 7:
			_hud.bark("SPK_AZAPBASI", "D41O_H_SPAR_STOP", 3.5)
	return {"puan": clampi(roundi(100.0 - 11.0 * yenen - 0.4 * t), 5, 100) if kazandi else mini(s.vurus, 3) * 10, "kazandi": kazandi}


## Küçük topla üç atış: barut, tapa, gülle, tokmak, nişan (CannonCrew + GunDrill). Puan: üç atışın isabet ortalaması
func _top_atis() -> Dictionary:
	var kok := Node3D.new()
	kok.name = "TopEkibi"
	add_child(kok)
	var g := top
	var hedef := to_global(top_hedef + Vector3(0, 1.1, 0))
	var c := CannonCrew.new()
	kok.add_child(c)
	c.player = _pl
	c.hud = _hud
	c.pivot = g.get_node("Pivot")
	c.muzzle = g.get_node("Pivot/Muzzle")
	c.recoil_node = g
	c.aim_spot = g.to_global(Vector3(0, 0, 2.3))
	c.aim_back = 2.6
	c.supplies = {"powder": _yer3(-2.2, 1.8), "ball": _yer3(1.3, 1.2), "wad": _yer3(2.4, 1.8), "rammer": _yer3(3.6, 1.6)}
	c.spawn = ["powder", "wad", "ball"]
	c.target = func() -> Vector3: return hedef
	c.hit_radius = 3.0
	c.tolerance = 12.0
	c.ground_y = to_global(top_hedef).y
	c.zemin = func(x: float, z: float) -> float:
		var l := to_local(Vector3(x, global_position.y, z))
		return to_global(Ortam.yer(self, l.x, l.z)).y
	c.load_radius = 2.4
	c.design_elev = 6.0
	c.pitch_min = -15.0
	c.pitch_max = 25.0
	c.yaw_limit = 30.0
	c.setup()
	var gd := GunDrill.new()
	_hud.add_child(gd)
	gd.bind(c)
	var n: int = _t["atis"]
	var toplam := 0.0
	var atis := {"n": 0, "acc": 0.0}
	gd.fired.connect(func(acc: float) -> void:
		atis.n += 1
		atis.acc = acc)
	for i in n:
		c.objective_head = tr("UI_ARENA_CANNON") % (n - i)
		var once: int = atis.n
		gd.start()
		var t := 0.0
		while atis.n == once and t < 150.0 and not _birakti(16.0):
			await _bekle(0.1)
			if not is_instance_valid(c):
				return {}
			t += 0.1
		if atis.n == once:      # bıraktı ya da oyalandı
			_vazgec = true
			break
		toplam += float(atis.acc)
		_tepki("cheer" if atis.acc >= 0.99 else ("clap" if atis.acc > 0.5 else "shrug"), 3)
		await _bekle(1.0)
		if not is_instance_valid(c):
			return {}
	gd.stop()
	c.end()
	gd.queue_free()
	kok.queue_free()
	var puan := roundi(100.0 * toplam / n)
	return {} if _vazgec else {"puan": puan, "kazandi": puan >= int(_t["gecer"])}


func _yer3(x: float, z: float) -> Vector3:
	return to_global(Ortam.yer(self, x, z))


## Fitilli tüfekle beş saman hedef (GunRange). Puan: isabet × 20
func _tufek() -> Dictionary:
	var n: int = _t["atis"]
	for h in hedefler:
		(h as Node3D).call("kur")
	await _yerlestir(Ortam.yer(self, 0, 2.5), Vector3(0, 1.1, -20))
	# Tüfek bu düğümün altında yaşar: oyuncu yürüyüp giderse düğüm silinir, GunRange kendiliğinden biter
	var kok := Node3D.new()
	kok.name = "TufekAtisi"
	add_child(kok)
	var goz := Timer.new()
	goz.wait_time = 0.5
	goz.autostart = true
	goz.timeout.connect(func() -> void:
		if _birakti(12.0):
			_vazgec = true
			for g in kok.get_children():
				if g is Handgun:
					(g as Handgun).end()
			kok.queue_free())
	kok.add_child(goz)
	var r: Dictionary = await GunRange.run(kok, _hud, _pl, {"targets": hedefler, "shots": n, "limit": 100.0,
		"objective": tr("UI_ARENA_GUN") % n, "look": to_global(Vector3(0, 1.4, -20))})
	if is_instance_valid(kok):
		kok.queue_free()
	if not is_inside_tree() or int(r["shots"]) == 0:
		return {}
	get_tree().create_timer(6.0, false).timeout.connect(func() -> void:
		for h in hedefler:
			if is_instance_valid(h):
				h.call("kur"))
	_pl.frozen = false
	var puan := mini(100, int(r["hits"]) * 100 / n)
	return {"puan": puan, "kazandi": puan >= int(_t["gecer"])}


# ---------------------------------------------------------------- bitiş: ödül, rekor, seyirci, dönüş

func _bitir(puan: int, kazandi: bool) -> void:
	var y := 0
	if kazandi:
		var l: Array = _t.get("yildiz", [60, 85])
		y = 3 if puan >= int(l[1]) else (2 if puan >= int(l[0]) else 1)
	# Akçe: ilk kazanış ve her yeni yıldız tam ödül; sonraki kazanışlar küçük bahşiş (aynı oyunla kese şişmesin)
	var tam: int = _sec.get("odul", _t.get("odul", 5))
	var odul := 0
	if kazandi:
		odul = tam * maxi(0, y - yildiz())
		if odul == 0:
			odul = 1
		kese_ver(odul)
	var yeni := kazandi and puan > _eski_rekor
	if yeni:
		GameState.bump_stat("yi_" + ad, puan, true)
	if y > yildiz():
		GameState.bump_stat("yi_yildiz_" + ad, y, true)
	_tepki("cheer" if y >= 2 else ("clap" if kazandi else "shrug"), 6)
	if kazandi and is_instance_valid(_ortam):
		Audio.sfx_at("heave_shout", _ortam, -8.0)
	var s := "★".repeat(y) + "☆".repeat(3 - y) + "  " + isim() + ": " + str(puan)
	if odul > 0:
		s += "  ·  +" + tr("MG_HAG_AKCE") % odul
	if yeni and _eski_rekor > 0:
		s += "  ·  " + tr("MG_CAUL_YENI")
	_hud._toast(s, Color("ffcf4a") if kazandi else Color("d8cfc0"), 5.0)
	await _don()
	_hal = Hal.KURULU
	_son = Vector3.INF
	bitti.emit(tur, puan, kazandi, odul)


## Oyun oyuncuyu kaydırdıysa (atış çizgisi, halka) E'ye bastığı yere, baktığı yöne döner
func _don() -> void:
	if not is_instance_valid(_pl) or _pl.is_down:
		return
	if _pl.global_position.distance_to(_bas.origin) < 0.7 or tur == "top":      # topta serbest yürüdü: yerinde kalır
		_pl.frozen = false
		return
	_pl.frozen = true
	await _hud.fade_to(1.0, 0.2)
	if not is_instance_valid(_pl):
		return
	_pl.global_transform = _bas
	_pl.velocity = Vector3.ZERO
	await _hud.fade_to(0.0, 0.3)
	_pl.frozen = false


## Seyircinin tepkisi: en çok kac kişi, hafif aralıklarla
func _tepki(ne: String, kac: int) -> void:
	var l := seyirci.filter(func(k) -> bool: return is_instance_valid(k) and (k as Node3D).is_visible_in_tree())
	l.shuffle()
	for i in mini(kac, l.size()):
		get_tree().create_timer(0.05 + i * 0.13, false).timeout.connect(func() -> void:
			if is_instance_valid(l[i]):
				_tepki_ver(l[i], ne))


func _tepki_ver(k: Person, ne: String) -> void:
	if ne != "clap" or k.activity == "sit" or k.rig == null:      # alkış sürekli iştir (oturan kalkmasın: başını sallar)
		k.emote("nod" if ne == "clap" else ne)
		return
	var once: String = k.rig.activity
	if once == "clap":
		return
	k.rig.activity = "clap"
	get_tree().create_timer(2.4, false).timeout.connect(func() -> void:
		if is_instance_valid(k) and k.rig and k.rig.activity == "clap":
			k.rig.activity = once)
