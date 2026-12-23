extends Node3D
## SEMT kare aracı (yazan S1; S2 ve S3 aynı aracı kendi kamera dosyasıyla kullanır). Kameralar dosyadan, SABİT; hepsi tek açılışta.
##   xvfb-run … godot --rendering-driver opengl3 --resolution 1920x1080 --path . res://tests/_ist/semt_kare.tscn -- \
##     kamera=res://docs/_kanit_semt/s1/kamera.json out=/klasör [sec=mese_carsisi_g1,…] [isik=gunduz|aksam|gece] [kisi=1] [--semt=…]
##   durgun=1 gölgelendirici saati durur (kuş, ağaç kıpırdamaz), yürüyen kişi ve hayvan kurulmaz: iki koşunun karesi bayt bayt karşılaştırılabilir
##   pay=1    her karenin çizim ve üçgen dökümü: SEMTPAY <ad> <öbek> cizim= ucgen= golge=<üçgen> (kendi hesabı; ± %5)
##   deney=<json>  zemin ayarı denemesi: [{"ad": "a", "mal": {"zemin|sokak": {"cakil_pay": 0.15}}}] her karede sırayla uygulanır, <ad>_<ışık>_a.jpg
##   aday=1   kamera ara: her kamera satırının (e, n) çevresinde göz hizası adaylarını dener, seçileni KAMERA satırı olarak basar
## kamera.json: [{"ad": "mese_carsisi_g1", "semt": "Mese çarşısı", "e", "n", "yon" (pusula °), "egim" (°, + yukarı), "goz" (m, zeminden; 1,65), "fov"}]
## Kare adı: <ad>_<ışık>.jpg. Satır: SEMTKARE <ad> cizim= ucgen= ms=
const GD := preload("res://scripts/world/ist/gorsel_dil.gd")
var cam: Camera3D
var dunya: Node3D
var hy
var arg := {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() == 2 else "1"
	if arg.has("durgun"):
		# gölgelendirici saati (TIME) hep 0'a sarar; oyun saati işler, çünkü hücre yükleyicileri ona bakar
		ProjectSettings.set_setting("rendering/limits/time/time_rollover_secs", 0.000001)
	cam = Camera3D.new()
	cam.far = 30000.0
	cam.near = 0.1
	add_child(cam)
	cam.current = true
	cam.global_position = _y3(IstGeo.w2(-760, 0), 40.0)
	var t0 := Time.get_ticks_msec()
	IstDunya.butce_us = 250000
	IstSehir.on_pisirme = false
	dunya = IstDunya.build(self, String(arg.get("isik", "gunduz")) == "gece", cam.global_position)
	dunya.izle = cam
	if arg.has("kisi"):
		hy = IstHayatYakin.attach(dunya, cam, String(arg.get("isik", "gunduz")) == "gece")
	if arg.has("durgun"):
		for n in dunya.find_children("CityLife", "", true, false) + find_children("CityLife", "", true, false):
			n.queue_free()                       # yürüyenler oyun saatiyle gezer: iki koşuda aynı yerde durmaz
	print("SEMTKARE yukleme_ms=%d" % (Time.get_ticks_msec() - t0))
	if arg.has("oge"):                       # eserlerin v2'deki yeri: gerçek (e, n), dönüş, ölçek, yarıçap, zemin
		var o: Array = []
		for it: Dictionary in IstSehir.active.items:
			var p: Vector3 = it["pos"]
			var r := IstGeo.real(p.x, p.z)
			o.append({"id": it["id"], "mod": it.get("mod", ""), "e": snappedf(r.x, 0.1), "n": snappedf(r.y, 0.1), "y": snappedf(p.y, 0.01), "yaw": snappedf(rad_to_deg(float(it.get("yaw", 0.0))), 0.1),
				"k": it.get("k", 1.0), "r": snappedf(float(it["r"]), 0.1), "hat": it.get("hat", "")})
		var f := FileAccess.open(arg["oge"], FileAccess.WRITE)
		f.store_string(JSON.stringify(o, "", false))
		f.close()
	_calis.call_deferred()


func _y3(p: Vector2, h: float) -> Vector3:
	return Vector3(p.x, maxf(IstGeo.h(p.x, p.y), 0.0) + h, p.y)


static func _pus2(yon: float) -> Vector2:          # pusula derecesi → (x, z)
	return Vector2(sin(deg_to_rad(yon)), -cos(deg_to_rad(yon)))


func _koy(k: Dictionary) -> void:
	cam.fov = float(k.get("fov", 70.0))
	var p := IstGeo.w2(float(k["e"]), float(k["n"]))
	cam.global_position = _y3(p, float(k.get("goz", 1.65)))
	var d := _pus2(float(k["yon"]))
	cam.look_at(cam.global_position + Vector3(d.x, tan(deg_to_rad(float(k.get("egim", 0.0)))), d.y) * 10.0, Vector3.UP)


func _calis() -> void:
	await get_tree().process_frame
	var isik := String(arg.get("isik", "gunduz"))
	if isik == "aksam":
		_aksam()
	var l: Array = JSON.parse_string(FileAccess.get_file_as_string(arg["kamera"]))
	var sec: Array = Array(String(arg.get("sec", "")).split(",", false))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(String(arg["out"])))
	for k: Dictionary in l:
		if not sec.is_empty() and not sec.any(func(s: String) -> bool: return s == k["ad"] or String(k["ad"]).begins_with(s + "_")):
			continue
		var y := String(arg["out"]).path_join("%s_%s.jpg" % [k["ad"], isik])
		if FileAccess.file_exists(y):
			continue
		if arg.has("aday"):
			_aday(k)
			continue
		_koy(k)
		if hy != null:
			hy.kapat(true)
			hy.kapat(false)
			hy._ilk = 6.0
		await _cek(k, y)
	print("SEMTKARE BITTI")
	get_tree().quit(0)


## Akşam: gündüz kurulumunun güneşi ve göğü P5'in akşam satırına çekilir (IstDunya'nın akşam kipi yok)
func _aksam() -> void:
	var we := find_children("*", "WorldEnvironment", true, false)
	var g := find_children("*", "DirectionalLight3D", true, false)
	preload("res://scripts/world/ist/ist3d_gun.gd").ortama("aksam", we[0] if not we.is_empty() else null, g[0] if not g.is_empty() else null)


## Göz hizası kamerası ara: (e, n) çevresinde 60 m, sokak hücresi, ışın yelpazesiyle önü açık olan; dönen k değişir
func _aday(k: Dictionary) -> void:
	if float(k.get("goz", 1.65)) > 5.0:
		return
	var sk := IstSehir.sokak
	var c := IstGeo.w2(float(k["e"]), float(k["n"]))
	var yon := _pus2(float(k["yon"]))
	var cand: Array = []
	for i in range(-7, 8):
		for j in range(-7, 8):
			var q := c + Vector2(i, j) * 3.0
			if IstGeo.su(q.x, q.y) or not (sk.cell(q.x, q.y) in [0, 1, 5]):
				continue
			for a in range(-40, 41, 10):
				var d := yon.rotated(deg_to_rad(a))
				var gor := 0.0
				while gor < 50.0 and sk.cell(q.x + d.x * (gor + 2.0), q.y + d.y * (gor + 2.0)) in [0, 1, 5]:
					gor += 2.0
				if gor >= 8.0:
					cand.append([q, d, minf(gor, 30.0) / 30.0 - q.distance_to(c) / 60.0 - absf(a) / 120.0])
	cand.sort_custom(func(a, b): return a[2] > b[2])
	# ışınlar sokak ızgarasında yürür (ev, duvar, eser hücresi kapalıdır): çarpışmanın yüklenmesini beklemez
	var en := -INF
	for i in mini(cand.size(), 400):
		var q: Vector2 = cand[i][0]
		var d: Vector2 = cand[i][1]
		var top := 0.0
		var az := 99.0
		for y: float in [-28.0, -14.0, 0.0, 14.0, 28.0]:
			var dd := d.rotated(deg_to_rad(y))
			var L := 0.0
			while L < 40.0 and sk.cell(q.x + dd.x * (L + 0.5), q.y + dd.y * (L + 0.5)) in [0, 1, 5]:
				L += 0.5
			top += L
			az = minf(az, L)
		var pu: float = top / 5.0 + (0.0 if az > 2.0 else -20.0) + float(cand[i][2]) * 10.0
		if pu > en:
			en = pu
			var r := IstGeo.real(q.x, q.y)
			k["e"] = snappedf(r.x, 0.1)
			k["n"] = snappedf(r.y, 0.1)
			k["yon"] = snappedf(fposmod(rad_to_deg(atan2(d.x, -d.y)), 360.0), 0.1)
	if cand.is_empty():
		k["ADAYSIZ"] = true
	print("KAMERA ", JSON.stringify(k))


func _bekle(tam: bool) -> void:
	RenderingServer.render_loop_enabled = false      # yazılımla çizim pahalı: beklerken çizme
	IstDunya.butce_us = 3000000
	for i in (3 if tam else 1):
		await get_tree().process_frame
	var s := IstSehir.active
	var t0 := Time.get_ticks_msec()
	var tur := 0
	while Time.get_ticks_msec() - t0 < 45000:
		tur += 1
		var bos: bool = int(dunya.olcum()["isler"]) == 0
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
	if tam:
		for i in 70:                                  # kitin ışık izleyicisi saniyede bir bakar; başsız çizimde kareler hızlı geçer
			await get_tree().process_frame
		if GD.aktif != null:
			GD.aktif.bitir()
		await get_tree().process_frame


func _cek(k: Dictionary, y: String) -> void:
	var t0 := Time.get_ticks_msec()
	await _bekle(true)
	for n in get_tree().root.find_children("SemtIsik", "Node", true, false):
		n._t = 0.0
		n._process(1.1)
	IstDunya.butce_us = 2000
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	if y.get_extension() == "png" or arg.has("png"):
		img.save_png(y.get_basename() + ".png")
	else:
		img.save_jpg(y, 0.88)
	print("SEMTKARE %s cizim=%d ucgen=%d ms=%d kisi=%d" % [y.get_file(), dc, pr, Time.get_ticks_msec() - t0, hy.active_list().size() if hy != null else -1])
	if arg.has("pay"):
		_pay(String(k["ad"]))
	if arg.has("deney"):
		await _deney(y)


func _deney(y: String) -> void:
	var Kit := preload("res://scripts/world/ist/semt/semt_kit.gd")
	for d: Dictionary in JSON.parse_string(FileAccess.get_file_as_string(arg["deney"])):
		var eski: Array = []
		for a: String in d["mal"]:
			var m: ShaderMaterial = Kit._dis.get(a, Kit._mal.get(a))
			if m == null:
				print("DENEY YOK ", a, " ", Kit._dis.keys(), Kit._mal.keys())
				continue
			for u: String in d["mal"][a]:
				var v: Variant = d["mal"][a][u]
				eski.append([m, u, m.get_shader_parameter(u)])
				m.set_shader_parameter(u, Color(v) if v is String else v)
		await RenderingServer.frame_post_draw
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg("%s_%s.jpg" % [y.get_basename(), d["ad"]], 0.88)
		for e: Array in eski:
			(e[0] as ShaderMaterial).set_shader_parameter(e[1], e[2])


var _uc := {}                 # ağ → üçgen sayısı

func _ucgen(m: Mesh) -> int:
	if m == null:
		return 0
	if not _uc.has(m):
		var n := 0
		if m is ArrayMesh:
			for i in m.get_surface_count():
				var ix := (m as ArrayMesh).surface_get_array_index_len(i)
				n += (ix if ix > 0 else (m as ArrayMesh).surface_get_array_len(i)) / 3
		else:
			n = m.get_faces().size() / 3
		_uc[m] = n
	return _uc[m]


## Öbek: dünyanın altındaki ilk üç düğüm adı (sayılar atılır) + çoklu ağda parçanın adı
func _pay(ad: String) -> void:
	var pl := cam.get_frustum()
	var g := {}
	var golge_m := 0.0
	for l in find_children("*", "DirectionalLight3D", true, false):
		if (l as DirectionalLight3D).shadow_enabled:
			golge_m = maxf(golge_m, (l as DirectionalLight3D).directional_shadow_max_distance)
	var rx := RegEx.create_from_string("[@0-9_\\-]+")
	for n: GeometryInstance3D in get_tree().root.find_children("*", "GeometryInstance3D", true, false):
		if not n.is_visible_in_tree() or n.layers & cam.cull_mask == 0:
			continue
		var uc := 0
		var yuz := 1
		var pa := ""
		if n is MultiMeshInstance3D and n.multimesh != null and n.multimesh.mesh != null:
			var mm: MultiMesh = n.multimesh
			uc = _ucgen(mm.mesh) * (mm.visible_instance_count if mm.visible_instance_count >= 0 else mm.instance_count)
			yuz = mm.mesh.get_surface_count()
			pa = mm.mesh.resource_path.get_file().get_basename() if mm.mesh.resource_path != "" else mm.mesh.resource_name
		elif n is MeshInstance3D and n.mesh != null:
			uc = _ucgen(n.mesh)
			yuz = n.mesh.get_surface_count()
		if uc == 0:
			continue
		var kt := n.global_transform * n.get_aabb()
		var d := kt.get_center().distance_to(cam.global_position)
		if (n.visibility_range_end > 0.0 and d > n.visibility_range_end) or d < n.visibility_range_begin:
			continue
		var icinde := true
		for q: Plane in pl:
			if q.distance_to(kt.get_support(-q.normal)) > 0.0:
				icinde = false
				break
		var ad2: Array = []
		var u: Node = n
		while u != null and u != dunya and u != self:
			ad2.push_front(rx.sub(String(u.name), "", true))
			u = u.get_parent()
		var an := "/".join(ad2.slice(0, 3)) + ("|" + pa if pa != "" else "")
		if not g.has(an):
			g[an] = [0, 0, 0]
		if icinde and n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
			g[an][0] += yuz
			g[an][1] += uc
		if n.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF and d - kt.size.length() * 0.5 < golge_m:
			g[an][2] += uc
	var a := g.keys()
	a.sort_custom(func(x, y): return g[x][1] + g[x][2] > g[y][1] + g[y][2])
	var t := [0, 0, 0]
	for x in a:
		for i in 3:
			t[i] += g[x][i]
	print("SEMTPAY %s TOPLAM cizim=%d ucgen=%d golge=%d (gölge %d m)" % [ad, t[0], t[1], t[2], golge_m])
	for x in a.slice(0, int(arg["pay"]) if int(arg["pay"]) > 1 else 18):
		print("SEMTPAY %s %s cizim=%d ucgen=%d golge=%d" % [ad, x, g[x][0], g[x][1], g[x][2]])
