extends Node
## KAYGAN ZEMİN: yağda, buzda, ıslak güvertede ayağı kayan oyuncu bir yana devrilir; ters yöne basan (A/D) toparlanır, basmayan düşer.
##   var k: Node = (load("res://scripts/player/kaygan.gd") as GDScript).call("kur", self, {"alan": [Rect2(-2, -9, 4, 3)]})
##   sinyaller: kaydi(yon), toparladi, dustu · k.kay(1.0) elle kaydırır · k.kayiyor, k.egim (-1 sol … 1 sağ) · ayarlar AYAR tablosunda

signal kaydi(yon: float)
signal toparladi
signal dustu

const AYAR := {
	"alan": [],                  # kaygan yerler: Rect2 (x, z) dizisi ya da Callable(Vector3) -> bool; boş: yalnız kay() ile
	"tepki": 1.5,                # hiç basmayan bu kadar saniyede düşer
	"guc": 2.4,                  # tuşun toparlama gücü (yanlış yöne basış bunun 0,45'i kadar devirir)
	"pay": 0.25,                 # kaydığı anda basılı duran tuş bu kadar saniye sayılmaz
	"savrul": 1.3,               # devrildiği yana sürüklenme (m/sn)
	"her": 3.0,                  # kaygan yerde her bu kadar yolda bir kayar (m)
	"en_az_hiz": 1.5,            # bundan yavaş yürüyen kaymaz (m/sn)
	"dus_sn": 0.9, "dus_hiz": 0.35,      # düşünce yavaşlama
	"yatis": 0.22,               # başın yatışı (radyan)
	"istem": ["", ""],           # ekrandaki uyarı: [sola bas, sağa bas]; boş: yazmaz
	"tasi": true,                # false: sürüklemeyi ve yavaşlamayı çağıran yapar (yalnız egim okunur)
}
const ILK := 0.28

var ayar := {}
var kayiyor := false
var egim := 0.0
var tus := NAN                   # verilirse klavye yerine bu okunur (-1 … 1): test botu
var _p: Player
var _hud: Hud
var _yol := 0.0
var _dus := 0.0
var _kayma_t := 0.0
var _eski_hiz := 1.0
var _onceki := Vector3.INF


static func kur(host: Node, p_ayar := {}) -> Node:
	var n: Node = (load("res://scripts/player/kaygan.gd") as GDScript).new()
	n.set("ayar", (AYAR as Dictionary).merged(p_ayar, true))
	n.name = "Kaygan"
	host.add_child(n)
	return n


func _ready() -> void:
	process_priority = 60        # oyuncunun kamerası yazıldıktan sonra


## Ayağı kaydırır. yon: -1 sola, 1 sağa devrilir
func kay(yon: float) -> void:
	if kayiyor or _dus > 0.0:
		return
	kayiyor = true
	_kayma_t = 0.0
	egim = signf(yon) * ILK
	Audio.sfx("cloth", -3.0, 1.35)
	Audio.sfx("wood_creak", -8.0, 1.6)
	if _oyuncu():
		_p.flail(0.5)
	kaydi.emit(signf(yon))


func dur() -> void:
	birak()
	queue_free()


func _oyuncu() -> Player:
	if not is_instance_valid(_p):
		_p = get_tree().get_first_node_in_group("player") as Player
		_hud = get_tree().get_first_node_in_group("hud") as Hud
	return _p


func _kaygan_mi(q: Vector3) -> bool:
	var a: Variant = ayar["alan"]
	if a is Callable:
		return (a as Callable).is_valid() and bool((a as Callable).call(q))
	return (a as Array).any(func(r: Rect2) -> bool: return r.has_point(Vector2(q.x, q.z)))


func _process(d: float) -> void:
	if _oyuncu() == null:
		return
	if _dus > 0.0:
		_dus -= d
		if _dus <= 0.0 and ayar["tasi"]:
			_p.speed_mult = _eski_hiz
	if kayiyor:
		_devril(d)
		return
	var q := _p.global_position
	var adim := 0.0 if _onceki == Vector3.INF else Vector2(q.x - _onceki.x, q.z - _onceki.z).length()
	_onceki = q
	if not _kaygan_mi(q):
		_yol = float(ayar["her"])        # girer girmez kayar
		return
	if _p.frozen or _p.pinned or _p.floating or not _p.is_on_floor() or adim < float(ayar["en_az_hiz"]) * d:
		return
	_yol += adim
	if _yol >= float(ayar["her"]):
		_yol = 0.0
		kay(1.0 if randf() < 0.5 else -1.0)


func _devril(d: float) -> void:
	if _p.frozen or _p.pinned or _p.floating:
		birak()
		return
	var g := tus if not is_nan(tus) else Input.get_axis("move_left", "move_right")
	var once := signf(egim)
	_kayma_t += d
	if _kayma_t < float(ayar["pay"]):
		g = 0.0
	elif g * once > 0.0:
		g *= 0.45
	egim += (egim * log(1.0 / ILK) / float(ayar["tepki"]) + g * float(ayar["guc"])) * d
	_p.camera.rotation.z = -egim * float(ayar["yatis"])
	var ist: Array = ayar["istem"]
	if _hud and ist[0] != "":
		_hud.set_qte(ist[0] if once > 0.0 else ist[1])
	if ayar["tasi"]:
		_p.move_and_collide(_p.global_basis.x * egim * float(ayar["savrul"]) * d)
	if absf(egim) >= 1.0:
		birak()
		_dus = float(ayar["dus_sn"])
		_p.flail(0.7)
		_p.shake(1.0)
		Audio.sfx("land_thud", -4.0, 0.9)
		if ayar["tasi"]:
			_eski_hiz = _p.speed_mult
			_p.speed_mult *= float(ayar["dus_hiz"])
		dustu.emit()
	elif egim * once <= 0.06:
		birak()
		toparladi.emit()


func birak() -> void:
	if kayiyor and _hud and (ayar["istem"] as Array)[0] != "":
		_hud.set_qte("")
	kayiyor = false
	egim = 0.0
	_yol = 0.0
