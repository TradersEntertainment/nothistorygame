extends RefCounted
## YereYatir: ayakta kurulan kişiyi sırtüstü yere yatırır; gövde zeminin eğimine uyar, başı duvarın ya da eşyanın içine girmez.
## Kurulum: YereYatir.koy(kisi, ayak, bas_yonu, {ayar}) -> Vector3 (başın düştüğü yer)   (const YereYatir := preload("res://scripts/npc/yere_yatir.gd"))
##   ayak: ayak ucunun yeri (y'si zemin ayarı yoksa kullanılır); bas_yonu: ayaktan başa yatay yön. Kişinin kökü ayak ucundadır.
## Ayarlar: zemin (Callable(x, z) -> y), aci (yatış, derece), kalk (kökün zeminden yüksekliği), boy (ayaktan başa, m),
##   sakin (başın önü kapalıysa yön ±20° adımlarla açığa döner; fizik kurulmadan önce çağrılırsa verilen yön kalır)

const AYAR := {"zemin": Callable(), "aci": 80.0, "kalk": 0.1, "boy": 1.6, "sakin": true}
const PAY := 0.3               # başın ötesinde boş kalacak yer (başlık, sarık)
const ADIM := 20.0


static func koy(kisi: Node3D, ayak: Vector3, bas_yonu: Vector3, ayar := {}) -> Vector3:
	var a := AYAR.merged(ayar, true)
	var boy := float(a["boy"])
	var yon := Vector3(bas_yonu.x, 0, bas_yonu.z).normalized()
	ayak.y = _y(a, ayak, ayak.y)
	if bool(a["sakin"]) and kisi.is_inside_tree():
		yon = _acik_yon(kisi, ayak, yon, boy)
	var bas := ayak + yon * boy
	bas.y = _y(a, bas, ayak.y)
	kisi.rotation = Vector3(deg_to_rad(-float(a["aci"])) + atan2(bas.y - ayak.y, boy), atan2(-yon.x, -yon.z), 0)
	kisi.position = ayak + Vector3(0, float(a["kalk"]), 0)
	return bas


static func _y(a: Dictionary, p: Vector3, yoksa: float) -> float:
	var c: Callable = a["zemin"]
	return float(c.call(p.x, p.z)) if c.is_valid() else yoksa


static func _acik_yon(kisi: Node3D, ayak: Vector3, yon: Vector3, boy: float) -> Vector3:
	var uzay := kisi.get_world_3d().direct_space_state
	var haric: Array[RID] = []
	for o in kisi.find_children("*", "CollisionObject3D", true, false):
		haric.append((o as CollisionObject3D).get_rid())
	var bas0 := (kisi.get_parent() as Node3D).to_global(ayak) if kisi.get_parent() is Node3D else ayak
	for k in 9:      # 0, +20, −20, +40 …
		var d := yon.rotated(Vector3.UP, deg_to_rad(ADIM * ceilf(k * 0.5) * (1.0 if k % 2 == 1 else -1.0)))
		var q := PhysicsRayQueryParameters3D.create(bas0 + Vector3(0, 0.35, 0), bas0 + Vector3(0, 0.35, 0) + d * (boy + PAY))
		q.exclude = haric
		if uzay == null or uzay.intersect_ray(q).is_empty():
			return d
	return yon
