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
## IŞIK YANINCA (28 Aralık, sahibinin denemesi): telefonla sağ tıkta flaş ve fener yanıyordu; motor her malzemeyi "yakınında nokta ışığı var",
## "huzme var", "ikisi birden" hâlleri için AYRI derler: ışık ilk yandığı karede ekrandaki bütün malzemeler yeniden derleniyordu (30o'da 14 program
## tek karede, 1-2 sn donma). Silah ağzı, kandil, patlama ışıkları da aynı. Şimdi her malzemeden BİR parça bu ışıklarla da çizilir. ISITISIK0=1: eskisi
## ISITDOK=1 (ölçüm): parçalar tek tek çizilir, en uzun sürenler günlüğe yazılır (hangi ağ, doku, gölgelendirici)

const ILK := 12             # ilk adımda çizilen parça
const HIZLI_MS := 40        # adım bundan kısaysa sıradaki iki kat
const YAVAS_MS := 110       # bundan uzunsa yarısı
const GERI_MS := 4000       # görüş dışında kalanlara ayrılan en uzun süre
const ISIK_MS := 6000       # ışıklı hâllere ayrılan en uzun süre (yalnız ilk açılışta dolar: sonuç diske yazılır, sonraki açılış okur)
static var DOK := OS.has_environment("ISITDOK")
static var _dok: Array = []      # [us, parça]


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
	var n := 1 if DOK else ILK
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
		if DOK:
			_dok.append([_us, gor[i - 1]])
			continue
		n = n * 2 if ms < HIZLI_MS else (maxi(1, n / 2) if ms > YAVAS_MS else n)
	var gn := _gerisi(kok, kam, geri, perde) if not geri.is_empty() else [0, 0, 0]
	en = maxi(en, gn[1])
	if OS.get_environment("ISITISIK0") != "1":
		en = maxi(en, _isikli(kok, kam, gor + geri, perde))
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
	var n := 1 if DOK else ILK
	var en := 0
	while i < geri.size() and (DOK or Time.get_ticks_msec() - t0 < GERI_MS):
		var son := mini(i + n, geri.size())
		for k in range(i, son):
			_goster(geri[k], true)
		var ms := _ciz(perde)
		for k in range(i, son):
			_goster(geri[k], false)
		i = son
		en = maxi(en, ms)
		if DOK:
			_dok.append([_us, geri[i - 1]])
			continue
		n = n * 2 if ms < HIZLI_MS else (maxi(1, n / 2) if ms > YAVAS_MS else n)
	RenderingServer.viewport_attach_camera(kok.get_viewport_rid(), kam.get_camera_rid())
	RenderingServer.free_rid(c)
	if DOK:
		_dok_yaz()
	return [i, en, Time.get_ticks_msec() - t0]


## Uzaklık sınırı geçici olarak kalkmış hâlde göster; sonra sınırı geri koyup yine gizle
static func _goster(g: GeometryInstance3D, ac: bool) -> void:
	var n := g.get_instance()
	if g.visibility_range_begin > 0.0 or g.visibility_range_end > 0.0:
		if ac:
			RenderingServer.instance_geometry_set_visibility_range(n, 0.0, 0.0, 0.0, 0.0, RenderingServer.VISIBILITY_RANGE_FADE_DISABLED)
		else:
			RenderingServer.instance_geometry_set_visibility_range(n, g.visibility_range_begin, g.visibility_range_end,
				g.visibility_range_begin_margin, g.visibility_range_end_margin, g.visibility_range_fade_mode as int)
	RenderingServer.instance_set_layer_mask(n, g.layers if ac else 0)


## Her malzeme türünden bir parça, oyuncunun açabileceği ışıkların altında bir kez çizilir (yakındaki önce) → en uzun adım ms.
## Işıklar yalnız çizim katmanında, çok geniş ve sönük: hiçbir şeyin rengi değişmez, perde de önde durur
static func _isikli(kok: Window, kam: Camera3D, hepsi: Array, perde: Node) -> int:
	var t0 := Time.get_ticks_msec()
	var o := kam.global_position
	var uz := {}
	for g: GeometryInstance3D in hepsi:
		uz[g] = g.global_position.distance_squared_to(o)
	var isik: GDScript = load("res://scripts/level/isik.gd")
	var ornek := {}      # malzeme türü + çoklu ağ mı -> parça
	var turu := {}       # malzeme -> türü (binlerce parça aynı malzemeyi taşır)
	for g: GeometryInstance3D in hepsi:
		var coklu := g is MultiMeshInstance3D
		var me: Mesh = (g as MeshInstance3D).mesh if g is MeshInstance3D else ((g as MultiMeshInstance3D).multimesh.mesh if coklu and (g as MultiMeshInstance3D).multimesh else null)
		if me == null:
			continue
		var mlz: Array = [g.material_override, g.material_overlay] if g.material_override != null else [g.material_overlay]
		if g.material_override == null:
			for si in me.get_surface_count():
				mlz.append((g as MeshInstance3D).get_active_material(si) if g is MeshInstance3D else me.surface_get_material(si))
		for m0 in mlz:
			var m: Material = m0
			while m != null:
				if not turu.has(m):
					var t := ""
					if m is ShaderMaterial:
						t = str((m as ShaderMaterial).shader.get_instance_id()) if (m as ShaderMaterial).shader else ""
					elif m is BaseMaterial3D and (m as BaseMaterial3D).shading_mode != BaseMaterial3D.SHADING_MODE_UNSHADED:
						t = isik.anahtar(m)
						if t == "":
							t = str(m.get_instance_id())
					turu[m] = t
				var a: String = turu[m]
				if a != "":
					a += "|%d" % int(coklu)
					if not ornek.has(a) or uz[g] < uz[ornek[a]]:
						ornek[a] = g
				m = m.next_pass
	var sira := {}
	for a: String in ornek:
		sira[ornek[a]] = true
	var l := sira.keys()
	l.sort_custom(func(a: GeometryInstance3D, b: GeometryInstance3D) -> bool: return uz[a] < uz[b])
	var c := RenderingServer.camera_create()
	var kx := Transform3D(Basis.from_euler(Vector3(-PI / 2.0, 0, 0)), o + Vector3.UP * 20000.0)
	RenderingServer.camera_set_orthogonal(c, 30000.0, 1.0, 40000.0)
	RenderingServer.camera_set_transform(c, kx)
	RenderingServer.camera_set_cull_mask(c, kam.cull_mask)
	var cevre := kam.environment if kam.environment != null else kok.world_3d.environment
	if cevre != null:
		RenderingServer.camera_set_environment(c, cevre.get_rid())
	RenderingServer.viewport_attach_camera(kok.get_viewport_rid(), c)
	var spot := RenderingServer.spot_light_create()
	var omni := RenderingServer.omni_light_create()
	RenderingServer.light_set_param(spot, RenderingServer.LIGHT_PARAM_SPOT_ANGLE, 60.0)
	var gov: Array[RID] = []
	for r: RID in [spot, omni]:
		RenderingServer.light_set_param(r, RenderingServer.LIGHT_PARAM_ENERGY, 0.0001)
		RenderingServer.light_set_param(r, RenderingServer.LIGHT_PARAM_RANGE, 60000.0)
		var n := RenderingServer.instance_create2(r, kok.world_3d.scenario)
		RenderingServer.instance_set_transform(n, kx)
		gov.append(n)
	var en := 0
	var cizilen := 0
	var sureler := []
	# [huzme, nokta]: önce nokta (silah, patlama, kandil), sonra telefonun flaşı + feneri birlikte, sonra yalnız fener (çantada telefon varsa).
	# Oyuncunun yanındakiler bütün hâllerde önce: süre dolarsa kalan uzaktakiler olsun, onları sonraki açılış tamamlar
	var haller: Array = [[false, true], [true, true], [true, false]] if "phone" in GameState.bag else [[false, true]]
	var yakin := mini(40, l.size())
	for x: Array in [[0, yakin], [yakin, l.size()]]:
		for hal: Array in haller:
			var th := Time.get_ticks_msec()
			RenderingServer.instance_set_visible(gov[0], hal[0])
			RenderingServer.instance_set_visible(gov[1], hal[1])
			var i: int = x[0]
			var n := 2
			while i < int(x[1]) and Time.get_ticks_msec() - t0 < ISIK_MS:
				var son := mini(i + n, x[1])
				for k in range(i, son):
					_goster(l[k], true)
				var ms := _ciz(perde)
				for k in range(i, son):
					_goster(l[k], false)
				cizilen += son - i
				i = son
				en = maxi(en, ms)
				n = n * 2 if ms < HIZLI_MS else (maxi(1, n / 2) if ms > YAVAS_MS else n)
			sureler.append(Time.get_ticks_msec() - th)
	RenderingServer.viewport_attach_camera(kok.get_viewport_rid(), kam.get_camera_rid())
	for r: RID in [c, gov[0], gov[1], spot, omni]:
		RenderingServer.free_rid(r)
	print("ISITMA isikli tur=%d ornek=%d cizilen=%d/%d ms=%d hal_ms=%s en_uzun=%d" % [ornek.size(), l.size(), cizilen, l.size() * haller.size(), Time.get_ticks_msec() - t0, sureler, en])
	return en


## Ölçüm: ilk görülen gölgelendirici / doku / ağ başına toplam ve en uzun 60 parça (boş karenin süresi düşülmüş)
static func _dok_yaz() -> void:
	var us: Array = _dok.map(func(x: Array) -> int: return x[0])
	us.sort()
	var bos: int = us[us.size() / 2]
	var top := {}      # neden -> [sayı, us]
	var gordu := {}
	var sat: Array = []
	for x: Array in _dok:
		var g: GeometryInstance3D = x[1]
		var ek := maxi(0, int(x[0]) - bos)
		var me: Mesh = g.mesh if g is MeshInstance3D else (g.multimesh.mesh if g is MultiMeshInstance3D and g.multimesh else null)
		var yeni := PackedStringArray()
		if me != null and not gordu.has(me):
			gordu[me] = true
			yeni.append("ag")
		var mlz: Array = [g.material_override, g.material_overlay]
		for si in (me.get_surface_count() if me else 0):
			mlz.append(g.get_active_material(si) if g is MeshInstance3D else me.surface_get_material(si))
		var dokular := PackedStringArray()
		for m0 in mlz:
			var m: Material = m0
			while m != null:
				if not gordu.has(m):
					gordu[m] = true
					yeni.append("malzeme")
					var anah: Variant = m.shader if m is ShaderMaterial else load("res://scripts/level/isik.gd").anahtar(m)
					if not gordu.has(anah):
						gordu[anah] = true
						yeni.append("golgelendirici")
					for pr in m.get_property_list():
						if pr["type"] == TYPE_OBJECT:
							var t := m.get(pr["name"]) as Texture2D
							if t != null and not gordu.has(t):
								gordu[t] = true
								yeni.append("doku")
								dokular.append("%dx%d %s %s" % [t.get_width(), t.get_height(), t.get_class(), t.resource_path.get_file()])
				m = m.next_pass
		var ad := "+".join(yeni) if not yeni.is_empty() else "yeni bir sey yok"
		var tk := "golgelendirici" if "golgelendirici" in yeni else ("doku" if "doku" in yeni else ("ag" if "ag" in yeni else ("malzeme" if "malzeme" in yeni else "hicbiri")))
		if not top.has(tk):
			top[tk] = [0, 0]
		top[tk][0] += 1
		top[tk][1] += ek
		sat.append([ek, "%s | %s | %s" % [ad, String(g.get_path()).right(90), ", ".join(dokular)]])
	sat.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("ISITDOK parca=%d bos_kare_ms=%.2f %s" % [_dok.size(), bos / 1000.0, str(top)])
	for i in mini(60, sat.size()):
		print("ISITDOK %.1f ms  %s" % [sat[i][0] / 1000.0, sat[i][1]])


static var _us := 0

static func _ciz(perde: Node) -> int:
	var t := Time.get_ticks_msec()
	var tu := Time.get_ticks_usec()
	RenderingServer.force_draw(true, 0.0)
	_us = Time.get_ticks_usec() - tu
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
