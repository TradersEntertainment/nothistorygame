extends Node
## Bölüm 1 platformunun çevresinde oyuncu nereye basabiliyor (harita) ve W ile gerçekten çıkabiliyor mu. bassiz.sh res://tests/_cevre/platform_harita.tscn
func _ready() -> void:
	var g: Node3D = load("res://scripts/level/garage.gd").new()
	add_child(g)
	for i in 20:
		await get_tree().physics_frame
	var P: Vector3 = g.PLATFORM_POS
	var sp := g.get_world_3d().direct_space_state
	var k := CapsuleShape3D.new()
	k.radius = 0.3
	k.height = 1.25
	var adlar := {}
	for z in range(0, 34):
		var s := ""
		for x in range(-14, 15):
			var y := P + Vector3(x * 0.15, 0, 2.6 - z * 0.15)
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = k
			q.collision_mask = 1
			q.transform = Transform3D(Basis.IDENTITY, Vector3(y.x, 1.05, y.z))
			var c := sp.intersect_shape(q, 1)
			var ic := Vector2(x * 0.15, 2.6 - z * 0.15).length() <= 0.8
			if c.is_empty():
				s += "o" if ic else "."
			else:
				s += "#"
				var n: Node = c[0].collider
				adlar[str(n.get_path()).right(70) + " kutu=" + str((n as Node3D).global_position.snappedf(0.01))] = adlar.get(str(n.get_path()).right(70) + " kutu=" + str((n as Node3D).global_position.snappedf(0.01)), 0) + 1
		print("HRT z=%5.2f %s" % [P.z + 2.6 - z * 0.15, s])
	for a in adlar:
		print("HRT ", adlar[a], " ", a)
	get_tree().quit()
