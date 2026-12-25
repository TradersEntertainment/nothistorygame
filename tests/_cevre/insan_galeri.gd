extends Node
## Kişi galerisi: bölümü açar, görünen kişileri tek tek boydan çeker, tek sayfada toplar (yüz, duruş, eldeki eşya denetimi).
## res://tests/_cevre/insan_galeri.tscn -- --bolum=9,13 --out=<klasör> [--et=x] [--bekle=8] [--adet=16] [--yakin=1] [--ad=kadri] [--kod=…]
var _c: Camera3D
var _a := {}

var ch0: Node      # kapak.sh --kod='var g = load("res://tests/_cevre/insan_galeri.gd").new()|g.ch0 = ch|ch.get_tree().root.add_child(g)'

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
	if ch0 != null:      # kapak.sh içinden (--kod): bölümü o açtı
		# --cok=V:adet=24/S:is=sweep;carry,ac=0;1.3 : tek açılışta birden çok çekim (kuyruk ortak; bölüm bir kez açılır)
		var a0 := _a.duplicate()
		for t: String in (String(_a["cok"]).split("/") if _a.has("cok") else PackedStringArray([""])):
			_a = a0.duplicate()
			if t != "":
				_a["et"] = String(a0.get("et", "")) + t.get_slice(":", 0) + "_"
				for x: String in t.substr(t.find(":") + 1).split(",", false):
					_a[x.get_slice("=", 0)] = x.substr(x.find("=") + 1)
			await _cekim(ch0, _a.get("bolum", "9"))
			_c.queue_free()
		OS.kill(OS.get_process_id())
		return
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
	await _cekim(ch, b)
	_c.queue_free()
	ch.queue_free()
	await get_tree().create_timer(1.0).timeout


func _cekim(ch: Node, b: String) -> void:
	var pl: Node3D = ch.get("player")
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
	# --hayvan=1: kişi yerine tavuk, kedi, köpek, keçi, martı (boyuna göre yakından)
	var hay := _a.has("hayvan")
	if hay and _a.has("ekle"):      # --ekle=1: sokak hayvanları oyuncunun önüne getirilir (iki yürüyen, iki duran köpek, keçi, tavuklar)
		var on := -pl.global_basis.z.normalized()
		var tur := ["dog", "dog", "dog", "dog", "goat", "goat", "hen", "hen", "sarman", "kedi", "marti", "guvercin", "donkey", "donkey"]
		for i in tur.size():
			var n: Node3D
			if tur[i] == "goat":
				n = Goat.new()
				n.caught = true
				n.goturulen = false
			elif tur[i] == "sarman":
				n = Cat.new()
			elif tur[i] in ["kedi", "marti", "guvercin"]:
				n = Node3D.new()
				n.add_child((load("res://scripts/world/ist/canli_kit.gd").dugum(tur[i], {"lod": 0, "golge": false, "poz": "yuru" if i == 9 else "dur"}) as Dictionary)["root"])
				n.name = "Hayvan_%s%d" % [tur[i], i]
			else:
				n = IstHayatGovde.animal(tur[i], i)
			get_tree().root.add_child(n)
			n.global_position = pp + on * (2.0 + 1.6 * (i / 4)) + pl.global_basis.x * ((i % 4) - 1.5) * 1.5
			n.rotation.y = 0.6
			if n.get_node_or_null("Body") and i % 2 == 1:
				n.set_process(false)
				n.get_node("Body").set("hiz", 1.2)
			elif n.has_meta("hm") and i % 2 == 1:
				n.get_meta("hm").hiz = 1.0
			if tur[i] in ["dog", "goat", "donkey"]:
				n.name = "Hayvan_%s%d" % [tur[i], i]
		await get_tree().create_timer(2.0).timeout
	if hay:
		ks = get_tree().root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return _hay(n) != "" and (n as Node3D).is_visible_in_tree())
	ks.sort_custom(func(x: Node3D, y: Node3D) -> bool: return x.global_position.distance_to(pp) < y.global_position.distance_to(pp))
	# Aynı model ve aynı iş en çok iki kez
	var say := {}
	var sec: Array = []
	for k: Node3D in ks:
		var an := _model(k) + "|" + _is(k) if not hay else _hay(k)
		say[an] = int(say.get(an, 0)) + 1
		if int(say[an]) <= (2 if not _a.has("ekle") else 4) and sec.size() < int(_a.get("adet", "16")):
			sec.append(k)
	# --ac=1.6;3.14: aynı kişi bu yönlerden (0 ön, 3.14 arka)
	var acl := String(_a.get("ac", "0")).split(";")
	var sec1 := sec
	sec = []
	for k: Node3D in sec1:
		for x in acl:
			sec.append([k, float(x)])
	if _a.has("eldenet"):
		sec = sec.filter(func(x: Array) -> bool: return _elde(x[0]))
	# --el=1: elinde bir şey olan ya da iş yapan kişinin iki eli yakından (önce sağ, sonra sol)
	if _a.has("el"):
		sec = []
		for k: Node3D in sec1:
			if _elde(k):
				sec.append([k, 0.0, "R_Hand"])
				sec.append([k, 0.0, "L_Hand"])
	var yk := _a.has("yakin")
	var W := 300
	var H := 540
	var S := 8
	var o := Image.create(S * W, maxi(1, (sec.size() + S - 1) / S) * H, false, Image.FORMAT_RGB8)
	var kac := 0
	var tam := 0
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
		if hay:
			var bh := 1.0 if _hay(k) == "donkey" else 0.55 if _hay(k) in ["dog", "goat"] else 0.32
			_c.fov = 34.0
			# Çevresi boş açı: önü duvar ya da kalabalık değilse yandan-önden
			var hpu := -INF
			var hy := on
			var kisi := get_tree().root.find_children("*", "Person", true, false).filter(func(x: Node) -> bool: return (x as Node3D).is_visible_in_tree() and (x as Node3D).global_position.distance_to(kp) < 5.0)
			for ai in 12:
				var y := on.rotated(Vector3.UP, 0.8 + 0.7 * float(kac % 2) + ai * TAU / 12.0)
				var pu := -0.25 * minf(ai, 12 - ai)
				for t: float in [0.4, 0.7, 1.0]:
					var cp := kp + y * bh * 5.0 * t
					for x: Node3D in kisi:
						pu -= 4.0 * maxf(0.0, 0.75 - Vector2(x.global_position.x - cp.x, x.global_position.z - cp.z).length())
				var hq := PhysicsRayQueryParameters3D.create(kp + Vector3(0, bh, 0), kp + y * bh * 5.6 + Vector3(0, bh * 2.0, 0))
				if not _c.get_world_3d().direct_space_state.intersect_ray(hq).is_empty():
					pu -= 5.0
				if pu > hpu:
					hpu = pu
					hy = y
			_c.near = 0.05
			_c.global_position = kp + hy * bh * 5.0 + Vector3(0, bh * 2.0, 0)
			_c.look_at(kp + Vector3(0, bh * 0.75, 0))
		if kx.size() > 2:
			var sk: Skeleton3D = k.get_node("GDeri").skel
			var hp := sk.global_transform * sk.get_bone_global_pose(sk.find_bone(kx[2])).origin
			var yn := k.global_basis.x.normalized() * signf((hp - kp).dot(k.global_basis.x))
			_c.fov = 34.0
			_c.global_position = hp + (on * 0.75 + yn * 0.55 + Vector3(0, 0.35, 0)).normalized() * 0.95
			_c.look_at(hp)
		if _a.has("oyuncu"):      # --oyuncu=1: oyuncunun gözünden (1,65 m, oyunun görüş açısı), kesilmemiş 1920x1080 kare
			_c.fov = pl.camera.fov if pl and pl.get("camera") else 70.0
			_c.global_position = kp + iyi * float(_a.get("uzak", "1.9")) + Vector3(0, 1.65, 0)
			_c.look_at(kp + Vector3(0, 1.05, 0))
		_c.current = true
		if pl:
			pl.global_position = _c.global_position - Vector3(0, 1.6, 0)
		for e in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(e as CanvasLayer).visible = false
		await get_tree().create_timer(0.35).timeout
		_c.current = true
		await RenderingServer.frame_post_draw
		if _a.has("eldenet"):      # --eldenet=1: yalnız elinde iş/eşya olanlar; kare yalnız kusurluda
			var ku := _el_denet(k)
			if ku.begins_with("ok"):
				tam += 1
				continue
			printerr("ELDENET %s %d %s is=%s yer=%.1f,%.1f,%.1f %s" % [b, kac, _model(k), _is(k), kp.x, kp.y, kp.z, ku])
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if _a.has("oyuncu"):
			im.save_jpg("%s/%s%s_%d.jpg" % [_a.get("out", "C:/oyun/kare/galeri"), String(_a.get("et", "")), b, kac], 0.93)
		im.resize(im.get_width() * H / im.get_height(), H, Image.INTERPOLATE_LANCZOS)
		o.blit_rect(im, Rect2i((im.get_width() - W) / 2, 0, W, H), Vector2i((kac % S) * W, (kac / S) * H))
		printerr("GALERI %s %d %s model=%s is=%s yer=%.1f,%.1f,%.1f" % [b, kac, k.name, _model(k) if not hay else _hay(k), _is(k), kp.x, kp.y, kp.z])
		if not hay and k.get_node_or_null("GDeri") and _a.has("elyaz"):      # --elyaz=1: bilekler ve eldeki alet, kişinin uzayında
			var sk2: Skeleton3D = k.get_node("GDeri").skel
			for h2: String in ["R_Hand", "L_Hand"]:
				printerr("GALERIEL %s %s" % [h2, k.to_local(sk2.global_transform * sk2.get_bone_global_pose(sk2.find_bone(h2)).origin)])
			for t2: Node in k.find_children("*", "Node3D", true, false):
				if t2.has_meta("tool_kind") or t2.has_meta("esya_tur"):
					printerr("GALERIEL %s %s %s" % [t2.name, t2.get_parent().name, k.to_local((t2 as Node3D).global_position)])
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
	if _a.has("eldenet"):
		printerr("ELDENET OZET %s bakilan=%d temiz=%d kusurlu=%d" % [b, tam + kac, tam, kac])
	printerr("GALERI BITTI ", b, " kisi=", kac, "/", ks.size())


func _hay(n: Node) -> String:
	if n is Chicken:
		return "hen"
	var y: String = (n.get_script() as Script).resource_path.get_file() if n.get_script() is Script else ""
	if y in ["cat.gd", "goat.gd", "thief_gull.gd"]:
		return y.get_basename()
	if String(n.name).begins_with("Hayvan_"):
		return String(n.name).trim_prefix("Hayvan_").rstrip("0123456789")
	return ""


## Elin eşyaya uzaklığı ve eşyanın gövdeye/bacağa girişi (cm). "ok…": kusur yok
func _el_denet(k: Node3D) -> String:
	var sk: Skeleton3D = k.get_node("GDeri").skel
	var gx := sk.global_transform
	var gd := k.get_node("GDeri")
	var kem := func(a: String) -> Vector3:
		return gx * sk.get_bone_global_pose(maxi(0, sk.find_bone(a))).origin
	# Eşya ağları: işaretli düğümlerin (esya_tur, tool_kind, esya_ad, yuk_tur) görünen ağları
	var agl: Array[MeshInstance3D] = []
	var ad: Array[String] = []
	for n: Node in k.find_children("*", "Node3D", true, false):
		if n == gd or gd.is_ancestor_of(n):
			continue
		if n.has_meta("esya_tur") or n.has_meta("tool_kind") or n.has_meta("yuk_tur") or n == k.get("_carried"):
			var tk := str(n.get_meta("tool_kind", n.get_meta("esya_tur", n.get_meta("yuk_tur", n.name))))
			for m: Node in [n] + n.find_children("*", "MeshInstance3D", true, false):
				if m is MeshInstance3D and m.mesh and m.is_visible_in_tree() and not m in agl:
					agl.append(m)
					if not tk in ad:
						ad.append(tk)
	var is_ := _is(k)
	if agl.is_empty():
		return ("BOS EL (is var, alet yok)" if is_ in ["hammer", "chop", "dig", "sweep", "saw", "stir", "paint"] else "ok")
	var el := {"R": INF, "L": INF}
	var avuc := {}
	for y: String in el:
		var bi := sk.find_bone(y + "_Hand")
		var o := gx * sk.get_bone_global_pose(bi).origin
		var ort := Vector3.ZERO
		var cs := sk.get_bone_children(bi)
		for c in cs:
			ort += gx * sk.get_bone_global_pose(c).origin
		avuc[y] = o.lerp(ort / cs.size(), 0.8) if cs.size() > 0 else o
	# Gövde ve bacak kapsülleri
	var kap := [["Hip", "Spine02", 0.095], ["L_Thigh", "L_Calf", 0.055], ["R_Thigh", "R_Calf", 0.055]]
	var ic := 0.0
	var icad := ""
	for m in agl:
		var gm := m.global_transform
		for si in m.mesh.get_surface_count():
			var a := m.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = gm * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] is PackedInt32Array else PackedInt32Array(range(v.size()))
			var adim := maxi(1, ix.size() / 3 / 1500) * 3
			for t in range(0, ix.size() - 2, adim):
				for e in 3:
					var p0 := v[ix[t + e]]
					var p1 := v[ix[t + (e + 1) % 3]]
					for y: String in el:
						el[y] = minf(el[y], (avuc[y] as Vector3).distance_to(Geometry3D.get_closest_point_to_segment(avuc[y], p0, p1)))
					for q: Array in kap:
						var c2 := Geometry3D.get_closest_points_between_segments(p0, p1, kem.call(q[0]), kem.call(q[1]))
						var dr: float = q[2] - c2[0].distance_to(c2[1])
						if dr > ic:
							ic = dr
							icad = q[0]
	var uz := minf(el["R"], el["L"])
	var iki := is_ in ["sweep", "dig", "carry", "push", "row"] or ad.any(func(x: String) -> bool: return x in ["shovel", "broom", "rammer", "handspike", "powder_ladle"])
	var kotu := uz > 0.06 or (iki and maxf(el["R"], el["L"]) > 0.09 and not k.has_meta("omuz_yuk")) or ic > 0.02
	return "%s %s R=%.0f L=%.0f ic=%.0f(%s)" % ["KUSUR" if kotu else "ok", ",".join(ad), el["R"] * 100, el["L"] * 100, ic * 100, icad]


func _elde(k: Node) -> bool:
	var g := k.get_node_or_null("GDeri")
	var r: Variant = k.get("rig")
	if g == null or g.get("skel") == null or not r is Object:
		return false
	if _is(k) != "" or k.has_meta("armed") or r.get("arm_shield") != null and is_instance_valid(r.get("arm_shield")):
		return true
	for e in ["elbow_l", "elbow_r"]:
		var n: Variant = r.get(e)
		if n is Node and (n as Node).find_children("*", "", true, false).any(func(x: Node) -> bool: return x.has_meta("esya_tur") or x.has_meta("tool_kind")):
			return true
	return false


func _model(k: Node) -> String:
	var g := k.get_node_or_null("GDeri")
	return str(g.get("ad")) if g else "-"


func _is(k: Node) -> String:
	var r: Variant = k.get("rig")
	var i := str((r as Object).get("activity")) if r is Object else ""
	return i if i != "" or not k is Soldier or (k as Soldier).pose == "stand" else (k as Soldier).pose
