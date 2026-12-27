extends Node3D
## TEPEYE VARIŞ: "çatıdayım, geldim" sözü ve görevi. Yalnız yüksekliğe bakan alan, oyuncu daha rampada ya da duvarda asılıyken
## söylüyordu. Burada ölçü: ayağı DÜZ yerde, tırmanmıyor, merdivende değil ve (acik ise) başının üstü gök.
##   TepeTetik.kur(ust, AABB(...), func(p: Player) -> void: …, {"acik": true, "sure": 0.35})   · hazır ölçü: TepeTetik.ustte(player)
## kutu: AYAĞIN olacağı yer (ust'ün yerelinde). Ayar: acik (kemerli, çatılı katta false), sure (orada kaç sn durunca). Bir kez çalar.
## Hiç çalmama tehlikesine karşı: kutuda kıpırdamadan DURGUN sn duran için zeminin eğimine bakılmaz.

const Kap := preload("res://scripts/level/tepe_tetik.gd")
const GOK := 40.0            # başın üstünde bu kadar boşluk "açık hava" sayılır (m)
const EGIM := 12.0           # bundan dik zemin (derece) rampadır: varılmış sayılmaz
const ARA := 0.12            # yoklama aralığı (sn)
const DURGUN := 1.0          # bu kadar kıpırdamadan durana eğim sorulmaz (sn)

var kutu: AABB
var is_: Callable
var acik := true
var sure := 0.35
var _t := 0.0
var _durdu := 0.0
var _durgun := 0.0


static func kur(ust: Node3D, p_kutu: AABB, p_is: Callable, ayar := {}) -> Node3D:
	var n: Node3D = Kap.new()
	n.name = "TepeTetik"
	n.kutu = p_kutu
	n.is_ = p_is
	n.acik = ayar.get("acik", true)
	n.sure = float(ayar.get("sure", 0.35))
	ust.add_child(n)
	return n


## Oyuncu bir yerin üstünde ayakta mı (gok: üstü de açık mı; duz: zemin de düz mü)
static func ustte(p: Player, gok := true, duz := true) -> bool:
	if p == null or not p.is_inside_tree() or not p.is_on_floor() or p.ladder != null:
		return false
	if p.traversal != null and p.traversal.state != "":
		return false
	if duz and p.get_floor_angle() > deg_to_rad(EGIM):
		return false
	return not gok or ustu_acik(p)


## Başın üstünde görünen bir katı yok (görünmez sınırlar tavan sayılmaz)
static func ustu_acik(p: Player) -> bool:
	var bas := p.global_position + Vector3(0, 1.5, 0)
	var atla: Array[RID] = [p.get_rid()]
	for i in 6:
		var h := p.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(bas, bas + Vector3(0, GOK, 0), 1, atla))
		if h.is_empty():
			return true
		if Unclip.standable(h["collider"], int(h.get("shape", 0))):
			return false
		atla.append(h["rid"])
	return true


func _physics_process(delta: float) -> void:
	_t += delta
	if _t < ARA:
		return
	var gecen := _t
	_t = 0.0
	var p := get_tree().get_first_node_in_group("player") as Player
	if p == null or not kutu.has_point(to_local(p.global_position)) or not ustte(p, acik, false):
		_durdu = 0.0
		_durgun = 0.0
		return
	_durdu = _durdu + gecen if ustte(p, false) else 0.0
	_durgun = _durgun + gecen if Vector2(p.velocity.x, p.velocity.z).length() < 0.3 else 0.0
	if _durdu >= sure or _durgun >= DURGUN:
		set_physics_process(false)
		is_.call(p)
