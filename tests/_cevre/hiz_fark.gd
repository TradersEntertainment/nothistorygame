extends Node
## HIZ düzeltmeleri: eski/yeni gölgelendirici aynı süreçte, aynı donmuş karede. Paylaşılan dosyalara dokunmaz.
const D := "D:/oyun_gecici/hizduz/"
var _ch: Node
var _cam: Camera3D
var _ciftler: Array = []
var _sh: Array = []        # [rid, eski, yeni]
var _vur := {}
var _bol := "24"

func basla(ch: Node) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ch = ch
	_ciftler = JSON.parse_string(FileAccess.get_file_as_string(D + "cift.json"))
	_yur.call_deferred()

func _bekle(sn: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sn * 1000.0:
		await get_tree().process_frame

func _kare(n: int) -> void:
	for i in n:
		await RenderingServer.frame_post_draw

func _yur() -> void:
	_mat_sina()
	await _bolum("24", [])
	for b: Array in [["20o", [["ordu", Vector3(-14, -1.75, 124.6), Vector3(-28, -2.5, 115), 65.0], ["sur", Vector3(12.2, -1.93, 136), Vector3(8, 1, 60), 62.0]]],
			["26", [["kapi", Vector3(-9.6, 1.62, 7.2), Vector3(-5.58, 1.57, 10.18), 66.0], ["genis", Vector3(-9.6, 3.5, 12.0), Vector3(-30, 3, -20), 70.0], ["sur", Vector3(-17, 1.7, -72.5), Vector3(-13.5, 5.5, -90), 75.0]]]]:
		Engine.time_scale = 1.0
		get_tree().paused = false
		if is_instance_valid(_ch) and _ch != get_tree().current_scene:
			_ch.queue_free()
		_bol = b[0]
		print("FARK geciliyor ", _bol)
		get_tree().change_scene_to_file("res://scenes/chapter%s.tscn" % _bol)
		await _bekle(6.0)
		_ch = get_tree().current_scene
		await _bekle(22.0)
		_kod_sina()
		await _bolum(_bol, b[1])
	print("FARK BITTI")
	get_tree().quit()

# ------------------------------------------------------------ gölgelendirici
func _yorumsuz(c: String) -> String:
	var s := RegEx.create_from_string("(?s)/\\*.*?\\*/").sub(c, "", true)
	s = RegEx.create_from_string("(?<!:)//[^\\n]*").sub(s, "", true)
	return RegEx.create_from_string("[ \\t]+\\n").sub(s, "\n", true)

func _malzemeler() -> Array:
	var l := {}
	var ekle := func(m, f: Callable) -> void:
		if m == null or l.has(m):
			return
		l[m] = true
		if (m as Material).next_pass:
			f.call((m as Material).next_pass, f)
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		ekle.call(g.material_override, ekle)
		ekle.call(g.material_overlay, ekle)
		var ags: Array = []
		if g is MeshInstance3D:
			var mi := g as MeshInstance3D
			for i in mi.get_surface_override_material_count():
				ekle.call(mi.get_surface_override_material(i), ekle)
			ags.append(mi.mesh)
		elif g is MultiMeshInstance3D and (g as MultiMeshInstance3D).multimesh:
			ags.append((g as MultiMeshInstance3D).multimesh.mesh)
		elif g is CPUParticles3D:
			ags.append((g as CPUParticles3D).mesh)
		elif g is GPUParticles3D:
			ags.append((g as GPUParticles3D).draw_pass_1)
		for a in ags:
			if a != null:
				for i in (a as Mesh).get_surface_count():
					ekle.call((a as Mesh).surface_get_material(i), ekle)
	return l.keys()

func _topla() -> void:
	_sh.clear()
	_vur.clear()
	var shs := {}
	for m in _malzemeler():
		if m is ShaderMaterial and (m as ShaderMaterial).shader:
			shs[(m as ShaderMaterial).shader] = true
	var isik = load("res://scripts/level/isik.gd").ornek
	if isik != null:
		for s: Dictionary in [isik._kod, isik._es, isik._cikan, isik._yamali]:
			for v in s.values():
				if v is Shader:
					shs[v] = true
	for sh: Shader in shs:
		var ham := _yorumsuz(sh.code)
		var eski := ham
		var yeni := ham
		for c: Array in _ciftler:
			if not ham.contains(c[3]):
				continue
			var e := _yorumsuz(c[1])
			var y := _yorumsuz(c[2])
			var yamali := (ham.contains(y) and not ham.contains(e)) if e.contains(y) else ham.contains(y)
			if yamali:
				eski = eski.replace(y, e)
			elif ham.contains(e):
				yeni = yeni.replace(e, y)
			else:
				_vur["YOK_" + c[0]] = int(_vur.get("YOK_" + c[0], 0)) + 1
				continue
			_vur[c[0]] = int(_vur.get(c[0], 0)) + 1
		if yeni != eski:
			var t0 := Shader.new()
			t0.code = eski
			var t := Shader.new()
			t.code = yeni
			_sh.append([sh.get_rid(), RenderingServer.shader_get_code(t0.get_rid()), RenderingServer.shader_get_code(t.get_rid())])
	print("FARK %s golgelendirici=%d degisen=%d vurus=%s" % [_bol, shs.size(), _sh.size(), str(_vur)])

func _koy(i: int) -> void:
	var t := Time.get_ticks_msec()
	for s: Array in _sh:
		RenderingServer.shader_set_code(s[0], s[i])
	await _kare(30)
	print("FARK takas %d ms=%d" % [i, Time.get_ticks_msec() - t])

func _yer(ad: String) -> Node3D:
	var pl = _ch.get("player") if is_instance_valid(_ch) else null
	var p: Vector3 = pl.global_position if pl is Node3D else Vector3.ZERO
	var en: Node3D = null
	for n in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		var g := n as GeometryInstance3D
		if not g.is_visible_in_tree():
			continue
		var m: Material = g.material_override
		if m == null and g is MeshInstance3D and (g as MeshInstance3D).mesh and (g as MeshInstance3D).mesh.get_surface_count() > 0:
			m = (g as MeshInstance3D).get_active_material(0)
		if m is ShaderMaterial and (m as ShaderMaterial).shader and (m as ShaderMaterial).shader.resource_path.contains(ad):
			if ad == "alev." and int((m as ShaderMaterial).get_shader_parameter("mode") if (m as ShaderMaterial).get_shader_parameter("mode") != null else 0) != 0:
				continue
			if en == null or g.global_position.distance_to(p) < en.global_position.distance_to(p):
				en = g
	return en

func _nokta_ekle(l: Array) -> void:
	var pl = _ch.get("player")
	var pp: Vector3 = (pl as Node3D).global_position + Vector3(0, 1.6, 0) if pl is Node3D else Vector3(0, 2, 0)
	var on: Vector3 = -(pl as Node3D).global_basis.z if pl is Node3D else Vector3.FORWARD
	for i in 3:
		l.append(["goz%d" % i, pp, pp + on.rotated(Vector3.UP, TAU / 3.0 * i) * 5.0, 65.0])
	l.append(["ust", pp + Vector3(0, 7, 0), pp + on * 14.0, 65.0])
	if _bol != "20o":
		var y := Node3D.new()
		_ch.add_child(y)
		y.global_position = pp + Vector3(0, 30, 0)
		load("res://scripts/level/kir_esya.gd").yangin(y, 0.0, 0.6, 1.2)
		l.append(["yangin1", y.global_position + Vector3(0, 0.5, 2.6), y.global_position + Vector3(0, 0.5, 0), 55.0])
		l.append(["yangin2", y.global_position + Vector3(0.6, 2.6, 0.9), y.global_position + Vector3(0, 0.3, 0), 55.0])
		var bk = load("res://scripts/level/buro_kisi.gd").new()
		_ch.add_child(bk)
		bk.set_process(false)
		bk.global_position = pp + Vector3(0, 60, 0)
		bk._huzme()
	for ad: String in ["alev.", "yangin_alevi"]:
		var g := _yer(ad)
		if g:
			var o := g.global_position
			l.append([ad.trim_suffix(".") + "_yan", o + Vector3(1.6, 0.5, 1.6), o + Vector3(0, 0.3, 0), 55.0])
			l.append([ad.trim_suffix(".") + "_ust", o + Vector3(0.35, 2.2, 0.35), o, 55.0])
	var h := _yer("buro_huzme")
	if h:
		var k: Vector3 = ((h as MeshInstance3D).material_override if (h as MeshInstance3D).material_override else (h as MeshInstance3D).get_active_material(0)).get_shader_parameter("kaydir")
		var x := h.global_transform
		l.append(["huzme1", x * (Vector3(-1.2, 1.55, 2.0) - k), x * (Vector3(2.6, 1.2, 4.4) - k), 70.0])
		l.append(["huzme2", x * (Vector3(2.4, 1.6, 5.4) - k), x * (Vector3(-0.5, 1.0, 3.0) - k), 70.0])

func _bolum(ad: String, noktalar: Array) -> void:
	_bol = ad
	await _bekle(1.0)
	_nokta_ekle(noktalar)
	var pl = _ch.get("player")
	if noktalar.size() < 2 and pl is Node3D:
		var pp := (pl as Node3D).global_position + Vector3(0, 1.6, 0)
		noktalar.append(["goz", pp, pp - (pl as Node3D).global_basis.z * 5.0, 65.0])
	_cam = Camera3D.new()
	_cam.far = 3000.0
	if pl and pl.get("camera"):
		_cam.cull_mask = pl.camera.cull_mask
		_cam.attributes = pl.camera.attributes
	get_tree().root.add_child(_cam)
	if pl is Node3D:
		(pl as Node3D).visible = false
	# malzemeler ve ışıklı eşler önce her noktada kurulsun (tarama kareye bölünür)
	for n: Array in noktalar:
		_bak(n)
		await _bekle(4.0)
	get_tree().paused = true
	Engine.time_scale = 0.0
	await _kare(20)
	_topla()
	await _koy(1)
	var a: Array = []
	var a2: Array = []
	var b: Array = []
	var c: Array = []
	await _tur(noktalar, a)
	await _tur(noktalar, a2)
	await _koy(2)
	await _tur(noktalar, b)
	await _koy(1)
	await _tur(noktalar, c)
	for i in noktalar.size():
		(a[i] as Image).save_png(D + "kare/%s_%s_A.png" % [ad, noktalar[i][0]])
		(b[i] as Image).save_png(D + "kare/%s_%s_B.png" % [ad, noktalar[i][0]])
		(c[i] as Image).save_png(D + "kare/%s_%s_C.png" % [ad, noktalar[i][0]])
		print("FARK %s %s  A-A2 %s | A-B %s | A-C %s" % [ad, noktalar[i][0], _olc(a[i], a2[i]), _olc(a[i], b[i]), _olc(a[i], c[i])])
	_cam.queue_free()

func _bak(n: Array) -> void:
	_cam.global_position = n[1]
	_cam.look_at(n[2])
	_cam.fov = n[3]
	_cam.current = true
	for e in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(e as CanvasLayer).visible = false

func _tur(noktalar: Array, l: Array) -> void:
	for n: Array in noktalar:
		_bak(n)
		await _kare(14)
		_cam.current = true
		await _kare(2)
		l.append(get_viewport().get_texture().get_image())

func _olc(x: Image, y: Image) -> String:
	var m := x.compute_image_metrics(y, false)
	return "enb=%.0f ort=%.4f" % [m["max"], m["mean"]]

# ------------------------------------------------------------ betik eşdeğerliği
func _mat_sina() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 7
	var en := 0.0
	for i in 20000:
		var gt := Transform3D(Basis.from_euler(Vector3(r.randf() * TAU, r.randf() * TAU, r.randf() * TAU)).scaled(Vector3(r.randf_range(0.5, 1.5), r.randf_range(0.5, 1.5), r.randf_range(0.5, 1.5))),
				Vector3(r.randf_range(-60, 60), r.randf_range(-3, 15), r.randf_range(-60, 60)))
		var la := AABB(Vector3(r.randf_range(-1, 0), r.randf_range(-1, 0), r.randf_range(-1, 0)), Vector3(r.randf_range(0, 2), r.randf_range(0, 2), r.randf_range(0, 2)))
		var eks := Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized()
		var p := gt.origin + Vector3(0.1, 0.2, 0.1)
		var alt := INF
		for k in 8:
			alt = minf(alt, ((gt * la.get_endpoint(k)) - p).dot(eks))
		en = maxf(en, absf(alt - ((gt * la.get_support(-(eks * gt.basis))) - p).dot(eks)))
	print("SINA dinlen 20000 kutu en buyuk fark=%.8f m" % en)

func _kod_sina() -> void:
	_ortu_sina()
	_zemin_sina()
	_kisi_sina()

func _ortu_sina() -> void:
	for o in get_tree().root.find_children("*", "", true, false):
		if not (o.has_method("_doldur") and o.has_method("_sirala") and o.get("_etkin") != null and o.get("_merkez") != null):
			continue
		var turler: Array = o.TURLER + o._mtur
		var ad := []
		var ham_ok := true
		var say := 0
		for k: Vector2i in (o._etkin as Array).slice(0, 14):
			var ham: Dictionary = o._hucre_kur(k)
			var sr: Dictionary = o._sirala(ham)
			for t: String in turler:
				var a: PackedFloat32Array = ham[t]
				var x := PackedStringArray()
				for i in a.size() / 17:
					x.append(str(a.slice(i * 17, i * 17 + 17)))
				var y := PackedStringArray()
				if sr.has(t):
					for i in (sr[t][1] as PackedFloat32Array).size():
						var q: PackedFloat32Array = (sr[t][0] as PackedFloat32Array).slice(i * 16, i * 16 + 16)
						q.append(sr[t][1][i])
						y.append(str(q))
				x.sort()
				y.sort()
				say += x.size()
				ham_ok = ham_ok and x == y
		# seyreltme: eski kural (sıra < pay, örnek örnek) ile çizilen sayı ve içerik
		var m: Vector2i = o._merkez
		o._doldur(m)
		var tut := true
		var top := 0
		for t: String in turler:
			var eski := PackedStringArray()
			for k: Vector2i in o._etkin:
				var h: Dictionary = o._hucre.get(k, {})
				if not h.has(t):
					continue
				var dd := (Vector2(k - m)).length() * float(o.HUCRE)
				var pay := 1.0 if dd < 13.0 else lerpf(0.3, 0.08, clampf((dd - 13.0) / 35.0, 0.0, 1.0))
				var tp := pay if t == "ot" else minf(1.0, pay * 2.5) if t != "birikinti" else 1.0
				if o.MODEL.has(t):
					tp = minf(1.0, pay * float(o.MODEL[t][3]))
				for i in (h[t][1] as PackedFloat32Array).size():
					if h[t][1][i] < tp:
						eski.append(str((h[t][0] as PackedFloat32Array).slice(i * 16, i * 16 + 16)))
			var mm: MultiMesh = o._mm[t] if o._mm.has(t) else o._mmm[t][0]
			var yeni := PackedStringArray()
			var bf := mm.buffer
			for i in mm.instance_count:
				yeni.append(str(bf.slice(i * 16, i * 16 + 16)))
			eski.sort()
			yeni.sort()
			top += eski.size()
			if eski.size() != yeni.size():
				tut = false
				print("SINA ortu %s eski=%d yeni=%d" % [t, eski.size(), yeni.size()])
			elif eski != yeni:
				tut = false
				print("SINA ortu %s icerik farkli" % t)
		print("SINA ortu %s: hucre dizisi ayni=%s (%d ornek) cizilen ayni=%s (%d ornek)" % [_bol, ham_ok, say, tut, top])

func _zemin_sina() -> void:
	var U: GDScript = load("res://scripts/npc/unclip.gd")
	var kok: Node = get_tree().current_scene
	var ns: Array = []
	for k in get_tree().get_nodes_in_group("persons"):
		if (k as Node3D).is_visible_in_tree():
			ns.append((k as Node3D).global_position)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var sp := (kok as Node3D).get_world_3d().direct_space_state if kok is Node3D else null
	var taban: Array = ns.duplicate()
	for p: Vector3 in taban:
		for i in 4:
			var q := p + Vector3(r.randf_range(-3, 3), 3.0, r.randf_range(-3, 3))
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q, q + Vector3.DOWN * 12.0, 1)) if sp else {}
			ns.append(h["position"] if not h.is_empty() else q - Vector3.UP * 3.0)
		var my: float = U.mesh_floor_y(kok, p, 1.5, 3.0)
		if not is_nan(my):
			ns.append(Vector3(p.x, my, p.z))
	ns = ns.slice(0, 900)
	# eski on_mesh taraması
	var stand: Array = []
	var stack: Array = [kok]
	while stack.size() > 0:
		var n: Node = stack.pop_back()
		if U._is_char(n) or (n is Node3D and not (n as Node3D).visible):
			continue
		if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
			var m := n as MeshInstance3D
			var ab := m.global_transform * m.get_aabb()
			if ab.size.x <= 40.0 and ab.size.z <= 40.0:
				stand.append([ab, m.global_transform.affine_inverse(), m.get_aabb().grow(0.02)])
		for c in n.get_children():
			stack.append(c)
	var evet := 0
	var hizli := 0
	var yanlis := 0
	var zfark := 0
	var zsay := 0
	for p: Vector3 in ns:
		var lo := p + Vector3(0, -0.04, 0)
		var hi := p + Vector3(0, 0.25, 0)
		var tam := false
		for e: Array in stand:
			var ab: AABB = e[0]
			if p.x < ab.position.x or p.x > ab.end.x or p.z < ab.position.z or p.z > ab.end.z or lo.y > ab.end.y or lo.y < ab.position.y:
				continue
			if (e[2] as AABB).has_point((e[1] as Transform3D) * lo) and not (e[2] as AABB).has_point((e[1] as Transform3D) * hi):
				tam = true
				break
		var hz: bool = U._hazir_ag_ustunde(kok, p)
		evet += int(tam)
		hizli += int(hz)
		if hz and not tam:
			yanlis += 1
		var y1: float = U.mesh_floor_y(kok, p)
		var y0 := _eski_zemin(U, p)
		zsay += int(not is_nan(y0))
		if is_nan(y0) != is_nan(y1) or (not is_nan(y0) and y0 != y1):
			zfark += 1
	print("SINA zemin %s: nokta=%d ustunde=%d kisa yol buldu=%d yanlis evet=%d | mesh_floor_y dolu=%d farkli=%d (liste %d ag, tam tarama %d ag)" % [_bol, ns.size(), evet, hizli, yanlis, zsay, zfark, U._mz_list.size(), stand.size()])

func _eski_zemin(U: GDScript, p: Vector3, up := 0.6, down := 1.2) -> float:
	var best := NAN
	var lo := p.y - down
	var hi := p.y + up
	var adaylar: Array = (U._mz_idx.get(Vector2i(floori(p.x / 2.0), floori(p.z / 2.0)), []) as Array) \
		+ (U._mz_idx_b.get(Vector2i(floori(p.x / 16.0), floori(p.z / 16.0)), []) as Array) + U._mz_buyuk
	for ei: int in adaylar:
		var e: Array = U._mz_list[ei]
		if e[1] == null or not is_instance_valid(e[1]):
			continue
		var m := e[1] as MeshInstance3D
		if m == null or not m.is_inside_tree() or m.mesh == null:
			continue
		var ab: AABB = e[0]
		if p.x < ab.position.x or p.x > ab.end.x or p.z < ab.position.z or p.z > ab.end.z or ab.end.y < lo or ab.position.y > hi:
			continue
		if not m.is_visible_in_tree() or absf(m.global_transform.basis.determinant()) < 1e-6:
			continue
		var gr: Dictionary = U._mz_izgara(m.mesh)
		if gr.is_empty():
			continue
		var inv := m.global_transform.affine_inverse()
		var a := inv * Vector3(p.x, hi, p.z)
		var b := inv * Vector3(p.x, lo, p.z)
		var faces: PackedVector3Array = gr["f"]
		var g: Dictionary = gr["g"]
		var hc: float = gr["h"]
		var h0 := Vector2i(floori(a.x / hc), floori(a.z / hc))
		var h1 := Vector2i(floori(b.x / hc), floori(b.z / hc))
		var listeler: Array = [gr["b"]]
		if g.has(h0):
			listeler.append(g[h0])
		if h1 != h0 and g.has(h1):
			listeler.append(g[h1])
		for liste: Array in listeler:
			for ti: int in liste:
				var hit = Geometry3D.segment_intersects_triangle(a, b, faces[ti * 3], faces[ti * 3 + 1], faces[ti * 3 + 2])
				if hit == null:
					continue
				var y := (m.global_transform * (hit as Vector3)).y
				if y < lo - 0.01 or y > hi + 0.01:
					continue
				if is_nan(best) or y > best:
					best = y
	return best

func _kisi_sina() -> void:
	var G: GDScript = load("res://scripts/npc/g_deri.gd")
	var n := 0
	var en := 0.0
	var ust := 0
	var vn := 0
	var ven := 0.0
	G._karin_kose.clear()
	var okuma := 0
	for g in G._hepsi:
		if not is_instance_valid(g) or g.model == null or g.skel == null or g._grest.is_empty():
			continue
		if n < 14:
			var kalca: Vector3 = g.skel.global_transform * (g._grest[g._hip_i] as Transform3D).origin
			var yan: Vector3 = g.rig.body.global_basis.x.normalized()
			var ileri: Vector3 = g.rig.body.global_basis.z.normalized()
			var kutu := AABB(kalca - Vector3(0.3, 0.05, 0.3), Vector3(0.6, 0.4, 0.6))
			var once: int = G._karin_kose.size()
			var y: float = g._karin_on("sina_hiz", kutu, yan, ileri, kalca)
			(g._karin as Dictionary).erase("sina_hiz")
			var e: float = _eski_karin(g, kutu, yan, ileri, kalca)
			okuma += G._karin_kose.size() - once
			en = maxf(en, absf(y - e))
			n += 1
		var hn = g.rig.is_alet if is_instance_valid(g.rig.is_alet) else g.rig._held
		if (hn == null or not is_instance_valid(hn)) and g.rig.elbow_r != null:
			for q in (g.rig.elbow_r as Node).get_children():
				if q is Node3D and (q as Node3D).visible and q.get_child_count() > 0 and not q.find_children("*", "MeshInstance3D", true, false).is_empty():
					hn = q
		if hn != null and is_instance_valid(hn) and vn < 12:
			var rg = g.rig
			var ea = rg.is_alet
			var eu: Vector3 = rg.is_uc
			var eg: int = rg._vr_ag
			var eo: Array = rg._vr_olcu
			rg.is_alet = hn
			rg._vr_olcu = []
			rg._vurus_uc()
			var u1: Vector3 = rg.is_uc
			var hb: Basis = hn.basis
			hn.rotate_x(0.7)
			rg.is_uc = u1
			rg._vurus_uc()
			var u2: Vector3 = rg.is_uc
			ust += int(rg._vr_olcu.size() > 0)
			rg._vr_olcu = []
			rg._vurus_uc()
			ven = maxf(ven, maxf((rg.is_uc as Vector3).distance_to(u2), u1.distance_to(u2)))
			hn.basis = hb
			rg.is_alet = ea
			rg.is_uc = eu
			rg._vr_ag = eg
			rg._vr_olcu = eo
			vn += 1
	print("SINA kisi %s: karin %d kisi en buyuk fark=%.8f m, ag okuma eski=%d kisi yeni=%d ag | vurus ucu %d esya en buyuk fark=%.8f m" % [_bol, n, en, n, okuma, vn, ven])

func _eski_karin(g, kutu: AABB, yan: Vector3, ileri: Vector3, kalca: Vector3) -> float:
	var skel: Skeleton3D = g.skel
	var gx := skel.global_transform
	var en := -INF
	var y0 := kutu.position.y + 0.04
	var y1 := kutu.end.y - 0.04
	for c in skel.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		if mi.mesh == null or mi.skin == null or not mi.visible:
			continue
		var skin := mi.skin
		var bx: Array = []
		for b in skin.get_bind_count():
			var bi := skin.get_bind_bone(b)
			if bi < 0:
				bi = skel.find_bone(skin.get_bind_name(b))
			bx.append(gx * skel.get_bone_global_rest(maxi(bi, 0)) * skin.get_bind_pose(b))
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			if arr.size() <= Mesh.ARRAY_VERTEX or not (arr[Mesh.ARRAY_VERTEX] is PackedVector3Array):
				continue
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var bo: PackedInt32Array = arr[Mesh.ARRAY_BONES]
			var we: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
			var bpv := bo.size() / maxi(v.size(), 1)
			if bpv == 0:
				continue
			for k in v.size():
				var en_j := 0
				for j in bpv:
					if we[k * bpv + j] > we[k * bpv + en_j]:
						en_j = j
				var w: Vector3 = (bx[bo[k * bpv + en_j]] as Transform3D) * v[k]
				if w.y < y0 or w.y > y1 or absf((w - kalca).dot(yan)) > 0.14:
					continue
				en = maxf(en, (w - kalca).dot(ileri))
	return en if en > -INF else -1.0
