extends Node
## Sıkışma kurtarıcı: oyuncu yürümek istediği hâlde hiçbir yöne kımıldayamıyorsa (kaya ile direğin arası) en yakın boş yere bir adım attırır.
## Kur: preload("res://scripts/player/sikisma.gd").kur(player)      (bir kez yeter; ikinci çağrı aynı düğümü döndürür)
## Ayarlar (AYAR): sure: kımıldamadan geçen süre (sn), adim: kurtarma adımının süresi (sn), uzak: en uzak boş yer (m). Duvara yürüyene
##      dokunmaz: ancak on iki yönün hepsi kapalıysa çalışır.

const AYAR := {"sure": 0.6, "adim": 0.2, "uzak": 2.2}
const YON := 12

var a := {}
var _p: CharacterBody3D
var _t := 0.0
var _son := Vector3.INF
var _tw: Tween


static func kur(player: CharacterBody3D, ayar := {}) -> Node:
	var v := player.get_node_or_null("Sikisma")
	if v:
		return v
	var n: Node = (load("res://scripts/player/sikisma.gd") as GDScript).new()
	n.name = "Sikisma"
	n.a = AYAR.merged(ayar, true)
	n._p = player
	player.add_child(n)
	return n


func _physics_process(delta: float) -> void:
	if (_tw and _tw.is_running()) or not _yuruyor():
		_t = 0.0
		_son = _p.global_position
		return
	if _p.global_position.distance_to(_son) > 0.02:
		_t = 0.0
		_son = _p.global_position
		return
	_t += delta
	if _t < float(a["sure"]):
		return
	_t = 0.0
	if not sikisik(_p):
		return
	var y := bos_yer(_p, float(a["uzak"]))
	if y == Vector3.INF:
		return
	print("SIKISMA %s -> %s" % [_p.global_position, y])
	_p.velocity = Vector3.ZERO
	_tw = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tw.tween_property(_p, "global_position", y, float(a["adim"])).set_trans(Tween.TRANS_SINE)


## Yürüme tuşu basılı ve gövde kendi ayağıyla yürüyecek durumda mı (donmuş, merdivende, uçuyor, sabit değil)
func _yuruyor() -> bool:
	if Input.get_vector("move_left", "move_right", "move_forward", "move_back").length() < 0.3:
		return false
	for ad: String in ["frozen", "pinned", "is_down"]:
		if bool(_p.get(ad)):
			return false
	if _p.get("ladder") != null or str(_p.get("move_mode")) != "walk" or _p.get("gravity_on") == false:
		return false
	var tr_ = _p.get("traversal")
	var pw = _p.get("powers")
	return not (tr_ and str(tr_.state) != "") and not (pw and pw.flying)


## Gövde bulunduğu yerde (ya da yer'de) hiçbir yöne bir karış gidemiyor mu
static func sikisik(b: CharacterBody3D, yer := Vector3.INF) -> bool:
	return _acik_yon(b, b.global_position if yer == Vector3.INF else yer) == 0


## En yakın, gövdenin sığdığı, altında zemin olan ve en az yarı yanı açık yer (yoksa INF)
static func bos_yer(b: CharacterBody3D, uzak := 2.2, yer := Vector3.INF) -> Vector3:
	var o := b.global_position if yer == Vector3.INF else yer
	var alan := b.get_world_3d().direct_space_state
	var r := 0.3
	while r <= uzak:
		for i in 16:
			var y := o + Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 16.0) * r
			var q := PhysicsRayQueryParameters3D.create(y + Vector3.UP * 0.7, y + Vector3.DOWN * 0.8, b.collision_mask, [b.get_rid()])
			var z := alan.intersect_ray(q)
			if z.is_empty() or (z["normal"] as Vector3).y < 0.7:
				continue
			y = (z["position"] as Vector3) + Vector3(0, 0.03, 0)
			if absf(y.y - o.y) < 0.5 and _acik_yon(b, y) >= YON / 2:
				return y
		r += 0.2
	return Vector3.INF


static func _acik_yon(b: CharacterBody3D, yer: Vector3) -> int:
	var n := 0
	var xf := Transform3D(b.global_basis, yer)
	var c := KinematicCollision3D.new()
	for i in YON:
		var d := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / YON) * 0.15
		if not b.test_move(xf, d, c) or c.get_travel().length() > 0.05:
			n += 1
	return n
