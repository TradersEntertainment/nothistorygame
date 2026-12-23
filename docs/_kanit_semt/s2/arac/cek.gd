extends Node
## S2 çekim aracı: bütün kameralar tek açılışta. Çalıştırma: arac/cek.sh
##   -- kamera=kamera.json out=KLASÖR grup=v2|39o|10g|… [isik=gunduz,aksam,gece] [sec=petrion,galata] [kare=g1,t60] [yeni=dizim.gd] [aday=1] [oy=0.5]
## grup=v2: IstDunya (v2 şehri), konum gerçek (e, n) metre + yerden yükseklik. Öteki gruplar: bölümün kendi sahnesi, sahne yerelinde [x, y, z].
## aday=1: kamerayı seçmek için, her semtin çevresinden en açık sokak noktalarını küçük boyda çeker ve konumlarını yazar.
## kuyruk=KLASÖR: çekim sunucusu (arac/sunucu.sh açar, arac/iste.sh ister): dünya açık kalır, değişen ozel_* ve s2_* betikleri yerinde yenilenir.
## yeni: dizim denemesi (kanca değil): `static func kur(kok: Node3D, grup: String) -> void`; kanca gelince --semt bayrağı kullanılır.
const GUN := preload("res://scripts/world/ist/ist3d_gun.gd")
const KUR := preload("res://scripts/world/ist/semt/semt_kur.gd")
var a := {"kamera": "", "out": "", "grup": "v2", "isik": "gunduz", "sec": "", "kare": "", "yeni": "", "aday": "0", "bekle": "6", "kuyruk": ""}
var cam: Camera3D
var kok: Node3D
var we: WorldEnvironment
var gunes: DirectionalLight3D
var _env0: Environment
var _oyun_t := Transform3D.IDENTITY        # bölümün kendi kamerası (dondurulduğu an)
var _oyun_fov := 75.0


var _acilis := Time.get_unix_time_from_system()      # bundan önce verilen "taze" istek bu açılışta zaten tazedir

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
	elif a.grup == "vitrin":
		_vitrin_kur()
	else:
		await _bolum()
	print("CEK YUKLE grup=%s ms=%d kare=%d" % [a.grup, Time.get_ticks_msec() - t0, is_.size()])
	if a.yeni != "":
		load(a.yeni).kur(kok, a.grup)
	if a.kuyruk != "":
		await _sunucu()
		return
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
	var w := Vector2(k.x, k.z) if k.has("x") else IstGeo.w2(k.e, k.n)
	return Vector3(w.x, maxf(IstGeo.h(w.x, w.y), 0.0) + float(k.get("h", 1.7)), w.y)


## Pusula derecesi (0 kuzey, 90 doğu) ve eğim ya da bakılan nokta
func _bak(k: Dictionary) -> void:
	if k.has("parca"):
		_vitrin(k)
		return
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
			var w := Vector2(b[0], b[1]) if k.has("x") else IstGeo.w2(b[0], b[1])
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
	if FileAccess.file_exists(dosya) and a.kuyruk == "":
		return
	var t0 := Time.get_ticks_msec()
	_bak(k)
	cam.make_current()
	await _bekle()
	var t1 := Time.get_ticks_msec()
	if a.yeni != "":
		load(a.yeni).son(kok, a.grup)
	var onde := _onumdekiler()
	for i in (1 if get_window().size.x < 1200 else 3):         # taslak kare tek çizim (yazılım çizicide kare ≈ 3 sn)
		await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.convert(Image.FORMAT_RGB8)
	im.save_jpg(dosya, 0.9)
	for n: Node3D in onde:
		n.visible = true
	if IstHayatYakin.aktif != null:
		IstHayatYakin.aktif.set_process(true)
	print("CEK KARE %s_%s_%s cizim=%d ucgen=%d ms=%d (akis %d) konum=%s" % [semt, ad, kip,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), Time.get_ticks_msec() - t0, t1 - t0, cam.global_position])


## Yoldan geçen biri merceğin dibinde durup kareyi kapatmasın: 4 m içindeki yürüyen o kare için çizilmez (duran satıcı, işçi kalır)
func _onumdekiler() -> Array:
	var o: Array = []
	var hy := IstHayatYakin.aktif
	if hy == null or not is_instance_valid(hy) or cam.global_position.y > 30.0:
		return o
	hy.set_process(false)
	for g in hy.agents:
		if g.active and g.mode == "walk" and g.body.global_position.distance_to(cam.global_position) < 4.0:
			for n: Node3D in [g.body, g.twin]:
				if n != null and n.visible:
					n.visible = false
					o.append(n)
	return o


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


# ---------------------------------------------------------------- çekim sunucusu

var _damga := {}                           # betik → değişme anı
var _gizleyen := {}                        # ozel adı → gizlediği eser kimlikleri

func _sunucu() -> void:
	for f: String in _betikler():
		_damga[f] = FileAccess.get_modified_time(KUR.Bayrak.KLASOR + f)
	var is_n := 0
	var bosta := Time.get_ticks_msec()
	var kip_son := ""
	print("CEK SUNUCU HAZIR")
	while true:
		RenderingServer.render_loop_enabled = false
		var L: Array = Array(DirAccess.get_files_at(a.kuyruk)).filter(func(f: String) -> bool: return f.ends_with(".json"))
		L.sort()
		var q := {}
		var dosya := ""
		var yabanci := false
		for f: String in L:
			var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(a.kuyruk.path_join(f)))
			if not j is Dictionary:
				continue
			if j.anahtar == a.anahtar:
				q = j
				dosya = a.kuyruk.path_join(f)
				break
			if Time.get_unix_time_from_system() - _acilis > 900.0 and Time.get_unix_time_from_system() - FileAccess.get_modified_time(a.kuyruk.path_join(f)) > 240.0:
				yabanci = true
				break
			yabanci = true
		if q.is_empty() or (q.get("taze", false) and is_n > 0 and float(String(q.id).left(10)) > _acilis):
			if yabanci or not q.is_empty() or Time.get_ticks_msec() - bosta > 900000:
				print("CEK SUNUCU KAPANDI")
				get_tree().quit(0)
				return
			OS.delay_msec(300)
			await get_tree().process_frame
			continue
		DirAccess.rename_absolute(dosya, dosya + ".is")
		print("CEK ISTEK %s" % q.id)
		var boy: PackedStringArray = String(q.boy).split("x")
		get_window().size = Vector2i(int(boy[0]), int(boy[1]))
		a.out = q.out
		DirAccess.make_dir_recursive_absolute(a.out)
		if a.grup != "vitrin":
			_yenile()
		var J: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(q.kamera))
		if q.get("aday", false):
			a.sec = q.sec
			if kip_son != "gunduz":
				_isik("gunduz")
				kip_son = "gunduz"
			await _adaylar(J)
		else:
			for kip: String in String(q.isik).split(","):
				if kip != kip_son and kip != "oyun":
					_isik(kip)
				kip_son = kip
				for semt: String in J:
					if semt.begins_with("_") or (q.sec != "" and not semt in String(q.sec).split(",")):
						continue
					for ad: String in J[semt]:
						var k: Variant = J[semt][ad]
						if k is Dictionary and k.get("grup", "v2") == a.grup and (q.kare == "" or ad in String(q.kare).split(",")):
							await _kare(semt, ad, k, kip)
		print("CEK ISTEK BITTI %s" % q.id)
		DirAccess.rename_absolute(dosya + ".is", dosya + ".bitti")
		is_n += 1
		bosta = Time.get_ticks_msec()


func _betikler() -> Array:
	return Array(DirAccess.get_files_at(KUR.Bayrak.KLASOR)).filter(func(f: String) -> bool: return f.ends_with(".gd"))


## Değişen betikler: s2_* kaynağı yerinde yenilenir (bütün ozel_* yeniden kurulur); ozel_* yalnız kendisi. Yer ve profil dosyası taze açılış ister.
func _yenile() -> void:
	var yer: Node = null
	var dunya := "v2" if a.grup == "v2" else "eski"
	for n in kok.find_children("Semt" if dunya == "v2" else "SemtEski", "Node3D", true, false):
		yer = n
	var ortak := false
	var yeni: Array = []
	for f: String in _betikler():
		var t := FileAccess.get_modified_time(KUR.Bayrak.KLASOR + f)
		if _damga.get(f, 0) == t:
			continue
		_damga[f] = t
		if f.begins_with("s2_"):
			ortak = true
			_kaynak(f)
		elif f.begins_with("ozel_"):
			yeni.append(f)
		else:
			print("CEK UYARI %s değişti: etkisi için taze=1 iste" % f)
	if ortak:
		yeni = _betikler().filter(func(f: String) -> bool: return f.begins_with("ozel_"))
	if yer == null:
		if not yeni.is_empty():
			print("CEK UYARI Semt düğümü yok (bayraklar kapalı)")
		return
	for f: String in yeni:
		_kaynak(f)
		var ad := f.get_basename()
		var s := load(KUR.Bayrak.KLASOR + f) as GDScript
		if s == null or not s.can_instantiate():
			print("CEK HATA %s derlenmedi" % f)
			continue
		var c := s.get_script_constant_map()
		var semt := String(c.get("SEMT", ad.trim_prefix("ozel_")))
		var eski := yer.get_node_or_null(ad)
		if eski != null:
			yer.remove_child(eski)
			eski.free()
		var once: Array = _gizleyen.get(ad, c.get("GIZLE", []))
		for g: String in once:
			KUR.gizli.erase(g)
		if String(c.get("DUNYA", "v2")) != dunya or (dunya == "eski" and not KUR.bolum_uygun(c.get("BOLUM", []), a.grup)) or (c.get("ARSA", false) and not KUR.Bayrak.arsa_acik()) or KUR.Kit.eksik(semt, c.get("PARCA", [])) != "":
			continue
		var bas: Array = KUR.gizli.keys()
		var k := Node3D.new()
		k.name = ad
		yer.add_child(k)
		var t0 := Time.get_ticks_msec()
		s.call("kur", k, "" if dunya == "v2" else a.grup)
		for g: String in c.get("GIZLE", []):
			if dunya == "v2":
				KUR.gizle(g)
			else:
				load("res://scripts/world/ist/semt/semt_eski.gd")._gizle(yer.get_parent(), g)
		var simdi: Array = KUR.gizli.keys().filter(func(g: String) -> bool: return not g in bas)
		_gizleyen[ad] = simdi
		for g: String in once:
			if not KUR.gizli.has(g):
				_goster(g)
		print("CEK KUR %s dugum=%d ms=%d" % [ad, k.find_children("*", "GeometryInstance3D", true, false).size(), Time.get_ticks_msec() - t0])


func _kaynak(f: String) -> void:
	var s := load(KUR.Bayrak.KLASOR + f) as GDScript
	s.source_code = FileAccess.get_file_as_string(KUR.Bayrak.KLASOR + f)
	var h := s.reload(true)
	if h != OK:
		print("CEK HATA %s %s" % [f, error_string(h)])


func _goster(id: String) -> void:
	if a.grup != "v2":
		var e := kok.find_child(id, true, false)
		if e != null and e.has_meta("semt_gizli"):
			e.remove_meta("semt_gizli")
			for c in e.find_children("*", "VisualInstance3D", true, false):
				(c as VisualInstance3D).layers = 1
	if IstSehir.active == null:
		return
	for it: Dictionary in IstSehir.active.items:
		if String(it["id"]) == id:
			for n in it["have"]:
				if n != null and n.has_meta("semt_gizli"):
					n.remove_meta("semt_gizli")
					for c in n.find_children("*", "VisualInstance3D", true, false):
						(c as VisualInstance3D).layers = 1


# ---------------------------------------------------------------- vitrin: kit parçaları yan yana (+z yüzü kameraya), altında ad ve en × derinlik × boy

var _raf: Node3D

func _vitrin_kur() -> void:
	kok = Node3D.new()
	get_tree().root.add_child(kok)
	kok.add_child(cam)
	cam.current = true
	we = WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color("9fb4c4")
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	kok.add_child(we)
	gunes = DirectionalLight3D.new()
	gunes.shadow_enabled = true
	kok.add_child(gunes)
	var z := MeshInstance3D.new()
	z.mesh = PlaneMesh.new()
	(z.mesh as PlaneMesh).size = Vector2(900, 900)
	z.material_override = StandardMaterial3D.new()
	(z.material_override as StandardMaterial3D).albedo_color = Color("8d8069")
	z.position.y = -0.7 
	kok.add_child(z)


func _vitrin(k: Dictionary) -> void:
	if _raf != null:
		_raf.free()
	_raf = Node3D.new()
	kok.add_child(_raf)
	var x := 0.0
	var tepe := 1.0
	var don := deg_to_rad(float(k.get("don", 0.0)))
	for ad: String in k.parca:
		var e: Dictionary = KUR.Kit.ek(ad)
		var m: Mesh = KUR.Kit.ag(ad, 0)
		if m == null:
			continue
		var kt := m.get_aabb()
		var en := maxf(kt.size.x, kt.size.z * absf(sin(don))) + 1.2
		KUR.diz(_raf, [[{"id": ad, "semt": "vitrin", "parca": ad, "k": 0, "ton": 0.5}, Transform3D(Basis(Vector3.UP, don), Vector3(x + en * 0.5 - (kt.position.x + kt.size.x * 0.5) * cos(don), 0, 0))]])
		var y := Label3D.new()
		y.text = "%s\n%.1f × %.1f × %.1f" % [ad, kt.size.x, kt.size.z, kt.end.y]
		y.font_size = 64
		y.pixel_size = 0.0022 * maxf(2.0, float(k.get("yazi", 6.0)))
		y.outline_size = 18
		y.position = Vector3(x + en * 0.5, -0.3, maxf(kt.end.z, 0.0) + 0.6)
		y.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		y.no_depth_test = true
		_raf.add_child(y)
		x += en
		tepe = maxf(tepe, kt.end.y)
	cam.fov = 40.0
	var u := maxf(x * 0.5 / tan(deg_to_rad(20.0)) / (16.0 / 9.0), tepe * 0.75 / tan(deg_to_rad(20.0))) * 1.08 + 3.0
	cam.position = Vector3(x * 0.5, tepe * 0.45 + u * 0.22, u)
	cam.look_at(Vector3(x * 0.5, tepe * 0.42, 0))
