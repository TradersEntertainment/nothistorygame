extends Node
## GEZEN KİŞİ: kişi evi ile verilen yer arasında gidip gelir, uçlarda durup bakınır. Konuşurken, iş yaparken beklemede kalır.
## Kurulum: Gezen.tak(kisi, hedef: Vector3, zemin: Callable, {"bekle": Vector2(3, 8), "hiz": 1.25})   ·   dur() evinde bırakır
## Ayarlar: bekle (uçta durma, sn), hiz (m/sn). zemin(x, z) → y (dünya)

var kisi: Node3D
var hedef := Vector3.ZERO
var zemin := Callable()
var bekle := Vector2(3.0, 8.0)
var hiz := 1.25
var acik := true


static func tak(p: Node3D, h: Vector3, z: Callable, o := {}) -> Node:
	var n: Node = load("res://scripts/kum/gezen.gd").new()
	n.name = "Gezen"
	n.set("kisi", p)
	n.set("hedef", h)
	n.set("zemin", z)
	for k: String in ["bekle", "hiz"]:
		if o.has(k):
			n.set(k, o[k])
	p.add_child(n)
	return n


func dur() -> void:
	acik = false


func _ready() -> void:
	_dongu()


func _dongu() -> void:
	var ev := kisi.global_position
	var gidis := true
	while is_inside_tree() and acik:
		await get_tree().create_timer(randf_range(bekle.x, bekle.y), false).timeout
		if not is_inside_tree() or not is_instance_valid(kisi) or not acik:
			return
		if bool(kisi.get("talking")) or (kisi.has_method("is_busy") and kisi.is_busy()):
			continue
		await Stage.walk_on_ground(kisi, hedef if gidis else ev, zemin, hiz)
		gidis = not gidis
