extends Node
## DİNLEYENLER: biri konuşurken çevresindekiler dinler. Herkes kendi gecikmesiyle önce gözünü, sonra başını, sonra gövdesini konuşana
## çevirir; öbek sonunda kimi başını sallar, kimi bir an başka yere bakar. Kimse 2 sn'den uzun donmaz, iki kişi aynı anda kıpırdamaz.
## Konuşan da sözünü söylediği kişiye bakar. Tek satırla kurulur, kendi yaşar:
##   var d := Dinle.kur(self, [a, b, c], konusan)          # Person ya da Soldier listesi; konuşan herhangi bir Node3D (oyuncu, kamera)
##   d.dinle([a, b, c], baskasi, {"muhatap": a, "obekler": [1.2, 3.4]}); d.birak()      # söz el değiştirdi; söz bitti (BIRAK sn sonra dağılırlar)
## Ayar: "muhatap" konuşanın baktığı; "obekler" öbek sonları (sn; yoksa OBEK'te bir); "genel" bölümün herkese verdiği olağan bakış (oyuncu):
## o bakışı taşıyanın gövdesi yerinde kalır, başı konuşana döner; başka bakış verilmiş kişiye dokunulmaz. "taze" (kare): bundan sonra
## verilen bakış bilerektir. "yalniz": true: gövdeyi ve look_target'ı bölüm yönetir (Büro), bu parça yalnız baş, göz, onay ve ağırlığı oynatır. d.tut: Callable, true döndükçe dağılmazlar (oyuncu cevap seçiyor). DINLE0=1: kapalı

const Donus := preload("res://scripts/npc/donus.gd")
const IZ := &"_hud_turned"           # değeri: bu parçanın kişiye verdiği hedef. look_target hâlâ o ise bırakırken silinir, değilse bölümündür

const MENZIL := 6.0                  # m, konuşandan
const EN_COK := 6
const GECIKME := Vector2(0.15, 0.6)  # sn; herkese ayrı dilim (iki kişi aynı karede dönmez)
const BIRAK := 2.0                   # söz bitince bakış bu kadar kalır
const DAGIL := 0.7                   # sonra bu sürede kişi kişi bırakırlar
const TAZE := 0.12                   # sn, bakışın tazelenmesi
const BAK := 0.35                    # rig.stare_t'ye yazılan (Donus.BAK_TAZE'den uzun: söz varken başı bu parça yönetir)
const OBEK := Vector2(1.6, 2.6)      # öbek sonları verilmediyse
const ONAY := 0.35                   # öbek sonunda baş sallama olasılığı
static var CANLI := not OS.has_environment("DINLECAN0")      # büyük onay, baş eğme, ağırlık geçişi; DINLECAN0=1: eskisi (kör göz donuk buldu)
static var ONAY_GUC := Vector2(0.12, 0.19) if CANLI else Vector2(0.08, 0.15)
const ONAY_IKI := 0.4                # onayın ikilenme olasılığı ("hı hı")
const ONAY_GEC := Vector2(0.1, 0.5)
const ONAY_ARA := 1.4                # aynı kişi en az bu arayla sallar
const KACIS := 0.15                  # öbek sonunda kısa süre başka yere bakma olasılığı
const KACIS_SN := Vector2(0.8, 1.4)
const GEZ := 0.2                     # konuşan öbek sonunda bir öteki dinleyene bakar
const KIP := Vector2(1.1, 1.9)       # sn: dinleyenin iki küçük hareketi arası (baş biraz döner, eğilir ya da onaylar); 2 sn'den uzun donmaz
static var KIP_YAN := Vector2(0.07, 0.16) if CANLI else Vector2(0.04, 0.11)      # rad: o harekette başın yana, yukarı-aşağı payı; göz konuşanda kalır
static var KIP_DIK := 0.08 if CANLI else 0.06
static var KIP_ONAY := 0.35 if CANLI else 0.25
const AGIR_ARA := Vector2(2.4, 4.0)  # sn: ayakta dinleyen bu arayla ağırlığını öbür bacağa geçirir (KonusGovde.Bas.tepki); gövdesi de o yana biraz döner
const AGIR_TUT := 5.0                # sn, sonraki geçişe dek sürer
const AGIR_DON := Vector2(0.04, 0.09)      # rad
const EGIL := Vector2(0.0, 0.06)     # rad: ilgiyle öne eğilme, her geçişte yeniden seçilir
const EGIL_W := 3.0                  # 1/sn
const AGIR_AKT := ["", "arms_folded", "hands_behind"]
const KIP_ARA := 0.3                 # sn: iki dinleyen aynı anda kıpırdamaz
const KAC_BAS := 0.6                 # kaçamak bakışta göz tam gider, baş bu kadar
const IS_PAY := 0.5                  # işi olanın başı bu kadar döner
const ARKA := 2.0                    # rad: yalnız başını çevirebilen, bundan arkadakine bakmaz
const TAM_IS := ["arms_folded", "hands_behind", "sit", "sit_ground", "sit_astride", "bagdas", "sirt_dayali", "otur_kutuk", "otur_sandik",
	"otur_eyer", "otur_tabure", "comel", "tek_diz"]      # duruş, iş değil: başı tam döner, gövdesi kalır
const YASAK := ["sleep", "lie", "dead", "doze", "swim", "row", "ride", "nefesli", "kamera", "halay", "halay_lead", "fly", "hover", "fall", "throw_down",
	"haul", "push", "pull", "aim", "diz_ustu", "yan_uzan", "sirt_uzan", "climb_a", "climb_b", "run_a", "run_b", "run_m", "leap", "thrust_a", "thrust_b"]
const DOKUNMA := [&"garrison", &"no_turn", &"corpse", &"yigilma", &"airborne"]
const HALKA := &"halka"              # sohbet halkasındaki: onu Sohbet yönetir (konuşanı kendisi dinler)

static var ACIK := not OS.has_environment("DINLE0")

var konusan: Node3D
var muhatap: Node3D
var tut := Callable()
var _k := {}                         # kişi → {tur, kat, bekle, hedef (şimdi baktığı), yeni, kac (yer), kac_t, onay_t, gider}
var _obek: Array = []
var _oi := 0
var _t := 0.0
var _kendi_obek := 1.6
var _birak := -1.0                   # ≥ 0: söz bitti, bu kadar sonra dağılırlar
var _genel: Node3D
var _taze := 0
var _yalniz := false
var _sa := 0.0
var _kip_son := -9.0                 # en son hangi anda biri kıpırdadı
var _rng := RandomNumberGenerator.new()


static func kur(host: Node, kisiler: Array, konusan_: Node3D, ops := {}) -> Node:
	var d: Node = load("res://scripts/npc/dinle.gd").new()
	d.name = "Dinle"
	host.add_child(d)
	if konusan_ != null:
		d.dinle(kisiler, konusan_, ops)
	return d


## 0 dinlemez, 1 yalnız başı, 2 gövdesi de
static func tur(k: Variant, konusuyor := false) -> int:
	if not is_instance_valid(k) or not (k is Node3D) or not (k as Node3D).is_visible_in_tree():
		return 0
	var r = k.get("rig")
	if not (r is Rig) or (r as Rig).head == null or not ("look_target" in k) or k.get("_busy") == true:
		return 0
	if not konusuyor and (k.get("halkada") == true or k.has_meta(HALKA)):
		return 0
	for m: StringName in DOKUNMA:
		if k.has_meta(m) and k.get_meta(m):      # değer kişi de olabilir ("yigilma"): false ile karşılaştırılmaz
			return 0
	if absf(k.global_rotation.x) > 0.4 or absf(k.global_rotation.z) > 0.4:
		return 0
	var poz = k.get("pose")
	if poz is String and poz != "stand":
		return 0
	var g := r as Rig
	if g.activity in YASAK:
		return 0
	return 2 if g.activity == "" and g.lock == 0 and g.speed < 0.35 and k.get("work_focus") in [null, 0] and not Donus.kapta(k) else 1


## Söz başladı. kisiler: aday dinleyenler (uygun olmayan elenir, en yakın EN_COK kişi kalır)
func dinle(kisiler: Array, konusan_: Node3D, ops := {}) -> void:
	konusan = konusan_
	muhatap = ops.get("muhatap")
	_genel = ops.get("genel")
	_taze = int(ops.get("taze", 0))
	_yalniz = ops.get("yalniz", false)
	_obek = ops.get("obekler", [])
	_oi = 0
	_t = 0.0
	_kendi_obek = _rng.randf_range(OBEK.x, OBEK.y)
	_birak = -1.0
	var y := konusan.global_position
	var menzil := float(ops.get("menzil", MENZIL))      # uzaktan bağıran: duyanlar ondan uzaktadır
	var l: Array = []
	for k: Variant in kisiler:
		if k != konusan and tur(k) > 0 and not k in l and (k as Node3D).global_position.distance_to(y) < menzil:
			l.append(k)
	l.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_squared_to(y) < b.global_position.distance_squared_to(y))
	l = l.slice(0, EN_COK)
	var sira := range(l.size())
	sira.shuffle()
	var dilim := (GECIKME.y - GECIKME.x) / maxf(l.size(), 1.0)
	var eski := _k
	_k = {}
	for i in l.size():
		_ekle(l[i], konusan, GECIKME.x + dilim * (float(sira[i]) + _rng.randf() * 0.4), eski)
	if muhatap != null and is_instance_valid(muhatap) and muhatap != konusan and not konusan.has_meta(&"no_face_player") and tur(konusan, true) > 0:
		_ekle(konusan, muhatap, 0.05, eski)
	for k: Variant in eski:      # bu sözde yeri olmayan, kendi zamanında bırakır
		if is_instance_valid(k) and not _k.has(k):
			var e: Dictionary = eski[k]
			e["gider"] = true
			e["bekle"] = _rng.randf_range(0.0, DAGIL)
			_k[k] = e
	set_process(true)


func _init() -> void:
	process_priority = 1      # Rig gövde payını her karede sıfırlar; _govde ondan sonra yazar


func _ekle(k: Node3D, hedef: Node3D, bekle: float, eski: Dictionary) -> void:
	var t := tur(k, k == konusan)
	var lt = k.get("look_target")
	var bizim := bizim_mi(k)
	if _yalniz:
		t = 1
	elif lt != null and not bizim:
		var bilerek: bool = _taze > 0 and "bakis_kare" in k and int(k.get("bakis_kare")) >= _taze
		if lt != hedef and (lt != _genel or bilerek):
			return      # bölümün verdiği bakış önde gelir
		t = 1
	var isli: bool = not ((k.get("rig") as Rig).activity in TAM_IS or (k.get("rig") as Rig).activity == "")
	var e: Dictionary = eski.get(k, {})
	var ayni: bool = e.get("hedef") == hedef and not e.get("gider", false)
	_k[k] = {"tur": t, "kat": IS_PAY if isli and k != konusan else 1.0, "bekle": 0.0 if ayni else bekle, "hedef": e.get("hedef"), "yeni": hedef,
		"kac": Vector3.INF, "kac_t": 0.0, "onay_t": float(e.get("onay_t", 0.0)), "gider": false,
		"kay": e.get("kay", Vector2.ZERO), "kip_t": float(e.get("kip_t", _rng.randf_range(0.4, KIP.y))),
		"agir_t": float(e.get("agir_t", _rng.randf_range(0.8, AGIR_ARA.x))), "egil": float(e.get("egil", 0.0)), "egil_h": float(e.get("egil_h", 0.0))}


## Söz bitti: bakışlar sn sonra kişi kişi dağılır; o arada yeni söz gelirse hiç dağılmadan ona dönerler
func birak(sn := BIRAK) -> void:
	if _birak < 0.0:
		_birak = sn


func suruyor() -> bool:
	return not _k.is_empty() and _birak < 0.0


func dinleyenler() -> Array:
	return _k.keys().filter(func(k: Variant) -> bool: return is_instance_valid(k) and not _k[k]["gider"])


var _tz := 0.0

func _process(dt: float) -> void:
	if _k.is_empty():
		set_process(false)
		return
	_t += dt
	_sa += dt
	if _birak >= 0.0 and not (tut.is_valid() and tut.call()):
		_birak -= dt
		if _birak < 0.0:
			_birak = 0.0
			for k: Variant in _k:
				if not _k[k]["gider"]:
					_k[k]["gider"] = true
					_k[k]["bekle"] = _rng.randf_range(0.0, DAGIL)
	_tz -= dt
	var taze := _tz <= 0.0
	if taze:
		_tz = TAZE
	if konusan == null or not is_instance_valid(konusan):
		birak(0.0)
	elif _birak < 0.0:
		_obek_bak()
	for k: Variant in _k.keys():
		if not is_instance_valid(k) or not (k as Node).is_inside_tree():
			_k.erase(k)
			continue
		var e: Dictionary = _k[k]
		e["onay_t"] = maxf(0.0, float(e["onay_t"]) - dt)
		e["kac_t"] = float(e["kac_t"]) - dt
		if float(e["bekle"]) > 0.0:
			e["bekle"] = float(e["bekle"]) - dt
			if float(e["bekle"]) > 0.0:
				if taze:
					_bas(k, e)
				continue
			if e["gider"]:
				_birakti(k)
				_k.erase(k)
				continue
			_dondu(k, e)
		elif e["gider"]:
			_birakti(k)
			_k.erase(k)
			continue
		elif e["hedef"] != e["yeni"]:
			_dondu(k, e)
		_kipir(k, e, dt)
		_govde(k, e, dt)
		if taze:
			_bas(k, e)


## Dinleyen donmaz: kendi zamanında başını biraz oynatır ya da hafifçe onaylar. Sırayladır, iki kişi aynı anda başlamaz
func _kipir(k: Node3D, e: Dictionary, dt: float) -> void:
	if k == konusan:      # konuşanın başı ve gövdesi KonusGovde'nin
		return
	e["kip_t"] = float(e["kip_t"]) - dt
	if float(e["kip_t"]) > 0.0 or float(e["kac_t"]) > 0.0 or _sa - _kip_son < KIP_ARA:
		return
	_kip_son = _sa
	e["kip_t"] = _rng.randf_range(KIP.x, KIP.y)
	var r = k.get("rig")
	if float(e["agir_t"]) <= 0.0 and agirlik(k, _rng):
		e["agir_t"] = _rng.randf_range(AGIR_ARA.x, AGIR_ARA.y)
		e["egil_h"] = _rng.randf_range(EGIL.x, EGIL.y)
	if float(e["onay_t"]) <= 0.0 and _rng.randf() < KIP_ONAY and r.has_method("onay"):
		_onayla(r, _rng.randf_range(ONAY_GUC.x, ONAY_GUC.y) * 0.7, 0.0)
		e["onay_t"] = ONAY_ARA
		return
	var eski: Vector2 = e["kay"]
	var yan := -signf(eski.x) if eski.x != 0.0 else (1.0 if _rng.randf() < 0.5 else -1.0)
	e["kay"] = Vector2(yan * _rng.randf_range(KIP_YAN.x, KIP_YAN.y), _rng.randf_range(-KIP_DIK, KIP_DIK))


func _onayla(r: Rig, guc: float, gec: float) -> void:
	r.onay(guc, gec)
	if CANLI and _rng.randf() < ONAY_IKI:
		r.onay(guc * 0.65, gec + 0.42)


## Ayakta bekleyen ya da dinleyen, ağırlığını öbür bacağa geçirir (sohbet.gd de çağırır). Uygun değilse false
static func agirlik(k: Node3D, rng: RandomNumberGenerator) -> bool:
	if not CANLI or not _agir_olur(k):
		return false
	var yan := _agir_yan(k, rng)
	(k.get("rig") as Rig)._kb.tepki(yan, yan * rng.randf_range(AGIR_DON.x, AGIR_DON.y), AGIR_TUT)
	return true


## Ağırlığını değiştirebilir mi: ayakta, işsiz, elleri serbest, sallanan kapta değil
static func _agir_olur(k: Node3D) -> bool:
	var r := k.get("rig") as Rig
	return r._kb != null and r.activity in AGIR_AKT and r.lock == 0 and r.speed < 0.1 and k.get("talking") != true and not Donus.kapta(k)


## Ağırlığın şimdi durmadığı yan (-1 anatomik sağ, 1 sol)
static func _agir_yan(k: Node3D, rng: RandomNumberGenerator) -> float:
	var gd := k.get_node_or_null("GDeri")
	var x := float(gd.get("_ky_son")) if gd != null and gd.get("_ky_son") != null else INF
	if is_inf(x) or x == 0.0:
		return 1.0 if rng.randf() < 0.5 else -1.0
	return -signf(x)


## Dinleyenin gövdesi: konuşana hafif eğilir, ağırlığıyla döner (konuşanınkini Rig yazar)
func _govde(k: Node3D, e: Dictionary, dt: float) -> void:
	e["agir_t"] = float(e["agir_t"]) - dt
	if not CANLI or k == konusan or not _agir_olur(k):
		e["egil"] = 0.0
		return
	var r := k.get("rig") as Rig
	e["egil"] = lerpf(float(e["egil"]), float(e["egil_h"]), 1.0 - exp(-EGIL_W * dt))
	if r.gk == Vector3.ZERO:
		r.gk = Vector3(float(e["egil"]), r._kb.govde, 0.02 * r._kb.agir * r._kb.agir_w)


## Gecikmesi doldu: artık yeni konuşana bakıyor
func _dondu(k: Node3D, e: Dictionary) -> void:
	e["hedef"] = e["yeni"]
	if int(e["tur"]) == 2 and is_instance_valid(e["hedef"]) and (k.get("look_target") == null or bizim_mi(k)) and tur(k, k == konusan) == 2:
		ver(k, e["hedef"])
	elif int(e["tur"]) == 1:
		_birakti(k)


func _birakti(k: Node3D) -> void:
	al(k)


## Kişinin şimdiki bakışını bu parça mı verdi (bölüm sonradan başka hedef verdiyse hayır)
static func bizim_mi(k: Node) -> bool:
	if not k.has_meta(IZ):
		return false
	var h = k.get_meta(IZ)
	return is_instance_valid(h) and k.get("look_target") == h


## Geçici bakış verir / geri alır. Geri alırken bölümün sonradan verdiği bakışa dokunulmaz
static func ver(k: Node, hedef: Node3D) -> void:
	k.set("look_target", hedef)
	k.set_meta(IZ, hedef)


static func al(k: Node) -> void:
	if not k.has_meta(IZ):
		return
	var h = k.get_meta(IZ)
	if not is_instance_valid(h) or k.get("look_target") == h:
		k.set("look_target", null)
	k.remove_meta(IZ)


func _bas(k: Node3D, e: Dictionary) -> void:
	var r := k.get("rig") as Rig
	if r == null or r.head == null or r.lock > 0 or not is_instance_valid(e["hedef"]):
		return
	var kafa := r.head.global_position
	var h := Donus.bas_yeri(e["hedef"], kafa.y)
	var goz := h
	var kay: Vector2 = e["kay"]
	if float(e["kac_t"]) > 0.0 and e["kac"] != Vector3.INF:
		goz = e["kac"]
		var v1 := (h - kafa).normalized()
		var v2 := (goz - kafa).normalized()
		h = kafa + v1.slerp(v2, KAC_BAS) * 2.0 if v1.dot(v2) > -0.95 and v1.is_normalized() and v2.is_normalized() else goz
	elif kay != Vector2.ZERO and k != konusan:
		var v := (h - kafa).rotated(Vector3.UP, kay.x)
		h = kafa + v + Vector3(0, kay.y * v.length(), 0)
	var kat: float = e["kat"]
	if int(e["tur"]) == 1:
		var b := k.global_transform.basis.orthonormalized()
		var y := b.inverse() * (h - r.head.global_position)
		var a := atan2(y.x, y.z)
		if absf(a) > ARKA:
			return
		if kat < 1.0:
			var u := Vector2(y.x, y.z).length()
			h = r.head.global_position + b * Vector3(sin(a * kat) * u, y.y * kat, cos(a * kat) * u)
	Donus.bak_yaz(k, h, BAK, goz)


## Öbek sonları: onay, kaçamak bakış, konuşanın öteki dinleyene bakması
func _obek_bak() -> void:
	if _obek.is_empty():
		if _t < _kendi_obek:
			return
		_kendi_obek = _t + _rng.randf_range(OBEK.x, OBEK.y)
	else:
		if _oi >= _obek.size() or _t < float(_obek[_oi]):
			return
		_oi += 1
	var n := 0      # öbek sonunda kıpırdayanlar sırayla
	for k: Variant in _k:
		if not is_instance_valid(k):
			continue
		var e: Dictionary = _k[k]
		if e["gider"] or float(e["bekle"]) > 0.0 or float(e["kac_t"]) > 0.0:
			continue
		if k == konusan:
			var o := _baska(k, muhatap)
			if o != Vector3.INF and _rng.randf() < GEZ:
				_kac(e, o)
			continue
		var r = k.get("rig")
		if _rng.randf() < ONAY and float(e["onay_t"]) <= 0.0 and r.has_method("onay"):
			_onayla(r, _rng.randf_range(ONAY_GUC.x, ONAY_GUC.y), _rng.randf_range(ONAY_GEC.x, ONAY_GEC.y) + KIP_ARA * n)
			e["onay_t"] = ONAY_ARA
			e["kip_t"] = _rng.randf_range(KIP.x, KIP.y) + KIP_ARA * n
			n += 1
		elif _rng.randf() < KACIS:
			var o := _baska(k, konusan) if _rng.randf() < 0.5 else Vector3.INF
			if o == Vector3.INF:      # önüne, biraz yana ve aşağı
				var a := _rng.randf_range(0.35, 0.6) * (1.0 if _rng.randf() < 0.5 else -1.0)
				o = (r as Rig).head.global_position + (k as Node3D).global_transform.basis.orthonormalized() * Vector3(sin(a) * 2.0, -0.35, cos(a) * 2.0)
			_kac(e, o)


func _kac(e: Dictionary, yer: Vector3) -> void:
	e["kac"] = yer
	e["kac_t"] = _rng.randf_range(KACIS_SN.x, KACIS_SN.y)


## Halkadaki rastgele bir başkasının başı (oyuncu da: "genel")
func _baska(k: Variant, haric: Node3D) -> Vector3:
	var l: Array = []
	for o: Variant in _k:
		if o != k and o != haric and is_instance_valid(o):
			l.append(o)
	if _genel != null and is_instance_valid(_genel) and _genel != haric and _genel != k:
		l.append(_genel)
	return Donus.bas_yeri(l[_rng.randi() % l.size()]) if not l.is_empty() else Vector3.INF


func _exit_tree() -> void:
	for k: Variant in _k:
		if is_instance_valid(k):
			_birakti(k)
	_k = {}
