extends Node
## S2 çekim aracı: bütün kameralar tek açılışta. Çalıştırma: arac/cek.sh
##   -- kamera=kamera.json out=KLASÖR grup=v2|39o|10g|… [isik=gunduz,aksam,gece] [sec=petrion,galata] [kare=g1,t60] [yeni=dizim.gd] [aday=1] [oy=0.5]
## grup=v2: IstDunya (v2 şehri), konum gerçek (e, n) metre + yerden yükseklik. Öteki gruplar: bölümün kendi sahnesi, sahne yerelinde [x, y, z].
## aday=1: kamerayı seçmek için, her semtin çevresinden en açık sokak noktalarını küçük boyda çeker ve konumlarını yazar.
## yeni: dizim denemesi (kanca değil): `static func kur(kok: Node3D, grup: String) -> void`; kanca gelince --semt bayrağı kullanılır.
const GUN := preload("res://scripts/world/ist/ist3d_gun.gd")
const KUR := preload("res://scripts/world/ist/semt/semt_kur.gd")
var a := {"kamera": "", "out": "", "grup": "v2", "isik": "gunduz", "sec": "", "kare": "", "yeni": "", "aday": "0", "bekle": "6"}
var cam: Camera3D
var kok: Node3D
var we: WorldEnvironment
var gunes: DirectionalLight3D
var _env0: Environment
var _oyun_t := Transform3D.IDENTITY        # bölümün kendi kamerası (dondurulduğu an)
var _oyun_fov := 75.0


func _ready() -> void:
	for s: String in OS.get_cmdline_user_args():
		var kv := s.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			a[kv[0]] = kv[1]
	DirAccess.make_dir_recursive_absolute(a.out)
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.autotest = false
	_kos.call_deferred()


func _kos() -> void:
	var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(a.kamera))
	var is_: Array = []
	for semt: String in J:
		if semt.begins_with("_") or (a.sec != "" and not semt in a.sec.split(",")):
			continue
		for ad: String in J[semt]:
			var k: Variant = J[semt][ad]
			if not k is Dictionary or k.get("grup", "v2") != a.grup or (a.kare != "" and not ad in a.kare.split(",")):
				continue
			is_.append([semt, ad, k])
	cam = Camera3D.new()
	cam.near = 0.06
	cam.far = 12000.0
	cam.process_mode = Node.PROCESS_MODE_ALWAYS
	var t0 := Time.get_ticks_msec()
	if a.grup == "v2":
		await _v2(is_)
	else:
		await _bolum()
	print("CEK YUKLE grup=%s ms=%d kare=%d" % [a.grup, Time.get_ticks_msec() - t0, is_.size()])
	if a.yeni != "":
		load(a.yeni).kur(kok, a.grup)
	if a.aday == "1":
		await _adaylar(J)
	else:
		for kip: String in a.isik.split(","):
			if kip != "oyun":
				_isik(kip)
			for i: Array in is_:
				await _kare(i[0], i[1], i[2], kip)
	print("CEK BITTI")
	get_tree().quit(0)


func _v2(is_: Array) -> void:
	kok = Node3D.new()
	get_tree().root.add_child(kok)
	kok.add_child(cam)
	cam.current = true
	cam.global_position = _yer(is_[0][2]) if not is_.is_empty() else Vector3(-900, 60, -900)
	IstDunya.butce_us = 250000
	IstSehir.on_pisirme = false
	var d := IstDunya.build(kok, a.isik == "gece", cam.global_position)
	d.izle = cam
	kok.set_meta("dunya", d)
	we = kok.find_children("*", "WorldEnvironment", true, false)[0]
	gunes = d._sun
	await get_tree().process_frame


## Bölümü gerçek akışında açar, açılış geçince dünyayı dondurur (kişiler yerinde, arayüz gizli)
func _bolum() -> void:
	match a.grup:
		"4b": GameState.chapter_outcomes[2] = "2.3"
		"10h", "12b": GameState.chapter_outcomes[8] = "8.1"
	var ch := (load("res://scenes/chapter%s.tscn" % ("4" if a.grup == "4b" else a.grup)) as PackedScene).instantiate() as Node3D
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	kok = ch
	RenderingServer.render_loop_enabled = false
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(float(a.bekle) * 1000.0):
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true
	get_tree().paused = true
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	var L := ch.find_children("*", "WorldEnvironment", true, false)
	we = L[0] if not L.is_empty() else null
	for s in ch.find_children("*", "DirectionalLight3D", true, false):
		if gunes == null or (s as DirectionalLight3D).shadow_enabled:
			gunes = s
	var oc := get_viewport().get_camera_3d()
	if oc != null:
		_oyun_t = oc.global_transform
		_oyun_fov = oc.fov
	ch.add_child(cam)
	cam.make_current()


func _isik(kip: String) -> void:
	if we != null:
		if _env0 == null:
			_env0 = we.environment
		we.environment = _env0.duplicate(true)
	GUN.ortama({"gunduz": "gunduz_duman"}.get(kip, kip), we, gunes)
	var k2: String = {"gunduz": "gunduz_duman"}.get(kip, kip)
	KUR.Isik.kip = k2
	KUR.Kit.isik(k2, we.environment if we != null else null, gunes)
	if a.yeni != "":
		load(a.yeni).isik({"gunduz": "gunduz_duman"}.get(kip, kip), we, gunes)


func _yer(k: Dictionary) -> Vector3:
	if k.has("p"):
		return Vector3(k.p[0], k.p[1], k.p[2])
	var w := IstGeo.w2(k.e, k.n)
	return Vector3(w.x, maxf(IstGeo.h(w.x, w.y), 0.0) + float(k.get("h", 1.7)), w.y)


## Pusula derecesi (0 kuzey, 90 doğu) ve eğim ya da bakılan nokta
func _bak(k: Dictionary) -> void:
	if k.has("oyuncu"):          # [yaw°, pitch°]: oyuncunun gözünden, başını çevirerek
		cam.fov = _oyun_fov
		cam.global_transform = _oyun_t
		cam.rotate_y(deg_to_rad(float(k.oyuncu[0])))
		cam.rotate_object_local(Vector3.RIGHT, deg_to_rad(float(k.oyuncu[1])))
		return
	cam.fov = float(k.get("fov", 70.0))
	cam.global_position = _yer(k)
	if k.has("bak"):
		var b: Array = k.bak
		var h := Vector3(b[0], b[1], b[2]) if b.size() == 3 else Vector3.ZERO
		if b.size() == 2:
			var w := IstGeo.w2(b[0], b[1])
			h = Vector3(w.x, maxf(IstGeo.h(w.x, w.y), 0.0) + float(k.get("bak_h", 4.0)), w.y)
		cam.look_at(h, Vector3.UP)
	else:
		var y := deg_to_rad(float(k.yon))
		cam.look_at(cam.global_position + Vector3(sin(y), tan(deg_to_rad(float(k.get("egim", 1.0)))), -cos(y)) * 10.0, Vector3.UP)


func _bekle() -> void:
	RenderingServer.render_loop_enabled = false
	for i in 3:
		await get_tree().process_frame
	if a.grup == "v2":
		IstDunya.butce_us = 3000000
		var s: Node = IstSehir.active
		var d: Node3D = kok.get_meta("dunya")
		var t0 := Time.get_ticks_msec()
		var tur := 0
		while Time.get_ticks_msec() - t0 < 60000:
			tur += 1
			var bos := int(d.olcum()["isler"]) == 0
			s._last_cam = Vector3.INF
			for k in 400:
				s._process(0.0)
				if s._queue.is_empty():
					break
			bos = bos and s._queue.is_empty()
			for y in kok.find_children("*", "IstOrdugahYonetici", true, false):
				y.butce_us = 400000
				bos = bos and (y.kuyruk.is_empty() or tur > 12)
			if bos:
				break
			await get_tree().process_frame
		IstDunya.butce_us = 2000
	for i in 4:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


func _kare(semt: String, ad: String, k: Dictionary, kip: String) -> void:
	var dosya: String = a.out.path_join("%s_%s_%s.jpg" % [semt, ad, kip])
	if FileAccess.file_exists(dosya):
		return
	var t0 := Time.get_ticks_msec()
	_bak(k)
	cam.make_current()
	await _bekle()
	if a.yeni != "":
		load(a.yeni).son(kok, a.grup)
	for i in 3:
		await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg(dosya, 0.9)
	print("CEK KARE %s_%s_%s cizim=%d ucgen=%d ms=%d konum=%s" % [semt, ad, kip,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Time.get_ticks_msec() - t0, cam.global_position])


## Kamera adayları: semt merkezinin çevresindeki sokak noktaları, iki yöne; en açık dördü (yüksekte anıt/su yönü ayrıca yazılır)
func _adaylar(J: Dictionary) -> void:
	var sk: Object = IstSehir.sokak
	for semt: String in J:
		if semt.begins_with("_") or (a.sec != "" and not semt in a.sec.split(",")) or not J[semt].has("merkez"):
			continue
		var m: Array = J[semt]["merkez"]
		var c := IstGeo.w2(m[0], m[1])
		var L: Array = []
		for s: Dictionary in sk.streets:
			var pl: PackedVector2Array = s["pts"]
			for i in pl.size() - 1:
				var uz := pl[i].distance_to(pl[i + 1])
				if uz < 0.5:
					continue
				var d := (pl[i + 1] - pl[i]) / uz
				for n in maxi(1, int(uz / 5.0)):
					var q := pl[i] + d * (n * 5.0 + 1.0)
					var u := q.distance_to(c)
					if u > float(m[2] if m.size() > 2 else 70.0) or IstGeo.su(q.x, q.y):
						continue
					for sg: float in [1.0, -1.0]:
						var dd: Vector2 = d * sg
						var gor := 0.0
						while gor < 40.0 and sk.cell((q + dd * (gor + 2.0)).x, (q + dd * (gor + 2.0)).y) in [0, 1]:
							gor += 2.0
						if gor >= 10.0:
							L.append([q, dd, gor - u * 0.25])
		L.sort_custom(func(x, y): return x[2] > y[2])
		var sec: Array = []
		for x: Array in L:
			if sec.all(func(y: Array) -> bool: return (x[0] as Vector2).distance_to(y[0]) > 14.0 or (x[1] as Vector2).dot(y[1]) < 0.2):
				sec.append(x)
			if sec.size() >= 4:
				break
		for i in sec.size():
			var g := IstGeo.real(sec[i][0].x, sec[i][0].y)
			var yon := fposmod(rad_to_deg(atan2(sec[i][1].x, -sec[i][1].y)), 360.0)
			var k := {"e": roundf(g.x), "n": roundf(g.y), "yon": roundf(yon)}
			print("CEK ADAY %s %d %s" % [semt, i, JSON.stringify(k)])
			await _kare(semt, "aday%d" % i, k, "gunduz")
