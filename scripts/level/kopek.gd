extends Node3D
## Ordugâh köpeği (Tripo modeli, yürüyüş klibi bozuk olduğu için yerinde durur): kemikleri elle kıpırdar. Başını çevirir,
## yeri koklar, arada kuyruk sallar, solur. class_name yok, preload ile kullanılır: KOPEK.kur(ebeveyn, yer, yön)

const SahneAc := preload("res://scripts/level/sahne_ac.gd")
const MODEL := "res://assets/models/g/hayvan/kopek.glb"
const GORUS := 40.0

var _isk: Skeleton3D
var _model: Node3D
var _k := {}               # ad → [kemik, dinlenme dönüşü, ebeveynin küresel dönüşü]
var _t := 0.0
var _olc := 1.0
var _bas := Vector2.ZERO   # x: yana dönüş, y: eğilme
var _hedef := Vector2.ZERO
var _kal := 0.0
var _kuyruk := 0.0
var _rng := RandomNumberGenerator.new()


## boy: başın üstüne kadar yükseklik (m)
static func kur(parent: Node3D, yer: Vector3, yaw: float, boy := 0.74, tohum := 5) -> Node3D:
	if not ResourceLoader.exists(MODEL):
		return null
	var n: Node3D = (load("res://scripts/level/kopek.gd") as GDScript).new()
	n.name = "OrduKopegi"
	n.position = yer
	n.rotation.y = yaw
	parent.add_child(n)
	n.call("_kur", boy, tohum)
	return n


func _kur(boy: float, tohum: int) -> void:
	_rng.seed = tohum
	_t = _rng.randf() * 10.0
	_model = SahneAc.ornek(MODEL)
	add_child(_model)
	for a in _model.find_children("*", "AnimationPlayer", true, false):
		a.free()
	_olc = boy / 0.834
	_model.scale = Vector3.ONE * _olc
	for m in _model.find_children("*", "Skeleton3D", true, false):
		_isk = m
	if _isk == null:
		return
	for ad: String in ["Head_0", "Head_1", "bone_29", "bone_30"]:
		for i in _isk.get_bone_count():
			if _isk.get_bone_name(i).ends_with(ad):
				var u := _isk.get_bone_parent(i)
				_k[ad] = [i, _isk.get_bone_rest(i).basis.get_rotation_quaternion(),
					_isk.get_bone_global_rest(u).basis.get_rotation_quaternion() if u >= 0 else Quaternion.IDENTITY]


func _don(ad: String, eksen: Vector3, aci: float) -> void:
	if not _k.has(ad):
		return
	var e: Array = _k[ad]
	var q: Quaternion = e[2]
	_isk.set_bone_pose_rotation(e[0], q.inverse() * Quaternion(eksen, aci) * q * (e[1] as Quaternion))


func _process(dt: float) -> void:
	var kam := get_viewport().get_camera_3d()
	if _isk == null or kam == null or kam.global_position.distance_to(global_position) > GORUS:
		return
	_t += dt
	_kal -= dt
	if _kal <= 0.0:      # yeni bakış: çoğunlukla çevreye, arada yere (koklar)
		_kal = _rng.randf_range(1.4, 4.5)
		_hedef = Vector2(_rng.randf_range(-0.6, 0.6), 0.55 if _rng.randf() < 0.25 else _rng.randf_range(-0.12, 0.12))
		_kuyruk = 1.0 if _rng.randf() < 0.5 else 0.12
	_bas = _bas.lerp(_hedef, 1.0 - exp(-3.2 * dt))
	_don("Head_0", Vector3.RIGHT, _bas.y * 0.5)
	_don("Head_1", Vector3.UP, _bas.x)
	var s := sin(_t * 9.0) * _kuyruk
	_don("bone_29", Vector3.UP, s * 0.34)
	_don("bone_30", Vector3.UP, s * 0.3)
	_model.scale = Vector3(1.0 + 0.006 * sin(_t * 6.5), 1.0, 1.0) * _olc
