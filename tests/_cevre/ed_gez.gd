extends Node
## Yeni şehirde (v2) öğe gezisi: kapak_aday'ın --kod'u ile başlar; istenen öğelerin önüne gidip kare çeker.
##   --kod='load("res://tests/_cevre/ed_gez.gd").kos(ch, "bag,bostan,manastir,ordu:agil_otag")' --kodbekle=690
var ch: Node
var liste: PackedStringArray


static func kos(b: Node, l: String) -> void:
	var n = load("res://tests/_cevre/ed_gez.gd").new()
	n.ch = b
	n.liste = l.split(",")
	b.get_tree().root.add_child(n)


func _bul(kok: Node, f: Callable) -> Node:
	var y: Array = [kok]
	while not y.is_empty():
		var n: Node = y.pop_back()
		if f.call(n):
			return n
		y.append_array(n.get_children())
	return null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var kp := get_tree().current_scene
	var pl: Node3D = ch.get("player")
	var cam := Camera3D.new()
	cam.far = 3000.0
	if pl and pl.camera:
		cam.cull_mask = pl.camera.cull_mask
		cam.attributes = pl.camera.attributes
	get_tree().root.add_child(cam)
	kp._c = cam
	await get_tree().create_timer(3.0).timeout
	var s: Node3D = _bul(get_tree().root, func(n: Node) -> bool: return n is IstSehir)
	var md: Node3D = _bul(get_tree().root, func(n: Node) -> bool: return n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("mahalle_doku.gd"))
	print("GEZ sehir=%s doku=%s" % [s, md])
	if s == null:
		get_tree().quit()
		return
	var X := s.global_transform
	for ad: String in liste:
		var uz := 1.0
		if ad.contains("*"):                      # "mermerkule*2.5": 2,5 kat uzaktan
			uz = float(ad.get_slice("*", 1))
			ad = ad.get_slice("*", 0)
		var c := Vector3.INF
		var r := 10.0
		var yaw := 0.0
		var on := false
		if ad.begins_with("ordu:"):
			for it: Dictionary in IstOrdugah.plan():
				if c == Vector3.INF and String(it["id"]).begins_with(ad.substr(5)):
					c = Vector3((it["pos"] as Vector2).x, 0, (it["pos"] as Vector2).y)
					r = float(it["r"])
					yaw = float(it["yaw"])
					on = true
		elif ad.begins_with("dik"):               # sokak örtüsünün kaba arazi ağından en çok kaldırıldığı yer ("dik0", "dik1"…)
			if md != null:
				if _dik.is_empty():
					_dik_bul(md)
				var no := int(ad.substr(3))
				if no < _dik.size():
					c = _dik[no]
					r = 6.0
		elif ad.begins_with("oge:"):
			if md != null:
				for ck in md._cells:
					for o: Dictionary in md._cells[ck].get("oge", []):
						if String(o["tur"]) == ad.substr(4) and c == Vector3.INF:
							c = Vector3((o["c"] as Vector2).x, 0, (o["c"] as Vector2).y)
							yaw = float(o.get("yaw", 0.0))
							r = 22.0 if ad.contains("manastir") else 9.0
							on = true
		else:
			var en := -1.0
			for it: Dictionary in s.items:
				var id := String(it["id"])
				if id == ad or id.begins_with("doku_" + ad + "_"):
					var p: Vector3 = it["pos"]
					var rr := float(it["r"])
					var hh: Array = []
					for a in 8:
						hh.append(IstGeo.h(p.x + cos(a * TAU / 8) * rr * 0.7, p.z + sin(a * TAU / 8) * rr * 0.7))
					var eg: float = float(hh.max()) - float(hh.min())
					if eg > en and (id == ad or rr > 8.0):
						en = eg
						c = p
						r = rr
						yaw = float(it.get("yaw", 0.0))
						on = id == ad or id.contains("kilise") or id.contains("sapel")
			print("GEZ %s egim=%.2f" % [ad, en])
		if c == Vector3.INF:
			print("GEZ yok ", ad)
			continue
		c.y = IstGeo.h(c.x, c.z)
		# önce yakına: katman kurulsun
		var ilk := c + Vector3(0, 6, r + 6.0)
		_koy(cam, pl, X * ilk, X * c)
		await get_tree().create_timer(4.0).timeout
		var sec := ilk
		var puan := -1e9
		var sp := cam.get_world_3d().direct_space_state
		for a in 12:
			var ac := yaw + a * TAU / 12.0
			var d := (r * 0.95 + 5.0) * uz
			var q := c + Vector3(sin(ac), 0, cos(ac)) * d
			if IstGeo.su(q.x, q.z):
				continue
			q.y = IstGeo.h(q.x, q.z) + 1.75
			var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(X * q, X * (c + Vector3(0, 2.2, 0))))
			var pu := 0.0
			if hit.is_empty():
				pu = 10.0
			else:
				pu = minf((hit["position"] as Vector3).distance_to(X * q), d)
				if pu < 3.0:
					pu = -20.0
			pu += clampf(q.y - c.y, -3.0, 5.0) * 0.8
			if on:
				pu -= absf(wrapf(ac - yaw, -PI, PI)) * 6.0
			if pu > puan:
				puan = pu
				sec = q
		_koy(cam, pl, X * sec, X * (c + Vector3(0, 0.8, 0)))
		await get_tree().create_timer(2.0).timeout
		await kp._cek("v_" + ad.replace(":", "_") + ("" if uz == 1.0 else "_uzak"), X * sec, X * (c + Vector3(0, 0.8, 0)), 72.0, ch)
	print("GEZ bitti")
	get_tree().quit()


var _dik: Array = []

func _dik_bul(md: Node3D) -> void:
	var rn := RandomNumberGenerator.new()
	rn.seed = 9
	var ad: Array = []
	for n in 60000:
		var k: int = rn.randi() % int(md.sk.nx * md.sk.nz)
		if not md.sk.occ[k] in [1, 6]:
			continue
		var c: Vector2 = md.sk.cell_c(k % md.sk.nx, k / md.sk.nx)
		var v: Vector3 = md._kaldirma(c.x, c.y, md._zy(c.x, c.y))
		var y: float = (v.x + v.z) / v.y * 4.0
		if y > 0.5:
			ad.append([y, c])
	ad.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("GEZ dik aday=%d" % ad.size())
	for e: Array in ad:
		var c: Vector2 = e[1]
		if _dik.all(func(q: Vector3) -> bool: return Vector2(q.x, q.z).distance_to(c) > 150.0):
			print("GEZ dik%d kalkma=%.2f %s" % [_dik.size(), e[0], c])
			_dik.append(Vector3(c.x, 0, c.y))
		if _dik.size() >= 4:
			return


func _koy(cam: Camera3D, pl: Node3D, a: Vector3, b: Vector3) -> void:
	cam.global_position = a
	cam.look_at(b)
	cam.current = true
	if pl:
		pl.frozen = true
		pl.global_position = a - Vector3(0, 1.6, 0)
