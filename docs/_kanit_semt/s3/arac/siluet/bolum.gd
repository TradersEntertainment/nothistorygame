extends Node3D
## Bölüm setinde siluet denemesi (kos.sh -s …/bolum.tscn): sahne=ordugah|galata|sur  kamera=DOSYA out=KLASÖR isik=kendi,gunduz,aksam,gece siluet=yeni|eski|yok
## ordugah = 43o'nun seti (CampDay), galata = 10G'nin seti, sur = 22'nin seti (SurSetSahne, mesoteikhion). Kamera noktaları bölümün yerel metresi;
## "yer": 1 ise y zeminin üstüdür (ordugah).
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
const SIL := "res://scripts/world/ist/semt/ozel_siluet.gd"
var ay := {}
var cam: Camera3D
var bas := {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			ay[kv[0]] = kv[1]
	var en := int(ay.get("en", "960"))
	get_window().size = Vector2i(en, en * 9 / 16)
	cam = Camera3D.new()
	cam.far = 4000.0
	cam.near = 0.1
	add_child(cam)
	cam.current = true
	RenderingServer.render_loop_enabled = false
	var t0 := Time.get_ticks_msec()
	var yeni := String(ay.get("siluet", "yeni"))
	match String(ay["sahne"]):
		"ordugah":
			var d := CampDay.new()
			add_child(d)
			_eski_degis(d.world, "camp", yeni)
		"galata":
			var g := Galata.new()
			g.rowboat = true
			add_child(g)
			_eski_degis(g.world, "galata", yeni)
		"sur":
			var ss := SurSetSahne.new()
			ss.sur = SurSet.yeni("mesoteikhion")
			add_child(ss)
			if yeni == "yeni":
				load(SIL).call("sur", ss, ss.sur.a.xf * Transform3D(Basis.IDENTITY, -ss.sur.ofs))
	print("BOLUM kurulum_ms=%d" % (Time.get_ticks_msec() - t0))
	_calis.call_deferred()


func _eski_degis(f: Node3D, bolge: String, yeni: String) -> void:
	if yeni == "eski" or f == null:
		return
	var hw: HornWorld = f.find_children("*", "HornWorld", true, false)[0]
	if hw._skyline != null:
		hw._skyline.free()
	hw._skyline = null
	if yeni == "yeni":
		hw._skyline = load(SIL).call("eski", hw, hw._free, bolge, hw.keep)


func _calis() -> void:
	var we: WorldEnvironment = find_children("*", "WorldEnvironment", true, false)[0]
	var gun: DirectionalLight3D
	for l: DirectionalLight3D in find_children("*", "DirectionalLight3D", true, false):
		if gun == null or l.light_energy > gun.light_energy:
			gun = l
	for i in 12:
		await get_tree().process_frame
	var K: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ay["kamera"]))
	DirAccess.make_dir_recursive_absolute(ay["out"])
	var sec := String(ay.get("kare", "")).split(",", false)
	for kip: String in String(ay.get("isik", "kendi")).split(","):
		if kip != "kendi":
			Gun.ortama(kip, we, gun)
			if kip == "gunduz":
				gun.rotation_degrees = Vector3(-46, 130, 0)
			we.environment.glow_enabled = true
			we.environment.adjustment_enabled = true
			if ay["sahne"] == "sur":
				# v2 yönü: güneş kitin tablosunda v2 çerçevesinde
				var x: Transform3D = (find_children("*", "SurSetSahne", false, false)[0] as SurSetSahne).sur.a.xf
				gun.global_basis = x.basis.inverse() * gun.global_basis
		for k: String in K[ay["sahne"]]:
			if not sec.is_empty() and not k in sec:
				continue
			var q: Dictionary = K[ay["sahne"]][k]
			cam.fov = float(q.get("fov", 70.0))
			cam.global_position = _n(q["goz"], q)
			cam.look_at(_n(q["bak"], q), Vector3.UP)
			await get_tree().create_timer(0.5).timeout
			for i in 30:
				await get_tree().process_frame
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			var pr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			var img := get_viewport().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			img.save_jpg(String(ay["out"]).path_join("%s_%s_%s.jpg" % [ay["sahne"], k, kip]), 0.9)
			RenderingServer.render_loop_enabled = false
			var e := we.environment
			print("BOLUM %s %s cizim=%d ucgen=%d pus=%s %.5f mod=%d gunes=%s %.2f %s ortam=%d %s %.2f poz=%.2f" % [k, kip, dc, pr, e.fog_light_color.to_html(false), e.fog_density,
				e.fog_mode, gun.light_color.to_html(false), gun.light_energy, gun.global_basis.z, e.ambient_light_source, e.ambient_light_color.to_html(false), e.ambient_light_energy, e.tonemap_exposure])
	print("BOLUM BITTI")
	get_tree().quit(0)


func _n(a: Array, q: Dictionary) -> Vector3:
	var p := Vector3(a[0], a[1], a[2])
	if q.has("yer") and ay["sahne"] == "ordugah":
		p.y += CampDay.height(p.x, p.z)
	return p
