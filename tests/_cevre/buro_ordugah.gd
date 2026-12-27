extends Node3D
## 4a esir ordugâhı: çadırın, ateşin, oturanın zeminden sapması; iç içe çadır; siper fıçısı sandığa girmesin. bassiz.sh ile
func _ready() -> void:
	var c := Camp.new()
	add_child(c)
	await get_tree().process_frame
	await get_tree().physics_frame
	var df: Dictionary = c.get_meta("cadir_defteri")
	var hep: Array = []
	for k in df:
		hep.append_array(df[k])
	var ic := 0
	for i in hep.size():
		for j in range(i + 1, hep.size()):
			var a: Vector3 = hep[i]
			var b: Vector3 = hep[j]
			if Vector2(a.x - b.x, a.y - b.y).length() < a.z + b.z - 0.05:
				ic += 1
	print("defter=%d icice=%d" % [hep.size(), ic])
	var sp := get_world_3d().direct_space_state
	for x: float in [0.0, -54.0, 100.0, -120.0]:
		for z: float in [0.0, 37.0, 120.0]:
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 30, z), Vector3(x, -30, z))
			var h := sp.intersect_ray(q)
			print("isin %s yuz=%.2f vurus=%s" % [Vector2(x, z), c._yuz(x, z), h.get("position", "YOK")])
	for l in c.lights:
		var f := (l as Node3D).global_position
		print("isik %s zemin=%.2f fark=%.2f egim=%.2f" % [f.snapped(Vector3.ONE * 0.1), c._yuz(f.x, f.z), f.y - c._yuz(f.x, f.z), c._yayla(f, 2.2).y])
	for p in get_tree().get_nodes_in_group("persons"):
		var g := (p as Node3D).global_position
		if absf(g.y - c._yuz(g.x, g.z)) > 0.06:
			print("KISI SAPMA %s %.2f" % [g, g.y - c._yuz(g.x, g.z)])
	var CIS := load("res://scripts/level/cistern.gd") as GDScript
	var ci: Node3D = CIS.new()
	add_child(ci)
	await get_tree().physics_frame
	await get_tree().physics_frame
	for m in ci.find_children("*", "MeshInstance3D", true, false) + ci.find_children("*", "MultiMeshInstance3D", true, false):
		var me: Mesh = (m as MeshInstance3D).mesh if m is MeshInstance3D else (m as MultiMeshInstance3D).multimesh.mesh
		if not me is ArrayMesh:
			continue
		for su in me.get_surface_count():
			var ar: Array = me.surface_get_arrays(su)
			if ar[Mesh.ARRAY_NORMAL] == null:
				continue
			var kz := 0
			var no: PackedVector3Array = ar[Mesh.ARRAY_NORMAL]
			for v in no:
				if v.is_equal_approx(Vector3(0, 0, -1)) or v.length() < 0.5:
					kz += 1
			if no.size() > 100 and kz > no.size() * 0.4:
				print("NORMAL? %s %d/%d" % [m.name, kz, no.size()])
	var ew: Vector3 = ci.exit_well
	for o: Vector2 in [Vector2(1.3, -0.9), Vector2(0, 0), Vector2(-1.0, 0.9), Vector2(0.6, 0.6)]:
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(ew.x + o.x, 18.0, ew.z + o.y), Vector3(ew.x + o.x, -5, ew.z + o.y)))
		print("kiler %s vurus=%s" % [o, h.get("position", "YOK")])
	get_tree().quit()
