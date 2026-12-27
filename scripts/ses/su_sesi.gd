extends Node3D
## Akan su sesi (EFEKT; ortak parça). Ne yapar: çeşme, pınar ve dere oyuncu yaklaşınca şırıldar, uzaklaşınca kendisi durur.
## Nasıl kurulur: SuSesi.koy(ata, yer) çeşme/pınar için; dere gibi uzun suda en yakın noktayı veren işlev: SuSesi.koy(ata, yer, "dere", -8.0, hat).
## hat: kameranın ataya göre yerini alır, sudaki en yakın noktayı döndürür. Ses adları: "cesme" (ince akış), "dere" (coşkun akıntı).

const MENZIL := {"cesme": 22.0, "dere": 40.0}
const TARA := 0.4

var ad := "cesme"
var db := -8.0
var hat := Callable()
var _p: AudioStreamPlayer3D = null
var _t := 0.0


static func koy(ata: Node3D, yer: Vector3, ad_ := "cesme", db_ := -14.0, hat_ := Callable()) -> Node3D:
	var n: Node3D = load("res://scripts/ses/su_sesi.gd").new()
	n.name = "SuSesi"
	n.position = yer
	n.set("ad", ad_)
	n.set("db", db_)
	n.set("hat", hat_)
	ata.add_child(n)
	return n


func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = TARA
	var kam := get_viewport().get_camera_3d()
	if kam == null:
		return
	if hat.is_valid():
		position = hat.call((get_parent() as Node3D).to_local(kam.global_position))
	var m: float = MENZIL.get(ad, 30.0)
	var yakin := is_visible_in_tree() and kam.global_position.distance_to(global_position) < m
	if yakin and _p == null:
		_p = Audio.loop_at(ad, self, db)
		if _p != null:
			_p.max_distance = m
	elif not yakin and _p != null:
		_p.queue_free()
		_p = null
