extends Node
## AÇIK DÜNYA · ÖRTÜLÜ GEÇİŞ. Görevin kapısından sıradaki bölüme ekran KARARMADAN geçilir: oyuncu yürürken bölüm arka planda
## yüklenir (hazirla), kapıda görüşü çadır bezi, kapı kanadı, sis, pus ya da taş söve kapatır, sahne örtünün altında değişir,
## öbür yanda aynı bakışla, aynı kılıkla, aynı eşyayla açılır. GameState.change_scene'i kullanır: kayıt, anket, akış şeması
## kuralları değişmez; yükleme ekranının yerine örtü geçer (ortu_perde.gd), bölümün ilk karartmasının yerine de o durur.
##
## ARAYÜZ   const GECIS := preload("res://scripts/acikdunya/ortulu_gecis.gd")
##   GECIS.hazirla(yol, ek)     yaklaşınca (25–40 m): sahne ve kişi modelleri belleğe; vazgec(yol) uzaklaşınca
##   GECIS.gec(yol, ek) → Node  kapıda: örtü kapanır, sahne değişir, açılır. Süren geçiş varsa null
##   GECIS.cik(ek) → Node       girilen kapının önüne dönüş (donus(): nereye; bayrakta durur). Bölüm sahnesinden "sakla" ile
##                              girildiyse o bölüm uyuyorken döner; uyumuyorsa null (baştan açmak kaydı geri sarardı)
##   GECIS.suren() → Node       süren geçiş (null: yok)     GECIS.sakli_birak(): uyutulan dünyayı bellekten at
##   sinyaller: kapandi · sahne_hazir(sahne) · acildi (oyuncu görüyor) · bitti     değişken: vazgecildi (sahne değişmedi:
##     change_scene oyuncuyu yola bıraktı; örtü yerinde açıldı, sahne_hazir gelmez)
## ek: tur "cadir"|"kapi"|"sis"|"tekne"|"egil"|"duman" (ateş başı) · yon (içeri bakış, dünya yaw) · esik (kapının yeri) · nobetci (Person) ·
##   oyala "hep"|"yok"|"" (boş: yalnız yükleme sürüyorsa) · kanat + kanat_aci (açılan 3B kapı) · dosyalar (ek ön yükleme) ·
##   varis {"konum": Vector3, "yon": yaw} · sakla (dünya silinmez, uyutulur) · donus (false: dönüş yeri yazılmaz) · jump ·
##   girdap · eldeki (true) · yuru (true) · donuk (bool: sahnede kalan oyuncu açılınca donuk mu; boş: girerken nasılsa) ·
##   degistir (Callable, beklenebilir): sahneyi çağıran kendi değiştirir (aynı dünya kalır, yalnız görev düğümü değişir);
##   örtü o bitene kadar kapalı durur · oda (yol_oda.gd düğümü: örtü çadırın içine açılır, sahne orada uyurken değişir) ·
##   sure [kapanma, açılma sn] · isik_yon (Vector3: öbür yanın güneşi bu yönden gelir, gölge sıçramaz) · varis_boy (öbür yanda
##   göz bu yükseklikten doğrulur) · isik, isik_yeni (Color) · ton, doku, desenli, baslik, golge, aralik, ipucu (ortu_cizim.kur)

const CIZIM := preload("res://scripts/acikdunya/ortu_cizim.gd")
const PERDE := preload("res://scripts/acikdunya/ortu_perde.gd")
const YUKLE := preload("res://scripts/acikdunya/ortu_yukle.gd")
const OYALA := preload("res://scripts/acikdunya/ortu_oyala.gd")

signal kapandi
signal sahne_hazir(sahne: Node)
signal acildi
signal bitti

enum Evre { OYALA, KAPANIR, ORTULU, VARIS, ACILIR, BITTI, ODA, UYANIS }      # denemeler sayıyla okur: yenisi sona

## Kapanma ve açılma süresi (sn), eşikte göz ne kadar alçalır (m), baş ne kadar eğilir (derece)
const HAREKET := {
	"cadir": [1.25, 1.35, 0.16, 7.0], "kapi": [1.15, 1.15, 0.05, 0.0], "sis": [2.4, 2.6, 0.0, 0.0],
	"tekne": [2.6, 2.8, 0.0, 0.0], "egil": [1.05, 1.15, 0.50, 20.0], "duman": [1.2, 1.4, 0.0, 0.0]}
## [ses, dB, perde, gecikme sn]; oyunun var olan sesleri
const SES := {
	"cadir": {"kapan": [["cloth", -8.0, 0.82, 0.0], ["cloth", -13.0, 1.08, 0.55]], "ac": [["cloth", -8.0, 0.95, 0.0]],
		"bek": [["cloth", -24.0, 0.75], ["footstep_grass", -27.0, 0.85]]},
	"kapi": {"kapan": [["door_open", -9.0, 0.92, 0.0]], "ac": [["wood_creak", -14.0, 0.95, 0.0], ["door_open", -11.0, 1.0, 0.1]],
		"bek": [["wood_creak", -27.0, 0.8], ["footstep_soft", -26.0, 0.9]]},
	"sis": {"kapan": [], "ac": [], "bek": [["footstep_soft", -27.0, 0.9]]},
	"tekne": {"kapan": [["splash", -20.0, 0.75, 0.2], ["wood_creak", -17.0, 0.8, 0.9]], "ac": [["land_thud", -20.0, 0.8, 0.2], ["wood_creak", -16.0, 0.9, 0.5]],
		"bek": [["splash", -27.0, 0.7], ["wood_creak", -25.0, 0.75]]},
	"egil": {"kapan": [["cloth", -15.0, 0.9, 0.0]], "ac": [["cloth", -17.0, 1.0, 0.2]], "bek": [["footstep_stone", -29.0, 0.8]]},
	"duman": {"kapan": [["fire_crackle", -15.0, 0.9, 0.0]], "ac": [["cloth", -16.0, 0.95, 0.25]], "bek": [["fire_crackle", -20.0, 0.95]]}}
const OYALA_EN := 7.0            # sn: yükleme bitmese de örtü kapanır, kalanı örtünün altında beklenir
const YURU_HIZ := 1.5
const YURU_EN := 1.9             # m: kare düşse de kapıdan içeri en çok bu kadar yürünür

static var _tek: Node
static var _yuk: Node
static var _sakli := {}          # uyuyan dünya: dugum, yol, no (bayraktaki eşi), bolum, bag (kesilen çanta sinyalleri), oda, eski, kip
static var _sirada := []         # örtünün altında kurulan sahnenin istediği ön yükleme: geçiş bitince başlar

var yol := ""
var ek := {}
var tur := "cadir"
var evre := Evre.OYALA
var oran := 0.0                  # yükleme payı (perde bildirir)
var bekledi_ms := 0              # ölçüm: örtünün kapalı kaldığı süre
var nabiz_en_ms := 0             # ölçüm: kapalıyken iki çizim arasındaki en uzun süre
var cizim_n := 0
var _c: CanvasLayer
var _oy: Node
var _pl: Player
var _hud: Hud
var _yon := 0.0
var _pay := 0.0                  # bakışın kapı yönünden sapması (yatay), eğimi
var _egim := 0.0
var _ek_yaw := 0.0
var _ek_egim := 0.0
var _t := 0.0
var _p := 0.0
var _goz0 := 1.62
var _yer0 := Vector3.ZERO
var _egik := 0.0
var _eski := 0
var _kapali_t := 0
var _son_ciz := 0
var _ses_t := 2.6
var _sesler: Array = []          # bekleme sesleri bellekte tutulur: kurulumun ortasında diskten okunmasın
var _goz_bas := 1.0
var _isik0 := Color.WHITE
var _sakli_yol := false
var _oda: Node                   # çadırın içi (yol_oda.gd); yoksa örtü kapalı bekler
var _dingin := 0                 # öbür yanın art arda akıcı kareleri: ilk takılmalar örtünün altında kalır
var _tuttum: Player              # o sırada yürümesin, E'ye basmasın
var _tuttum_giris := true
var _boy1 := 0.0
var vazgecildi := false          # change_scene sahneyi değiştirmedi, örtü yerinde açıldı
var _donuk0 := false             # oyuncu geçişe girerken donuk muydu
var _bos_el := false             # eli bilerek boşaltmıştı (X): öbür yanda da boş
var _durdu := 0.0
var _basladi := false            # sahne değişimi gerçekten başladı


# ------------------------------------------------------------------ dışarıya açık

static func suren() -> Node:
	return _tek if is_instance_valid(_tek) else null


static func hazirla(p_yol: String, p_ek := {}) -> void:
	if p_yol == "" or not ResourceLoader.exists(p_yol):
		return
	if _uyuyan(p_yol) != null:
		return            # dünya zaten bellekte uyuyor
	var s := suren()
	if s != null and String(s.yol) != p_yol:
		# Yükleyici süren geçişindir. Kapı yaklaşmayı bir kez bildirir: yeni sahnenin isteği saklanır, geçiş bitince başlar
		if not int(s.evre) in [Evre.OYALA, Evre.KAPANIR, Evre.ODA]:
			_sirada = [p_yol, p_ek]
		return
	_yukleyici().iste(p_yol, p_ek.get("dosyalar", []))


static func hazir_mi(p_yol: String) -> bool:
	return is_instance_valid(_yuk) and String(_yuk.yol) == p_yol and bool(_yuk.hazir())


static func vazgec(p_yol: String) -> void:
	if not _sirada.is_empty() and String(_sirada[0]) == p_yol:
		_sirada = []
	if suren() == null and is_instance_valid(_yuk) and String(_yuk.yol) == p_yol:
		_yuk.birak()


static func gec(p_yol: String, p_ek := {}) -> Node:
	if suren() != null or GameState.changing or GameState._pt_survey_busy or p_yol == "" or not ResourceLoader.exists(p_yol):
		return null
	var g: Node = (load("res://scripts/acikdunya/ortulu_gecis.gd") as GDScript).new()
	_tek = g
	g.name = "OrtuluGecis"
	g.yol = p_yol
	g.ek = p_ek.duplicate()
	(Engine.get_main_loop() as SceneTree).root.add_child(g)
	g._basla()
	return g


## Bölümden dünyaya. ek verilenleri ezer (ör. {"tur": "sis"}); dönülecek yer yoksa null: çağıran kendi yolunu seçer
static func cik(p_ek := {}) -> Node:
	var d := donus()
	if d.is_empty():
		return null
	var o: Dictionary = d["ek"]
	o.merge(p_ek, true)
	return gec(String(d["yol"]), o)


static func donus() -> Dictionary:
	var d: Variant = GameState.flags.get("acik_donus", {})
	if not (d is Dictionary) or not (d as Dictionary).has("yol") or not ResourceLoader.exists(String(d["yol"])):
		return {}
	if _bolum_mu(String(d["yol"])) and _uyuyan(String(d["yol"])) == null:
		return {}         # bölüm baştan açılırsa GameState.snapshot kaydı onun başına sarar: çağıran kendi yolunu seçer
	var k: Array = d.get("k", [0.0, 0.0, 0.0])
	var y := float(d.get("yon", 0.0))
	return {"yol": String(d["yol"]), "ek": {"tur": String(d.get("tur", "cadir")), "yon": y, "donus": false,
		"varis": {"konum": Vector3(float(k[0]), float(k[1]), float(k[2])), "yon": y}}}


static func sakli_birak() -> void:
	var s := _sakli
	_sakli = {}
	if is_instance_valid(s.get("dugum")):
		(s["dugum"] as Node).free()
	if is_instance_valid(s.get("oda")):
		(s["oda"] as Node).queue_free()


## Uyuyan dünya (p_yol verilirse yalnız o yolunki), yoksa null. Eşi bayraklarda durur: kayıt yüklenince ya da yeni oyuna
## başlanınca bayraklar değişir, eski oyunun dünyası uyanmaz, silinir
static func _uyuyan(p_yol := "") -> Node:
	var n: Variant = _sakli.get("dugum")
	if not is_instance_valid(n):
		return null
	if str(GameState.flags.get("acik_sakli", "")) != String(_sakli["no"]):
		sakli_birak()
		return null
	return n if p_yol == "" or String(_sakli["yol"]) == p_yol else null


static func _bolum_mu(p_yol: String) -> bool:
	return p_yol.get_file().begins_with("chapter")


static func _yukleyici() -> Node:
	if not is_instance_valid(_yuk):
		_yuk = YUKLE.new()
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_yuk)
	return _yuk


# ------------------------------------------------------------------ kapıya varış

func _basla() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	tur = String(ek.get("tur", "cadir"))
	if not HAREKET.has(tur):
		tur = "cadir"
	hazirla(yol, ek)
	if ek.get("oda") is Node and is_instance_valid(ek["oda"]):
		_oda = ek["oda"]
		if _oda.get_parent():
			_oda.get_parent().remove_child(_oda)      # eski sahneyle silinmesin
		add_child(_oda)
	ek.erase("oda")
	_pl = get_tree().get_first_node_in_group("player") as Player
	_hud = get_tree().get_first_node_in_group("hud") as Hud
	if _pl:
		_yon = float(ek.get("yon", _pl.global_rotation.y))
		_goz0 = _pl.eye_height
		_donuk0 = _pl._don_istek
	_donus_yaz()
	for s: Array in SES[tur]["bek"]:
		_ses_tut(String(s[0]))
	# Çantaya, haritaya, duraklatmaya basılmasın: örtü menünün üstünde kalırdı (change_scene'den hemen önce iner)
	GameState.changing = true
	var o := String(ek.get("oyala", ""))
	if _pl and _pl.is_inside_tree() and o != "yok" and not _pl.pinned and (o == "hep" or not _hazir()):
		_oy = OYALA.new()
		add_child(_oy)
		var g: Variant = ek.get("nobetci")
		_oy.basla(_pl, "nobetci" if is_instance_valid(g) else "silkele", g if is_instance_valid(g) else null)
		return
	_kapan()


func _hazir() -> bool:
	return DisplayServer.get_name() == "headless" or not is_instance_valid(_yuk) or String(_yuk.yol) != yol or bool(_yuk.hazir())


## Bölümden çıkınca dönülecek yer: kapının önü, sırtı kapıya dönük. Bayrakta durur (kayıtla gider; sayılar JSON'a uygun)
func _donus_yaz() -> void:
	var sc := get_tree().current_scene
	if sc == null or sc.scene_file_path == "" or not bool(ek.get("donus", true)) or (_bolum_mu(sc.scene_file_path) and not bool(ek.get("sakla", false))):
		return
	var y := _yon
	var k: Vector3 = ek.get("esik", _pl.global_position if _pl else Vector3.ZERO)
	k -= Vector3(-sin(y), 0, -cos(y)) * float(ek.get("on_pay", 1.4))
	if _pl:
		k.y = _pl.global_position.y
	GameState.flags["acik_donus"] = {"yol": sc.scene_file_path, "k": [k.x, k.y, k.z], "yon": wrapf(y + PI, -PI, PI), "tur": tur}


func _kapan() -> void:
	evre = Evre.KAPANIR
	_t = 0.0
	_c = CIZIM.new()
	add_child(_c)
	_c.kur(tur, ek)
	_isik0 = ek.get("isik", ortam_isigi(get_viewport(), tur))
	_c.isik_ver(_isik0, true)
	for s: Array in SES[tur]["kapan"]:
		_ses_cal(s)
	var kn: Variant = ek.get("kanat")
	if is_instance_valid(kn) and kn is Node3D:
		var tw := (kn as Node3D).create_tween()
		tw.tween_property(kn, "rotation_degrees", (kn as Node3D).rotation_degrees + (ek.get("kanat_aci", Vector3(0, -80, 0)) as Vector3),
			_sure(0) * 0.7).set_trans(Tween.TRANS_SINE)
	if _pl and _pl.is_inside_tree() and bool(ek.get("yuru", tur != "tekne")) and not _pl.pinned:
		_yer0 = _pl.global_position
		_pl.frozen = false
		_pl.move_mode = "script"
		_pl.script_velocity = Vector3(-sin(_yon), 0, -cos(_yon)) * YURU_HIZ


func _sure(i: int) -> float:
	var s: Array = ek.get("sure", HAREKET[tur])
	return maxf(float(s[i]), 0.05)


func _process(d: float) -> void:
	match evre:
		Evre.OYALA:
			_t += d
			if _oy == null:
				return
			if _hazir() or _t > OYALA_EN:
				_oy.dur()
			if _oy.bitti:
				_kapan()
		Evre.KAPANIR:
			_t += minf(d, 0.1)
			_p = clampf(_t / _sure(0), 0.0, 1.0)
			var e := smoothstep(0.0, 1.0, _p)
			_egil(e)
			if is_instance_valid(_pl) and _pl.move_mode == "script" and _pl.is_inside_tree() and _pl.global_position.distance_to(_yer0) > YURU_EN:
				_pl.script_velocity = Vector3.ZERO
			_c.ciz(e, d)
			if _p >= 1.0:
				if _oda:
					_odaya_gir()
				else:
					_degistir()
		Evre.ORTULU:
			_ortulu_yokla(d)
		Evre.VARIS:
			_varis_adim(d)
		Evre.ACILIR:
			_acil_adim(d)
		Evre.ODA:
			_oda_adim(d)
		Evre.UYANIS:
			_uyanis_adim(d)


# ------------------------------------------------------------------ çadırın içi

## Örtü kapandı: arkasında artık çadırın içi var. Eski sahne burada daha ayakta ama çizilmez
func _odaya_gir() -> void:
	evre = Evre.ODA
	_t = 0.0
	if is_instance_valid(_pl) and _pl.is_inside_tree():
		_pl.script_velocity = Vector3.ZERO
		_pl.frozen = true
	get_tree().root.disable_3d = true
	_oda.basla()
	_c.oda_ver(_oda.doku())


func _oda_adim(d: float) -> void:
	if _t > 0.06:      # ilk karede odanın görüntüsü daha çizilmedi
		_oda.adim(d)
	_t += minf(d, 0.1)
	_c.ciz(1.0 - smoothstep(0.0, 1.0, (_t - 0.10) / 0.55), d)
	if _t > 0.7 and _oda.degissin():
		get_tree().root.disable_3d = false
		_degistir()


## Uyandı, kapıya yürüyor: kapının bezi yüzüne gelir, oda onun arkasında kalkar
func _uyanis_adim(d: float) -> void:
	_oda.adim(d)
	if not _oda.bitti():
		_c.ciz(0.0, d)
		return
	if _t == 0.0:
		_c.isik_ver(ek.get("isik_yeni", ortam_isigi(get_viewport(), tur)), true)
		Audio.sfx("cloth", -13.0, 0.9)
	_t += minf(d, 0.1)
	var k := clampf(_t / 0.42, 0.0, 1.0)
	_c.ciz(smoothstep(0.0, 1.0, k), d)
	if k >= 1.0:
		_c.oda_kaldir()
		_oda.birak()
		_oda = null
		_ac()


## Eşikten eğilerek geçilir: göz alçalır, baş öne iner (oyuncunun kendi bakışı üstüne eklenir)
func _egil(e: float) -> void:
	if not is_instance_valid(_pl) or not _pl.is_inside_tree() or _pl.pinned:
		return
	var h: Array = HAREKET[tur]
	_pl.eye_height = _goz0 - float(h[2]) * e
	var a := deg_to_rad(float(h[3])) * e
	_pl.camera.rotation.x = clampf(_pl.camera.rotation.x - (a - _egik), deg_to_rad(-85), deg_to_rad(85))
	_egik = a


# ------------------------------------------------------------------ örtünün altında sahne değişimi

func _degistir() -> void:
	evre = Evre.ORTULU
	_kapali_t = Time.get_ticks_msec()
	_son_ciz = _kapali_t
	_sirada = []
	var sc := get_tree().current_scene
	_eski = sc.get_instance_id() if sc else 0
	var jump := bool(ek.get("jump", GameState.sema_bekliyor))
	# Şemada "Çık" ya da "Ana menü" seçildiyse uyuyan dünyaya dönülmez: change_scene kaydedip çıkar
	var cikis := GameState.cikista_kaydet != ""
	var kendi: bool = ek.get("degistir") is Callable
	var uyu := _uyuyan(yol)
	_sakli_yol = uyu != null and not cikis and not kendi
	if is_instance_valid(_pl) and _pl.is_inside_tree():
		_pay = clampf(wrapf(_pl.global_rotation.y - _yon, -PI, PI), -0.7, 0.7)
		_egim = clampf(_pl.camera.rotation.x + _egik, -0.45, 0.45)
		if _pl.pinned:
			_pay = 0.0
			_egim = 0.0
		if bool(ek.get("eldeki", true)) and not _sakli_yol:
			_eldeki_tasi()
		_pl.frozen = true
		_geri_ver()
	kapandi.emit()
	GameState.changing = false
	if kendi:
		_kendin_degistir(ek["degistir"])
		return
	if _sakli_yol:
		_sakliya_don(uyu, jump)
		return
	if bool(ek.get("sakla", false)) and sc and not cikis:
		_uyut(sc)
	if GameState._perde_olur() and GameState._loader == null:
		var p := PERDE.new()
		p.gecis = self
		GameState.add_child(p)
		GameState._loader = p
	GameState.change_scene(yol, jump)
	_basladi_mi()


## Geçişin oyuncuya yaptığı geri alınır: baş eğimi, göz yüksekliği, yürütme. Sahnede kalan oyuncu (uyuyan dünya, "degistir",
## yerinde açılan örtü) öbür yanda geldiği gibi bulunur; donukluğu _serbest verir
func _geri_ver() -> void:
	_pl.camera.rotation.x = clampf(_pl.camera.rotation.x + _egik, deg_to_rad(-85), deg_to_rad(85))
	_egik = 0.0
	_pl.eye_height = _goz0
	_pl.move_mode = "walk"
	_pl.script_velocity = Vector3.ZERO
	_pl.velocity = Vector3.ZERO


## Sahneyi değiştirecek olandan ÖNCE: onun oyuncuya sonradan yazdığı (bölümün açılışı dondurur) ezilmez
func _serbest() -> void:
	if is_instance_valid(_pl):
		_pl.frozen = bool(ek.get("donuk", _donuk0))


func _basladi_mi() -> void:
	if GameState.changing and not _basladi:
		_basladi = true
		if not bool(ek.get("girdap", false)):
			GameState.pending_jump = {}


## Elde ne varsa öbür yanda da o: oyuncunun kendi seçimi gibi yazılır (Player.default_item okur). Kıyafet zaten bayrakta.
## Savaş bölümünde el boş başlar. Taşınan eşya bir geçiş (ve dönüşü) sürer, sonra bölümün kendi eşyası çıkar (Player.default_item'daki
## kural: bir kez leblebi seçen bütün oyunu elinde leblebiyle geçirmesin)
func _eldeki_tasi() -> void:
	var hedef := yol.get_file().get_basename()
	var tasindi := str(GameState.flags.get("acik_elde", ""))
	GameState.flags.erase("acik_elde")
	if _pl.hand_style != "tolga" or hedef in Items.EMPTY_HAND:
		return
	if _pl.hands_free:
		_bos_el = true
		return
	var id := _pl.held_item()
	if id == "" and _pl._remote_taken:
		id = "remote"
	if id == "":
		return            # eli oyuncu değil bölüm boş tutuyordu: öbür yanda bölümün kendi eşyası
	var sc := get_tree().current_scene
	if tasindi == "%s:%s" % [sc.scene_file_path.get_file().get_basename() if sc else "", id] and not ek.has("varis"):
		return
	GameState.flags["held_item"] = id
	GameState.flags["held_item_scene"] = hedef
	GameState.flags["acik_elde"] = "%s:%s" % [hedef, id]


## Kabuk (ortu_perde) her karede ve kurulumun içindeki her nabızda çağırır: örtü ancak böyle canlı kalır
func _bekle_adim(d: float) -> void:
	if evre != Evre.ORTULU or _c == null or not _c.visible:
		return
	var now := Time.get_ticks_msec()
	var ara := now - _son_ciz
	nabiz_en_ms = maxi(nabiz_en_ms, ara)
	if ara > 700 and OS.get_environment("YUKLEME_IZ") != "":      # ölçüm: donmayı bitiren nabzı kim attı
		print("GECISIZ %d ms " % ara, get_stack().slice(2, 9).map(func(y: Dictionary) -> String: return "%s:%d" % [String(y["source"]).get_file(), y["line"]]))
	_son_ciz = now
	cizim_n += 1
	var sn := (now - _kapali_t) / 1000.0
	if _oda:
		_oda.adim(d)
	_c.bekleme(sn)
	_c.ilerleme(0.35 * oran + 0.65 * (1.0 - exp(-sn / 5.0)), sn > 3.0, d)
	_c.ciz(0.0 if _oda else 1.0, d)
	if sn > _ses_t:
		_ses_t = sn + randf_range(2.4, 4.6)
		var b: Array = SES[tur]["bek"]
		if not b.is_empty():
			var s: Array = b[randi() % b.size()]
			Audio.sfx(String(s[0]), float(s[1]) + randf_range(-2.0, 1.0), float(s[2]) * randf_range(0.93, 1.07))


func _perdeli() -> bool:
	return GameState._loader is LoadingScreen and GameState._loader.get("gecis") == self


## Örtü kapalı, sahne değişiyor. Perdesiz değişimde (otomatik test, çekim, başsız kip) yeni sahnenin hazır olduğuna da burada
## bakılır; oyunda onu perde haber verir
func _ortulu_yokla(d: float) -> void:
	if _sakli_yol or ek.get("degistir") is Callable:
		_bekle_adim(d)
		return
	var sc := get_tree().current_scene
	var yeni := sc != null and sc.get_instance_id() != _eski
	_basladi_mi()
	if not GameState.changing and not yeni:
		_durdu_adim(d)
		return
	_durdu = 0.0
	_c.visible = true
	if _perdeli():
		return
	_bekle_adim(d)
	if yeni and sc.is_node_ready() and not GameState.changing:
		_sahne_kuruldu()


## change_scene sahneyi hemen değiştirmedi. Oyun testi anketi ya da çıkış kartı açıksa örtü onların önünden çekilir, bekler;
## kart yoksa değişmeyecek demektir (yol.gd oyuncuyu olduğu yerde serbest bıraktı): örtü yerinde açılır
func _durdu_adim(d: float) -> void:
	var kart: bool = GameState._pt_survey_busy or GameState._pt_send_open or get_tree().paused
	_c.visible = not kart
	if kart:
		var now := Time.get_ticks_msec()
		_kapali_t += now - _son_ciz
		_son_ciz = now
		_durdu = 0.0
		return
	if not _perdeli():
		_bekle_adim(d)
	_durdu += minf(d, 0.1)
	if _durdu > 0.4:
		_yerinde_ac()


func _yerinde_ac() -> void:
	vazgecildi = true
	if _perdeli():
		var p := GameState._loader
		GameState._loader = null
		if LoadingScreen.current == p:
			LoadingScreen.current = null
		p.queue_free()
	var n := _uyuyan()
	if get_tree().current_scene == null and n != null:
		_sakli_yol = true          # sahne uyutulmuştu, yenisi gelmedi: geri uyanır
		_sakliya_don(n, false)
		return
	if is_instance_valid(_pl) and _pl._don_istek:
		_serbest()
	_yalin_ac()


## Örtü, varışı uygulamadan ve sahnenin karartmasına dokunmadan açılır
func _yalin_ac() -> void:
	for a: String in ["varis", "varis_boy", "isik_yon", "isik_yeni"]:
		ek.erase(a)
	_pay = 0.0
	_egim = 0.0
	if _oda:
		_c.oda_kaldir()
		_oda.birak()
		_oda = null
	_c.ipucu_kapat()
	_ac()


## Sahneyi çağıran değiştirir: GameState.change_scene yolu izlenmez, kayıt ve akış kuralları çağırana aittir
func _kendin_degistir(is_: Callable) -> void:
	GameState.changing = true
	_serbest()
	_tut(_pl)
	var pl := _pl
	var y0 := pl.global_rotation.y if is_instance_valid(pl) and pl.is_inside_tree() else 0.0
	await get_tree().process_frame
	await is_.call()
	await get_tree().process_frame
	GameState.changing = false
	# Oyuncu yerinde kaldıysa bakışı zaten kendisinde: ikinci kez eklenmez
	if is_instance_valid(pl) and pl.is_inside_tree() and absf(wrapf(pl.global_rotation.y - y0, -PI, PI)) < 0.01:
		_pay = 0.0
		_egim = 0.0
	_sahne_kuruldu()


func _uyut(sc: Node) -> void:
	sakli_birak()
	_serbest()
	if sc.has_method("gecis_uyu"):
		sc.call("gecis_uyu")
	var no := "%d_%d" % [int(Time.get_unix_time_from_system()), randi()]
	GameState.flags["acik_sakli"] = no
	# Çanta öbür sahnede değişince uyuyan oyuncu ve HUD tepki vermesin (ağaçta değiller); uyanınca bir kez tazelenirler
	var bag: Array = []
	for c: Dictionary in GameState.bag_changed.get_connections():
		var o: Object = (c["callable"] as Callable).get_object()
		if o is Node and sc.is_ancestor_of(o):
			bag.append(c["callable"])
			GameState.bag_changed.disconnect(c["callable"])
	get_tree().current_scene = null
	sc.get_parent().remove_child(sc)
	# Bölümün bekleyen işleri ("await get_tree()…") ağaç dışında hata verip ölürdü, dönünce bölüm yürümezdi: dünya ağaçta kalır
	# ama ayrı, çizilmeyen, girdisiz bir pencerenin içinde. Kümelerinden çıkar (yeni sahne onun oyuncusunu, kişisini bulmasın), durur
	var eski: Array = []
	var kip := sc.process_mode
	var l := sc.find_children("*", "", true, false)
	l.append(sc)
	for n: Node in l:
		var g := n.get_groups().filter(func(a: StringName) -> bool: return not String(a).begins_with("_"))
		if g.is_empty() and n.process_mode == Node.PROCESS_MODE_INHERIT:
			continue
		eski.append([n, g, n.process_mode])
		for a: StringName in g:
			n.remove_from_group(a)
		n.process_mode = Node.PROCESS_MODE_INHERIT
	sc.process_mode = Node.PROCESS_MODE_DISABLED
	var oda := SubViewport.new()
	oda.name = "GecisUyuyan"
	oda.own_world_3d = true
	oda.size = Vector2i(2, 2)
	oda.render_target_update_mode = SubViewport.UPDATE_DISABLED
	oda.gui_disable_input = true
	# Kayıt yüklenir ya da yeni oyuna başlanırsa eski dünya bellekte beklemesin
	var t := Timer.new()
	t.process_mode = Node.PROCESS_MODE_ALWAYS
	t.wait_time = 2.0
	t.autostart = true
	t.timeout.connect(_uyuyan_bak)
	oda.add_child(t)
	oda.add_child(sc)
	get_tree().root.add_child(oda)
	_sakli = {"dugum": sc, "yol": sc.scene_file_path, "no": no, "bolum": GameState.current_chapter, "bag": bag, "oda": oda, "eski": eski, "kip": kip}


static func _uyuyan_bak() -> void:
	_uyuyan()


## Uyuyan dünya geri gelir: kurulum yok, yalnız bölüm boşalır. change_scene'in durum sıfırlaması burada da yapılır
func _sakliya_don(n: Node, jump: bool) -> void:
	var s := _sakli
	_sakli = {}
	GameState.flags.erase("acik_sakli")
	GameState._pt_close("done" if GameState._pt_seg.has("outcome") else "left")
	GameState.pending_jump = {}
	if GameState.sema_bekliyor:
		GameState.sema_ac(false)
		if jump:
			GameState._sonraki_yaz(yol)      # biten bölümün sonucu kayda girsin (change_scene'deki gibi)
	GameState.current_chapter = int(s["bolum"])
	GameState.changing = true
	get_tree().paused = false
	Audio.hold(false)
	Engine.time_scale = 1.0
	Audio.voice_space("outdoor")
	await get_tree().process_frame
	if get_tree().current_scene:
		get_tree().unload_current_scene()
	await get_tree().process_frame
	var oda: Node = s["oda"]
	oda.remove_child(n)
	oda.queue_free()
	for e: Array in s["eski"]:
		if is_instance_valid(e[0]):
			(e[0] as Node).process_mode = e[2]
			for a: StringName in e[1]:
				(e[0] as Node).add_to_group(a)
	n.process_mode = s["kip"]
	get_tree().root.add_child(n)
	get_tree().current_scene = n
	for c: Callable in s["bag"]:
		if c.is_valid():
			GameState.bag_changed.connect(c)
			c.call("", "", "")
	if n.has_method("gecis_uyan"):
		n.call("gecis_uyan")
	await get_tree().process_frame
	await get_tree().process_frame
	GameState.changing = false
	_sahne_kuruldu()


# ------------------------------------------------------------------ öbür yan

func _sahne_kuruldu() -> void:
	if evre != Evre.ORTULU:
		return
	evre = Evre.VARIS
	bekledi_ms = Time.get_ticks_msec() - _kapali_t
	_c.visible = true
	_t = 0.0
	_birak_yurusun()
	_pl = null
	_hud = null
	var sc := get_tree().current_scene
	if not ek.get("degistir") is Callable and (sc == null or sc.scene_file_path != yol):
		# change_scene başka sahne açtı (şemada "Ana menü"): bu geçişin varışı ona uygulanmaz, karartmasına dokunulmaz
		sahne_hazir.emit(sc)
		_yalin_ac()
		return
	var v: Dictionary = ek.get("varis", {})
	_varis_bagla()
	if not v.is_empty() and _pl:
		_pl.global_position = v.get("konum", _pl.global_position)
		_pl.velocity = Vector3.ZERO
		_pl.global_rotation.y = float(v.get("yon", _pl.global_rotation.y))
		if _sakli_yol:
			_pl.camera.rotation.x = 0.0      # uyurken kalan bakış eğimi: şimdiki geçişinki eklenecek
	_c.ipucu_kapat()
	if ek.get("isik_yon") is Vector3:
		_gunes_cevir(ek["isik_yon"])
	_tut(_pl)
	sahne_hazir.emit(get_tree().current_scene)


## Örtü kapalıyken oyuncu yürümesin, görmediği şeye E basmasın
func _tut(pl: Player) -> void:
	if GameState.autotest or DisplayServer.get_name() == "headless" or not is_instance_valid(pl) or pl.pinned or not pl.is_physics_processing():
		return
	_tuttum = pl
	_tuttum_giris = pl.is_processing_unhandled_input()
	pl.set_physics_process(false)
	pl.set_process_unhandled_input(false)


## Öbür yanın güneşi, bu yanda son görülen yönden gelir (aynı yer, aynı saat): gölgeler yerinde kalır
func _gunes_cevir(yon: Vector3) -> void:
	var sc := get_tree().current_scene
	if sc == null or yon.length() < 0.5 or absf(yon.normalized().y) > 0.98:
		return
	var en: DirectionalLight3D = null
	for l: DirectionalLight3D in sc.find_children("*", "DirectionalLight3D", true, false):
		if l.is_visible_in_tree() and not l.has_meta("sky_body_only") and l.sky_mode != DirectionalLight3D.SKY_MODE_SKY_ONLY and (en == null or l.light_energy > en.light_energy):
			en = l
	if en:
		en.global_basis = Basis.looking_at(-yon.normalized())


func _varis_bagla() -> void:
	if _pl == null:
		_pl = _bul("player") as Player
	if _hud == null:
		_hud = _bul("hud") as Hud
		if _hud and _hud._fade:
			_c.huda_tak(_hud)
			_hud._fade.visible = false


## Yeni sahnenin oyuncusu, HUD'u (eski kök ağaçta kalmışsa onunki değil)
func _bul(g: String) -> Node:
	var sc := get_tree().current_scene
	for n in get_tree().get_nodes_in_group(g):
		if not n.is_queued_for_deletion() and (sc == null or sc == n or sc.is_ancestor_of(n)):
			return n
	return null


## Bölüm karartmasını (başlık kartı, yer kurma) kaldırana kadar örtü kapalı durur; başlık örtünün üstünde yazar
func _varis_adim(d: float) -> void:
	_t += d
	_varis_bagla()
	var karanlik := false
	if _hud and is_instance_valid(_hud):
		if _hud._cover:
			_hud._cover.visible = false      # başlığın arkasındaki kapak resmi: yerinde örtü var
		if not (ek.get("varis", {}) as Dictionary).is_empty() and _t > 0.1 and _hud._fade.color.a > 0.9:
			_hud.set_fade(0.0)               # dünyaya dönüş: karartmayı kaldıracak bölüm yok
		karanlik = _hud._fade.color.a > 0.97 and _hud._fade.color.get_luminance() < 0.4
	_c.ilerleme(1.0, false, d)
	if _oda:
		_oda.adim(d)
	_c.ciz(0.0 if _oda else 1.0, d)
	# İlk karelerde gölgelendirici derlenir, dokular yüklenir: akıcı üç kare gelmeden örtü açılmaz (en çok 1,5 sn)
	_dingin = _dingin + 1 if d < 0.09 else 0
	if karanlik or (_t < 0.12 and not GameState.autotest):
		return
	if _dingin < 3 and _t < 1.5 and not GameState.autotest and DisplayServer.get_name() != "headless":
		return
	if _oda:
		evre = Evre.UYANIS
		_t = 0.0
		_oda.sabah()
		return
	_ac()


func _ac() -> void:
	evre = Evre.ACILIR
	_t = 0.0
	var yeni: Color = ek.get("isik_yeni", ortam_isigi(get_viewport(), tur))
	_c.isik_ver(yeni)
	# Göz alışması: karanlıktan aydınlığa çıkan önce kamaşır, aydınlıktan loşa giren önce az görür
	_goz_bas = clampf(pow(maxf(yeni.get_luminance(), 0.05) / maxf(_isik0.get_luminance(), 0.05), 0.4), 0.62, 1.55)
	for s: Array in SES[tur]["ac"]:
		_ses_cal(s)
	_birak_yurusun()
	if _bos_el and is_instance_valid(_pl) and _pl.is_inside_tree() and _pl.hand_style == "tolga" and not _pl.hands_free:
		if _pl._hand_shown:
			_pl.toggle_hands_free()
		else:
			_pl.hands_free = true
	if ek.has("varis_boy") and is_instance_valid(_pl) and _pl.is_inside_tree() and not _pl.pinned and absf(_pl.eye_height - Player.EYE) < 0.05:
		_boy1 = _pl.eye_height
		_pl.eye_height = float(ek["varis_boy"])
	_bakis_ver()
	acildi.emit()


func _birak_yurusun() -> void:
	if is_instance_valid(_tuttum):
		_tuttum.set_physics_process(true)
		_tuttum.set_process_unhandled_input(_tuttum_giris)
	_tuttum = null


## Aynı bakış yönü: kapıdan geçerken nereye bakıyorsa öbür yanda da kapıya göre oraya bakar
func _bakis_ver() -> void:
	if not is_instance_valid(_pl) or not _pl.is_inside_tree() or _pl.look_lock or _pl.pinned or not _pl.camera.current:
		return
	_ek_yaw = _pay
	_ek_egim = _egim * 0.6
	_pl.rotation.y += _ek_yaw
	_pl.camera.rotation.x = clampf(_pl.camera.rotation.x + _ek_egim, -1.4, 1.4)


func _acil_adim(d: float) -> void:
	if get_tree().paused:
		return
	_t += minf(d, 0.1)
	_p = clampf(_t / _sure(1), 0.0, 1.0)
	var e := smoothstep(0.0, 1.0, _p)
	_c.goz(lerpf(_goz_bas, 1.0, e))
	_c.ciz(1.0 - e, d)
	if _boy1 > 0.0 and is_instance_valid(_pl):
		_pl.eye_height = lerpf(float(ek["varis_boy"]), _boy1, smoothstep(0.15, 1.0, _p))
	# Bölüm oyuncuyu bir yere baktırıp donduruyorsa (açılış konuşması) taşınan bakış yumuşakça onunkine döner
	if is_instance_valid(_pl) and _pl.frozen and _pl.camera.current and (_ek_yaw != 0.0 or _ek_egim != 0.0):
		var k := clampf(d * 3.2, 0.0, 1.0)
		_pl.rotation.y -= _ek_yaw * k
		_pl.camera.rotation.x -= _ek_egim * k
		_ek_yaw *= 1.0 - k
		_ek_egim *= 1.0 - k
	if _p >= 1.0 or (_p > 0.35 and is_instance_valid(_hud) and _hud._fade.color.a > 0.97):
		_bitir()


func _bitir() -> void:
	evre = Evre.BITTI
	_birak_yurusun()
	if _boy1 > 0.0 and is_instance_valid(_pl):
		_pl.eye_height = _boy1
	if is_instance_valid(_hud) and _hud._fade:
		_hud._fade.visible = true
	if _c:
		_c.temizle()
	if is_instance_valid(_yuk) and String(_yuk.yol) == yol and not vazgecildi:
		_yuk.birak()
	_tek = null
	if not _sirada.is_empty():
		var s := _sirada
		_sirada = []
		hazirla(String(s[0]), s[1])
	print("GECIS %s tur=%s kapali_ms=%d en_uzun_ara_ms=%d cizim=%d" % [yol.get_file().get_basename(), tur, bekledi_ms, nabiz_en_ms, cizim_n])
	bitti.emit()
	queue_free()


func _exit_tree() -> void:
	if _tek == self:
		_tek = null
	_birak_yurusun()
	if evre == Evre.ODA:
		get_tree().root.disable_3d = false


# ------------------------------------------------------------------ ışık ve ses

## Örtünün arkasındaki ışık: gökyüzünden gündüz payı (Flame.update_day). Kapalı yer ve gece: ateş, kandil ışığı
static func ortam_isigi(vp: Viewport, p_tur := "cadir") -> Color:
	Flame.update_day(vp)
	var g: float = Flame._day
	if p_tur in ["sis", "tekne", "duman"]:
		return Color(0.22, 0.26, 0.36).lerp(Color(0.95, 1.05, 1.15), g)
	return Color(0.64, 0.37, 0.17).lerp(Color(1.25, 1.12, 0.92), g)


func _ses_tut(ad: String) -> void:
	for y in ["%s.ogg" % ad, "%s_1.ogg" % ad, "%s_2.ogg" % ad, "%s_3.ogg" % ad, "%s_4.ogg" % ad]:
		if ResourceLoader.exists(Audio.SFX_DIR + y):
			_sesler.append(Audio._load(Audio.SFX_DIR + y, false))


func _ses_cal(s: Array) -> void:
	if float(s[3]) <= 0.0:
		Audio.sfx(String(s[0]), float(s[1]), float(s[2]))
		return
	get_tree().create_timer(float(s[3])).timeout.connect(Audio.sfx.bind(String(s[0]), float(s[1]), float(s[2])))
