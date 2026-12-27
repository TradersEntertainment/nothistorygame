extends Node
## Yıl kapılarının açık kanadı (78°) neye değiyor: durağan ağlar ve yürüyen kişiler. bassiz.sh res://tests/_cevre/kapi_yol.tscn
const ACI := 78.0
const OZEL := {"MÖ 2560": 165.0}      # Zeki'nin servis arabasının yolunda: duvara yaslı

func _ready() -> void:
	seed(1453)
	var ch: Node = (load("res://scenes/chapter3.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(6.0).timeout
	var b: Node3D = null
	for n in ch.find_children("*", "Node3D", true, false):
		if n.get("DOORS") != null or (n.get_script() and String(n.get_script().resource_path).ends_with("bureau.gd")):
			b = n
			break
	if b == null:
		print("BURO YOK"); get_tree().quit(); return
	var kapilar: Array = b.get_script().get_script_constant_map()["DOORS"]
	var K := []
	for d in kapilar:
		var s := float(d[0])
		var p := Vector2(s * 1.925, float(d[1]) + 0.5)
		var ac := deg_to_rad(float(OZEL.get(String(d[2]), ACI)))
		var u := p + Vector2(-s * sin(ac), -cos(ac))
		K.append([String(d[2]), p, u])
	for k in K:
		var a := AABB(Vector3(k[1].x, 0.15, k[1].y), Vector3.ZERO).expand(Vector3(k[2].x, 2.1, k[2].y))
		a = a.grow(-0.01)
		for m: VisualInstance3D in b.find_children("*", "GeometryInstance3D", true, false):
			if not m.is_visible_in_tree() or m is Label3D:
				continue
			var w := (b.global_transform.affine_inverse() * m.global_transform) * m.get_aabb()
			if w.size.length() > 6.0 or not w.intersects(a):
				continue
			var ust := m.get_parent()
			var yol := String(b.get_path_to(m))
			if yol.contains("kanat") or yol.contains("sabit") or (m is MeshInstance3D and (m as MeshInstance3D).mesh is QuadMesh and absf(w.size.x - 0.37) < 0.03):
				continue
			print("DURAN ", k[0], " ", ust.name, "/", m.name, " yer=", w.position.snapped(Vector3.ONE * 0.01), " boy=", w.size.snapped(Vector3.ONE * 0.01))
	var gor := {}
	var t := 0.0
	while t < 75.0:
		for n: Node3D in b.find_children("*", "Node3D", true, false):
			if not n.has_method("set_activity") and n != b.get("_ld_cart"):
				continue
			if not n.is_visible_in_tree():
				continue
			var q := b.to_local(n.global_position)
			for k in K:
				var c := Geometry2D.get_closest_point_to_segment(Vector2(q.x, q.z), k[1], k[2])
				var u := c.distance_to(Vector2(q.x, q.z))
				if q.y < 1.5 and u < 0.45:
					var ad := "%s %s" % [k[0], n.get_meta("spk", n.name)]
					if not gor.has(ad) or gor[ad] > u:
						gor[ad] = u
		await get_tree().create_timer(0.2).timeout
		t += 0.2
	for g in gor:
		print("YAKIN ", g, " %.2f" % gor[g])
	print("BITTI")
	get_tree().quit()
