extends RefCounted
## İLK ÇİZİMİ PARÇALA (ortak parça): bölüm kurulduktan sonraki ilk 3B kare, ekrandaki her malzemenin gölgelendiricisini derler, doku ve
## ağları ekran kartına gönderir: tek karede 6-16 sn. Yükleme perdesinin çarkı duruyor, Windows "yanıt vermiyor" diyordu. Burada aynı
## çizim perdenin arkasında küçük parçalarla yapılır: her adımda görünenlerin birkaçı çizilir, pencere iletileri işlenir, çark döner.
##   root.disable_3d = true → sahne kurulur → Isitma.kos(perde) → root.disable_3d = false          (GameState._change_with_loader)
## Sahneye dokunmaz: düğümün kendisi değil yalnız çizim katmanı (RenderingServer) sıfırlanıp geri konur. Tek işlev, beklemesiz:
## arada hiçbir betiğin _process'i çalışmaz. ISIT0=1: kapalı.
## ARKADA KALAN (28 Aralık): yalnız ilk bakılan yön hazırlanıyordu; kamera birkaç saniye sonra ovaya dönünce binlerce parça tek karede ilk kez
## çiziliyordu (26'da 4800 parça, 1,8 sn donma; 30o'da 0,7 sn). Şimdi sahnenin kalanı da, yakından uzağa, her şeyi gören geçici bir
## kamerayla bir kez çizilir (en çok GERI_MS). ISITGERI0=1: eskisi

const ILK := 12             # ilk adımda çizilen parça
const HIZLI_MS := 40        # adım bundan kısaysa sıradaki iki kat
const YAVAS_MS := 110       # bundan uzunsa yarısı
const GERI_MS := 4000       # görüş dışında kalanlara ayrılan en uzun süre


static func acik() -> bool:
	return DisplayServer.get_name() != "headless" and OS.get_environment("ISIT0") != "1"


static func kos(perde: Node) -> void:
	var kok := (Engine.get_main_loop() as SceneTree).root
	var kam := kok.get_camera_3d()
	if not acik() or kam == null:
		return
	var t0 := Time.get_ticks_msec()
	# Önce ekrandakiler, sonra ekran dışında olup gölgesi düşebilecekler
	var gor: Array[GeometryInstance3D] = []
	var geri: Array[GeometryInstance3D] = []
	var geri_acik := OS.get_environment("ISITGERI0") != "1"
	var var_mi := {}
	var on := true
	for idler: PackedInt64Array in [RenderingServer.instances_cull_convex(kam.get_frustum(), kok.world_3d.scenario),
			RenderingServer.instances_cull_aabb(AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0), kok.world_3d.scenario)]:
		for id in idler:
			if var_mi.has(id):
				continue
			var_mi[id] = true
			var g := instance_from_id(id) as GeometryInstance3D
			if g != null and g.layers != 0:
				# Uzaklıkla çizilen (visibility_range) parça görüş alanında olsa da şu an çizilmiyor olabilir: kalanlarla ısıtılır
				var uz := kam.global_position.distance_to(g.global_position)
				if geri_acik and (not on or uz < g.visibility_range_begin or (g.visibility_range_end > 0.0 and uz > g.visibility_range_end)):
					geri.append(g)
				else:
					gor.append(g)
		on = false
	# Bu dünyayı çeken başka görünümler yarım sahneyi resmetmesin
	var baska: Array[RID] = []
	for v: SubViewport in kok.find_children("*", "SubViewport", true, false):
		if not v.disable_3d and v.find_world_3d() == kok.world_3d:
			baska.append(v.get_viewport_rid())
			RenderingServer.viewport_set_active(baska[-1], false)
	for g in gor + geri:
		RenderingServer.instance_set_layer_mask(g.get_instance(), 0)
	kok.disable_3d = false
	var en := _ciz(perde)      # gök, ışık, gölge: boş kare
	var i := 0
	var n := ILK
	var adim := 1
	while i < gor.size():
		var son := mini(i + n, gor.size())
		for k in range(i, son):
			RenderingServer.instance_set_layer_mask(gor[k].get_instance(), gor[k].layers)
		var ms := _ciz(perde)
		for k in range(i, son):
			RenderingServer.instance_set_layer_mask(gor[k].get_instance(), 0)
		i = son
		en = maxi(en, ms)
		adim += 1
		n = n * 2 if ms < HIZLI_MS else (maxi(1, n / 2) if ms > YAVAS_MS else n)
	var gn := _gerisi(kok, kam, geri, perde) if not geri.is_empty() else [0, 0, 0]
	en = maxi(en, gn[1])
	for g in gor + geri:
		RenderingServer.instance_set_layer_mask(g.get_instance(), g.layers)
	var son_ms := _ciz(perde)      # hepsi birlikte
	for r in baska:
		RenderingServer.viewport_set_active(r, true)
	print("ISITMA parca=%d adim=%d toplam_ms=%d en_uzun_adim_ms=%d son_kare_ms=%d geri=%d/%d geri_ms=%d" % [gor.size(), adim, Time.get_ticks_msec() - t0, en, son_ms,
		gn[0], geri.size(), gn[2]])


## Görüş dışında kalanlar: hepsini tepeden gören dik izdüşümlü geçici kamera, uzaklık sınırı geçici olarak kalkmış → [çizilen, en uzun adım, süre]
static func _gerisi(kok: Window, kam: Camera3D, geri: Array[GeometryInstance3D], perde: Node) -> Array:
	var t0 := Time.get_ticks_msec()
	var o := kam.global_position
	var uz := {}
	for g in geri:
		uz[g] = g.global_position.distance_squared_to(o)
	geri.sort_custom(func(a: GeometryInstance3D, b: GeometryInstance3D) -> bool: return uz[a] < uz[b])
	var c := RenderingServer.camera_create()
	RenderingServer.camera_set_orthogonal(c, 30000.0, 1.0, 40000.0)
	RenderingServer.camera_set_transform(c, Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), o + Vector3.UP * 20000.0))
	RenderingServer.camera_set_cull_mask(c, kam.cull_mask)
	var cevre := kam.environment if kam.environment != null else kok.world_3d.environment
	if cevre != null:
		RenderingServer.camera_set_environment(c, cevre.get_rid())
	RenderingServer.viewport_attach_camera(kok.get_viewport_rid(), c)
	var i := 0
	var n := ILK
	var en := 0
	while i < geri.size() and Time.get_ticks_msec() - t0 < GERI_MS:
		var son := mini(i + n, geri.size())
		for k in range(i, son):
			var g := geri[k]
			if g.visibility_range_begin > 0.0 or g.visibility_range_end > 0.0:
				RenderingServer.instance_geometry_set_visibility_range(g.get_instance(), 0.0, 0.0, 0.0, 0.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
			RenderingServer.instance_set_layer_mask(g.get_instance(), g.layers)
		var ms := _ciz(perde)
		for k in range(i, son):
			var g := geri[k]
			if g.visibility_range_begin > 0.0 or g.visibility_range_end > 0.0:
				RenderingServer.instance_geometry_set_visibility_range(g.get_instance(), g.visibility_range_begin, g.visibility_range_end,
					g.visibility_range_begin_margin, g.visibility_range_end_margin, g.visibility_range_fade_mode as int)
			RenderingServer.instance_set_layer_mask(g.get_instance(), 0)
		i = son
		en = maxi(en, ms)
		n = n * 2 if ms < HIZLI_MS else (maxi(1, n / 2) if ms > YAVAS_MS else n)
	RenderingServer.viewport_attach_camera(kok.get_viewport_rid(), kam.get_camera_rid())
	RenderingServer.free_rid(c)
	return [i, en, Time.get_ticks_msec() - t0]


static func _ciz(perde: Node) -> int:
	var t := Time.get_ticks_msec()
	RenderingServer.force_draw(true, 0.0)
	var ms := Time.get_ticks_msec() - t
	var kok := (Engine.get_main_loop() as SceneTree).root
	var was := kok.gui_disable_input
	kok.gui_disable_input = true
	DisplayServer.process_events()
	kok.gui_disable_input = was
	if perde != null:
		perde._process(minf(ms / 1000.0, 0.25))
	LoadingScreen._kare(Time.get_ticks_msec())      # donma ölçümü: her adım perdenin canlı olduğu andır
	return ms
