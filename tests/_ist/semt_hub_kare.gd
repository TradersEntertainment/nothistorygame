extends Node
## SEMT saray mahallesi (hub) kare aracı (yazan S1 kol B-a). İki kip:
##   mod=hafif   hub'ın iç mahallesi tek başına (şehir, bölüm ve oyuncu kurulmaz; ~20 sn): düzeltme turu için
##   mod=bolum bolum=6|7|10h|13|23|24   bölümün kendisi, kendi ışığıyla (asıl kare)
##   semt_hub_kare.tscn -- mod=bolum bolum=6 out=/klasör [sec=avlu_g1,…] [ek=/kamera.json] [dok=1] [kisi=0] --semt=hepsi --semt-arsa=1
## Kameralar iç mahallenin yerelinde (saray_kok; START, EMPEROR_POS … ile aynı) ve sabittir: önce | sonra aynı yerden.
## Satırlar: HUBKARE ad=… cizim=… ucgen=… · dok=1: HUBAG (ağlar) ve HUBCARP (çarpışma kutuları)

const KAM := [
	["acilis23", Vector3(-21.4, 1.67, -14.3), Vector3(-30.06, 1.2, -9.3)],      # 23'ün açılış karesi (sahip_23.jpg'den ölçüldü)
	["avlu_g1", Vector3(-20.6, 1.7, -10.6), Vector3(-31.0, 3.0, -16.0)],
	["avlu_g2", Vector3(-30.2, 1.7, -7.4), Vector3(-18.0, 2.6, -21.0)],
	["kanc_g1", Vector3(-3.4, 1.7, -21.6), Vector3(3.2, 2.7, -31.0)],
	["kanc_ic", Vector3(-12.6, 1.7, -31.2), Vector3(6.0, 1.7, -31.6)],
	["meydan_g1", Vector3(9.4, 1.7, -15.2), Vector3(-5.0, 1.5, -18.6)],
	["meydan_g2", Vector3(-9.0, 1.7, -23.6), Vector3(5.5, 1.6, -12.0)],
	["cadde_g1", Vector3(0.6, 1.7, 14.6), Vector3(-0.6, 2.4, -6.0)],
	["cadde_g2", Vector3(-0.8, 1.7, -11.6), Vector3(0.8, 2.4, 10.0)],
	["kilise_g1", Vector3(-10.4, 1.7, 12.9), Vector3(-14.6, 3.8, 5.4)],
	["bati_g1", Vector3(-24.4, 1.7, -1.6), Vector3(-15.0, 3.2, 5.0)],
	["dogu_g1", Vector3(16.6, 1.7, -13.2), Vector3(0.0, 2.4, -15.4)],
	["kapi_g1", Vector3(-3.2, 1.7, -14.6), Vector3(-15.0, 2.6, -14.0)],         # salonun doğu kapısının tam karşısı (KARAR 12)
	["t60", Vector3(-14.0, 60.0, 46.0), Vector3(-14.0, 0.0, -14.0)],
]


class Hafif extends ByzCity:
	var kisiler := true

	func _ready() -> void:
		part = "walls"
		bolunmus = true
		bol_karar = true
		sur_yeni = true
		_v2 = true
		_build_sky()
		saray_kok = Node3D.new()
		saray_kok.name = "SarayKok"
		add_child(saray_kok)
		_k = saray_kok
		_build_ground()
		_build_street()
		_build_chancery()
		_build_palace()
		_k = self
		_build_skyline()
		_build_fill()
		_k = saray_kok
		if kisiler:
			_build_hub_people()
		_k = self


var arg := {}
var city: ByzCity
var cam: Camera3D


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() == 2 else "1"
	if arg.has("out"):
		DirAccess.make_dir_recursive_absolute(String(arg["out"]))
	GameState.autotest = false
	_surus.call_deferred()


func _surus() -> void:
	var t0 := Time.get_ticks_msec()
	if String(arg.get("mod", "hafif")) == "hafif":
		var h := Hafif.new()
		h.kisiler = String(arg.get("kisi", "1")) == "1"
		city = h
		get_tree().root.add_child(h)
		var z := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(900, 900)
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color("8d8468")
		pm.material = sm
		z.mesh = pm
		z.position.y = -0.4
		h.add_child(z)
		load("res://scripts/world/ist/semt/ozel_saray_hub.gd").hub(h)
		if load("res://scripts/world/ist/semt/semt_bayrak.gd").var_mi():
			h.add_child(load("res://scripts/world/ist/semt/semt_kur.gd").Isik.new())
		if String(arg.get("isik", "gunduz")) == "gece":
			h.make_night()
	else:
		if String(arg["bolum"]) == "7":
			GameState.chapter_outcomes[6] = "6b.1"
		if String(arg["bolum"]) in ["6", "7", "13"]:
			GameState.set("path", "byz")
		var ch := (load("res://scenes/chapter%s.tscn" % arg["bolum"]) as PackedScene).instantiate()
		get_tree().root.add_child(ch)
		get_tree().current_scene = ch
	await get_tree().process_frame
	var t := 0.0
	while city == null and t < 60.0:
		city = _bul(get_tree().root)
		await get_tree().process_frame
		t += get_process_delta_time()
	if city == null or city.saray_kok == null:
		print("HUBKARE_HATA hub yok")
		get_tree().quit(1)
		return
	print("HUBKARE_YUKLE ms=%d v2=%s" % [Time.get_ticks_msec() - t0, IstBaglama.aktif()])
	if arg.has("vitrin"):
		await _vitrin()
		get_tree().quit()
		return
	if arg.has("dok"):
		_dok()
	if arg.has("say"):                            # SemtSaray düğümlerinin parça başına sayısı ve kutusu
		for i in 8:
			await get_tree().physics_frame
		var h := {}
		for g: GeometryInstance3D in city.saray_kok.get_node("SemtSaray").find_children("*", "GeometryInstance3D", true, false):
			var a := String(g.name).get_slice("_k0", 0).get_slice("_k1", 0).get_slice("_k2", 0)
			if not h.has(a):
				h[a] = [0, AABB(), 0]
			var ab := (city.saray_kok.global_transform.affine_inverse() * g.global_transform) * g.get_aabb()
			h[a] = [h[a][0] + 1, ab if h[a][0] == 0 else (h[a][1] as AABB).merge(ab), h[a][2] + ((g as MultiMeshInstance3D).multimesh.instance_count if g is MultiMeshInstance3D else 1)]
		for a: String in h:
			print("HUBSAY %s dugum=%d ornek=%d kutu=%s…%s" % [a, h[a][0], h[a][2], (h[a][1] as AABB).position.snapped(Vector3.ONE * 0.1), (h[a][1] as AABB).end.snapped(Vector3.ONE * 0.1)])
	if arg.has("tasma"):
		_tasma()
	if arg.has("alan"):
		for i in int(arg.get("kare", "20")):
			await get_tree().physics_frame
		var q := String(arg["alan"]).split_floats(",")
		_alan(Rect2(q[0], q[1], q[2] - q[0], q[3] - q[1]))
		if arg.has("izle"):                      # izle=sn: o süre boyunca alana giren kişiler
			var gor := {}
			var gt := 0.0
			while gt < float(arg["izle"]):
				await get_tree().physics_frame
				gt += get_physics_process_delta_time()
				for pr: Node3D in get_tree().get_nodes_in_group("persons"):
					var pp := city.saray_kok.to_local(pr.global_position)
					if Rect2(q[0], q[1], q[2] - q[0], q[3] - q[1]).has_point(Vector2(pp.x, pp.z)):
						gor[pr] = [gor.get(pr, [0, pp])[0] + 1, pp]
			for pr in gor:
				print("HUBIZLE yuruyen=%s kare=%d son=%s ad=%s" % [pr.has_meta("walker"), gor[pr][0], (gor[pr][1] as Vector3).snapped(Vector3.ONE * 0.1), pr.name])
			print("HUBIZLE bitti sure=%s yuruyen_giren=%d toplam_yuruyen=%d" % [arg["izle"], gor.keys().filter(func(x: Node) -> bool: return x.has_meta("walker")).size(), get_tree().get_nodes_in_group("persons").filter(func(x: Node) -> bool: return x.has_meta("walker")).size()])
	if arg.has("alt"):
		for q: String in String(arg["alt"]).split(";", false):
			_alt(Vector2(float(q.get_slice(",", 0)), float(q.get_slice(",", 1))))
	if not arg.has("out"):
		await _bekle(0.5)
		get_tree().quit()
		return
	await _bekle(float(arg.get("bekle", "14" if arg.has("bolum") else "1")))
	cam = Camera3D.new()
	cam.fov = 72.0
	cam.far = 4000.0
	city.saray_kok.add_child(cam)
	var l: Array = KAM.duplicate()
	if arg.has("ek"):
		for k: Array in JSON.parse_string(FileAccess.get_file_as_string(String(arg["ek"]))):
			l.append([k[0], Vector3(k[1][0], k[1][1], k[1][2]), Vector3(k[2][0], k[2][1], k[2][2])])
	var sec: PackedStringArray = String(arg.get("sec", "")).split(",", false)
	for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false
	for b: Array in l:
		if not sec.is_empty() and not String(b[0]) in sec:
			continue
		var y := String(arg["out"]).path_join("%s_%s.jpg" % [b[0], arg.get("ad", "gunduz")])
		if FileAccess.file_exists(y):
			continue
		cam.position = b[1]
		cam.look_at(city.saray_kok.to_global(b[2]), Vector3.UP)
		cam.make_current()
		var pl := get_tree().get_first_node_in_group("player") as Node3D
		if pl != null:                            # akış izleyiciye göre: oyuncu kameranın arkasına, yere
			var g: Vector3 = b[1] - (b[2] - b[1]).normalized() * 0.8
			pl.global_position = city.saray_kok.to_global(Vector3(g.x, 0.05, g.z))
			pl.visible = false
		await _bekle(float(arg.get("ara", "2.5" if arg.has("bolum") else "0")), 3 if arg.has("bolum") else 1)
		for c in get_tree().root.find_children("*", "CanvasLayer", true, false):
			(c as CanvasLayer).visible = false
		cam.make_current()
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		print("HUBKARE ad=%s cizim=%d ucgen=%d ms=%d" % [b[0], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Time.get_ticks_msec() - t0])
		get_viewport().get_texture().get_image().save_jpg(y, 0.92)
		if arg.has("pay"):                       # mahallenin (SemtSaray) payı: gizleyip bir kare daha
			var sk := city.saray_kok.get_node_or_null("SemtSaray") as Node3D
			var c0 := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var u0 := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			if sk != null:
				sk.visible = false
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				print("HUBPAY ad=%s cizim=%d ucgen=%d" % [b[0], c0 - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), u0 - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
				sk.visible = true
		if arg.has("pik") and String(arg["pik"]).begins_with(String(b[0]) + ":"):
			for q: String in String(arg["pik"]).get_slice(":", 1).split(";", false):
				await _pik(Vector2i(int(q.get_slice(",", 0)), int(q.get_slice(",", 1))))
	print("HUBKARE_BITTI")
	get_tree().quit()


## vitrin=/liste.json: [{"ad", "parca": [[ad, k, [x,y,z ölçeği]]…], "yon": derece, "egim": derece, "ara": m}]; hub'ın kendi ışığında, hub gizli
func _vitrin() -> void:
	var Kit = load("res://scripts/world/ist/semt/semt_kit.gd")
	var Kur = load("res://scripts/world/ist/semt/semt_kur.gd")
	city.saray_kok.visible = false
	city.add_child(Kur.Isik.new())
	cam = Camera3D.new()
	cam.fov = 45.0
	cam.far = 4000.0
	city.add_child(cam)
	cam.make_current()
	for g: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(String(arg["vitrin"]))):
		var kok := Node3D.new()
		city.add_child(kok)
		var x := 0.0
		var en := AABB()
		for i in (g["parca"] as Array).size():
			var pr: Array = g["parca"][i]
			var ol := Vector3(pr[2][0], pr[2][1], pr[2][2]) if pr.size() > 2 else Vector3.ONE
			var n: Node3D = Kit.dugum(pr[0], int(pr[1]))
			if n == null:
				print("VITRIN YOK ", pr[0])
				continue
			kok.add_child(n)
			var e: Dictionary = Kit.ek(pr[0])
			var ab := AABB(Vector3(e["alt"][0], e["alt"][1], e["alt"][2]) * ol, (Vector3(e["ust"][0], e["ust"][1], e["ust"][2]) - Vector3(e["alt"][0], e["alt"][1], e["alt"][2])) * ol)
			n.scale = ol
			n.position = Vector3(x - ab.position.x, 0.4, 0)
			var w := AABB(n.position + ab.position, ab.size)
			en = w if i == 0 else en.merge(w)
			x += ab.size.x + float(g.get("ara", 1.5))
		var c := en.get_center()
		var r := en.size.length() * 0.5
		var yon := deg_to_rad(float(g.get("yon", 25)))
		var eg := deg_to_rad(float(g.get("egim", 12)))
		cam.position = c + Vector3(sin(yon) * cos(eg), sin(eg), cos(yon) * cos(eg)) * (r / tan(deg_to_rad(22.5)) * float(g.get("yakin", 0.62)) + 1.0)
		cam.look_at(cam.get_parent().to_global(c))
		await _bekle(1.2)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(String(arg["out"]).path_join(String(g["ad"]) + ".jpg"), 0.92)
		print("VITRINKARE ", g["ad"])
		kok.queue_free()


## tasma=1   her evin duvar yüzü ile çarpışma kutusunun yüzü arasındaki fark (m; + dışarı): zemin kat (y 0,3…2,2, oyuncunun değdiği yer) ve üst kat.
## Yüz: üçgeni o yana bakan (normal > 0,8) köşelerin alan ağırlıklı orta yeri ve en dıştaki noktası
func _tasma() -> void:
	var inv := city.saray_kok.global_transform.affine_inverse()
	var kutu: Array = []
	for n in city.saray_kok.find_children("*", "CollisionShape3D", true, false):
		var cs := n as CollisionShape3D
		if cs.shape is BoxShape3D and not cs.disabled and (cs.shape as BoxShape3D).size.y > 2.5 and (cs.shape as BoxShape3D).size.x > 4.0 and (cs.shape as BoxShape3D).size.z > 4.0:
			kutu.append([inv * cs.global_transform, (cs.shape as BoxShape3D).size])
	var Kit = load("res://scripts/world/ist/semt/semt_kit.gd")
	for e: Array in city.saray_kok.get_node("SemtSaray").get_meta("ev_dizim"):
		if not String(e[0]).begins_with("s1a_ev"):
			continue
		var a: Array = (Kit.ag(e[0], 0) as Mesh).surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		if true:
			var x: Transform3D = e[1]
			var yk := Vector2(x.origin.x, x.origin.z)
			for kat in 2:
				var en: Array = []
				for k: Array in kutu:            # o katın kutusu: merkezi evin merkezine en yakın olan
					var c: Vector3 = (k[0] as Transform3D).origin
					var ust: bool = c.y > 3.3 and (k[1] as Vector3).y < 4.6
					var uz := Vector2(c.x, c.z).distance_to(yk)
					if uz < 1.2 and (ust == (kat == 1) or (k[1] as Vector3).y > 4.7) and (en.is_empty() or uz < en[0]):
						en = [uz, k]
				if en.is_empty():
					continue
				var ki: Transform3D = (en[1][0] as Transform3D).affine_inverse() * x
				var b: Vector3 = en[1][1]
				var enc := [-9.0, -9.0, -9.0, -9.0]
				var ag := [0.0, 0.0, 0.0, 0.0]
				var ort := [0.0, 0.0, 0.0, 0.0]
				for t in range(0, ix.size(), 3):
					var p0 := ki * v[ix[t]]
					var p1 := ki * v[ix[t + 1]]
					var p2 := ki * v[ix[t + 2]]
					var m := (p0 + p1 + p2) / 3.0
					var y := m.y + (en[1][0] as Transform3D).origin.y
					if (kat == 0 and (y < 0.3 or y > 2.2)) or (kat == 1 and (y < 3.6 or y > 5.0)):
						continue
					var n := (p2 - p0).cross(p1 - p0)
					var al := n.length() * 0.5
					n = n.normalized()
					for yon in 4:
						var d: Vector3 = [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD][yon]
						if n.dot(d) < 0.8:
							continue
						var f := m.dot(d) - (b.x if yon < 2 else b.z) * 0.5
						if f < -0.9:
							continue
						enc[yon] = maxf(enc[yon], f)
						ag[yon] += al
						ort[yon] += f * al
				var s := "HUBTASMA %s kat=%d ev=(%.1f; %.1f)" % [String(e[0]), kat, x.origin.x, x.origin.z]
				for yon in 4:
					s += " %s duvar=%+.2f en=%+.2f" % [["+x", "-x", "+z", "-z"][yon], ort[yon] / maxf(ag[yon], 0.001), enc[yon]]
				print(s)


## alan=x0,z0,x1,z1   dikdörtgenin içinde (y −0,3…12) duran çizim, kişi, etkileşim ve çarpışma (hub yereli)
func _alan(r: Rect2) -> void:
	var inv := city.saray_kok.global_transform.affine_inverse()
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		var nd := n as Node3D
		var tur := ""
		var ab := AABB((inv * nd.global_transform).origin, Vector3.ZERO)
		var u: Node = nd.get_parent()
		var kisi_ici := false
		while u != null and not kisi_ici:
			kisi_ici = u is Person
			u = u.get_parent()
		if kisi_ici:
			continue
		if nd is Person:
			tur = "KISI yuruyen=%s" % nd.has_meta("walker")
		elif nd is MultiMeshInstance3D and DisplayServer.get_name() == "headless":
			continue                             # başsız kipte örnek dönüşümü okunmaz: ekranlı koşuda ölçülür
		elif nd is MultiMeshInstance3D and (nd as MultiMeshInstance3D).layers != 0 and nd.is_visible_in_tree():
			var mm := (nd as MultiMeshInstance3D).multimesh
			var ma := mm.mesh.get_aabb()
			for i in mm.instance_count:
				var b := (inv * nd.global_transform * mm.get_instance_transform(i)) * ma
				if _kesisir(r, b):
					print("HUBALAN COKLU %s kutu=%s…%s" % [nd.name, b.position.snapped(Vector3.ONE * 0.1), b.end.snapped(Vector3.ONE * 0.1)])
			continue
		elif nd is GeometryInstance3D and (nd as GeometryInstance3D).layers != 0 and nd.is_visible_in_tree():
			tur = "AG" if not nd is Label3D else "YAZI"
			ab = (inv * nd.global_transform) * (nd as GeometryInstance3D).get_aabb()
		elif nd is CollisionShape3D and (nd as CollisionShape3D).shape != null:
			tur = "CARP " + nd.get_parent().get_class()
			ab = (inv * nd.global_transform) * (nd as CollisionShape3D).shape.get_debug_mesh().get_aabb()
		if tur != "" and _kesisir(r, ab):
			var m: Material = (nd as GeometryInstance3D).material_override if nd is GeometryInstance3D else null
			print("HUBALAN %s kutu=%s…%s renk=%s yol=%s" % [tur, ab.position.snapped(Vector3.ONE * 0.1), ab.end.snapped(Vector3.ONE * 0.1), (m as StandardMaterial3D).albedo_color.to_html(false) if m is StandardMaterial3D else "-", city.saray_kok.get_path_to(nd)])


func _kesisir(r: Rect2, b: AABB) -> bool:
	return b.end.x > r.position.x and b.position.x < r.end.x and b.end.z > r.position.y and b.position.z < r.end.y and b.end.y > 0.05 and b.position.y < 12.0 and b.size.x < 30.0


## alt=x,z;x,z   o noktada y −0,5…0,2 arasında duran çizimler (hub yereli): üst üste binen döşemeyi başsız bulur
func _alt(n: Vector2) -> void:
	var inv := city.saray_kok.global_transform.affine_inverse()
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not g.is_visible_in_tree() or g.layers == 0:
			continue
		var ab := (inv * g.global_transform) * g.get_aabb()
		if n.x < ab.position.x or n.x > ab.end.x or n.y < ab.position.z or n.y > ab.end.z or ab.position.y > 0.2 or ab.end.y < -0.5:
			continue
		var m := g.material_override
		if m == null and g is MeshInstance3D and (g as MeshInstance3D).mesh != null:
			m = (g as MeshInstance3D).get_active_material(0)
		print("HUBALT %s y=%.3f…%.3f boy=%.1f×%.1f %s renk=%s yol=%s" % [n, ab.position.y, ab.end.y, ab.size.x, ab.size.z, g.get_class(), m.get("albedo_color") if m != null else "-", g.get_path()])


## pik=kamera:x,y;x,y   pikseli çizen düğüm: ışınına değen ağlar yarı yarıya layers = 0 yapılarak elenir
func _pik(p: Vector2i) -> void:
	var o := cam.project_ray_origin(p)
	var d := cam.project_ray_normal(p)
	var ad: Array = []
	for g: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if g.is_visible_in_tree() and g.layers != 0 and (g.global_transform * g.get_aabb()).grow(0.3).intersects_segment(o, o + d * 300.0) != null:
			ad.append(g)
	var al := func() -> Color:
		for i in 2:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		return get_viewport().get_texture().get_image().get_pixelv(p)
	var r0: Color = await al.call()
	var ilk := ad.size()
	while ad.size() > 1:
		var yari := ad.slice(0, ad.size() / 2)
		var l := yari.map(func(g: GeometryInstance3D) -> int: return g.layers)
		for g: GeometryInstance3D in yari:
			g.layers = 0
		var r1: Color = await al.call()
		for i in yari.size():
			(yari[i] as GeometryInstance3D).layers = l[i]
		ad = yari if absf(r1.r - r0.r) + absf(r1.g - r0.g) + absf(r1.b - r0.b) > 0.10 else ad.slice(ad.size() / 2)
	if ad.is_empty():
		print("HUBPIK %s aday yok" % p)
		return
	var g: GeometryInstance3D = ad[0]
	var yer = Plane(Vector3.UP, city.saray_kok.global_position.y).intersects_ray(o, d)
	print("HUBPIK %s renk=%s aday=%d dugum=%s malzeme=%s yer=%s" % [p, r0.to_html(false), ilk, g.get_path(), g.material_override, city.saray_kok.to_local(yer) if yer != null else null])


func _bul(n: Node) -> ByzCity:
	if n is ByzCity:
		return n
	for c in n.get_children():
		var r := _bul(c)
		if r != null:
			return r
	return null


func _bekle(sn: float, en_az := 3) -> void:
	var t := 0.0
	var k := 0
	while t < sn or k < en_az:
		await get_tree().process_frame
		t += get_process_delta_time()
		k += 1
		if cam != null:
			cam.make_current()


func _dok() -> void:
	var kok := city.saray_kok
	var inv := kok.global_transform.affine_inverse()
	for n in kok.find_children("*", "CollisionShape3D", true, false):
		var cs := n as CollisionShape3D
		var p := cs.get_parent() as Node
		if cs.shape == null:
			continue
		var t := inv * cs.global_transform
		var ab := t * cs.shape.get_debug_mesh().get_aabb()
		print("HUBCARP %s %s merkez=%s boy=%s yaw=%.1f meta=%s yol=%s" % [cs.shape.get_class(), p.get_class(), ab.get_center().snapped(Vector3.ONE * 0.01), ab.size.snapped(Vector3.ONE * 0.01),
			rad_to_deg(t.basis.get_euler().y), p.get_meta_list(), kok.get_path_to(p)])
	for n in kok.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var x: Node = mi
		var kisi := false
		while x != kok:
			if x is Person:
				kisi = true
			x = x.get_parent()
		if kisi:
			continue
		var ab := (inv * mi.global_transform) * mi.get_aabb()
		var m := mi.material_override
		var renk := ""
		if m is StandardMaterial3D:
			renk = "%s" % (m as StandardMaterial3D).albedo_color.to_html(false)
		print("HUBAG %s %s merkez=%s boy=%s renk=%s kat=%d yol=%s" % [mi.mesh.get_class(), mi.mesh.get_surface_count(), ab.get_center().snapped(Vector3.ONE * 0.01), ab.size.snapped(Vector3.ONE * 0.01), renk, mi.layers, kok.get_path_to(mi)])
