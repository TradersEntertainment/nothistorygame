extends Node
## Sur okçularının taşa dayanan eli: çizilen (derisi giydirilmiş) ağın sağ el köşelerinden taşa imzalı uzaklık (mm; eksi = taşın içinde).
## Ölçüt: avucun en yakın köşesi −2…+5 mm, taşın içinde 0 parmak ucu köşesi. Gerçek ekran ister (GDeri pozu çizimden önce yazar).
## HARITA="x0,x1,z0,z1,adım" : o dikdörtgenin üst yüz yükseklikleri. CIKTI verilirse her okçunun yakın karesi de yazılır.
const DERIN := 0.12

var taslar: Array = []


func _ready() -> void:
	var b: Node3D = (load("res://scenes/chapter18b.tscn") as PackedScene).instantiate()
	add_child(b)
	get_viewport().disable_3d = true
	for i in 40:
		await get_tree().process_frame
	for c in b.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	if b.player != null:
		b.player.visible = false
		b.player.process_mode = Node.PROCESS_MODE_DISABLED
	var okcu: Array = []
	for n in b.find_children("*", "Node", true, false):
		if n.has_method("coz") and n.get("tas") != null:
			n.set("_next", 1e9)
			okcu.append(n)
	var K: Array = okcu.map(func(n: Node) -> AABB: return AABB((n.get_parent() as Node3D).global_position, Vector3.ZERO).expand((n.get_parent() as Node3D).global_position + Vector3(0, 1.9, 0)).grow(1.3))
	for n in b.find_children("*", "GeometryInstance3D", true, false):
		if n.layers == 0 or not n.is_visible_in_tree() or not _tas_mi(n):
			continue
		var m: Mesh = null
		var X: Array = []
		if n is MeshInstance3D and n.skin == null:
			m = n.mesh
			X = [n.global_transform]
		elif n is MultiMeshInstance3D and n.multimesh:
			m = n.multimesh.mesh
			for i in n.multimesh.instance_count:
				X.append(n.global_transform * n.multimesh.get_instance_transform(i))
		if m == null:
			continue
		var tm := PackedVector3Array()
		for x: Transform3D in X:
			var k := x * m.get_aabb()
			if absf(x.basis.determinant()) < 1e-9 or not K.any(func(q: AABB) -> bool: return q.intersects(k)):
				continue
			if tm.is_empty():
				tm = m.get_faces()
			var F: PackedVector3Array = x * tm
			var al := PackedVector3Array()
			for i in range(0, F.size(), 3):
				var u := AABB(F[i], Vector3.ZERO).expand(F[i + 1]).expand(F[i + 2])
				if K.any(func(q: AABB) -> bool: return q.intersects(u)):
					al.append_array([F[i], F[i + 1], F[i + 2]])
			if al.size():
				taslar.append([n.name, al, k])
	print("EL tas=", taslar.map(func(t: Array) -> String: return t[0]))
	var h := OS.get_environment("HARITA").split_floats(",", false)
	if h.size() == 5:
		var z := h[2]
		while z <= h[3]:
			var s := "HAR z=%.2f" % z
			var x := h[0]
			while x <= h[1]:
				var u := _isin(Vector3(x, 14.0, z), Vector3.DOWN)
				s += " %6.3f" % (14.0 - u[0] if not u.is_empty() else 0.0)
				x += h[4]
			print(s)
			z += h[4]
	var cam := Camera3D.new()
	add_child(cam)
	cam.make_current()
	await get_tree().create_timer(4.0).timeout
	var no := 0
	for n: Node in okcu:
		no += 1
		await RenderingServer.frame_post_draw
		_olc(no, n)
		if OS.get_environment("CIKTI") != "":
			var p := n.get_parent() as Node3D
			var o: Vector3 = n.get("tas")
			var yan := p.global_basis.x.normalized()
			var bak := [[o + Vector3(0, 0.45, 0) + yan * -1.0 + Vector3(0, 0, 0.5), 45.0], [o + Vector3(-2.2, 0.9, 1.9), 50.0], [o + Vector3(1.9, 0.6, 2.4), 50.0]]
			for i in bak.size():
				cam.global_position = bak[i][0]
				cam.look_at(o + (Vector3.ZERO if i == 0 else Vector3(0, 0.1, 0.4)))
				cam.fov = bak[i][1]
				get_viewport().disable_3d = false
				for k in 3:
					await get_tree().process_frame
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/el%d_%d.jpg" % [OS.get_environment("CIKTI"), no, i], 0.92)
				get_viewport().disable_3d = true
	get_tree().quit()


func _tas_mi(m: Node) -> bool:
	var p := str(m.get_path()).to_lower()
	return ("surailesi" in p or "sipertasi" in p) and not "leke" in p and not "akinti" in p and not "bitki" in p and not "golge" in p


func _isin(o: Vector3, d: Vector3) -> Array:
	var en := []
	for t: Array in taslar:
		if not (t[2] as AABB).grow(0.02).intersects_segment(o, o + d * 6.0):
			continue
		var F: PackedVector3Array = t[1]
		for i in range(0, F.size(), 3):
			var h: Variant = Geometry3D.ray_intersects_triangle(o, d, F[i], F[i + 1], F[i + 2])
			if h == null:
				continue
			var u := o.distance_to(h)
			if en.is_empty() or u < en[0]:
				en = [u, h, (F[i + 2] - F[i]).cross(F[i + 1] - F[i]).normalized(), t[0]]
	return en


## İmzalı uzaklık: taş yüzü boyunca dışarıdan içeri ışın; köşe yüzün altındaysa eksi
func _uzak(v: Vector3, n: Vector3) -> float:
	var r := _isin(v + n * DERIN, -n)
	return INF if r.is_empty() else (float(r[0]) - DERIN)


func _olc(no: int, n: Node) -> void:
	var gd: Node = n.get("_gd")
	var p := n.get_parent() as Node3D
	if gd == null:
		print("EL %d %s GDeri yok" % [no, p.name])
		return
	var sk: Skeleton3D = gd.get("skel")
	var kem := -1
	for z: Dictionary in gd.get("_zincir"):
		if z["tur"] == "kol" and z["yan"] == "r":
			kem = z["kem"][2]
	var el := {kem: true}
	var uc := {}
	for i in sk.get_bone_count():
		if el.has(sk.get_bone_parent(i)):
			el[i] = true
			if sk.get_bone_children(i).is_empty():
				uc[i] = true
	var yuz: Vector3 = n.get("yuz")
	var U: Array = []
	var E: Array = []
	var bh := sk.global_transform * sk.get_bone_global_pose(kem)
	var bas := bh.origin
	var yon := (bas - (sk.global_transform * sk.get_bone_global_pose(sk.get_bone_parent(kem))).origin).normalized()
	for z: Dictionary in gd.get("_zincir"):
		if z["tur"] == "kol" and z["yan"] == "r":
			yon = ((sk.global_transform.basis * sk.get_bone_global_pose(kem).basis).orthonormalized() * (Basis(z["kv_b"]["hq0"] as Quaternion).inverse() * (z["kv_b"]["f0"] as Vector3))).normalized()
	var ic := 0
	var icu := 0
	var enu := INF
	for m: MeshInstance3D in sk.find_children("*", "MeshInstance3D", true, false):
		if m.skin == null or not m.is_visible_in_tree():
			continue
		var B: Array = []
		var K: PackedInt32Array = []
		for i in m.skin.get_bind_count():
			var k := m.skin.get_bind_bone(i)
			if k < 0:
				k = sk.find_bone(m.skin.get_bind_name(i))
			K.append(k)
			B.append(sk.global_transform * sk.get_bone_global_pose(k) * m.skin.get_bind_pose(i))
		for s in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var ab: PackedInt32Array = a[Mesh.ARRAY_BONES]
			var aw: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
			var q := ab.size() / v.size()
			for i in v.size():
				var e := 0.0
				var eu := 0.0
				var w := Vector3.ZERO
				for j in q:
					var g := aw[i * q + j]
					if g <= 0.0:
						continue
					w += (B[ab[i * q + j]] as Transform3D) * v[i] * g
					if el.has(K[ab[i * q + j]]):
						e += g
					if uc.has(K[ab[i * q + j]]):
						eu += g
				if e < 0.6:
					continue
				var u := _uzak(w, yuz)
				U.append(u)
				E.append([(w - bas).dot(yon), u])
				if OS.get_environment("DOK") != "":
					var dn := -yuz.normalized()
					var dy := (yon - dn * yon.dot(dn)).normalized()
					print("KOSE %d %.4f %.4f %.4f %.2f" % [no, (w - bas).dot(dy), (w - bas).dot(dn.cross(dy)), (w - bas).dot(dn), e])
				if u < -0.002:
					ic += 1
					if eu > 0.4:
						icu += 1
				if eu > 0.4:
					enu = minf(enu, u)
	U.sort()
	# el ekseni boyunca (bilekten parmak ucuna) dilim dilim en yakın köşe: elin taşa göre eğimi buradan okunur
	E.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	var dl := ""
	for i in 8:
		var L := E.slice(i * E.size() / 8, (i + 1) * E.size() / 8).map(func(x: Array) -> float: return x[1])
		dl += " %.0f" % (float(L.min()) * 1000.0)
	print("EL %d dilim(mm)%s" % [no, dl])
	var kol := p.global_transform.affine_inverse() * (sk.global_transform * sk.get_bone_global_pose(kem)).origin
	print("EL %d %s kose=%d enYakin=%.1f mm  icte=%d  parmakUcuIcte=%d ucEnYakin=%.1f  5mm_icinde=%d  bilek(yerel)=%s yer=%s" % [no, p.name, U.size(), U[0] * 1000.0 if U.size() else 0.0, ic, icu, enu * 1000.0, U.filter(func(x: float) -> bool: return absf(x) < 0.005).size(), kol, p.global_position])
