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


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		arg[kv[0]] = kv[1] if kv.size() > 1 else "1"
	await get_tree().process_frame
	await kur(Ist3d.acik("cadde"))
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
	for s in String(arg.get("saat", "gunduz")).split(","):
		Kare.saat_kur(self, s)
		for b: Array in liste:
			cam.global_position = b[1]
			cam.look_at(b[2], Vector3.UP)
			for i in 8:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var ad := String(b[0]) + ("" if s == "gunduz" else "_" + s)
			var im := get_viewport().get_texture().get_image()
			print("T10KARE ad=%s cizim=%d ilkel=%d%s" % [ad, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), (" mor=%d" % Kapsam.say(im)) if arg.has("mor") else ""])
			if arg.has("shots"):
				im.save_jpg(String(arg["shots"]).path_join(ad + ".jpg"), 0.92)
