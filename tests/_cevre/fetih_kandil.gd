extends Node3D
## Oturup kandili suya uzatan Yakovos: elin altında asılı kumaş hangi ağın, hangi kemiğin; kandil elin neresinde (başsız ölçüm)

func _ready() -> void:
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1.6, 4.0)
	cam.current = true
	var y := Person.new({"coat": Color("5a4a38"), "pants": Color("3a3028"), "hat": "hood", "beard": true, "mustache": true,
		"hair": Color("8a8478"), "skin": Color("d8a888")})
	y.set_meta("spk", "SPK_YAKOVOS")
	y.set_meta("no_ground", true)
	add_child(y)
	y.equip("lamp")
	y.position = Vector3(-0.02, 0.2, -0.78)
	y.rotation = Vector3(0, PI, 0)
	y.set_activity("sit")
	for i in 60:
		await get_tree().process_frame
	# [oturduğu yer, dönüş, elin yeri, eğilme]
	for a: Array in [[Vector3(0.1, 0.2, -0.76), PI + 0.55, Vector3(-0.62, 0.66, -1.16), 0.36]]:
		Stage.grip_release(y)
		y.position = a[0]
		y.rotation = Vector3(0, a[1], 0)
		for i in 40:
			await get_tree().process_frame
		Stage.grip_hold(y, self, [a[2]], -1.0, a[3])
		for i in 90:
			await get_tree().process_frame
		_ozet(y, a)
	get_tree().quit()


func _ozet(y: Node3D, a: Array) -> void:
	var sk: Skeleton3D = y.get_node("GDeri").skel
	var lp := y.find_child("Lamp", true, false) as Node3D
	var gm: AABB
	for c in lp.find_children("*", "MeshInstance3D", true, false):
		if c.name != "Flame":
			gm = c.global_transform * c.get_aabb()
	var al := lp.find_child("Flame", true, false) as Node3D
	print("KNO %s\n   el=%s hedef=%s kandil=%s alev=%s yukari=%s" % [a, (sk.global_transform * sk.get_bone_global_pose(sk.find_bone("L_Hand")).origin).snapped(Vector3.ONE * 0.01), a[2], gm, al.global_position.snapped(Vector3.ONE * 0.01), lp.global_basis.y.normalized().snapped(Vector3.ONE * 0.01)])
	var s := "   ayak"
	for b in ["L_Foot", "R_Foot", "L_Calf", "R_Calf"]:
		s += " %s=%s" % [b, (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b)).origin).snapped(Vector3.ONE * 0.01)]
	print("KNO", s)
	for c in y.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null:
			continue
		var bk: Array[Transform3D] = []
		var pel := []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			pel.append(sk.get_bone_name(bi) == "PelerinEtek")
			bk.append(sk.global_transform * sk.get_bone_global_pose(bi) * mi.skin.get_bind_pose(b))
		var ar := mi.mesh.surface_get_arrays(0)
		var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
		var bs = ar[Mesh.ARRAY_BONES]
		var ws = ar[Mesh.ARRAY_WEIGHTS]
		var n: int = bs.size() / vs.size()
		var kutu := AABB()
		var dis := 0
		var ilk := true
		for i in vs.size():
			var p := Vector3.ZERO
			var pw := 0.0
			for k in n:
				p += (bk[bs[i * n + k]] * vs[i]) * float(ws[i * n + k])
				if pel[bs[i * n + k]]:
					pw += ws[i * n + k]
			if pw > 0.3:
				kutu = AABB(p, Vector3.ZERO) if ilk else kutu.expand(p)
				ilk = false
				var u := (p.z + 0.075) / 1.825
				var w := 0.66 * pow(maxf(0.0, 1.0 - u * u), 0.55) + 0.03
				if absf(p.x) > w and p.y < 0.62:
					dis += 1
		if not ilk:
			print("KNO   pelerin ucu kutu=%s kayigin disinda=%d" % [kutu, dis])


func _dok(y: Node3D, ad: String) -> void:
	var lp := y.find_child("Lamp", true, false) as Node3D
	print("KND %s kandil=%s olcek=%s gorunur=%s" % [ad, lp.global_position.snapped(Vector3.ONE * 0.01), lp.global_basis.get_scale().snapped(Vector3.ONE * 0.01), lp.is_visible_in_tree()])
	for c in lp.find_children("*", "GeometryInstance3D", true, false):
		var g := c as GeometryInstance3D
		print("KND   %s gorunur=%s kutu=%s" % [g.name, g.is_visible_in_tree(), (g.global_transform * g.get_aabb())])
	var d = y.get_node_or_null("GDeri")
	if d == null:
		var l := []
		for c in y.find_children("*", "", true, false):
			if c is Skeleton3D or c is MeshInstance3D:
				l.append("%s:%s" % [y.get_path_to(c), c.get_class()])
		print("KND GDeri yok ", l.size())
		return
	var sk: Skeleton3D = d.skel
	for z in d.get("_zincir"):
		if z["tur"] == "kol":
			var s := "KND %s kol %s:" % [ad, z["yan"]]
			for kem in z["kem"]:
				s += str((sk.global_transform * sk.get_bone_global_pose(kem).origin).snapped(Vector3.ONE * 0.01))
			print(s)
	var el := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("R_Hand")).origin
	var el2 := sk.global_transform * sk.get_bone_global_pose(sk.find_bone("L_Hand")).origin
	for c in y.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		if mi.skin == null:
			var kt: AABB = mi.global_transform * mi.get_aabb()
			for h: Vector3 in [el, el2]:
				if kt.grow(0.15).has_point(h):
					print("KND   derisiz yakin %s yol=%s kutu=%s" % [mi.name, str(y.get_path_to(mi)).left(90), kt])
			continue
		var bk: Array[Transform3D] = []
		for b in mi.skin.get_bind_count():
			var bi := mi.skin.get_bind_bone(b)
			if bi < 0:
				bi = sk.find_bone(mi.skin.get_bind_name(b))
			bk.append(sk.global_transform * sk.get_bone_global_pose(bi) * mi.skin.get_bind_pose(b))
		for sf in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(sf)
			var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var bs = ar[Mesh.ARRAY_BONES]
			var ws = ar[Mesh.ARRAY_WEIGHTS]
			var n: int = bs.size() / vs.size()
			var say := {}
			var kutular := {}
			var kutu := AABB()
			var ilk := true
			for i in vs.size():
				var p := Vector3.ZERO
				var en := 0.0
				var eb := 0
				for k in n:
					var w: float = ws[i * n + k]
					if w > 0.0:
						p += (bk[bs[i * n + k]] * vs[i]) * w
						if w > en:
							en = w
							eb = bs[i * n + k]
				if ad == "uzanirken" and p.x < -0.58 and p.y < 0.6 and i % 25 == 0:
					var l := ""
					for k in n:
						if ws[i * n + k] > 0.0:
							var q := mi.skin.get_bind_bone(bs[i * n + k])
							l += " %s=%.2f" % [sk.get_bone_name(q) if q >= 0 else str(mi.skin.get_bind_name(bs[i * n + k])), ws[i * n + k]]
					print("KNW ag=%s p=%s%s" % [vs[i].snapped(Vector3.ONE * 0.01), p.snapped(Vector3.ONE * 0.01), l])
				for h: Vector3 in [el, el2]:
					if p.y < h.y - 0.1 and Vector2(p.x - h.x, p.z - h.z).length() < 0.45:
						var bi := mi.skin.get_bind_bone(eb)
						var bn := sk.get_bone_name(bi) if bi >= 0 else str(mi.skin.get_bind_name(eb))
						bn += " L" if h == el2 else " R"
						say[bn] = int(say.get(bn, 0)) + 1
						kutular[bn] = (kutular[bn] as AABB).expand(p) if kutular.has(bn) else AABB(p, Vector3.ZERO)
						if ilk:
							kutu = AABB(p, Vector3.ZERO)
							ilk = false
						kutu = kutu.expand(p)
			if not say.is_empty():
				for bn in say:
					if "Hand" in bn or "Forearm" in bn or "arm" in bn or "Pinky" in bn or "Ring" in bn or "Middle" in bn or "Index" in bn or "Thumb" in bn or "Etek" in bn:
						if false: print("KNV %s %s n=%d kutu=%s" % [ad, bn, say[bn], kutular[bn]])
