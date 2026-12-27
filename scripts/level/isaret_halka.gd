extends MeshInstance3D
## ALINACAK EŞYANIN ÜSTÜNDE DURAN İŞARET HALKASI: hep oyuncunun kamerasına döner (sabit halka yandan sarı bir çubuk gibi duruyordu).
## Kurulum: Halka.kur(host, yer, {"renk": Color("6ff2c8")})   host alınınca onunla gider; bitince queue_free
## Ayarlar (AYAR): ic, dis (m), renk, isilti (0…3). class_name YOK: preload ile.

const AYAR := {"ic": 0.12, "dis": 0.16, "renk": Color("ffd060"), "isilti": 1.2}


static func kur(host: Node3D, yer: Vector3, ayar := {}) -> MeshInstance3D:
	var a := AYAR.merged(ayar, true)
	var h: MeshInstance3D = load("res://scripts/level/isaret_halka.gd").new()
	var ornek := Props.ring(host, a.ic, a.dis, yer, a.renk, Vector3(90, 0, 0), a.isilti)      # ağ ve malzeme ortak yapıcıdan
	h.mesh = ornek.mesh
	h.material_override = ornek.material_override
	h.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.transform = ornek.transform
	ornek.free()
	host.add_child(h)
	return h


func _process(_dt: float) -> void:
	var k := get_viewport().get_camera_3d()
	if k == null:
		return
	var y := k.global_position - global_position
	var ust := (get_parent() as Node3D).global_basis.get_rotation_quaternion() if get_parent() is Node3D else Quaternion.IDENTITY
	quaternion = ust.inverse() * Quaternion(Vector3.UP, atan2(y.x, y.z)) * Quaternion(Vector3.RIGHT, PI * 0.5)
