extends Node
## sg_olc: bölümü başsız açar, dünya çarpışması kurulunca ışın ve yürüyüş ölçer.
## --bolum=17 --bekle=8 --isin="ad,x,z,y0,y1;…" (yukarıdan aşağı ışın) --yuru="ad,x,y,z,x2,z2[,x3,z3…];…" (0,35 m kapsül, yerçekimli, 4 m/sn)
var a := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			a[s.substr(2, i - 2)] = s.substr(i + 1)
	seed(1453)
	GameState.settings["quality"] = 0
	var ch: Node = (load("res://scenes/chapter%s.tscn" % a.get("bolum", "10g")) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(float(a.get("bekle", "4"))).timeout
	for t in 600:
		var hazir := true
		for w in get_tree().get_nodes_in_group("world_walk"):
			hazir = hazir and w.done
		if hazir:
			break
		await get_tree().process_frame
	await get_tree().physics_frame
	await get_tree().physics_frame
	var uz := (ch as Node3D).get_world_3d().direct_space_state if ch is Node3D else get_viewport().find_world_3d().direct_space_state
	var haric: Array[RID] = []
	if ch.get("player"):
		haric.append(ch.player.get_rid())
	for s: String in String(a.get("isin", "")).split(";", false):
		var p := s.split(",")
		var q := PhysicsRayQueryParameters3D.create(Vector3(float(p[1]), float(p[3]), float(p[2])), Vector3(float(p[1]), float(p[4]), float(p[2])), 1, haric)
		var h := uz.intersect_ray(q)
		print("ISIN %s x=%s z=%s y=%s %s" % [p[0], p[1], p[2], "yok" if h.is_empty() else "%.2f" % h.position.y, "" if h.is_empty() else str((h.collider as Node).get_path()).right(60)])
	for s: String in String(a.get("yuru", "")).split(";", false):
		var p := s.split(",")
		var b := CharacterBody3D.new()
		var cs := CollisionShape3D.new()
		var k := CapsuleShape3D.new()
		k.radius = 0.35
		k.height = 1.7
		cs.shape = k
		cs.position.y = 0.86
		b.add_child(cs)
		b.floor_max_angle = deg_to_rad(50)
		b.floor_snap_length = 0.4
		add_child(b)
		b.global_position = Vector3(float(p[1]), float(p[2]), float(p[3]))
		var tamam := true
		for i in range(4, p.size() - 1, 2):
			var hd := Vector2(float(p[i]), float(p[i + 1]))
			var takili := 0
			while Vector2(b.global_position.x, b.global_position.z).distance_to(hd) > 0.35 and takili < 90:
				await get_tree().physics_frame
				var once := b.global_position
				var y := Vector3(hd.x - once.x, 0, hd.y - once.z).normalized() * 4.0
				b.velocity = Vector3(y.x, b.velocity.y - 0.35 if not b.is_on_floor() else 0.0, y.z)
				b.move_and_slide()
				# oyuncunun basamak çıkışı (0,45 m)
				if b.is_on_wall() and b.is_on_floor():
					var yt := b.global_transform
					if not b.test_move(yt, Vector3(0, 0.45, 0)):
						yt.origin.y += 0.45
						if not b.test_move(yt, y.normalized() * 0.15):
							b.global_position += Vector3(0, 0.45, 0) + y.normalized() * 0.15
							b.apply_floor_snap()
				takili = takili + 1 if b.global_position.distance_to(once) < 0.02 else 0
				if b.global_position.y < -30.0:
					takili = 999
			if takili >= 90:
				tamam = false
				var ne := ""
				for c in b.get_slide_collision_count():
					ne += " " + str((b.get_slide_collision(c).get_collider() as Node).get_path()).right(50)
				print("YURU %s TAKILDI %s -> %s%s" % [p[0], b.global_position, hd, ne])
				break
		if tamam:
			print("YURU %s tamam son=%s" % [p[0], b.global_position])
		b.queue_free()
	if a.has("adam"):      # kalabalık figürlerinin ayağı yere basıyor mu
		var say := 0
		var kotu := 0
		for n in get_tree().root.find_children("*", "MultiMeshInstance3D", true, false):
			var mmi := n as MultiMeshInstance3D
			if not mmi.has_meta("crowd_spec") or not mmi.is_visible_in_tree():
				continue
			for i in mmi.multimesh.instance_count:
				var g := (mmi.global_transform * mmi.multimesh.get_instance_transform(i)).origin
				if g.y < -100.0:
					continue
				say += 1
				var h := uz.intersect_ray(PhysicsRayQueryParameters3D.create(g + Vector3(0, 0.6, 0), g + Vector3(0, -2.5, 0), 1, haric))
				if h.is_empty() or absf(h.position.y - g.y) > 0.15:
					kotu += 1
					if kotu < 40:
						print("ADAM %s zemin=%s %s" % [g, "yok" if h.is_empty() else "%.2f" % h.position.y, str(mmi.get_path()).right(60)])
		print("ADAM toplam=%d kotu=%d" % [say, kotu])
	print("SG_OLC bitti")
	get_tree().quit()
