extends Node3D
## Semt kareleri (salt okuma aracı): -- liste=DOSYA out=KLASÖR [sec=a,b] [kip=goz,tepe] [yok=eski.json]
## liste satırı: ad|e|n|yon|tur|mah   tur: ic (sokak) | hedef (açık alan, merkeze bak) | koy (sokaksız köy) | su (kıyıdan/denizden)
const GD := preload("res://scripts/world/ist/gorsel_dil.gd")
var cam: Camera3D
var dunya: Node3D
var hy
var liste := ""
var out := ""
var sec: Array = []
var kipler: Array = ["goz", "tepe"]
var evler: PackedVector2Array = []       # karşı kıyı evleri
var engel: PackedVector2Array = []       # karşı kıyı ağaç + ev

func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		match kv[0]:
			"liste": liste = kv[1]
			"out": out = kv[1]
			"sec": sec = Array(kv[1].split(","))
			"kip": kipler = Array(kv[1].split(","))
	cam = Camera3D.new()
	cam.far = 30000.0
	cam.near = 0.1
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	cam.global_position = _y3(IstGeo.w2(-560, 1700), 40.0)
	var t0 := Time.get_ticks_msec()
	IstDunya.butce_us = 250000
	IstSehir.on_pisirme = false
	dunya = IstDunya.build(self, false, cam.global_position)
	dunya.izle = cam
	if OS.has_environment("SEMT_KISI"):
		hy = IstHayatYakin.attach(dunya, cam, false)
	print("SEMT yukleme_ms=%d" % (Time.get_ticks_msec() - t0))
	for n in dunya.get_children():
		if n is MultiMeshInstance3D and String(n.name).begins_with("Karsi_"):
			var t := String(n.name).get_slice("_", 1)
			if t in ["ev", "agac", "servi"]:
				var mm: MultiMesh = n.multimesh
				for k in mm.instance_count:
					var o := mm.get_instance_transform(k).origin
					engel.append(Vector2(o.x, o.z))
					if t == "ev":
						evler.append(Vector2(o.x, o.z))
	print("SEMT karsi ev=%d engel=%d" % [evler.size(), engel.size()])
	_calis.call_deferred()

func _y3(p: Vector2, h: float) -> Vector3:
	return Vector3(p.x, maxf(IstGeo.h(p.x, p.y), 0.0) + h, p.y)

func _pus2(yon: float) -> Vector2:          # pusula derecesi → (x, z)
	return Vector2(sin(deg_to_rad(yon)), -cos(deg_to_rad(yon)))

func _calis() -> void:
	await get_tree().process_frame
	var f := FileAccess.open(liste, FileAccess.READ)
	while not f.eof_reached():
		var s := f.get_line().strip_edges()
		if s == "" or s.begins_with("#"):
			continue
		var p := s.split("|")
		if not sec.is_empty() and not p[0] in sec:
			continue
		var c := IstGeo.w2(float(p[1]), float(p[2]))
		var yon := _pus2(float(p[3]))
		if "goz" in kipler and not FileAccess.file_exists(out.path_join(p[0] + "_goz.jpg")):
			var adaylar: Array = []
			match p[4]:
				"ic": adaylar = _ic(c, p[5], yon)
				"yakin": adaylar = _ic(c, p[5], yon, 60.0)
				"hedef": adaylar = _hedef(c, float(p[5]), yon)
				"koy": adaylar = _koy(c, float(p[5]))
				"su": adaylar = [[c - yon * float(p[5]), yon, 0.0]]
			await _goz(p[0], adaylar)
		if "tepe" in kipler:
			var e := c - yon * 90.0
			var yy := maxf(maxf(IstGeo.h(c.x, c.y), IstGeo.h(e.x, e.y)), 0.0) + 60.0
			cam.global_position = Vector3(e.x, yy, e.y)
			cam.look_at(_y3(c, 4.0), Vector3.UP)
			await _cek(p[0] + "_tepe", "")
		if OS.has_environment("SEMT_TANI"):
			var n := 0
			for g in IstSehir.active.get_children():
				if g is GeometryInstance3D and g.visibility_range_begin > 0.0 and g.visibility_range_begin <= IstSehir.NEAR:
					g.visibility_range_begin = 0.0
					n += 1
			await _cek(p[0] + "_tepe_lodsuz", "acilan=%d" % n)
			for g in IstSehir.active.get_children():
				if g is GeometryInstance3D and g.visibility_range_begin == 0.0 and g.visibility_range_end == IstSehir.MID:
					g.visibility_range_begin = IstSehir.NEAR
	print("SEMT BITTI")
	get_tree().quit(0)

func _ic(c: Vector2, mah: String, yon: Vector2, enc := 190.0) -> Array:
	var sk := IstSehir.sokak
	var cand: Array = []
	var ev: Array = []
	for h: Dictionary in sk.houses:
		if (h["c"] as Vector2).distance_to(c) < 240.0:
			ev.append(h["c"])
	for s: Dictionary in sk.streets:
		var pl: PackedVector2Array = s["pts"]
		for i in pl.size() - 1:
			var L := pl[i].distance_to(pl[i + 1])
			if L < 0.5:
				continue
			var d := (pl[i + 1] - pl[i]) / L
			for k in maxi(1, int(L / 5.0)):
				var q := pl[i] + d * (k * 5.0 + 1.0)
				var uz := q.distance_to(c)
				if uz > enc or IstGeo.su(q.x, q.y):
					continue
				var m := IstGeo.mahalle(q.x, q.y)
				var uy := String(m["ad"]).contains(mah)
				if not uy and uz > 60.0:
					continue
				for sg: float in [1.0, -1.0]:
					var dd: Vector2 = d * sg
					var gor := 0.0
					while gor < 40.0:
						var r := q + dd * (gor + 2.0)
						if not (sk.cell(r.x, r.y) in [0, 1]):
							break
						gor += 2.0
					if gor < 8.0:
						continue
					var n := 0
					for e: Vector2 in ev:
						var v := e - q
						var l := v.length()
						if l > 5.0 and l < 60.0 and v.dot(dd) > l * 0.78:
							n += 1
					var puan := minf(gor, 30.0) / 30.0 + minf(n, 14) / 14.0 - uz / 130.0 + (0.6 if uy else 0.0) + 0.15 * dd.dot(yon)
					cand.append([q, dd, puan, String(m["ad"]), String(s["tur"])])
	cand.sort_custom(func(a, b): return a[2] > b[2])
	return _seyrelt(cand)

func _seyrelt(cand: Array) -> Array:
	var o: Array = []
	for a in cand:
		var uz := true
		for b in o:
			if (a[0] as Vector2).distance_to(b[0]) < 12.0:
				uz = false
				break
		if uz:
			o.append(a)
		if o.size() >= 6:
			break
	return o

func _hedef(c: Vector2, r: float, yon: Vector2) -> Array:
	var sk := IstSehir.sokak
	var cand: Array = []
	for i in 24:
		var dv := Vector2.from_angle(i * TAU / 24.0)
		for rr: float in [r, r * 0.8, r * 1.2]:
			var q := c - dv * rr
			if IstGeo.su(q.x, q.y) or not (sk.cell(q.x, q.y) in [0, 1, 5]):
				continue
			var gor := 0.0
			while gor < rr:
				var t := q + dv * (gor + 2.0)
				if not (sk.cell(t.x, t.y) in [0, 1, 5]):
					break
				gor += 2.0
			cand.append([q, dv, gor / rr + 0.5 * dv.dot(yon) + (0.3 if sk.cell(q.x, q.y) == 1 else 0.0), "", "hedef"])
	cand.sort_custom(func(a, b): return a[2] > b[2])
	return _seyrelt(cand)

func _koy(c: Vector2, r: float) -> Array:
	var ev: Array = []
	var en: Array = []
	for e in evler:
		if e.distance_to(c) < r + 60.0:
			ev.append(e)
	for e in engel:
		if e.distance_to(c) < r + 60.0:
			en.append(e)
	var cand: Array = []
	var a := -r
	while a <= r:
		var b := -r
		while b <= r:
			var q := c + Vector2(a, b)
			b += 9.0
			if IstGeo.su(q.x, q.y):
				continue
			var yk := INF
			for e: Vector2 in en:
				yk = minf(yk, e.distance_to(q))
			if yk < 12.0:
				continue
			for i in 12:
				var dv := Vector2.from_angle(i * TAU / 12.0)
				var n := 0.0
				for e: Vector2 in ev:
					var v := e - q
					var l := v.length()
					if l < 80.0 and v.dot(dv) > l * 0.85:
						n += 1.0 if l < 40.0 else 0.4
				cand.append([q, dv, n - q.distance_to(c) / 100.0, "", "koy"])
		a += 9.0
	cand.sort_custom(func(x, y): return x[2] > y[2])
	return _seyrelt(cand)

func _goz(ad: String, adaylar: Array) -> void:
	if adaylar.is_empty():
		print("SEMT %s ADAY YOK" % ad)
		return
	var uzay := get_world_3d().direct_space_state
	var sec_i := 0
	var en_iyi := -1.0
	for i in mini(adaylar.size(), 5):
		var a: Array = adaylar[i]
		_goz_koy(a)
		await _bekle(false)
		await get_tree().physics_frame
		# yelpaze ışınları: önü ne kadar açık
		var top := 0.0
		var en_az := 99.0
		for y: float in [-24.0, -12.0, 0.0, 12.0, 24.0]:
			for eg: float in [-1.0, 6.0]:
				var d := -cam.global_basis.z.rotated(Vector3.UP, deg_to_rad(y))
				d = (d + Vector3(0, tan(deg_to_rad(eg)), 0)).normalized()
				var h := uzay.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position + d * 40.0))
				var l := 40.0 if h.is_empty() else cam.global_position.distance_to(h["position"])
				top += l
				en_az = minf(en_az, l)
		var q := top / 10.0 + (0.0 if en_az > 2.0 else -20.0) - i * 1.5
		if i == 0 and top / 10.0 > 14.0 and en_az > 2.5:
			sec_i = 0
			break
		if q > en_iyi or i == 0:
			en_iyi = q
			sec_i = i
	var s: Array = adaylar[sec_i]
	_goz_koy(s)
	if hy != null:
		hy.kapat(true)
		hy.kapat(false)
		hy._ilk = 6.0
	await _bekle(true)
	var r := IstGeo.real(s[0].x, s[0].y)
	await _cek(ad + "_goz", "aday=%d gercek=(%.0f,%.0f) yer=%s tur=%s" % [sec_i, r.x, r.y, s[3] if s.size() > 3 else "", s[4] if s.size() > 4 else ""])

func _goz_koy(a: Array) -> void:
	var q: Vector2 = a[0]
	var d: Vector2 = a[1]
	cam.global_position = _y3(q, 1.65)
	# yokuşta bakış eğimi zemini izler (en çok ±10°)
	var ile := _y3(q + d * 16.0, 1.65)
	var eg := clampf((ile.y - cam.global_position.y) / 16.0, -0.17, 0.17)
	cam.look_at(cam.global_position + Vector3(d.x, eg + 0.03, d.y) * 10.0, Vector3.UP)

func _bekle(tam: bool) -> void:
	RenderingServer.render_loop_enabled = false      # yazılımla çizim kare başına ~20 sn: beklerken çizme
	IstDunya.butce_us = 3000000
	for i in (3 if tam else 1):
		await get_tree().process_frame
	var s := IstSehir.active
	var t0 := Time.get_ticks_msec()
	var tur := 0
	while Time.get_ticks_msec() - t0 < 45000:
		tur += 1
		var bos := true
		if int(dunya.olcum()["isler"]) > 0:
			bos = false
		s._last_cam = Vector3.INF
		for k in 400:
			s._process(0.0)
			if s._queue.is_empty():
				break
		if not s._queue.is_empty():
			bos = false
		for y in get_tree().root.find_children("*", "IstOrdugahYonetici", true, false):
			y.butce_us = 400000
			if not y.kuyruk.is_empty() and tur < 12:
				bos = false
		if bos:
			break
		await get_tree().process_frame
	if Time.get_ticks_msec() - t0 > 8000:
		print("SEMT yavas bekle ms=%d tur=%d sehir_q=%d isler=%d mem=%.0f" % [Time.get_ticks_msec() - t0, tur, s._queue.size(), int(dunya.olcum()["isler"]), OS.get_static_memory_usage() / 1e6])
	if tam:
		for i in 6:
			await get_tree().process_frame
		if GD.aktif != null:
			GD.aktif.bitir()
		await get_tree().process_frame

func _cek(ad: String, ek: String) -> void:
	if FileAccess.file_exists(out.path_join(ad + ".jpg")):
		return
	var t0 := Time.get_ticks_msec()
	await _bekle(true)
	IstDunya.butce_us = 2000
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if img.get_width() != 960:
		img.resize(960, 540, Image.INTERPOLATE_LANCZOS)
	if OS.has_environment("SEMT_EV"):
		var f := FileAccess.open(out.path_join(ad + ".json"), FileAccess.WRITE)
		var o: Array = []
		for h: Dictionary in IstSehir.sokak.houses:
			var c: Vector2 = h["c"]
			var p := _y3(c, 2.5)
			if p.distance_to(cam.global_position) < 260.0 and cam.is_position_in_frustum(p):
				var q := cam.unproject_position(p)
				o.append([q.x, q.y, p.distance_to(cam.global_position), IstEvModel.model_mi("ev|%d|%s" % [int(h["v"]), String(h["tip"])])])
		var it2: Array = []
		var m := cam.global_position - cam.global_basis.z * 95.0
		for it: Dictionary in IstSehir.active.items:
			var ip: Vector3 = it["pos"]
			if Vector2(ip.x - m.x, ip.z - m.z).length() < float(it["r"]) + 70.0:
				it2.append([String(it["id"]), float(it["r"]), Vector2(ip.x - m.x, ip.z - m.z).length()])
		f.store_string(JSON.stringify({"ev": o, "oge": it2}))
		f.close()
	img.save_jpg(out.path_join(ad + ".jpg"), 0.87)
	print("SEMT KARE %s cizim=%d ucgen=%d ms=%d konum=%s %s kisi=%d" % [ad, dc, pr, Time.get_ticks_msec() - t0, cam.global_position, ek, hy.active_list().size() if hy != null else -1])
