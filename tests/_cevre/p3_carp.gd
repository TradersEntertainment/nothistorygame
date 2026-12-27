extends Node
## Deneme aracı: verilen noktaların çevresinde oyuncu gövdesinin sığdığı yerlerin haritası (0,25 m) ve engelin adı
var ch: Node
var nok: Array = [Vector3(5.03, 0, -39.25), Vector3(4.0, 0, -40.0), Vector3(-20.54, 0, 5.11)]


func _ready() -> void:
	await get_tree().create_timer(2.0, true).timeout
	var pl: Node3D = ch.player
	var cs: CollisionShape3D = null
	for c in pl.get_children():
		if c is CollisionShape3D:
			cs = c
	var kap := cs.shape
	print("P3C govde ", kap, " ", cs.position, " ", kap.get("radius"), " ", kap.get("height"))
	var sp := (pl as Node3D).get_world_3d().direct_space_state
	for n: Vector3 in nok:
		print("P3C == nokta ", n)
		var adlar := {}
		for iz in range(12, -13, -1):
			var s := ""
			for ix in range(-12, 13):
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = kap
				var p := n + Vector3(ix * 0.25, 0.06, iz * 0.25)
				q.transform = Transform3D(Basis(), p + cs.position)
				q.exclude = [pl.get_rid()]
				q.collision_mask = pl.collision_mask
				var r := sp.intersect_shape(q, 8)
				if ix == 0 and iz == 0:
					s += "O" if r.is_empty() else "X"
				elif r.is_empty():
					s += "."
				else:
					var c: Node = r[0]["collider"]
					var a := "%s#%d" % [ch.get_path_to(c), int(r[0]["shape"])]
					if not adlar.has(a):
						adlar[a] = [String.chr(97 + adlar.size() % 26), _ne(c, int(r[0]["shape"]))]
					s += adlar[a][0]
			print("P3C z%+.2f %s" % [n.z + iz * 0.25, s])
		for a: String in adlar:
			print("P3C   ", adlar[a][0], " ", a, " ", adlar[a][1])
	print("P3C bitti")
	get_tree().quit()


func _ne(c: Node, i: int) -> String:
	if not c is CollisionObject3D:
		return str(c)
	var o := (c as CollisionObject3D).shape_owner_get_owner((c as CollisionObject3D).shape_find_owner(i)) as CollisionShape3D
	var t := ""
	if o:
		t = "%s %s y=%.2f" % [o.shape, o.global_position, o.global_position.y]
		if o.shape is BoxShape3D:
			t += " kutu %s" % (o.shape as BoxShape3D).size
		elif o.shape is CylinderShape3D:
			t += " sil r=%.2f h=%.2f" % [(o.shape as CylinderShape3D).radius, (o.shape as CylinderShape3D).height]
		elif o.shape is ConvexPolygonShape3D:
			var ab := AABB((o.shape as ConvexPolygonShape3D).points[0], Vector3.ZERO)
			for v in (o.shape as ConvexPolygonShape3D).points:
				ab = ab.expand(v)
			t += " dis %s" % ab
	var p := c.get_parent()
	return "%s ust=%s(%s) meta=%s" % [t, p.name, p.get_class(), c.get_meta_list()]
