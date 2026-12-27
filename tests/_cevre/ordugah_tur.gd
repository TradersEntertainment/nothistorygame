extends Node
## Ordugâh ve savaş şeridi: birkaç bölümü tek açılışta gezip kare çeker (kapak.sh --kod ile; kuyruk dolu, bölüm başına açılış yok).
## kapak.sh <ilk> --bekle=N --kodbekle=1500 --kod='var t = load("res://tests/_cevre/ordugah_tur.gd").new()|ch.get_tree().root.add_child(t)|t.basla(ch, "22o,17o")'

const CIK := "C:/oyun/kare/kapak"
var ch: Node
var kam: Camera3D
var bol := ""
var aday: Node


func _nee(ad: String, px: Vector2) -> void:
	if aday:
		aday._c = kam
		aday._ne(ad, px)


func basla(ilk: Node, liste: String) -> void:
	ch = ilk
	kam = Camera3D.new()
	kam.far = 3000.0
	aday = get_tree().root.find_child("KapakAday", true, false)
	if aday == null:
		for n in get_tree().root.get_children():
			if n.has_method("_ne"):
				aday = n
	get_tree().root.add_child(kam)
	var l := liste.split(",")
	for i in l.size():
		bol = l[i]
		if i > 0:
			ch.queue_free()
			await _bekle(1.5)
			Engine.time_scale = 1.0
			ch = (load("res://scenes/chapter%s.tscn" % bol.trim_suffix("x")) as PackedScene).instantiate()
			get_tree().root.add_child(ch)
			ilk = ch
			await _bekle({"31o": 32.0, "15": 7.0}.get(bol, 11.0))
		print("TUR ", bol, " ", Time.get_ticks_msec())
		await call("_b" + bol)
	print("TUR bitti")
	get_tree().quit()


func _bekle(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func _cek(ad: String, c: Vector3, b: Vector3, fov := 60.0, kok: Node3D = null) -> void:
	if kok != null:
		c = kok.global_transform * c
		b = kok.global_transform * b
	var pl = ch.get("player")
	if pl != null and is_instance_valid(pl):
		pl.frozen = true
		pl.velocity = Vector3.ZERO
		pl.collision_layer = 0
		pl.collision_mask = 0
		pl.visible = false
		pl.process_mode = Node.PROCESS_MODE_DISABLED      # bölümün kendi akışı oyuncuyu çözünce boşluğa düşüp duruyordu
		pl.global_position = c - Vector3(0, 1.6, 0)
		if pl.camera:
			kam.cull_mask = pl.camera.cull_mask
			kam.attributes = pl.camera.attributes
	kam.global_position = c
	kam.look_at(b)
	kam.fov = fov
	kam.current = true
	for e in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(e as CanvasLayer).visible = false
	await _bekle(1.3)
	kam.current = true
	print("TUR cekiyor ", bol, " ", ad)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(CIK.path_join("%s_%s.jpg" % [bol, ad]), 0.94)
	print("KAPAK %s %s" % [bol, ad])


func _isin(a: Vector3, b: Vector3, kok: Node3D = null) -> String:
	if kok != null:
		a = kok.global_transform * a
		b = kok.global_transform * b
	var r := kam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(a, b, 1))
	return "bos" if r.is_empty() else "%s %s" % [(r["position"] as Vector3).snapped(Vector3.ONE * 0.01), (r["collider"] as Node).get_path()]


func _ufuk() -> HornWorld:
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n is HornWorld:
			return n
	return null


func _filo_kare() -> void:
	var h := _ufuk()
	if h == null:
		print("TUR HornWorld yok")
		return
	for k: Array in [["tfilo1", -948.0, -905.0, -912.0, -880.0], ["tfilo2", -880.0, -940.0, -915.0, -915.0]]:
		var y := maxf(HornWorld.north_surf(k[1], k[2]), World1453.SEA_Y) + 1.8
		await _cek(k[0], Vector3(k[1], y, k[2]), Vector3(k[3], 0.0, k[4]), 60.0, h)


func _b22x() -> void:
	var t: Node3D = ch.tower
	if t == null:
		print("TUR 22 kule yok")
		return
	await _cek("tarka", Vector3(4.6, 1.7, 8.5), Vector3(0, 6.5, 0), 66.0, t)
	await _cek("ton", Vector3(6.5, 2.0, -10), Vector3(0, 7.5, -2.6), 66.0, t)
	await _cek("tkopru", Vector3(-7.5, 13.5, -8), Vector3(0, 12.0, -3), 60.0, t)
	await _cek("tyan", Vector3(-9.0, 1.7, 2.0), Vector3(0, 6.0, 0), 66.0, t)


func _b30x() -> void:
	await _cek("tkara", Vector3(-34, 3.4, 58), Vector3(-46, 0.8, 84), 60.0)
	for px: Vector2 in [Vector2(1200, 612), Vector2(1280, 630), Vector2(1330, 640)]:
		_nee("tkara", px)


func _b17ox() -> void:
	await _cek("tfilo", Vector3(8, 1.7, -1.5), Vector3(34, 0.6, 11), 58.0)
	for px: Vector2 in [Vector2(960, 300), Vector2(960, 650), Vector2(960, 740)]:
		_nee("tfilo", px)


func _b30() -> void:
	await _cek("tkara", Vector3(-34, 3.4, 58), Vector3(-46, 0.8, 84), 60.0)
	for px: Vector2 in [Vector2(1200, 612), Vector2(1280, 630), Vector2(1330, 640)]:
		_nee("tkara", px)
	var ord: NightArmy = null
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if n is NightArmy:
			ord = n
	if ord:
		var m := ord._mehter_yeri()
		await _cek("tmehter", m + Vector3(6.5, 2.2, -7.0), m + Vector3(0, 1.0, 0), 58.0, ord)
		await _cek("tkara2", m + Vector3(-10, 14.0, -24.0), m + Vector3(-34, 0.0, 6.0), 62.0, ord)


func _b22o() -> void:
	var t: Node3D = ch.tower
	await _cek("tarka", Vector3(4.6, 1.7, 8), Vector3(0, 5.5, 0), 62.0, t)
	await _cek("ton", Vector3(5, 1.7, -9), Vector3(0, 8.5, -2.6), 64.0, t)
	await _cek("tkopru", Vector3(-6.5, 13.5, -8), Vector3(0, 14.5, -3), 58.0, t)
	await _cek("tdolgu", Vector3(7, 1.7, -3), Vector3(0, -1.5, -10), 64.0, t)


func _b17o() -> void:
	await _cek("tfilo", Vector3(8, 1.7, -1.5), Vector3(34, 0.6, 11), 58.0)
	await _cek("tiskele", Vector3(14.5, 1.7, -1.2), Vector3(18.5, 0.8, 7), 62.0)
	await _cek("tyakin", Vector3(33, 1.7, 0.2), Vector3(38.5, 0.4, 11), 60.0)
	var h := _ufuk()
	if h:
		await _cek("tsaray", Vector3(-690, 9, -75), Vector3(-640, 9, -21), 55.0, h)


func _b18() -> void:
	await _cek("tkiyi", Vector3(-70, 2.2, -9), Vector3(-120, 0, 0))
	await _cek("tkad", Vector3(66, 2.2, -6), Vector3(104, 0.6, 12), 56.0)
	await _cek("tfici", Vector3(66, 1.9, -20), Vector3(100, 0.6, -24))
	await _filo_kare()


func _b31o() -> void:
	var c: Node3D = ch.city
	if c == null:
		print("TUR 31o cadde henuz kurulmadi")
		return
	await _cek("tson", Vector3(0, 1.65, -76), Vector3(0, 1.0, -100), 60.0, c)
	print("TUR 31o sokak ucu isin: ", _isin(Vector3(0, 1.2, -80), Vector3(0, 1.2, -92.5), c))
	var g: Callable = c._zemin
	var p := func(x: float, z: float) -> Vector3: return Vector3(x, float(g.call(x, z)) + 1.65, z)
	await _cek("tbostan", p.call(0.4, -97.0), Vector3(-9, float(g.call(-9, -109)) + 0.8, -109), 62.0, c)
	await _bekle(2.0)
	for q: Vector2 in [Vector2(0, -96), Vector2(0, -105), Vector2(-3, -118), Vector2(6, -132), Vector2(13, -40), Vector2(-13, -20)]:
		var y: float = g.call(q.x, q.y)
		print("TUR 31o zemin %s hesap=%.2f isin=%s" % [q, y, _isin(Vector3(q.x, y + 2.0, q.y), Vector3(q.x, y - 3.0, q.y), c)])
	await _cek("tkilise", p.call(-3.0, -116.0), Vector3(-12.5, float(g.call(-12, -130)) + 3.0, -130), 62.0, c)
	await _cek("tarka", Vector3(16.5, 1.75, -30), Vector3(10.5, 3.0, -38), 64.0, c)
	await _cek("tarkasol", Vector3(-16.0, 1.75, -22), Vector3(-10.5, 3.0, -12), 64.0, c)
	await _cek("trevak", Vector3(-1.6, 1.65, -58.0), Vector3(3.6, 3.0, -64.5), 60.0, c)


func _b15() -> void:
	ch._scene_monday()
	await _bekle(7.5)
	await _cek("tyol", Vector3(1.5, 1.7, 6.0), Vector3(-22, 1.0, 0.5), 58.0)
	await _cek("tyol2", Vector3(8.0, 1.7, -0.5), Vector3(24, 1.0, 3.5), 58.0)


func _b34o() -> void:
	var u := get_tree().root.find_child("UcSerefeli", true, false) as Node3D
	if u == null:
		print("TUR UcSerefeli yok")
		return
	await _cek("tserefeli", Vector3(-55, 26, 95), Vector3(0, 13, 0), 50.0, u)
	await _cek("tserefeli2", Vector3(70, 20, -60), Vector3(0, 13, -13), 50.0, u)


func _b2() -> void:
	var s: Node3D = ch.level
	var e: Vector3 = s.end_point()
	await _cek("tkiyi", Vector3(e.x + 30, s.ground_h(e.x + 30, e.z + 7) + 1.7, e.z + 7), Vector3(e.x + 62, s.water_y, e.z - 1), 62.0, s)
	await _cek("tkiyi2", Vector3(e.x - 24, s.ground_h(e.x - 24, e.z + 8) + 1.7, e.z + 8), Vector3(e.x - 58, s.water_y, e.z), 62.0, s)
	await _filo_kare()


func _b27() -> void:
	await _cek("tsandik", Galata.GANGWAY + Vector3(0.4, 1.7, 3.4), Galata.GANGWAY + Vector3(3.2, 0.5, -0.7), 56.0)
	await _cek("tsandik2", Galata.GANGWAY + Vector3(5.6, 1.6, 1.6), Galata.GANGWAY + Vector3(3.0, 0.5, -0.7), 56.0)


func _b38o() -> void:
	await _cek("tsur", Vector3(30, 1.7, -6), Vector3(60, 5, 1), 62.0)
	await _filo_kare()
