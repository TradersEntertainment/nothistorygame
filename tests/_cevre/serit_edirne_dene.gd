extends Node3D
## Başsız mantık denemesi: dronun ince/kalın engelden geçmemesi, engeli aşması, inişi; keçinin insanın ve taburenin
## içinden geçmemesi; dolgu ordugâhında çadırların iç içe girmemesi.
const Drone := preload("res://scripts/level/drone.gd")
var hata := 0


func _kutu(boy: Vector3, p: Vector3) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = boy
	cs.shape = s
	b.add_child(cs)
	b.position = p
	add_child(b)


func _bak(ad: String, ok: bool, ek := "") -> void:
	if not ok:
		hata += 1
	print("SERIT ", "tamam " if ok else "HATA ", ad, " ", ek)


func _dron(p: Vector3) -> Node3D:
	var d = Drone.new()
	d.ground_fn = func(_x: float, _z: float) -> float: return 0.0
	add_child(d)
	d.global_position = p
	d.powered = true
	return d


func _ready() -> void:
	_kutu(Vector3(400, 1, 400), Vector3(0, -0.5, 0))
	_kutu(Vector3(10, 30, 2), Vector3(0, 15, -10))
	_kutu(Vector3(10, 0.3, 10), Vector3(40, 5, 0))
	_kutu(Vector3(24, 6, 2), Vector3(0, 3, 30))
	for i in 3:
		await get_tree().physics_frame
	for hiz: float in [15.0, 8.0, 3.0, 1.0]:
		var d = _dron(Vector3(0, 2, -9.0 + minf(8.0, hiz * 1.0)))
		d.set_physics_process(false)
		for i in 240:
			d._move(Vector3(0, 0, -hiz / 60.0))
		_bak("duvar %.0f m/s" % hiz, d.global_position.z > -9.0, "z %.2f" % d.global_position.z)
		d.free()
	var t = _dron(Vector3(40, 2, 0))
	t.set_physics_process(false)
	for i in 240:
		t._move(Vector3(0, 5.5 / 60.0, 0))
	_bak("tavan", t.global_position.y < 4.9, "y %.2f" % t.global_position.y)
	for i in 400:
		t._move(Vector3(0, -5.5 / 60.0, 0))
	_bak("inis", absf(t.global_position.y - 0.1) < 0.06, "y %.2f" % t.global_position.y)
	t.free()
	var u = _dron(Vector3(0, 2, 20))
	u.fly_to(Vector3(0, 3, 44), 7.0)
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	for i in 60 * 24:
		await get_tree().physics_frame
		if u.auto_target == Vector3.INF:
			break
	_bak("duvari asti", u.global_position.distance_to(Vector3(0, 3, 44)) < 1.5, str(u.global_position))
	Engine.time_scale = 1.0
	u.free()

	# Keçi: oturan asker (5,5; 12), tabure (6,3; 12,2)
	var alan := Node3D.new()
	alan.position = Vector3.ZERO      # keçinin alanı dünya ekseninde
	add_child(alan)
	var as_ := Person.new({"coat": Color("7a5a3a"), "hat": "bork"})
	as_.position = Vector3(5.5, 0, 12.0)
	alan.add_child(as_)
	_kutu(Vector3(0.5, 0.45, 0.5), Vector3(6.3, 0.22, 12.2))
	var g := Goat.new()
	g.bounds = Rect2(-7, 8.5, 14, 6.5)
	g.position = Vector3(0, 0, 11)
	alan.add_child(g)
	g.set_process(false)
	var kov := Node3D.new()
	alan.add_child(kov)
	await get_tree().physics_frame
	for tur in 2:
		g.chase = kov if tur == 1 else null
		var en_az := 99.0
		var en_tab := 99.0
		var yol := 0.0
		for i in 60 * 240:
			var s0 := g.position
			if tur == 1:
				if i % 480 == 0:      # kovalayan başka yandan gelir
					kov.position = Vector3(randf_range(-7, 7), 0, randf_range(8.5, 15))
				elif kov.position.distance_to(g.position) > 1.0:
					kov.position = kov.position.move_toward(g.position, 1.9 / 60.0)
			g._process(1.0 / 60.0)
			yol += g.position.distance_to(s0)
			en_az = minf(en_az, Vector2(g.position.x - 5.5, g.position.z - 12.0).length())
			en_tab = minf(en_tab, maxf(absf(g.position.x - 6.3), absf(g.position.z - 12.2)))
		_bak("keci tur %d" % tur, en_az > 0.6 and en_tab > 0.3 and yol > 60.0, "asker %.2f tabure %.2f yol %.0f" % [en_az, en_tab, yol])

	# Dolgu ordugâhı
	var or_ := Node3D.new()
	or_.position = Vector3(1000, 0, 0)
	add_child(or_)
	Scenery.camp(or_, Vector3.ZERO, 30.0, 110.0, 90, [Rect2(-20, -20, 40, 40)], func(_x: float, _z: float) -> float: return 0.0)
	var l: Array = []
	for h: Array in (or_.get_meta("cadir_defteri", {}) as Dictionary).values():
		l.append_array(h)
	var ic := 0
	for i in l.size():
		for j in i:
			var a: Vector3 = l[i]
			var b: Vector3 = l[j]
			if Vector2(a.x - b.x, a.y - b.y).length() < a.z + b.z - 0.05:
				ic += 1
	_bak("cadirlar", ic == 0 and l.size() > 20, "%d cadir, %d ic ice" % [l.size(), ic])
	print("SERIT BITTI hata=", hata)
	get_tree().quit()
