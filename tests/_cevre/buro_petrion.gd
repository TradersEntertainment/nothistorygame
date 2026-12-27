extends Node3D
## Petrion: yağmasız gündüz hâli de kurulur mu, cadde boş mu, bahçelere girilince zemin var mı; Ayvansaray iskelesi kurulur mu. bassiz.sh ile
func _ready() -> void:
	for hal: Array in [[true, true], [false, false]]:
		var c := Petrion.new(hal[0], hal[1])
		if "in_world" in c:
			c.in_world = false
		add_child(c)
		for k in 6:
			await get_tree().physics_frame
		var sp := get_world_3d().direct_space_state
		for x: float in [-16.2, 0.0, 16.2]:
			var dolu := ""
			var yok := 0
			for i in 68:
				var z := 2.0 - i
				var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, 1.2, z), Vector3(x, -3, z), 1))
				if h.is_empty():
					yok += 1
				var q := PhysicsShapeQueryParameters3D.new()
				var ca := CapsuleShape3D.new()
				ca.radius = 0.3
				ca.height = 1.6
				q.shape = ca
				q.transform = Transform3D(Basis(), Vector3(x, 1.05, z))
				q.collision_mask = 1
				if not sp.intersect_shape(q, 1).is_empty():
					dolu += " %d" % int(z)
			print("PETRION %s x=%.1f zeminsiz=%d dolu=%s" % [hal, x, yok, dolu])
		var ad := {}
		for n in c.get_children():
			var a := String(n.name)
			if not a.begins_with("@"):
				ad[a] = 1
		print("DUGUM %d %s" % [c.get_child_count(), ad.keys().slice(0, 30)])
		c.queue_free()
		await get_tree().physics_frame
	var ho := Node3D.new()
	add_child(ho)
	load("res://scripts/world/ist/kuzeybati_semt.gd").build_ayvansaray_iskele(ho, 1.0, 0)
	await get_tree().physics_frame
	for n in ho.find_children("*Kay*", "", true, false):
		print("KAYIK %s %s" % [n.name, (n as Node3D).global_position if n is Node3D else ""])
	print("ISKELE cocuk=%d" % ho.find_children("*", "", true, false).size())
	get_tree().quit()
