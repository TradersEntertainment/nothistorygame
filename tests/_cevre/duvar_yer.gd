extends Node3D
## Haliç suru kesiminde (38o) kapının ardındaki arazinin yüksekliği: x sütunları, z satırları
func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = Vector3(15, 6, 58)
	World1453.build(self, "horn_wall_o", [Rect2(-Horn.WORLD_E, -12.0, Horn.WORLD_E * 2.0, 76.0)], true)
	var w: Node3D = get_children().back()
	print("YER kuruldu ", Time.get_ticks_msec(), " ", w.name, " ", w.global_transform)
	for zz in range(64, 101, 2):
		var s0 := "YER hesap z=%d" % zz
		for xx: float in [7.0, 10.0, 12.0, 15.0, 18.0, 20.0, 23.0]:
			var q: Vector3 = w.to_local(Vector3(xx, 0, zz))
			s0 += "  %.1f" % (w.to_global(Vector3(q.x, World1453.ground_h(q.x, q.z), q.z)).y)
		print(s0)
	var sp := get_world_3d().direct_space_state
	for i in 260:
		await get_tree().create_timer(0.25).timeout
		if not sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(15, 90, 88), Vector3(15, -20, 88))).is_empty():
			break
	await get_tree().create_timer(1.0).timeout
	for zz in range(60, 101, 2):
		var s := "YER z=%d" % zz
		for xx: float in [7.0, 10.0, 12.0, 15.0, 18.0, 20.0, 23.0]:
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(xx, 90, zz), Vector3(xx, -20, zz)))
			s += "  %s" % ("--" if h.is_empty() else "%.1f" % h["position"].y)
		var h2 := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(15, 90, zz), Vector3(15, -20, zz)))
		if not h2.is_empty():
			s += "  " + str((h2["collider"] as Node).name)
		print(s)
	get_tree().quit()
