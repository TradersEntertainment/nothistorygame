extends Node3D
## Haritadaki yan işler: mini oyunları açık dünyada yerinde oynatır. Yaklaşınca seyircisi, ustası, davulcusu kurulur (karelere
## yayılı), E ile başlar; bitince ödül (akçe), rekor, yıldız; oyuncu başladığı yere döner. Uzaklaşınca ortam silinir.
## Kullanım: const YanIs := preload("res://scripts/acikdunya/yan_is.gd");  YanIs.kur(dunya, "kilic", Transform3D(...), {"ad": "ordugah_kilic"})
##   türler: okculuk, kazan, pazarlik, mangala (var olan MiniGame'ler) · kilic, top, tufek (Duel, CannonCrew, GunRange) ·
##           gorev (seviyede duran yan sahne ve yan görev kişisi: ev:, npc:) · ekle_tur ile yenisi
##   yer: await YanIs.yer_bul(sahne, "top", merkez, uzak)      seviyede hazır duranların hepsi: YanIs.bagla(bolum, seviye)
##   sinyaller: basladi(tur) → ya bitti(tur, puan, kazandi, odul) ya birakildi(tur) (yürüyüp gitti, iptal, ac(false))
##   harita/pusula: YanIs.noktalar(get_tree()), .oynaniyor(get_tree())
##   seçenek: ad (kayıt adı; aynı türden ikinci nokta için), taraf "O"/"B", satici "urban|niko|wine|double", mevcut (dekoru zaten var),
##            hedef (top: dünya noktası), odul (akçe), saat (Callable() -> bool: o an açık mı), kimlik ve gorev (tür "gorev")

signal basladi(tur: String)
signal bitti(tur: String, puan: int, kazandi: bool, odul: int)
signal birakildi(tur: String)

const Ortam := preload("res://scripts/acikdunya/yan_is_ortam.gd")
const Yer := preload("res://scripts/acikdunya/yan_is_yer.gd")
const GRUP := "yan_is"
const KUR_M := 62.0         # bu kadar yaklaşınca ortam kurulur
const BOZ_M := 95.0         # bu kadar uzaklaşınca silinir
const GOZ_M := 45.0         # bundan yakın ortam oyuncunun gözünün önünde belirmez: bakmadığı an beklenir…
const DIP_M := 22.0         # …ama bu kadar yaklaşınca beklenmez
const YAKIN_M := 9.0        # oyun yalnız bu yakınlıkta başlar
const IP_PAY := 0.34        # ip oyuncunun gövdesini bu kadar açıkta tutar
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
	"gorev": {"odul": 4, "mevcut": true},
}
## Seviyelerde hazır duran E alanları: kimlik → [tür, kayıt adı ya da yan görev (Quests.LIST), satıcı]
const HAZIR := {
	"mg:cauldron": ["kazan", "ordugah_kazan"], "mg:archery": ["okculuk", "ordugah_okculuk"], "mg:haggle_urban": ["pazarlik", "urban_gulle", "urban"],
	"mg:haggle_niko": ["pazarlik", "niko_kayik", "niko"], "mg:mangala": ["mangala", "saray_mangala"],
	"mg:haggle_wine": ["pazarlik", "galata_sarap", "wine"], "mg:haggle_double": ["pazarlik", "galata_barut", "double"],
	"ev:council": ["gorev", "council"], "ev:envoy": ["gorev", "envoy"], "ev:column": ["gorev", "column"],
	"npc:calligrapher": ["gorev", "calligraphy"], "npc:kid": ["gorev", "cat"],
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
var ip_hatti: Array = []              # talim halkasının ipi: [[uç, uç], …] (yerel Vector2)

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
var _adsiz: Array = []      # oyun sürerken susan öbür E alanları (aynı mini oyunun ikizi, komşu iş) [gövde, kimlik]
var _bas := Transform3D.IDENTITY
var _eski_rekor := 0
var _kos := 0               # oyunun sıra numarası: iptal edilince artar, eski oyunun uyanan adımları çekilir
var _topla := Callable()    # süren oyunun elini, silahını, ekibini hemen toplar (iptalde ve bitişte bir kez)
var _hedef: Array = []      # hikâyenin hedefi ve oku: oyun bitince geri gelir
var _donuk := false         # oyuncuyu BİZ dondurduk (başkasının dondurduğunu çözmeyiz)
var _perde: Tween
var _karanlik := false
var _mini: MiniGame         # süren var olan mini oyun
var _sonuc: Array = []      # ödülü verilmiş, henüz duyurulmamış oyun
var _yerinde := false       # oyuncu E'ye bastığı yere döndürülmez
var _mesgul := false        # talim arkadaşı yerden kalkıyor: yeniden başlanmaz
var _bekler := false        # kurulacak ya da kalkacak, oyuncunun başını çevirmesi bekleniyor
var _cikiyor := false
var _gorev := ""            # Quests kimliği (tür "gorev")
var _gorev_oldu := false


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


## Haritaya ve pusulaya: [{tur, ad, isim, yer, yildiz, rekor, acik, bitti, dugum}]. Sonunda çantadaki eşyanın görevini
## ilerletecek kişiler gelir: tur "esya", esya [eşya kimlikleri], dugum kişinin E alanı.
static func noktalar(agac: SceneTree) -> Array:
	var l := []
	var gorulen := {}
	for n in agac.get_nodes_in_group(GRUP):
		if not n.is_queued_for_deletion() and not gorulen.has(n.ad):      # iki yerden bağlanan aynı iş haritada bir kez
			gorulen[n.ad] = true
			l.append(n.bilgi())
	for b in agac.get_nodes_in_group("interact_govde"):
		var kim := str(b.get_meta("interact_id", ""))
		if kim == "" or kim.get_slice(":", 0) in ["mg", "ev", "yi"] or b.collision_layer == 0 or not (b as Node3D).is_visible_in_tree():
			continue
		var w := Quests.who(kim)
		var e := GameState.bag.filter(func(i: String) -> bool:
			if not Quests.LIST.has(i) or Quests.is_event(i) or Quests.is_done(i):
				return false
			var h: Array = Quests.LIST[i]["targets"]
			return w in (h if not h.is_empty() else Quests.ANY) and not w in Quests.state().get(i, []))
		if not e.is_empty():
			l.append({"tur": "esya", "ad": kim, "isim": str(TranslationServer.translate(Quests.title_key(e[0]))), "yer": (b as Node3D).global_position,
				"yildiz": 0, "rekor": 0, "acik": true, "bitti": false, "esya": e, "dugum": b})
	return l


## Seviyede hazır duran mini oyunlar, yan sahneler ve yan görev kişileri (HAZIR) tek çağrıyla bağlanır. ebeveyn: bölüm (nokta
## onunla silinir), seviye: içinde aranan düğüm. Kapatılmış (nokta_ac) ve zaten bağlı E alanı atlanır. Kurulan noktalar döner.
static func bagla(ebeveyn: Node, seviye: Node) -> Array:
	var l := []
	for b in ebeveyn.get_tree().get_nodes_in_group("interact_govde"):
		var kim := str(b.get_meta("interact_id", ""))
		if not HAZIR.has(kim) or b.collision_layer == 0 or not (seviye == b or seviye.is_ancestor_of(b)):
			continue
		var p: Vector3 = (b as Node3D).global_position
		if ebeveyn.get_tree().get_nodes_in_group(GRUP).any(func(n: Node) -> bool: return n._kimlik == kim and n.global_position.distance_to(p) < 4.0):
			continue
		var h: Array = HAZIR[kim]
		var s := {"mevcut": true, "kimlik": kim, "ad": h[1]}
		if h[0] == "gorev":
			s["gorev"] = h[1]
		if h.size() > 2:
			s["satici"] = h[2]
		l.append(kur(ebeveyn, h[0], Transform3D(((b as Node3D).get_parent() as Node3D).global_basis, p), s))
	return l


static func oynaniyor(agac: SceneTree) -> bool:
	return agac.get_nodes_in_group(GRUP).any(func(n: Node) -> bool: return n._hal == Hal.OYUN)


## Kesedeki akçe (bayrakta: bölüm geri sarılınca o bölümde kazanılan da geri gider)
static func kese() -> int:
	return int(GameState.flags.get("kese", 0))


static func kese_ver(n: int) -> void:
	GameState.flags["kese"] = maxi(0, kese() + n)


## Türün dekorunun ve atış hattının gerçekten sığdığı en yakın yer: kur()'a verilecek dönüşüm; yoksa null (o iş orada kurulmaz).
## Beklenir (await): arama karelere yayılır, kare başına en çok ms. Perde kapalıyken ms = 0 verilirse tek karede biter.
static func yer_bul(kok: Node3D, p_tur: String, merkez: Vector3, uzak := 110.0, ms := 2.0, kacin: Array = []) -> Variant:
	var dolu := kok.get_tree().get_nodes_in_group(GRUP).filter(func(n: Node) -> bool: return n._ozgun and not n.is_queued_for_deletion()) \
		.map(func(n: Node) -> Dictionary: return {"yer": n.global_transform, "r": Yer.yaricap(ayak(n.tur)), "hat": hat(n.tur)})
	return await Yer.bul(kok, ayak(p_tur), hat(p_tur), merkez, uzak, dolu, ms, kacin)


static func ayak(p_tur: String) -> Array:
	return Yer.AYAK[p_tur] if Yer.AYAK.has(p_tur) else (_ek.get(p_tur, {}) as Dictionary).get("ayak", [[0.0, 0.0, 5.0]])


static func hat(p_tur: String) -> Array:
	return Yer.HAT[p_tur] if Yer.HAT.has(p_tur) else (_ek.get(p_tur, {}) as Dictionary).get("hat", [])


## Nokta açık mı (gece, hikâye sahnesi, savaş). Kapanınca süren oyun AYNI KAREDE biter (el, silah, kamera, hedef, oyuncu geri),
## E alanı kalkar; dekor oyuncu bakmıyorken silinir (hemen: perde kapalı, beklemeden sil). Bölüm yeni hedefini ve donmayı
## bundan SONRA yazar: burası sonradan hiçbirine dokunmaz.
func ac(on: bool, hemen := false) -> void:
	acik = on
	_son = Vector3.INF
	if not on:
		iptal()
		_istem_sil()
		if hemen or not _gorunuyor():
			_boz()
	_alan_yaz()


## Süren oyunu o anda bırakır (ödül yok): her şey bu çağrı dönmeden yerine gelir
func iptal() -> void:
	if _hal != Hal.OYUN:
		return
	_kos += 1
	if _perde != null and _perde.is_valid():
		_perde.kill()
	var hud_var := is_instance_valid(_hud)
	if _karanlik and hud_var:
		_hud.set_fade(0.0)
	_karanlik = false
	if is_instance_valid(_mini):
		var mg := _mini
		if mg.finished.is_connected(_mg_bitti):
			mg.finished.disconnect(_mg_bitti)
		mg._sahne_topla()
		mg.finish(0, false)      # Player fareyi, eli ve yürüyüşü geri alır
		if hud_var:
			_hud._voice.stop()      # yarıda kesilen oyuna "kaybettin" sözü söylenmez; önce sus: cut_voice'un sönüşü sıradaki sözü de keserdi
			_hud.cut_voice()
	_mini = null
	_toparla()
	_kimlikleri_ver()
	_yer_ac(false)
	_hedef_geri()
	_hal = Hal.KURULU
	_son = Vector3.INF
	if _donuk:
		_dondur(false)
	_alan_yaz()
	if _sonuc.is_empty():
		birakildi.emit(tur)
	else:                        # ödülü verilmişti, yalnız yerine dönüyordu
		_duyur()


## E'ye basılmış gibi başlatır (deneme, konuşmadan başlatma). Uzaktaysa, kapalıysa ya da başka oyun sürüyorsa false.
func oyna() -> bool:
	if not _baslar_mi():
		return false
	if _t.has("mg"):
		if _en_yakin(_pl.global_position) != _govde:
			return false
		_pl._start_minigame(_mg())
		return _hal == Hal.OYUN
	_baslat()
	return true


func _baslar_mi() -> bool:
	return _hal == Hal.KURULU and tur != "gorev" and not _mesgul and _acik_mi() and is_instance_valid(_pl) and is_instance_valid(_govde) \
		and not _pl.frozen and load("res://scripts/acikdunya/yan_is_kapi.gd").mesgul(_pl, _hud) == "" and _pl.global_position.distance_to(_govde.global_position) <= YAKIN_M \
		and not oynaniyor(get_tree())


func isim() -> String:
	if _t.has("ad"):
		return str(_t["ad"])
	if _gorev != "":
		return tr(Quests.title_key(_gorev))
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
	return {"tur": tur, "ad": ad, "isim": isim(), "yer": global_position, "yildiz": yildiz(), "rekor": rekor(), "acik": _acik_mi(),
		"bitti": Quests.is_done(_gorev) if _gorev != "" else yildiz() >= 3, "dugum": self}


# ---------------------------------------------------------------- yoklama, kurma, bozma

func _ready() -> void:
	_t = _ek[tur] if _ek.has(tur) else TURLER[tur]
	ad = str(_sec.get("ad", tur))
	taraf = str(_sec.get("taraf", "O"))
	satici = str(_sec.get("satici", "urban"))
	_ozgun = not bool(_sec.get("mevcut", _t.get("mevcut", false)))
	_kimlik = str(_sec.get("kimlik", "mg:" + _mg() if _t.has("mg") else "yi:%s:%d" % [tur, get_instance_id()]))
	_gorev = str(_sec.get("gorev", ""))
	_gorev_oldu = _gorev != "" and Quests.is_done(_gorev)
	set_physics_process(false)
	add_to_group(GRUP)
	var z := Timer.new()
	z.wait_time = ARA
	z.autostart = true
	z.timeout.connect(_yokla)
	add_child(z)


func _exit_tree() -> void:
	_cikiyor = true
	var n: Node = self
	while n != null and not n.is_queued_for_deletion():
		n = n.get_parent()
	if n != null and is_instance_valid(_hud) and _hud.is_inside_tree() and not n.is_ancestor_of(_hud):
		iptal()      # yalnız nokta siliniyor: oyuncu elinde tahta kılıçla kalmasın
	else:            # bütün sahne gidiyor: HUD ve oyuncu da siliniyor, dokunulmaz
		_kos += 1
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
	if _gorev != "" and not _gorev_oldu:
		_gorev_bak()
	if _hal == Hal.KURULU:
		_alan_yaz()      # saat seçeneği: oyuncu dururken de kapanır
	var p := _pl.global_position
	if not _bekler and p.distance_squared_to(_son) < 0.25:      # duran oyuncu: iş yok
		return
	_son = p
	_bekler = false
	var u := p.distance_to(global_position)
	if _hal == Hal.UZAK:
		if u < KUR_M and _acik_mi():
			if _kurulur_mu(u):
				_kur()
			else:
				_bekler = true
		return
	if ip_hatti.size() > 0:
		set_physics_process(u < 8.0)
	if u > BOZ_M:
		_boz()
	elif not _acik_mi():
		if _gorunuyor():
			_bekler = true
		else:
			_boz()


## Aynı anda tek dekor durur (kare bütçesi): en yakın açık nokta kurulur, ötekinin dekoru önce ve bakılmıyorken kalkar
func _kurulur_mu(u: float) -> bool:
	if not _ozgun:
		return true
	var dip := u < DIP_M
	if not dip and u < GOZ_M and _gorunuyor():
		return false
	for n in get_tree().get_nodes_in_group(GRUP):
		if n == self or not n._ozgun or n.is_queued_for_deletion():
			continue
		var d := _son.distance_to(n.global_position)
		if n._hal == Hal.UZAK:
			if d < u and n._acik_mi():
				return false
		elif n._hal == Hal.OYUN or d < u + 6.0 or not dip and n._gorunuyor():
			return false
		else:
			n._boz()
	return true


func _gorunuyor() -> bool:
	var c := get_viewport().get_camera_3d() if is_inside_tree() else null
	if c == null or is_instance_valid(_hud) and _hud.is_faded():
		return false
	for x: float in [-6.0, 0.0, 6.0]:
		if c.is_position_in_frustum(global_position + c.global_basis.x * x + Vector3.UP):
			return true
	return false


## E alanı yalnız nokta açıkken ve iş yokken basılır
func _alan_yaz() -> void:
	if not _ozgun or not is_instance_valid(_govde):
		return
	var k := 2 if _acik_mi() and not _mesgul and (_hal == Hal.KURULU or _t.has("mg")) else 0
	if _govde.collision_layer != k:
		_govde.collision_layer = k


## Yan görev: sahneyi ve sözü SideEvents oynatır, burada yalnız bittiği görülür (akçe bir kez)
func _gorev_bak() -> void:
	if not Quests.is_done(_gorev):
		return
	_gorev_oldu = true
	if _pl.global_position.distance_to(global_position) > KUR_M:
		return
	var odul := _ode(1)
	if odul > 0:
		_hud._toast(isim() + "  ·  +" + tr("MG_HAG_AKCE") % odul, Color("ffcf4a"), 5.0)
	bitti.emit(tur, 100, true, odul)
	_kazanc_yaz()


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
	if _ozgun:
		_govde = Props.interactable(self, _kimlik, _t.get("boy", Vector3(1.6, 1.8, 1.6)), g)
		_alan_yaz()
	else:
		_govde = _en_yakin(global_position)
	_son = Vector3.INF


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
	ip_hatti.clear()
	set_physics_process(false)
	_mesgul = false
	davul = null
	rakip = null
	top = null
	_istem_sil()


## Bu işin p'ye en yakın E alanı (bölümün kapattığı sayılmaz)
func _en_yakin(p: Vector3) -> StaticBody3D:
	var en: StaticBody3D = null
	for b in get_tree().get_nodes_in_group("interact_govde"):
		if str(b.get_meta("interact_id", "")) == _kimlik and b.collision_layer != 0 and (b as Node3D).is_visible_in_tree() \
				and (en == null or (b as Node3D).global_position.distance_squared_to(p) < en.global_position.distance_squared_to(p)):
			en = b as StaticBody3D
	return en


# ---------------------------------------------------------------- E ve istem

func _odak(id: String) -> void:
	if _hal == Hal.KURULU and _ozgun and not _t.has("mg") and id == _kimlik:
		_istem_yaz.call_deferred()      # bölümün kendi odak dinleyicisi bilinmeyen kimlikte istemi siliyor
	else:
		_istem_sil()


func _istem_yaz() -> void:
	if not is_instance_valid(_pl) or _pl.focus_id != _kimlik or _hal != Hal.KURULU or not _acik_mi() or _mesgul:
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
	if id == _kimlik and not _t.has("mg") and _baslar_mi() and not _hud.line_open and not _hud.chain_busy() and not _hud.is_choosing():
		_baslat()


# ---------------------------------------------------------------- var olan mini oyunlar (MiniGame)

## Player E'de mini oyunu hud'a ekler. Bu sinyal oyunun kurulumundan (_ready) önce gelir: noktamızsa yolu açarız.
func _hud_cocuk(n: Node) -> void:
	if not (n is MiniGame) or n.has_meta(GRUP) or _hal != Hal.KURULU or not _t.has("mg") or not _acik_mi() or not is_instance_valid(_govde) \
			or not _oyunumuz(n) or oynaniyor(get_tree()):
		return
	if _en_yakin(_pl.global_position) != _govde or _pl.global_position.distance_to(_govde.global_position) > YAKIN_M:
		return
	n.set_meta(GRUP, true)      # aynı E alanına iki nokta bağlandıysa oyun birinindir (iki ödül, iki dönüş olmasın)
	_hal = Hal.OYUN
	_kos += 1
	_mini = n
	_yerinde = false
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
	_mini = null
	_kimlikleri_ver()
	_yer_ac(false)
	var k := _kos
	await get_tree().process_frame      # Player elini ve fareyi geri versin
	if k == _kos:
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
	_kos += 1
	var k := _kos
	_yerinde = tur == "top"      # topta serbest yürünür
	_bas = _pl.global_transform
	_eski_rekor = rekor()
	_istem_sil()
	_alan_yaz()
	for b in get_tree().get_nodes_in_group("interact_govde"):      # kucağında gülleyle komşu oyuna E basılmasın
		var kim := str(b.get_meta("interact_id", ""))
		if b != _govde and (kim.begins_with("mg:") or kim.begins_with("yi:")):
			_adsiz.append([b, kim])
			b.set_meta("interact_id", "")
	# İşaretin tuttuğu sözlükler set_objective'in istediği dizilere çevrilir (seçenekli hedefte geri koyarken hata veriyordu)
	_hedef = [_hud._hedef_ham, _hud.marker.target, _hud.marker.height,
		_hud.marker.choices.map(func(c: Dictionary) -> Array: return [c["target"], c.get("ad", c["label"]), c["h"]]), _hud.marker.main_label]
	basladi.emit(tur)
	var r := {}
	if _t.has("oyna"):
		r = await _t["oyna"].call(self)
	else:
		match tur:
			"kilic": r = await _kilic()
			"top": r = await _top_atis()
			"tufek": r = await _tufek()
	if k != _kos:      # iptal edildi: iptal() her şeyi o anda yerine koydu
		return
	if r.is_empty():      # yürüyüp gitti ya da oyalandı: ödül yok, yerinden de oynatılmaz
		iptal()
		return
	_toparla()
	_kimlikleri_ver()
	_hedef_geri()
	_bitir(int(r["puan"]), bool(r["kazandi"]))


func _toparla() -> void:
	var c := _topla
	_topla = Callable()
	if c.is_valid():
		c.call()


## Hikâyenin hedefi ve oku geri gelir
func _hedef_geri() -> void:
	var h := _hedef
	_hedef = []
	if h.is_empty() or not is_instance_valid(_hud):
		return
	if typeof(h[1]) == TYPE_OBJECT and not is_instance_valid(h[1]):
		h[1] = null
	h[3] = (h[3] as Array).filter(func(c: Array) -> bool: return typeof(c[0]) != TYPE_OBJECT or is_instance_valid(c[0]))
	_hud.set_objective(h[0], h[1], h[2], h[3], h[4])


func _dondur(on: bool) -> void:
	_donuk = on
	if is_instance_valid(_pl):
		_pl.frozen = on


## Oyuncu alandan çıktı, düştü ya da oyun iptal edildi
func _birakti(menzil: float) -> bool:
	return _hal != Hal.OYUN or not is_inside_tree() or not is_instance_valid(_pl) or _pl.is_down \
		or Vector2(_pl.global_position.x - global_position.x, _pl.global_position.z - global_position.z).length() > menzil


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, false).timeout


## Kısa kararma. Hud.fade_to değil: onu açık dünya yolu dinler, açılırken oyuncuyu yolun başına koyabilir (yol.gd geri_koy)
func _karart(a: float, sn: float) -> void:
	_karanlik = true
	if _hud._fast():
		_hud.set_fade(a)
	else:
		_perde = create_tween()
		_perde.tween_method(func(x: float) -> void: _hud.set_fade(x), 1.0 - a, a, sn)
		await _perde.finished
	_karanlik = a > 0.0


## Kısa kararmayla oyuncuyu yerine koyar (yerel konum, baktığı yerel nokta)
func _yerlestir(p: Vector3, bak: Vector3) -> void:
	var k := _kos
	_dondur(true)
	await _karart(1.0, 0.18)
	if k != _kos:
		return
	_pl.global_position = to_global(p) + Vector3(0, 0.03, 0)
	_pl.velocity = Vector3.ZERO
	_pl.face(to_global(bak))
	await _karart(0.0, 0.25)


## Talim halkasının ipi: dövüşen de gezen de içinden geçmez, yalnız girişin (+Z) ağzı açıktır. Talim arkadaşı kenara hiç varmaz
## (Drill._halkada_tut: itilen rakibin bacağı kazığa giriyordu). Yalnız oyuncu halkanın dibindeyken çalışır.
func _physics_process(delta: float) -> void:
	if _hal == Hal.UZAK or not is_instance_valid(_pl):
		return
	if absf(_pl.global_position.y - global_position.y) < 0.8:
		var o := to_local(_pl.global_position)
		var p := Vector2(o.x, o.z)
		for h: Array in ip_hatti:
			var c := Geometry2D.get_closest_point_to_segment(p, h[0], h[1])
			var d := p.distance_to(c)
			if d > 0.001 and d < IP_PAY:
				p = c + (p - c) / d * IP_PAY
		if p != Vector2(o.x, o.z):
			_pl.global_position = to_global(Vector3(p.x, o.y, p.y))
	if _hal == Hal.OYUN and is_instance_valid(rakip) and rakip.duel != null and rakip.state != Duelist.St.DEAD:
		var l := Vector2(rakip.position.x, rakip.position.z)
		var u := l.length()
		if u > Ortam.HALKA - 1.6 and u < Ortam.HALKA + 0.6:
			l -= l / u * minf(u - Ortam.HALKA + 1.6, 2.5 * delta)
			rakip.position = Vector3(l.x, rakip.position.y, l.y)


## Yerdeki talim arkadaşı kalkar, yerine yürür; o dönene dek yeniden başlanmaz
func _rakip_don() -> void:
	var r := rakip
	if _cikiyor or not is_instance_valid(r):
		return
	_mesgul = true
	for _i in 40:
		await _bekle(0.1)
		if _cikiyor or not is_instance_valid(r):
			return
		if r.state == Duelist.St.IDLE:
			break
	var ev: Vector3 = r.get_meta("ev")
	var sn := clampf(r.position.distance_to(ev) / 1.6, 0.05, 2.0)
	r.create_tween().tween_property(r, "position", ev, sn)
	await _bekle(sn)
	if is_instance_valid(r):
		r.rotation.y = 0.0
		_mesgul = false
		_alan_yaz()


## Tahta kılıçla serbest talim: dört temiz darbe ya da bir bitirici; yedi darbe yiyen, 75 sn'yi dolduran ya da halkanın
## ağzından çıkan kaybeder
func _kilic() -> Dictionary:
	var k := _kos
	var ev: Vector3 = rakip.get_meta("ev")
	await _yerlestir(Ortam.yer(self, 0, 1.6), ev + Vector3(0, 1.45, 0))
	if k != _kos:
		return {}
	rakip.drill = false
	rakip.drill_guard = -1
	rakip.skill = 0.4
	rakip.windup_time = lerpf(0.95, 0.5, rakip.skill)
	rakip.damage = 7.0
	set_physics_process(true)
	var d := Duel.new()
	d.god = true
	d.wooden = true
	_hud.add_child(d)
	_topla = func() -> void:
		if is_instance_valid(rakip):
			rakip.drill = true
		if is_instance_valid(d):
			var bitirici := d.killcam
			if is_instance_valid(_pl):
				var elde := _pl.keep_blade
				_pl.keep_blade = false      # talim kılıcı geri verilir, elde kalmaz
				d.stop()
				_pl.keep_blade = elde
			if bitirici and not _cikiyor:      # hamlenin kalan adımı bitsin: silinmiş düelloda uyanmasın
				get_tree().create_timer(3.0).timeout.connect(d.queue_free)
			else:
				d.queue_free()
		if is_instance_valid(rakip):
			rakip.duel = null
			rakip.target = null
			_rakip_don()
	d.start(_pl, [rakip] as Array[Duelist], "spathion" if taraf == "B" else "kilij")
	if d.sword and not d.sword.has_node("GModel"):
		TrainingYard.woodify(d.sword)
	_dondur(false)
	var s := {"isabet": 0, "son": ""}
	var yaz := func() -> void:
		if k == _kos:
			_hud.set_objective(tr("UI_DRILL_SPAR") % [mini(s.isabet, 4), 4], rakip, 2.2)
	d.swung.connect(func(_yon: int, sonuc: String, e: Duelist) -> void:
		if e == rakip and sonuc in ["hit", "kill"]:
			s.isabet += 1
			yaz.call()
			_tepki("clap" if s.isabet < 4 else "cheer", 1))
	d.finished_move.connect(func(ad_: String, _e: Duelist) -> void: s.son = ad_)
	yaz.call()
	Audio.sfx("bagir", -3.0, 1.04)
	var yenen := d.hits_taken
	var t0 := Time.get_ticks_msec()
	var t := 0.0
	var cikti := false
	while s.isabet < 4 and s.son == "" and d.hits_taken - yenen < 7 and t < 75.0 and not cikti:
		await _bekle(0.1)
		if k != _kos or not is_instance_valid(d) or not is_instance_valid(rakip) or _birakti(Ortam.HALKA + 2.5):
			return {}
		cikti = not d.killcam and _birakti(Ortam.HALKA + 0.4)
		t += 0.1
	yenen = d.hits_taken - yenen
	while is_instance_valid(d) and d.killcam and Time.get_ticks_msec() - t0 < 120000:
		await get_tree().process_frame
		if k != _kos:
			return {}
	_yerinde = cikti
	_toparla()
	for _i in 40:      # yere serildiyse kalksın, sözünü ayakta söylesin
		if not is_instance_valid(rakip) or rakip.state == Duelist.St.IDLE:
			break
		await _bekle(0.1)
		if k != _kos:
			return {}
	var kazandi: bool = not cikti and (s.isabet >= 4 or s.son != "")
	if taraf != "B" and _pl.hand_style == "tolga":
		if kazandi:
			_hud.bark("SPK_AZAP", "D41O_P_SPAR_WIN", 4.0)
		elif yenen >= 7:
			_hud.bark("SPK_AZAPBASI", "D41O_H_SPAR_STOP", 3.5)
	return {"puan": clampi(roundi(100.0 - 11.0 * yenen - 0.4 * t), 5, 100) if kazandi else mini(s.isabet, 3) * 10, "kazandi": kazandi}


## Küçük topla üç atış: barut, tapa, gülle, tokmak, nişan (CannonCrew + GunDrill). Puan: üç atışın isabet ortalaması
func _top_atis() -> Dictionary:
	var k := _kos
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
	_topla = func() -> void:
		if is_instance_valid(gd):
			gd.stop()
			gd.queue_free()
		if is_instance_valid(kok):
			c.end()
			kok.queue_free()
	var n: int = _t["atis"]
	var toplam := 0.0
	var atis := {"n": 0, "acc": 0.0}
	gd.fired.connect(func(acc: float) -> void:
		_donuk = true      # iki atış arasında ekip oyuncuyu durdurur
		atis.n += 1
		atis.acc = acc)
	for i in n:
		c.objective_head = tr("UI_ARENA_CANNON") % (n - i)
		var once: int = atis.n
		gd.start()
		_donuk = false
		var t := 0.0
		while atis.n == once and t < 150.0 and not _birakti(16.0):
			await _bekle(0.1)
			if k != _kos:
				return {}
			t += 0.1
		if atis.n == once:      # bıraktı ya da oyalandı
			return {}
		toplam += float(atis.acc)
		_tepki("cheer" if atis.acc >= 0.99 else ("clap" if atis.acc > 0.5 else "shrug"), 3)
		await _bekle(1.0)
		if k != _kos:
			return {}
	var puan := roundi(100.0 * toplam / n)
	return {"puan": puan, "kazandi": puan >= int(_t["gecer"])}


func _yer3(x: float, z: float) -> Vector3:
	return to_global(Ortam.yer(self, x, z))


## Fitilli tüfekle beş saman hedef (GunRange). Puan: isabet × 20
func _tufek() -> Dictionary:
	var k := _kos
	var n: int = _t["atis"]
	for h in hedefler:
		(h as Node3D).call("kur")
	await _yerlestir(Ortam.yer(self, 0, 2.5), Vector3(0, 1.1, -20))
	if k != _kos:
		return {}
	_dondur(false)
	# Tüfek bu düğümün altında yaşar: iptalde düğüm silinir, GunRange kendiliğinden biter
	var kok := Node3D.new()
	kok.name = "TufekAtisi"
	add_child(kok)
	_topla = func() -> void:
		if is_instance_valid(kok):
			for g in kok.get_children():
				if g is Handgun:
					(g as Handgun).end()
			kok.queue_free()
	var goz := Timer.new()
	goz.wait_time = 0.2
	goz.autostart = true
	goz.timeout.connect(func() -> void:
		if k == _kos and _birakti(12.0):      # yürüyüp gitti
			iptal())
	kok.add_child(goz)
	var r: Dictionary = await GunRange.run(kok, _hud, _pl, {"targets": hedefler, "shots": n, "limit": 100.0,
		"objective": tr("UI_ARENA_GUN") % n, "look": to_global(Vector3(0, 1.4, -20))})
	if k != _kos or int(r["shots"]) == 0:
		return {}
	get_tree().create_timer(6.0, false).timeout.connect(func() -> void:
		for h in hedefler:
			if is_instance_valid(h):
				h.call("kur"))
	var puan := mini(100, int(r["hits"]) * 100 / n)
	return {"puan": puan, "kazandi": puan >= int(_t["gecer"])}


# ---------------------------------------------------------------- bitiş: ödül, rekor, seyirci, dönüş

func _bitir(puan: int, kazandi: bool) -> void:
	var y := 0
	if kazandi:
		var l: Array = _t.get("yildiz", [60, 85])
		y = 3 if puan >= int(l[1]) else (2 if puan >= int(l[0]) else 1)
	var k := _kos
	var odul := 0
	if kazandi:
		odul = _ode(y)
		if odul == 0:      # sonraki kazanışlar küçük bahşiş (aynı oyunla kese şişmesin)
			odul = 1
			kese_ver(odul)
	var yeni := kazandi and puan > _eski_rekor
	if yeni:
		GameState.bump_stat("yi_" + ad, puan, true)
	if y > yildiz():
		GameState.bump_stat("yi_yildiz_" + ad, y, true)
	_tepki("cheer" if y >= 2 else ("clap" if kazandi else "shrug"), 6)
	if kazandi and is_instance_valid(_ortam):
		Audio.sfx_at("sevinc", _ortam, -2.0)
	var s := "★".repeat(y) + "☆".repeat(3 - y) + "  " + isim() + ": " + str(puan)
	if odul > 0:
		s += "  ·  +" + tr("MG_HAG_AKCE") % odul
	if yeni and _eski_rekor > 0:
		s += "  ·  " + tr("MG_CAUL_YENI")
	_hud._toast(s, Color("ffcf4a") if kazandi else Color("d8cfc0"), 5.0)
	_sonuc = [puan, kazandi, odul]
	await _don()
	if k != _kos:      # dönerken iptal edildi: iptal() duyurdu
		return
	_hal = Hal.KURULU
	_son = Vector3.INF
	_alan_yaz()
	_duyur()


func _duyur() -> void:
	var s := _sonuc
	_sonuc = []
	bitti.emit(tur, s[0], s[1], s[2])
	_kazanc_yaz()


## Kazanılan akçe yolun kaydına da girsin (yol.gd aynı karede bir kez yazar). Kendisi yalnız yol başlarken duran noktaları dinliyor;
## CampDay.serbest_ac'ın sonradan kurdukları kaçıyordu
func _kazanc_yaz() -> void:
	var y: Node = GameState.yol_gd().dugum()
	if y != null:
		y.call("_kazanc")


## İlk kazanış ve her yeni yıldız tam ödül. Ödenen yıldız keseyle birlikte bayrakta durur: bölüm geri sarılınca ya da yeni oyunda
## kese gibi o da geri gider, ödül yeniden kazanılır (rekor ve yıldızın kendisi kalıcıdır, GameState.stats)
func _ode(y: int) -> int:
	var a := "yi_odenen_" + ad
	var n: int = int(_sec.get("odul", _t.get("odul", 5))) * maxi(0, y - int(GameState.flags.get(a, 0)))
	if n > 0:
		GameState.flags[a] = y
		kese_ver(n)
	return n


## Oyun oyuncuyu kaydırdıysa (atış çizgisi, halka) E'ye bastığı yere, baktığı yöne döner
func _don() -> void:
	if not is_instance_valid(_pl) or _pl.is_down:
		_donuk = false
		return
	if _yerinde or _pl.global_position.distance_to(_bas.origin) < 0.7:
		_dondur(false)
		return
	var k := _kos
	_dondur(true)
	await _karart(1.0, 0.2)
	if k != _kos:
		return
	_pl.global_transform = _bas
	_pl.velocity = Vector3.ZERO
	await _karart(0.0, 0.3)
	if k == _kos:
		_dondur(false)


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
	if once == "clap" or not is_inside_tree():
		return
	k.rig.activity = "clap"
	get_tree().create_timer(2.4, false).timeout.connect(func() -> void:
		if is_instance_valid(k) and k.rig and k.rig.activity == "clap":
			k.rig.activity = once)
