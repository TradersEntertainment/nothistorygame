extends Node3D
## Fitil: kıvrık, bükümlü fitil ipi (+Y boyunca). Yakılınca kısalır; ucunda alev, kıvılcım, ince duman ve ışık onunla iner.
## Kurulum: var f := Fitil.kur(fici, Vector3(0.1, 0.78, 0), {"boy": 0.24}); f.yak(8.0) kendi yanar, bitince "bitti" sinyali;
##   f.yak() deyip her karede f.pay(k) ile dışarıdan da yürütülür (0: yeni yandı, 1: dibine vardı)
##   (const Fitil := preload("res://scripts/level/fitil.gd"))
## Ayarlar: boy, r (m), renk, egim (derece), kivrim (kıvrılma payı), alev (en, boy, güç), isik (güç, menzil), isik_renk, ruzgar

signal bitti

const AYAR := {"boy": 0.24, "r": 0.0085, "renk": Color("9a8250"), "egim": Vector3.ZERO, "kivrim": 1.0, "alev": Vector3(0.10, 0.17, 0.42),
	"isik": Vector2(1.3, 3.2), "isik_renk": Color("ffb050"), "ruzgar": Vector3(0.1, 0, -0.25)}
const KALAN := 0.07            # dibinde kalan ip payı
const KIVILCIM_SN := 0.09

var a := {}
var yaniyor := false
var _ip: MeshInstance3D
var _uc: Node3D
var _uc_yer := Vector3.ZERO
var _k := 0.0
var _sn := 0.0
var _t := 0.0


static func kur(host: Node, yer: Vector3, ayar := {}) -> Node3D:
	var f := new()
	f.name = "Fitil"
	f.a = AYAR.merged(ayar, true)
	f.position = yer
	f.rotation_degrees = f.a["egim"]
	host.add_child(f)
	f._ip_kur()
	return f


func _ip_kur() -> void:
	var yol: Array = []
	var kv := float(a["kivrim"])
	for i in 11:
		var t := i / 10.0
		yol.append(Vector3(0.035 * sin(t * 4.2), t * float(a["boy"]), 0.022 * (sin(t * 6.5 + 0.6) - 0.565)) * Vector3(kv, 1, kv))
	_uc_yer = yol[10]
	_ip = MeshInstance3D.new()
	_ip.mesh = Stage.rope_mesh(yol, float(a["r"]), a["renk"])
	_ip.material_override = Stage.rope_material()
	_ip.set_meta("no_walk", true)
	_ip.set_meta("is_golgesiz", true)
	add_child(_ip)


## Ucu tutuşur. sn > 0: o sürede kendi yanıp biter; 0: pay() ile yürütülür
func yak(sn := 0.0) -> void:
	_sn = sn
	if yaniyor:
		return
	yaniyor = true
	_uc = Node3D.new()
	add_child(_uc)
	_uc.basis = basis.inverse()          # alev dik durur
	var al: Vector3 = a["alev"]
	Flame.add(_uc, Vector3(0, -0.02, 0), al.x, al.y, al.z)
	var l := OmniLight3D.new()
	l.light_color = a["isik_renk"]
	l.light_energy = (a["isik"] as Vector2).x
	l.omni_range = (a["isik"] as Vector2).y
	_uc.add_child(l)
	pay(0.0)
	Vfx.smoke_wisp(_uc, _uc.global_position, 1.2, a["ruzgar"]).amount = 10


## Yanan pay: 0 yeni yandı, 1 dibine vardı
func pay(k: float) -> void:
	_k = clampf(k, 0.0, 1.0)
	_ip.scale.y = 1.0 - (1.0 - KALAN) * _k
	if _uc:
		_uc.position = _uc_yer * _ip.scale


func _process(delta: float) -> void:
	if not yaniyor:
		return
	if _sn > 0.0 and _k < 1.0:
		pay(_k + delta / _sn)
		if _k >= 1.0:
			yaniyor = false
			_uc.queue_free()
			_uc = null
			bitti.emit()
			return
	_t -= delta
	if _t <= 0.0:
		_t = KIVILCIM_SN
		var sahne := get_tree().current_scene
		Vfx.sparks(sahne if sahne != null else get_parent(), _uc.global_position, 0.35)
