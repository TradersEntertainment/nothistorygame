extends Node
## Semt çevresindeki çarpışma kutuları (salt okur): her merkezde yakın kademe kurulur, 60 m içindeki şekillerin ayak izi yazılır.
##   -- kamera=kamera.json out=DOSYA [sec=a,b] [r=60]
var a := {"kamera": "", "out": "", "sec": "", "r": "60"}


func _ready() -> void:
	for s: String in OS.get_cmdline_user_args():
		var kv := s.split("=", true, 1)
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	_kos.call_deferred()


func _kos() -> void:
	var K: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a.kamera))
	var kok := Node3D.new()
	get_tree().root.add_child(kok)
	var cam := Camera3D.new()
	kok.add_child(cam)
	cam.current = true
	IstDunya.butce_us = 250000
	IstSehir.on_pisirme = false
	var d := IstDunya.build(kok, false, Vector3(-900, 40, -900))
	d.izle = cam
	await get_tree().process_frame
	var J := {}
	for semt: String in K:
		if not K[semt] is Dictionary or not K[semt].has("merkez") or (a.sec != "" and not semt in a.sec.split(",")):
			continue
		var m: Array = K[semt]["merkez"]
		var w := IstGeo.w2(m[0], m[1])
		cam.global_position = Vector3(w.x, maxf(IstGeo.h(w.x, w.y), 0.0) + 2.0, w.y)
		for i in 3:
			await get_tree().process_frame
		var s: Node = IstSehir.active
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 20000:
			s._last_cam = Vector3.INF
			for k in 300:
				s._process(0.0)
				if s._queue.is_empty():
					break
			await get_tree().process_frame
			if s._queue.is_empty() and int(d.olcum()["isler"]) == 0:
				break
		var L: Array = []
		for c: CollisionShape3D in kok.find_children("*", "CollisionShape3D", true, false):
			if c.shape == null or c.disabled:
				continue
			var g := c.global_transform
			if Vector2(g.origin.x - w.x, g.origin.z - w.y).length() > float(a.r) + 25.0:
				continue
			var h := Vector3.ZERO
			if c.shape is BoxShape3D:
				h = c.shape.size * 0.5
			elif c.shape is CylinderShape3D:
				h = Vector3(c.shape.radius, c.shape.height * 0.5, c.shape.radius)
			else:
				var b: AABB = c.shape.get_debug_mesh().get_aabb()
				if b.size.x > 40.0 or b.size.z > 40.0:
					continue
				g = g * Transform3D(Basis.IDENTITY, b.get_center())
				h = b.size * 0.5
			var ey := absf(g.basis.x.y) * h.x + absf(g.basis.y.y) * h.y + absf(g.basis.z.y) * h.z
			var P: Array = []
			for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var v := g * Vector3(q.x * h.x, 0, q.y * h.z)
				P.append([snappedf(v.x, 0.01), snappedf(v.z, 0.01)])
			L.append({"p": P, "y": [snappedf(g.origin.y - ey, 0.01), snappedf(g.origin.y + ey, 0.01)], "ad": String(kok.get_path_to(c)).right(70)})
		J[semt] = L
		print("CARPDOK %s kutu=%d ms=%d" % [semt, L.size(), Time.get_ticks_msec() - t0])
	var f := FileAccess.open(a.out, FileAccess.WRITE)
	f.store_string(JSON.stringify(J))
	f.close()
	get_tree().quit(0)
