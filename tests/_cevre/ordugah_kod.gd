extends Node3D
## bassiz.sh: ordugâh ve savaş şeridinin düzeltmeleri (gemi oturması, yıkık cadde kapanışı, Haliç suru katılığı)

func _isin(a: Vector3, b: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))


func _ready() -> void:
	if "--yalniz=halic" in OS.get_cmdline_user_args():
		await _halic()
		return
	# 1) kuzey kıyıya çekili kadırgalar: karina-zemin boşluğu
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var en_bos := -9.0
	var en_gom := 9.0
	var say := 0
	for i in 60:
		var x := World1453.HORN_N_X + rng.randf_range(-14.0, 10.0) + 0.0
		var z := -1070.0 + i * 5.7
		var t := HornWorld._cekili_kadirga(x, z, PI * 0.5 + rng.randf_range(-0.14, 0.14))
		var az := 9.0
		for q: Vector2 in [Vector2(-7.5, 0.85), Vector2(-6.0, 0.3), Vector2(-3.0, 0.25), Vector2(0.0, 0.2), Vector2(2.5, 0.25), Vector2(5.0, 0.3)]:
			var p := t * Vector3(0, q.y, q.x)
			az = minf(az, p.y - maxf(HornWorld.north_surf(p.x, p.z), World1453.SEA_Y - 0.6))
		en_bos = maxf(en_bos, az)
		en_gom = minf(en_gom, az)
		say += 1
		if i < 8:
			print("KADIRGA x=%.1f z=%.0f y=%.2f egim=%.1f az_bosluk=%.2f zemin=%.2f" % [t.origin.x, z, t.origin.y, rad_to_deg(t.basis.get_euler().x), az, HornWorld.north_surf(t.origin.x, z)])
	print("KADIRGA n=%d en_bos=%.2f en_gomuk=%.2f" % [say, en_bos, en_gom])
	# 2) yıkık cadde (26): kapanış görünür mü, görünmez büyük engel kaldı mı
	var c := FallenCity.new()
	add_child(c)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var gizli := 0
	for b in c.find_children("*", "StaticBody3D", true, false):
		if b.get_child_count() > 1 and b.get_child(0) is MeshInstance3D and not (b.get_child(0) as MeshInstance3D).visible:
			for cs in b.get_children():
				if cs is CollisionShape3D and (cs.shape is BoxShape3D):
					var s: Vector3 = cs.shape.size
					if s.y > 1.5:
						gizli += 1
						if gizli < 30:
							print("  gizli_kutu boy=%s yer=%s" % [s, (b as Node3D).position])
	print("CADDE gizli_yuksek=%d ara_duvar=%d" % [gizli, c._ara.size()])
	for y: float in [0.6, 1.4, 2.6]:
		var h := _isin(Vector3(0, y, -80.0), Vector3(0, y, -95.0))
		print("CADDE son y=%.1f carpan=%s" % [y, h.get("position", "bos")])
	var acik := 0
	for sx: float in [-1.0, 1.0]:
		var z := -5.0
		while z > -84.0:
			var h2 := _isin(Vector3(sx * 4.0, 1.7, z), Vector3(sx * 14.0, 1.7, z))
			if h2.is_empty():
				acik += 1
				print("  ACIK sx=%d z=%.1f" % [sx, z])
			z -= 0.3
	print("CADDE acik_isin=%d" % acik)
	c.free()
	await _halic()


func _halic() -> void:
	# 3) Haliç kıyısı
	var g := Node3D.new()
	g.name = "Chapter38o"
	add_child(g)
	Horn.build(g, 62.0, Rect2(-62.0, -44.0, 124.0, 44.5), Vector2(-24.0, 24.0), 3801, true, false)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var delik := 0
	for k in 40:
		var x := -200.0 + k * 10.0
		if absf(x) < 26.0:
			continue
		if _isin(Vector3(x, 4.0, 90.0), Vector3(x, 4.0, 50.0)).is_empty():
			delik += 1
	print("HALIC sur_delik=%d kati=%d kiyi_zemin=%s" % [delik, g.find_children("*", "StaticBody3D", true, false).size(), g.has_node("KiyiZemin")])
	print("BASSIZ bitti")
	get_tree().quit()
