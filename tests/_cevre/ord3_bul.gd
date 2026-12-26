extends Node
## Bir kutunun içindeki görünen ağları yazar (başsız): bölüm x y z yarı-boy
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "otag":      # 10: otağın kapı boşluğu: içinde kumaş kaldı mı, dışarıdan otağın içine delik görünüyor mu
		await _otag_bak()
		get_tree().quit()
		return
	if a[0] == "raftepe":      # mavi rafın tepesi: yüz yönüne göre üçgenlerin yeri ve pişmiş rengi
		var ag2: Mesh = load(load("res://scripts/world/ist/bizans_ic_kit.gd").KOK + "arsiv_raf.res")
		if a.size() > 1:      # "kes": bölümün ayırdığı parça ölçülür
			var R: Dictionary = load("res://scripts/chapter10a.gd").RAF
			var mk := MeshInstance3D.new()
			mk.mesh = ag2
			ag2 = load("res://scripts/level/ag_kes.gd").parca_ayir(mk, R["kutu"], {"en_az": 500, "karart": {"ust": 3.1, "en_cok": 0.2}, "arka": R["levha"]})["parca"]
			mk.free()
		var dz2: Array = ag2.surface_get_arrays(0)
		var v2: PackedVector3Array = dz2[Mesh.ARRAY_VERTEX]
		var n2: PackedVector3Array = dz2[Mesh.ARRAY_NORMAL]
		var c2: PackedColorArray = dz2[Mesh.ARRAY_COLOR]
		var i2: PackedInt32Array = dz2[Mesh.ARRAY_INDEX]
		var g2 := {}
		for t in range(0, i2.size(), 3):
			var p := v2[i2[t]]
			if absf(p.x) > 1.8 or p.z < -11.25 or p.z > -9.9 or minf(p.y, minf(v2[i2[t + 1]].y, v2[i2[t + 2]].y)) < 3.05:
				continue
			var nn := n2[i2[t]].round()
			var an := "%s y%.2f" % [nn, snappedf(maxf(p.y, maxf(v2[i2[t + 1]].y, v2[i2[t + 2]].y)), 0.05)]
			if not g2.has(an):
				g2[an] = [0, AABB(p, Vector3.ZERO), Color(0, 0, 0, 0)]
			for q in 3:
				g2[an][1] = (g2[an][1] as AABB).expand(v2[i2[t + q]])
				g2[an][2] += c2[i2[t + q]]
			g2[an][0] += 1
		for an in g2:
			print("RAFTEPE ", an, " n=", g2[an][0], " kutu=", (g2[an][1] as AABB).position.snappedf(0.01), (g2[an][1] as AABB).end.snappedf(0.01), " renk=", g2[an][2] / (3.0 * g2[an][0]))
		get_tree().quit()
		return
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


func _otag_bak() -> void:
	var c: Node3D = (load("res://scenes/chapter10.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(c)
	while c.get("player") == null or c.get("hud") == null or c.get("_perde") == null:
		await get_tree().process_frame
	await get_tree().process_frame
	print("OTAG kesildi=", c._perde.kesilen)
	var bolge := AABB(Vector3(-7, -1.5, -63), Vector3(14, 9, 12.5))
	var ad := {}
	var kanat := []
	for n: MeshInstance3D in c.find_children("*", "MeshInstance3D", true, false):
		if n.mesh == null or not n.is_visible_in_tree():
			continue
		var b := n.global_transform * n.get_aabb()
		if not b.intersects(bolge):
			continue
		var yz := n.mesh.get_faces()
		var al := PackedVector3Array()
		var g := n.global_transform
		var oran := b.size.x > 11.0 and b.size.z > 11.0 and b.size.y > 5.0
		for i in range(0, yz.size(), 3):
			var p := [g * yz[i], g * yz[i + 1], g * yz[i + 2]]
			if AABB(p[0], Vector3.ZERO).expand(p[1]).expand(p[2]).intersects(bolge):
				al.append_array([g.affine_inverse() * p[0], g.affine_inverse() * p[1], g.affine_inverse() * p[2]])
		if oran:
			var dz: Array = n.mesh.surface_get_arrays(0)
			print("OTAG buyuk ağ ", n.get_path(), " yuzey=", n.mesh.get_surface_count(), " ucgen=", yz.size() / 3, " bolgede=", al.size() / 3, " uv=", dz[Mesh.ARRAY_TEX_UV] is PackedVector2Array, " kesik=", n.get_meta("birlesik", false), " kutu=", b.position.snappedf(0.1), b.size.snappedf(0.1))
		if al.is_empty():
			continue
		var sh := ConcavePolygonShape3D.new()
		sh.backface_collision = true
		sh.set_faces(al)
		var st := StaticBody3D.new()
		st.collision_layer = 1 << 25
		st.collision_mask = 0
		var cs := CollisionShape3D.new()
		cs.shape = sh
		st.add_child(cs)
		n.add_child(st)
		st.global_transform = g
		ad[st.get_instance_id()] = [n, String(n.get_path()).contains("GModel_otag3")]
		if n.get_parent() in c._perde.kanatlar:
			kanat.append([n, st])
	var uzay := c.get_world_3d().direct_space_state
	var gozler := [Vector3(0, 1.6, -50), Vector3(3, 1.6, -50.5), Vector3(-3, 1.6, -50.5), Vector3(5, 1.6, -52), Vector3(-5, 1.6, -52), Vector3(0, 1.6, -53.6), Vector3(1.6, 1.6, -53.2), Vector3(-1.6, 1.6, -53.2)]
	for acik in [false, true]:
		for k: Node3D in c._perde.kanatlar:
			k.scale = Vector3(0.30, 1, 1.9) if acik else Vector3.ONE
		for q: Array in kanat:
			(q[1] as Node3D).global_transform = (q[0] as Node3D).global_transform
			if acik:      # beden ölçeklenemez: üçgenler ölçekli kurulur
				var f: PackedVector3Array = (q[1].get_child(0).shape as ConcavePolygonShape3D).get_faces()
				var o := (q[0] as Node3D).get_parent() as Node3D
				var gg := (q[0] as Node3D).global_transform
				for i in f.size():
					f[i] = gg * f[i]
				(q[1] as Node3D).top_level = true
				(q[1] as Node3D).global_transform = Transform3D.IDENTITY
				(q[1].get_child(0).shape as ConcavePolygonShape3D).set_faces(f)
				o.set_meta("ok", true)
		await get_tree().physics_frame
		await get_tree().physics_frame
		var y0: float = c._at(Vector3(0, 0, -54.95)).y
		for goz: Vector3 in gozler:
			var say := {}
			var delik := []
			var kumas := []
			for iy in 40:
				for ix in 44:
					var h := Vector3(-2.2 + ix * 0.1023, y0 + 0.06 + iy * 0.105, -55.3)
					var o := Vector3(goz.x, y0 + goz.y, goz.z)
					var r := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + (h - o).normalized() * 30.0, 1 << 25))
					var ag := absf(h.x) < 1.2 and h.y < y0 + 3.2      # kapı ağzından geçen ışın
					var an := "YOK"
					if not r.is_empty():
						var e: Array = ad[r["collider_id"]]
						var p: Vector3 = r["position"]
						an = "OTAG" if e[1] else String((e[0] as Node).name)
						if e[1] and absf(p.x) < 1.15 and p.y < y0 + 3.1 and p.z > -58.4:
							kumas.append(p.snappedf(0.01))
							an = "KUMAS"
						elif ag and p.z < -57.7:      # geçidin arka perdesinin ardı
							delik.append([an, p.snappedf(0.01)])
							an = "DELIK"
					elif ag:
						delik.append(["bos", h.snappedf(0.01)])
						an = "DELIK"
					if not ag and an != "KUMAS":
						continue
					say[an] = int(say.get(an, 0)) + 1
			print("OTAG perde_acik=", acik, " goz=", goz, " ", say, " delik=", delik.size(), delik.slice(0, 6), " kumas=", kumas.size(), kumas.slice(0, 6))
