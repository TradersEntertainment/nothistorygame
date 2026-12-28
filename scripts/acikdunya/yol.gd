extends Node
## AÇIK DÜNYA · YOLUN YÖNETMENİ. M görevi biter; ekran kararmaz, oyuncu olduğu yerde serbest kalır, sıradaki görevin (N) yerine kendisi
## gider. Hangi geçişin böyle olduğu yol_tablo.gd'dedir; satır yoksa ya da yol kapalıysa hiçbir şey değişmez (kâğıt, kararma, şema).
##   M biter → M_SERBEST: M'nin betiği uyur, oyuncu dolaşır, hedef dinlenme yeri (satırın "durak"ı)
##   E       → ORTU: ortulu_gecis örtüyü indirir, dünya emanete alınır, olağan sahne değişimi olur
##   N kurulur, başlık kartında durur → N_YOLU: oyuncu "cikis"te uyanır, N'nin betiği uyur, hedef görevin yeri ("varis")
##   varınca → başlık canlı görüntünün üstünde yazar, kart döner, bölüm kendi akışıyla sürer; bölümün ışınlaması geri alınır
## GameState'in çocuğudur (sahne değişse de yaşar), ilk yolda kurulur. Kayıt, sonuç ve son bayraklarına dokunmaz: yalnız GameState'in
## var olan "sonraki" kaydı kullanılır, yanına "yol" parçası eklenir (durum). Ses üretmez.
## DENEME: YOL.zorla = 1 (aç) / 0 (kapat) / -1 (kural), TABLO.deneme([satır]); komut satırında --yol açar, --yol=0 kapatır.

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
enum Evre { YOK, M_SERBEST, ORTU, N_YOLU }

signal serbest(m: Node)
signal vardi(n: Node)

const TABLO := preload("res://scripts/acikdunya/yol_tablo.gd")
const GECIS_YOL := "res://scripts/acikdunya/ortulu_gecis.gd"
const EMANET_YOL := "res://scripts/acikdunya/emanet.gd"
const DURAK_YOL := "res://scripts/acikdunya/yol_durak.gd"
const GUN_YOL := "res://scripts/acikdunya/gun_akisi.gd"
const ODAK := "yol:durak"
## Durağın türü → örtü (ortulu_gecis HAREKET) ve istem. "buro" ve "kisi" satırlarını P8 kendi ek'iyle verir
const TUR := {"cadir": "cadir", "ates": "sis", "kapi": "kapi", "tekne": "tekne", "egil": "egil", "buro": "kapi", "kisi": "sis", "yok": "sis", "lagim": "egil"}
const ISTEM := {"cadir": "UI_YOL_SLEEP", "ates": "UI_PROMPT39O_SIT", "tekne": "UI_YOL_BOATMAN", "kapi": "UI_YOL_HOUSE|UI_PROMPT31O_SIT",
	"lagim": "UI_PROMPT26_DOWN"}
const GERI_M := 8.0            # bölüm oyuncuyu bundan yakına koyduysa geldiği yerde kalır; uzaksa kısa göz kırpma
const HAVADA := 2.0            # sn: yere değmeyen oyuncu son sağlam yere döner
const KURULUM := 60.0          # sn: taşınacak dünyanın kurulumu en çok bu kadar beklenir (dinlenme yeri kilitli kalmaz)
const YER_BEKLE := 20000         # ms: örtü, uyanılan yerin katılaşmasını en çok bu kadar bekler
const ORTU_MS := 150          # örtü kapalıyken aynı iş: ekranda yalnız örtü var, kare akıcılığı aranmaz, bekleyiş kısalır
const KURULUM_MS := 30         # oyuncu durağın başında beklerken dünyanın kurulumuna bir karede ayrılan süre
const YAN_YOL := "res://scripts/acikdunya/yan_is.gd"
const ISLIK_UZAK := 14.0       # binilmiş at bu kadar geride kalınca ıslığın tuşu bir kez söylenir
const TARIF_YOL := "res://scripts/acikdunya/yol_tarifi.gd"
const YOLDAS_YOL := "res://scripts/acikdunya/yol_rehberi.gd"
const YAN_EN_COK := 2          # hedefin yanında işaretlenen isteğe bağlı iş
const YAN_UZAK := 90.0         # m: yolun başından bundan uzaktaki iş işaretlenmez

static var zorla := -1
static var _d: Node            # yönetmen
static var _arg := -2          # --yol: -2 bakılmadı, -1 yok, 0 kapat, 1 aç
static var _sema := {}         # saklanan şemanın alanları (menü gösterir)
static var _yuklenen := ""     # kayıttan gelen satır kimliği: N açılınca oyuncu yolda uyanır

var _evre := Evre.YOK
var _s := {}                   # süren satır
var _m: Node                   # biten bölüm
var _n: Node                   # sıradaki bölüm
var _pl: Player
var _hud: Hud
var _kartli: Hud               # sonucu köşe kartında gösterilen bölümün HUD'u: _m_basla ikinci kart açmaz
var _tutulan: Hud              # bölüm sonu kararması yok sayılan HUD: yol açılamazsa ekran yine kararır
var _uyuyan := {}              # uyutulan bölümün eski hâli
var _bekci: Node               # başlık kartında bekleyen coroutine bu düğümün sinyalini bekler (HUD silinirse o da düşer)
var _satirlar: Array = []
var _geri := {}                # karttan sonra geri konacak yer
var _donuk := false
var _bas := Transform3D.IDENTITY      # yolun başı (Yolun başına dön)
var _saglam := Vector3.INF
var _engeller: Array = []         # "engel": görevin başında duran büyük eşyanın görünmez katısı (yalnız yoldayken)
var _yer_yok := false            # yeni bölümde ayağın altı daha katılaşmadı: örtü kapalı, oyuncu yerinde durur
var _hava := 0.0
var _govde: Node3D             # durağın E alanı (yol_durak kendi alanını kurmadıysa)
var _durak: Node               # yol_durak'ın kurduğu durak: "istendi" sinyali ve dinlen işlevi varsa vakti o geçirir
var _ilk := {}                 # son yolun başındaki eşya ve bayraklar: kazanç bundan farkla yazılır (kazanc_yaz)
var _yazilacak := false
var _istem := ""
var _mesgul := false           # dinlenme sahnesi sürüyor
var _t := 0.0
var _erken := false
var _n_kaydi := 0.0            # "cikis" satırında N'nin ilk otomatik kaydına da yol yazılsın
var _kayittan := false
var _kars: Node
var _at: Node                  # yolun atı (binek.gd; "yol_ati" kümesi), yalnız serbestken binilir
var _atli := false             # bu yolda ata binildi: sabah konakta duran at da aynı at, ıslığa gelir
var _islik_dedi := false       # ıslığın tuşu bir kez yazıldı
var _tarif: Node               # altın iz (yol_tarifi.gd), satırın "iz" içeriği
var _yoldas: Node              # durağa önden götüren kişi (npc/yoldas.gd), satırın "yoldas"ı
var _kural: Node               # aranan Tolga'nın yolunda yer kuralı (satırın "yer_kurali" ayarı)
var _hedef_son := ""           # yolun ekrandaki hedef yazısı ve yanındaki işlerin adları (değişince yeniden yazılır)
var _hedef_yan := []
var _hedef_t := 0.0


# ------------------------------------------------------------------ dışarıya açık

static func acik_mi() -> bool:
	if zorla >= 0:
		return zorla == 1
	if _arg == -2:
		_arg = -1
		for a in OS.get_cmdline_user_args():
			if a == "--yol" or a.begins_with("--yol="):
				_arg = 0 if a == "--yol=0" else 1
	if _arg >= 0:
		return _arg == 1
	return bool(GameState.settings["yol"]) and not (GameState.autotest or GameState.exitcheck or GameState.shots_dir != "" \
		or GameState.deneme_kosusu or DisplayServer.get_name() == "headless")


## Yönetmen düğümü (serbest, vardi sinyalleri); henüz yola çıkılmadıysa null
static func dugum() -> Node:
	return _d if is_instance_valid(_d) else null


static func yolda() -> bool:
	return evre() != Evre.YOK


static func evre() -> int:
	return _d._evre if is_instance_valid(_d) else Evre.YOK


static func satir() -> Dictionary:
	return _d._s if yolda() else {}


static func oyuncu() -> Player:
	return _d._pl if yolda() and is_instance_valid(_d._pl) else null


## M bölümü bu sonuçla bitince yola çıkılır mı. Kuşatmada sıradaki bölüm önceden (yan etkisiz) sorulur: kaza rotası ya da tutulan
## şehir başka bölüme götürüyorsa false (kâğıt ve şema bugünkü gibi görünür)
static func satir_var(m_yol: String, sonuc: String) -> bool:
	if not acik_mi() or yolda():
		return false
	if TABLO.bul(m_yol, sonuc).is_empty():
		return false
	# Aynı sonuç başka bölüme de götürebilir (11.2 → 12, 12b ya da 13): bölüm sıradakini kendi biliyorsa ona sorulur
	var sc := (Engine.get_main_loop() as SceneTree).current_scene
	if sc != null and sc.scene_file_path == m_yol and sc.has_method("_next_scene"):
		return not TABLO.bul(m_yol, sonuc, String(sc.call("_next_scene"))).is_empty()
	var no := m_yol.get_file().get_basename().trim_prefix("chapter").to_int()
	return not no in BolumSirasi.ORDER or not TABLO.bul(m_yol, sonuc, BolumSirasi.next_peek(no)).is_empty()


## Bu sahnede yazılmış sonuç ("" : daha yazılmadı)
static func _sonuc(m_yol: String) -> String:
	return String(GameState.son_sonuc.get("id", "")) if m_yol != "" and GameState.son_sonuc.get("yol", "") == m_yol else ""


## Sonuç köşe kartına yazıldı (Siege.show_page)
static func kapanis(hud: Hud) -> void:
	_al()._kartli = hud


## change_scene çağırır (kayıt yazılmış, anket bitmiş). true: sahne değişmez, oyuncu serbest
static func basla(sahne: Node, hedef_yol: String) -> bool:
	if not acik_mi() or yolda():
		return false
	var ok := false
	if sahne != null and sahne.is_inside_tree():
		var s := TABLO.bul(sahne.scene_file_path, _sonuc(sahne.scene_file_path), hedef_yol)
		if not s.is_empty():
			ok = _al()._m_basla(sahne, s)
	if is_instance_valid(_d):
		# Kararma tutulmuştu ama yol açılamadı: bugünkü geçiş donuk sahnenin üstünde değil karanlıkta oynar
		if not ok and is_instance_valid(_d._tutulan):
			_d._tutulan.set_fade(1.0)
		_d._kartli = null
		_d._tutulan = null
	return ok


## Hud.card'ın ilk satırında beklenir. true: başlık canlı görüntüde gösterildi, karanlık kart açılmaz
static func kart_kapisi(hud: Hud, satirlar: Array) -> bool:
	if not is_instance_valid(_d) or _d._evre != Evre.ORTU:
		return false
	var n := hud.get_parent()
	if n == null or _ad(n.scene_file_path) != String(_d._s.get("n", "")):
		return false
	if String(_d._s.get("ortu", "")) in ["girdap", "perde"]:      # başka vakte atlandı ya da yükleme ekranı geçti: başlık bugünkü gibi karanlıkta
		_d._sifirla()
		return false
	if not _d._n_basla(n, hud, satirlar):
		return false
	if _d._bekci != null:
		await Signal(_d._bekci, "birak")
	return true


## Bölüm sonundaki kararma yok sayılsın mı: yalnız sonuç yazıldıktan sonra ve yol gerçekten açılacaksa
static func kararma(hud: Hud, alfa: float) -> bool:
	if alfa < 0.95 or not acik_mi() or hud.get_parent() == null:
		return false
	var y: String = hud.get_parent().scene_file_path
	var so := _sonuc(y)
	if so == "" or not satir_var(y, so):
		return false
	_al()._tutulan = hud
	return true


## Karttan sonraki ilk fade_to(0.0): bölümün ışınladığı oyuncu geldiği yere döner
static func geri_koy(p_oyuncu: Player) -> void:
	if is_instance_valid(_d) and not _d._geri.is_empty():
		_d._geri_koy(p_oyuncu)


## Akış şeması ekranı kaplamaz, menüde durur. true: Hud.show_flowchart hemen "next" döner
static func sema_sakla(chart: Flowchart) -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var sc := tree.current_scene
	if sc == null or not satir_var(sc.scene_file_path, _sonuc(sc.scene_file_path)):
		return false
	var sira := BolumSirasi.recap(sc.scene_file_path, "NEXT")
	_sema = {"no": _no(_ad(sc.scene_file_path)), "nodes": chart.nodes.duplicate(true), "edges": chart.edges.duplicate(true), "taken": chart.taken.duplicate(),
		"seen": chart.seen.duplicate(), "title_text": BolumSirasi.fill_number(chart.title_text), "strip": chart.strip, "sirada": sira,
		"footer_lines": chart.footer_lines.filter(func(l: String) -> bool: return l != GameState.tr_pad("UI_FLOW_CONTINUE")).map(
			func(l: String) -> String: return BolumSirasi.fill_number(l))}
	chart.queue_free()
	return true


## Son bölümün şeması, her çağrıda yeni düğüm (çağıran ekler ve siler); yoksa null
static func saklanan_sema() -> Flowchart:
	if _sema.is_empty():
		return null
	var c := Flowchart.new()
	for k: String in ["nodes", "edges", "taken", "seen", "title_text", "strip", "sirada"]:
		c.set(k, _sema[k])
	c.footer_lines.assign(_sema["footer_lines"])
	return c


## Şeması saklanan bölümün kayıt numarası (0: yok)
static func sema_no() -> int:
	return int(_sema.get("no", 0))


## Biten görevin kayıt numarası: yolda "Biten görevi yeniden oyna" bunun başına döner (0: yolda değil)
static func biten_no() -> int:
	return _no(String(satir().get("m", "")))


static func _no(ad: String) -> int:
	return ad.trim_prefix("chapter").to_int()


## Menünün yer değiştiren satırları şu an iş görür mü (örtü inerken, dinlenirken görmez)
static func gidilir() -> bool:
	return evre() in [Evre.M_SERBEST, Evre.N_YOLU] and not _d._mesgul


## Beklenir: uyku ya da duman örtüsü açılmaya başlayınca (örtü yoksa hemen) döner. ortulu_gecis'in "acildi" sinyali tek
## seferliktir: örtü açılırken bağlanan onu kaçırır ve sonsuza dek bekler; bölümler onun yerine bunu bekler
static func ortu_acilsin() -> void:
	var tree := Engine.get_main_loop() as SceneTree
	while true:
		var g: Variant = load(GECIS_YOL).suren()
		if g == null or int(g.evre) in [int(g.Evre.ACILIR), int(g.Evre.BITTI)]:
			return
		await tree.process_frame


## "Yolu geç": oyuncuyu bir sonraki durağa koyar (dinlenme yeri, sonra görevin yeri)
static func gec() -> void:
	if not yolda() or _d._mesgul:
		return
	var m: bool = _d._evre == Evre.M_SERBEST
	var h: Dictionary = _d._s.get("durak" if m else "varis", {})
	if _d._evre == Evre.ORTU or not h.has("yer") or not is_instance_valid(_d._pl):
		return
	var yer: Vector3 = h["yer"]
	var yon := float(h.get("yon", _d._pl.global_rotation.y))
	if m and String(h.get("tur", "")) == "ates":       # "yer" ateşin ortası, "yon" oturanın baktığı yön: oturağın arkasına
		yer -= Vector3(-sin(yon), 0, -cos(yon)) * clampf(float(h.get("r", 2.2)) - 0.2, 1.4, 2.3)
	elif m and h.has("yon") and not String(h.get("tur", "")) in ["kapi", "kisi"]:
		yon += PI                                      # çadır: "yon" kapının baktığı yön, oyuncu kapıya bakar (kapı: zaten içeri bakış)
	_d._koy_goz(yer, yon)


## "Yolun başına dön": yükleme yok, yalnız yer
static func basa_don() -> void:
	if yolda() and not _d._mesgul and _d._evre != Evre.ORTU:
		_d._koy_goz(_d._bas.origin, _d._bas.basis.get_euler().y)


## Kayda eklenecek parça ({}: yolda değil). "m": biten bölümün yolunda, "n": sıradakinin yolunda; ikisinde de N açılır
static func durum() -> Dictionary:
	return _d._durum() if is_instance_valid(_d) else {}


static func durum_yukle(d: Dictionary) -> void:
	_yuklenen = String(d.get("id", "")) if acik_mi() else ""


# ------------------------------------------------------------------ GameState'in çağırdıkları

## Yeni sahnenin zemini uyanılacak yerden başlayarak katılaşsın (örtü onu bekliyor). Olağan geçişte boş kalır
static func _zemin_once(yol: String) -> void:
	var s: Dictionary = TABLO.kimlik(_yuklenen) if _yuklenen != "" else (_d._s if is_instance_valid(_d) and _d._evre in [Evre.M_SERBEST, Evre.ORTU] else {})
	var bu := not s.is_empty() and _ad(yol) == String(s.get("n", ""))
	load("res://scripts/world/world_walk.gd").ilk_yer = s["cikis"]["yer"] if bu and (s.get("cikis", {}) as Dictionary).has("yer") else Vector3.INF


## Sahne gerçekten değişiyor (change_scene kapıyı geçti)
static func degisiyor(yol: String) -> void:
	_zemin_once(yol)
	var yuk := _yuklenen
	_yuklenen = ""
	GameState.son_sonuc = {}      # bölüm yeniden oynanırsa eski sonucu sayılmasın
	var sema := _sema
	_sema = {}                    # yürünmeyen geçiş, geri dönüş, başka kayıt: menüde eski bölümün sonucu kalmasın
	if yuk != "":
		var s := TABLO.kimlik(yuk)
		if not s.is_empty() and String(s["n"]) == _ad(yol) and ResourceLoader.exists(yol):
			_al()._sifirla()
			_d._s = s.duplicate(true)
			_d._evre = Evre.ORTU
			_d._kayittan = true
			_d._t = 0.0
			return
	if not is_instance_valid(_d):
		return
	if _d._evre in [Evre.M_SERBEST, Evre.ORTU] and _ad(yol) == String(_d._s.get("n", "")) and _d._n == null:
		_sema = sema
		GameState._sonraki_yaz(yol)        # yolda kazanılan akçe ve eşya da sıradaki bölüme gitsin
		_d._ortuye_gir()
		return
	if _ad(yol) == "chapter1":
		kazanc_yaz()                         # ana menüye çıkılıyor
	_d._sifirla()


## Eski sahne silinmeden hemen önce: ayakta kalacak dünya emanete alınır
static func sahne_bosaliyor() -> void:
	if evre() == Evre.ORTU and String(_d._s.get("emanet", "")) != "" and is_instance_valid(_d._m) and ResourceLoader.exists(EMANET_YOL):
		var em := load(EMANET_YOL)
		if not em.var_mi(String(_d._s["emanet"])):      # şehir kendini vermiş olabilir (IstBaglama._devret): ikinci tut onu silerdi
			em.tut(_d._m)


## Yolda kazanılan akçe ve eşya kayda girer: her yan iş ve karşılaşma bitince, çıkmadan önce (menü, pencere)
static func kazanc_yaz() -> void:
	match evre():
		Evre.M_SERBEST:
			GameState._sonraki_yaz(_n_yolu(_d._s))
		Evre.N_YOLU:
			_d._fark_yaz()


## N açık: yolun başındaki durumla fark bölüm başı kaydına eklenir (snapshot ikinci kez çağrılmaz, kazancı geri alırdı)
func _fark_yaz() -> void:
	var ch: int = GameState.current_chapter
	if _ilk.is_empty() or not GameState._snapshots.has(ch):
		return
	var sn: Dictionary = GameState._snapshots[ch]
	var b0: Dictionary = _ilk["flags"]
	var b1: Dictionary = GameState.flags
	var bs: Dictionary = sn["flags"]
	for k: Variant in b1:
		var v: Variant = b1[k]
		var e: Variant = b0.get(k)
		if b0.has(k) and typeof(e) == typeof(v) and e == v:
			continue
		if (v is int or v is float) and (e == null or e is int or e is float):
			var t: Variant = bs.get(k, 0)
			bs[k] = (t if t is int or t is float else 0) + (v - (e if e != null else 0))
		else:
			bs[k] = v.duplicate(true) if v is Dictionary or v is Array else v
	for k: Variant in b0:
		if not b1.has(k):
			bs.erase(k)
	var canta: Array = (sn["bag"] as Array).duplicate()
	for i: String in _ilk["bag"]:
		if not i in GameState.bag:
			canta.erase(i)
	for i: String in GameState.bag:
		if not i in _ilk["bag"] and not i in canta:
			canta.append(i)
	sn["bag"] = canta
	sn["telsiz_bag"] += GameState.telsiz_bag - _ilk["telsiz_bag"]
	sn["paradox"] += GameState.paradox - _ilk["paradox"]
	_ilk = _simdi()
	GameState._autosave(ch)


static func _simdi() -> Dictionary:
	return {"flags": GameState.flags.duplicate(true), "bag": GameState.bag.duplicate(), "telsiz_bag": GameState.telsiz_bag, "paradox": GameState.paradox}


## Yan iş ya da karşılaşma bitti, çanta değişti: kare sonunda bir kez yazılır
func _kazanc(_a: Variant = null, _b: Variant = null, _c: Variant = null, _e: Variant = null) -> void:
	if _yazilacak or not _evre in [Evre.M_SERBEST, Evre.N_YOLU]:
		return
	_yazilacak = true
	await get_tree().process_frame
	_yazilacak = false
	kazanc_yaz()


# ------------------------------------------------------------------ yönetmen

static func _ad(yol: String) -> String:
	return yol.get_file().get_basename()


static func _n_yolu(s: Dictionary) -> String:
	return String(s.get("n_yol", "res://scenes/%s.tscn" % s.get("n", "")))


static func _al() -> Node:
	if not is_instance_valid(_d):
		_d = (load("res://scripts/acikdunya/yol.gd") as GDScript).new()
		_d.name = "Yol"
		_d.process_mode = Node.PROCESS_MODE_PAUSABLE      # GameState hep çalışır; yol menü açıkken durur
		GameState.add_child(_d)
		GameState.bag_changed.connect(_d._kazanc)
	return _d


func _durum() -> Dictionary:
	if _evre == Evre.YOK and _n_kaydi <= 0.0:
		return {}
	var d := {"id": String(_s.get("id", "")), "evre": "m" if _evre == Evre.M_SERBEST or (_evre == Evre.ORTU and _n == null) else "n"}
	if ResourceLoader.has_cached(GUN_YOL):
		var g: Variant = load(GUN_YOL).get("ornek")
		if is_instance_valid(g):
			d["vakit"] = g.call("vakit")
	return d


func _sifirla() -> void:
	_icerik(false)
	if is_instance_valid(_govde):
		_govde.queue_free()
	if is_instance_valid(_pl):
		if _pl.zone_focus == ODAK:
			_pl.zone_focus = ""
		for c in [[_pl.focus_changed, _odak], [_pl.interacted, _etkilesim]]:
			if (c[0] as Signal).is_connected(c[1]):
				(c[0] as Signal).disconnect(c[1])
	if ResourceLoader.has_cached(EMANET_YOL):
		load(EMANET_YOL).birak()
	_evre = Evre.YOK
	_s = {}
	_m = null
	_n = null
	_pl = null
	_hud = null
	_kartli = null
	_tutulan = null
	_durak = null
	_yoldas = null
	_ilk = {}
	_uyuyan = {}
	_bekci = null
	_geri = {}
	_govde = null
	_engel_kaldir()
	_istem = ""
	_mesgul = false
	_erken = false
	_kayittan = false
	_yer_yok = false
	_hedef_son = ""
	_hedef_yan = []
	_atli = false
	_islik_dedi = false
	_n_kaydi = 0.0
	_saglam = Vector3.INF
	_hava = 0.0


static func _bul(sahne: Node, kume: String, ad: String) -> Node:
	var v: Variant = sahne.get(ad)
	if v is Node and is_instance_valid(v):
		return v
	for n in sahne.get_tree().get_nodes_in_group(kume):
		if sahne.is_ancestor_of(n) and not n.is_queued_for_deletion():
			return n
	return null


## Bölümün kökü uyur: adımları, girişleri ve oyuncudan dinlediği sinyaller durur. Çocukları (dünya, kişiler) yaşar
func _uyut(k: Node) -> void:
	var b: Array = []
	for sig: String in ["focus_changed", "interacted", "item_used", "hurt_taken", "downed", "fell_off"]:
		for c: Dictionary in _pl.get_signal_connection_list(sig):
			var cb: Callable = c["callable"]
			if cb.get_object() == k:
				_pl.disconnect(sig, cb)
				b.append([sig, cb, int(c["flags"])])
	_uyuyan = {"kok": k, "adim": k.is_processing(), "fizik": k.is_physics_processing(), "giris": k.is_processing_input(),
		"giris2": k.is_processing_unhandled_input(), "giris3": k.is_processing_unhandled_key_input(), "bag": b, "esya": _pl.item_handler}
	k.set_process(false)
	k.set_physics_process(false)
	k.set_process_input(false)
	k.set_process_unhandled_input(false)
	k.set_process_unhandled_key_input(false)
	_pl.item_handler = Callable()


func _uyandir() -> void:
	var u := _uyuyan
	_uyuyan = {}
	if u.is_empty() or not is_instance_valid(u["kok"]):
		return
	var k: Node = u["kok"]
	k.set_process(u["adim"])
	k.set_physics_process(u["fizik"])
	k.set_process_input(u["giris"])
	k.set_process_unhandled_input(u["giris2"])
	k.set_process_unhandled_key_input(u["giris3"])
	if is_instance_valid(_pl):
		for c: Array in u["bag"]:
			if not _pl.is_connected(c[0], c[1]):
				_pl.connect(c[0], c[1], c[2])
		if not _pl.item_handler.is_valid():
			_pl.item_handler = u["esya"]


# ------------------------------------------------------------------ M: serbest kalış ve dinlenme yeri

func _m_basla(sahne: Node, s: Dictionary) -> bool:
	var pl := _bul(sahne, "player", "player") as Player
	var hud := _bul(sahne, "hud", "hud") as Hud
	if pl == null or hud == null or not pl.is_inside_tree() or not (s.get("durak", {}) as Dictionary).has("yer"):
		return false
	var kart := _kartli != hud
	_sifirla()
	_s = s.duplicate(true)      # yerler zemine oturtulur; tablo aynı kalır
	_m = sahne
	_pl = pl
	_hud = hud
	_evre = Evre.M_SERBEST
	_t = 0.0
	if kart:
		BolumSirasi.kose_karti(hud, 0, _sonuc_yazi())      # dosya sayfası olmayan bölüm: yalnız sonuç ve sıradaki
	_uyut(sahne)
	_hud.set_cinematic(false)
	_hud.clear_transient()
	_hud.clear_card()
	if _hud._fade.color.a > 0.01:
		_hud._tw().tween_property(_hud._fade, "color:a", 0.0, 0.9)      # karartarak biten bölüm: perde yerinde açılır
	_pl.camera.make_current()
	_pl.sheathe_blade(true)
	_pl.combat = false
	_pl.lock_target = null
	_pl.look_lock = false
	if _pl.move_mode == "script":
		_pl.move_mode = "walk"
		_pl.script_velocity = Vector3.ZERO
	_pl.pinned = false
	_pl.frozen = false
	_bas = _pl.global_transform
	_fare()
	var d: Dictionary = _s["durak"]
	d["yer"] = _yere(d["yer"])
	_durak = _durak_kur(sahne, Evre.M_SERBEST)
	if _durak != null and _durak.has_method("yerler"):      # kuyunun ağzı boş yere kaydı: E, işaret ve yol oraya
		d.merge(_durak.call("yerler"), true)
	if _durak != null and _durak.has_signal("istendi"):
		_durak.connect("istendi", _dinlen)      # E alanını ve istemini durak kurdu
	elif _dunya_hazir():
		_govde_kur()
	_pl.focus_changed.connect(_odak)
	_pl.interacted.connect(_etkilesim)
	_icerik(true)
	_yoldas_kur()
	_onden()
	print("YOL %s serbest" % _s.get("id", ""))
	serbest.emit(sahne)
	_hedef_koy()      # bölüm yan işlerini açtı: onlar da işaretlenir
	return true


## Durağın E alanı (kendisi uyutan "oto" durakta yok)
func _govde_kur() -> void:
	var d: Dictionary = _s["durak"]
	if bool(d.get("oto", false)) or is_instance_valid(_govde):
		return
	var r := minf(float(d.get("r", 2.2)), 1.2)
	_govde = Props.interactable(_m, ODAK, Vector3(r * 1.5, 1.4, r * 1.5), Vector3.ZERO)
	_govde.global_position = (d["yer"] as Vector3) + Vector3(0, 0.7, 0)


## Ayakta kalacak dünyanın kurulumu bitti mi. Kurulum sürerken dinlenilirse dünya emanete alınamaz, örtünün arkasında baştan
## kurulur (6 sn yerine bir dakika): o ana dek dinlenme istemi çıkmaz
func _dunya_hazir() -> bool:
	if String(_s.get("emanet", "")) == "" or _t > KURULUM or not ResourceLoader.exists(EMANET_YOL):
		return true
	for n: Node in get_tree().get_nodes_in_group(load(EMANET_YOL).KUME):
		if _m.is_ancestor_of(n) and n.has_method("emanet_olur"):
			return bool(n.call("emanet_olur"))
	return true


## Yolun hedefi: neden gidildiğini söyleyen yazı ve altın işaret; yanında en yakın iki isteğe bağlı iş (renkli işaret, adı kutunun
## altında). Oyuncu ordugâhta oyalanacak bir şey olduğunu bilmiyordu: işler yalnız önünden geçince fark ediliyordu
func _hedef_koy() -> void:
	var m := _evre == Evre.M_SERBEST
	var yer: Vector3 = _s["durak" if m else "varis"]["yer"]
	var l := _secenekler(yer)
	_hedef_son = _yazi(String(_s.get("yazi_m", "UI_YOL_REST") if m else _s.get("yazi_n", "")))
	_hedef_yan = l.map(func(c: Array) -> String: return c[1])
	_hud.set_objective(_hedef_son, yer + Vector3(0, 1.4, 0), 1.6, l)


## Yolun isteğe bağlı şeyleri: önce bekleyen at (binilince işareti kalkar), sonra yan işler
func _secenekler(hedef: Vector3) -> Array:
	var l := _yan_isler(hedef)
	if is_instance_valid(_at) and not _at.binili():
		var kalip := tr("UI_YOL_OPT")
		l.push_front([_at.at, kalip % tr("UI_YOL_HORSE") if kalip.contains("%s") else tr("UI_YOL_HORSE"), 2.3])
	return l


## [[yer, "ad: isteğe bağlı"], …]: açık ve bitmemiş işler, yolun başına yakın olan önce (oyuncu yürürken sıra değişmesin)
func _yan_isler(hedef: Vector3) -> Array:
	if not "yan_is" in (_s.get("icerik", []) as Array) or not bool(_s.get("serbest", true)) or not ResourceLoader.exists(YAN_YOL):
		return []
	var bas := _bas.origin
	var l: Array = (load(YAN_YOL).noktalar(get_tree()) as Array).filter(func(n: Dictionary) -> bool:
		return bool(n["acik"]) and not bool(n["bitti"]) and str(n["isim"]) != "" and _yatay(n["yer"], hedef) > 3.0 and _yatay(n["yer"], bas) < YAN_UZAK)
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return _yatay(a["yer"], bas) < _yatay(b["yer"], bas))
	var adlar := {}      # aynı iş iki kişiye de verilebiliyorsa (leblebi) yalnız en yakını: satır iki kez yazılıyordu
	l = l.filter(func(n: Dictionary) -> bool:
		var yeni := not adlar.has(n["isim"])
		adlar[n["isim"]] = true
		return yeni)
	var kalip := tr("UI_YOL_OPT")
	return l.slice(0, YAN_EN_COK).map(func(n: Dictionary) -> Array:
		var ad: String = str(n["isim"]).split(" · ")[-1]      # "Talim · Hasan'la Okçuluk"
		return [(n["yer"] as Vector3) + Vector3(0, 1.4, 0), kalip % ad if kalip.contains("%s") else ad])


## Saniyede bir: iş bittiyse ya da yenisi açıldıysa işaretler yenilenir. Ekranda başkasının hedefi (oynanan iş) varken dokunulmaz
func _hedef_tazele(dt: float) -> void:
	_hedef_t -= dt
	if _hedef_t > 0.0:
		return
	_hedef_t = 1.0
	_at_bak()
	if _hedef_son == "" or _hud._hedef_ham != _hedef_son:
		return
	var yer: Vector3 = _s["durak" if _evre == Evre.M_SERBEST else "varis"]["yer"]
	if _secenekler(yer).map(func(c: Array) -> String: return c[1]) != _hedef_yan:
		_hedef_koy()


func _sonuc_yazi() -> String:
	for n: Dictionary in _sema.get("nodes", []):
		if n.get("outcome", false) and (_sema["taken"] as Dictionary).has(n["id"]):
			return GameState.fill_outcomes(tr(String(n["key"])))
	return ""


## N'nin dosyaları ve kişi modelleri oyuncu dolaşırken arka planda okunur
func _onden() -> void:
	if ResourceLoader.exists(GECIS_YOL) and DisplayServer.get_name() != "headless":
		load(GECIS_YOL).hazirla(_n_yolu(_s), _s.get("ek", {}))


## Görünen durağı yol_durak.gd kurar (yoksa null: istem ve E alanı burada). vakit: M'nin bittiği, N'nin başladığı an
func _durak_kur(ebeveyn: Node, e: int) -> Node:
	if not ResourceLoader.exists(DURAK_YOL) or not (ebeveyn is Node3D):
		return null
	var g := load(DURAK_YOL) as GDScript
	if g == null or not g.can_instantiate():
		return null
	# N'de çıkılan yer: aynı durağın (çadırın) kapısı, "cikis"in yerinde
	var d: Dictionary = (_s["durak"] as Dictionary).duplicate()
	if e == Evre.N_YOLU:
		d.merge(_s["cikis"], true)
	var vakit := {"evre": e, "bas": _s.get("bitis", [])}
	var gok := load("res://scripts/acikdunya/gok_takvimi.gd")
	var v: Array = gok.bolum_vakti(String(_s["n"]).trim_prefix("chapter"))
	if v.size() == 2:
		var t: Array = gok.tarih(v[0])
		vakit["son"] = [t[0], t[1], v[1]]
	return g.call("kur", ebeveyn, d, vakit) as Node


func _process(dt: float) -> void:
	_t += dt
	_n_kaydi = maxf(0.0, _n_kaydi - dt)
	match _evre:
		Evre.M_SERBEST:
			_m_adim(dt)
		Evre.ORTU:
			_ortu_adim()
		Evre.N_YOLU:
			_n_adim(dt)


func _m_adim(dt: float) -> void:
	if not is_instance_valid(_m) and not _mesgul:      # yoldayken menüye dönüldü ya da başka bölüm açıldı: yol biter (kaydı durur)
		_sifirla()
		return
	if not _gecerli(_m) or _mesgul:
		return
	_tasi_kurtar(dt)
	_hedef_tazele(dt)
	var d: Dictionary = _s["durak"]
	var uz := _yatay(_pl.global_position, d["yer"])
	_erken_mi(uz)
	if _durak != null and is_instance_valid(_durak) and _durak.has_signal("istendi"):
		return
	var yakin := uz < float(d.get("r", 2.2)) and absf(_pl.global_position.y - (d["yer"] as Vector3).y) < 2.5 and not _pl.frozen and not _pl.pinned      # at üstünde uyunmaz
	if bool(d.get("oto", false)):
		if yakin and _dunya_hazir():
			_dinlen()
		return
	if not is_instance_valid(_govde):
		if not _dunya_hazir():
			_bekle_yaz(yakin)
			return
		_bekle_yaz(false)
		_govde_kur()
	# Durağın yanındayken bakmadan da E olur; ama başka bir şeye (kazan, kişi) bakıyorsa onunki geçer
	var baska := false
	if yakin and _pl._ray and _pl._ray.is_colliding():
		var c := _pl._ray.get_collider()
		baska = c != null and c.has_meta("interact_id") and String(c.get_meta("interact_id")) != ODAK
	if yakin and not baska and _pl.zone_focus == "":
		_pl.zone_focus = ODAK
	elif (not yakin or baska) and _pl.zone_focus == ODAK:
		_pl.zone_focus = ""


## Durağa gelindi ama dünya daha taşınamaz: istem yerine kısa bir yazı çıkar, kurulum hızlanır (eskiden hiçbir şey yazmıyordu)
func _bekle_yaz(on: bool) -> void:
	if not on:
		if _istem != "" and _istem == tr("UI_YOL_WAIT"):
			_odak("")
		return
	for w: Node in get_tree().get_nodes_in_group("world_walk"):
		w.set("butce", KURULUM_MS)
	if _hud.prompt_text() == "":
		_hud.set_prompt(tr("UI_YOL_WAIT"))
		_istem = _hud.prompt_text()


## Dinlenmeden görevin yerine gelen oyuncuya bir kez söylenir (aynı dünya ayaktaysa)
func _erken_mi(uz: float) -> void:
	var v: Dictionary = _s.get("varis", {})
	if not _erken and String(_s.get("emanet", "")) != "" and v.has("yer") and uz > 6.0 and _t > 6.0 \
			and _yatay(_pl.global_position, v["yer"]) < float(v.get("r", 3.0)) + 1.0:
		_erken = true
		_hud._toast(_yazi("UI_YOL_EARLY"), Hud.C_ACCENT, 6.0)


func _odak(id: String) -> void:
	if not is_instance_valid(_hud):
		return
	if id == ODAK and _evre == Evre.M_SERBEST:
		var d: Dictionary = _s["durak"]
		_hud.set_prompt(_yazi(String(d.get("istem", ISTEM.get(String(d.get("tur", "cadir")), "UI_PROMPT31O_SIT")))))
		_istem = _hud.prompt_text()
	elif _istem != "":
		if _hud.prompt_text() == _istem:
			_hud.set_prompt("")
		_istem = ""


func _etkilesim(id: String) -> void:
	if id == ODAK and _evre == Evre.M_SERBEST and not _pl.frozen:
		_dinlen()


func _dinlen() -> void:
	if _mesgul or GameState.changing or not _gecerli(_m):
		return
	_mesgul = true
	_pl.zone_focus = ""
	_odak("")
	_yoldas_birak()
	_hud.set_objective("")
	var kose := _hud.get_node_or_null("KoseKarti") as Control      # vakit geçerken köşede kâğıt kalmasın
	if kose:
		kose.create_tween().tween_property(kose, "modulate:a", 0.0, 0.3)
	_icerik(false)
	if is_instance_valid(_govde):
		_govde.queue_free()
		_govde = null
	var d: Dictionary = _s["durak"]
	var girdap := String(_s.get("ortu", "")) == "girdap"
	var perde := String(_s.get("ortu", "")) == "perde"
	var ek := {"tur": String(TUR.get(String(d.get("tur", "cadir")), "sis")), "donus": false, "jump": girdap, "girdap": girdap, "perde": perde}
	if d.has("yon"):
		ek["yon"] = float(d["yon"])
	ek.merge(_s.get("ek", {}), true)
	var o: Variant = null
	if _durak != null and is_instance_valid(_durak) and _durak.has_method("dinlen"):
		var m := _m
		o = await _durak.call("dinlen", _n_yolu(_s), ek)
		if _m != m or _evre != Evre.M_SERBEST or not _gecerli(m):
			return            # örtü indi (sahne değişiyor) ya da dinlenirken menüden çıkıldı
	elif perde:
		var m := _m
		await load(DURAK_YOL).perdele(_pl, _hud)
		if _m != m or _evre != Evre.M_SERBEST or not _gecerli(m):
			return
	else:
		o = load(GECIS_YOL).gec(_n_yolu(_s), ek)
	if o == null:
		# Örtü açılamadı (sahne zaten değişiyor) ya da satır perdeyle geçiyor: olağan geçiş
		_mesgul = false
		GameState.change_scene(_n_yolu(_s), girdap)


# ------------------------------------------------------------------ örtünün altı

func _ortuye_gir() -> void:
	_evre = Evre.ORTU
	_t = 0.0


func _ortu_adim() -> void:
	if GameState.changing:
		_t = 0.0
		return
	var sc := get_tree().current_scene
	# N kuruldu ama başlık kartı açmadı (tablo yanlış bölümü gösteriyor): bugünkü akış sürer
	if _t > 4.0 and sc != null and sc.is_node_ready():
		push_warning("YOL %s: başlık kartı gelmedi, yol kapandı" % _s.get("id", ""))
		_sifirla()


# ------------------------------------------------------------------ N: uyanış, son yol, varış

func _n_basla(n: Node, hud: Hud, satirlar: Array) -> bool:
	var pl := _bul(n, "player", "player") as Player
	var c: Dictionary = _s.get("cikis", {})
	var v: Dictionary = _s.get("varis", {})
	var hemen := String(v.get("kart", "varis")) == "cikis"
	if pl == null or not (hemen or c.has("yer")) or not (hemen or v.has("yer")):
		_sifirla()
		return false
	_n = n
	_m = null
	_pl = pl
	_hud = hud
	_satirlar = satirlar
	_mesgul = false
	_erken = false
	_t = 0.0
	GameState.pending_jump = {}
	hud.clear_card()
	hud.clear_transient()
	var kendi := not c.has("yer")      # kapalı yerde açılan bölüm (lağım, arşiv, otağ): oyuncuyu kendi yerine kendi koyar
	if kendi:
		_s["cikis"] = {"yer": _pl.global_position, "yon": _pl.global_rotation.y}
	else:
		_koy(c["yer"], float(c.get("yon", 0.0)))
	_bas = _pl.global_transform
	_yer_yok = true
	_durak_kur(n, Evre.N_YOLU)
	_kuruldu(n)
	if hemen:
		# Bölümün kendi yürüyüşü oynanır: kart hemen döner, bölüm oyuncuyu nereye koyarsa koysun çıkışta kalır
		if not kendi:
			_geri_al(true)
		_n_kaydi = 1.0
		_baslik_ortuden_sonra(hud, satirlar)
		_bekci = null
		_evre = Evre.YOK
		vardi.emit(n)
		return true
	_evre = Evre.N_YOLU
	_donuk = _pl.frozen
	_uyut(n)
	hud.set_fade(0.0)
	_pl.frozen = false
	if _pl.hand_style == "tolga":
		_pl.show_remote(true)
	_fare()
	_icerik(true)
	_hedef_koy()
	_bekci = Node.new()
	_bekci.name = "YolBekci"
	_bekci.add_user_signal("birak")
	hud.add_child(_bekci)
	return true


## N'nin _ready'si bitince: istenmeyen emanet silinir, oyuncu gerçek zemine oturur (tabloda y verilmemiş olabilir)
func _kuruldu(n: Node) -> void:
	await get_tree().process_frame      # is_node_ready _ready'nin içinde de true: beklenmezse bu işlev erken döner
	if ResourceLoader.has_cached(EMANET_YOL):
		load(EMANET_YOL).birak()
	if _n != n or not _gecerli(n):
		return
	var bekler := _evre == Evre.N_YOLU
	if bekler:
		n.set_process(false)
		n.set_physics_process(false)
		_ilk = _simdi()
	await get_tree().physics_frame
	await get_tree().physics_frame
	var bas_t := Time.get_ticks_msec()
	var kare0 := Engine.get_process_frames()
	while _n == n and _gecerli(n) and not _yer_oldu(n) and Time.get_ticks_msec() - bas_t < YER_BEKLE:
		if _yatay(_pl.global_position, _bas.origin) < 2.0:
			_pl.global_position = _bas.origin
			_pl.velocity = Vector3.ZERO
		await get_tree().physics_frame
	_yer_yok = false
	load("res://scripts/world/world_walk.gd").ilk_yer = Vector3.INF
	for w: Node in get_tree().get_nodes_in_group("world_walk"):      # örtü açılıyor: kalanı yürüyeni takmadan sürer
		if w.get("butce") == ORTU_MS:
			w.set("butce", load("res://scripts/world/world_walk.gd").BUDGET_MS)
	print("YOL_YER %s bekledi_ms=%d kare=%d" % [_s.get("id", ""), Time.get_ticks_msec() - bas_t, Engine.get_process_frames() - kare0])
	if _n != n or not _gecerli(n):
		return
	var c: Vector3 = _s["cikis"]["yer"]
	if _yatay(_pl.global_position, c) < 2.0:
		var y := _yere(c).y + 0.05
		if absf(y - _pl.global_position.y) > 0.3:
			_pl.global_position.y = y
			_pl.velocity = Vector3.ZERO
			_saglam = Vector3.INF
		_bas = _pl.global_transform
		if not _geri.is_empty():
			_geri["yer"].y = y
	if bekler and _evre == Evre.N_YOLU:
		var v: Dictionary = _s["varis"]
		v["yer"] = _yere(v["yer"])
		for c2: Array in _s.get("hazirla", []):      # bölümün kart sonrası dizdikleri (alay, sedye) oyuncu yoldayken de yerinde dursun
			if n.has_method(String(c2[0])):
				n.callv(String(c2[0]), c2.slice(1))
		for k: Array in _s.get("engel", []):
			var kt := Props.solid(n, k[1], k[0], Color.WHITE)
			kt.get_child(0).visible = false
			_engeller.append(kt)
		_hedef_koy()


## Çıkışın altında basılacak yer var mı. Dünyanın zemini karelere yayılarak katılaşır (WorldWalk): beklerken hızlandırılır
func _yer_oldu(n: Node) -> bool:
	var suren := false
	for w: Node in get_tree().get_nodes_in_group("world_walk"):
		if n.is_ancestor_of(w) and not bool(w.get("done")):
			w.set("butce", ORTU_MS)
			suren = true
	if not suren:
		return true
	var c: Vector3 = _s["cikis"]["yer"]
	var uzay := _pl.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(c + Vector3(0, 2.5, 0), c - Vector3(0, 14.0, 0), 1, [_pl.get_rid()])
	if not uzay.intersect_ray(q).is_empty():
		return true
	# Satırda y verilmemişse zemin 2,5 m'den yüksekte olabilir (ışın altından başlıyor, bütün dünyanın bitmesi bekleniyordu):
	# yukarıdan bakılır, yalnız dünyanın katılaşan zemini sayılır (dam, çadır, ağaç değil)
	q.from = c + Vector3(0, 60.0, 0)
	for i in 6:
		var h := uzay.intersect_ray(q)
		if h.is_empty():
			return false
		if String((h["collider"] as Node).name).begins_with("WalkSolids"):
			return true
		q.exclude = q.exclude + [h["rid"]]
	return false


## Örtü bunu bekler (ortulu_gecis._varis_adim)
static func yer_hazir() -> bool:
	return not is_instance_valid(_d) or not _d._yer_yok


func _n_adim(dt: float) -> void:
	if not is_instance_valid(_n) and not GameState.changing:
		_sifirla()
		return
	if not _gecerli(_n):
		return
	_tasi_kurtar(dt)
	if GameState.changing or not _n.is_node_ready() or _t < 0.4:
		return
	_hedef_tazele(dt)
	var v: Dictionary = _s["varis"]
	if is_instance_valid(_at) and _pl.pinned:      # görevin yerine atla girilmez: at yavaşlar, oyuncu iner, son adımları yürür
		var birak: Dictionary = v.get("in", {})      # dar iş alanı: at girişte bırakılır
		if _at.binili() and (_yatay(_pl.global_position, v["yer"]) < float(v.get("r", 3.0)) + 7.0 \
				or (not birak.is_empty() and _yatay(_pl.global_position, birak["yer"]) < float(birak.get("r", 6.0)))):
			_at.in_()
		return
	if _yatay(_pl.global_position, v["yer"]) < float(v.get("r", 3.0)) and absf(_pl.global_position.y - (v["yer"] as Vector3).y) < 3.0:
		_varis()


func _engel_kaldir() -> void:
	for k: Variant in _engeller:
		if is_instance_valid(k):
			(k as Node).queue_free()
	_engeller.clear()


func _varis() -> void:
	_engel_kaldir()
	var hud := _hud
	var n := _n
	_fark_yaz()
	_ilk = {}
	_evre = Evre.YOK
	_icerik(false)
	hud.set_objective("")
	hud.clear_transient()
	_geri_al(false)
	_pl.frozen = _donuk
	_pl.velocity = Vector3.ZERO
	_uyandir()
	GameState.yol_kaydi_sil()
	print("YOL %s vardı (%.0f sn)" % [_s.get("id", ""), _t])
	vardi.emit(n)
	_baslik(hud, _satirlar, _kayittan)
	var b := _bekci
	_bekci = null
	await get_tree().create_timer(1.5, false).timeout
	if is_instance_valid(b):
		b.queue_free()
		b.emit_signal("birak")


func _geri_al(hep: bool) -> void:
	_geri = {"yer": _pl.global_position, "yaw": _pl.global_rotation.y, "egim": _pl.camera.rotation.x, "hep": hep, "ms": Time.get_ticks_msec()}


func _geri_koy(p: Player) -> void:
	var g := _geri
	_geri = {}
	if p == null or p != _pl or not p.is_inside_tree() or Time.get_ticks_msec() - int(g["ms"]) > 20000:
		return
	var uz := _yatay(p.global_position, g["yer"])
	if uz > GERI_M and not bool(g["hep"]):
		if is_instance_valid(_hud):
			_hud.set_fade(1.0)            # uzağa kondu: bölümün kendi açılışı kısa bir göz kırpma olur
		return
	# Bölümün baktırdığı nokta (konuşacağı kişi) korunur: baş geldiği yönden oraya yumuşakça döner
	var hedef := p.camera.global_position - p.camera.global_basis.z * 4.0
	p.global_position = g["yer"]
	p.velocity = Vector3.ZERO
	var yaw: float = g["yaw"]
	var egim: float = g["egim"]
	if p.frozen and not bool(g["hep"]):
		p.rotation.y = yaw
		p.camera.rotation.x = egim
		var goz := p.global_position + Vector3(0, p.eye_height, 0)
		var yon := hedef - goz
		var y2 := yaw + wrapf(atan2(-yon.x, -yon.z) - yaw, -PI, PI)
		var e2 := clampf(atan2(yon.y, Vector2(yon.x, yon.z).length()), -1.2, 1.2)
		var tw := p.create_tween().set_parallel(true)
		tw.tween_property(p, "rotation:y", y2, 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(p.camera, "rotation:x", e2, 0.7).set_trans(Tween.TRANS_SINE)
	else:
		p.rotation.y = yaw
		p.camera.rotation.x = egim


# ------------------------------------------------------------------ canlı başlık

## Örtü hâlâ kapalıysa başlık açılınca yazar
func _baslik_ortuden_sonra(hud: Hud, satirlar: Array) -> void:
	var kay := _kayittan
	var bas := String(_s.get("yazi_bas", ""))
	if load(GECIS_YOL).suren() != null:
		await ortu_acilsin()
	else:
		await get_tree().create_timer(0.8).timeout
	if is_instance_valid(hud) and hud.is_inside_tree():
		if bas != "" and hud._hedef_ham == "":      # bölüm kendi hedefini açana dek (43o: 35 sn telsiz) ne yapacağı ekranda dursun
			hud.set_objective(_yazi(bas))
		_baslik(hud, satirlar, kay)


## Bölümün adı canlı görüntünün üstünde: üst üçte birde, arkasında yumuşak koyu bant; oyuncuyu durdurmaz, 4 sn sonra çekilir
func _baslik(hud: Hud, satirlar: Array, ozet: bool) -> void:
	var vs := hud.get_viewport().get_visible_rect().size
	var kok := Control.new()
	kok.name = "YolBaslik"
	kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0, 0.0), Color(0.03, 0.02, 0.015, 0.62), Color(0, 0, 0, 0.0)])
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	gt.width = 8
	gt.height = 128
	var bant := TextureRect.new()
	bant.texture = gt
	bant.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bant.stretch_mode = TextureRect.STRETCH_SCALE
	bant.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(bant)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	kok.add_child(v)
	for i in satirlar.size():
		var spec: Array = satirlar[i]
		var l := hud._label(BolumSirasi.fill_number(String(spec[0])), int(spec[1]), spec[2] if spec.size() > 2 else Color.WHITE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = vs.x * 0.86
		if int(spec[1]) >= 34 and hud._title_font != null:
			l.add_theme_font_override("font", hud._title_font)
		hud._outline(l, 6)
		v.add_child(l)
	# Kayıttan dönen oyuncu önceki bölümü yeni bitirmedi: karttaki kısa özet burada da durur
	var once := BolumSirasi.recap(_ad_yol(hud), "PREV") if ozet else ""
	if once != "":
		var rl := hud._label(tr("UI_RECAP_PREV_HEAD") + " " + once, 19, Color(1, 1, 1, 0.85))
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.custom_minimum_size.x = vs.x * 0.86
		hud._outline(rl, 5)
		v.add_child(rl)
	hud.add_child(kok)
	kok.modulate.a = 0.0
	await get_tree().process_frame
	if not is_instance_valid(kok) or not kok.is_inside_tree():
		return
	v.position = Vector2(vs.x * 0.07, vs.y * 0.25)      # hedef kutusunun (iki satırlık hâli 172'de biter) altında: bölüm ilk hedefini başlık dururken yazar
	bant.position = Vector2(0, v.position.y - 44.0)
	bant.size = Vector2(vs.x, v.size.y + 88.0)
	Audio.sfx("stamp", -16.0, 0.8)
	var tw := kok.create_tween()
	tw.tween_property(kok, "modulate:a", 1.0, 0.6)
	tw.tween_interval(4.0 + (2.5 if once != "" else 0.0))
	tw.tween_property(kok, "modulate:a", 0.0, 0.9)
	tw.tween_callback(kok.queue_free)


static func _ad_yol(hud: Hud) -> String:
	return hud.get_parent().scene_file_path if hud.get_parent() else ""


# ------------------------------------------------------------------ yolun içeriği

## Karşılaşmalar ve var olan yan iş noktaları yalnız yoldayken açıktır
func _icerik(on: bool) -> void:
	var ic: Array = _s.get("icerik", [])
	if is_instance_valid(_kars):
		_kars.queue_free()
	_kars = null
	if is_instance_valid(_kural):
		_kural.queue_free()
	_kural = null
	if not is_inside_tree() or not is_instance_valid(_hud):
		return
	# Aranan Tolga biten bölümün yolunda: nöbetçi görürse kovalar, yakalarsa yolun başına bırakır (sıradakinde kılık değiştirmiştir)
	if on and _evre == Evre.M_SERBEST and _s.has("yer_kurali"):
		var o: Dictionary = (_s["yer_kurali"] as Dictionary).duplicate()
		o["cadir"] = {"O": _bas.origin, "B": _bas.origin}
		_kural = load("res://scripts/acikdunya/yer_kurali.gd").kur(_m, _pl, _hud, o)
	_at_ac(on)
	_iz_ac(on)
	on = on and bool(_s.get("serbest", true))      # aranan ya da tutuklu: yolda iş ve sohbet yok
	if "yan_is" in ic:
		for y in get_tree().get_nodes_in_group("yan_is"):
			y.call("ac", on)
			if on and y.has_signal("bitti") and not y.is_connected("bitti", _kazanc):
				y.connect("bitti", _kazanc)
	if on and "karsilasma" in ic and ResourceLoader.exists("res://scripts/acikdunya/karsilasma.gd"):
		var ka: Dictionary = (_s.get("karsilasma", {}) as Dictionary).duplicate()
		var hy := (_m if _evre == Evre.M_SERBEST else _n).get_node_or_null("HalicYolu")
		if hy != null:
			ka["aday"] = Callable(hy, "olay_yerleri")
			ka["uzak"] = 120.0
		_kars = load("res://scripts/acikdunya/karsilasma.gd").kur(_hud, ka)
		_kars.call("ac", true)
		for sig: String in ["bitti", "odul"]:
			if _kars.has_signal(sig):
				_kars.connect(sig, _kazanc)


## Durağa götüren kişi: satırın "yoldas"ı {"kim": bölümdeki değişkenin adı ("day:lutfi" olur), "hiz", "yan": durakta duracağı yer (Vector2: sağ,
## geri), "bayrak": elinde taşıdığı sancağın rengi}.
## Yolu tarifin ağından alır (tezgâhları, siperleri dolanır); ağ gelmezse 5 sn sonra düz gider. Oyuncu geride kalırsa bekler
func _yoldas_kur() -> void:
	var a: Dictionary = _s.get("yoldas", {})
	if a.is_empty() or _evre != Evre.M_SERBEST or not ResourceLoader.exists(YOLDAS_YOL):
		return
	var kim: Variant = _m
	for ad in String(a.get("kim", "")).split(":"):      # "miner" ya da "day:lutfi"
		kim = (kim as Object).get(ad) if kim is Object and is_instance_valid(kim) else null
	if not (kim is Person) or not is_instance_valid(kim) or not (kim as Person).is_visible_in_tree():
		return
	if a.has("bayrak"):
		(kim as Person).equip("flag", a["bayrak"])
	if is_instance_valid(_tarif):
		_tarif.connect("yol_hazir", func(_b: float, _sn: float) -> void: _yoldas_yurut(kim, _tarif.call("yol")), CONNECT_ONE_SHOT)
	await get_tree().create_timer(5.0, false).timeout
	if is_instance_valid(kim):
		_yoldas_yurut(kim, PackedVector2Array())


func _yoldas_yurut(k: Person, iz: PackedVector2Array) -> void:
	if _evre != Evre.M_SERBEST or _mesgul or is_instance_valid(_yoldas) or not _gecerli(_m) or not is_instance_valid(k) or not k.is_inside_tree():
		return
	var a: Dictionary = _s["yoldas"]
	var d: Dictionary = _s["durak"]
	var son: Vector3 = d.get("yoldas_yer", d["yer"])
	if a.has("yan"):
		var f := Basis(Vector3.UP, float(d.get("yon", 0.0)))
		son = (d["yer"] as Vector3) + f * Vector3((a["yan"] as Vector2).x, 0, (a["yan"] as Vector2).y)
	var n: Array = []
	var alan := MapView.field(get_tree())
	if alan != null:
		for i in range(1, iz.size() - 1):
			var p := alan.to_global(Vector3(iz[i].x, 0, iz[i].y))
			# İz oyuncudan başlar: kişinin gerisinde kalan noktalar atlanır
			if n.is_empty() and _yatay(p, son) > _yatay(k.global_position, son) - 1.0:
				continue
			n.append(Vector3(p.x, k.global_position.y, p.z))
	n.append(son)
	k.look_target = null
	_yoldas = load(YOLDAS_YOL).gotur(k, _pl, n, {"hiz": float(a.get("hiz", 2.6)), "hizli": float(a.get("hizli", 4.6)), "geri": float(a.get("geri", 11.0)),
		"yakin": float(a.get("yakin", 6.0))})
	print("YOL_YOLDAS %s %d nokta" % [a["kim"], n.size()])


func _yoldas_birak() -> void:
	if is_instance_valid(_yoldas):
		_yoldas.call("dur")
	_yoldas = null


## Yolun atı açılır ya da kapanır. N'de yol örtünün altında kuruluyor: at o an yoksa _at_bak saniyede bir yeniden arar
func _at_ac(on: bool) -> void:
	if on:
		_at = null
		_at_bak()
	elif is_instance_valid(_at):
		if _at.binili():
			_at.birak()
		_at.set("kilit", true)
		_at.set("girdi", false)
		_at = null


func _at_bak() -> void:
	# Uyuyacağı çadırın önünde söylenmez: orada E uyutur, at da lazım değil
	var uyuyor: bool = _evre == Evre.M_SERBEST and _yatay(_pl.global_position, _s["durak"]["yer"]) < 30.0
	if is_instance_valid(_at) and _atli and not uyuyor and not _islik_dedi and not _pl.pinned and not _pl.frozen and _at.yer().distance_to(_pl.global_position) > ISLIK_UZAK:
		_islik_dedi = true
		_hud._toast(_yazi("UI_YOL_WHISTLE"), Hud.C_ACCENT, 6.0)
	if is_instance_valid(_at) or not "at" in (_s.get("icerik", []) as Array) or not bool(_s.get("serbest", true)):
		return
	var kok := _m if _evre == Evre.M_SERBEST else _n
	for a: Node in get_tree().get_nodes_in_group("yol_ati"):
		if is_instance_valid(kok) and kok.is_ancestor_of(a):
			_at = a
			a.set("kilit", false)
			a.set("girdi", true)
			if _atli:
				a.set("son_at", a)
			a.connect("binildi", _at_degisti)
			a.connect("inildi", _at_degisti)
			return


func _at_degisti() -> void:
	_atli = _atli or (is_instance_valid(_at) and _at.binili())
	if is_instance_valid(_tarif) and is_instance_valid(_at):
		_tarif.set("kip", "at" if _at.binili() else "yaya")
	if yolda() and _hedef_son != "" and _hud._hedef_ham == _hedef_son:
		_hedef_koy()


## Altın iz: yol ağının üstünden durağa ya da görevin yerine (mini harita, büyük harita, dönemeçte kazık)
func _iz_ac(on: bool) -> void:
	if is_instance_valid(_tarif):
		_tarif.call("dur")
		_tarif.queue_free()
	_tarif = null
	var kok := _m if _evre == Evre.M_SERBEST else _n
	if not on or not "iz" in (_s.get("icerik", []) as Array) or not is_instance_valid(kok) or not ResourceLoader.exists(TARIF_YOL):
		return
	_tarif = load(TARIF_YOL).new()
	kok.add_child(_tarif)
	_tarif.call("baslat", _hud)
	_tarif.call("taraf", String(_s.get("taraf", "osmanli")))
	if _evre == Evre.N_YOLU:
		for k: String in _s.get("kapi", []):      # N'nin kendi kurduğu geçit (18'in köprü başı): ağda kapalı durur, iz yanından dolaşıyordu
			_tarif.call("kapi", k, true)
	_tarif.call("hedef_ver", _s["durak" if _evre == Evre.M_SERBEST else "varis"]["yer"], 5.0)


# ------------------------------------------------------------------ yer

## Tipsiz: silinmiş sahne tipli parametreye giremez, her karede hata basıyordu
func _gecerli(sahne: Variant) -> bool:
	return is_instance_valid(sahne) and sahne.is_inside_tree() and is_instance_valid(_pl) and _pl.is_inside_tree() and is_instance_valid(_hud)


static func _yatay(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Verilen noktanın altındaki zemin: önce hemen altı, yoksa yukarıdan
func _yere(p: Vector3) -> Vector3:
	if not is_instance_valid(_pl) or not _pl.is_inside_tree():
		return p
	var uzay := _pl.get_world_3d().direct_space_state
	for ara: Vector2 in [Vector2(1.4, 5.0), Vector2(4.0, 14.0), Vector2(60.0, 60.0)]:
		var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, ara.x, 0), p - Vector3(0, ara.y, 0), 1, [_pl.get_rid()])
		var h := uzay.intersect_ray(q)
		if not h.is_empty():
			return h["position"]
	return p


func _koy(yer: Vector3, yaw: float) -> void:
	if is_instance_valid(_at) and _at.binili():
		_at.birak()      # yoksa at oyuncuyu geri çeker
	_pl.global_position = yer + Vector3(0, 0.05, 0)
	_pl.velocity = Vector3.ZERO
	_pl.global_rotation.y = yaw
	_pl.camera.rotation.x = 0.0
	_saglam = Vector3.INF
	_hava = 0.0


## Menüden yer değiştirme: kısa göz kırpma
func _koy_goz(yer: Vector3, yaw: float) -> void:
	if not _gecerli(_m if _evre == Evre.M_SERBEST else _n):
		return
	_hud.set_fade(1.0)
	_koy(_yere(yer), yaw)
	_hud._tw().tween_property(_hud._fade, "color:a", 0.0, 0.45)


## İki saniye yere değmeyen oyuncu (çatlağa sıkışma, harita kenarı) son sağlam bastığı yere döner
func _tasi_kurtar(dt: float) -> void:
	if _pl.is_on_floor():
		_hava = 0.0
		if not _pl.is_on_wall():
			_saglam = _pl.global_position
		return
	if _pl.frozen or _pl.pinned or _pl.floating or _pl.ladder != null or _pl.move_mode != "walk" or _pl.powers != null \
			or (_pl.traversal != null and _pl.traversal.state != ""):
		_hava = 0.0
		return
	_hava += dt
	if _hava > HAVADA and (_saglam != Vector3.INF or _evre == Evre.N_YOLU):
		var yer := _saglam if _saglam != Vector3.INF else _bas.origin      # hiç yere basmadıysa yolun başına
		_pl.global_position = yer + Vector3(0, 0.15, 0)
		_pl.velocity = Vector3.ZERO
		_hava = 0.0
		print("YOL_KURTAR %s" % yer)


## "A|B": A yazı tablosuna girene dek B yazar
func _yazi(anahtar: String) -> String:
	for a in anahtar.split("|", false):
		if tr(a) != a:
			return GameState.tr_pad(a)
	return anahtar.get_slice("|", 0)


static func _fare() -> void:
	if not GameState.autotest and GameState.shots_dir == "":
		load("res://scripts/autoload/fare.gd").kilitle()


func _exit_tree() -> void:
	if _d == self:
		_d = null
