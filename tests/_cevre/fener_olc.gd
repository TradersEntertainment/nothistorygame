extends Node
## TELEFONLA SAĞ TIK DONMASI: bölüm oyuncununki gibi perdeyle açılır, birkaç saniye sonra telefonun flaşı ve feneri yanar; sonraki 1,2 sn'nin en uzun
## karesi yazılır (ışık ilk yandığında malzemeler derlenirse burada görünür). --chapter=30o, --sirasn=<bekleme sn>. ISITISIK0=1: çözüm kapalı
var _t := 0
var _en := 0.0
var _say := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -1000000
	RenderingServer.frame_pre_draw.connect(func() -> void: _c0 = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _c1 = Time.get_ticks_usec())
	var kok := get_tree().root
	(func() -> void:
		get_parent().remove_child(self)
		kok.add_child(self)
		var bos := Node.new()
		kok.add_child(bos)
		get_tree().current_scene = bos
		_kos()).call_deferred()

var _c0 := 0
var _c1 := 0
var _ac := 0
var _bas := Time.get_ticks_msec()
var _pv := false
var _film := OS.get_environment("ACILIS_FILM")      # klasör: açılıştan başlayarak saniyede bir küçük kare
var _fn := 0

func _process(_d: float) -> void:
	var t := Time.get_ticks_usec()
	var pv: bool = GameState._loader != null
	if pv != _pv:
		_pv = pv
		print("FENER perde %s  %.1f sn" % ["ACILDI" if pv else "KALKTI", (Time.get_ticks_msec() - _bas) / 1000.0])
	if _film != "" and _ac > 0 and Time.get_ticks_msec() - _ac > _fn * 1000 and _fn < 40:
		var g := get_viewport().get_texture().get_image()
		g.resize(640, 360)
		g.save_jpg(_film.path_join("a_%02d.jpg" % _fn), 0.85)
		_fn += 1
	if _ac > 0 and _t > 0 and t - _t > 120000:      # uzun karenin nerede geçtiği: önceki işaretten çizime dek betik, çizim, çizimden sonra motor + fizik
		print("FENER uzun kare %5.1f sn  toplam %5.0f ms = betik %5.0f + cizim %5.0f + sonra %5.0f  (golgelendirici +%d) is=%s" % [(t / 1000 - _ac) / 1000.0,
			(t - _t) / 1000.0, (_c0 - _t) / 1000.0, (_c1 - _c0) / 1000.0, (t - _c1) / 1000.0, _gs(), _su_an])
	if _say and _t > 0:
		_en = maxf(_en, (t - _t) / 1000.0)
	_t = t

var _su_an := "-"
var _gsay := -1
var _gyol := ""

## Diskteki derlenmiş gölgelendirici sayısının artışı
func _gs() -> int:
	if _gyol == "":
		var k := "user://shader_cache/SceneShaderGLES3"
		for d in DirAccess.get_directories_at(k):
			_gyol = k.path_join(d)
	var n := DirAccess.get_files_at(_gyol).size()
	var f := n - _gsay if _gsay >= 0 else 0
	_gsay = n
	return f

func _olc(ad: String, is_: Callable, sn := 1.2) -> void:
	await get_tree().process_frame
	_en = 0.0
	_t = Time.get_ticks_usec()
	_say = true
	_su_an = ad
	is_.call()
	await get_tree().create_timer(sn, true, false, true).timeout
	_say = false
	print("FENER %-22s en uzun kare %7.1f ms" % [ad, _en])

func _kos() -> void:
	var ch := maxi(GameState.start_chapter, 1)
	var yol := GameState.start_scene if GameState.start_scene != "" else "res://scenes/chapter%d.tscn" % ch
	GameState.ensure_defaults_for(12)
	if yol.ends_with("o.tscn"):
		GameState.flags["siege_side"] = "O"
	var t0 := Time.get_ticks_msec()
	GameState.change_scene(yol, false)
	await get_tree().create_timer(1.0, true, false, true).timeout
	while GameState._loader != null:
		await get_tree().process_frame
	print("FENER bolum acildi %d ms" % (Time.get_ticks_msec() - t0))
	_gs()
	_ac = Time.get_ticks_msec()
	if OS.has_environment("FENER_DOK"):
		await get_tree().create_timer(float(OS.get_environment("FENER_DOK")), true, false, true).timeout
		if OS.has_environment("DOK_DON"):
			_dok_don()
		else:
			_dok()
		get_tree().quit()
		return
	var sn := 6.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sirasn="):
			sn = float(a.get_slice("=", 1))
	await get_tree().create_timer(sn, true, false, true).timeout
	var p := get_tree().get_first_node_in_group("player") as Player
	await _olc("isiksiz", func() -> void: pass)
	await _olc("flas+fener ilk", p._phone_light)
	await _olc("fener surerken", func() -> void: pass)
	await _olc("flas+fener ikinci", p._phone_light)
	for k in 3:
		await _olc("donup bakinca %d" % k, func() -> void: p.rotation.y += PI / 2.0)
		await _olc("orada flas+fener %d" % k, p._phone_light)
	# Oyuncunun gerçek yolu: telefon eldeyken sağ tık; fenersiz ve fenerli birer kare
	var kl := OS.get_environment("FENER_KARE")
	if kl != "":
		await get_tree().create_timer(8.5, true, false, true).timeout      # öncekinin feneri sönsün
		for k in 2:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(kl.path_join("fener_%d.jpg" % k), 0.9)
			var i := GameState.bag.find("phone")
			if i >= 0:
				p.select_item(i + 1)
			await get_tree().create_timer(0.8, true, false, true).timeout
			await _olc("eldeki telefonla", p._use_held)
	print("FENER bitti")
	get_tree().quit()


## FENER_DOK=<sn>: o anda sahnedeki her görünen parça TEK TEK, dört ışık hâlinde çizilir; 8 ms'yi aşan ilk çizimler yazılır (ısıtmanın kaçırdığı türler)
func _dok() -> void:
	var kok := get_tree().root
	var kam := kok.get_camera_3d()
	var isit: GDScript = load("res://scripts/level/isitma.gd")
	var l: Array = []
	for g: GeometryInstance3D in kok.find_children("*", "GeometryInstance3D", true, false):
		if g.is_visible_in_tree() and g.layers != 0 and g.get_viewport() == kok:
			l.append(g)
	var isiklar: Array = kok.find_children("*", "Light3D", true, false).filter(func(x: Light3D) -> bool: return x.is_visible_in_tree())
	for x: Light3D in isiklar:
		print("DOK isik %s golge=%s menzil=%.1f yer=%s" % [x.get_class(), x.shadow_enabled, x.get("omni_range") if x is OmniLight3D else (x.get("spot_range") if x is SpotLight3D else 0.0), x.global_position])
	for g: GeometryInstance3D in l:
		RenderingServer.instance_set_layer_mask(g.get_instance(), 0)
	var o := kam.global_position
	var c := RenderingServer.camera_create()
	var kx := Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), o + Vector3.UP * 20000.0)
	RenderingServer.camera_set_orthogonal(c, 30000.0, 1.0, 40000.0)
	RenderingServer.camera_set_transform(c, kx)
	RenderingServer.camera_set_cull_mask(c, kam.cull_mask)
	RenderingServer.camera_set_environment(c, (kam.environment if kam.environment != null else kok.world_3d.environment).get_rid())
	if OS.get_environment("DOK_GERCEK") != "1":
		RenderingServer.viewport_attach_camera(kok.get_viewport_rid(), c)
	var gov: Array[RID] = []
	for r: RID in [RenderingServer.spot_light_create(), RenderingServer.omni_light_create()]:
		RenderingServer.light_set_param(r, RenderingServer.LIGHT_PARAM_ENERGY, 0.0001)
		RenderingServer.light_set_param(r, RenderingServer.LIGHT_PARAM_RANGE, 60000.0)
		RenderingServer.light_set_param(r, RenderingServer.LIGHT_PARAM_SPOT_ANGLE, 60.0)
		var n := RenderingServer.instance_create2(r, kok.world_3d.scenario)
		RenderingServer.instance_set_transform(n, kx)
		gov.append(n)
	for k in 5:
		RenderingServer.force_draw(true, 0.0)
	var turu := {}
	var top := 0.0
	for hal: Array in [[false, false], [false, true], [true, true], [true, false]]:
		RenderingServer.instance_set_visible(gov[0], hal[0])
		RenderingServer.instance_set_visible(gov[1], hal[1])
		RenderingServer.force_draw(true, 0.0)
		var ht := 0.0
		for g: GeometryInstance3D in l:
			isit._goster(g, true)
			var t := Time.get_ticks_usec()
			RenderingServer.force_draw(true, 0.0)
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			isit._goster(g, false)
			ht += ms
			if ms > 9.0:
				top += ms
				var yakin := PackedStringArray()
				for x: Light3D in isiklar:
					if x.shadow_enabled and not (x is DirectionalLight3D):
						yakin.append("%.0fm" % x.global_position.distance_to(g.global_position))
				print("DOK %6.1f ms hal=%s %s golge=%d %s golgeli_isik=%s tur=%s" % [ms, hal, g.get_class(), g.cast_shadow, String(kok.get_path_to(g)).right(80), ",".join(yakin), isit._turleri(g, turu)])
		print("DOK hal=%s parca=%d toplam=%.0f ms" % [hal, l.size(), ht])
	print("DOK bitti pahali_toplam=%.0f ms" % top)


## DOK_DON=1: oyunun kendi kamerası ve ışıklarıyla, her parça tek tek kadraja alınıp ilk kez çizilir; 14 ms'yi aşanlar. Sonra hepsi birden 8 yöne bakılır
func _dok_don() -> void:
	var kok := get_tree().root
	var kam := kok.get_camera_3d()
	var isit: GDScript = load("res://scripts/level/isitma.gd")
	for v: SubViewport in kok.find_children("*", "SubViewport", true, false):
		print("DON altgorunum %s boy=%s kip=%d 3b=%s" % [String(kok.get_path_to(v)).right(70), v.size, v.render_target_update_mode, v.world_3d != null or v.own_world_3d])
	var l: Array = []
	for g: GeometryInstance3D in kok.find_children("*", "GeometryInstance3D", true, false):
		if g.is_visible_in_tree() and g.layers != 0 and g.get_viewport() == kok:
			l.append(g)
	var bak := func(y: Vector3) -> void:
		var o := kam.global_position
		if o.distance_to(y) > 0.05:
			RenderingServer.camera_set_transform(kam.get_camera_rid(), Transform3D(Basis.looking_at(y - o, Vector3.UP if absf((y - o).normalized().y) < 0.98 else Vector3.RIGHT), o))
	if OS.get_environment("DOK_DON") == "1":
		for g: GeometryInstance3D in l:
			RenderingServer.instance_set_layer_mask(g.get_instance(), 0)
		for k in 6:
			RenderingServer.force_draw(true, 0.0)
		var turu := {}
		for g: GeometryInstance3D in l:
			bak.call(g.global_transform * g.get_aabb().get_center())
			isit._goster(g, true)
			var t := Time.get_ticks_usec()
			RenderingServer.force_draw(true, 0.0)
			var ms := (Time.get_ticks_usec() - t) / 1000.0
			isit._goster(g, false)
			if ms > 14.0:
				print("DON %6.1f ms %s golge=%d %s boy=%s tur=%s" % [ms, g.get_class(), g.cast_shadow, String(kok.get_path_to(g)).right(90), g.get_aabb().size.snappedf(0.01), isit._turleri(g, turu)])
		for g: GeometryInstance3D in l:
			isit._goster(g, true)
	for tur in 2:
		for k in 12:
			bak.call(kam.global_position + Vector3(sin(TAU * k / 12.0), -0.05, cos(TAU * k / 12.0)))
			var t := Time.get_ticks_usec()
			RenderingServer.force_draw(true, 0.0)
			print("DON tur %d yon %3d  %6.1f ms cizim=%d ucgen=%d" % [tur, k * 30, (Time.get_ticks_usec() - t) / 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
