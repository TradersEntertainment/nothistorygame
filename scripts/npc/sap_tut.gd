extends Node
## MIZRAK UZATMA (kalıcı parça): bir kişinin mızrağını duruştan duruşa götürür; sap hiçbir zaman tek karede sıçramaz. Asker de
## kadro kişisi de olur. Eski yol (`rig.activity = "thrust_a/b"`) kadro modelinde sapı yatırmıyor: adam dik mızrakla "dürtüyordu".
##   const SapTut := preload("res://scripts/npc/sap_tut.gd")
##   SapTut.git(kisi, "nobet")            # sap öne yatar, hedefte bekler ("geri": yüklenir, "ileri": iter, "dik": omuza kalkar)
##   SapTut.durt(kisi, 0.42)              # yüklenir, 0,42 sn sonra iter, nöbete döner (sonunda dik: durt(kisi, 0.42, "dik"))
##   SapTut.sallan(kisi, sin(t * 6.0))    # sap bir işe takılı, onunla gidip gelir (−1 geride, 1 uzanmış)
##   SapTut.dibinde(kisi, true)           # kameranın dibindeki: sap dik, uzatmaz
## Gövdeyi, sapı ve elleri npc/mizrak_hamle.gd kurar. Kadro modeli giyili değilse bebeğin iki sabit duruşu kalır.

const MizrakHamle := preload("res://scripts/npc/mizrak_hamle.gd")
## [öne yatma ağırlığı, bunun süresi (sn), geri −1 … uzanmış 1, bunun hızı (1/sn)]
const DURUS := {"dik": [0.0, 0.6, -0.35, 2.0], "nobet": [1.0, 0.4, -0.35, 2.0], "geri": [1.0, 0.2, -1.0, 2.4],
	"ileri": [1.0, 0.1, 1.0, 13.0]}
const UCTA := 0.2             # sn: itişin ucunda kalma

var egim := 0.06              # öne yatan sapın aşağı eğimi (rad; surdan aşağı dürten 0,5'e dek)
var _m := MizrakHamle.new(1)
var _sp: Node3D
var _ne := "dik"
var _is: Array = []           # sıradaki duruşlar: [sn, duruş]
var _elle := INF              # sallan(): h doğrudan verilir
var _elle_t := 0.0


## Kişinin parçası; yoksa kurulur. Elinde mızrak yoksa null
static func al(p: Node3D, kur := true) -> Node:
	if not is_instance_valid(p):
		return null
	var n := p.get_node_or_null("SapTut")
	if n != null or not kur:
		return n
	var sp := p.find_child("Spear", true, false) as Node3D
	if sp == null or p.get("rig") == null:
		return null
	n = (load("res://scripts/npc/sap_tut.gd") as GDScript).new()
	n.name = "SapTut"
	n._sp = sp
	p.add_child(n)
	return n


## true: kişide mızrak var, duruşa gidiyor
static func git(p: Node3D, ne: String, p_egim := 0.06) -> bool:
	var n := al(p, ne != "dik")
	if n == null:
		return false
	if ne != "dik":
		_kosu_bitti(p)
	n.egim = p_egim
	n._is.clear()
	n._ne = ne
	n._elle = INF
	return true


## Yürüyüşünden yeni duran kişide koşu duruşu kalıyordu: sap inmiyor, adam bir ayağı havada donuyordu
static func _kosu_bitti(p: Node3D) -> void:
	if str(p.rig.activity).begins_with("run"):
		p.rig.activity = ""


## Tek dürtüş: `haber` sn yüklenir (oyuncu bunu görüp kaçar), iter, `son` duruşuna döner
static func durt(p: Node3D, haber := 0.3, son := "nobet", p_egim := 0.06) -> bool:
	if not git(p, "geri", p_egim):
		return false
	al(p)._is = [[haber, "ileri"], [UCTA, son]]
	return true


static func sallan(p: Node3D, h: float, p_egim := 0.06) -> bool:
	var n := al(p)
	if n == null:
		return false
	_kosu_bitti(p)
	n.egim = p_egim
	n._is.clear()
	n._ne = "nobet"
	n._elle = clampf(h, -1.0, 1.0)
	n._elle_t = 0.25          # çağıran susarsa nöbete döner
	return true


static func dibinde(p: Node3D, evet: bool, p_egim := 0.06) -> bool:
	return git(p, "dik" if evet else "nobet", p_egim)


func _process(dt: float) -> void:
	var p := get_parent() as Node3D
	if p == null or not is_instance_valid(_sp) or not p.is_ancestor_of(_sp):      # mızrak elden gitti
		_birak(p)
		return
	if not _is.is_empty():
		_is[0][0] -= dt
		if _is[0][0] <= 0.0:
			_ne = _is.pop_front()[1]
	var a: Array = DURUS[_ne]
	_elle_t -= dt
	if _elle_t <= 0.0:
		_elle = INF
	_m.h = move_toward(_m.h, a[2] if _elle == INF else _elle, dt * (float(a[3]) if _elle == INF else 14.0))
	_m.k = move_toward(_m.k, a[0], dt / float(a[1])) if p.is_visible_in_tree() else float(a[0])
	# Yürüyen, düşen, ölen kişinin gövdesi başkasının işinde: sap iner, o iş ezilmez
	if not str(p.rig.activity) in ["", "hamle", "thrust_a", "thrust_b"]:
		_m.k = 0.0
		if _sp.has_meta("hamle"):
			_sp.remove_meta("hamle")
	elif MizrakHamle.olur(p, _sp):
		if _m.k > 0.0 and str(p.rig.activity).begins_with("thrust"):
			p.rig.activity = ""
		_m.yaz(p, _sp, egim)
	else:
		p.rig.activity = "" if _m.k <= 0.0 else ("thrust_b" if _m.h > 0.3 else "thrust_a")
	if _m.k <= 0.0 and _ne == "dik" and _is.is_empty():
		_birak(p)


func _birak(p: Node3D) -> void:
	if p != null and p.get("rig") != null:
		MizrakHamle.birak(p, _sp if is_instance_valid(_sp) else null)
	set_process(false)
	name = "SapTutBitti"
	queue_free()
