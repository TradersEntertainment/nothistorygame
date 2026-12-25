extends Node
## Kişi galerisi: bölümü açar, görünen kişileri tek tek boydan çeker, tek sayfada toplar (yüz, duruş, eldeki eşya denetimi).
## res://tests/_cevre/insan_galeri.tscn -- --bolum=9,13 --out=<klasör> [--et=x] [--bekle=8] [--adet=16] [--yakin=1] [--ad=kadri] [--kod=…]
var _c: Camera3D
var _a := {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			_a[s.substr(2, i - 2)] = s.substr(i + 1)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	seed(1453)
	for b: String in String(_a.get("bolum", "9")).split(","):
		await _bolum(b)
	OS.kill(OS.get_process_id())      # kapanış çökmesi sırayı dakikalarca tutuyordu; kayıt yok, yalnız kare


func _bolum(b: String) -> void:
	var ch: Node = (load("res://scenes/chapter%s.tscn" % b) as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(float(_a.get("bekle", "8"))).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var pl: Node3D = ch.get("player")
	if _a.has("kod"):
		var g := GDScript.new()
		g.source_code = "extends RefCounted\nstatic func k(ch, pl):\n\t" + String(_a["kod"]).replace("|", "\n\t") + "\n"
		if g.reload() == OK:
			g.k(ch, pl)
		await get_tree().create_timer(float(_a.get("kodbekle", "3"))).timeout
	_c = Camera3D.new()
	_c.far = 3000.0
	if pl and pl.get("camera"):
		_c.cull_mask = pl.camera.cull_mask
		_c.attributes = pl.camera.attributes
	get_tree().root.add_child(_c)
	var pp := pl.global_position if pl else Vector3.ZERO
	var ks: Array = []
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		if (n is Person or n is Soldier) and (n as Node3D).is_visible_in_tree() and (not _a.has("is") or _is(n) in String(_a["is"]).split(";")) and (not _a.has("ad") or String(n.name).to_lower().contains(_a["ad"]) or _model(n).contains(_a["ad"])):
			ks.append(n)
	ks.sort_custom(func(x: Node3D, y: Node3D) -> bool: return x.global_position.distance_to(pp) < y.global_position.distance_to(pp))
	# Aynı model ve aynı iş en çok iki kez
	var say := {}
	var sec: Array = []
	for k: Node3D in ks:
		var an := _model(k) + "|" + _is(k)
		say[an] = int(say.get(an, 0)) + 1
		if int(say[an]) <= 2 and sec.size() < int(_a.get("adet", "16")):
			sec.append(k)
	# --ac=1.6;3.14: aynı kişi bu yönlerden (0 ön, 3.14 arka)
	var acl := String(_a.get("ac", "0")).split(";")
	var sec1 := sec
	sec = []
	for k: Node3D in sec1:
		for x in acl:
			sec.append([k, float(x)])
	var yk := _a.has("yakin")
	var W := 300
	var H := 540
	var S := 8
	var o := Image.create(S * W, maxi(1, (sec.size() + S - 1) / S) * H, false, Image.FORMAT_RGB8)
	var kac := 0
	for kx: Array in sec:
		var k := kx[0] as Node3D
		if not is_instance_valid(k):
			continue
		var on := k.global_basis.z.normalized()
		var kp := k.global_position
		if pl:
			pl.set("frozen", true)
			pl.visible = false
			pl.set("collision_layer", 0)
			pl.set("collision_mask", 0)
		var iyi := on.rotated(Vector3.UP, 0.45 + float(kx[1]))
		var tb := float(kx[1])      # 3.14: arkadan
		for ac0: float in [0.45, -0.45, 0.0, 0.9, -0.9, 1.5, -1.5, 2.4]:
			var ac := ac0 + tb
			var y := on.rotated(Vector3.UP, ac)
			var q := PhysicsRayQueryParameters3D.create(kp + y * 0.5 + Vector3(0, 1.25, 0), kp + y * 3.1 + Vector3(0, 1.35, 0))
			if _c.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
				iyi = y
				break
		var uz := 1.5 if yk else 3.1
		_c.fov = 40.0
		_c.global_position = kp + iyi * uz + Vector3(0, 1.4, 0)
		_c.look_at(kp + Vector3(0, 1.3 if yk else 0.92, 0))
		_c.current = true
		if pl:
			pl.global_position = _c.global_position - Vector3(0, 1.6, 0)
		for e in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(e as CanvasLayer).visible = false
		await get_tree().create_timer(0.35).timeout
		_c.current = true
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(im.get_width() * H / im.get_height(), H, Image.INTERPOLATE_LANCZOS)
		o.blit_rect(im, Rect2i((im.get_width() - W) / 2, 0, W, H), Vector2i((kac % S) * W, (kac / S) * H))
		printerr("GALERI %s %d %s model=%s is=%s yer=%.1f,%.1f,%.1f" % [b, kac, k.name, _model(k), _is(k), kp.x, kp.y, kp.z])
		kac += 1
		o.save_jpg("%s/%s%s.jpg" % [_a.get("out", "C:/oyun/kare/galeri"), String(_a.get("et", "")), b], 0.9)      # süre biterse eldeki kalsın
	o.save_jpg("%s/%s%s.jpg" % [_a.get("out", "C:/oyun/kare/galeri"), String(_a.get("et", "")), b], 0.9)
	# Ayağın altındaki zemin kökten 10 cm'den çok ayrıysa: hangi ağ/çarpışma (havada duran ya da gömülen kişi)
	for k: Node3D in ks:
		if not is_instance_valid(k) or not k.is_visible_in_tree():
			continue
		var p := k.global_position
		var gd := k.get_node_or_null("GDeri")
		var ga: Variant = gd.get("_ga") if gd else null
		if ga is Object and absf(float((ga as Object).get("pel"))) > 0.12:
			printerr("AYAKPEL %s %s is=%s yer=%.2f,%.2f,%.2f pel=%.2f zg=%s kok=%s isin=%s" % [b, _model(k), _is(k), p.x, p.y, p.z,
				ga.pel, str(ga.zg), str(ga._root), str(ga.isin)])
		var fh: Array = Unclip.floor_hit(k, p, 0.5, 0.9)
		var my := Unclip.mesh_floor_y(k, p, 0.6, 1.0)
		var cz := (float(fh[0]) - p.y) if not fh.is_empty() else NAN
		if (not is_nan(cz) and absf(cz) > 0.1) or (not is_nan(my) and my - p.y > 0.1) or (is_nan(cz) and is_nan(my)):
			printerr("ZEMINFARK %s %s is=%s yer=%.2f,%.2f,%.2f carp=%.2f ag=%.2f %s" % [b, _model(k), _is(k), p.x, p.y, p.z, cz, my - p.y,
				str(Unclip.mz_son.get_path()).right(110) if is_instance_valid(Unclip.mz_son) else "-"])
	printerr("GALERI BITTI ", b, " kisi=", kac, "/", ks.size())
	_c.queue_free()
	ch.queue_free()
	await get_tree().create_timer(1.0).timeout


func _model(k: Node) -> String:
	var g := k.get_node_or_null("GDeri")
	return str(g.get("ad")) if g else "-"


func _is(k: Node) -> String:
	var r: Variant = k.get("rig")
	return str((r as Object).get("activity")) if r is Object else ""
