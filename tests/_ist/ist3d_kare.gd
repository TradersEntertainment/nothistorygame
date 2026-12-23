extends "res://tests/_ist/tasima13_kare.gd"
## IST3D örnek bölge kare aracı (ŞARTNAME §7): Bölüm 31o GERÇEK akışında açılır (ilk konuşmada bekler), sekiz kameradan
## tam boy kare alınır. Aynı araç önce ve sonra: `--ist3d=cadde` yeni kit, anahtarsız ya da `--ist3d=0` bugünkü görünüş.
##   xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --resolution 1920x1080 res://tests/_ist/ist3d_kare.tscn --
##     shots=KLASÖR [kam=1,2,3] [saat=gunduz,aksam,gece] [mor=1] [--ist3d=cadde]
##   mor=1: IST3DKAPSAM (ist3d_kapsam.gd): kit dışındaki her görünen ağ mor; karedeki mor pay yazılır.
## Satırlar: T10KARE_YUKLE · T10KARE ad=… cizim=… ilkel=… · IST3DKARE … · T10KARE_BITTI

const KAMERA := {
	1: ["1_ana", Vector3(0.8, 1.70, -31.0), Vector3(0.0, 6.0, -4.0)],
	2: ["2_kapi", Vector3(-1.4, 1.62, -8.2), Vector3(1.5, 2.6, -4.0)],
	3: ["3_tas", Vector3(3.6, 1.62, -4.65), Vector3(4.1, 1.5, -4.25)],
	4: ["4_cephe", Vector3(3.6, 1.62, -17.6), Vector3(4.5, 1.9, -16.4)],
	5: ["5_sacak", Vector3(0.0, 1.62, -27.5), Vector3(-4.5, 4.6, -23.5)],
	6: ["6_ekyeri", Vector3(2.2, 1.62, -7.6), Vector3(4.4, 0.15, -4.9)],
	7: ["7_kuleler", Vector3(-2.6, 1.62, -20.0), Vector3(5.0, 12.0, -4.0)],
	8: ["8_tonoz", Vector3(0.3, 1.62, -5.0), Vector3(-1.2, 4.2, -1.0)],
}

var kamlar: Array = [1, 2, 3, 4, 5, 6, 7, 8]
var saatler: Array = ["gunduz"]
var bekle_sn := 14.0
var goz: Array = []                 # ek kameralar: goz=x,y,z,x,y,z;x,y,z,x,y,z (göz, hedef)


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"kam": kamlar = Array(kv[1].split(",")).map(func(s): return int(s))
			"saat": saatler = Array(kv[1].split(","))
			"bekle": bekle_sn = float(kv[1])
			"goz":
				for q in kv[1].split(";"):
					var f := q.split_floats(",")
					goz.append(["goz%d" % goz.size(), Vector3(f[0], f[1], f[2]), Vector3(f[3], f[4], f[5])])
	super._ready()


func _surus() -> void:
	RenderingServer.render_loop_enabled = false                            # yalnız çekilen kareler çizilir (yazılım çizicisinde kare 4 sn); akış ve parçacık sürer
	await _kur31()
	for s: String in saatler:
		saat_kur(ch, s)
		await _bekle(1.5)
		for b: Array in kamlar.map(func(k): return KAMERA[k]) + goz:
			_kamera(b[1], b[2])
			await _bekle(1.2)
			await _akis_bekle(6.0)
			await _bekle(0.6)
			await _cek(String(b[0]) + ("" if s == "gunduz" else "_" + s))
	print("T10KARE_BITTI")
	get_tree().quit()


## Bölümü açar, cadde kurulunca döner (sınamalar da bunu kullanır)
func _kur31() -> void:
	var sc := load("res://scenes/chapter31o.tscn") as PackedScene
	var t0 := Time.get_ticks_msec()
	ch = sc.instantiate() as Node3D
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	while ch.get("city") == null and Time.get_ticks_msec() - t0 < 400000:
		await get_tree().process_frame
	print("T10KARE_YUKLE bolum=31o v2=%s yeni=%s ms=%d" % [IstBaglama.aktif(), bool(ch.get("sur_v2")), Time.get_ticks_msec() - t0])
	var kit: Script = load("res://scripts/world/ist/ist3d.gd")
	while kit.call("acik", "cadde") and not (kit.get("kurulu") as Dictionary).has("cadde") and Time.get_ticks_msec() - t0 < 900000:
		await get_tree().process_frame
	await _bekle(bekle_sn)


func _kamera(goz: Vector3, hedef: Vector3) -> void:
	if cam == null:
		cam = Camera3D.new()
		cam.fov = 70.0
		cam.far = 4000.0
		cam.near = 0.05
		ch.add_child(cam)
	cam.global_position = goz
	cam.look_at(hedef, Vector3.UP)
	cam.make_current()


## Saat (kare aracı için): gunduz = bölümün kendi hâli. aksam/gece: güneş GUN tablosunun satırı (ŞARTNAME §4), gök ve ortam
## oyunun kendi renkleri (Night.environment gecesi, Night.dawn alacası). Yeni kit açıksa bölümün Ist3dGun'u devralır.
static func saat_kur(bolum_: Node, s: String) -> void:
	if s == "gunduz":
		return
	var we: WorldEnvironment = bolum_.get("_env")
	var gunes: DirectionalLight3D = bolum_.get("_sun")
	if ResourceLoader.exists("res://scripts/world/ist/ist3d.gd"):
		var kit: Script = load("res://scripts/world/ist/ist3d.gd")
		if kit.call("acik", "cadde"):
			kit.call("saat", s, we, gunes)
			return
	var e := we.environment
	var sm := e.sky.sky_material as ProceduralSkyMaterial
	if s == "gece":
		sm.sky_top_color = Color("0b1330")
		sm.sky_horizon_color = Color("2a3560")
		sm.ground_horizon_color = Color("1c2238")
		sm.ground_bottom_color = Color("0a0d18")
		e.ambient_light_color = Color("6a7ab8")
		e.ambient_light_energy = 0.45
		e.tonemap_exposure = 1.1
		e.fog_light_color = Color("1a2240")
		e.fog_density = 0.012
		e.fog_sky_affect = 0.0
		gunes.light_color = Color("9fb4ff")
		gunes.light_energy = 0.55
		gunes.rotation_degrees = Vector3(-38, -150, 0)
		gunes.directional_shadow_max_distance = 22.0
	else:
		sm.sky_top_color = Color("4a5a8a")
		sm.sky_horizon_color = Color("f0a878")
		sm.ground_horizon_color = Color("a07868")
		e.ambient_light_color = Color("c8a8a0")
		e.ambient_light_energy = 0.8
		e.tonemap_exposure = 0.90
		e.fog_light_color = Color("c89880")
		e.fog_density = 0.0035
		gunes.light_color = Color("ff9a5a")
		gunes.light_energy = 1.30
		gunes.rotation_degrees = Vector3(-9, -95, 0)
		gunes.directional_shadow_max_distance = 60.0


func _cek(ad: String) -> void:
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	RenderingServer.render_loop_enabled = true
	for i in 3:                                                            # kademe geçişi ve gölge haritası otursun
		await RenderingServer.frame_post_draw
	_n += 1
	print("T10KARE ad=%s cizim=%d ilkel=%d" % [ad, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	if shots != "":
		get_viewport().get_texture().get_image().save_jpg(shots.path_join(ad + ".jpg"), 0.92)
	RenderingServer.render_loop_enabled = false
