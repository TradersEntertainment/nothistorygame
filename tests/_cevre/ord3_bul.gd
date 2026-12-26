extends Node
## Bir kutunun içindeki görünen ağları yazar (başsız): bölüm x y z yarı-boy
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "ag":      # ag <x y z> <yarı en, boy, yarı derinlik>: arşiv kitinin ağları, kutunun içindeki üçgenler
		var K = load("res://scripts/world/ist/bizans_ic_kit.gd")
		var m := Vector3(float(a[1]), float(a[2]), float(a[3]))
		var y := Vector3(float(a[4]), float(a[5]), float(a[6]))
		for ad: String in ["arsiv_oda", "arsiv_raf", "arsiv_sus", "arsiv_ipek"]:
			if not K.var_mi(ad):
				print("BUL yok ", ad)
				continue
			var ag: Mesh = load(K.KOK + ad + ".res")
			for yz in ag.get_surface_count():
				var dz: Array = ag.surface_get_arrays(yz)
				var ver: PackedVector3Array = dz[Mesh.ARRAY_VERTEX]
				var ix: PackedInt32Array = dz[Mesh.ARRAY_INDEX]
				var ic := 0
				var kes := 0
				var arka := 0
				var ust := -INF
				var alt := INF
				var z0 := INF
				var z1 := -INF
				for t in range(0, ix.size(), 3):
					var n := 0
					for q in 3:
						var v := ver[ix[t + q]] - m
						n += int(absf(v.x) < y.x and v.y > -0.05 and v.y < y.y and absf(v.z) < y.z)
					if n == 3:
						ic += 1
						for q in 3:
							ust = maxf(ust, ver[ix[t + q]].y)
							alt = minf(alt, ver[ix[t + q]].y)
							z0 = minf(z0, ver[ix[t + q]].z)
							z1 = maxf(z1, ver[ix[t + q]].z)
						var nr := (ver[ix[t + 2]] - ver[ix[t]]).cross(ver[ix[t + 1]] - ver[ix[t]])
						if nr.normalized().z < -0.9 and nr.length() > 0.02:
							arka += 1
					elif n > 0:
						kes += 1
				print("BUL AG ", ad, " yuzey=", yz, " ucgen=", ix.size() / 3, " ic=", ic, " kesisen=", kes, " arka=", arka, " y=", alt, "..", ust, " z=", z0, "..", z1, " bicim=", ag.surface_get_format(yz), " dolu=", range(dz.size()).filter(func(i): return dz[i] != null))
		get_tree().quit()
		return
	GameState.chapter_outcomes[9] = "9.6"
	var ch: Node = (load("res://scenes/chapter%s.tscn" % a[0]) as PackedScene).instantiate()
	if a.size() > 1 and a[1] == "oyna":      # <bölüm> oyna <senaryo.gd> <hız>: senaryo başsız koşar, kareler yalnız günlüğe yazılır
		GameState.chapter_outcomes[9] = "9.7" if a[0] == "10l" else "9.6"
		get_tree().root.add_child.call_deferred(ch)
		await get_tree().process_frame
		while ch.get("player") == null or ch.get("hud") == null:
			await get_tree().process_frame
		Engine.time_scale = float(a[3]) if a.size() > 3 else 1.0
		load("res://tests/_cevre/ord3_oyna.gd").new().basla(ch, ch.get("player"), "C:/oyun/ot/tests/_cevre/%s" % a[2], "D:/oyun_gecici/ord3/kuru")
		return
	print("BUL basla ", Time.get_ticks_msec())
	add_child(ch)
	print("BUL kuruldu ", Time.get_ticks_msec())
	for i in 3:
		await get_tree().process_frame
	for k in range(1, a.size(), 4):
		var m := Vector3(float(a[k]), float(a[k + 1]), float(a[k + 2]))
		var r := float(a[k + 3])
		print("BUL ", m, " r=", r)
		for n: Node in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
			if n is MultiMeshInstance3D and n.multimesh != null:
				for i in n.multimesh.instance_count:
					var p: Vector3 = (n.global_transform * n.multimesh.get_instance_transform(i)).origin
					if p.distance_to(m) < r:
						print("BUL ÇOKLU ", n.get_path(), " #", i, " ", p, " ", n.multimesh.mesh.resource_path)
						break
			elif n is MeshInstance3D and n.mesh != null:
				var b: AABB = n.global_transform * n.get_aabb()
				if b.get_center().distance_to(m) < r and b.size.length() < 4.0:
					print("BUL AĞ ", n.get_path(), " ", b.position.snappedf(0.01), " ", b.size.snappedf(0.01), " ", n.mesh.resource_path)
	get_tree().quit()
