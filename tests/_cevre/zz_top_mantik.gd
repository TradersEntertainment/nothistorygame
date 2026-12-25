extends Node
func _ready() -> void:
	print("DEN ac ", Time.get_ticks_msec())
	var ch = load("res://scenes/arena.tscn").instantiate()
	get_tree().root.add_child.call_deferred(ch)
	for i in 6:
		await get_tree().physics_frame
	print("DEN hazir ", Time.get_ticks_msec())
	ch._build_gun(1.0)
	for i in 3:
		await get_tree().physics_frame
	var c = ch._crew
	print("DEN top ", ch._gun.global_position, " donus=", ch._gun.global_rotation_degrees)
	var sp = ch.get_viewport().find_world_3d().direct_space_state
	for k in c.supplies:
		var p: Vector3 = c.supplies[k]
		var ex: Array = [ch.player.get_rid()]
		var s := ""
		for j in 6:
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 2, 0), p + Vector3(0, -6, 0))
			q.exclude = ex
			var h: Dictionary = sp.intersect_ray(q)
			if h.is_empty():
				break
			s += " | %.2f %s grup=%s" % [h["position"].y, str((h["collider"] as Node).get_path()).right(60), (h["collider"] as Node).get_groups()]
			ex.append((h["collider"] as CollisionObject3D).get_rid())
		print("DEN ", k, " ", p, " rubble=", LandWalls.rubble_y(p.x, p.z), " taban=", c._floor_y(p), s)
	for n in ch.get_children():
		if n is Node3D and absf(n.global_position.y - 2.9) < 0.6 and n.global_position.distance_to(ch._gun.global_position) < 5.0:
			print("DEN cocuk ", n.name, " ", n.get_class(), " ", n.global_position)
	print("DEN SON ", Time.get_ticks_msec())
	get_tree().quit()
