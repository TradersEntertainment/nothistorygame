extends Node3D
## IST3D tezgâhı: 31o'nun ev evresi, şehrin (İstanbul v2) ve bölüm akışının dışında: SurHub "romanos" kesimi + FallenCity + ışık + (bayrak
## açıksa) kit. Aynı kurucular, aynı sayılar (chapter31o._sur_kur_v2 ve _house_phase); ~20 sn'de açılır. Sınamaların ortak tabanı.
##   … res://tests/_ist/ist3d_tezgah.tscn -- shots=KLASÖR kam=1,2 saat=gunduz,gece [mor=1] [hata=1] [goz=x,y,z,x,y,z] [--ist3d=cadde --ist3d-ara]
## Satırlar: TEZGAH kur_ms=… · T10KARE ad=… cizim=… ilkel=…
const Ist3d := preload("res://scripts/world/ist/ist3d.gd")
const SurHub := preload("res://scripts/world/ist/sur_set_hub.gd")
const Kare := preload("res://tests/_ist/ist3d_kare.gd")
const Kapsam := preload("res://tests/_ist/ist3d_kapsam.gd")

var _stage: Node3D
var _env: WorldEnvironment
var _sun: DirectionalLight3D
var sur_hub: Dictionary
var city: FallenCity
var kit: Node3D
var arg := {}


## Isınma kareleri çizilmeden geçer (yazılım çizicisinde kare 3–4 sn): parçacık ve akıtma ilerler, son kareler tam çizilir
func _isindir(n: int) -> void:
	RenderingServer.render_loop_enabled = false
	for i in n:
		await get_tree().process_frame
	RenderingServer.render_loop_enabled = true


func _ready() -> void:
	RenderingServer.render_loop_enabled = false
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await get_tree().process_frame
	await kur(Ist3d.acik("cadde"))
	RenderingServer.render_loop_enabled = true
	await _is()
	get_tree().quit()


func kur(yeni: bool) -> void:
	var t0 := Time.get_ticks_msec()
	_stage = Node3D.new()
	add_child(_stage)
	sur_hub = SurHub.kur(_stage, {"cerceve": IstBaglama.t31o() * SurHub.M8(), "kapi_acik": true})
	_sun = Night.environment(_stage, 0.006)
	for c in _stage.get_children():
		if c is WorldEnvironment:
			_env = c
	var e := _env.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	sm.sky_top_color = Color("4a86c8")
	sm.sky_horizon_color = Color("c8dcec")
	sm.ground_horizon_color = Color("a89878")
	Look.refresh(_env)
	e.tonemap_exposure = 0.92
	e.ambient_light_color = Color("c8ccd4")
	e.ambient_light_energy = 0.8
	e.fog_light_color = Color("c8d4e0")
	e.fog_density = 0.003
	_sun.light_color = Color("fff4e0")
	_sun.rotation_degrees = Vector3(-48, 150, 0)
	var b := Props.solid(_stage, Vector3(24, 0.6, 44.0), Vector3(0, -0.03 - 0.3, -26.0), Color.WHITE)
	b.get_child(0).visible = false
	city = FallenCity.new()
	city.v2 = true
	city.quiet = true
	city.reserve_right = Vector2(-72.2 + 0.4, -80.6 - 0.2)
	_stage.add_child(city)
	FallenCity.mood(_env.environment, _sun)
	_env.environment.fog_density = 0.006
	_sun.light_energy = 1.15
	var t1 := Time.get_ticks_msec()
	if yeni:
		kit = await Ist3d.kur(_stage, "cadde", {"plan": city.ev_plan, "kes": [sur_hub["tutucu"], city], "ates": city.fires, "kip": "gunduz_duman", "we": _env, "gunes": _sun, "gok": false})
	for i in 3:
		await get_tree().process_frame
	# GameState, yeni gelen ortama Look havasını bir kare sonra uygular; bölüm kendi değerini ondan sonra yazar. Aynısı (gerçek 31o'dan okundu):
	FallenCity.mood(_env.environment, _sun)
	_env.environment.tonemap_exposure = 0.92
	_env.environment.ambient_light_energy = 0.70
	_env.environment.fog_density = 0.006
	_sun.light_energy = 1.15
	if yeni and kit != null:
		Ist3d.saat("gunduz_duman", _env, _sun, false)
		if arg.has("ortam_k") or arg.has("gunes_k"):                       # ışık denemesi (oyuna girmez): kitin ortam payı ve güneşi çarpanla
			for ad in Ist3d.GOLGELENDIRICI:
				var m := Ist3d.malzeme(ad) as ShaderMaterial
				for k in ["gok_ust", "gok_ufuk", "yer_sekme"]:
					m.set_shader_parameter(k, (m.get_shader_parameter(k) as Vector3) * float(arg.get("ortam_k", 1.0)))
				m.set_shader_parameter("gunes_carpan", (m.get_shader_parameter("gunes_carpan") as Vector3) * float(arg.get("gunes_k", 1.0)))
	print("TEZGAH kur_ms=%d kit_ms=%d kit=%s" % [t1 - t0, Time.get_ticks_msec() - t1, kit != null])


## Bölümle aynı adlar: ist3d_kare'nin saat_kur'u bu düğümü de bölüm gibi okur
func _is() -> void:
	var cam := Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.05
	cam.fov = float(arg.get("fov", 70))
	cam.far = 4000.0
	add_child(cam)
	cam.make_current()
	var liste: Array = []
	if arg.has("goz"):
		var s := Array(String(arg["goz"]).split(",")).map(func(x): return float(x))
		for i in range(0, s.size(), 6):
			liste.append(["goz%d" % (i / 6), Vector3(s[i], s[i + 1], s[i + 2]), Vector3(s[i + 3], s[i + 4], s[i + 5])])
	else:
		for k in String(arg.get("kam", "1,2,3,4,5,6,7,8")).split(","):
			liste.append(Kare.KAMERA[int(k)])
	if arg.has("hata"):
		for ad in Ist3d.GOLGELENDIRICI:
			(Ist3d.malzeme(ad) as ShaderMaterial).set_shader_parameter("hata_ayikla", int(arg["hata"]))
	if arg.has("mor"):
		Kapsam.boya(_stage)
	if arg.has("halk"):                                                    # 31o'nun sokak halkı (ist3d_halk.gd); kişisiz tezgâh ölçüleri değişmesin diye seçmeli
		load("res://scripts/world/ist/ist3d_halk.gd").kur(_stage)
		for i in 90:
			await get_tree().physics_frame
	for s in String(arg.get("saat", "gunduz")).split(","):
		Kare.saat_kur(self, s)
		if arg.has("gok"):                                                 # gök denemesi: gok=sirus,obek,kayma,kume
			var gk := String(arg["gok"]).split_floats(",")
			for i in gk.size():
				(_env.environment.sky.sky_material as ShaderMaterial).set_shader_parameter(["sirus", "obek", "yon_kayma", "kume"][i], gk[i])
		if arg.has("gokt"):                                                # gokt=r,g,b: tepe ve orta rengin çarpanı
			var gt := String(arg["gokt"]).split_floats(",")
			var gm := _env.environment.sky.sky_material as ShaderMaterial
			for ad in ["tepe", "orta"]:
				print("GOKT ", ad, gm.get_shader_parameter(ad))
				gm.set_shader_parameter(ad, (gm.get_shader_parameter(ad) as Vector3) * Vector3(gt[0], gt[1], gt[2]))
		if arg.has("golge"):                                               # ışık denemesi: golge=saydamlık,harita boyu (0: gölge yok)
			var gg := String(arg["golge"]).split_floats(",")
			_sun.shadow_enabled = gg[0] > 0.0
			_sun.shadow_opacity = gg[0]
			if gg.size() > 1:
				RenderingServer.directional_shadow_atlas_set_size(int(gg[1]), true)
		for b: Array in liste:
			cam.global_position = b[1]
			cam.look_at(b[2], Vector3.UP)
			await _isindir(int(arg.get("isin", 6)))
			for i in 2:
				await RenderingServer.frame_post_draw
			if arg.has("sure"):                                               # kare süresi: sure=kare sayısı, ortanca (ms). Yazılım çizicisi: yalnız oranı anlamlı
				var L := []
				for i in int(arg["sure"]):
					var t := Time.get_ticks_usec()
					await RenderingServer.frame_post_draw
					L.append((Time.get_ticks_usec() - t) / 1000.0)
				L.sort()
				print("T10SURE ad=%s saat=%s ortanca_ms=%.1f en_az=%.1f" % [b[0], s, L[L.size() / 2], L[0]])
			if arg.has("pay") and kit != null:
				await _pay(String(b[0]))
			var ad := String(b[0]) + ("" if s == "gunduz" else "_" + s)
			var im := get_viewport().get_texture().get_image()
			print("T10KARE ad=%s cizim=%d ilkel=%d%s" % [ad, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), (" mor=%d" % Kapsam.say(im)) if arg.has("mor") else ""])
			if arg.has("shots"):
				im.save_jpg(String(arg["shots"]).path_join(ad + ".jpg"), 0.92)
			if arg.has("atessiz"):                                                 # ateş lambası ölçümü: aynı kare lambalar kapalıyken
				var lm := get_tree().root.find_children("Ist3dAtesIsigi*", "OmniLight3D", true, false).filter(func(l): return l.visible)
				for l in lm:
					l.visible = false
				for i in 3:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(String(arg["shots"]).path_join(ad + "_atessiz.png"))
				for l in lm:
					l.visible = true
				for i in 3:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(String(arg["shots"]).path_join(ad + "_atesli.png"))
			if arg.has("cizimpay"):                                                # her düğüm kapatılır, düşen çizim ve üçgen yazılır (düşük çözünürlükte koş: çizim sayısı değişmez)
				await _cizim_pay(ad)
			for d in String(arg.get("isikdene", "")).split(";", false):          # ışık denemesi: ad,ufuk r,g,b,tepe çarpanı,yer r,g,b,güneş çarpanı;…
				var v := d.split(",")
				var f := Array(v).map(func(x): return float(x))
				var eski := {}
				for mt in Ist3d.GOLGELENDIRICI:
					var m := Ist3d.malzeme(mt) as ShaderMaterial
					eski[mt] = {}
					for k in ["gok_ufuk", "gok_ust", "yer_sekme", "gunes_carpan"]:
						eski[mt][k] = m.get_shader_parameter(k)
					m.set_shader_parameter("gok_ufuk", Vector3(f[1], f[2], f[3]))
					m.set_shader_parameter("gok_ust", eski[mt]["gok_ust"] * f[4])
					m.set_shader_parameter("yer_sekme", Vector3(f[5], f[6], f[7]))
					m.set_shader_parameter("gunes_carpan", eski[mt]["gunes_carpan"] * f[8])
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(String(arg["shots"]).path_join("%s_%s.jpg" % [ad, v[0]]), 0.92)
				for mt in Ist3d.GOLGELENDIRICI:
					for k in eski[mt]:
						(Ist3d.malzeme(mt) as ShaderMaterial).set_shader_parameter(k, eski[mt][k])


## Kare süresinin payları: her satırda bir şey kapatılır, ortanca süre yazılır, geri açılır (yazılım çizicisi: oran anlamlı)
func _pay(kam: String) -> void:
	var duman := kit.find_children("Ist3dAtes", "MultiMeshInstance3D", true, false)
	var lamba := kit.find_children("*", "OmniLight3D", true, false)
	var ag := kit.find_children("*", "MeshInstance3D", true, false)
	var duz := StandardMaterial3D.new()
	duz.albedo_color = Color("b0a080")
	var g := func(L: Array, v: bool) -> void:
		for n: Node3D in L:
			n.visible = v
	var gok := _env.environment.sky
	var hal := {
		"hepsi": [func(): pass, func(): pass],
		"duman_yok": [g.bind(duman, false), g.bind(duman, true)],
		"lamba_yok": [g.bind(lamba, false), g.bind(lamba, true)],
		"golge_yok": [func(): _sun.shadow_enabled = false, func(): _sun.shadow_enabled = true],
		"gok_eski": [func(): _env.environment.sky = Sky.new(), func(): _env.environment.sky = gok],
		"duz_malzeme": [func(): for n in ag: n.set_meta("mo", n.material_override); n.material_override = duz, func(): for n in ag: n.material_override = n.get_meta("mo")],
		"kit_yok": [func(): kit.visible = false, func(): kit.visible = true],
	}
	for ad: String in hal:
		(hal[ad][0] as Callable).call()
		var L := []
		for i in 3:
			await RenderingServer.frame_post_draw
		for i in 5:
			var t := Time.get_ticks_usec()
			await RenderingServer.frame_post_draw
			L.append((Time.get_ticks_usec() - t) / 1000.0)
		L.sort()
		print("T10PAY %s %s ortanca_ms=%.0f" % [kam, ad, L[2]])
		(hal[ad][1] as Callable).call()


func _cizim_pay(ad: String) -> void:
	var say := func() -> Vector2i:
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		return Vector2i(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
	var tam: Vector2i = await say.call()
	var L: Array = []
	for n: Node3D in kit.find_children("*", "VisualInstance3D", true, false):
		if n.visible:
			n.visible = false
			var v: Vector2i = await say.call()
			n.visible = true
			if v != tam:
				L.append([tam.x - v.x, tam.y - v.y, String(n.name)])
	L.sort_custom(func(p, q): return p[0] > q[0])
	print("CIZIMPAY ", ad, " tam=", tam)
	for q in L:
		print("CIZIMPAY   ", q[0], " ", q[1], " ", q[2])
