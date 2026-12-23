extends Node3D
## Çalışma sondası (teslim edilmez): P12 gövdeleri v2'nin G modeliyle aynı yere, aynı ölçüye oturuyor mu
const Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")

func _ucg(m: Mesh, x: Transform3D) -> PackedVector3Array:
	var o := PackedVector3Array()
	for si in m.get_surface_count():
		var a := m.surface_get_arrays(si)
		var v: PackedVector3Array = a[0]
		if a[Mesh.ARRAY_INDEX] != null and not (a[Mesh.ARRAY_INDEX] as PackedInt32Array).is_empty():
			for i in a[Mesh.ARRAY_INDEX]:
				o.append(x * v[i])
		else:
			for p in v:
				o.append(x * p)
	return o

var _no := 0
const UZ := Vector3(9000, 0, 9000)
func _tm(f: PackedVector3Array) -> int:
	_no += 1
	var sh := ConcavePolygonShape3D.new()
	sh.backface_collision = true
	sh.set_faces(f)
	var b := StaticBody3D.new()
	b.collision_layer = 1 << 20
	b.collision_mask = 0
	var c := CollisionShape3D.new()
	c.shape = sh
	b.add_child(c)
	b.position = UZ + Vector3(500.0 * _no, 0, 0)
	add_child(b)
	return _no

func _kutu(f: PackedVector3Array) -> AABB:
	var a := AABB(f[0], Vector3.ZERO)
	for p in f:
		a = a.expand(p)
	return a

func _isin(t: int, a: Vector3, b: Vector3) -> Variant:
	var o := UZ + Vector3(500.0 * t, 0, 0)
	var q := PhysicsRayQueryParameters3D.create(a + o, b + o, 1 << 20)
	var h := get_world_3d().direct_space_state.intersect_ray(q)
	return null if h.is_empty() else (h["position"] as Vector3) - o

func _dok(ad: String, a: PackedFloat32Array) -> void:
	if a.is_empty():
		print("  ", ad, " ışın yok")
		return
	a.sort()
	var ic := 0
	for x in a:
		ic += 1 if absf(x) <= 0.15 else 0
	print("  %s n=%d en_az=%.2f medyan=%.2f en_cok=%.2f |fark|<=0,15: %%%d" % [ad, a.size(), a[0], a[a.size() / 2], a[-1], 100 * ic / a.size()])

func _ready() -> void:
	IstSehir.on_pisirme = false
	IstDunya.butce_us = 3000000
	var cam := Camera3D.new()
	add_child(cam)
	cam.current = true
	var d := IstDunya.build(self, false, Vector3(0, 40, 0))
	d.izle = cam
	cam.global_position = Vector3(20, 20, -45)
	for t in 60:
		await get_tree().process_frame
		var sh := IstSehir.active
		sh._last_cam = Vector3.INF
		for q in 400:
			sh._process(0.0)
			if sh._queue.is_empty():
				break
	for id: Array in [["ayasofya", "ayasofya", 1.5], ["aya_irini", "ayairini", 0.0]]:
		for it: Dictionary in IstSehir.active.items:
			if String(it["id"]) != id[0]:
				continue
			var h: Node3D = it["holder"]
			var ters := h.global_transform.affine_inverse()
			var gf := PackedVector3Array()
			for mi: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh != null and not String(mi.name).contains("Etek"):
					print("MESH ", id[0], " ", h.get_path_to(mi), " ", (ters * mi.global_transform * mi.get_aabb()))
			var gm: Dictionary = it.get("gm", {})
			if gm.is_empty():
				print("GM YOK ", id[0])
				continue
			var ad := String(gm["ad"])
			var kt: AABB = GModel.donusum(ad, it["gm_hedef"]) * GModel.kutu(ad)
			print("GMKUTU ", id[0], " ", ad, " hedef=", it["gm_hedef"], " kutu=", kt, " ust=", it.get("gm_ust_yerel"))
			for mi: MeshInstance3D in h.find_children("*", "MeshInstance3D", true, false):
				if mi.mesh != null and mi.mesh.get_faces().size() > 300 and gf.is_empty():
					gf = _ucg(mi.mesh, ters * mi.global_transform)
					print("SECILEN ", mi.name, " ucgen=", gf.size() / 3)
			var km := Kit.ag(id[1], 0)
			var perch: Vector3 = ters * (it["perch_aya"] if it.has("perch_aya") else it.get("perch", Vector3.INF))
			print("PERCH ", id[0], " yerel=", perch, " dunya=", it.get("perch_aya", it.get("perch")))
			if gf.is_empty():
				continue
			var gb := _kutu(gf)
			var gt := _tm(gf)
			print("GKUTU ", id[0], " ", gb, " boy=", gb.size)
			var k0 := km.get_aabb()
			print("P12KUTU ", id[1], " ", k0, " boy=", k0.size)
			for don: int in [0, 90, 180, 270]:
				var b := Basis(Vector3.UP, deg_to_rad(don))
				var r := Transform3D(b, Vector3.ZERO) * k0
				var ol := (gb.size.x / r.size.x + gb.size.z / r.size.z) * 0.5
				var olc: Array = [ol]
				if float(id[2]) > 0.0:
					olc.append(float(id[2]))
				for s: float in olc:
					var x := Transform3D(b.scaled(Vector3.ONE * s), Vector3.ZERO)
					var q := x * k0
					x.origin = Vector3(gb.get_center().x - q.get_center().x, gb.position.y - q.position.y, gb.get_center().z - q.get_center().z)
					var pf := _ucg(km, x)
					var pb := _kutu(pf)
					var pt := _tm(pf)
					await get_tree().physics_frame
					await get_tree().physics_frame
					print("DENEME %s don=%d olcek=%.3f fark%% x=%.1f y=%.1f z=%.1f" % [id[1], don, s, 100.0 * (pb.size.x / gb.size.x - 1.0), 100.0 * (pb.size.y / gb.size.y - 1.0), 100.0 * (pb.size.z / gb.size.z - 1.0)])
					var ustf := PackedFloat32Array()
					for i in range(-34, 35, 2):
						for j in range(-34, 35, 2):
							var a: Variant = _isin(gt, Vector3(i, 80, j), Vector3(i, -5, j))
							var c: Variant = _isin(pt, Vector3(i, 80, j), Vector3(i, -5, j))
							if a != null and c != null:
								ustf.append(c.y - a.y)
					_dok("çatı yüksekliği (P12 − G)", ustf)
					var yf := PackedFloat32Array()
					for y: float in [1.5, 4.0, 8.0, 14.0]:
						for i in range(-30, 31, 2):
							for e: Array in [[Vector3(-60, y, i), Vector3(60, y, i)], [Vector3(60, y, i), Vector3(-60, y, i)], [Vector3(i, y, -60), Vector3(i, y, 60)], [Vector3(i, y, 60), Vector3(i, y, -60)]]:
								var a: Variant = _isin(gt, e[0], e[1])
								var c: Variant = _isin(pt, e[0], e[1])
								if a != null and c != null:
									yf.append((a as Vector3).distance_to(e[0]) - (c as Vector3).distance_to(e[0]))
					_dok("yan yüz (P12 dışta +)", yf)
					if perch != Vector3.INF:
						var c: Variant = _isin(pt, perch + Vector3(0, 30, 0), perch - Vector3(0, 60, 0))
						print("  konma: G y=%.2f P12 y=%s fark=%s" % [perch.y, "yok" if c == null else "%.2f" % c.y, "-" if c == null else "%.2f" % (c.y - perch.y)])
	print("CAYA BITTI")
	get_tree().quit()
