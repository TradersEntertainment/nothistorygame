extends Node
## Kapak yönetmeni: bölümü açar, görünen kişilere göre aday kadrajlar bulur (yüz görünür, önü açık, arkada başkaları),
## 1920×1080 kaydeder.  --bolum=9 --out=… [--bekle=10] [--kod=…] [--kodbekle] [--adet=8] [--nokta="ad,cx,cy,cz,bx,by,bz,fov;…"]
var _c: Camera3D
var _pl: Player
var _b := ""
var _sor := ""
var _o := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var a := {}
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			a[s.substr(2, i - 2)] = s.substr(i + 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	seed(1453)
	_b = a.get("bolum", "9")
	_o = a.get("out", "C:/oyun/kare/kapak")
	if a.has("bayrak"):
		for s: String in (a["bayrak"] as String).split(","):
			GameState.flags[s.get_slice(":", 0)] = s.get_slice(":", 1)
	if a.has("sonuc"):
		for s: String in (a["sonuc"] as String).split(","):
			GameState.chapter_outcomes[int(s.get_slice(":", 0))] = s.get_slice(":", 1)
	if a.has("tur"):
		await _tur(a["tur"])
		get_tree().quit()
		return
	if not ResourceLoader.exists("res://scenes/chapter%s.tscn" % _b):
		print("KAPAK BOLUM YOK: %s" % _b)
		get_tree().quit(1)
		return
	var ch: Node = (load("res://scenes/chapter%s.tscn" % _b) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(float(a.get("bekle", "10"))).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pl = ch.get("player")
	if a.has("kod"):
		_kos(a["kod"], ch, _pl)
		await get_tree().create_timer(float(a.get("kodbekle", "1"))).timeout
	var bas := _pl.camera.global_transform if _pl and _pl.camera else Transform3D.IDENTITY
	_c = Camera3D.new()
	_c.far = 3000.0
	if _pl and _pl.camera:
		_c.cull_mask = _pl.camera.cull_mask
		_c.attributes = _pl.camera.attributes
	get_tree().root.add_child(_c)
	_sor = String(a.get("sor", ""))
	if a.has("nokta"):
		for s: String in (a["nokta"] as String).split(";"):
			var p := s.split(",")
			var kk: Node3D = (ch.get(a["kok"]) if ch.get(a["kok"]) is Node3D else get_tree().root.find_child(a["kok"], true, false)) if a.has("kok") else null      # --kok=yard: noktalar o düğümün yerelinde
			var kx := kk.global_transform if kk else Transform3D.IDENTITY
			await _cek(p[0], kx * Vector3(float(p[1]), float(p[2]), float(p[3])), kx * Vector3(float(p[4]), float(p[5]), float(p[6])), float(p[7]), ch)
		get_tree().quit()
		return
	await _cek("bas", bas.origin, bas.origin - bas.basis.z * 5.0, 62.0, ch)
	var ad := _adaylar()
	var sec: Array = []
	for k: Dictionary in ad:
		var yeni := true
		for q: Dictionary in sec:
			if (q.c as Vector3).distance_to(k.c) < 1.6 or q.kisi == k.kisi:
				yeni = false
		if yeni:
			sec.append(k)
		if sec.size() >= int(a.get("adet", "8")):
			break
	for i in sec.size():
		await _cek("a%d" % i, sec[i].c, sec[i].b, sec[i].fov, ch, sec[i])
	get_tree().quit()


## --tur=dosya.json: tek açılışta sırayla birkaç bölüm (kuyruk doluyken). Dosya: [{"ad": "8", "bolum": "8", "bekle": 9, "kod": "", "kodbekle": 3, "hazir": "city", "dur": true,
## "kok": "", "nokta": "ad,cx,cy,cz,bx,by,bz,fov;…"}]; kareler <ad>_<nokta>.jpg
func _tur(yol: String) -> void:
	await get_tree().process_frame      # kök düğüm _ready sırasında meşgul: ilk bölüm hiç eklenmiyor, karesi gri çıkıyordu
	for s: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(yol)):
		_b = String(s["ad"])
		var t0 := Time.get_ticks_msec()
		if not ResourceLoader.exists("res://scenes/chapter%s.tscn" % s["bolum"]):
			print("KAPAK BOLUM YOK: %s" % s["bolum"])
			continue
		var ch: Node = (load("res://scenes/chapter%s.tscn" % s["bolum"]) as PackedScene).instantiate()
		get_tree().root.add_child(ch)
		if s.has("hazir"):      # bu alan dolana dek (dünyası uzun kurulan bölümler), en çok 180 sn
			for k in 360:
				if ch.get(s["hazir"]) is Node and (ch.get(s["hazir"]) as Node).is_inside_tree():
					break
				await get_tree().create_timer(0.5).timeout
		await get_tree().create_timer(float(s.get("bekle", 8))).timeout
		# Dolu makinede kurulum dakikalar sürebilir: oyuncu ve aranan kişi sahneye gelmeden çekme (gri kare çıkıyordu)
		var son := Time.get_ticks_msec() + 300000
		var kad := String(s.get("kok", ""))
		while Time.get_ticks_msec() < son and (not is_instance_valid(ch.get("player")) or (kad != "" and not (ch.get(kad) is Node3D or get_tree().root.find_child(kad, true, false)))):
			await get_tree().create_timer(1.0).timeout
		await get_tree().create_timer(2.0).timeout
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_pl = ch.get("player")
		if String(s.get("kod", "")) != "":
			_kos(s["kod"], ch, _pl)
			await get_tree().create_timer(float(s.get("kodbekle", 3))).timeout
		get_tree().paused = bool(s.get("dur", false))      # bölüm akmasın (başka sahnesi üstüne kurulmasın)
		if s.has("yalniz"):      # ch'nin bu alanındaki sahne kalsın, öbür kurulu sahneler (ve gökleri) kalksın
			for n in ch.get_children():
				if n is Node3D and n != ch.get(s["yalniz"]) and n != _pl:
					n.queue_free()
			for k in 3:
				await get_tree().process_frame
		_c = Camera3D.new()
		_c.far = 3000.0
		if is_instance_valid(_pl) and _pl.camera:
			_c.cull_mask = _pl.camera.cull_mask
			_c.attributes = _pl.camera.attributes
		get_tree().root.add_child(_c)
		var kk: Node3D = null
		if String(s.get("kok", "")) != "":
			kk = (ch.get(s["kok"]) if ch.get(s["kok"]) is Node3D else get_tree().root.find_child(s["kok"], true, false)) as Node3D
			if kk == null:
				print("TUR kok YOK: ", s["kok"])
		var kx := kk.global_transform if kk else Transform3D.IDENTITY
		for n: String in String(s["nokta"]).split(";", false):
			var p := n.split(",")
			if p[0] == "bas" and is_instance_valid(_pl):
				var b := _pl.camera.global_transform
				await _cek("bas", b.origin, b.origin - b.basis.z * 5.0, 70.0, ch)
				continue
			await _cek(p[0], kx * Vector3(float(p[1]), float(p[2]), float(p[3])), kx * Vector3(float(p[4]), float(p[5]), float(p[6])), float(p[7]), ch)
		print("TUR %s bitti %d sn" % [_b, (Time.get_ticks_msec() - t0) / 1000])
		get_tree().paused = false
		_c.queue_free()
		ch.queue_free()
		_pl = null
		for k in 4:
			await get_tree().process_frame


func _kisiler() -> Array:
	var r: Array = []
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if (n is Person or n is Soldier) and (n as Node3D).is_visible_in_tree():
			r.append(n)
	return r


func _gor(sp: PhysicsDirectSpaceState3D, x: Vector3, y: Vector3, haric: Node) -> bool:
	var q := PhysicsRayQueryParameters3D.create(x, y)
	var ex: Array[RID] = []
	for n in haric.find_children("*", "CollisionObject3D", true, false):
		ex.append((n as CollisionObject3D).get_rid())
	if haric is CollisionObject3D:
		ex.append((haric as CollisionObject3D).get_rid())
	if _pl:
		ex.append(_pl.get_rid())
	q.exclude = ex
	return sp.intersect_ray(q).is_empty()


func _adaylar() -> Array:
	var ks := _kisiler()
	var sp := (_c.get_world_3d()).direct_space_state
	var r: Array = []
	var pp := _pl.global_position if _pl else Vector3.ZERO
	ks.sort_custom(func(x: Node3D, y: Node3D) -> bool:
		return x.global_position.distance_to(pp) - (30.0 if x.has_meta("spk") else 0.0) < y.global_position.distance_to(pp) - (30.0 if y.has_meta("spk") else 0.0))
	for k: Node3D in ks.slice(0, 26):
		var bas := k.global_position + Vector3(0, 1.45, 0)
		var on := k.global_transform.basis.z.normalized()
		for ac: float in [-38.0, -16.0, 16.0, 38.0]:
			for uz: float in [2.3, 3.6]:
				var y := on.rotated(Vector3.UP, deg_to_rad(ac))
				var c := bas + y * uz + Vector3(0, -0.12 if uz < 3.0 else 0.1, 0)
				if not _gor(sp, c, bas, k) or not _gor(sp, c, k.global_position + Vector3(0, 0.9, 0), k):
					continue
				# yüz üçte bir çizgisinde: bakış yana kayar
				var yan := (bas - c).normalized().cross(Vector3.UP).normalized() * (0.55 if ac > 0.0 else -0.55) * uz * 0.42
				var h := bas + yan + Vector3(0, -0.1, 0)
				_c.global_position = c
				_c.look_at(h)
				_c.fov = 46.0
				var p := 3.0 if k.has_meta("spk") else 1.0
				for o: Node3D in ks:
					if o == k:
						continue
					var ob := o.global_position + Vector3(0, 1.4, 0)
					var u := ob.distance_to(c)
					if u < 1.5 and _c.is_position_in_frustum(ob):
						p -= 3.0
					elif u < 22.0 and _c.is_position_in_frustum(ob) and p < 9.0 and _gor(sp, c, ob, o):
						p += 1.4 if o.has_meta("spk") else (0.8 if u < 9.0 else 0.3)
				r.append({"c": c, "b": h, "fov": 46.0, "p": p + randf() * 0.2, "kisi": k})
	r.sort_custom(func(x: Dictionary, y: Dictionary) -> bool: return x.p > y.p)
	return r


func _cek(ad: String, c: Vector3, b: Vector3, fov: float, ch: Node, bilgi := {}) -> void:
	if _pl:
		_pl.frozen = true
		_pl.velocity = Vector3.ZERO
		_pl.global_position = Vector3(c.x, c.y - 1.6, c.z)
		_pl.visible = false
		_pl.collision_layer = 0
		_pl.collision_mask = 0
	_c.global_position = c
	_c.look_at(b)
	_c.fov = fov
	_c.current = true
	for e in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(e as CanvasLayer).visible = false
	await get_tree().create_timer(0.8).timeout
	_c.current = true
	if _pl:
		_pl.global_position = Vector3(c.x, c.y - 1.6, c.z)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(_o.path_join("%s_%s.jpg" % [_b, ad]), 0.94)
	for q: String in _sor.split("|", false):
		var u := q.split(",")
		_ne(ad, Vector2(float(u[0]), float(u[1])))
	print("KAPAK %s %s,%.2f,%.2f,%.2f,%.2f,%.2f,%.2f,%.0f p=%.1f" % [_b, ad, c.x, c.y, c.z, b.x, b.y, b.z, fov, float(bilgi.get("p", 0.0))])


var _sen


func _kos(kod: String, ch: Node, pl: Node) -> void:
	if kod.ends_with(".gd"):      # senaryo dosyası: kos(ch, pl)
		var d := GDScript.new()
		d.source_code = FileAccess.get_file_as_string(kod)
		if d.reload() == OK:
			_sen = d.new()      # tutulmazsa RefCounted senaryo ilk await'te siliniyor, sessizce hiçbir şey yapmıyordu
			_sen.kos(ch, pl)
		else:
			print("KAPAK KOD HATASI ", kod)
		return
	var g := GDScript.new()
	g.source_code = "extends RefCounted\nstatic func k(ch, pl):\n\t" + kod.replace("|", "\n\t") + "\n"
	if g.reload() == OK:
		g.k(ch, pl)
	else:
		print("KAPAK KOD HATASI ", kod)


## Ekrandaki noktada (1920x1080) ne var: en yakın üç yüzey
func _ne(ad: String, px: Vector2) -> void:
	var o := _c.project_ray_origin(px)
	var d := _c.project_ray_normal(px)
	var bul: Array = []
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not (n as Node3D).is_visible_in_tree():
			continue
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			_dene(n, (n as MeshInstance3D).mesh, (n as Node3D).global_transform, o, d, bul, "")
		elif n is MultiMeshInstance3D and (n as MultiMeshInstance3D).multimesh and (n as MultiMeshInstance3D).multimesh.mesh:
			var mm := (n as MultiMeshInstance3D).multimesh
			for i in mm.instance_count:
				_dene(n, mm.mesh, (n as Node3D).global_transform * mm.get_instance_transform(i), o, d, bul, "#%d" % i)
	bul.sort_custom(func(x: Array, y: Array) -> bool: return x[0] < y[0])
	for e: Array in bul.slice(0, 3):
		print("NE %s %s: %.2f m %s" % [ad, px, e[0], e[1]])


func _dene(n: Node, m: Mesh, xf: Transform3D, o: Vector3, d: Vector3, bul: Array, ek: String) -> void:
	var ters := xf.affine_inverse()
	var o2 := ters * o
	var d2 := (ters.basis * d).normalized()
	if m.get_aabb().grow(0.02).intersects_ray(o2, d2) == null:
		return
	var f := m.get_faces()
	var en := INF
	for i in range(0, f.size(), 3):
		var h: Variant = Geometry3D.ray_intersects_triangle(o2, d2, f[i], f[i + 1], f[i + 2])
		if h != null:
			en = minf(en, o2.distance_to(h))
	if en == INF:
		return
	var w: Vector3 = xf * (o2 + d2 * en)
	var zin := ""
	var q: Node = n
	for k in 5:
		if q == null:
			break
		var sc: Script = q.get_script()
		zin += " < " + String(q.name) + ("[" + sc.resource_path.get_file() + "]" if sc else "")
		q = q.get_parent()
	bul.append([o.distance_to(w), "%s%s yer=%s kutu=%s ag=%s %s" % [n.get_class(), ek, w.snapped(Vector3.ONE * 0.01), (xf * m.get_aabb()).size.snapped(Vector3.ONE * 0.01), m.resource_path if m.resource_path != "" else m.get_class(), zin]])
