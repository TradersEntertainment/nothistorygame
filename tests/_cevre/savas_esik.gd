extends RefCounted
## Savaş ekibi: 20o gediğinin eşiğinde görünen zemin (ışın) ile hesaplanan (on_rubble) yan yana
func kos(ch: Node, _pl: Player) -> void:
	await ch.get_tree().create_timer(2.0).timeout
	ch.hits = 3
	ch.yikim.gece(8.0)
	await ch.get_tree().create_timer(0.5).timeout
	for z: float in [13.2, 14.2, 15.3, 16.4, 17.2]:
		var s := "ESIK z=%.1f " % z
		for x: float in [0.0, 1.0, 1.8, 2.4, 3.0, 3.6, 4.2, -2.4, -3.6]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 6.0, z), Vector3(x, -6.0, z), 1)
			var h: Dictionary = (ch as Node3D).get_world_3d().direct_space_state.intersect_ray(q)
			s += "| %.1f: %.2f / %.2f %s " % [x, ch.sur.on_rubble(Vector3(x, 0, z)).y, h["position"].y if not h.is_empty() else -99.0, String(h["collider"].name).left(14) if not h.is_empty() else "-"]
		print(s)
	print("ESIK BITTI")
	ch.get_tree().quit()
