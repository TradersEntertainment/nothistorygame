extends Node
## Savaş ekibi: "arada askerler silikleşip yok oluyor saliselik". Her karede kameranın önündeki kişileri (Person/Soldier ve
## kalabalık çoğul ağları) sayar; bir kişi gözün önünde kaybolur (yerinde 1,6 m içinde başka kimse yok) ya da yoktan belirirse
## yazar. kapak.sh --kod='load("res://tests/_cevre/savas_kirp.gd").new().bas(ch, pl, {"sure": 40.0})'
var _pl: Player
var _on := {}          # hücre -> Array[Vector3] (önceki kare)
var _on_l: Array = []  # [p, ad]
var _mm: Array = []
var _say := {}
var _ornek := {}
var _kare := 0
var _don := 0.0

func bas(ch: Node, pl: Player, o: Dictionary) -> void:
	_pl = pl
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 5000
	if o.has("yer"):
		pl.global_position = o["yer"]
	await get_tree().create_timer(1.0).timeout
	var t := 0.0
	var bak: float = pl.rotation.y
	var tara := 0.0
	RenderingServer.frame_pre_draw.connect(_kukla_bak)
	while t < float(o.get("sure", 40.0)):
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		tara -= dt
		if tara <= 0.0:
			tara = 1.0
			_mm.clear()
			for n in ch.find_children("*", "MultiMeshInstance3D", true, false):
				var mi := n as MultiMeshInstance3D
				if mi.multimesh and mi.multimesh.mesh and mi.multimesh.transform_format == MultiMesh.TRANSFORM_3D:
					var h := mi.multimesh.mesh.get_aabb().size.y
					if h > 1.2 and h < 3.2 and mi.material_override != null and (mi.material_override == Crowd.material() or mi.material_override == Crowd.mat_for(mi.multimesh.mesh)):
						_mm.append(mi)
		if ch.get("hud") != null and ch.get("hud").is_faded():      # kararmış ekranda yer değiştirenler sayılmaz
			_kare = 1
			continue
		if bool(o.get("don", false)):
			pl.rotation.y = bak + sin(t * 0.5) * 0.8
		_olc(t)
	RenderingServer.frame_pre_draw.disconnect(_kukla_bak)
	rapor()
	print("KAPAK kirp")
	get_tree().quit()


func rapor() -> void:
	print("KIRP toplam kare=%d mm=%d" % [_kare, _mm.size()])
	for k in _say:
		print("KIRP %s x%d ör: %s" % [k, _say[k], _ornek[k]])


func _hucre(p: Vector3) -> Vector2i:
	return Vector2i(floori(p.x / 2.0), floori(p.z / 2.0))


func _var(d: Dictionary, p: Vector3, r: float) -> bool:
	var h := _hucre(p)
	for x in [-1, 0, 1]:
		for z in [-1, 0, 1]:
			for q: Vector3 in d.get(h + Vector2i(x, z), []):
				if Vector2(q.x - p.x, q.z - p.z).length() < r and absf(q.y - p.y) < 2.5:
					return true
	return false


func _olc(t: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var c := cam.global_position
	var l: Array = []
	var d := {}
	for g in ["Person", "Soldier"]:
		pass
	for n in get_tree().root.find_children("*", "Node3D", true, false) if _kare % 15 == 0 or _kisiler.is_empty() else _kisiler:
		if not is_instance_valid(n) or not (n is Person or n is Soldier):
			continue
		var k := n as Node3D
		if not k.is_inside_tree() or not k.is_visible_in_tree():
			continue
		var p := k.global_position
		if p.distance_to(c) > 60.0 or k.global_basis.get_scale().y < 0.5:
			continue
		_bildir(k)
		var gd := k.find_child("GDeri", false, false)
		if gd != null and gd.get("model") != null and not ((gd.get("model") as Node3D).is_visible_in_tree()):
			continue
		l.append([p, "kisi:" + str(k.get_parent().name).left(18) + "(" + ((k.get_parent().get_script() as Script).resource_path.get_file() if k.get_parent().get_script() else "-") + ")/" + str((k.get_script() as Script).resource_path).get_file() + str(k.get_meta("gderi_tip", ""))])
	if _kare % 15 == 0 or _kisiler.is_empty():
		_kisiler = get_tree().root.find_children("*", "Node3D", true, false).filter(func(n): return n is Person or n is Soldier)
	for mi: MultiMeshInstance3D in _mm:
		if not is_instance_valid(mi) or not mi.is_visible_in_tree() or not Crowd.yakin_cizilir(mi, c):
			continue
		if mi.visibility_range_begin > 0.0:
			continue
		var mm := mi.multimesh
		var nn := mm.instance_count if mm.visible_instance_count < 0 else mm.visible_instance_count
		var x := mi.global_transform
		if (x * mm.get_aabb()).grow(60.0).has_point(c) == false:
			continue
		for i in nn:
			var it := mm.get_instance_transform(i)
			if it.basis.y.length() < 0.5:
				continue
			var p2 := x * it.origin
			if p2.distance_to(c) < 60.0 and p2.y > -60.0:
				l.append([p2, "ag:" + str(mi.get_parent().name).left(18) + "/" + str(mi.name).left(18)])
	for e: Array in l:
		var h := _hucre(e[0])
		if not d.has(h):
			d[h] = []
		(d[h] as Array).append(e[0])
	_kare += 1
	if _kare > 3:
		for e: Array in _on_l:
			if _gorunur(cam, e[0]) and not _var(d, e[0], 1.6):
				_yaz("KAYIP " + e[1], e[0], c, t)
		for e: Array in l:
			if _gorunur(cam, e[0]) and not _var(_on, e[0], 1.6):
				_yaz("BELIR " + e[1], e[0], c, t)
	_on = d
	_on_l = l


var _kisiler: Array = []


func _gorunur(cam: Camera3D, p: Vector3) -> bool:
	return cam.is_position_in_frustum(p + Vector3(0, 1.0, 0))


func _yaz(k: String, p: Vector3, c: Vector3, t: float) -> void:
	_say[k] = int(_say.get(k, 0)) + 1
	if not _ornek.has(k):
		_ornek[k] = "t=%.2f yer=%s uzak=%.1f" % [t, p, p.distance_to(c)]
	elif int(_say[k]) <= 4:
		_ornek[k] += " | t=%.2f yer=%s uzak=%.1f" % [t, p, p.distance_to(c)]


## Çizilecek karede hâlâ eski kuklasıyla duran (modeli bir kare sonra kurulacak) kişi: gözün önünde bir karelik başka adam
var _kukla_g := {}

func _kukla_bak() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _kare < 2:
		return
	for g in load("res://scripts/npc/g_deri.gd")._kayit:
		if not is_instance_valid(g) or g._hazir or g.is_queued_for_deletion() or not is_instance_valid(g.kisi):
			continue
		var k := g.kisi as Node3D
		if k == null or not k.is_visible_in_tree() or not g.can_process() or _kukla_g.has(k.get_instance_id()):
			continue
		var p := k.global_position
		if p.distance_to(cam.global_position) < 80.0 and _gorunur(cam, p):
			_kukla_g[k.get_instance_id()] = true
			_yaz("KUKLA " + str(k.get_parent().name).left(18), p, cam.global_position, 0.0)


## Örtme elemesi (occlusion culling) kişiyi bir an saklıyor mu: motorun kendi görünürlük bildirimi (aynı eleme) çıkıp 1 sn
## içinde geri gelirse ve kişi hep kadrajdaysa kırpmadır
var _bildirim := {}

func _bildir(k: Node3D) -> void:
	if _bildirim.has(k.get_instance_id()):
		return
	var v := VisibleOnScreenNotifier3D.new()
	v.aabb = AABB(Vector3(-0.45, 0.0, -0.45), Vector3(0.9, 1.8, 0.9))
	k.add_child(v)
	_bildirim[k.get_instance_id()] = v
	v.screen_exited.connect(func() -> void:
		v.set_meta("cikti", Time.get_ticks_msec())
		var cam := get_viewport().get_camera_3d()
		v.set_meta("kadraj", cam != null and _tam(cam, k.global_position)))
	v.screen_entered.connect(func() -> void:
		var dt := Time.get_ticks_msec() - int(v.get_meta("cikti", -99999))
		var cam := get_viewport().get_camera_3d()
		if dt < 1000 and bool(v.get_meta("kadraj", false)) and cam != null and _tam(cam, k.global_position):
			_yaz("ORTME %s" % str(k.get_parent().name).left(18), k.global_position, cam.global_position, dt * 0.001))


func _tam(cam: Camera3D, p: Vector3) -> bool:
	return cam.is_position_in_frustum(p + Vector3(0, 0.1, 0)) and cam.is_position_in_frustum(p + Vector3(0, 1.7, 0))
