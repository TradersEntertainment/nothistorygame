extends Node
## KONUŞANA BAKIŞ: söz sürerken oyuncunun bakışı konuşana usulca kayar, konuşan kadrajın üçte birinde kalır. Oyuncu fareyi oynatınca bırakır.
## Kurulum: var b := BakisYardimi.kur(host, oyuncu, {"cerceve": hat})  ·  b.bak(kisi, {"yakin": 0.8})  ·  b.birak()
##   cerceve: konuşanla birlikte görünmesi istenen ikinci şey (Node3D): konuşan ortada değil, ondan uzak yanda durur
## Ayarlar: AYAR tablosu. Donuk (frozen) ve yürüyen oyuncuya karışmaz; görüş açısını bitince geri verir.

const AYAR := {
	"yan": 13.0,             # derece: konuşan kadrajın ortasından en çok bu kadar yanda
	"hiz": 2.6,              # yaklaşma çabukluğu (1/sn)
	"en_hiz": 1.5,           # rad/sn: baş bundan hızlı dönmez
	"birak_sn": 1.8,         # oyuncu kendi bakınca bu kadar karışmaz
	"boy": 1.42,             # bakılan yer: ayağın bu kadar üstü (kısa kişi ölçeğiyle)
	"yakin": 1.0,            # görüş açısı çarpanı (0,8: biraz yaklaşır)
	"yakin_sn": 1.1,
	"cerceve": null,
}

var a := {}
var oyuncu: Player
var hedef: Node3D
var _o := {}                 # o anki bakışın ayarları
var _serbest := 0.0
var _son := Vector2.INF
var _yakin := 1.0


static func kur(host: Node, o: Player, ayar := {}) -> Node:
	var b: Node = (load("res://scripts/player/bakis_yardimi.gd") as GDScript).new()
	b.name = "BakisYardimi"
	b.a = AYAR.merged(ayar, true)
	b._o = b.a
	b.oyuncu = o
	host.add_child(b)
	return b


func bak(kime: Node3D, ayar := {}) -> void:
	hedef = kime
	_o = a.merged(ayar, true)
	_yaklas(float(_o["yakin"]))


func birak() -> void:
	hedef = null
	_yaklas(1.0)


func _yaklas(k: float) -> void:
	if is_equal_approx(k, _yakin) or not is_instance_valid(oyuncu):
		return
	_yakin = k
	oyuncu._fov_to(k, float(a["yakin_sn"]))


func _exit_tree() -> void:
	if _yakin != 1.0 and is_instance_valid(oyuncu) and oyuncu.is_inside_tree():
		oyuncu._fov_to(1.0, 0.3)


func _process(delta: float) -> void:
	if not is_instance_valid(oyuncu):
		return
	var su := Vector2(oyuncu.rotation.y, oyuncu.camera.rotation.x)
	if _son != Vector2.INF and (absf(angle_difference(su.x, _son.x)) > 0.0015 or absf(su.y - _son.y) > 0.0015):
		_serbest = float(a["birak_sn"])
	_son = su
	_serbest = maxf(0.0, _serbest - delta)
	if _serbest > 0.0 or oyuncu.frozen or not is_instance_valid(hedef) or not hedef.is_inside_tree() \
			or Vector2(oyuncu.velocity.x, oyuncu.velocity.z).length() > 0.6:
		return
	var goz := oyuncu.camera.global_position
	var v := hedef.global_position + Vector3(0, float(_o["boy"]) * hedef.global_basis.get_scale().y, 0) - goz
	var yon := atan2(-v.x, -v.z)
	var c: Variant = _o["cerceve"]
	if c is Node3D and is_instance_valid(c) and c != hedef:
		var w := (c as Node3D).global_position - goz
		var f := angle_difference(yon, atan2(-w.x, -w.z))
		yon += clampf(f, -deg_to_rad(float(_o["yan"])), deg_to_rad(float(_o["yan"])))
	var egim := clampf(atan2(v.y, Vector2(v.x, v.z).length()) - 0.10, -0.6, 0.5)      # söz kutusu altta: kişi biraz yukarıda kalsın
	var k := 1.0 - exp(-float(_o["hiz"]) * delta)
	var en := float(_o["en_hiz"]) * delta
	oyuncu.rotation.y += clampf(angle_difference(oyuncu.rotation.y, yon) * k, -en, en)
	oyuncu.camera.rotation.x += clampf((egim - oyuncu.camera.rotation.x) * k, -en, en)
	_son = Vector2(oyuncu.rotation.y, oyuncu.camera.rotation.x)
