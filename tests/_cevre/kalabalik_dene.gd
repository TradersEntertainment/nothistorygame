extends Node3D
## CANLI KALABALIK DENEMESİ: donuk ↔ canlı aynı açıdan kare ve kare süresi.
## bash C:/oyun/arac/kalabalik_dene.sh <etiket> [--sn=3]  → C:/oyun/kare/hareket/kalabalik/<etiket>/*.jpg, log: KDENE …
const Canli := preload("res://scripts/npc/kalabalik_canli.gd")
var _a := {}
var cam: Camera3D
var out := ""


func _ready() -> void:
	for s in OS.get_cmdline_user_args():
		var i := s.find("=")
		if s.begins_with("--") and i > 0:
			_a[s.substr(2, i - 2)] = s.substr(i + 1)
	GameState.settings["quality"] = 3
	GameState.apply_settings()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("9fb4c8")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d8d4cc")
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	we.environment = e
	add_child(we)
	var g := DirectionalLight3D.new()
	g.rotation_degrees = Vector3(-42, 35, 0)
	g.shadow_enabled = true
	add_child(g)
	var z := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(200, 200)
	z.mesh = pm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("7d7458")
	z.material_override = m
	add_child(z)
	cam = Camera3D.new()
	cam.fov = 62
	add_child(cam)
	cam.global_position = Vector3(0, 1.65, 0)
	cam.look_at(Vector3(0, 1.3, -10))
	cam.current = true
	(load("res://scripts/level/isik.gd") as GDScript).call("kur", get_tree().root)
	_kos.call_deferred()


func _kisiler() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = 1453
	var l: Array = []
	var tur := [Crowd.ott(0), Crowd.ott(1), Crowd.ott(2, "sword_shield"), Crowd.ott(3, "bow"), Crowd.byz(0), Crowd.byz(1, "spear_shield"),
		{"side": "C", "coat": Color("6a5040"), "hat": "turban"}, {"side": "C", "coat": Color("8a6a4a"), "hat": "turban"}, {"side": "C", "coat": Color("4a3a2e"), "hat": "none"}, Crowd.ott(4, "")]
	for i in 90:
		var d := 3.2 + 0.52 * i
		var x := r.randf_range(-0.42, 0.42) * d
		l.append([Transform3D(Basis(Vector3.UP, r.randf_range(-0.9, 0.9)), Vector3(x, 0, -d)), tur[i % tur.size()]])
	return l


func _kare(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, ad], 0.9)


func _olc(ad: String, sn: float) -> void:
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	for i in 20:
		await get_tree().process_frame
	var t := Time.get_ticks_usec()
	var k: Array[float] = []
	var gp: Array[float] = []
	var cp: Array[float] = []
	while Time.get_ticks_usec() - t < sn * 1e6:
		var a := Time.get_ticks_usec()
		await get_tree().process_frame
		k.append((Time.get_ticks_usec() - a) / 1000.0)
		gp.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		cp.append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
	k.sort()
	gp.sort()
	cp.sort()
	var h := k.size() / 2
	print("KDENE %s kare=%d orta_ms=%.2f p95=%.2f gpu=%.2f cizim_cpu=%.2f ucgen=%d cizim=%d" % [ad, k.size(), k[h], k[int(k.size() * 0.95)], gp[h], cp[h],
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


func _kos() -> void:
	var sn := float(_a.get("sn", "3"))
	out = "C:/oyun/kare/hareket/kalabalik/%s" % _a.get("et", "dene")
	DirAccess.make_dir_recursive_absolute(out)
	var l := Crowd.place(self, _kisiler())
	for i in 30:
		await get_tree().process_frame
	await _olc("donuk", sn)
	await _kare("donuk")
	var t := Time.get_ticks_msec()
	Crowd.idle_vary(l)
	await get_tree().create_timer(0.5).timeout
	var k = get_node_or_null("KalabalikCanli")
	if k == null:
		print("KDENE katman yok (CROWDCANLI0?)")
		await _olc("kapali", sn)
		get_tree().quit()
		return
	var en := 0.0
	while k._piser or k.sayi == 0:
		var a := Time.get_ticks_usec()
		await get_tree().process_frame
		var ms := (Time.get_ticks_usec() - a) / 1000.0
		en = maxf(en, ms)
		if ms > 40.0:
			print("KDENE takilma %.0f ms  sn=%.1f sira=%d" % [ms, (Time.get_ticks_msec() - t) / 1000.0, k._sira.size()])
		if Time.get_ticks_msec() - t > 240000:
			break
	print("KDENE pisme_sn=%.1f en_uzun_kare_ms=%.0f figur=%d" % [(Time.get_ticks_msec() - t) / 1000.0, en, k._cizim.size()])
	await get_tree().create_timer(1.0).timeout
	print("KDENE canli=%d" % k.sayi)
	await _kare("canli")
	await _olc("canli", sn)
	for i in 12:
		await _kare("film_%02d" % i)
		await get_tree().create_timer(0.75).timeout
	# Yürüyen kamera: geçişte kimse kaybolmasın, iki kez çizilmesin
	for i in 6:
		cam.global_position.z -= 5.0
		await get_tree().create_timer(0.9).timeout
		await _kare("yuru_%02d" % i)
		print("KDENE yuru %d canli=%d" % [i, k.sayi])
	# Sıcak önbellek: aynı figür diskten kaç ms'de gelir
	var F := Canli.Figur
	for q in k.kume.slice(0, 40):
		var key: String = F._anahtar(q["t"])
		if F._hazir.has(key) and not q.has("olculdu"):
			F._hazir.erase(key)
			var a := Time.get_ticks_usec()
			F.al(q["t"])
			print("KDENE diskten %.0f ms %s" % [(Time.get_ticks_usec() - a) / 1000.0, k._key(q["t"])])
			await get_tree().process_frame
	print("KDENE BITTI")
	get_tree().quit()
