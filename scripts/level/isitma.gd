extends RefCounted
## İLK ÇİZİMİ PARÇALA (ortak parça): bölüm kurulduktan sonraki ilk 3B kare, ekrandaki her malzemenin gölgelendiricisini derler, doku ve
## ağları ekran kartına gönderir: tek karede 6-16 sn. Yükleme perdesinin çarkı duruyor, Windows "yanıt vermiyor" diyordu. Burada aynı
## çizim perdenin arkasında küçük parçalarla yapılır: her adımda görünenlerin birkaçı çizilir, pencere iletileri işlenir, çark döner.
##   root.disable_3d = true → sahne kurulur → Isitma.kos(perde) → root.disable_3d = false          (GameState._change_with_loader)
## Sahneye dokunmaz: düğümün kendisi değil yalnız çizim katmanı (RenderingServer) sıfırlanıp geri konur. Tek işlev, beklemesiz:
## arada hiçbir betiğin _process'i çalışmaz. ISIT0=1: kapalı.

const ILK := 12             # ilk adımda çizilen parça
const HIZLI_MS := 40        # adım bundan kısaysa sıradaki iki kat
const YAVAS_MS := 110       # bundan uzunsa yarısı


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
	var var_mi := {}
	for idler: PackedInt64Array in [RenderingServer.instances_cull_convex(kam.get_frustum(), kok.world_3d.scenario),
			RenderingServer.instances_cull_aabb(AABB(Vector3.ONE * -50000.0, Vector3.ONE * 100000.0), kok.world_3d.scenario)]:
		for id in idler:
			if var_mi.has(id):
				continue
			var_mi[id] = true
			var g := instance_from_id(id) as GeometryInstance3D
			if g != null and g.layers != 0:
				gor.append(g)
	# Bu dünyayı çeken başka görünümler yarım sahneyi resmetmesin
	var baska: Array[RID] = []
	for v: SubViewport in kok.find_children("*", "SubViewport", true, false):
		if not v.disable_3d and v.find_world_3d() == kok.world_3d:
			baska.append(v.get_viewport_rid())
			RenderingServer.viewport_set_active(baska[-1], false)
	for g in gor:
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
	for g in gor:
		RenderingServer.instance_set_layer_mask(g.get_instance(), g.layers)
	var son_ms := _ciz(perde)      # hepsi birlikte
	for r in baska:
		RenderingServer.viewport_set_active(r, true)
	print("ISITMA parca=%d adim=%d toplam_ms=%d en_uzun_adim_ms=%d son_kare_ms=%d" % [gor.size(), adim, Time.get_ticks_msec() - t0, en, son_ms])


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
	return ms
