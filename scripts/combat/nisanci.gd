extends Node
## NİŞANCI: görünen bir kişiyi gerçek düşman yapar (sahibi, 26 Aralık: "kafamıza ok yağarken, silah sıkılırken bize nişan
## alan yok"). Kişi hedefi görür, ona döner, seslenir, nişan alır (en az NISAN_EN_AZ sn, gözle görülür), atar, siper alır,
## yer değiştirir. Her ok, taş ve kısa ok (arbalet) kişinin elinden çıkar; boşluktan hiçbir şey gelmez.
##   const Nisanci := preload("res://scripts/combat/nisanci.gd")
##   var n := Nisanci.tak(okcu, player, {"silah": "yay", "dost": [azap1, azap2], "pay": 0.5, "hasar": 10.0})
##   n.at_simdi(yer)      # verilen noktaya hemen nişan alıp atar; n.varis_sn(yer): çağrıdan düşüşe kadar geçecek süre
##   n.atti.connect(func(yer): ...)      # elden çıktı   ·   n.dustu.connect(func(yer): ...)      # yere değdi
##   n.dur()              # susar (silahını indirir, eski işine döner)
## opts: "silah" ("yay" | "arbalet" | "tas" | "mizrak"), "dost" (Array[Node3D]: oyuncudan başka hedefler), "pay" (oyuncuya
## atılan atış oranı, 0..1), "hasar", "bekle" (Vector2 sn, iki atış arası), "menzil" (m), "siper" (Callable -> bool: şu an
## saklanmalı mı), "kalkan" (Callable -> bool: oyuncunun kalkanı kalkık mı; verilmezse oyuncunun "kalkan_yukari" metası),
## "yururdu" (yer değiştirebilir mi, varsayılan true), "nisan" (nişan süresi, sn), "isaret" (oyuncuya nişan ekranda
## işaretlensin mi, varsayılan true), "bos" (Vector2 m: hedef yokken önündeki bu uzaklıktaki yere atar; verilmezse atmaz),
## "alev" (0..1: gece, atılan okların bu kadarının ucu yanar).
## Oyuncu nişan kilitlendikten sonra yana çekilirse, arkasına saklanacak bir şey bulursa ya da kalkan kaldırırsa ıskalar.
## at_simdi ile atılan taş ve ok oyuncuya hasar VERMEZ (bölüm kendi gölgesiyle ölçer); at_simdi(yer, true) verir.

## ASKER AKLI (sahibi, 30 Aralık: "askerlere zeka koymak lazım"): oyuncuyu görünce hemen değil, uzaklığa ve koşusuna göre fark eder
## (yakını çabuk, uzakta duranı geç); bağırıp gösterir, çevresindekiler o yana döner. Oyuncu gözden kaybolunca duvarın ardından
## izlemez: son gördüğü yere bakar, orayı tarar, bulamazsa işine döner. Atış sayısı ve hasar aynıdır (pay, ARA, OYUNCU_EN_COK).

const PATH := "res://scripts/combat/nisanci.gd"
const DostTepki := preload("res://scripts/combat/dost_tepki.gd")
const SpearLoop := preload("res://scripts/npc/spear_loop.gd")
const MizrakHamle := preload("res://scripts/npc/mizrak_hamle.gd")

const NISAN_EN_AZ := 1.1          # nişan en az bu kadar görünür (sn)
const KILIT := 0.3                # atıştan bu kadar önce nişan noktası donar: yana çekilen kurtulur
const DON := 6.0                  # dönüş hızı (rad/sn yumuşatma)
const G := 9.8
const OYUNCU_EN_COK := 2          # aynı anda oyuncuya nişan alan
const ARA := 0.9                  # oyuncuya giden iki atış arası en az (sn)
const SAPLI_EN_COK := 40
const TAS_MENZIL := 13.0
const HABER := 16.0               # fark eden, bu kadar yakınındakilere duyurur (m)
const ARAMA := 5.0                # gözden kaybolanı arama süresi (sn)

signal atti(yer: Vector3)
signal dustu(yer: Vector3)
## Oyuncuyla sonuç: "vurdu" | "kalkan" | "iska"
signal sonuc(ne: String)

var kisi: Node3D
var oyuncu: Player
var silah := "yay"
var dost: Array = []
var pay := 0.5
var hasar := 10.0
var bekle := Vector2(2.2, 4.5)
var menzil := 48.0
var siper := Callable()
var kalkan := Callable()
var yurur := true
var isaret := true
var bos := Vector2.ZERO
var alev := 0.0
var nisan_sn := 1.35

var durum := "bek"                # bek | gor | al (taşı yerden alır) | nisan | birak | sip | yer | dur
var atis := 0
var vurdu := 0
var iska := 0

var _t := 0.0
var _sure := 1.0
var _hedef: Node3D                # nişan alınan kişi (oyuncu ya da dost); null: nokta
var _nokta := Vector3.INF         # nişan noktası (dünya)
var _zorla := Vector3.INF         # at_simdi noktası
var _zorla_hasar := false
var _bana := false                # bu atış oyuncuya
var _kilitli := false
var _ev := Vector3.INF
var _ev_yaw := 0.0
var _bak := 0.0
var _egim := 0.0
var _tas: Node3D
var _arb: Node3D
var _mh: MizrakHamle
var _rng := RandomNumberGenerator.new()
var _gor_t := 0.0
var _goruyor := false
var _fark := 0.0                  # 0 habersiz .. 1 fark etti
var _son_yer := Vector3.INF       # oyuncuyu son gördüğü (ya da duyduğu) yer
var _ara_t := 0.0                 # aramada kalan süre
var _nisan_gor_t := 0.0
var _tw: Tween
var _loops: Array = []
var _gd: Node
var _gd_t := 0.0

static var _ses_t := -100.0       # son bağırış (oyun zamanı)
static var _son := -100.0         # oyuncuya son atış
static var _sapli: Array = []


static func tak(p_kisi: Node3D, p_oyuncu: Player, opts := {}) -> Node:
	var eski := p_kisi.get_node_or_null("Nisanci")
	if eski != null:
		eski.name = "NisanciEski"
		eski.call("dur")
		eski.queue_free()
	var n: Node = load(PATH).new()
	n.name = "Nisanci"
	n.set("kisi", p_kisi)
	n.set("oyuncu", p_oyuncu)
	for a: Array in [["silah", "silah"], ["dost", "dost"], ["pay", "pay"], ["hasar", "hasar"], ["bekle", "bekle"], ["menzil", "menzil"],
			["siper", "siper"], ["kalkan", "kalkan"], ["yurur", "yurur"], ["isaret", "isaret"], ["bos", "bos"], ["alev", "alev"]]:
		if opts.has(a[0]):
			n.set(a[1], opts[a[0]])
	n.set("nisan_sn", maxf(NISAN_EN_AZ, float(opts.get("nisan", n.get("nisan_sn")))))
	p_kisi.add_child(n)
	return n


func _ready() -> void:
	add_to_group("nisanci")
	_rng.seed = int(kisi.get_instance_id() % 1000003) + 1453
	# Kişinin eski sur döngüsü (kendi başına ovaya atan okçu, dürten mızraklı) bu sürece susar: iki iş aynı eli çekmesin
	for c in kisi.get_children():
		if c.is_in_group("sur_dongu") and "ara" in c:
			c.set("ara", true)
			_loops.append(c)
	_sure = _rng.randf_range(0.4, maxf(bekle.x, 0.6))
	_silahlan()
	if isaret and oyuncu != null:
		preload("res://scripts/combat/nisan_isaret.gd").kur(oyuncu)


func _silahlan() -> void:
	var r := _rig()
	if r == null:
		if not kisi.is_node_ready():
			kisi.ready.connect(_silahlan, CONNECT_ONE_SHOT)
		return
	match silah:
		"yay":
			if kisi.find_child("Bow", true, false) == null and not _yayi_var():
				kisi.call("equip", "bow")
		"arbalet":
			_arb = arbalet(kisi)
		"mizrak":
			if kisi.find_child("Spear", true, false) == null:
				kisi.call("equip", "spear")


## Soldier'ın yayı adsız düğüm ("esya_tur" metasından bilinir)
func _yayi_var() -> bool:
	for c in kisi.find_children("*", "Node3D", true, false):
		if str(c.get_meta("esya_tur", "")) == "bow":
			return true
	return false


func _rig() -> Rig:
	if not is_instance_valid(kisi):
		return null
	return kisi.get("rig") as Rig


func saglam() -> bool:
	return durum != "dur" and is_instance_valid(kisi) and kisi.is_inside_tree() and kisi.is_visible_in_tree() \
		and not kisi.has_meta("corpse") and not kisi.has_meta("gun_down") and not kisi.has_meta("yigilma")


## Susar: elindeki iner, eski döngüsü sürer.
func dur() -> void:
	if durum == "dur":
		return
	durum = "dur"
	_isi_birak()
	if is_instance_valid(_arb):
		_arb.rotation.x = 0.7
	for c in _loops:
		if is_instance_valid(c):
			c.set("ara", false)
	_loops.clear()
	set_process(false)


## Yeniden başlar (dur() sonrası)
func surdur() -> void:
	if durum != "dur":
		return
	durum = "bek"
	_t = 0.0
	_sure = _rng.randf_range(0.4, bekle.x)
	for c in kisi.get_children():
		if c.is_in_group("sur_dongu") and "ara" in c:
			c.set("ara", true)
			_loops.append(c)
	set_process(true)


## Verilen noktaya hemen nişan alıp atar (bölümün taş döngüsü). hasarli: oyuncu altındaysa bu atış yaralar.
## Döner: kişi atabilecek hâlde mi (vurulmuş, gizli ya da menzil dışıysa false: bölüm başka birini dener).
func at_simdi(yer: Vector3, hasarli := false) -> bool:
	if not saglam() or _rig() == null or _rig().lock > 0:
		return false
	_isi_birak()
	_zorla = yer
	_zorla_hasar = hasarli
	_hedef = null
	_nokta = yer
	_bana = false
	_kilitli = true
	_gec("al" if silah == "tas" else "nisan", 0.45 if silah == "tas" else nisan_sn)
	return true


## at_simdi(yer) çağrısından taşın/okun yere değmesine kadar geçecek süre (bölüm gölgeyi buna göre büyütür)
func varis_sn(yer: Vector3) -> float:
	return (0.45 if silah == "tas" else 0.0) + nisan_sn + _ucus(_el_yeri(), yer)


## Şu an oyuncuya mı nişan alıyor (0: hayır; 0..1 nişanın doluluğu)
func bana_nisan() -> float:
	return clampf(_t / maxf(_sure, 0.1), 0.05, 1.0) if _bana and durum in ["nisan", "al"] and saglam() else 0.0


func _exit_tree() -> void:
	if is_instance_valid(_tas):
		_tas.queue_free()
	_tas = null


func _isi_birak() -> void:
	if is_instance_valid(_tas):
		_tas.queue_free()
	_tas = null
	_zorla = Vector3.INF
	_bana = false
	var r := _rig()
	if r != null and not kisi.has_meta("yigilma"):
		if r.activity in ["aim", "throw_up", "throw_down", "lean_down", "crouch"]:
			_is("")
		r.poz_ek = []
	if _mh != null:
		var sp := kisi.find_child("Spear", true, false) as Node3D
		_mh.k = 0.0
		MizrakHamle.birak(kisi as Person, sp)
	if is_instance_valid(kisi) and "look_target" in kisi and kisi.get("look_target") == oyuncu:
		kisi.set("look_target", null)


func _is(a: String) -> void:
	var r := _rig()
	if r == null:
		return
	if kisi is Person:
		(kisi as Person).activity = a
	r.activity = a


func _gec(d: String, sn: float) -> void:
	durum = d
	_t = 0.0
	_sure = sn


# ------------------------------------------------------------------ döngü

func _process(delta: float) -> void:
	if durum == "dur":
		return
	if not saglam():
		if is_instance_valid(_tas):
			_tas.queue_free()
			_tas = null
		_bana = false
		if is_instance_valid(kisi) and (kisi.has_meta("corpse") or kisi.has_meta("gun_down")):
			durum = "dur"
			set_process(false)
		return
	var r := _rig()
	if r == null or r.lock > 0 or bool(kisi.get("talking")):
		return
	if _ev == Vector3.INF:
		_ev = kisi.position
		_ev_yaw = kisi.global_rotation.y
	_t += delta
	_gor_t -= delta
	if durum != "sip" and _zorla == Vector3.INF and siper.is_valid() and bool(siper.call()):
		_isi_birak()
		_is("crouch")
		_gec("sip", _rng.randf_range(1.0, 1.8))
	match durum:
		"bek":
			_bekle_adim(delta)
		"gor":
			_don(_hedef_yer(), delta)
			if _t >= _sure:
				if not _hedef_olur():
					_gec("bek", _rng.randf_range(0.4, 1.0))
				else:
					_gec("al" if silah == "tas" else "nisan", 0.5 if silah == "tas" else nisan_sn)
		"al":
			# Taş dibinden alınır: eğilir, iki eliyle kaldırır
			_don(_hedef_yer(), delta)
			if r.activity != "lean_down":
				_is("lean_down")
			if _t >= _sure:
				_gec("nisan", nisan_sn)
		"nisan":
			_nisan_adim(delta)
		"birak":
			if is_instance_valid(_arb):
				_arb.rotation.x = lerpf(_arb.rotation.x, 0.55, clampf(delta * 5.0, 0.0, 1.0))
			if _t >= _sure:
				r.poz_ek = []
				# Atan saklanır; arbalet siperde yeniden kurulur
				if silah == "arbalet" or _rng.randf() < 0.6:
					_is("crouch")
					_gec("sip", _rng.randf_range(1.8, 2.6) if silah == "arbalet" else _rng.randf_range(0.9, 2.2))
				else:
					_is("")
					_gec("bek", _rng.randf_range(bekle.x, bekle.y))
		"sip":
			if _t >= _sure:
				_is("")
				if is_instance_valid(_arb):
					_arbalet_kur(_arb, true)
				if yurur and _rng.randf() < 0.45 and _yer_degis():
					_gec("yer", 1.1)
				else:
					_gec("bek", _rng.randf_range(bekle.x, bekle.y) * 0.6)
		"yer":
			if _t >= _sure:
				_gec("bek", _rng.randf_range(bekle.x, bekle.y) * 0.5)
	if _mh != null and durum != "nisan":
		_mizrak_adim(delta, false)
	if is_instance_valid(_arb) and durum in ["bek", "sip", "yer"]:
		_arb.rotation.x = lerpf(_arb.rotation.x, 0.6, clampf(delta * 4.0, 0.0, 1.0))      # namlu yere bakar


## İki atış arası: gözü oyuncuda ya da ovada; vakti gelince hedef seçer
func _bekle_adim(delta: float) -> void:
	var r := _rig()
	if _gor_t <= 0.0:
		_gor_t = _rng.randf_range(0.35, 0.6)
		_goruyor = _oyuncu_olur() and _uzak(oyuncu.global_position) <= menzil and _gorur(oyuncu.global_position + Vector3(0, 1.2, 0))
	if pay > 0.0:
		_akil(delta)
	if _goruyor and pay > 0.0 and _fark >= 1.0:
		_don(oyuncu.global_position, delta * 0.6)
	elif _ara_t > 0.0 and _son_yer != Vector3.INF:      # son gördüğü yeri tarar
		var sag := (_son_yer - kisi.global_position).cross(Vector3.UP).normalized()
		_don(_son_yer + sag * sin(_ara_t * 1.9) * minf(_uzak(_son_yer) * 0.22, 4.0), delta * 0.45)
	else:
		var y := lerp_angle(kisi.global_rotation.y, _ev_yaw + _bak, clampf(delta * 2.5, 0.0, 1.0))
		kisi.global_rotation = Vector3(0, y, 0)
	if _t < _sure or r.activity in ["crouch"]:
		if r.activity == "crouch" and _t >= _sure:
			_is("")
		return
	_bak = _rng.randf_range(-0.5, 0.5)
	if not _hedef_sec():
		# Atacak bir şey yok: eğilip aşağı bakar, saklanır ya da yer değiştirir
		var q := _rng.randf()
		if q < 0.35 and yurur and _yer_degis():
			_gec("yer", 1.1)
		elif q < 0.7:
			_is("crouch")
			_gec("sip", _rng.randf_range(0.8, 1.8))
		else:
			_gec("bek", _rng.randf_range(0.8, 2.0))
		return
	if _bana:
		_bagir()
	_gec("gor", _rng.randf_range(0.25, 0.5))


## Fark etme, haber ve arama (ateş etmez: hedefi _hedef_sec seçer)
func _akil(delta: float) -> void:
	if _goruyor:
		_son_yer = oyuncu.global_position
		if _fark < 1.0:
			var hiz := Vector2(oyuncu.velocity.x, oyuncu.velocity.z).length()
			_fark += delta / clampf(0.3 + _uzak(_son_yer) * 0.035, 0.3, 2.0) * (1.6 if hiz > 4.0 else 1.0 if hiz > 0.6 else 0.7)
			if _fark >= 1.0:
				_fark_etti()
		_ara_t = ARAMA
	elif _ara_t > 0.0:
		_ara_t -= delta
		if _ara_t <= 0.0:
			_fark = 0.0
			_son_yer = Vector3.INF
	else:
		_fark = maxf(_fark - delta * 0.4, 0.0)


func _fark_etti() -> void:
	_fark = 1.0
	var n := 0
	for o in get_tree().get_nodes_in_group("nisanci"):
		if o != self and is_instance_valid(o.kisi) and o.pay > 0.0 and o._fark < 1.0 and _uzak(o.kisi.global_position) <= HABER:
			o._duydu(_son_yer)
			n += 1
	if n > 0 or _ara_t <= 0.0:      # komşusundan duyan bir daha bağırmaz
		_bagir()
	if GameState.autotest:
		print("AKIL fark uzak=%.0f haber=%d" % [_uzak(_son_yer), n])


## Yanındaki bağırdı: o yana döner; kendi gözüyle görünce fark etmesi kısalır
func _duydu(yer: Vector3) -> void:
	_fark = maxf(_fark, 0.6)
	_son_yer = yer
	_ara_t = maxf(_ara_t, 2.5 + _rng.randf())


## Oyuncu şu an hedef olabilir mi: donukken, yerdeyken, karartıda ve düelloda ona atılmaz
func _oyuncu_olur() -> bool:
	if oyuncu == null or not is_instance_valid(oyuncu) or not oyuncu.is_inside_tree() or oyuncu.frozen or oyuncu.is_down:
		return false
	var h := oyuncu.get_tree().get_first_node_in_group("hud")
	if h != null and h.has_method("is_faded") and bool(h.call("is_faded")):
		return false
	if Time.get_ticks_msec() < int(oyuncu.get_meta("ok_izni", 0)):      # surda dövüş kazandı, kısa nefes (SurNobeti)
		return false
	return oyuncu.get_tree().get_first_node_in_group("active_duel") == null


func _hedef_sec() -> bool:
	_zorla = Vector3.INF
	_kilitli = false
	_bana = false
	_hedef = null
	var en := menzil if silah != "tas" else minf(menzil, TAS_MENZIL)
	if _rng.randf() < pay and _oyuncu_olur() and _uzak(oyuncu.global_position) <= en and _oyuncu_sirasi() \
			and _gorur(oyuncu.global_position + Vector3(0, 1.2, 0)):
		_hedef = oyuncu
		_bana = true
		_nisan_gor_t = 0.0
		_son_yer = oyuncu.global_position
		_ara_t = ARAMA
		if _fark < 1.0:
			_fark_etti()
		_nokta = oyuncu.global_position + Vector3(0, 1.15, 0)
		return true
	var ad: Array = []
	for d in dost:
		if is_instance_valid(d) and d is Node3D and (d as Node3D).is_visible_in_tree() and not (d as Node3D).has_meta("corpse") \
				and _uzak((d as Node3D).global_position) <= en:
			ad.append(d)
	while not ad.is_empty():
		var i := _rng.randi() % ad.size()
		if silah == "yay" and _kalkani_var(ad[i]):      # okçu oku kalkana harcamaz: bir kez daha bakar
			i = _rng.randi() % ad.size()
		var d := ad[i] as Node3D
		ad.remove_at(i)
		if _gorur(d.global_position + Vector3(0, 1.1, 0)):
			_hedef = d
			# Çoğu yanına düşer; DostTepki "vurulabilir" askeri kendi seçer
			var a := _rng.randf() * TAU
			_nokta = d.global_position + Vector3(cos(a), 0, sin(a)) * _rng.randf_range(0.6, 1.7)
			_nokta.y = _yer_y(_nokta, d.global_position.y)
			_kilitli = true
			return true
	if bos.y > 0.0:
		var on := Vector3(sin(_ev_yaw), 0, cos(_ev_yaw))
		_nokta = kisi.global_position + on * _rng.randf_range(bos.x, bos.y) + on.cross(Vector3.UP) * _rng.randf_range(-0.12, 0.12) * bos.y
		_nokta.y = zemin_y(kisi, _nokta, kisi.global_position.y)
		_zorla = _nokta
		_zorla_hasar = false
		_kilitli = true
		return true
	return false


static func _kalkani_var(d: Node) -> bool:
	for c in d.get_children():
		if c.has_method("kalkan_var"):
			return c.kalkan_var()
	return false


## Aynı anda en çok OYUNCU_EN_COK kişi oyuncuya nişan alır, atışlar arasında da soluk vardır
func _oyuncu_sirasi() -> bool:
	if absf(GameState.play_time - _son) < ARA:      # absf: yeni oyunda ya da eski kayıtta süre geri sarar, yoksa kimse nişan almaz
		return false
	var n := 0
	for o in get_tree().get_nodes_in_group("nisanci"):
		if o != self and bool(o.get("_bana")):
			n += 1
	return n < OYUNCU_EN_COK


func _hedef_olur() -> bool:
	if _zorla != Vector3.INF:
		return true
	if _bana:
		return _oyuncu_olur()
	return is_instance_valid(_hedef) and _hedef.is_visible_in_tree()


func _hedef_yer() -> Vector3:
	if _bana and not _kilitli and is_instance_valid(oyuncu):
		return (_son_yer if _son_yer != Vector3.INF else oyuncu.global_position) + Vector3(0, 1.15, 0)
	return _nokta


func _nisan_adim(delta: float) -> void:
	var r := _rig()
	if not _hedef_olur():
		_isi_birak()
		_gec("bek", _rng.randf_range(0.6, 1.4))
		return
	if _bana and not _kilitli:
		_nisan_gor_t -= delta
		if _nisan_gor_t <= 0.0:      # duvarın ardından izlenmez: gözden kaybolanın son yerine nişan kalır
			_nisan_gor_t = 0.15
			_goruyor = _gorur(oyuncu.global_position + Vector3(0, 1.2, 0))
			if not _goruyor and GameState.autotest and _ara_t == ARAMA:
				print("AKIL gozden kayboldu")
				_ara_t -= 0.01
		if _goruyor:
			_son_yer = oyuncu.global_position
		_nokta = _hedef_yer()
		if _t >= _sure - KILIT:
			_kilitli = true
			var u := _uzak(_nokta)
			# İnsan eli: uzaktan saçılır (15 m'de ±20 cm, 40 m'de ±55 cm)
			_nokta += Vector3(_rng.randfn(0.0, 0.007 * u + 0.05), _rng.randfn(0.0, 0.05), _rng.randfn(0.0, 0.007 * u + 0.05))
	_don(_nokta, delta)
	if silah == "mizrak":
		_mizrak_adim(delta, true)
		if _t >= _sure:
			_durt()
		return
	var el := _el_yeri()
	var yat := Vector2(_nokta.x - el.x, _nokta.z - el.z).length()
	var egim := atan2(el.y - _nokta.y, maxf(yat, 0.5))
	if silah != "tas":
		egim -= _ucus(el, _nokta) * 0.12      # ok yay çizer: uzağa biraz yukarı
	_egim = lerpf(_egim, egim, clampf(delta * 6.0, 0.0, 1.0))
	match silah:
		"yay":
			_is("aim")
			r.poz_ek = _egik(_egim)
		"arbalet":
			_is("aim")
			r.poz_ek = _egik(_egim * 0.45)
			if is_instance_valid(_arb):
				_arb.rotation.x = lerpf(_arb.rotation.x, _egim, clampf(delta * 7.0, 0.0, 1.0))
		"tas":
			_is("throw_up")
			_tasi_tut()
	if _t >= _sure:
		_at()


## "aim" duruşunun belden eğilmiş hâli: gövde hedefe yatar, ayaklar yerinde kalır (Rig.poz_ek)
func _egik(e: float) -> Array:
	var a := clampf(e, -0.25, 0.6)
	return [a, -0.12 - a * 0.85, 0.18 - a * 0.85, 0.1, 0.15, -1.45, -1.5, 0.0, -2.2, 0.05, 0.69 * (1.0 - cos(a)), -0.69 * sin(a)]


func _don(yer: Vector3, delta: float) -> void:
	if yer == Vector3.INF:
		return
	var to := yer - kisi.global_position
	if Vector2(to.x, to.z).length() < 0.15:
		return
	var y := lerp_angle(kisi.global_rotation.y, atan2(to.x, to.z), clampf(delta * DON, 0.0, 1.0))
	kisi.global_rotation = Vector3(0, y, 0)


func _uzak(p: Vector3) -> float:
	return Vector2(p.x - kisi.global_position.x, p.z - kisi.global_position.z).length()


# ------------------------------------------------------------------ atış

## Silahın çıktığı yer: yayı tutan yumruk, arbaletin ucu, taşı tutan iki avucun arası (dünya)
func _el_yeri() -> Vector3:
	if silah == "arbalet" and is_instance_valid(_arb) and _arb.is_inside_tree():
		return _arb.global_transform * Vector3(0, 0.045, 0.34)
	var l := _avuc("l")
	if silah == "tas":
		var rr := _avuc("r")
		if l != Vector3.INF and rr != Vector3.INF:
			return (l + rr) * 0.5 + Vector3(0, 0.05, 0)
	if l != Vector3.INF:
		return l
	var r := _rig()
	if r != null and r.elbow_l != null:
		return r.elbow_l.global_transform * Vector3(0, -0.28, 0.08)
	return kisi.global_position + Vector3(0, 1.4 * kisi.scale.y, 0)


func _avuc(yan: String) -> Vector3:
	if not is_instance_valid(_gd):
		_gd = kisi.find_child("GDeri", true, false)
	if _gd == null or not _gd.has_method("avuc") or not bool(_gd.call("giyili")):
		return Vector3.INF
	var a: Array = _gd.call("avuc", yan)
	if a[0] == Vector3.INF:
		return Vector3.INF
	return ((a[0] as Vector3) + (a[1] as Vector3)) * 0.5


func _ucus(el: Vector3, yer: Vector3) -> float:
	if silah == "tas":
		var dy := maxf(el.y - yer.y, 0.6)
		return clampf(sqrt(2.0 * dy / G) * 1.12, 0.55, 1.9)
	return clampf(el.distance_to(yer) / (46.0 if silah == "arbalet" else 34.0), 0.16, 1.6)


func _tasi_tut() -> void:
	if not is_instance_valid(_tas):
		_tas = EsyaModel.tas(_sahne(), 0.15, Vector3.ZERO, Vector3(1.0, 0.8, 0.95), Color("a89878"))
		_tas.visible = false
	var o := _el_yeri()
	# Taş ancak eller göğsün üstüne kalkınca görünür (yerden alırken siperin ardında)
	_tas.visible = _tas.visible or _t > 0.12
	_tas.global_position = o


func _at() -> void:
	var el := _el_yeri()
	var yer := _nokta
	var ucus := _ucus(el, yer)
	var v := (yer - el) / ucus
	v.y += 0.5 * G * ucus
	var u := Ucan.new()
	u.tas = silah == "tas"
	u.v = v
	u.omur = ucus
	u.atan = kisi
	u.sahip = self
	u.oyuncu = oyuncu
	u.hasar = hasar if _bana or (_zorla != Vector3.INF and _zorla_hasar) else 0.0
	u.kalkan = kalkan
	u.bana = _bana
	if silah == "tas":
		u.model = _tas if is_instance_valid(_tas) else EsyaModel.tas(_sahne(), 0.15)
		_tas = null
		u.model.visible = true
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = Assault.arrow_mesh()
		mi.material_override = Crowd.material()
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if silah == "arbalet":
			mi.scale = Vector3(1.5, 1.5, 0.5)
		_sahne().add_child(mi)
		if alev > 0.0 and silah == "yay" and _rng.randf() < alev:
			Flame.add(mi, Vector3(0, -0.02, 0.38), 0.12, 0.26, 0.5).name = "Flame"
		u.model = mi
	_sahne().add_child(u)
	u.baslat(el)
	atis += 1
	if _bana:
		_son = GameState.play_time
	_ses("yay" if silah != "tas" else "savur", -4.5 if silah != "tas" else -12.0)
	atti.emit(yer)
	DostTepki.tehdit(get_tree(), Vector3(yer.x, _yer_y(yer, yer.y - (1.15 if _bana else 0.0)), yer.z), "tas" if silah == "tas" else "ok", ucus)
	if is_instance_valid(_arb):
		_arbalet_kur(_arb, false)
	_is("throw_down" if silah == "tas" else ("aim" if silah == "arbalet" else ""))
	if silah == "yay":
		_rig().poz_ek = []
	_zorla = Vector3.INF
	_bana = false
	_gec("birak", 0.55 if silah == "tas" else 0.4)


## Mızraklı: menzildeki oyuncuyu dürter; uzaktakine mızrağını doğrultup bekler
func _durt() -> void:
	atis += 1
	if _bana and is_instance_valid(oyuncu):
		var to := oyuncu.global_position - kisi.global_position
		_ses("iska", -3.5)
		if Vector2(to.x, to.z).length() < 2.6 and absf(to.y) < 1.9 and _oyuncu_olur():
			if _kalkanli():
				_ses("kalkan_darbe", -5.0)
				sonuc.emit("kalkan")
			else:
				vurdu += 1
				oyuncu.hurt(hasar, kisi.global_position + Vector3(0, 1.4, 0))
				oyuncu.stagger(0.3)
				sonuc.emit("vurdu")
	_bana = false
	atti.emit(_nokta)
	_gec("birak", 0.3)


func _mizrak_adim(delta: float, istek: bool) -> void:
	var p := kisi as Person
	if p == null:
		return
	var sp := p.find_child("Spear", true, false) as Node3D
	if not MizrakHamle.olur(p, sp):
		if istek and sp != null:
			_is("thrust_b" if fmod(_t, 0.8) < 0.25 else "thrust_a")
		return
	if _mh == null:
		if not istek:
			return
		_mh = MizrakHamle.new(int(p.get_instance_id() % 100003) + 1)
	if not istek and _mh.k <= 0.0:
		return
	var to := _nokta - (p.global_position + Vector3(0, 1.2, 0))
	_mh.ilerle(delta, istek, istek and Vector2(to.x, to.z).length() < 4.0)
	_mh.yaz(p, sp, clampf(atan2(-to.y, maxf(Vector2(to.x, to.z).length(), 0.4)), -0.3, 0.7))


func _kalkanli() -> bool:
	if kalkan.is_valid():
		return bool(kalkan.call())
	return kalkan_tutar(oyuncu, kisi.global_position + Vector3(0, 1.4, 0))


## Oyuncunun kalkanı yer'den gelen darbeyi tutar mı (yalnız baktığı yan örtülür)
static func kalkan_tutar(o: Player, yer: Vector3) -> bool:
	if not is_instance_valid(o):
		return false
	return bool(o.kalkan.call("tutar", yer)) if is_instance_valid(o.kalkan) else bool(o.get_meta("kalkan_yukari", false))


# ------------------------------------------------------------------ görüş, yer, ses

## Kişinin gözünden hedefe görünen bir engel var mı. İlk 1,6 m sayılmaz (kendi siperinin mazgalı), kişiler ve görünmez
## sınırlar sayılmaz.
## Birbirini etkileyen kurallar: barut dumanı görüşü keser (iki taraf için de), gülle düşen yerin çevresindekiler siner.
static var _dumanlar: Array = []      # [yer, yarıçap, biteceği an (ms)]


static func duman(yer: Vector3, yaricap: float, sn: float) -> void:
	var simdi := Time.get_ticks_msec()
	_dumanlar = _dumanlar.filter(func(d: Array) -> bool: return d[2] > simdi)
	_dumanlar.append([yer, yaricap, simdi + int(sn * 1000.0)])


static func dumanli(a: Vector3, b: Vector3) -> bool:
	var simdi := Time.get_ticks_msec()
	for d: Array in _dumanlar:
		if d[2] > simdi and Geometry3D.get_closest_point_to_segment(d[0], a, b).distance_to(d[0]) < d[1]:
			return true
	return false


## Gülle düştü: `yaricap` içindeki atıcılar işini bırakıp siner. Döner: sinen sayısı
static func sindir(agac: SceneTree, yer: Vector3, yaricap: float, sn: float) -> int:
	var n := 0
	for o in agac.get_nodes_in_group("nisanci"):
		if not is_instance_valid(o.kisi) or o._uzak(yer) > yaricap:
			continue
		if o.durum == "dur":
			if o._sin_uyur(sn * o._rng.randf_range(0.8, 1.2)):
				n += 1
		elif o._zorla == Vector3.INF and o.saglam():
			o._isi_birak()
			o._is("crouch")
			o._gec("sip", sn * o._rng.randf_range(0.8, 1.2))
			n += 1
	return n


## Oyuncu uzaktayken susturulan atıcı (sur_canli.gd) da siner: döngüsü durur, çömelir, sonra döngüsüne döner
func _sin_uyur(sn: float) -> bool:
	if not kisi.is_inside_tree() or not kisi.is_visible_in_tree() or kisi.has_meta("corpse") or kisi.has_meta("gun_down") or kisi.has_meta("yigilma"):
		return false
	var r := _rig()
	if r == null or r.lock > 0 or r.activity == "crouch":
		return false
	var dongu := kisi.get_children().filter(func(c: Node) -> bool: return c.is_in_group("sur_dongu") and "ara" in c)
	for c in dongu:
		c.set("ara", true)
	_is("crouch")
	get_tree().create_timer(sn, false).timeout.connect(_sinme_bitti.bind(dongu))
	return true


func _sinme_bitti(dongu: Array) -> void:
	if durum != "dur" or not is_instance_valid(kisi):      # bu arada uyandı: döngüyü kendi işi tutuyor
		return
	var r := _rig()
	if r != null and r.activity == "crouch":
		_is("")
	for c in dongu:
		if is_instance_valid(c):
			c.set("ara", false)


func _gorur(yer: Vector3) -> bool:
	var a := kisi.global_position + Vector3(0, 1.55 * kisi.scale.y, 0)
	if dumanli(a, yer):
		return false
	var y := yer - a
	if y.length() < 2.0:
		return true
	return acik_mi(kisi, a + y.normalized() * 1.6, yer, oyuncu)


static func acik_mi(ctx: Node3D, a: Vector3, b: Vector3, p: Player = null) -> bool:
	var space := ctx.get_world_3d().direct_space_state
	var ex: Array[RID] = []
	if is_instance_valid(p):
		ex.append(p.get_rid())
	for _i in 6:
		var q := PhysicsRayQueryParameters3D.create(a, b, 1)
		q.exclude = ex
		var h := space.intersect_ray(q)
		if h.is_empty() or (h["position"] as Vector3).distance_to(b) < 0.5:
			return true
		var c := h["collider"] as CollisionObject3D
		if c == null:
			return false
		if not _kati(c):
			ex.append(c.get_rid())
			continue
		return false
	return true


## Okun, taşın saplanacağı bir katı mı: kişi değil, görünmez sınır değil
static func _kati(c: CollisionObject3D) -> bool:
	var u: Node = c
	for _i in 3:
		if u == null:
			break
		if u is Person or u is Soldier or u is Player:
			return false
		u = u.get_parent()
	if c.has_meta("no_climb") and c.has_meta("ball_through"):
		return false
	if c.has_meta("ball_through"):
		return false
	for k in c.get_children():
		if k is VisualInstance3D and not (k as VisualInstance3D).visible:
			return _siper_boyu(c)      # ağı gizli kutu: sınır duvarı ya da görüneni ayrı kurulmuş siper (pavez, sepet, hasır)
	return true


## Görünmez kutu siper ölçüsünde mi (insan boyu, dar): ok saplanır. Sınır duvarları ve bölük kutuları (uzun, yüksek) geçirir
static func _siper_boyu(c: CollisionObject3D) -> bool:
	for k in c.get_children():
		if k is CollisionShape3D and (k as CollisionShape3D).shape is BoxShape3D:
			var s := ((k as CollisionShape3D).shape as BoxShape3D).size
			if s.y <= 3.0 and maxf(s.x, s.z) <= 4.5 and minf(s.x, s.z) <= 1.6:
				return true
	return false


func _yer_y(p: Vector3, yedek: float) -> float:
	var y := Unclip.floor_y(kisi, Vector3(p.x, yedek, p.z), 1.2, 6.0)
	return yedek if is_nan(y) else y


const YerSor := preload("res://scripts/level/yer_sor.gd")
## Bir noktanın zemini. Bölüm kendi zeminini verdiyse o (level/yer_sor.gd). Kara surları sahnesinde hesaptan (hendek, dolgu, moloz; çarpışması olmayan arazi de var), başka her
## sahnede ışınla: parça hangi bölüme, hangi oyuna konursa konsun oradaki yere göre çalışır. yedek: altında yer yoksa
static func zemin_y(ctx: Node3D, p: Vector3, yedek: float) -> float:
	if YerSor.zemin.is_valid() or SurSet.etkin != null or ctx.get_tree().get_first_node_in_group("land_walls") != null:
		return Assault.ground_y(p.x, p.z)
	var y := Unclip.floor_y(ctx, p, 1.2, 60.0)
	return yedek if is_nan(y) else y


## Sur boyunca bir iki adım; yol boş değilse durur (spear_loop'taki kurallar)
func _yer_degis() -> bool:
	var p := kisi as Person
	if p == null or not (p.get_parent() is Node3D):
		return false
	var par := p.get_parent() as Node3D
	var yon := Vector3(cos(_ev_yaw), 0, -sin(_ev_yaw))
	var ev_g := par.global_transform * _ev
	var to_g := ev_g + yon * _rng.randf_range(-1.6, 1.6)
	var d := to_g - p.global_position
	d.y = 0.0
	if d.length() < 0.5:
		return false
	var a := p.global_position + Vector3(0, 1.0, 0)
	if not p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, a + d + d.normalized() * 0.45)).is_empty():
		return false
	if Unclip.crowded(p, to_g, 0.75) or SpearLoop._ayrilmis(p, to_g, 0.75):
		return false
	var fy := Unclip.floor_y(p, to_g, 0.6, 0.9)
	if is_nan(fy) or absf(fy - p.global_position.y) > 0.35:
		return false
	var id := p.get_instance_id()
	SpearLoop._hedefler[id] = to_g
	_tw = p.create_tween()
	_tw.tween_property(p, "position", par.global_transform.affine_inverse() * Vector3(to_g.x, p.global_position.y, to_g.z), clampf(d.length() / 1.5, 0.5, 1.05))
	_tw.finished.connect(func(): SpearLoop._hedefler.erase(id))
	return true


func _bagir() -> void:
	if absf(GameState.play_time - _ses_t) < 5.0:
		return
	_ses_t = GameState.play_time
	_ses("bagir" if _rng.randf() < 0.7 else "zorlan", 0.0, _rng.randf_range(0.95, 1.05))
	if kisi is Person and _rig().activity == "" and _rng.randf() < 0.5:
		(kisi as Person).emote("point")


func _ses(ad: String, db: float, perde := 1.0) -> void:
	ses_at(kisi, ad, db, perde)


## Sur üstünden yere duyulan konumlu ses (Audio.sfx_at 18 m'de kesiliyor)
static func ses_at(at: Node3D, ad: String, db: float, perde := 1.0) -> void:
	if is_instance_valid(at):
		Audio.sfx_at(ad, at, db, perde, 9.0, 70.0)


func _sahne() -> Node:
	return get_tree().current_scene if get_tree().current_scene else get_tree().root


# ------------------------------------------------------------------ uçan ok / taş

class Ucan extends Node3D:
	var model: Node3D
	var v := Vector3.ZERO
	var omur := 1.0               # hesaplanan varış (sn)
	var tas := false
	var bana := false
	var hasar := 0.0
	var oyuncu: Player
	var kalkan := Callable()
	var atan: Node3D
	var sahip: Object
	var _t := 0.0
	var _yol := 0.0
	var _bitti := false
	var _islik := false
	var _dt := 0.0

	func baslat(a: Vector3) -> void:
		global_position = a
		_yaz()

	func _yaz() -> void:
		if not is_instance_valid(model):
			return
		model.global_position = global_position
		if tas:
			model.rotate_x(_dt * 6.0)
		elif v.length() > 0.1:
			var s := model.scale
			var d := v.normalized()
			model.global_basis = Basis.looking_at(-d, Vector3.UP if absf(d.y) < 0.98 else Vector3.RIGHT) * Basis.from_scale(s)

	## Kısa adımlarla uçar: düşük kare hızında ilk adım 8 m'ydi, ok atanın kendi mazgalına değmiş sayılıyor, duran oyuncuyu bile
	## hep ıskalıyordu (4 karede 6 okun 6'sı)
	func _process(delta: float) -> void:
		var n := clampi(ceili(delta * 60.0 - 0.2), 1, 20)
		for _i in n:
			if _bitti:
				return
			_ilerle(delta / n)

	func _ilerle(delta: float) -> void:
		_dt = delta
		_t += delta
		var a := global_position
		v.y -= 9.8 * delta
		var b := a + v * delta
		_yol += a.distance_to(b)
		# Oyuncu: ayaktan başa dikey çizgi
		if is_instance_valid(oyuncu) and _yol > 1.0:
			var o := oyuncu.global_position
			# Üst uç oyuncunun gerçek göz boyu: çömelen, yana atılıp yerde yuvarlanan oyuncunun üstünden geçer
			var tepe := clampf((oyuncu.camera.global_position.y - o.y + 0.12) if oyuncu.camera else 1.75, 0.5, 1.9)
			var c := Geometry3D.get_closest_points_between_segments(a, b, o + Vector3(0, 0.15, 0), o + Vector3(0, tepe, 0))
			var d := c[0].distance_to(c[1])
			if d < (0.55 if tas else 0.36) and (hasar > 0.0 or (bana and bool(load(PATH).call("kalkan_tutar", oyuncu, a - v.normalized() * 4.0)))) \
					and _carp(a, c[0]).is_empty() and _acik(c[0], c[1]):      # aradaki siper oku tutar
				_oyuncuya(c[0])
				return
			if d < 1.6 and not _islik and not tas:
				_islik = true
				Audio.sfx("ok_gec", -2.5, randf_range(1.18, 1.28))      # kulağının dibinden geçti
		if _yol > 2.8:      # kendi siperinin üstüne sürten ok sayılmaz
			var h := _carp(a, b)
			if not h.is_empty():
				global_position = h["position"]
				_yaz()
				_sapla(h["position"], h["normal"], h.get("collider") as CollisionObject3D)
				return
		global_position = b
		_yaz()
		if _t > omur + 4.0:
			_sil(0.0)

	func _carp(a: Vector3, b: Vector3) -> Dictionary:
		var space := get_world_3d().direct_space_state
		var ex: Array[RID] = []
		if is_instance_valid(oyuncu):
			ex.append(oyuncu.get_rid())
		var N: GDScript = load(PATH)
		for _i in 5:
			var q := PhysicsRayQueryParameters3D.create(a, b, 1)
			q.exclude = ex
			var h := space.intersect_ray(q)
			if h.is_empty():
				break
			var c := h["collider"] as CollisionObject3D
			if c == null or N._kati(c):
				return h
			ex.append(c.get_rid())
		# Çarpışması olmayan arazide de yere saplanır
		if v.y < 0.0:
			var gy: float = N.zemin_y(self, b, -INF)
			if b.y <= gy and a.y > gy - 0.6:
				return {"position": Vector3(b.x, gy, b.z), "normal": Vector3.UP}
		return {}

	## Okun geçtiği nokta ile gövde arasında katı yok (duvarın öbür yüzüne koşut geçen ok değmez)
	func _acik(a: Vector3, b: Vector3) -> bool:
		var N: GDScript = load(PATH)
		var ex: Array[RID] = [oyuncu.get_rid()]
		for _i in 5:
			var q := PhysicsRayQueryParameters3D.create(a, b, 1)
			q.exclude = ex
			var h := get_world_3d().direct_space_state.intersect_ray(q)
			if h.is_empty():
				return true
			var c := h["collider"] as CollisionObject3D
			if c == null or N._kati(c):
				return false
			ex.append(c.get_rid())
		return true

	func _oyuncuya(at: Vector3) -> void:
		var korunur := false
		if kalkan.is_valid():
			korunur = bool(kalkan.call())
		else:
			korunur = bool(load(PATH).call("kalkan_tutar", oyuncu, at - v.normalized() * 4.0))
		var s := sahip if is_instance_valid(sahip) else null
		if korunur:
			Audio.sfx("tas" if tas else "ok_tahta", -9.0 if tas else -5.0)
			Fx.trauma(0.25)
			if s:
				s.emit_signal("sonuc", "kalkan")
		elif GameState.autotest:
			# Bot yana çekilmez; sayılır, yaralamaz (oynanışı bot değil oyuncu sınar)
			if s:
				s.set("iska", int(s.get("iska")) + 1)
				s.emit_signal("sonuc", "iska")
		elif not oyuncu.frozen and not oyuncu.is_down:
			var from := atan.global_position + Vector3(0, 1.4, 0) if is_instance_valid(atan) else at - v
			oyuncu.hurt(hasar, from)
			oyuncu.stagger(0.25)
			if s:
				s.set("vurdu", int(s.get("vurdu")) + 1)
				s.emit_signal("sonuc", "vurdu")
		if s:
			s.emit_signal("dustu", at)
		_sil(0.0)

	func _sapla(p: Vector3, n: Vector3, kati: CollisionObject3D = null) -> void:
		_bitti = true
		var s := sahip if is_instance_valid(sahip) else null
		if s:
			if bana:
				s.set("iska", int(s.get("iska")) + 1)
				s.emit_signal("sonuc", "iska")
			s.emit_signal("dustu", p)
		var cam := get_viewport().get_camera_3d()
		var yakin := cam != null and cam.global_position.distance_to(p) < 30.0
		if tas:
			if yakin:
				Vfx.dust(get_parent(), p, 0.7)
				(load(PATH) as GDScript).ses_at(self, "tas", -8.5)
			model.global_position = p + n * 0.06
			_sil(5.0)
			return
		if yakin:
			Vfx.dust(get_parent(), p, 0.25)
			(load(PATH) as GDScript).ses_at(self, "ok_tahta" if kati != null and bool(load(PATH).call("_siper_boyu", kati)) else "ok_yer", -8.5)
		model.global_position = p - v.normalized() * (0.36 if model.scale.z > 0.9 else 0.16)      # ucu 15 cm gömülü
		# Saplandığı şeyle gider: itilen mantonun okları geride, havada asılı kalıyordu (32o)
		if kati != null and kati.is_inside_tree() and kati.is_visible_in_tree() and model.is_inside_tree():
			model.reparent(kati, true)
		var N: GDScript = load(PATH)
		N._sapli.append(self)
		while N._sapli.size() > SAPLI_EN_COK:
			var e = N._sapli.pop_front()
			if is_instance_valid(e):
				e._sil(0.0)
		_sil(16.0)

	func _sil(sn: float) -> void:
		_bitti = true
		if sn > 0.0 and is_inside_tree():
			await get_tree().create_timer(sn, false).timeout
		if is_instance_valid(model):
			model.queue_free()
		queue_free()

	func _exit_tree() -> void:
		if is_instance_valid(model) and not model.is_queued_for_deletion():
			model.queue_free()


# ------------------------------------------------------------------ arbalet (tatar yayı)

static var _arb_ag := {}

## Cenevizli arbaleti: ceviz kundak, çelik yay, kiriş, ayak üzengisi; kurulu olanında kısa ok. "tufek" metası: dipçik omuza,
## iki el kundağa oturur (GDeri._tufek_el).
static func arbalet(p: Node3D) -> Node3D:
	var g := Node3D.new()
	g.name = "Arbalet"
	p.add_child(g)
	g.position = Vector3(0.14, 1.36, 0.1)
	g.rotation.x = 0.6
	g.set_meta("tufek", [-0.3, -0.06, 0.2])
	p.set_meta("armed", true)
	var mi := MeshInstance3D.new()
	mi.name = "Ag"
	mi.material_override = Crowd.material()
	g.add_child(mi)
	_arbalet_kur(g, true)
	return g


static func _arbalet_kur(g: Node3D, kurulu: bool) -> void:
	var mi := g.get_node_or_null("Ag") as MeshInstance3D
	if mi == null:
		return
	if not _arb_ag.has(kurulu):
		_arb_ag[kurulu] = _arbalet_agi(kurulu)
	mi.mesh = _arb_ag[kurulu]


static func _boru(st: SurfaceTool, yol: Array, kenar: int, renk: Color) -> void:
	# yol: [merkez, yarı en (Vector2), sağ, üst]; ardışık kesitler birleştirilir
	for i in yol.size() - 1:
		for k in kenar:
			var p: Array = []
			var nr: Array = []
			for q: Array in [[i, k], [i + 1, k], [i + 1, k + 1], [i, k + 1]]:
				var s: Array = yol[q[0]]
				var a := TAU * (float(q[1]) + 0.5) / kenar
				var y: Vector2 = s[1]
				var n: Vector3 = (s[2] as Vector3) * cos(a) / maxf(y.x, 0.001) + (s[3] as Vector3) * sin(a) / maxf(y.y, 0.001)
				p.append((s[0] as Vector3) + (s[2] as Vector3) * cos(a) * y.x * 1.15 + (s[3] as Vector3) * sin(a) * y.y * 1.15)
				nr.append(n.normalized())
			for t: Array in [[0, 1, 2], [0, 2, 3]]:
				for j: int in t:
					st.set_normal(nr[j])
					st.set_color(renk)
					st.add_vertex(p[j])


static func _arbalet_agi(kurulu: bool) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var R := Vector3.RIGHT
	var U := Vector3.UP
	var ceviz := Color("5a3a22")
	# Kundak: dipçikte geniş ve aşağı kıvrık, kabzada ince, önde dolgun
	var k: Array = []
	for s: Array in [[-0.302, 0.004, 0.01, -0.035], [-0.3, 0.02, 0.044, -0.035], [-0.22, 0.021, 0.036, -0.024], [-0.12, 0.018, 0.024, -0.008],
			[-0.02, 0.02, 0.026, 0.0], [0.12, 0.024, 0.027, 0.002], [0.3, 0.023, 0.025, 0.004], [0.37, 0.018, 0.02, 0.006], [0.372, 0.004, 0.004, 0.006]]:
		k.append([Vector3(0, s[3], s[0]), Vector2(s[1], s[2]), R, U])
	_boru(st, k, 8, ceviz)
	# Çelik yay: uçları geriye kıvrık, uca doğru incelir; kuruluyken daha çok bükülür
	var ger := 0.13 if kurulu else 0.07
	var yay: Array = []
	var uc := Vector3.ZERO
	for i in 13:
		var u := (i - 6) / 6.0
		var x := u * (0.31 if kurulu else 0.33)
		var o := Vector3(x, 0.012, 0.345 - ger * u * u)
		var tg := Vector3(1.0, 0, -2.0 * ger * u / 0.32).normalized()
		yay.append([o, Vector2(lerpf(0.011, 0.005, absf(u)), lerpf(0.017, 0.009, absf(u))), tg.cross(U).normalized(), U])
		if i == 12:
			uc = o
	_boru(st, yay, 6, Color("6a6e76"))
	# Kiriş: kuruluyken fındığa çekili, atınca düz
	var orta := Vector3(0, 0.03, 0.06) if kurulu else Vector3(0, 0.026, uc.z - 0.004)
	for sx: float in [-1.0, 1.0]:
		var a := Vector3(uc.x * sx, uc.y, uc.z)
		var d := (orta - a).normalized()
		_boru(st, [[a, Vector2(0.003, 0.003), d.cross(U).normalized(), U], [orta, Vector2(0.003, 0.003), d.cross(U).normalized(), U]], 5, Color("d8ccb0"))
	# Fındık, tetik ve üzengi
	_boru(st, [[Vector3(-0.014, 0.024, 0.055), Vector2(0.013, 0.013), Vector3(0, 0, 1), U], [Vector3(0.014, 0.024, 0.055), Vector2(0.013, 0.013), Vector3(0, 0, 1), U]], 8, Color("b8a888"))
	_boru(st, [[Vector3(0, -0.02, 0.04), Vector2(0.005, 0.004), R, Vector3(0, 0, 1)], [Vector3(0, -0.06, -0.04), Vector2(0.005, 0.004), R, U], [Vector3(0, -0.062, -0.14), Vector2(0.004, 0.003), R, U]], 5, Color("4a4b52"))
	var uz: Array = []
	for i in 13:
		var a := TAU * i / 12.0
		var o := Vector3(sin(a) * 0.042, 0.0, 0.41 - cos(a) * 0.05)
		uz.append([o, Vector2(0.005, 0.005), Vector3(sin(a), 0, -cos(a)), U])
	_boru(st, uz, 5, Color("4a4b52"))
	if kurulu:      # kısa kalın ok (kare uçlu)
		_boru(st, [[Vector3(0, 0.04, 0.07), Vector2(0.006, 0.006), R, U], [Vector3(0, 0.038, 0.4), Vector2(0.006, 0.006), R, U]], 6, Color("9a7a4c"))
		_boru(st, [[Vector3(0, 0.038, 0.395), Vector2(0.009, 0.009), R, U], [Vector3(0, 0.038, 0.445), Vector2(0.001, 0.001), R, U]], 4, Color("5a5c64"))
	return st.commit()
