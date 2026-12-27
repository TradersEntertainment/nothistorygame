extends Node3D
## C ekibi: kucaktaki çocukta / merdivende sol el, bakış ve yük salınırken iki duruş arasında atlıyor mu (FORWARD eksenli eski, eksensiz yeni)

func _ready() -> void:
	var zemin := StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = WorldBoundaryShape3D.new()
	zemin.add_child(c)
	add_child(zemin)
	var pl := Player.new()
	add_child(pl)
	pl.global_position = Vector3(0, 0.05, 0)
	pl.frozen = true
	for i in 10:
		await get_tree().process_frame
	for d: Array in [["31o cocuk", Vector3(-0.05, -0.42, -0.68), Vector3(0.05, -0.5, -0.5), 0.5], ["26o merdiven", Vector3(-0.2, -0.55, -0.88), Vector3(0.1, -0.6, -1.4), 0.95]]:
		for ek: Vector3 in [Vector3.FORWARD, Vector3.ZERO]:
			var n := Node3D.new()
			pl.camera.add_child(n)
			n.position = d[2]
			pl.sol_tut(d[1], ek)
			Carry.attach(pl, n, {"weight": d[3]})
			var once: Quaternion
			var son: Quaternion
			var en := 0.0
			var acik := 0.0
			for i in 420:
				# Yürürken sağa sola ve aşağı yukarı bakan oyuncu (±25°)
				pl.rotation.y = sin(i / 60.0 * 1.7) * 0.8
				pl.camera.rotation.x = sin(i / 60.0 * 1.1) * deg_to_rad(25.0)
				await get_tree().process_frame
				if i == 60:
					once = pl.free_hand.quaternion
				if i > 60:
					en = maxf(en, rad_to_deg(son.angle_to(pl.free_hand.quaternion)))
					acik = maxf(acik, rad_to_deg(once.angle_to(pl.free_hand.quaternion)))
				son = pl.free_hand.quaternion
			print("EL %s eksen=%s karede en cok %.1f derece, toplam aciklik %.0f derece" % [d[0], str(ek), en, acik])
			pl.free_hold = Vector3.INF
			n.queue_free()
			for i in 30:
				await get_tree().process_frame
	get_tree().quit()
