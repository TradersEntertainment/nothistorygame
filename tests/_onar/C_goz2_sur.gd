extends Node3D
## İkinci göz (C): gerçek surda (22'nin kurulumu) işsiz işçinin yeniden araması kaç ms; eski / yeni wall_fight

func _ready() -> void:
	get_tree().current_scene = self
	var t0 := Time.get_ticks_msec()
	var sur := SurSet.sec("22", false)
	var ss := SurSetSahne.new()
	ss.sur = sur
	add_child(ss)
	ss.set_repair(LandWalls.STAGES)
	print("SUR kurulum %d ms" % (Time.get_ticks_msec() - t0))
	for i in 6:
		await get_tree().physics_frame
	var kam := Camera3D.new()
	add_child(kam)
	for ad: String in ["res://tests/_onar/C_eski_wf.gd", "res://scripts/level/wall_fight.gd"]:
		var wf: Node3D = load(ad).new()
		add_child(wf)
		wf.set_process(false)
		wf.call("add_builders", sur.gedik_onu() + Vector3(0, 0, 1.1), 4, 2250)
		for i in 6:
			await get_tree().physics_frame
		var is_: Dictionary = wf.get("_is")
		print("== %s ilk kurulumda isi olan %d/%d" % [ad.get_file(), is_.values().filter(func(d): return d["n"] != null).size(), is_.size()])
		var p0: Node3D = is_.keys()[0]
		kam.global_position = p0.global_position + Vector3(0, 2, 25)
		kam.rotation.y = PI
		kam.make_current()
		await get_tree().physics_frame
		# Yer hiç yok: iş yerlerinin hepsi dolu say (öbür işçilerin işi dursun diye kalabalık koyulmaz, zemin denetimi kapatılır)
		var duvar := StaticBody3D.new()
		for p: Node3D in is_:
			for x in range(-5, 6):
				for z in range(-5, 6):
					if x == 0 and z == 0:
						continue
					var c := CollisionShape3D.new()
					var b := BoxShape3D.new()
					b.size = Vector3(0.35, 1.6, 0.35)
					c.shape = b
					c.position = p.global_position + Vector3(x * 0.8, 0.8, z * 0.8)
					duvar.add_child(c)
		var kk0 := Node3D.new()      # kendi kökü olan barikat gibi (Asama)
		add_child(kk0)
		kk0.add_child(duvar)
		for p in is_:
			var d: Dictionary = is_[p]
			if is_instance_valid(d["n"]):
				(d["n"] as Node).queue_free()
			d["n"] = null
			d["dene"] = 0
		for k in 13:
			await get_tree().physics_frame
			wf.set("_is_t", 1.0)
			var t1 := Time.get_ticks_usec()
			wf.call("_is_izle", 0.0)
			print("   izle %d: %.1f ms is=%d" % [k, (Time.get_ticks_usec() - t1) / 1000.0, is_.values().filter(func(d): return d["n"] != null).size()])
		var p1: Person = is_.keys()[0]
		if wf.has_method("_is_onu"):
			var t2 := Time.get_ticks_usec()
			var o1: Array = wf.call("_is_onu", p1)
			print("   _is_onu %.2f ms %s" % [(Time.get_ticks_usec() - t2) / 1000.0, str(o1.size())])
		var t3 := Time.get_ticks_usec()
		wf.call("_is_barikat", p1, wf.get("KAZIK"))
		print("   _is_barikat %.2f ms" % ((Time.get_ticks_usec() - t3) / 1000.0))
		var h: Vector3 = wf.get("KAZIK")
		var o0 := p1.position
		var y0: float = is_[p1]["yaw"]
		var sr: float = wf.call("_is_serit", o0)
		var kv := [Vector3.ZERO]
		for r: float in [0.3, 0.6, 0.9, 1.2]:
			for k in 8:
				kv.append(Vector3(cos(k * PI / 4.0), 0, sin(k * PI / 4.0)) * r)
		var olc := func(ad2: String, n: int, f: Callable) -> void:
			var t4 := Time.get_ticks_usec()
			for i in n:
				f.call()
			print("   %s x%d %.2f ms" % [ad2, n, (Time.get_ticks_usec() - t4) / 1000.0])
		olc.call("_is_ara kv", 1, func(): wf.call("_is_ara", p1, kv, o0, y0, sr, h, 0.3, true))
		olc.call("_is_ara uzak", 1, func(): wf.call("_is_ara", p1, wf.call("kv_uzak"), o0, y0, sr, h, 0.3, true))
		olc.call("_is_ucgenler", 1, func(): wf.call("_is_ucgenler", ss, p1.global_position, 1.2, 0.4, 2.2))
		var sp := get_world_3d().direct_space_state
		var kokler := {}
		for p: Person in is_:
			for a: float in [0.0, 0.35, -0.35, 0.7, -0.7, 1.05, -1.05]:
				for r: float in [0.8, 0.7, 0.9, 0.6]:
					var g: Vector3 = p.global_transform * (Vector3(h.x, 0, h.z).normalized().rotated(Vector3.UP, a) * r)
					var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 2.2, 0), g + Vector3(0, 0.4, 0), 1))
					if not hit.is_empty() and hit["collider"] is StaticBody3D:
						kokler[(hit["collider"] as Node).get_parent()] = p
		for kk: Node in kokler:
			var p2: Person = kokler[kk]
			var t5 := Time.get_ticks_usec()
			var gs := kk.find_children("*", "GeometryInstance3D", true, false)
			var t6 := Time.get_ticks_usec()
			var mm := 0
			var ornek := 0
			var degen := 0
			var ucg := 0
			var gz := AABB(p2.global_position + Vector3(-1.2, 0.4, -1.2), Vector3(2.4, 1.8, 2.4))
			for x in gs:
				if x is MultiMeshInstance3D and x.multimesh:
					mm += 1
					ornek += x.multimesh.instance_count
				elif x is MeshInstance3D and x.mesh and x.is_visible_in_tree() and gz.intersects(x.global_transform * x.mesh.get_aabb()):
					degen += 1
					ucg += x.mesh.get_faces().size() / 3
			var t7 := Time.get_ticks_usec()
			var uu: PackedVector3Array = wf.call("_is_ucgenler", kk, p2.global_position, 1.2, 0.4, 2.2)
			print("   KOK %s cocuk=%d geo=%d multimesh=%d ornek=%d kutuya degen ag=%d ucgenleri=%d secilen=%d | find %.1f ms ucgenler %.1f ms" % [kk.get_path(), kk.get_child_count(), gs.size(), mm, ornek, degen, ucg, uu.size() / 3,
				(t6 - t5) / 1000.0, (Time.get_ticks_usec() - t7) / 1000.0])
		olc.call("_ry", 100, func(): wf.call("_ry", o0.x, o0.z))
		olc.call("_is_serit", 100, func(): wf.call("_is_serit", o0))
		olc.call("_is_kati", 100, func(): wf.call("_is_kati", o0, 0.14))
		olc.call("_is_arada", 100, func(): wf.call("_is_arada", o0, o0 + Vector3(0.7, 0, 0)))
		olc.call("crowded", 100, func(): Unclip.crowded(p1, p1.global_position, 0.5))
		olc.call("_is_engel", 100, func(): wf.call("_is_engel", p1, o0, Basis(), h, 0.3))
		olc.call("_is_ayak_zemin", 100, func(): wf.call("_is_ayak_zemin", p1.transform))
		olc.call("_is_bekle", 1, func(): wf.call("_is_bekle", p1, kv))
		kk0.queue_free()
		wf.queue_free()
		await get_tree().process_frame
	get_tree().quit()
