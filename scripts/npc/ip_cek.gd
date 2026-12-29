extends Node
## KİŞİ İPE ASILIR: yüke döner, iki eli gergin ipin üstünde, ara ara çeker; ip yükten iki eline gelir, ucu arkasından yere sarkar.
## Kadro kişisinde (Person) "haul" işinin kendi kol duruşu yok, adam ipin yanında kolları sarkık duruyordu. Soldier için gerekmez.
##   const IpCek := preload("res://scripts/npc/ip_cek.gd")
##   IpCek.kur(kisi, yuk, ip)      # yuk: ipin bağlı olduğu nokta (dünya) · ip: Stage.rope düğümü (verilmezse kendi ipini kurar)
##   kisi.set_activity("")         # bırakır (iş "haul" olmaktan çıkınca kendini siler; kendi kurduğu ip de gider)
## ayar: r (ipin yarıçapı), renk, sark (yükle el arasındaki sarkma, m), cek (asılınca elin geri gelişi, m), zemin (func(Vector3) -> Vector3)

const AYAR := {"r": 0.03, "renk": Color("c09a68"), "sark": 0.05, "cek": 0.07, "zemin": Callable()}
const ARKA := Vector3(-0.07, 1.02, 0.25)       # arkadaki yumruk, kişinin yerelinde (karnının önünde)
const ARA := 0.21                              # iki yumruk arası (m)
const TIK := 0.033

var kisi: Person
var yuk := Vector3.ZERO
var ip: MeshInstance3D
var a := {}
var _benim := false
var _el: Array = [Vector3.ZERO, Vector3.ZERO]
var _t := 0.0
var _son := 0.0


static func kur(k: Person, p_yuk: Vector3, p_ip: MeshInstance3D = null, ayar := {}) -> Node:
	var eski := k.get_node_or_null("IpCek")
	if eski != null:
		eski.free()
	var n: Node = load("res://scripts/npc/ip_cek.gd").new()
	n.name = "IpCek"
	n.kisi = k
	n.yuk = p_yuk
	n.a = AYAR.merged(ayar, true)
	n.ip = p_ip
	k.set_activity("haul")
	k.add_child(n)
	return n


func _ready() -> void:
	_t = fposmod(float(kisi.get_instance_id() % 97) * 0.37, TAU)      # yan yana duranlar aynı anda asılmasın
	if ip == null:
		_benim = true
		ip = Stage.rope(kisi.get_parent_node_3d(), Vector3.ZERO, Vector3.UP, 0.0, float(a["r"]), a["renk"])
	ip.visible = true
	_eller()
	Stage.grip_hold(kisi, kisi, _el, -1.0, -0.04, {"r": float(a["r"])})
	_cizgi()


func _exit_tree() -> void:
	if _benim and is_instance_valid(ip) and not ip.is_queued_for_deletion():
		ip.queue_free()


func _process(dt: float) -> void:
	if kisi.activity != "haul":
		Stage.grip_release(kisi)
		queue_free()
		return
	_t += dt * 1.7
	_son += dt
	if _son < TIK:
		return
	_son = 0.0
	_eller()
	if is_instance_valid(ip) and ip.visible:
		_cizgi()


func _eller() -> void:
	var u := (kisi.to_local(yuk) - ARKA)
	u.z = maxf(u.z, 0.3)      # yük yanında, arkasında kalsa da kol öne gider
	u = u.normalized()
	u.y = clampf(u.y, -0.5, 0.62)
	var g := smoothstep(0.35, 1.0, sin(_t)) * float(a["cek"])
	_el[0] = ARKA - u.normalized() * g * 0.6 + Vector3(0, 0, g * 0.25)
	_el[1] = (_el[0] as Vector3) + u.normalized() * ARA


func _cizgi() -> void:
	var ust := ip.get_parent_node_3d()
	var on := kisi.to_global(_el[1])
	var arka := kisi.to_global(_el[0])
	var pts := Stage.sag_points(yuk, on, float(a["sark"]) * (1.0 - 0.6 * smoothstep(0.35, 1.0, sin(_t))), 7)
	pts.append(arka)
	pts.append(kisi.to_global(Vector3(-0.2, 0.86, 0.17)))      # serbest uç kalçanın yanından yere
	pts.append(kisi.to_global(Vector3(-0.27, 0.42, 0.1)))
	var yer := kisi.to_global(Vector3(-0.3, 0.04, 0.02))
	var uc := kisi.to_global(Vector3(-0.36, 0.04, -0.5))
	if (a["zemin"] as Callable).is_valid():
		yer = (a["zemin"] as Callable).call(yer) + Vector3(0, 0.035, 0)
		uc = (a["zemin"] as Callable).call(uc) + Vector3(0, 0.035, 0)
	pts.append(yer)
	pts.append(uc)
	var yerel: Array = []
	for p: Vector3 in pts:
		yerel.append(ust.to_local(p) if ust else p)
	Stage.rope_to(ip, yerel)
