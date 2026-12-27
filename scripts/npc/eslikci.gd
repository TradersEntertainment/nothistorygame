extends Node
## EŞLİKÇİ: oyuncu serbestken yanında gezen yol arkadaşı. Önüne geçmez, yasak yerde (nişan hattı, topun önü) durmaz, istenen yere gidip
##   durur, işi bitince yeniden peşine takılır. Zemine basar, katıya girmez, adımı duyulur.
## Kurulum: var e := Eslikci.kur(host, kisi, oyuncu, {"kalk": 2.6})      (const Eslikci := preload("res://scripts/npc/eslikci.gd"))
##   e.yaninda()                    peşinden gelir (kuruluşta böyledir)
##   e.yerinde(yer, bak)            yere gidip durur; yer: Vector3 ya da (() -> Vector3: yürüyen bir şeyin yanı); varınca `vardi`
##   e.nobet(ev, bak, ne_zaman)     evinde durur; ne_zaman() true oldukça oyuncunun peşinden gider, sonra evine döner
##   e.yasak.append(func(p: Vector3) -> bool: …)      true dönen yerde durulmaz (dünya noktası)
##   e.dur()                        bırakır: kişiyi bölüm kullanır
## Ayarlar: AYAR tablosu.

signal vardi

const PARCA := 6.0
const Pesinden := preload("res://scripts/npc/pesinden.gd")
const KisiAdim := preload("res://scripts/ses/kisi_adim.gd")
const AYAR := {
	"yerler": [Vector2(1.25, 0.35), Vector2(-1.25, 0.35), Vector2(1.05, 1.5), Vector2(-1.05, 1.5), Vector2(0.0, 2.3)],      # oyuncuya göre: x sağı, y gerisi (m); ilk uygun olan
	"kalk": 2.7,                # duran oyuncudan bundan uzak kalınca yürür
	"kalk_yururken": 0.8,       # oyuncu yürürken: kendi yerinden bu kadar geride kalınca
	"yakin": 0.6,               # bundan yakınsa açılır
	"dur": 0.3,
	"hiz": 1.7, "hizli": 4.4,   # yanındayken, geride kalınca (m/sn)
	"r": 0.26,
	"bos": 0.78,                # oyuncuya bundan yakın girmez: kendisi yana kayar, oyuncu yerinden oynamaz (kişiler 0,62 m'de oyuncuyu iter: Player._separate_from_persons)
	"acik": 1.0,                # oyuncunun bu kadar yakınından geçmez, çevresinden dolanır (arkasından geçmeyi yeğler)
	"aralik": 0.8,              # öbür eşlikçilerden bu kadar açık durur
	"adim_sesi": true,
	"bak": null,                # dururken baktığı (yoksa oyuncu)
}

var a := {}
var kisi: Node3D
var oyuncu: Node3D
var kip := "yaninda"            # yaninda | yerinde | nobet
var yasak: Array[Callable] = []
var bitti := false
var _p: RefCounted
var _yer: Variant = null
var _bak: Variant = null
var _ne_zaman: Callable
var _gidiyor := false
var _i := 0                     # seçili yer
var _sec_t := 0.0
var _yon := Vector3.FORWARD     # oyuncunun gidişi (dönen baş yeri savurmasın)
var _son := Vector3.INF
var _vardi := false
var _ara := Vector3.INF         # takılınca gidilen ara nokta
var _ara_t := 0.0
var _tk_yer := Vector3.INF      # takılma ölçüsü: son ilerlediği yer, süre; hedefe en yakın geldiği uzaklık, hedef, geçen süre
var _tk_t := 0.0
var _tk_en := INF
var _tk_g := Vector3.INF
var _tk_top := 0.0
var _bizim := false             # "no_block" işaretini biz mi koyduk
var _taraf := 0.0               # dolanma yönü: yarı yolda değişmez


static func kur(host: Node, k: Node3D, o: Node3D, ayar := {}) -> Node:
	var e: Node = (load("res://scripts/npc/eslikci.gd") as GDScript).new()
	e.name = "Eslikci"
	e.a = AYAR.merged(ayar, true)
	e.kisi = k
	e.oyuncu = o
	# Bir kişiyi aynı anda iki parça yürütmez (npc/yoldas.gd ile ortak işaret)
	var eski: Variant = k.get_meta("yoldas") if k.has_meta("yoldas") else null
	if is_instance_valid(eski):
		eski.dur()
	k.set_meta("yoldas", e)
	e._p = Pesinden.new(k, float(e.a["r"]))
	e._p.yakin_hiz = float(e.a["hiz"])
	e._p.uzak_hiz = float(e.a["hizli"])
	var bk := -o.global_basis.z * Vector3(1, 0, 1)
	if bk.length() > 0.1:
		e._yon = bk.normalized()      # yanı, oyuncunun o an baktığı yöne göre
	host.add_child(e)
	e.add_to_group("eslikciler")
	if bool(e.a["adim_sesi"]) and k.get_node_or_null("KisiAdim") == null:
		KisiAdim.kur(k)
	return e


func yaninda() -> void:
	kip = "yaninda"
	_bak = null
	_gidiyor = false


func yerinde(yer: Variant, bak: Variant = null) -> void:
	kip = "yerinde"
	_yer = yer
	_bak = bak
	_vardi = false
	_gidiyor = true


func nobet(ev: Variant, bak: Variant, ne_zaman: Callable) -> void:
	yerinde(ev, bak)
	kip = "nobet"
	_ne_zaman = ne_zaman


## Nöbette şu an oyuncunun peşinde mi, evinde mi
func pesinde() -> bool:
	return kip == "yaninda" or (kip == "nobet" and _ne_zaman.is_valid() and bool(_ne_zaman.call()))


func evinde() -> bool:
	return not pesinde() and _vardi


func dur() -> void:
	if bitti:
		return
	bitti = true
	set_physics_process(false)
	_itmez(false)
	queue_free()


static func _duz(p: Vector3, q: Vector3) -> float:
	return Vector2(p.x - q.x, p.z - q.z).length()


func _yasakta(p: Vector3) -> bool:
	for f in yasak:
		if f.is_valid() and bool(f.call(p)):
			return true
	return false


## Oyuncunun yanındaki i. yer (dünya)
func _aday(i: int) -> Vector3:
	var q: Vector2 = a["yerler"][i]
	return oyuncu.global_position + _yon.cross(Vector3.UP) * q.x - _yon * q.y


func _sec() -> void:
	var n: int = (a["yerler"] as Array).size()
	var en := INF
	for i in n:
		if _yasakta(_aday(i)):
			continue
		var puan := i * 0.55 + _duz(_aday(i), kisi.global_position) * 0.5 - (0.8 if i == _i else 0.0)
		if puan < en:
			en = puan
			_i = i


func _physics_process(delta: float) -> void:
	if bitti or delta <= 0.0:
		return
	if not is_instance_valid(kisi) or not is_instance_valid(oyuncu) or not kisi.is_inside_tree() or not oyuncu.is_inside_tree():
		dur()
		return
	var o := oyuncu.global_position
	var h := Vector3.ZERO if _son == Vector3.INF or _duz(o, _son) > 1.5 else (o - _son) * Vector3(1, 0, 1) / delta
	_son = o
	_itmez(h.length() < 0.5)
	var on := h.normalized() if h.length() > 0.5 else (-oyuncu.global_basis.z * Vector3(1, 0, 1)).normalized()
	if h.length() > 0.5:      # duran oyuncu başını çevirince kimse yer değiştirmez
		_yon = _yon.slerp(on, 1.0 - exp(-4.0 * delta)).normalized() if _yon.dot(on) > -0.98 else on
	if pesinde():
		_yaninda(delta, h.length())
	else:
		_yerinde(delta)


func _yaninda(delta: float, o_hiz: float) -> void:
	_vardi = false
	var d := _duz(kisi.global_position, oyuncu.global_position)
	_sec_t -= delta
	if _sec_t <= 0.0:
		_sec_t = 0.3
		if d > float(a["kalk"]) or d < float(a["yakin"]) or _yasakta(kisi.global_position) \
				or (o_hiz > 0.5 and _duz(kisi.global_position, _aday(_i)) > float(a["kalk_yururken"])):
			_gidiyor = true
		if _gidiyor:
			_sec()
	var g := _aday(_i)
	# Yanında yürürken oyuncunun hızına uyar, geride kaldıkça açılır
	_p.yakin_hiz = clampf(o_hiz + (_duz(kisi.global_position, g) - 0.5) * 1.2, float(a["hiz"]) * 0.8, float(a["hizli"]))
	if _gidiyor and _yuru(delta, g) and o_hiz < 0.3:
		_gidiyor = false
	_don(delta)


func _yerinde(delta: float) -> void:
	var g: Vector3 = (_yer as Callable).call() if _yer is Callable else _yer
	if not _gidiyor and _duz(kisi.global_position, g) > float(a["dur"]) * 2.0 + 0.1:
		_gidiyor = true
	if _gidiyor and _yuru(delta, g, true):
		_gidiyor = false
	if not _gidiyor and not _vardi:
		_vardi = true
		vardi.emit()
	_don(delta)


## Hedefe giden düz yol oyuncunun dibinden geçiyorsa ara nokta: çevresinden, önce arkasından
func _dolan(p: Vector3, g: Vector3) -> Vector3:
	var o := oyuncu.global_position
	var v := (g - p) * Vector3(1, 0, 1)
	var acik := float(a["acik"])
	var u := v.length()
	if u < 0.3 or _duz(g, o) < acik:
		_taraf = 0.0
		return g
	v /= u
	var k := p + v * clampf(((o - p) * Vector3(1, 0, 1)).dot(v), 0.0, u)
	if _duz(k, o) >= acik:
		_taraf = 0.0
		return g
	var yan := v.cross(Vector3.UP)
	if _taraf == 0.0:
		var ileri := (-oyuncu.global_basis.z * Vector3(1, 0, 1)).normalized()
		var en := INF
		for s: float in [1.0, -1.0]:
			var q := o + yan * s * acik * 1.35
			var puan := _duz(p, q) + _duz(q, g) + 1.6 * maxf(0.0, yan.dot(ileri) * s)
			if puan < en:
				en = puan
				_taraf = s
	var r := o + yan * _taraf * acik * 1.35 + v * 0.45
	return Vector3(r.x, p.y, r.z)


## Öbür eşlikçilerin içinden geçmesin: yakın olandan uzağa itiş
func _it(p: Vector3) -> Vector3:
	var t := Vector3.ZERO
	var ara := float(a["aralik"])
	for e: Node in get_tree().get_nodes_in_group("eslikciler"):
		if e == self or e.bitti or not is_instance_valid(e.kisi):
			continue
		var d := (p - (e.kisi as Node3D).global_position) * Vector3(1, 0, 1)
		if d.length() < ara and d.length() > 0.01:
			t += d.normalized() * (ara - d.length()) * 1.6
	return t


## Duran oyuncu yol arkadaşı yüzünden yerinden oynamaz
func _itmez(ac: bool) -> void:
	if not is_instance_valid(kisi) or ac == _bizim:
		return
	if ac and not kisi.has_meta("no_block"):
		kisi.set_meta("no_block", true)
		_bizim = true
	elif not ac:
		kisi.remove_meta("no_block")
		_bizim = false


## Oyuncunun dibine girdiyse yana kayar: gittiği yöne göre çevresinden, durağansa düz uzağa
func _acil(once: Vector3) -> void:
	var o := oyuncu.global_position
	var bos := float(a["bos"])
	var p := kisi.global_position
	if absf(p.y - o.y) > 1.2 or _duz(p, o) >= bos:
		return
	var d := (p - o) * Vector3(1, 0, 1)
	if d.length() < 0.02:
		d = (once - o) * Vector3(1, 0, 1) if _duz(once, o) > 0.02 else oyuncu.global_basis.x
	var q := o + d.normalized() * bos
	var yol := (q - p) * Vector3(1, 0, 1)
	kisi.global_position += yol.limit_length(0.12)


const TAKILMA := {"sn": 0.6, "yol": 0.12, "ara_sn": 3.0, "uzak": [0.7, 1.2, 1.8, 2.6], "yon": 16, "son_sn": 9.0}

## Önü kapalı kaldıysa (açık kapı kanadının arkası, dar köşe) ara nokta: ona da ondan hedefe de düz yol açık olan en kısası.
## Yine de yaklaşamıyorsa son_sn sonra, kamera görmezken (iki katı sürede her hâlde) hedefe konur: beklenen kişi hiçbir yerde kalmaz
func _ara_yol(delta: float, p: Vector3, g: Vector3) -> Vector3:
	var uz := _duz(p, g)
	if uz < _tk_en - 0.3 or g.distance_to(_tk_g) > 1.5:
		_tk_en = uz
		_tk_g = g
		_tk_top = 0.0
	_tk_top += delta
	if kip != "yaninda" and not pesinde() and _tk_top > float(TAKILMA["son_sn"]) and uz > 0.6:
		var cam := get_viewport().get_camera_3d()
		if cam == null or _tk_top > float(TAKILMA["son_sn"]) * 2.0 or not (cam.is_position_in_frustum(p) or cam.is_position_in_frustum(g)):
			_tk_top = 0.0
			_ara = Vector3.INF
			kisi.global_position = g
			return g
	if _ara != Vector3.INF:
		_ara_t -= delta
		if _duz(p, _ara) > 0.3 and _ara_t > 0.0:
			return _ara
		_ara = Vector3.INF
		_tk_t = 0.0
	if _duz(p, _tk_yer) > float(TAKILMA["yol"]):
		_tk_yer = p
		_tk_t = 0.0
		return g
	_tk_t += delta
	if _tk_t < float(TAKILMA["sn"]) or uz < 0.6:
		return g
	_tk_t = 0.0
	var en := INF
	var n: int = TAKILMA["yon"]
	for m: float in TAKILMA["uzak"]:
		for i in n:
			var q := p + Vector3(m, 0, 0).rotated(Vector3.UP, TAU * i / n)
			if _yasakta(q) or _p._dolu(q) or not _p._acik(p, q):
				continue
			var puan := m + _duz(q, g) + (0.0 if _p._acik(q, q + (g - q).limit_length(PARCA)) else 5.0)
			if puan < en:
				en = puan
				_ara = q
	_ara_t = float(TAKILMA["ara_sn"])
	return _ara if _ara != Vector3.INF else g


## Bir kare yürür; vardıysa true. tek: oyuncuya bakmadan kendi yoluna (uzaksa parça parça; Pesinden 9 m'den ötesine düz bakmaz)
func _yuru(delta: float, g: Vector3, tek := false) -> bool:
	var once := kisi.global_position
	var son := g
	g = _ara_yol(delta, once, g)
	if _ara == Vector3.INF:
		g = _dolan(once, g)
	if _duz(once, g) > 0.9:
		g += _it(once)
	if tek:
		_p._iz.clear()
		_p.yakin_hiz = lerpf(float(a["hiz"]), float(a["hizli"]) * 0.75, smoothstep(5.0, 14.0, _duz(once, g)))
		var to := (g - once) * Vector3(1, 0, 1)
		var ara := once + to.limit_length(PARCA)
		_p.adim(delta, kisi, g if to.length() <= PARCA else Vector3(ara.x, once.y, ara.z), float(a["dur"]))
	else:
		_p.adim(delta, oyuncu, g, float(a["dur"]))
	_acil(once)
	var y := (kisi.global_position - once) * Vector3(1, 0, 1)
	if y.length() > 0.25 * delta:
		kisi.set("look_target", null)
		kisi.global_rotation.y = lerp_angle(kisi.global_rotation.y, atan2(y.x, y.z), 1.0 - exp(-7.0 * delta))
		return false
	return _duz(kisi.global_position, son) < float(a["dur"]) + 0.12


## Dururken baktığına döner (yer, kişi ya da oyuncu)
func _don(delta: float) -> void:
	if _gidiyor or bool(kisi.get("_busy")):
		return
	var b: Variant = _bak if _bak != null else (a["bak"] if a["bak"] != null else oyuncu)
	if b is Object and not is_instance_valid(b):
		b = oyuncu
	if b is Node3D:
		kisi.set("look_target", b)
	var q: Vector3 = (b as Node3D).global_position if b is Node3D else b
	var f := q - kisi.global_position
	if Vector2(f.x, f.z).length() > 0.3:
		kisi.global_rotation.y = lerp_angle(kisi.global_rotation.y, atan2(f.x, f.z), 1.0 - exp(-3.5 * delta))
