extends Node
## ayak_olc.tscn : dev topun mevzisindeki kişiler yere basıyor mu? (GOZ_B40_4 madde 1)
## Her kişinin iki tabanının en alçak noktası (çizilen poz), altındaki çarpışma ve çizilen yer (bat_yer ağı ya da döşeme) kaç cm.
## Ortam: BOLUM=20o|28o|32o|37o · BEKLE=kare,kare,… (ölçüm anları)
const ISTE := ["Yer", "Doseme"]


func _ready() -> void:
	var bolum := OS.get_environment("BOLUM") if OS.has_environment("BOLUM") else "20o"
	var b: Node3D = (load("res://scenes/chapter%s.tscn" % bolum) as PackedScene).instantiate()
	add_child(b)
	for i in 30:
		await get_tree().process_frame
	if b.player != null:
		b.player.process_mode = Node.PROCESS_MODE_DISABLED
	var g: Node3D = b.gun
	var cam := Camera3D.new()
	add_child(cam)
	cam.global_position = g.global_position + Vector3(9, 3, 7)
	cam.look_at(g.global_position + Vector3(-1, 1.8, -8))
	cam.make_current()
	var yuz: Array = []
	for n in g.find_children("*", "MeshInstance3D", true, false):
		if String(n.name) in ISTE:
			yuz.append([n, (n as MeshInstance3D).mesh.get_faces()])
	var gec := 0
	for bek: String in (OS.get_environment("BEKLE") if OS.has_environment("BEKLE") else "0,10,60,180").split(","):
		while gec < int(bek):
			cam.make_current()
			await get_tree().process_frame
			gec += 1
		print("OLCUM kare=", gec, " t=", Time.get_ticks_msec())
		for k in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
			var p := k as Node3D
			if p == null or p.global_position.distance_to(g.global_position) > 16.0 or not p.is_visible_in_tree():
				continue
			var d = _gderi(p)
			var s := "AYAK %-16s kok_y=%+.3f yer=%s" % [String(p.name).left(16), p.global_position.y - g.global_position.y, str((p.global_position - g.global_position).snapped(Vector3.ONE * 0.1))]
			if d == null:
				print(s, " GDeri yok")
				continue
			for a in 2:
				var t: Array = d._ga.taban_dunya(a) if d.get("_ga") != null else []
				if t.is_empty():
					s += " | -"
					continue
				var en: Vector3 = t[0]
				for v: Vector3 in t:
					if v.y < en.y:
						en = v
				var q := PhysicsRayQueryParameters3D.create(en + Vector3(0, 0.4, 0), en - Vector3(0, 1, 0), 1)
				var h := p.get_world_3d().direct_space_state.intersect_ray(q)
				var cy: float = en.y - (h["position"] as Vector3).y if not h.is_empty() else NAN
				var gy := _cizilen(yuz, en)
				s += " | %s taban-carpisma=%+.1f cm taban-cizilen=%+.1f cm (%s)" % ["LR"[a], cy * 100.0, (en.y - gy) * 100.0, "-" if h.is_empty() else String((h["collider"] as Node).name)]
			print(s)
		if OS.has_environment("KARE"):
			await _yakin(b, g, cam, OS.get_environment("KARE"), gec)
	get_tree().quit()


## Topçuların ve Urban'ın ayak yakın planı (kanıt karesi)
func _yakin(b: Node3D, g: Node3D, cam: Camera3D, dizin: String, an: int) -> void:
	DirAccess.make_dir_recursive_absolute(dizin)
	for c in b.find_children("*", "CanvasLayer", true, false) + get_tree().root.find_children("*", "CanvasLayer", false, false):
		(c as CanvasLayer).visible = false
	var l: Array = [b.urban] + (b.crew if "crew" in b else [])
	var x0 := cam.global_transform
	for i in l.size():
		var p := l[i] as Node3D
		cam.fov = 40.0
		cam.global_position = p.global_position + Vector3(0.9, 0.75, 1.5)
		cam.look_at(p.global_position + Vector3(0, 0.18, 0))
		for k in 3:
			cam.make_current()
			await get_tree().process_frame
		if OS.has_environment("ISARET"):
			for e in get_tree().get_nodes_in_group("isaret"):
				e.free()
			var d = _gderi(p)
			var noktalar: Array = []
			for a in 2:
				for v: Vector3 in d._ga.taban_dunya(a):
					noktalar.append([v, Color.RED if a == 0 else Color.BLUE])
				var sk: Skeleton3D = d.skel
				noktalar.append([sk.global_transform * sk.get_bone_global_pose(d._b["L_Foot" if a == 0 else "R_Foot"]).origin, Color.YELLOW])
			noktalar.append([p.global_position, Color.GREEN])
			print("ISARET ", i, " skel=", d.skel.global_position - p.global_position, " ", noktalar.map(func(q): return (q[0] - p.global_position).snapped(Vector3.ONE * 0.01)))
			for tm in get_tree().root.find_children("Temas", "MultiMeshInstance3D", true, false):
				var mm: MultiMesh = (tm as MultiMeshInstance3D).multimesh
				var bu := mm.buffer
				for k in mm.visible_instance_count:
					var o := Vector3(bu[k * 16 + 3], bu[k * 16 + 7], bu[k * 16 + 11]) - p.global_position
					if Vector2(o.x, o.z).length() < 1.2:
						print("  LEKE ", tm.get_path(), " ", k, " yer=", o.snapped(Vector3.ONE * 0.01), " en=%.2f boy=%.2f tur=%.2f a=%.2f nr=%.2f" % [Vector3(bu[k * 16], bu[k * 16 + 4], bu[k * 16 + 8]).length(), Vector3(bu[k * 16 + 2], bu[k * 16 + 6], bu[k * 16 + 10]).length(), bu[k * 16 + 12], bu[k * 16 + 15], bu[k * 16 + 5]])
			for q: Array in noktalar:
				var mi := MeshInstance3D.new()
				var sp := SphereMesh.new()
				sp.radius = 0.012
				sp.height = 0.024
				var m := StandardMaterial3D.new()
				m.albedo_color = q[1]
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.no_depth_test = true
				sp.material = m
				mi.mesh = sp
				mi.add_to_group("isaret")
				add_child(mi)
				mi.global_position = q[0]
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/ayak_%d_%d.jpg" % [dizin, an, i], 0.92)
	cam.global_transform = x0


func _gderi(p: Node) -> Variant:
	return p.get_node_or_null("GDeri")


func _cizilen(yuz: Array, p: Vector3) -> float:
	var en := -INF
	for y: Array in yuz:
		var x: Transform3D = (y[0] as Node3D).global_transform.affine_inverse()
		var f: PackedVector3Array = y[1]
		var o := x * (p + Vector3(0, 0.5, 0))
		for i in range(0, f.size(), 3):
			if minf(f[i].x, minf(f[i + 1].x, f[i + 2].x)) > o.x or maxf(f[i].x, maxf(f[i + 1].x, f[i + 2].x)) < o.x or minf(f[i].z, minf(f[i + 1].z, f[i + 2].z)) > o.z or maxf(f[i].z, maxf(f[i + 1].z, f[i + 2].z)) < o.z:
				continue
			var h: Variant = Geometry3D.ray_intersects_triangle(o, Vector3.DOWN, f[i], f[i + 1], f[i + 2])
			if h != null:
				en = maxf(en, ((y[0] as Node3D).global_transform * (h as Vector3)).y)
	return en
