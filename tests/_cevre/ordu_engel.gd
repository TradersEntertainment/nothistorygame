extends Node3D
## Ordugâhta oyuncunun gövdesi verilen yolda neye takılıyor: her takılmada çarpılan katının adı, ağı ve kutusu
const YOL := [[Vector3(-1.9, 0.05, 14.4), Vector3(9.5, 0.0, 13.5)], [Vector3(-0.504, 0.05, 14.96), Vector3(9.5, 0.0, 13.5)], [Vector3(-3.3, 0.05, 14.3), Vector3(8.5, 0, 15.5)]]


func _ready() -> void:
	var gun := CampDay.new()
	add_child(gun)
	for i in 4:
		await get_tree().physics_frame
	var c := CharacterBody3D.new()
	var s := CollisionShape3D.new()
	var k := CapsuleShape3D.new()
	k.radius = 0.35
	k.height = 1.8
	s.shape = k
	s.position.y = 0.9
	c.add_child(s)
	add_child(c)
	for y: Array in YOL:
		c.global_position = y[0]
		await get_tree().physics_frame
		var son := c.global_position
		var dur := 0
		for i in 900:
			var d: Vector3 = (y[1] as Vector3) - c.global_position
			d.y = 0.0
			if d.length() < 0.6:
				break
			c.velocity = d.normalized() * 3.0 + Vector3(0, -1.0, 0)
			c.move_and_slide()
			await get_tree().physics_frame
			dur = dur + 1 if c.global_position.distance_to(son) < 0.004 else 0
			son = c.global_position
			if dur > 40:
				print("ENGEL takildi ", c.global_position)
				for j in c.get_slide_collision_count():
					var kc := c.get_slide_collision(j)
					var g := kc.get_collider() as Node3D
					var sh := kc.get_collider_shape() as CollisionShape3D
					var kutu := sh.shape.get_debug_mesh().get_aabb() if sh else AABB()
					var mm := g.get_parent() as MultiMeshInstance3D
					print("ENGEL   ", g.get_path(), " yer ", sh.global_position if sh else Vector3.ZERO, " kutu ", kutu, " nokta ", kc.get_position(), " normal ", kc.get_normal(),
						" ag ", mm.multimesh.mesh.resource_path if mm else "", " adet ", mm.multimesh.instance_count if mm else 0, " malz ", mm.material_override if mm else null)
				break
		print("ENGEL son ", c.global_position, " hedef ", y[1])
	print("ENGEL BITTI")
	get_tree().quit()
