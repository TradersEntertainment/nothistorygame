extends Node
## SEMTYUZ <bölge>: görünen yüz − çarpışma yüzü (dışarı +), 0,5 m ızgara. Sınırlar: duvar −6…+1 cm, basılan yüz −3…+1 cm. Ekransız koşar.
##   -- bolge=horn_chain|galata bolum=19|4b|10g --semt=hepsi [dok=DOSYA]
const GOR := 1 << 21
const Bayrak := preload("res://scripts/world/ist/semt/semt_bayrak.gd")
var a := {"bolge": "horn_chain", "bolum": "19", "dok": ""}
var uzay: PhysicsDirectSpaceState3D
var kotu := 0
var kok: Node3D

func _ready() -> void:
	for s: String in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.autotest = false
	# ekransız çizicide MultiMesh yerleri okunmaz: dizici, yalnız bu sınamanın belleğinde, yerleri düğüme de yazar
	var kur := load("res://scripts/world/ist/semt/semt_kur.gd") as GDScript
	var k := kur.source_code
	var iz := "	mi.set_meta(\"semt\", l[0][0][\"semt\"])\n"
	assert(k.contains(iz))
	kur.source_code = k.replace(iz, iz + "	mi.set_meta(\"yer\", l.map(func(q: Array) -> Transform3D: return q[1]))\n	mi.set_meta(\"kad\", k)\n	mi.set_meta(\"parca\", parca)\n")
	print("SEMTYUZ dizici reload=", kur.reload(true))
	_kos.call_deferred()

func _kos() -> void:
	if a.bolum == "4b":
		GameState.chapter_outcomes[2] = "2.3"
	var ch := (load("res://scenes/chapter%s.tscn" % ("4" if a.bolum == "4b" else a.bolum)) as PackedScene).instantiate() as Node3D
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	for i in 40:
		await get_tree().physics_frame
	var n := 0
	var ucg := 0
	for mi in ch.find_children("*", "MultiMeshInstance3D", true, false):
		if not mi.has_meta("yer") or mi.layers == 0 or int(mi.get_meta("kad")) != 0:
			continue
		var g: Transform3D = (mi.get_parent() as Node3D).global_transform
		var m: Mesh = mi.multimesh.mesh
		if String(mi.get_meta("parca")).begins_with("kiyi_karaka") or String(mi.get_meta("parca")).begins_with("servi"):
			continue
		var sh := m.create_trimesh_shape()
		for xf: Transform3D in mi.get_meta("yer"):
			var t: Transform3D = g * xf
			if (kokte(ch).affine_inverse() * t.origin).length() > 160.0:
				continue
			var b := StaticBody3D.new()
			b.collision_layer = GOR
			b.collision_mask = 0
			b.set_meta("parca", mi.get_meta("parca"))
			var c := CollisionShape3D.new()
			var yuz := sh.get_faces()
			for i in yuz.size():
				yuz[i] = t * yuz[i]                      # ölçekli gövde olmasın
			var s := ConcavePolygonShape3D.new()
			s.set_faces(yuz)
			c.shape = s
			b.add_child(c)
			ch.add_child(b)
			b.global_transform = Transform3D.IDENTITY
			n += 1
			ucg += yuz.size() / 3
	for i in 6:
		await get_tree().physics_frame
	print("SEMTYUZ %s bolum=%s parca=%d ucgen=%d" % [a.bolge, a.bolum, n, ucg])
	uzay = ch.get_world_3d().direct_space_state
	var T := kokte(ch)
	if a.bolge == "horn_chain":
		_yuzey("rihtim", T, _izgara(-4.8, 19.8, -3.0, -0.1), Vector3(0, 2.4, 0), Vector3.DOWN, 2.2, -0.03, 0.01)
		var L: Array = []
		for ix in range(-9, 40):
			for iy in range(1, 5):
				L.append(Vector3(ix * 0.5 + 0.07, 0.7 + iy * 0.5, -1.0))
		_yuzey("sur_yuz", T, L, Vector3.ZERO, Vector3(0, 0, -1), 5.0, -0.06, 0.01)
	else:
		_yuzey("rihtim_sokak", T, _izgara(-41.0, 41.0, -13.0, 1.0), Vector3(0, 0.6, 0), Vector3.DOWN, 1.0, -0.03, 0.01)
		_yuzey("ara_sokak", T, _izgara(4.6, 11.4, -46.0, -14.0), Vector3(0, 0.6, 0), Vector3.DOWN, 1.0, -0.03, 0.01)
		_yuzey("meydan", T, _izgara(-6.5, 22.5, -71.0, -50.0), Vector3(0, 0.6, 0), Vector3.DOWN, 1.0, -0.03, 0.01)
		var L: Array = []
		for ix in range(-83, 84):
			for iy in range(1, 6):
				L.append(Vector3(ix * 0.5 + 0.07, iy * 0.5, -11.8))
		_yuzey("on_sira", T, L, Vector3.ZERO, Vector3(0, 0, -1), 5.0, -0.06, 0.15)
		for sg: float in [-1.0, 1.0]:
			L = []
			for iz in range(-52, 2):
				for iy in range(1, 6):
					L.append(Vector3(sg * 40.0, iy * 0.5, iz * 0.5 + 0.07))
			_yuzey("uc_sur_%s" % ("dogu" if sg > 0 else "bati"), T, L, Vector3.ZERO, Vector3(sg, 0, 0), 6.5, -0.06, 0.01)
			L = []
			for iz in range(-94, -58):
				for iy in range(1, 6):
					L.append(Vector3(8.0, iy * 0.5, iz * 0.5 + 0.07))
			_yuzey("ara_sokak_%s" % ("dogu" if sg > 0 else "bati"), T, L, Vector3.ZERO, Vector3(sg, 0, 0), 8.0, -0.06, 0.15)
		L = []
		for k in 72:
			for iy in range(1, 6):
				L.append([Vector3(8, iy * 0.5, -58) + Vector3(sin(TAU * k / 72.0), 0, cos(TAU * k / 72.0)) * 7.0, -Vector3(sin(TAU * k / 72.0), 0, cos(TAU * k / 72.0))])
		_yuzey("kule", T, L, Vector3.ZERO, Vector3.ZERO, 4.0, -0.06, 0.20)
	print("SEMTYUZ OZET %s %s kotu=%d" % [a.bolge, "PASS" if kotu == 0 else "FAIL", kotu])
	get_tree().quit(0)

func kokte(ch: Node) -> Transform3D:
	if kok == null:
		for c in ch.find_children("*", "Node3D", true, false):
			if (a.bolge == "horn_chain" and c is SeaWalls) or (a.bolge == "galata" and c is Galata):
				kok = c
				break
	return kok.global_transform

func _izgara(x0: float, x1: float, z0: float, z1: float) -> Array:
	var L: Array = []
	var x := x0
	while x <= x1:
		var z := z0
		while z <= z1:
			L.append(Vector3(x, 0, z))
			z += 0.5
		x += 0.5
	return L

func _isin(p: Vector3, y: Vector3, l: float, kat: int) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(p, p + y * l, kat)
	q.hit_from_inside = false
	q.hit_back_faces = false
	return uzay.intersect_ray(q)

func _yuzey(ad: String, T: Transform3D, L: Array, kay: Vector3, yon: Vector3, l: float, alt: float, ust: float) -> void:
	var say := {"n": 0, "icinde": 0, "disari": 0, "geride": 0, "bos": 0}
	var enD := 0.0
	var enG := 0.0
	var kim := {}
	for q in L:
		var p: Vector3 = T * ((q[0] if q is Array else q) + kay)
		var y: Vector3 = (T.basis * (q[1] if q is Array else yon)).normalized()
		var c := _isin(p, y, l, 1)
		if c.is_empty():
			continue
		say["n"] += 1
		var g := _isin(p, y, l + 1.0, GOR)
		if g.is_empty():
			say["bos"] += 1
			continue
		var f: float = (c["position"] - p).dot(y) - (g["position"] - p).dot(y)      # + : görünen yüz çarpışanın önünde
		if f > ust:
			say["disari"] += 1
			enD = maxf(enD, f)
		elif f < alt:
			say["geride"] += 1
			enG = minf(enG, f)
		else:
			say["icinde"] += 1
			continue
		var pc := String((g["collider"] as Node).get_meta("parca", "?")) + ("+" if f > 0 else "-")
		var e: Array = kim.get(pc, [0, 0.0, Vector3.ZERO])
		if absf(f) > absf(e[1]):
			e[1] = f
			e[2] = (T.affine_inverse() * p).snapped(Vector3.ONE * 0.1)
		e[0] += 1
		if absf(f) > 0.3 and a.dok != "":
			print("  ORNEK %s %s f=%.2f gor=%.2v carp=%.2v %s" % [ad, pc, f, T.affine_inverse() * g["position"], T.affine_inverse() * c["position"], (c["collider"] as Node).get_path()])
		kim[pc] = e
	kotu += say["disari"] + say["bos"]
	print("SEMTYUZ %s n=%d icinde=%d%% disari=%d (en cok %.0f cm) geride=%d (en cok %.0f cm) bosluk=%d %s" % [ad, say["n"], 100 * say["icinde"] / maxi(1, say["n"]), say["disari"], enD * 100, say["geride"], enG * 100, say["bos"], kim])
