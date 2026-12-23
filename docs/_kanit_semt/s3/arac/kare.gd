extends Node3D
## S3 kare aracı: v2 şehrini bir kez kurar, kamera.json'daki bütün kameraları sırayla gezer (kaynağı: girdi/arac/semt_kare.gd).
##   docs/_kanit_semt/s3/arac/kos.sh kamera=docs/_kanit_semt/s3/kamera.json out=KLASÖR [sec=uskudar,studios] [kare=g1,t60]
##       [isik=gunduz,aksam | isik=gece] [en=1920] [ozel=uskudar,kiz_kulesi] [kit=DOSYA] [ustune=1] [say=1]
## isik=gece dünyayı gece kurar (pencere, kandil): gündüz/akşam ile ayrı koşu. ozel: semt/ozel_<ad>.gd kur() çağrılır (kanca bağlanmadan sınama).
## kamera.json: {"<semt>": {"<kare>": {"goz": [e, n, h], "bak": [e, n, h], "fov": 70}}}  e, n gerçek metre; h zeminin (suda 0'ın) üstü, oyun metresi.
const GD := preload("res://scripts/world/ist/gorsel_dil.gd")
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
const SEMT := "res://scripts/world/ist/semt/"
var cam: Camera3D
var dunya: Node3D
var ay := {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			ay[kv[0]] = kv[1]
	if ay.has("kit"):
		var K: GDScript = load(ay["kit"])
		load(SEMT + "ozel_s3.gd").set("kit", K)
	get_window().size = Vector2i(int(ay.get("en", "1920")), int(ay.get("en", "1920")) * 9 / 16)
	cam = Camera3D.new()
	cam.far = 40000.0
	cam.near = 0.1
	cam.fov = 70.0
	add_child(cam)
	cam.current = true
	cam.global_position = _yer([2900, 1900, 40.0])
	var t0 := Time.get_ticks_msec()
	IstDunya.butce_us = 250000
	IstSehir.on_pisirme = false
	dunya = IstDunya.build(self, ay.get("isik", "gunduz") == "gece", cam.global_position)
	dunya.izle = cam
	for ad: String in String(ay.get("ozel", "")).split(",", false):
		var kok := Node3D.new()
		kok.name = "Ozel_" + ad
		dunya.add_child(kok)
		var t1 := Time.get_ticks_msec()
		load(SEMT + "ozel_%s.gd" % ad).call("kur", kok, "kare")
		print("S3KARE ozel=%s ms=%d dugum=%d" % [ad, Time.get_ticks_msec() - t1, kok.find_children("*", "GeometryInstance3D", true, false).size()])
	print("S3KARE yukleme_ms=%d" % (Time.get_ticks_msec() - t0))
	_calis.call_deferred()


func _yer(q: Array) -> Vector3:
	var p := IstGeo.w2(float(q[0]), float(q[1]))
	return Vector3(p.x, maxf(IstGeo.h(p.x, p.y), 0.0) + float(q[2]), p.y)


## Işık: P5'in kilitli tablosu; gündüz güneşi KARAR 7 (−46, 130 · 2,46). Pusu dünya kendi _pus'uyla yazar.
func _isik(kip: String) -> void:
	var we: WorldEnvironment = dunya.find_child("Gok", true, false)
	Gun.ortama(kip, we, dunya._sun)
	we.environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	if kip == "gunduz":
		dunya._sun.rotation_degrees = Vector3(-46, 130, 0)
	dunya._sun.directional_shadow_max_distance = 400.0
	we.environment.glow_enabled = true
	we.environment.adjustment_enabled = true
	dunya._pus_y = INF
	var S: Variant = load(SEMT + "ozel_s3.gd") if ResourceLoader.exists(SEMT + "ozel_s3.gd") else null
	if S != null:
		(S as GDScript).call("isik", kip)


func _calis() -> void:
	await get_tree().process_frame
	var out: String = ay["out"]
	DirAccess.make_dir_recursive_absolute(out)
	var K: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ay["kamera"]))
	var sec := String(ay.get("sec", "")).split(",", false)
	var kare := String(ay.get("kare", "")).split(",", false)
	for semt: String in K:
		if not sec.is_empty() and not semt in sec:
			continue
		for k: String in K[semt]:
			if not kare.is_empty() and not k in kare:
				continue
			var q: Variant = K[semt][k]
			if not q is Dictionary:
				continue
			cam.fov = float(q.get("fov", 70.0))
			cam.global_position = _yer(q["goz"])
			cam.look_at(_yer(q["bak"]), Vector3.UP)
			var hazir := false
			for kip: String in String(ay.get("isik", "gunduz")).split(","):
				var yol := out.path_join("%s_%s_%s.jpg" % [semt, k, kip])
				if FileAccess.file_exists(yol) and not ay.has("ustune"):
					continue
				if not hazir:
					await _bekle()
					hazir = true
				_isik(kip)
				await _cek(yol)
	print("S3KARE BITTI")
	get_tree().quit(0)


func _bekle() -> void:
	RenderingServer.render_loop_enabled = false      # yazılımla çizim pahalı: akış beklenirken çizme
	IstDunya.butce_us = 3000000
	for i in 3:
		await get_tree().process_frame
	var s := IstSehir.active
	var t0 := Time.get_ticks_msec()
	var tur := 0
	while Time.get_ticks_msec() - t0 < 60000:
		tur += 1
		var bos := int(dunya.olcum()["isler"]) == 0
		s._last_cam = Vector3.INF
		for k in 400:
			s._process(0.0)
			if s._queue.is_empty():
				break
		bos = bos and s._queue.is_empty()
		for y in get_tree().root.find_children("*", "IstOrdugahYonetici", true, false):
			y.butce_us = 400000
			if not y.kuyruk.is_empty() and tur < 12:
				bos = false
		if bos:
			break
		await get_tree().process_frame
	for i in 6:
		await get_tree().process_frame
	if GD.aktif != null:
		GD.aktif.bitir()
	await get_tree().process_frame
	IstDunya.butce_us = 2000


func _cek(yol: String) -> void:
	var t0 := Time.get_ticks_msec()
	RenderingServer.render_loop_enabled = true
	await RenderingServer.frame_post_draw
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	var img := get_viewport().get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.save_jpg(yol, 0.88)
	RenderingServer.render_loop_enabled = false
	print("S3KARE %s cizim=%d ucgen=%d ms=%d konum=%s" % [yol.get_file(), dc, pr, Time.get_ticks_msec() - t0, cam.global_position])
