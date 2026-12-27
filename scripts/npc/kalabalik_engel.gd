extends Node3D
## Donmuş kalabalığın yumuşak engeli (Crowd.yumusak): oyuncu MultiMesh kişilerin içinden geçmesin diye yerlerini
## "crowd_block" grubunda verir; Player._separate_from_persons kişilerdeki gibi iter. Katı kutu konmaz: kutunun üstünü
## başka kişilerin zemin ışını zemin sanıyordu (siege_chaos.gd). Oyuncu listeyi her fizik adımında gezdiği için
## `block_pts` yalnız yakındakileri taşır (0,25 sn'de bir süzülür); kayan ebeveynde (kızak, gemi) yerler de yenilenir.

const YAKIN := 6.0
const HUCRE := 16.0

var block_pts := PackedVector3Array()
var _hucre := {}            # Vector2i → PackedVector3Array (yerel)
var _t := 0.0


func ekle(yerler: PackedVector3Array) -> void:
	for p in yerler:
		var k := Vector2i(floori(p.x / HUCRE), floori(p.z / HUCRE))
		var l: PackedVector3Array = _hucre.get(k, PackedVector3Array())
		l.append(p)
		_hucre[k] = l


func _ready() -> void:
	add_to_group("crowd_block")


func _physics_process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.25
	block_pts.clear()
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null or not is_visible_in_tree():
		return
	var o := to_local(pl.global_position)
	var a := Vector2i(floori((o.x - YAKIN) / HUCRE), floori((o.z - YAKIN) / HUCRE))
	var b := Vector2i(floori((o.x + YAKIN) / HUCRE), floori((o.z + YAKIN) / HUCRE))
	for x in range(a.x, b.x + 1):
		for z in range(a.y, b.y + 1):
			for p: Vector3 in _hucre.get(Vector2i(x, z), PackedVector3Array()):
				if absf(p.x - o.x) < YAKIN and absf(p.z - o.z) < YAKIN and absf(p.y - o.y) < 2.5:
					block_pts.append(to_global(p))
