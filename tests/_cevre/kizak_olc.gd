extends Node3D
## Kızak bölgesinin ölçüleri (YUZME): zincirin yönü, kıyının yüksekliği, engel ve kütük yerleri

func _ready() -> void:
	var l := Slipway.new()
	l.in_world = false
	add_child(l)
	for i in 6:
		await get_tree().physics_frame
	var e := l.end_point()
	print("OLC end=%s su=%.2f swim=%s" % [e, l.water_y, l.swim_start() - e])
	var c := l.world_chain() - e
	print("OLC zincir=%s aci=%.0f sehir_ucu=%s cp=%s" % [c, rad_to_deg(atan2(c.x, -c.z)), l.world_chain_city() - e, l.chain_point() - e])
	for u in range(-46, 62, 3):
		var t := "OLC u=%d:" % u
		for dz: float in [-8.0, -5.0, -3.0, -1.0, 0.0, 1.0, 2.0, 4.0, 6.0, 8.0, 10.0, 13.0]:
			t += " %.1f" % (l.surface_h(e.x + u, e.z + dz) - l.water_y)
		print(t)
	var along := (l.world_chain_city() - l.world_chain())
	along.y = 0.0
	along = along.normalized()
	var side := along.cross(Vector3.UP).normalized()
	for s: float in [4.0, 13.0, 20.0, 26.0, 32.0]:
		var t := "OLC yan=%.0f:" % s
		for a: float in [-20.0, -14.0, -8.0, -4.0, 0.0, 6.0]:
			var p := l.world_chain() + side * s + along * a
			var q := PhysicsRayQueryParameters3D.create(p + Vector3(0, 30, 0), p + Vector3(0, -12, 0))
			var h := get_world_3d().direct_space_state.intersect_ray(q)
			t += " %s" % ("yok" if h.is_empty() else "%.1f" % ((h["position"] as Vector3).y - l.water_y))
		print(t)
	print("OLC amfora=%s batik=%s fes=%s" % [l.amphora_spot - e, l.wreck_spot - e, l.fez_float.global_position - e])
	for n: Node3D in l.swim_debris:
		print("OLC yuzen ", (n.global_position - e).snapped(Vector3.ONE * 0.1))
	for o: Dictionary in l.obstacles:
		print("OLC engel %s s=%.0f x=%s serit=%s" % [o["kind"], o["s"], o.get("x", "-"), o.get("lanes", "-")])
	print("OLC BITTI")
	get_tree().quit()
