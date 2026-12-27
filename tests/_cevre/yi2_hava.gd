extends Node
## Geçici (yeni İstanbul 2): yeni şehrin her öğesi başsız kurulur; altı boş duran büyük parçalar yazılır
func _ready() -> void:
	await get_tree().process_frame
	IstSehir.v2 = true
	IstSehir.on_pisirme = false
	var s := IstSehir.new()
	add_child(s)
	s.set_process(false)
	IstSehir.active = s
	s._place_v2()
	s._hatlar_v2()
	var sy := 0
	print("HAVA oge=%d hat=%d" % [s.items.size(), s.hat_items.size()])
	for it: Dictionary in s.items + s.hat_items:
		var id := String(it["id"])
		s._build(it, 0)
		var n = it["have"][0]
		if n == null:
			print("HAVA yok ", id)
			continue
		_bak(id, n)
		it["have"][0] = null
		(n as Node).free()
		sy += 1
		if sy % 150 == 0 or id == "bozdogan" or id == "kara_suru_10":
			print("HAVA+ %d %s temel=%s en_ms=%.2f ms=%.1f" % [sy, id, s.stats.get("temel_n", 0), s.stats.get("temel_ms_max", 0.0), s.stats.get("temel_ms", 0.0)])
	print("HAVA bitti temel=%s en_ms=%.2f ms=%.1f" % [s.stats.get("temel_n", 0), s.stats.get("temel_ms_max", 0.0), s.stats.get("temel_ms", 0.0)])
	get_tree().quit()


func _bak(id: String, n: Node3D) -> void:
	var a: Array = []
	for c in n.find_children("*", "CollisionShape3D", true, false):
		var cs := c as CollisionShape3D
		var b := AABB()
		if cs.shape is BoxShape3D:
			b = AABB(-(cs.shape as BoxShape3D).size * 0.5, (cs.shape as BoxShape3D).size)
		elif cs.shape is CylinderShape3D:
			var q := cs.shape as CylinderShape3D
			b = AABB(Vector3(-q.radius, -q.height * 0.5, -q.radius), Vector3(q.radius * 2, q.height, q.radius * 2))
		else:
			continue
		a.append([cs.global_transform, b, cs.global_transform * b])
	var kotu: Array = []
	for i in a.size():
		var x: Transform3D = a[i][0]
		var b: AABB = a[i][1]
		if absf(x.basis.y.normalized().y) < 0.95 or b.size.x * b.size.z < 0.3:
			continue
		var en := 0.0
		var nok := Vector3.ZERO
		for u: float in [0.04, 0.5, 0.96]:
			for v: float in [0.04, 0.5, 0.96]:
				var p := x * (b.position + Vector3(b.size.x * u, 0, b.size.z * v))
				var g := p.y - IstGeo.h(p.x, p.z)
				if g <= en or g > 3.5:
					continue
				var alt := false
				for j in a.size():
					var t: AABB = a[j][2]
					if j != i and t.position.y < p.y - 0.03 and t.end.y > p.y - 0.35 and p.x > t.position.x - 0.05 and p.x < t.end.x + 0.05 and p.z > t.position.z - 0.05 and p.z < t.end.z + 0.05:
						alt = true
						break
				if not alt:
					en = g
					nok = p
		if en > 0.55 and b.size.y > 0.25:
			kotu.append([en * maxf(b.size.x, b.size.z), "  %.2f m boy=%.1fx%.1fx%.1f yer=%s dunya=%s" % [en, b.size.x, b.size.y, b.size.z, (n.global_transform.affine_inverse() * nok).snapped(Vector3.ONE * 0.1), nok.snapped(Vector3.ONE * 0.1)]])
	if kotu.is_empty():
		return
	kotu.sort_custom(func(p: Array, q: Array) -> bool: return p[0] > q[0])
	print("HAVA %s parca=%d/%d" % [id, kotu.size(), a.size()])
	for i in mini(4, kotu.size()):
		print("HAVA %s" % kotu[i][1])
