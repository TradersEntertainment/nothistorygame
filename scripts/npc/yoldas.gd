extends Node
## Yol arkadaşı: konuşan kişi, oyuncu SERBESTKEN onunla yürür (söz oyuncuyu durdurmasın diye; sözü hud.soz_akisi söyler).
##   const Yoldas := preload("res://scripts/npc/yoldas.gd")
##   var y := Yoldas.onden(lutfi, player, [nokta1, nokta2, hedef], {"hiz": 1.9})     önden götürür (Walker.go: zemine basar, katıdan
##       geçmez). Oyuncu "geri" m'den çok geride kalırsa yavaşlar, durur, ona döner ve bekler; "yakin" m'ye gelince (ya da
##       oyuncu öne geçince) sürer. Oyuncu dibindeyse ya da öndeyse hızlanır ("hizli"). Varınca durur, oyuncuya bakar: `vardi`.
##   var y := Yoldas.yaninda(lutfi, player, {"yan": 1.15, "ileri": 0.9})             oyuncunun yanında yürür (Bölüm 6'da Lütfi)
##   y.dur()          bırakır: kişi olduğu yerde kalır, bölüm onu yeniden kullanabilir
##   y.bitti          vardı ya da bırakıldı (düğüm sahneyle silinir: iş bitince de y.bitti, y.bekliyor sorulabilir)
## Hızlı otomatik testte (PACE değilse) kişi doğrudan son noktadadır. Duraklatmada durur. Düğüm sahneyle birlikte silinir: kayıttan
## yüklenince bölüm yeniden kurar, saklanacak durumu yoktur.

const Pesinden := preload("res://scripts/npc/pesinden.gd")

signal vardi

var kisi: Node3D
var oyuncu: Player
var yol: Array = []
var hiz := 1.9
var hizli := 3.0
var geri := 6.0
var yakin := 3.6
var bitti := false
var bekliyor := false            # oyuncuyu bekliyor (söz de bekleyebilir: soz_akisi'nin "bekle"si)
var _w: Walker
var _i := 0
var _bek := 0.0
var _el := false
var _en := INF                    # sıradaki noktaya en çok ne kadar yaklaştı
var _tik := 0.0                 # ne zamandır yaklaşamıyor (önü kapalı)
var _p: RefCounted               # yaninda: Pesinden
var _yan := 1.15
var _ileri := 0.9


static func onden(k: Node3D, o: Player, noktalar: Array, opts := {}) -> Node:
	var y = load("res://scripts/npc/yoldas.gd").new()
	_eskiyi_birak(k, y)
	y.kisi = k
	y.oyuncu = o
	y.yol = noktalar.duplicate()
	y.hiz = float(opts.get("hiz", 1.9))
	y.hizli = float(opts.get("hizli", maxf(y.hiz, 3.0)))
	y.geri = float(opts.get("geri", 6.0))
	y.yakin = float(opts.get("yakin", 3.6))
	y.name = "Yoldas"
	k.get_parent().add_child(y)
	y._basla()
	return y


static func yaninda(k: Node3D, o: Player, opts := {}) -> Node:
	var y = load("res://scripts/npc/yoldas.gd").new()
	_eskiyi_birak(k, y)
	y.kisi = k
	y.oyuncu = o
	y._p = Pesinden.new(k, 0.26)
	y._p.yakin_hiz = float(opts.get("hiz", 2.6))
	y._p.uzak_hiz = float(opts.get("hizli", 5.4))
	y._yan = float(opts.get("yan", 1.15))
	y._ileri = float(opts.get("ileri", 0.9))
	y.name = "Yoldas"
	k.set("look_target", null)
	k.get_parent().add_child(y)
	return y


## Bir kişiyi aynı anda iki yoldaş yürütmez: yenisi gelince eskisi bırakır
static func _eskiyi_birak(k: Node3D, y: Node) -> void:
	var e = k.get_meta("yoldas") if k.has_meta("yoldas") else null
	if is_instance_valid(e):
		e.dur()
	k.set_meta("yoldas", y)


func _basla() -> void:
	if yol.is_empty():
		_var.call_deferred()
		return
	kisi.set("look_target", oyuncu)      # yürürken gövdesi yola, durunca oyuncuya döner (Stage.gaze_dir)
	if Stage.fast() or not (kisi is Person):
		await Stage.approach(kisi, yol[-1], 0.0, hiz)
		_var.call_deferred()


func dur() -> void:
	if bitti:
		return
	bitti = true
	bekliyor = false
	_birak()
	set_physics_process(false)


func _birak() -> void:
	if is_instance_valid(_w):
		_w.queue_free()
	_w = null


func _var() -> void:
	if bitti:
		return
	bitti = true
	bekliyor = false
	_birak()
	set_physics_process(false)
	vardi.emit()


func _exit_tree() -> void:
	bitti = true
	_birak()


static func _duz(a: Vector3, b: Vector3) -> float:
	return Vector2(a.x - b.x, a.z - b.z).length()


## Yolun kalanı (m). Yalnız sıradaki dönemece bakılınca birkaç dönemeç öne geçen oyuncu "geride" sanılıyor, kişi onu
## sonsuza dek bekliyordu: oyuncu, yakınında durduğu durağa göre ölçülür
const DURAK_YAKIN := 9.0

func _kalan(p: Vector3, sirada := false) -> float:
	var son := 0.0
	var en := INF
	for j in range(yol.size() - 1, _i - 1, -1):
		var u := _duz(p, yol[j])
		if j == _i or (not sirada and u < DURAK_YAKIN):
			en = minf(en, u + son)
		if j > _i:
			son += _duz(yol[j], yol[j - 1])
	return en


func _physics_process(delta: float) -> void:
	if bitti:
		return
	if not is_instance_valid(kisi) or not is_instance_valid(oyuncu) or not kisi.is_inside_tree() or not oyuncu.is_inside_tree():
		dur()
		return
	if _p != null:
		_yandan(delta)
		return
	if yol.is_empty() or Stage.fast() or not (kisi is Person):
		return
	var k := kisi.global_position
	var o := oyuncu.global_position
	# Dönemecin içinden geçilir: ara noktada durup yeniden kalkmaz
	while _i < yol.size() - 1 and _duz(k, yol[_i]) < 0.9:
		_i += 1
		_en = INF
		_git(false)
	if _i == yol.size() - 1 and _duz(k, yol[_i]) < 0.25:
		_var()
		return
	var d := _duz(k, o)
	var onde := _kalan(o) < _kalan(k, true) - 0.4      # oyuncu öne geçti: beklenmez, yetişilir
	if bekliyor:
		_bek += delta
		if d < yakin or onde:
			bekliyor = false
			_git(true)
			return
		if is_instance_valid(_w) and _bek > 0.6:
			_birak()             # durdu: gövdesi oyuncuya döner
		if _bek > 2.5 and not _el and not bool(kisi.get("talking")):
			_el = true           # bir kez el eder
			kisi.call("emote", "wave")
		return
	if d > geri and not onde:
		bekliyor = true
		_bek = 0.0
		_el = false
		if is_instance_valid(_w):
			_w.speed = 0.0       # iki adımda durur
		return
	if not is_instance_valid(_w):
		# Yürüyüş kısa sürede bittiyse (önü dolu, süresi doldu) hedefe yeterince yakınsa varmış sayılır, değilse yeniden dener
		if _i == yol.size() - 1 and _duz(k, yol[_i]) < 1.0:
			_var()
			return
		_git(true)
		return
	# Önü kapalıysa sonsuza dek itişmez: ara nokta atlanır, son noktada olduğu yerde varmış sayılır (bekleyen bölüm takılmaz)
	if _duz(k, yol[_i]) < _en - 0.3:
		_en = _duz(k, yol[_i])
		_tik = 0.0
	else:
		_tik += delta * (0.35 if d < 1.5 else 1.0)      # önündeki oyuncuysa daha sabırlı
		if _tik > 3.0:
			_tik = 0.0
			_en = INF
			if _i == yol.size() - 1:
				_var()
				return
			_i += 1
			_git(true)
	var ist := hizli if onde or d < 2.2 else lerpf(hiz, hizli, clampf((3.6 - d) / 1.4, 0.0, 1.0))
	_w.speed = move_toward(_w.speed, ist, 2.0 * delta)


## Sıradaki noktaya yürüyüş; süren yürüyüşün hızı korunur
func _git(bastan: bool) -> void:
	var h := 0.0 if bastan or not is_instance_valid(_w) else _w._hiz
	var s := hiz if bastan or not is_instance_valid(_w) else _w.speed
	_birak()
	_w = Walker.go(kisi as Person, yol[_i], maxf(s, hiz))
	_w.ground = true
	_w._hiz = maxf(_w._hiz, h)


func _yandan(delta: float) -> void:
	var once := kisi.global_position
	var b := oyuncu.global_transform.basis
	var on := Vector3(-b.z.x, 0, -b.z.z).normalized()
	_p.adim(delta, oyuncu, oyuncu.global_position + Vector3(b.x.x, 0, b.x.z).normalized() * _yan + on * _ileri, 0.55)
	var y := kisi.global_position - once
	y.y = 0.0
	if y.length() > 0.2 * delta:
		kisi.rotation.y = lerp_angle(kisi.rotation.y, atan2(y.x, y.z), clampf(delta * 7.0, 0.0, 1.0))
	elif not bool(kisi.get("_busy")):
		var o := oyuncu.global_position - kisi.global_position
		kisi.rotation.y = lerp_angle(kisi.rotation.y, atan2(o.x, o.z), clampf(delta * 3.0, 0.0, 1.0))
