extends RefCounted
## BÜYÜK PATLAMA'dan (10B.3) sonra ordugâhta dev topun yeri: top yok; çukur, saçılmış kalaslar, tüten kor. 11 (gece) ile 13'ün
## ordugâh dalı kullanır. class_name YOK: preload ile.

const Mutfak := preload("res://scripts/level/mutfak.gd")


static func kur(day: Node3D, ust: Node3D) -> void:
	var c: Vector3 = day.cannon.position
	day.cannon.visible = false
	for b in day.cannon.find_children("*", "CollisionObject3D", true, false):
		(b as CollisionObject3D).collision_layer = 0
	day.nokta_ac("cannon", false)
	var ck := MeshInstance3D.new()
	ck.mesh = Mutfak.cukur_ag()
	ck.material_override = Mutfak.cukur_mat()
	ck.position = c + Vector3(0, 0.02, 0)
	ck.scale = Vector3(3.1, 1.6, 2.8)
	ust.add_child(ck)
	var kr: Array = []
	for i in 11:
		var a := i * 1.13
		var u := 2.7 + fmod(i * 1.7, 2.1)
		kr.append([Vector3(0.6 + fmod(i * 0.37, 0.8), 0.07 + 0.02 * (i % 3), 0.17 + 0.03 * (i % 4)), c + Vector3(cos(a) * u, 0.05 + 0.02 * (i % 3), sin(a) * u),
			Color("4a3020").darkened(0.12 * (i % 4)), Vector3(0, rad_to_deg(a) + i * 23.0, 6.0 * ((i % 3) - 1))])
	Mutfak.kalaslar(ust, kr)
	Vfx.smolder(ust, c + Vector3(0.4, 0.1, 0.3), 1.0, true, true)
	Vfx.smolder(ust, c + Vector3(-1.6, 0.1, -1.2), 0.6, true, true)
