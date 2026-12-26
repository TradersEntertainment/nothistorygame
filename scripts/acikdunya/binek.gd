extends CharacterBody3D
## AÇIK DÜNYA yapı taşı "at": Tolga'nın bindiği at (birinci şahıs). Kimse çağırmadıkça oyunu etkilemez.
##   const Binek := preload("res://scripts/acikdunya/binek.gd")
##   var at = Binek.kur(dunya, player, Vector3(x, y, z), yon, {"don": Color("8a5a38"), "ortu": Color("7a2c26")})
## E: bin / in (hızlıyken önce durur) · W/S: git, yavaşla, geri · A/D: dön · Shift: dörtnal · Boşluk: atla ·
## yaya ve elde iş yokken E'yi basılı tut: ıslık, at gelir. Kolda aynı işler aynı düğmelerde (bütün girdi eylem adıyla).
## İşlevler: bin(), in_(), cagir(), git(yer), bagla(yer), coz(), hiz(), nefes(), yuruyus(), binili(), durum(), durum_yukle(d),
##   birak(), static baglama_yeri(ata, yer, yon, opt), static yakin_bag(agac, p, r)
## Sinyaller: binildi, inildi, geldi, gelemedi, baglandi(yer), yuruyus_degisti(ad), atladi, durdu(neden)
## Ayar: opt/alan en_hizli (hız tavanı), kilit (binilmez), girdi (false: tuşlar okunmaz), zemin_sor(p) -> "stone"|"grass"|
##   "wood"|"soft"|"water", su_sor(p) -> bool, yasak_sor(p) -> bool (atın girmeyeceği yer: kapı, saray avlusu)

const Govde := preload("res://scripts/acikdunya/binek_govde.gd")
const His := preload("res://scripts/player/hareket_his.gd")
const Mutfak := preload("res://scripts/level/mutfak.gd")

signal binildi
signal inildi
signal geldi
signal gelemedi
signal baglandi(yer: Node3D)
signal yuruyus_degisti(ad: String)
signal atladi
signal durdu(neden: String)      # "su" | "ucurum" | "yokus" | "duvar" | "yasak"

enum { DUR, BINIYOR, BINILI, INIYOR, GELIYOR, GIDIYOR }

# Hızlar (m/sn): atın doğal yürüyüşleri. Yürüyüş 6 km/s, tırıs 14, dörtnal 31
const ADIM := 1.7
const TIRIS := 3.9
const DORTNAL := 8.6
const GERI := 0.8
const TIRIS_BEKLE := 1.2         # W bu kadar basılı kalınca adımdan tırısa geçer (sn)
const IVME_ADIM := 1.7
const IVME := 2.5
const GEVSEK := 2.0              # tuş bırakılınca yavaşlama (m/sn²)
const FREN := 5.0
const DONUS := 1.25              # en hızlı dönüş (rad/sn); hızla azalır: v × dönüş ≤ YANAL
const YANAL := 6.5               # yanal ivme (m/sn²): dörtnalda dönüş yarıçapı ~11 m, tırısta ~3 m
const NEFES_BITER := 22.0        # aralıksız dörtnal (sn)
const YOKUS_DIK := 0.78          # bundan dik yokuşa çıkmaz (~38°)
const BURUN := 1.55              # gövde ortasından burna (m)
const ENGEL_ALT := 0.45          # bundan alçağın üstünden yürür
const ENGEL_UST := 1.05          # en çok bu kadar yüksekten atlar
const YERCEKIMI := 9.8
const SES_DIZIN := "res://assets/audio/sfx/"

var oyuncu: Player
var at: Horse
var en_hizli := DORTNAL
var kilit := false
var girdi := true
var zemin_sor := Callable()
var su_sor := Callable()
var yasak_sor := Callable()

var _hal := DUR
var _gov                          # binek_govde.gd
var _opt := {}
var _id := ""
var _kati: StaticBody3D
var _alan: StaticBody3D
var _sagri: CollisionShape3D
var v := 0.0                      # ileri hız (geri eksi)
var _yaw := 0.0
var _donus := 0.0
var _y := 0.0
var _hy := 0.0                    # ayağının altındaki zemin
var _egim := 0.0                  # yokuş yukarı artı (yükseklik / yol)
var _on_y := NAN
var _nefes := 1.0
var _yorgun := false
var _ileri_t := 0.0
var _geri_t := 0.0
var _hava := false
var _vy := 0.0
var _hava_t := 0.0
var _zip_t := 0.0
var _bosluk_t := 0.0
var _saglam := Vector3.INF
var _saglam_t := 0.0
var _zaman := 0.0
var _kare := 0
# ara değerleme (fizik 60 Hz, ekran daha hızlı olabilir)
var _p0 := Vector3.ZERO
var _p1 := Vector3.ZERO
var _a0 := 0.0
var _a1 := 0.0
var _tas0 := 0.0                  # bakışa taşınan dönüş (birikimli)
var _tas1 := 0.0
var _tas_yazilan := 0.0
# engel
var _engel_m := INF               # atın ortasından duracağı engele yol (m)
var _engel_ad := ""
var _alcak_m := INF               # atlanabilir alçak engel
var _dur_ad := ""
var _rahatsiz := 0.0
# insanlar
var _liste: Array = []
var _sira := 0
var _liste_t := 0.0
var _yakin: Array = []
var _cekilen := {}
var _sag_t := 0.0
var _kis_sinir := INF
var _nida_t := -99.0
# görünüş
var _evre := 0.0
var _vurus := 0
var _yuruyus := "dur"
var _goz_s := Vector3.INF
var _bob := Vector3.ZERO          # x: burun açısı, y: yükseklik, z: yana yatış
var _bas_dik := 0.0
var _dalis := 0.0                 # inişte / ani duruşta kameranın öne dalması
var _dalis_v := 0.0
var _egil := 0.0
var _ses: Array = []
# binme / inme
var _t := 0.0
var _sure := 1.0
var _yan := 1.0
var _bas_yer := Vector3.ZERO
var _bas_goz := 1.62
var _bas_yon := 0.0
var _in_yer := Vector3.ZERO
var _tokez := false
var _tokez_oldu := false
var _in_istek := false
var _son_oyuncu := Vector3.INF
var _istem := false
# kendi başına yürüme
var _hedef := Vector3.INF
var _hedef_yon := NAN
var _bag: Node3D
var _yol_yon := 0.0
var _yol_t := 0.0
var _takil_t := 0.0
var _takil_p := Vector3.ZERO
var _isinlandi := 0

static var son_at                 # Tolga'nın son bindiği at: ıslığa o gelir
## Acemilik: at üstünde geçen yol (m). 0'da Tolga çok zıplar, ~450 m sonra alışır. Oturum boyunca kalır (durum() ile saklanır)
static var usta_yol := 0.0
static var _ay_dedi := {}         # "tiris", "atla", "fren": her biri bir kez


# ================================================================ kurulum

static func kur(ata: Node3D, p_oyuncu: Player, yer: Vector3, yon := 0.0, opt := {}) -> Node3D:
	var b = (load("res://scripts/acikdunya/binek.gd") as GDScript).new()
	b.oyuncu = p_oyuncu
	b._opt = opt
	b.name = str(opt.get("ad", "Binek"))
	b.at = Horse.new(opt.get("don", Color("8a5a38")), opt.get("ortu", Color("7a2c26")), str(opt.get("tur", "at")))
	# At kökün kardeşi: AyakHayvan zemin ışınlarını kendi yerel konumu değişince atar
	ata.add_child(b.at)
	ata.add_child(b)
	b._yerles(yer, yon)
	return b


func _ready() -> void:
	motion_mode = CharacterBody3D.MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = 1
	process_priority = -5             # oyuncudan önce: bakış ve kamera aynı karede tutsun
	process_physics_priority = -5
	add_to_group("binek")
	en_hizli = float(_opt.get("en_hizli", DORTNAL))
	_id = "binek:%d" % get_instance_id()
	# Gövde üç parça, hepsi ENGEL_ALT'ın üstünde (basamak ve taş altından geçer); yükseklik ışınla
	_kapsul(0.33, 1.25, Vector3(0, ENGEL_ALT + 0.625, 0.68))
	_sagri = _kapsul(0.33, 1.25, Vector3(0, ENGEL_ALT + 0.625, -0.55))
	var bas := CollisionShape3D.new()
	var kure := SphereShape3D.new()
	kure.radius = 0.2
	bas.shape = kure
	bas.position = Vector3(0, 1.6, 1.25)
	add_child(bas)
	if oyuncu != null:
		add_collision_exception_with(oyuncu)
		oyuncu.interacted.connect(_etkilesim)
		oyuncu.focus_changed.connect(_bakis)
	_kati = StaticBody3D.new()
	_kati.name = "AtGovde"
	var cs := CollisionShape3D.new()
	var kutu := BoxShape3D.new()
	kutu.size = Vector3(0.66, 1.0, 2.2)
	cs.shape = kutu
	cs.position = Vector3(0, 1.17, 0.0)
	_kati.add_child(cs)
	at.add_child(_kati)
	_alan = Props.interactable(at, _id, Vector3(1.0, 1.5, 2.5), Vector3(0, 1.25, 0.1))
	_gov = Govde.new()
	at.add_child(_gov)
	_gov.kur(at, oyuncu)
	for i in 3:
		var s := AudioStreamPlayer3D.new()
		s.bus = "SFX"
		s.unit_size = 5.0
		s.max_distance = 45.0
		at.add_child(s)
		_ses.append(s)
	set_physics_process(false)


func _kapsul(r: float, h: float, p: Vector3) -> CollisionShape3D:
	var c := CollisionShape3D.new()
	var k := CapsuleShape3D.new()
	k.radius = r
	k.height = h
	c.shape = k
	c.position = p
	add_child(c)
	return c


func _yerles(yer: Vector3, yon: float) -> void:
	global_position = yer
	_yaw = yon
	rotation = Vector3(0, yon, 0)
	var y := Unclip.floor_y(at, yer, 1.0, 3.0)
	_y = yer.y if is_nan(y) else y
	_hy = _y
	global_position.y = _y
	_p0 = global_position
	_p1 = _p0
	_a0 = yon
	_a1 = yon
	_saglam = _p1
	_zk = 0
	v = 0.0
	at.global_position = _p1
	at.rotation = Vector3(0, yon, 0)
	at.reset_physics_interpolation()


func _exit_tree() -> void:
	if _hal in [BINIYOR, BINILI, INIYOR]:
		_oyuncu_birak()
	if son_at == self:
		son_at = null
	if is_instance_valid(at) and not at.is_queued_for_deletion():
		at.queue_free()


# ================================================================ dışarıya açık

func binili() -> bool:
	return _hal == BINILI

func hiz() -> float:
	return v

func nefes() -> float:
	return _nefes

## "dur" | "adim" | "tiris" | "dortnal" | "geri"
func yuruyus() -> String:
	return _yuruyus

func yon() -> float:
	return _yaw

func yer() -> Vector3:
	return _p1

func bagli() -> Node3D:
	return _bag if is_instance_valid(_bag) and _hal == DUR else null


## Kayıt için; durum_yukle ile geri kurulur (bağlama yeri en yakın direkten bulunur)
func durum() -> Dictionary:
	return {"yer": _p1, "yon": _yaw, "bagli": bagli() != null, "nefes": _nefes, "usta": usta_yol, "son": son_at == self}


func durum_yukle(d: Dictionary) -> void:
	if _hal != DUR:
		birak()
	_yerles(d.get("yer", _p1), float(d.get("yon", _yaw)))
	_nefes = float(d.get("nefes", 1.0))
	usta_yol = maxf(usta_yol, float(d.get("usta", 0.0)))
	if bool(d.get("son", false)):
		son_at = self
	coz()
	if bool(d.get("bagli", false)):
		var b := yakin_bag(get_tree(), _p1, 4.0)
		if b != null:
			bagla(b)


## Tolga binmeye başlar. hemen: canlandırmasız (yükleme, deneme)
func bin(hemen := false) -> bool:
	if _hal != DUR or kilit or oyuncu == null or oyuncu.is_down or oyuncu.frozen or oyuncu.pinned:
		return false
	for b: Node in get_tree().get_nodes_in_group("binek"):
		if b != self and b._hal in [BINIYOR, BINILI, INIYOR]:
			return false
	coz()
	_gov.tazele()
	son_at = self
	_hal = BINIYOR
	_t = 0.0
	if at._hm != null:
		at._hm.otla = 0.0
	_tokez = usta_yol < 1.0 and not _tokez_oldu and not hemen
	_sure = 0.05 if hemen or oyuncu._instant() else (2.7 if _tokez else 1.05)
	var ic := at.to_local(oyuncu.global_position)
	_yan = 1.0 if ic.x >= 0.0 else -1.0
	_bas_yer = oyuncu.global_position
	_bas_goz = oyuncu.eye_height
	_bas_yon = oyuncu.rotation.y
	oyuncu.pinned = true
	oyuncu.odak_kapali = true
	oyuncu.velocity = Vector3.ZERO
	oyuncu.tuck_hand(true)
	_ac(true)
	_golge(false)
	_istem_yaz(false)
	Audio.sfx("cloth", -12.0, 0.9)
	return true


## İner; hızlıysa önce at durur. zorla: yer aranmaz, olduğu yerde iner
func in_(zorla := false) -> bool:
	if _hal != BINILI:
		return false
	if not zorla and (absf(v) > 0.6 or _hava):
		_in_istek = true
		return true
	_in_istek = false
	var y := _inis_yeri()
	if y == Vector3.INF:
		if not zorla:
			return false
		y = _p1
	_in_yer = y
	_bas_yer = oyuncu.global_position
	_bas_goz = oyuncu.eye_height
	_hal = INIYOR
	_t = 0.0
	_sure = 0.05 if oyuncu._instant() else 0.8
	v = 0.0
	_gov.binili(false)
	_istem_yaz(false)
	Audio.sfx("cloth", -12.0, 1.0)
	return true


## Sahne Tolga'yı başka yere alacaksa: bir anda bırakır (canlandırma ve yer arama yok)
func birak() -> void:
	if _hal in [BINIYOR, BINILI, INIYOR]:
		_oyuncu_birak()
	_dur_kal()


## Islık: at Tolga'nın yanına gelir. Uzaktaysa ya da yolu kapalıysa görmediği bir yerden çıkar
func cagir(islik := true) -> bool:
	if oyuncu == null or _hal != DUR or kilit:
		return false
	if islik:
		Audio.sfx("whistle", -9.0, 1.0)
	coz()                          # Tolga'nın düğümü: at başını bir çekince çözülür
	_hal = GELIYOR
	_isinlandi = 0
	_takil_t = 0.0
	_takil_p = _p1
	_hedef = Vector3.INF
	_ac(true)
	if at._hm != null:
		at._hm.otla = 0.0
	if _p1.distance_to(oyuncu.global_position) > 70.0:
		_yakina_getir()
	return true


## At kendi başına bir yere yürür (binici yokken)
func git(p: Vector3, yon_ := NAN) -> bool:
	if _hal != DUR:
		return false
	_hedef = p
	_hedef_yon = yon_
	_hal = GIDIYOR
	_takil_t = 0.0
	_takil_p = _p1
	_isinlandi = 0
	_ac(true)
	if at._hm != null:
		at._hm.otla = 0.0
	return true


## At bağlama yerine yürür, orada bağlı durur
func bagla(b: Node3D) -> bool:
	if b == null or _hal != DUR:
		return false
	_bag = b
	var yer_: Vector3 = b.global_transform * (b.get_meta("bag_yer", Vector3(0, 0, -1.9)) as Vector3)
	var yn: float = b.global_rotation.y + float(b.get_meta("bag_yon", 0.0))
	if _p1.distance_to(yer_) < 0.5 and absf(wrapf(_yaw - yn, -PI, PI)) < 0.35:
		_baglandi()
		return true
	return git(yer_, yn)


func coz() -> void:
	_bag = null
	_gov.bagla(Vector3.INF)


## Yakındaki bağlama yeri (baglama_yeri ile kurulan ya da "at_baglama" grubundaki düğüm)
static func yakin_bag(agac: SceneTree, p: Vector3, r := 4.0) -> Node3D:
	var en: Node3D = null
	for n: Node in agac.get_nodes_in_group("at_baglama"):
		var d := (n as Node3D).global_position.distance_to(p)
		if d < r:
			r = d
			en = n
	return en


## Bağlama yeri: halkalı kazık (oyunun ordugâh modeli; yoksa yuvarlak ağaç kazık), istenirse yalak ve ot. At kazığın
## yerel −Z yanında, yüzü kazığa dönük durur. opt: yalak (bool), tas (bool), ot (bool)
static func baglama_yeri(ata: Node3D, p: Vector3, yon_ := 0.0, opt := {}) -> Node3D:
	var k := Node3D.new()
	k.name = "AtBaglama"
	k.position = p
	k.rotation.y = yon_
	ata.add_child(k)
	k.add_to_group("at_baglama")
	var ust := 1.12
	var m: Node3D = null
	if GModel.acik() and GModel.var_mi("ordugah_at_kazigi2"):
		m = GModel.koy(k, "ordugah_at_kazigi2", Vector3.ZERO, 90.0, GModel.gercek_hedef("ordugah_at_kazigi2", {"kat": "ahsap"}))
	if m == null:
		Mutfak.direkler(k, [[Vector3(0, -0.1, 0), Vector3(0.02, 1.3, 0.01), 0.06]], Color("5a3a22"), 7)
	_kati_kutu(k, Vector3(0.16, 1.3, 0.16), Vector3(0, 0.65, 0))
	if bool(opt.get("yalak", true)):
		Mutfak.yalak(k, Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.55)), bool(opt.get("tas", false)), Vector3(1.5, 0.42, 0.5))
		_kati_kutu(k, Vector3(1.5, 0.45, 0.55), Vector3(0, 0.22, 0.55))
	if bool(opt.get("ot", true)) and GModel.acik() and GModel.var_mi("saman_yigini2"):
		GModel.koy(k, "saman_yigini2", Vector3(1.25, 0, 0.35), 30.0, {"ayak": Vector2(0.9, 0.8), "boy": 0.35, "kat": "saman"})
	k.set_meta("halka", Vector3(0, ust, -0.07))
	k.set_meta("bag_yer", Vector3(0, 0, -1.95))
	k.set_meta("bag_yon", 0.0)
	return k


## Görünmez çarpışma (kazığın ve yalağın katılığı)
static func _kati_kutu(ata: Node3D, boy: Vector3, p: Vector3) -> void:
	var b := StaticBody3D.new()
	var c := CollisionShape3D.new()
	var k := BoxShape3D.new()
	k.size = boy
	c.shape = k
	b.position = p
	b.add_child(c)
	ata.add_child(b)


# ================================================================ girdi

func _unhandled_input(e: InputEvent) -> void:
	if oyuncu == null or e.is_echo() or not girdi or not (e.is_action_pressed("interact") or (_hal == DUR and _e_tusu(e))):
		return
	if _hal == BINILI:
		if oyuncu.focus_id == "" and not oyuncu.frozen and not _konusuyor():
			in_()
			get_viewport().set_input_as_handled()
	elif _hal == DUR and son_at == self and oyuncu.focus_id == "" and not oyuncu.frozen and not oyuncu.pinned and not oyuncu.is_down:
		# ıslık: E basılı tutulur. Yoklama yok, yarım saniye sonra bir kez bakılır
		if _p1.distance_to(oyuncu.global_position) > 5.0:      # biri konuşurken de: basılı tutmak sözü geçme değildir
			get_tree().create_timer(0.55).timeout.connect(func() -> void:
				if _hal == DUR and _e_basili() and oyuncu.focus_id == "" and not oyuncu.frozen and not oyuncu.pinned:
					cagir())


## Yoldan geçen biri konuşurken E sözü geçer, `interact` tuştan alınır (tus_sahibi.gd); basılı tutmak yine ıslıktır: tuşun kendisi okunur
func _e_tusu(e: InputEvent) -> bool:
	if not e.is_pressed():
		return false
	for a: InputEvent in InputMap.action_get_events("interact"):
		if a is InputEventKey and e is InputEventKey and (a as InputEventKey).physical_keycode == (e as InputEventKey).physical_keycode:
			return true
		if a is InputEventJoypadButton and e is InputEventJoypadButton and (a as InputEventJoypadButton).button_index == (e as InputEventJoypadButton).button_index:
			return true
	return false


func _e_basili() -> bool:
	if Input.is_action_pressed("interact"):
		return true
	for a: InputEvent in InputMap.action_get_events("interact"):
		if a is InputEventKey and Input.is_physical_key_pressed((a as InputEventKey).physical_keycode):
			return true
		if a is InputEventJoypadButton:
			for k in Input.get_connected_joypads():
				if Input.is_joy_button_pressed(k, (a as InputEventJoypadButton).button_index):
					return true
	return false


func _etkilesim(id: String) -> void:
	if id == _id:
		bin()


func _bakis(id: String) -> void:
	if id == _id and not kilit and _hal == DUR:
		_istem_yaz.call_deferred(true, "UI_YOL_MOUNT", "[E] ▲")      # bölümün kendi istemi önce yazılır, bizimki üstüne
	elif _istem:
		_istem_yaz(false)


func _hud() -> Hud:
	return get_tree().get_first_node_in_group("hud") as Hud if is_inside_tree() else null


func _konusuyor() -> bool:
	var h := _hud()
	return h != null and h.is_talking()


## Yazı strings.csv'ye girince kendiliğinden o çıkar; yoksa tuş ve ok simgesi
func _istem_yaz(ac: bool, anahtar := "", yedek := "") -> void:
	var h := _hud()
	if h == null or (not ac and not _istem):
		return
	_istem = ac
	if not ac:
		h.set_prompt("")
		return
	var m := tr(anahtar)
	h.set_prompt(yedek if m == anahtar else m)


# ================================================================ hâl

func _ac(b: bool) -> void:
	set_physics_process(b)
	_kati.collision_layer = 0 if b else 1
	_alan.collision_layer = 0 if b else 2


func _dur_kal() -> void:
	_hal = DUR
	v = 0.0
	_donus = 0.0
	_p0 = _p1
	_a0 = _a1
	_engel_m = INF
	_kis_sinir = INF
	_ac(false)
	at.speed = 0.0
	at.global_position = _p1
	at.rotation = Vector3(0, _yaw, 0)
	_yuruyus_yaz("dur")
	if at._hm != null:
		at._hm.bas_yaw = 0.0
		at._hm.bas_kalk = 0.0
	_otla_kur()


## Duran at bir süre sonra otlar (çim/toprakta) ya da yalağa eğilir
func _otla_kur() -> void:
	if at._hm == null or not is_inside_tree():
		return
	get_tree().create_timer(6.0).timeout.connect(func() -> void:
		if is_instance_valid(at) and _hal == DUR and at._hm != null and _bag == null and _yuzey(_p1) in ["grass", "soft"]:
			at._hm.otla = 1.0)


func _golge(b: bool) -> void:
	# Ayakta duran gölge gövdesi atın içinde kalmasın: binici kendi gölgesini atar
	var g := oyuncu.get_node_or_null("ShadowBody")
	if g != null:
		g.set_process(b)
		if not b:
			(g as Node3D).visible = false


func _oyuncu_birak() -> void:
	if not is_instance_valid(oyuncu):
		return
	oyuncu.pinned = false
	oyuncu.odak_kapali = false
	oyuncu.velocity = Vector3.ZERO
	oyuncu.eye_height = oyuncu.eye_rest
	oyuncu.camera.rotation.z = 0.0
	oyuncu.tuck_hand(false)
	_golge(true)
	_gov.binili(false)
	_goz_s = Vector3.INF
	_in_istek = false
	_dalis = 0.0
	_istem_yaz(false)


func _physics_process(d: float) -> void:
	_zaman += d
	_p0 = _p1
	_a0 = _a1
	_tas0 = _tas1
	match _hal:
		BINIYOR:
			_binis(d)
		INIYOR:
			_inis(d)
		BINILI:
			if not is_instance_valid(oyuncu) or not oyuncu.pinned or oyuncu.is_down \
					or (_son_oyuncu != Vector3.INF and oyuncu.global_position.distance_to(_son_oyuncu) > 1.0):
				# Sahne oyuncuyu başka yere aldı (ışınlama, yaralanma): at olduğu yerde kalır
				birak()
				return
			var g := Vector2.ZERO
			var kos := false
			var zip := false
			if girdi and not oyuncu.frozen:
				g = Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_forward", "move_back"))      # get_vector değil: W+A birlikte ikisini de 0,7'ye bölüyor
				kos = Input.is_action_pressed("sprint")
				zip = Input.is_action_just_pressed("jump")
			if _in_istek:
				if g.y < -0.3 and absf(v) < 0.6:
					_in_istek = false
				g = Vector2(g.x, 1.0) if v > 0.4 else Vector2.ZERO
			_dongu(d, -g.y, -g.x, kos, zip, true)
			usta_yol += absf(v) * d
			_oyuncuyu_tasi(d)
			if _in_istek and absf(v) < 0.4 and not _hava:
				in_()
		GELIYOR, GIDIYOR:
			_kendi(d)
	_a1 = _yaw


func _process(d: float) -> void:
	if _hal == DUR:
		# Bağlıyken ipin ucu atın başını izler (yalnız yakından bakılırken)
		var c := get_viewport().get_camera_3d() if _bag != null else null
		if c != null and c.global_position.distance_squared_to(_p1) < 100.0:
			_gov.yenile(d)
		return
	var f := Engine.get_physics_interpolation_fraction()
	at.global_position = _p0.lerp(_p1, f)
	at.rotation = Vector3(_bob.x, lerp_angle(_a0, _a1, f), _bob.z)
	if _hal == BINILI:
		var tas := lerpf(_tas0, _tas1, f)
		oyuncu.rotation.y += tas - _tas_yazilan
		_tas_yazilan = tas
	_gov.yenile(d, clampf(-_ivme_s / 4.0, 0.0, 1.0), 1.0 if _hava else clampf((v - 5.0) / 3.0, 0.0, 1.0), clampf(_donus, -1.0, 1.0))


# ================================================================ binme ve inme

func _binis(d: float) -> void:
	_t += d
	var s := clampf(_t / _sure, 0.0, 1.0)
	var k := smoothstep(0.0, 1.0, s)
	if _tokez:
		# İlk deneme: yarı yolda tutunamaz, kayıp ayağının üstüne düşer; ikincide biner
		if s < 0.30:
			k = smoothstep(0.0, 0.30, s) * 0.62
		elif s < 0.40:
			k = 0.62 + sin((s - 0.30) * 90.0) * 0.012
		elif s < 0.50:
			k = lerpf(0.62, 0.02, pow((s - 0.40) / 0.10, 2.0))
		elif s < 0.62:
			if not _tokez_oldu:
				_tokez_oldu = true
				Audio.sfx("land_thud", -12.0, 1.1)
				oyuncu.shake(0.5)
				_ay("ay")
			k = 0.02
		else:
			k = smoothstep(0.62, 1.0, s)
	var goz := _goz_dunya()
	var yanda: Vector3 = _p1 + _sag() * (-_yan * 0.78) + _on() * _gov.goz.z
	var bas := clampf(_t / 0.35, 0.0, 1.0)
	var yer_ := _bas_yer.lerp(yanda, smoothstep(0.0, 1.0, bas))
	var ic := smoothstep(0.45, 1.0, k)
	yer_ = yer_.lerp(Vector3(goz.x, _y, goz.z), ic)
	yer_.y = lerpf(_bas_yer.y, _y, bas)
	oyuncu.global_position = yer_
	oyuncu.eye_height = lerpf(_bas_goz, goz.y - _y, smoothstep(0.0, 0.85, k)) + sin(k * PI) * 0.05
	var fark := wrapf(_yaw + PI - _bas_yon, -PI, PI)
	oyuncu.rotation.y = _bas_yon + fark * smoothstep(0.1, 0.9, k if not _tokez or s > 0.6 else k * 0.4)
	if k > 0.8:
		_gov.eller(true)
	if s >= 1.0:
		_hal = BINILI
		_gov.binili(true)
		_goz_s = Vector3.INF
		_in_istek = false
		_tas_yazilan = _tas1
		_son_oyuncu = oyuncu.global_position
		_oyuncuyu_tasi(d)
		_ivme_s = 0.0
		Audio.sfx("cloth", -14.0, 0.75)
		binildi.emit()


func _inis(d: float) -> void:
	_t += d
	var s := smoothstep(0.0, 1.0, clampf(_t / _sure, 0.0, 1.0))
	var p := _bas_yer.lerp(_in_yer, smoothstep(0.0, 0.7, s))
	p.y = lerpf(_bas_yer.y, _in_yer.y, s)
	oyuncu.global_position = p
	oyuncu.eye_height = lerpf(_bas_goz, oyuncu.eye_rest, s) - sin(clampf((s - 0.75) * 4.0, 0.0, 1.0) * PI) * 0.12
	if _t >= _sure:
		_oyuncu_birak()
		Audio.step(oyuncu.hand_style, oyuncu)
		_dur_kal()
		inildi.emit()
		# Bağlama yerinin dibinde inildiyse at oraya bağlanır
		var b := yakin_bag(get_tree(), _p1, 6.0)
		if b != null and bool(_opt.get("kendi_bagla", true)):
			bagla(b)


## İnilecek yer: sol, sağ, arka; düz, boş, kuru
func _inis_yeri() -> Vector3:
	for o: Vector3 in [Vector3(1.0, 0, 0.0), Vector3(-1.0, 0, 0.0), Vector3(1.05, 0, -0.7), Vector3(-1.05, 0, -0.7), Vector3(1.05, 0, 0.8),
			Vector3(-1.05, 0, 0.8), Vector3(0, 0, -2.0), Vector3(0, 0, 2.2)]:
		var p := _p1 + Basis(Vector3.UP, _yaw) * o
		var h := Unclip.floor_hit(at, p, 1.2, 2.0)
		if h.is_empty() or absf(float(h[0]) - _y) > 0.8 or (h[1] as Vector3).y < 0.7:
			continue
		p.y = h[0]
		if _su(p) or _dolu(p, 0.3):
			continue
		return p
	return Vector3.INF


func _dolu(p: Vector3, r: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var c := CapsuleShape3D.new()
	c.radius = r
	c.height = 1.3
	q.shape = c
	q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 1.05, 0))
	q.collision_mask = 1
	q.exclude = _haric()
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()


func _haric() -> Array[RID]:
	var a: Array[RID] = [get_rid(), _kati.get_rid()]
	if is_instance_valid(oyuncu):
		a.append(oyuncu.get_rid())
	return a


# ================================================================ göz

func _on() -> Vector3:
	return Vector3(sin(_yaw), 0, cos(_yaw))

## Atın sağı (at +Z'ye bakar: sağ −X)
func _sag() -> Vector3:
	return Vector3(-cos(_yaw), 0, sin(_yaw))


func _sallanir() -> bool:
	return His.acik() and bool(GameState.settings.get("sway", true))


## Kameranın yeri (dünya): eyer kemiğindeki göz noktası, atın eğimi ve sallanmasıyla
func _goz_dunya() -> Vector3:
	# Gövdenin inip kalkması atın kendi yürüyüşünden (HayvanModel) gelir; göze yarıdan çoğu geçer, ayar kapalıyken hiçbiri
	var yer_: Vector3 = (_gov.goz as Vector3).lerp(_gov.transform * _gov.goz, 0.6) if _sallanir() else _gov.goz
	var pay := 0.55 if _sallanir() else 0.0
	return _p1 + Basis.from_euler(Vector3(_bob.x if _hava else _bob.x * pay, _yaw, _bob.z * pay)) * yer_ + Vector3(0, _bob.y * pay, 0)


func _oyuncuyu_tasi(d: float) -> void:
	var ters := Basis(Vector3.UP, _yaw)
	var ham: Vector3 = ters.inverse() * (_goz_dunya() - _p1)
	if _goz_s == Vector3.INF:
		_goz_s = ham
	# Sallantı kapalıyken yalnız yokuşun yavaş değişimi geçer
	_goz_s = _goz_s.lerp(ham, 1.0 - exp(-d * (16.0 if _sallanir() else 3.0)))
	# İnişte ve ani duruşta öne dalma (sönümlü yay)
	_dalis_v += (-_dalis * 90.0 - _dalis_v * 13.0) * d
	_dalis += _dalis_v * d
	# Alçak kemer: Tolga atın boynuna yatar
	_egil = lerpf(_egil, _egil_hedef, clampf(d * 5.0, 0.0, 1.0))
	var dal := _dalis if _sallanir() else 0.0
	var l := _goz_s + Vector3(0, -_egil - absf(dal) * 0.6, _egil * 0.25 + dal)
	var g := _p1 + ters * l
	oyuncu.global_position = Vector3(g.x, _p1.y, g.z)
	oyuncu.eye_height = l.y
	oyuncu.velocity = Vector3.ZERO
	if _sallanir():
		oyuncu.camera.rotation.z += clampf(_donus * v * 0.011, -0.07, 0.07) * clampf(d * 4.0, 0.0, 1.0)      # dönüşe yatış (Player geri yumuşatır)
	_son_oyuncu = oyuncu.global_position


# ================================================================ sürüş

var _ivme_s := 0.0

## Bir fizik adımı. ileri −1..1, yan −1..1 (sola +)
func _dongu(d: float, ileri: float, yan: float, kos: bool, zip: bool, bakisla: bool) -> void:
	_kare += 1
	var onceki := v
	_zemin(d)
	_kisiler(d)
	var hareketli := absf(v) > 0.05 or absf(ileri) > 0.1
	if hareketli and _kare % (3 if v < 4.0 and _engel_m < 4.0 else 5) == 0 and not _hava:
		_engel_bak()
	elif _engel_m < INF:
		_engel_m -= v * d
		_alcak_m -= v * d
	# 1) hız
	var h := 0.0
	var iv := GEVSEK
	if ileri > 0.1:
		_ileri_t += d
		_geri_t = 0.0
		if kos and not _yorgun and ileri > 0.5:
			h = lerpf(6.4, DORTNAL, clampf(_nefes / 0.25, 0.0, 1.0))
		elif ileri < 0.6:
			h = lerpf(0.8, ADIM, ileri / 0.6)
		elif _ileri_t > TIRIS_BEKLE or v > 2.6:
			h = TIRIS
		else:
			h = ADIM
		iv = IVME_ADIM if v < 2.0 else IVME
		# yokuş: yukarı yavaşlar, dik inişte de kendini tutar
		h *= clampf(1.0 - 1.6 * _egim, 0.35, 1.0) if _egim > 0.0 else clampf(1.0 + 0.9 * _egim, 0.55, 1.0)
	elif ileri < -0.3:
		_ileri_t = 0.0
		if v > 0.05:
			iv = FREN
		else:
			_geri_t += d
			iv = 1.2
			if _geri_t > 0.35 and _arka_acik():
				h = -GERI
	else:
		_ileri_t = 0.0
		_geri_t = 0.0
	h = minf(h, en_hizli)
	var sinir := _kis_sinir
	var mesafe := _engel_m
	if _alcak_m < mesafe and v < 3.0:
		mesafe = _alcak_m            # alçak engel: hızı yetmiyorsa önünde durur
	if mesafe < INF:
		var es := sqrt(maxf(0.0, 2.0 * 4.2 * (mesafe - 0.12)))
		if es < sinir:
			sinir = es
		if es < 0.25 and ileri > 0.1:
			_dur_dedi(_engel_ad if _engel_m <= mesafe else "duvar")
	else:
		_dur_ad = ""
	if sinir < h:
		h = sinir
	if v > sinir + 0.05:
		iv = 7.5
	elif v > h + 1.5 and ileri > 0.1:
		iv = 3.2
	v = move_toward(v, h, iv * d)
	# 2) dönüş
	var don := yan
	var bakis := false
	if absf(yan) < 0.15:
		don = 0.0
		if bakisla and ileri > 0.1:
			# W ile giderken at Tolga'nın baktığı yöne döner; tuşu bırakıp serbestçe bakınabilir
			var fark := wrapf(oyuncu.rotation.y + PI - _yaw, -PI, PI)
			if absf(fark) > 0.07 and absf(fark) < 1.9:
				don = clampf(fark * 1.7, -1.0, 1.0)
				bakis = true
	var en := minf(DONUS, YANAL / maxf(absf(v), 0.1))
	if absf(v) < 0.4:
		en = 0.85
	_donus = move_toward(_donus, don * en, (4.5 if bakis or don == 0.0 else 3.0) * d)
	if _hava:
		_donus = move_toward(_donus, 0.0, 4.0 * d)
	var a := _donus * d
	if absf(a) > 0.00001 and _donus_acik(a):
		_yaw = wrapf(_yaw + a, -PI, PI)
		if bakisla and not bakis:
			_tas1 += a
	# 3) atlama
	_zip_t = maxf(0.0, _zip_t - d)
	if not _hava and _zip_t <= 0.0 and v > 2.4:
		var yeter := _alcak_m < absf(v) * 0.38 + 0.75 and v >= 3.0
		if (zip or yeter) and _kis_sinir > v * 0.9:
			_zipla()
	# 4) yol
	var f := _on()
	rotation = Vector3(0, _yaw, 0)
	velocity = f * v
	var p := global_position
	if absf(v) > 0.001:
		move_and_slide()
		var gid := (global_position - p).dot(f) / d
		if absf(v) > 0.3 and gid < v * 0.6 and v > 0.0:
			v = move_toward(v, maxf(gid, 0.0), 14.0 * d)
	global_position.y = _y
	_p1 = global_position
	_ivme_s = lerpf(_ivme_s, (v - onceki) / d, clampf(d * 8.0, 0.0, 1.0))
	if onceki > 4.0 and v < onceki - 0.09 and _ivme_s < -4.5 and _dalis_v > -0.2:
		_dalis_v = 0.5                # ani duruş: Tolga öne kayar
		_ay("fren")
	# 5) nefes
	if v > 5.2:
		_nefes = maxf(0.0, _nefes - d / NEFES_BITER * (v / DORTNAL))
		if _nefes <= 0.0:
			_yorgun = true
	else:
		_nefes = minf(1.0, _nefes + d / (30.0 if v > 2.2 else 11.0))
		if _yorgun and _nefes > 0.35:
			_yorgun = false
	_gorunus(d)


func _donus_acik(a: float) -> bool:
	# Baş ve sağrı duvara girmesin: dönülecek duruş yeni bir katıya değiyorsa dönmez (geri geri gidip dönülür)
	if _kare % 2 == 1 and absf(v) > 1.0:
		return true
	var yeni := Transform3D(Basis(Vector3.UP, _yaw + a * 3.0), global_position)
	var c := KinematicCollision3D.new()
	if not test_move(yeni, Vector3.ZERO, c, 0.001, true):
		return true
	return test_move(Transform3D(Basis(Vector3.UP, _yaw), global_position), Vector3.ZERO, c, 0.001, true)      # zaten değiyordu: çıkabilsin


func _arka_acik() -> bool:
	var p := _p1 - _on() * 1.7
	var h := Unclip.floor_hit(at, p, 1.0, 1.6)
	return not h.is_empty() and not _su(Vector3(p.x, h[0], p.z)) and absf(float(h[0]) - _y) < 1.0


func _zipla() -> void:
	_hava = true
	_hava_t = 0.0
	_zip_t = 0.9
	_vy = 4.35
	_alcak_m = INF
	_sagri.disabled = true            # arka ayaklar engelin üstünden aşar
	Audio.sfx("cloth", -13.0, 0.8)
	_ay("atla")
	atladi.emit()


# ---------------------------------------------------------------- zemin

var _zk := 0
var _zo: Array = []
var _za: Array = []

func _zemin(d: float) -> void:
	var f := _on()
	var p := global_position
	# Ön ve arka ayağın zemini sırayla: her adımda biri (ilk adımda ve havada ikisi / önü)
	_zk += 1
	if _zk % 2 == 1 or _hava:
		_zo = Unclip.floor_hit(at, Vector3(p.x, _y, p.z) + f * 0.62, 1.0, 2.2)
	if (_zk % 2 == 0 or _zk == 1) and not _hava:
		_za = Unclip.floor_hit(at, Vector3(p.x, _y, p.z) - f * 0.62, 1.0, 2.2)
	var o := _zo
	var a := _za if not _hava else []
	var oy := NAN if o.is_empty() else float(o[0])
	var ay := NAN if a.is_empty() else float(a[0])
	if _hava:
		_hava_t += d
		_vy -= YERCEKIMI * d
		_y += _vy * d
		if not is_nan(oy):
			_hy = oy
		if (_vy < 0.0 and _y <= _hy) or _hava_t > 1.8:
			_y = _hy
			_hava = false
			_zk = 0
			_sagri.disabled = false
			_dalis_v = 0.42 + 0.3 * _acemi()
			_vurus_ses(-6.0, 0.62)
			_vurus_ses(-9.0, 0.7)
		return
	if is_nan(oy) and is_nan(ay):
		_bosluk_t += d
		if _bosluk_t > 0.25 and _saglam != Vector3.INF:
			global_position = _saglam          # zemini olmayan yere girdi: son sağlam yere
			_p0 = _saglam
			_y = _saglam.y
			v = 0.0
			_son_oyuncu = Vector3.INF
		return
	_bosluk_t = 0.0
	if is_nan(oy):
		oy = ay
	elif is_nan(ay):
		ay = oy
	elif absf(oy - ay) > 1.0:           # biri engelin ya da çukurun üstünde: ata yakın olan
		if absf(oy - _y) < absf(ay - _y):
			ay = oy
		else:
			oy = ay
	_on_y = oy
	_hy = (oy + ay) * 0.5
	_egim = lerpf(_egim, clampf((oy - ay) / 1.24, -1.0, 1.0), clampf(d * 6.0, 0.0, 1.0))
	_y = lerpf(_y, _hy, 1.0 - exp(-d * 14.0))
	_saglam_t -= d
	if _saglam_t <= 0.0:
		_saglam_t = 0.5
		var s := Vector3(p.x, _hy, p.z)
		if not _su(s):
			_saglam = s


const YerSor := preload("res://scripts/level/yer_sor.gd")
## Su mu: bu ata verilen su_sor > bölümün suyu (level/yer_sor.gd) > 1453'ün suyu
func _su(p: Vector3) -> bool:
	if su_sor.is_valid():
		return bool(su_sor.call(p))
	if YerSor.su.is_valid():
		return bool(YerSor.su.call(p))
	return Audio.step_surface != "water" and _dunya_su(p)


## Eski dünyanın suyu (World1453): sahne noktası dünyanın çerçevesine çevrilir (WorldWalk ile aynı). V2 dünyada su_sor verilir
func _dunya_su(p: Vector3) -> bool:
	if _dunya == null:
		if not _dunya_ara:
			return false
		_dunya_ara = false
		_dunya = _opt.get("dunya", null)
		var sah := get_tree().current_scene
		if _dunya == null and sah != null:      # bütün ağaç değil: dünya sahnenin ya da kurulan seviyenin çocuğudur
			for c: Node in sah.get_children():
				for n: Node in [c] + c.get_children():
					if n is Node3D and n.has_node("WorldWalk"):
						_dunya = n
						break
				if _dunya != null:
					break
		if _dunya == null:
			return false
	if not is_instance_valid(_dunya):
		return false
	var l := _dunya.transform.affine_inverse() * p
	return l.y < World1453.SEA_Y + 1.2 and World1453.is_water(l.x, l.z)

var _dunya: Node3D
var _dunya_ara := true


# ---------------------------------------------------------------- engel

static var _ust_kutu: BoxShape3D
static var _alt_kutu: BoxShape3D
var _egil_hedef := 0.0
const ORNEK := [1.6, 3.0, 5.0, 7.6, 10.6]

## Önündeki yol: su, uçurum, dik yokuş, duvar (durur) ve alçak engel (atlar). Uzaklıklar atın ortasından, durma payı düşülmüş
func _engel_bak() -> void:
	_engel_m = INF
	_alcak_m = INF
	var f := _on()
	var p := Vector3(global_position.x, _y, global_position.z)
	var bak := clampf(v * v / 8.4 + 2.6, 3.0, 10.6)
	var yo := _y if is_nan(_on_y) else _on_y
	var so := 0.62
	var son := _y
	var sons := 1.0
	for s: float in ORNEK:
		if s > bak + 1.0:
			break
		var q := p + f * s
		var h := Unclip.floor_hit(at, Vector3(q.x, yo, q.z), 1.5, 1.2 + (s - so) * 0.8)
		var neden := ""
		if h.is_empty():
			neden = "ucurum"
		else:
			var y: float = h[0]
			if _su(Vector3(q.x, y, q.z)):
				neden = "su"
			elif yasak_sor.is_valid() and bool(yasak_sor.call(Vector3(q.x, y, q.z))):
				neden = "yasak"
			elif yo - y > 0.75 * (s - so) + 0.45:
				neden = "ucurum"
			elif (y - yo) > YOKUS_DIK * (s - so) and (h[1] as Vector3).y < 0.8:
				neden = "yokus"
			else:
				yo = y
				son = y
				sons = s
		if neden != "":
			_engel_m = _kenar(p, f, so, s, yo, neden) - 1.15
			_engel_ad = neden
			break
		so = s
	# duvar ve alçak engel: iki kutu, yolun eğimi boyunca
	if _ust_kutu == null:
		_ust_kutu = BoxShape3D.new()
		_ust_kutu.size = Vector3(0.56, 0.8, 0.08)
		_alt_kutu = BoxShape3D.new()
		_alt_kutu.size = Vector3(0.5, 0.42, 0.08)
	var eg := (son - _y) / sons
	var yol := (f + Vector3(0, eg, 0)) * minf(bak, maxf(sons, 3.0))
	var L := minf(bak, maxf(sons, 3.0))
	var ust := _supur(_ust_kutu, p + Vector3(0, 1.52, 0) + f * 0.7, yol)
	var alt := _supur(_alt_kutu, p + Vector3(0, 0.76, 0) + f * 0.7, yol)
	if ust < INF:
		var m := ust * L + 0.7 - (BURUN - 0.7) - 0.7
		if m < _engel_m:
			_engel_m = m
			_engel_ad = "duvar"
	if alt < INF:
		var m := alt * L + 0.7
		if ust == INF or ust * L > alt * L + 1.6:
			var tepe := Unclip.floor_y(at, p + f * (m + 0.12) + Vector3(0, eg * m, 0), 1.6, 1.6)
			var iner := Unclip.floor_hit(at, p + f * (m + 2.9) + Vector3(0, eg * m, 0), 1.2, 2.2)
			if not is_nan(tepe) and tepe - (_y + eg * m) <= ENGEL_UST + 0.05 and not iner.is_empty() \
					and absf(float(iner[0]) - (_y + eg * m)) < 0.9 and not _su(Vector3(p.x + f.x * (m + 2.9), iner[0], p.z + f.z * (m + 2.9))):
				_alcak_m = m - 1.05
		if _alcak_m == INF and m - 1.2 < _engel_m:
			_engel_m = m - 1.2
			_engel_ad = "duvar"
	# alçak kemer: başın üstü
	var uzay := get_world_3d().direct_space_state
	_egil_hedef = 0.0
	for s: float in [0.1, 1.6]:
		var q := PhysicsRayQueryParameters3D.create(p + f * s + Vector3(0, 1.75, 0), p + f * s + Vector3(0, 2.7, 0), 1, _haric())
		var h := uzay.intersect_ray(q)
		if not h.is_empty():
			_egil_hedef = maxf(_egil_hedef, clampf(2.62 - ((h["position"] as Vector3).y - _y), 0.0, 0.6))


## Kıyının / uçurumun yeri: iki örnek arasında üç kez ikiye bölünür (at kıyıya gelmeden değil, kıyıda dursun)
func _kenar(p: Vector3, f: Vector3, a: float, b: float, yo: float, neden: String) -> float:
	for i in 3:
		var o := (a + b) * 0.5
		var q := p + f * o
		var h := Unclip.floor_hit(at, Vector3(q.x, yo, q.z), 1.5, 1.2 + (o - a) * 0.8)
		var kotu := h.is_empty()
		if not kotu:
			var c := Vector3(q.x, h[0], q.z)
			match neden:
				"su":
					kotu = _su(c)
				"yasak":
					kotu = bool(yasak_sor.call(c))
				"ucurum":
					kotu = yo - c.y > 0.75 * (o - a) + 0.45
				_:
					kotu = c.y - yo > YOKUS_DIK * (o - a) and (h[1] as Vector3).y < 0.8
		if kotu:
			b = o
		else:
			a = o
	return a


var _har: Array[RID] = []

## Kutuyu süpürür; dik bir yüze değdiyse yolun oranı (0..1), değilse INF (yokuşun kendisi engel sayılmaz)
func _supur(k: Shape3D, bas: Vector3, yol: Vector3) -> float:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = k
	q.transform = Transform3D(Basis(Vector3.UP, _yaw), bas)
	q.motion = yol
	q.collision_mask = 1
	if _har.is_empty():
		_har = _haric()
	q.exclude = _har
	var uzay := get_world_3d().direct_space_state
	var r := uzay.cast_motion(q)
	if r.is_empty() or r[1] >= 1.0:
		return INF
	q.transform.origin = bas + yol * minf(1.0, r[1] + 0.01)
	q.motion = Vector3.ZERO
	var i := uzay.get_rest_info(q)
	if not i.is_empty() and (i["normal"] as Vector3).y > 0.62:
		return INF
	return r[1]


func _dur_dedi(ad: String) -> void:
	if _dur_ad == ad:
		return
	_dur_ad = ad
	_rahatsiz = 1.1                   # başını kaldırıp geri çeker
	durdu.emit(ad)


# ---------------------------------------------------------------- insanlar

## Yakındaki insanlar: kalabalıkta yavaşlar, önündekine çarpmaz; boş duran kenara çekilir, at geçince yerine döner
func _kisiler(d: float) -> void:
	_liste_t -= d
	if _liste_t <= 0.0:
		_liste_t = 0.7
		_liste = get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers")
		_donenler()
	# Herkes değil, her adımda 32 kişi bakılır: 300 kişilik meydan 10 adımda taranır
	for i in mini(32, _liste.size()):
		_sira = (_sira + 1) % _liste.size()
		var n = _liste[_sira]
		if is_instance_valid(n) and n is Node3D and (n as Node3D).is_inside_tree():
			var yakin := (n as Node3D).global_position.distance_squared_to(_p1) < 170.0
			var var_ := _yakin.has(n)
			if yakin and not var_ and (n as Node3D).is_visible_in_tree():
				_yakin.append(n)
			elif not yakin and var_:
				_yakin.erase(n)
	_kis_sinir = INF
	if _yakin.is_empty():
		return
	var f := _on()
	var r := _sag()
	var onde := 0
	for i in range(_yakin.size() - 1, -1, -1):
		var n = _yakin[i]
		if not is_instance_valid(n) or not (n as Node3D).is_inside_tree():
			_yakin.remove_at(i)
			continue
		var c := n as Node3D
		var o := c.global_position - _p1
		if absf(o.y) > 1.8 or c.global_position.distance_squared_to(_p1) > 200.0:
			continue
		var on := o.dot(f)
		var yan := o.dot(r)
		if on < -1.4 or on > 11.0:
			continue
		if absf(yan) < 2.8 and on > 0.0 and on < 9.0:
			onde += 1
		if absf(yan) < 0.95 and on > 0.5:
			var bos := on - BURUN - 0.45
			_kis_sinir = minf(_kis_sinir, sqrt(maxf(0.0, 2.0 * 3.4 * bos)))
			if bos < maxf(3.2, v * 1.5):
				_cekil(c, yan, r)
			if v > 4.0 and bos < 5.0 and _zaman - _nida_t > 14.0:
				_nida_t = _zaman
				Audio.sfx("crowd_gasp", -17.0, 1.1)
		elif absf(yan) < 0.8 and on > -1.2 and v != 0.0:
			# yanından geçerken dibine sokulmuş: usulca yana itilir (at kimsenin içinden geçmez)
			var it := r * signf(yan if absf(yan) > 0.01 else 1.0) * minf(0.8 - absf(yan), 1.4 * d)
			if _cekilebilir(c) and not Unclip.in_solid(at, c.global_position + it * 3.0):
				c.global_position += it
				(c as Person).discount_move(it)
	if onde >= 6:
		_kis_sinir = minf(_kis_sinir, 1.7)
	elif onde >= 3:
		_kis_sinir = minf(_kis_sinir, 2.5)
	elif onde >= 1:
		_kis_sinir = minf(_kis_sinir, 4.8)


func _cekilebilir(c: Node3D) -> bool:
	var p := c as Person
	return p != null and p.activity in ["", "hands_behind", "arms_crossed"] and not p.talking and not p.has_meta("no_yield") and not p.has_meta("airborne") \
			and not p.has_meta("corpse") and not p.has_meta("yigilma") and absf(p.global_rotation.x) < 0.4


func _cekil(c: Node3D, yan: float, r: Vector3) -> void:
	var id := c.get_instance_id()
	if (_cekilen.has(id) and _zaman - float(_cekilen[id]["t"]) < 3.0) or not _cekilebilir(c):
		return
	var p := c as Person
	if Vector2(p._mv_hiz.x, p._mv_hiz.z).length() > 0.25:
		return                          # zaten yürüyor (kendi yolu ya da sahne götürüyor): at bekler
	var ilk := signf(yan) if absf(yan) > 0.08 else (1.0 if id % 2 == 0 else -1.0)
	for s: float in [ilk, -ilk]:
		var y := p.global_position + r * (s * 1.45 - yan)
		var h := Unclip.floor_hit(p, y, 1.0, 1.4)
		if h.is_empty() or absf(float(h[0]) - p.global_position.y) > 0.35 or Unclip.in_solid(p, Vector3(y.x, h[0], y.z), 0.2):
			continue
		y.y = h[0]
		if not _cekilen.has(id):
			_cekilen[id] = {"kisi": p, "ev": p.global_position, "yon": p.rotation.y}
		_cekilen[id]["t"] = _zaman
		_cekilen[id]["eve"] = false
		Walker.go(p, y, 1.9)
		return


## At uzaklaşınca kenara çekilen kişi eski yerine ve yönüne döner
func _donenler() -> void:
	for id in _cekilen.keys():
		var k: Dictionary = _cekilen[id]
		var p = k["kisi"]
		if not is_instance_valid(p) or not (p as Node3D).is_inside_tree():
			_cekilen.erase(id)
			continue
		if bool(k["eve"]) or _zaman - float(k["t"]) < 3.0 or (k["ev"] as Vector3).distance_to(_p1) < 5.0:
			continue
		k["eve"] = true
		var w := Walker.go(p, k["ev"], 1.2)
		w.arrived.connect(func() -> void:
			if is_instance_valid(p):
				(p as Node3D).create_tween().tween_property(p, "rotation:y", (p as Node3D).rotation.y + wrapf(float(k["yon"]) - (p as Node3D).rotation.y, -PI, PI), 0.6)
			_cekilen.erase(id))


# ================================================================ kendi başına (ıslık, bağlama yeri)

func _kendi(d: float) -> void:
	var gel := _hal == GELIYOR
	var h: Vector3 = oyuncu.global_position if gel and is_instance_valid(oyuncu) else _hedef
	var fark := h - _p1
	fark.y = 0.0
	var uz := fark.length()
	if gel and uz < 2.9 and absf(h.y - _y) < 2.0:
		if absf(v) < 0.5:
			_dur_kal()
			geldi.emit()
			return
		_dongu(d, 0.0, 0.0, false, false, false)
		return
	if not gel and uz < 0.45:
		# yerine oturur: kalan birkaç santim ve yön yumuşakça
		v = move_toward(v, 0.0, 4.0 * d)
		var yn := _yaw if is_nan(_hedef_yon) else _hedef_yon
		var df := wrapf(yn - _yaw, -PI, PI)
		_donus = clampf(df * 2.0, -0.8, 0.8)
		_yaw = wrapf(_yaw + _donus * d, -PI, PI)
		global_position = global_position.move_toward(Vector3(h.x, global_position.y, h.z), 0.5 * d)
		_zemin(d)
		global_position.y = _y
		_p1 = global_position
		_gorunus(d)
		if absf(df) < 0.05 and uz < 0.12:
			if _bag != null:
				_baglandi()
			else:
				_dur_kal()
				geldi.emit()
		return
	_yol_t -= d
	if _yol_t <= 0.0:
		_yol_t = 0.25
		_yol_yon = _yon_sec(atan2(fark.x, fark.z), uz)
	var a := wrapf(_yol_yon - _yaw, -PI, PI)
	var ileri := 1.0 if absf(a) < 1.0 else 0.35
	if uz < 6.0:
		ileri = minf(ileri, clampf(uz / 6.0, 0.35, 0.59))
	_dongu(d, ileri, clampf(a * 2.0, -1.0, 1.0), gel and uz > 30.0, false, false)
	# ilerlemiyorsa: görünmeyen bir yere alınır; o da olmazsa vazgeçer
	_takil_t += d
	if _takil_t > 3.0:
		var gitti := _takil_p.distance_to(_p1)
		_takil_t = 0.0
		_takil_p = _p1
		if gitti < 0.8:
			_isinlandi += 1
			if _isinlandi > 2 or (gel and not _yakina_getir()) or not gel:
				if not gel and not _gorunur(_p1) and not _gorunur(_hedef):
					_yerles(_hedef, _yaw if is_nan(_hedef_yon) else _hedef_yon)      # kimse görmüyor: yerine konur
					return
				_bag = null
				_dur_kal()
				gelemedi.emit()


func _baglandi() -> void:
	var b := _bag
	_dur_kal()
	_bag = b
	_gov.bagla(b.global_transform * (b.get_meta("halka", Vector3(0, 1.1, 0)) as Vector3))
	baglandi.emit(b)


## Hedefe en yakın açık yön (bıyık ışınları)
func _yon_sec(yn: float, uz: float) -> float:
	var uzay := get_world_3d().direct_space_state
	var L := clampf(uz, 1.5, 5.0)
	for a: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.3, -2.3]:
		var f := Vector3(sin(yn + a), 0, cos(yn + a))
		var r := Vector3(f.z, 0, -f.x) * 0.38
		var acik := true
		for s: Vector3 in [r, -r]:
			var q := PhysicsRayQueryParameters3D.create(_p1 + s + Vector3(0, 0.95, 0), _p1 + s + f * L + Vector3(0, 1.0, 0), 1, _haric())
			var h := uzay.intersect_ray(q)
			if not h.is_empty() and (h["normal"] as Vector3).y < 0.6:
				acik = false
				break
		if acik:
			var on := _p1 + f * minf(L, 2.6)
			var z := Unclip.floor_hit(at, on, 1.4, 1.8)
			acik = not z.is_empty() and not _su(Vector3(on.x, z[0], on.z))
		if acik:
			return yn + a
	return yn


func _gorunur(p: Vector3) -> bool:
	var c := get_viewport().get_camera_3d()
	if c == null:
		return false
	if c.is_position_behind(p + Vector3(0, 1.2, 0)):
		return false
	var u := p + Vector3(0, 1.4, 0)
	if u.distance_to(c.global_position) > 90.0:
		return false
	var yn := (u - c.global_position).normalized()
	if yn.dot(-c.global_basis.z) < 0.35:
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position, u, 1, _haric())).is_empty()


## Tolga'nın görmediği (arkası, köşe ardı) yakın ve boş bir yere alır; oradan yürüyerek gelir
func _yakina_getir() -> bool:
	var o := oyuncu.global_position
	var arka := oyuncu.rotation.y      # oyuncu −Z'ye bakar: +Z arkası
	for m: float in [16.0, 12.0, 22.0, 8.0]:
		for a: float in [0.0, 0.45, -0.45, 0.9, -0.9, 1.3, -1.3]:
			var p := o + Vector3(sin(arka + a), 0, cos(arka + a)) * m
			var h := Unclip.floor_hit(at, p, 4.0, 6.0)
			if h.is_empty() or (h[1] as Vector3).y < 0.85:
				continue
			p.y = h[0]
			if absf(p.y - o.y) > 4.0 or _su(p) or _dolu(p, 0.6) or _gorunur(p):
				continue
			_yerles(p, atan2(o.x - p.x, o.z - p.z))
			_takil_p = _p1
			return true
	return false


# ================================================================ görünüş ve ses

func _acemi() -> float:
	return clampf(1.0 - usta_yol / 450.0, 0.0, 1.0)


func _gorunus(d: float) -> void:
	var hz := absf(v)
	var ad := "dur"
	if v < -0.1:
		ad = "geri"
	elif hz > 5.4 or (_yuruyus == "dortnal" and hz > 4.8):
		ad = "dortnal"
	elif hz > 2.4 or (_yuruyus == "tiris" and hz > 2.1):
		ad = "tiris"
	elif hz > 0.12:
		ad = "adim"
	_yuruyus_yaz(ad)
	# Klip yalnız yürüyüş: hızlı yürüyüşlerde ayaklar delice dönmesin; dönüşte yerinde adım atar
	at.speed = 0.0 if _hava else maxf(minf(hz, 1.7 + maxf(0.0, hz - 1.7) * 0.42), 0.55 if absf(_donus) > 0.25 else 0.0)
	var hm := at._hm
	if hm != null:
		_rahatsiz = maxf(0.0, _rahatsiz - d)
		hm.bas_kalk = 0.8 if _rahatsiz > 0.0 else clampf(-_ivme_s / 9.0, 0.0, 0.5)
		hm.bas_yaw = lerpf(hm.bas_yaw, clampf(_donus * 0.35, -0.35, 0.35), clampf(d * 4.0, 0.0, 1.0))
		if hz > 2.2 or _hava:
			hm._temas_t = 0.5         # sekerken toynak ışını gövdeyi yere çekmesin
			hm._temas_hedef = 0.0
	# adım evresi: 1 = tam bir adım dizisi
	var sik := 0.0
	match ad:
		"adim", "geri":
			sik = 0.55 * hz + 0.06
		"tiris":
			sik = 1.1 + 0.07 * hz
		"dortnal":
			sik = 1.25 + 0.055 * hz
	var e0 := _evre
	_evre += sik * d
	if hm != null and hm._ks.x > 0.5:
		# koşuda evre atın bacaklarından okunur: nal sesi toynağın bastığı anda
		var ileri := fposmod(hm._evre - e0, 1.0)
		_evre = e0 + (ileri if ileri < 0.6 else 0.0)
	var hed := Vector3.ZERO
	if _hava:
		hed = Vector3(clampf(-_vy * 0.055, -0.2, 0.2), 0, 0)
	elif ad == "tiris":
		hed.y = (0.5 - 0.5 * cos(_evre * TAU * 2.0)) * (0.012 + 0.03 * _acemi())      # acemi binici eyerde zıplar (yalnız göz)
	hed.z = clampf(-_donus * hz * 0.012, -0.09, 0.09)
	_bob = _bob.lerp(hed, clampf(d * (14.0 if ad != "dur" else 5.0), 0.0, 1.0))
	if not _hava and sik > 0.0:
		_nal(e0, _evre, ad)
	if ad == "tiris" and _hal == BINILI and usta_yol > 3.0:
		_ay("tiris")


func _yuruyus_yaz(ad: String) -> void:
	if ad == _yuruyus:
		return
	_yuruyus = ad
	yuruyus_degisti.emit(ad)
	if _hal == BINILI:
		if ad == "dur" and oyuncu.focus_id == "":
			get_tree().create_timer(0.7).timeout.connect(func() -> void:
				if _hal == BINILI and _yuruyus == "dur" and oyuncu.focus_id == "" and not oyuncu.frozen and not _konusuyor():
					_istem_yaz(true, "UI_YOL_DISMOUNT", "[E] ▼"))
		elif _istem:
			_istem_yaz(false)


## Acemi Tolga'nın "Ay!"ı (var olan ses): her sebep için bir kez, söz sürerken susar
func _ay(neden: String) -> void:
	if _ay_dedi.has(neden) or usta_yol > 900.0 or oyuncu == null or oyuncu.hand_style != "tolga":
		return
	var h := _hud()
	if h == null or h.is_talking():
		return
	_ay_dedi[neden] = true
	h.bark("SPK_TOLGA", "D4B_T_HIT_1", 1.2)


const VURUS := {"adim": [0.0, 0.25, 0.5, 0.75], "geri": [0.0, 0.5], "tiris": [0.0, 0.5], "dortnal": [0.0, 0.14, 0.49]}      # dörtnal kulağa üç vuruş gelir

func _nal(e0: float, e1: float, ad: String) -> void:
	for b: float in VURUS[ad]:
		if floorf(e1 - b) > floorf(e0 - b):
			_vurus_ses({"adim": -17.0, "geri": -18.0, "tiris": -12.0, "dortnal": -9.0}[ad], 0.74 if b == 0.0 else 0.8)
			return


func _yuzey(p: Vector3) -> String:
	if zemin_sor.is_valid():
		return str(zemin_sor.call(p))
	return ZeminSes.bul(self, p)


const ZeminSes := preload("res://scripts/ses/zemin_ses.gd")

## Nal sesi zemine göre: nal_<zemin>_1..6; o zeminin nalı yoksa adım kaydı atın ağırlığına göre pesleştirilir
func _vurus_ses(db: float, perde: float) -> void:
	var y := _yuzey(_p1)
	var ad := "nal_" + y
	if ResourceLoader.exists(SES_DIZIN + ad + "_1.ogg"):
		perde += 0.22          # gerçek nal kaydı pesleştirilmez
	else:
		ad = "footstep_" + y
		db += float(ZeminSes.ZEMIN.get(y, -13.0)) + 13.0      # zemin kayıtları kulağa eşit gelsin
	var kac := 8 if ad.begins_with("f") else 6
	var s: AudioStreamPlayer3D = _ses[_vurus % _ses.size()]
	_vurus += 1
	s.stream = Audio._load(SES_DIZIN + "%s_%d.ogg" % [ad, randi_range(1, kac)], false)
	s.volume_db = db + randf_range(-1.5, 1.0)
	s.pitch_scale = perde * randf_range(0.94, 1.06)
	s.play()
