extends Node3D
## G32: sarayın göz hizası (1,6 m) ve yakın (0,5–3 m) sonda kareleri + kurulum süresi ve çizim/üçgen ölçümü.
## Sonda (oynanış değil): kareler sonda_<ad>.png. Koşu:
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##     res://tests/_edirne32/yakin.tscn -- --yakin_out=<res:// ya da mutlak dizin>

## [ad, kamera, bakılan nokta] (saray yereli)
const KARELER := [
	["havuz_kenari", Vector3(-2.6, 1.6, 3.7), Vector3(0.0, 0.35, 0.0)],
	["havuz_yakin", Vector3(-1.2, 1.0, 2.9), Vector3(0.0, 0.45, 0.0)],
	["cinar_alti", Vector3(4.6, 1.6, 2.2), Vector3(8.0, 1.8, 6.0)],
	["cinar_yakin", Vector3(6.6, 1.6, 4.0), Vector3(8.0, 1.2, 6.0)],
	["simsir", Vector3(2.7, 1.1, 4.6), Vector3(1.25, 0.25, 7.6)],
	["okuma_halisi", Vector3(4.2, 1.6, 2.8), Vector3(6.1, 0.1, 4.4)],
	["gul_tarhlari", Vector3(6.0, 1.6, -11.0), Vector3(9.0, 0.2, -14.5)],
	["lale_tarhi", Vector3(13.0, 1.6, 9.0), Vector3(15.5, 0.2, 12.0)],
	["cardak", Vector3(-10.4, 1.6, 10.8), Vector3(-14.0, 1.0, 14.0)],
	["sus_havuzu", Vector3(-5.2, 1.6, 8.2), Vector3(-8.6, 0.4, 11.2)],
	["kapi", Vector3(0.0, 1.6, -11.0), Vector3(0.0, 2.6, -18.4)],
	["duvar_kose", Vector3(14.0, 1.6, -12.0), Vector3(22.0, 2.0, -19.0)],
	["servi_dizisi", Vector3(12.0, 1.6, 12.0), Vector3(20.4, 3.0, 14.0)],
	["dershane_dis", Vector3(0.6, 1.6, 7.0), Vector3(0.0, 2.0, 14.5)],
	["dershane_ic", Vector3(0.6, 1.9, 12.0), Vector3(0.0, 1.3, 16.6)],
	["dershane_tavan", Vector3(0.0, 1.8, 12.5), Vector3(0.0, 3.4, 15.5)],
	["dershane_rahle", Vector3(1.3, 1.3, 13.0), Vector3(0.7, 0.4, 14.6)],
	["dershane_pencere", Vector3(-1.0, 1.9, 14.6), Vector3(-4.5, 2.2, 15.9)],
	["kutuphane_dis", Vector3(9.0, 1.6, 1.0), Vector3(16.5, 1.8, 1.0)],
	["kutuphane_masasi", Vector3(15.3, 1.9, 1.0), Vector3(16.6, 0.9, 1.0)],
	["kutuphane_masa_yakin", Vector3(15.9, 1.5, 0.5), Vector3(16.7, 1.0, 1.2)],
	["kutuphane_raf", Vector3(17.3, 1.9, -0.6), Vector3(17.3, 1.0, -2.8)],
	["kutuphane_pencere", Vector3(15.0, 1.8, 1.0), Vector3(19.7, 1.8, 1.0)],
	["kutuphane_tavan", Vector3(15.0, 1.8, 1.0), Vector3(16.5, 3.9, 1.5)],
	["usturlap", Vector3(17.4, 1.7, 0.6), Vector3(18.5, 1.5, -0.15)],
	["harita_kursu", Vector3(16.0, 1.7, 1.5), Vector3(13.5, 1.5, 4.6)],
	["vlad_kosesi", Vector3(-12.8, 1.6, -4.6), Vector3(-15.0, 0.5, -3.3)],
	["vlad_yakin", Vector3(-14.2, 1.2, -4.2), Vector3(-15.0, 0.5, -3.3)],
	["mangal", Vector3(-15.2, 1.4, -5.6), Vector3(-16.4, 0.5, -4.9)],
	["nisan", Vector3(-15.6, 1.6, -8.4), Vector3(-16.5, 1.0, -12.2)],
	["rehine_odalari", Vector3(-13.6, 1.6, -7.0), Vector3(-20.0, 1.8, -6.0)],
	["ufuk_cami", Vector3(0.0, 1.6, 2.0), Vector3(-55.0, 22.0, 150.0)],
	["ufuk_eski_cami", Vector3(0.0, 1.6, 2.0), Vector3(70.0, 15.0, 120.0)],
	["ufuk_muradiye", Vector3(0.0, 1.6, 2.0), Vector3(230.0, 30.0, -30.0)],
	["rehine_on", Vector3(-15.6, 1.5, -6.0), Vector3(-19.6, 1.4, -6.0)],
	["avlu_ust", Vector3(-14.5, 9.0, -5.9), Vector3(-17.0, 0.0, -6.0)],
	["kapi_ust", Vector3(0.0, 10.0, -13.0), Vector3(0.0, 0.0, -18.6)],
	["genel_kuzey", Vector3(6.0, 7.0, -15.0), Vector3(0.0, 0.0, 6.0)],
	["genel_bati", Vector3(10.0, 6.0, 8.0), Vector3(-15.0, 0.0, -6.0)],
]

var out := "res://docs/_kanit_edirne32/kare/sonda/"
var cam: Camera3D
var palace: Node3D


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--yakin_out="):
			out = a.trim_prefix("--yakin_out=")
	if not out.ends_with("/"):
		out += "/"
	var dir := ProjectSettings.globalize_path(out)
	DirAccess.make_dir_recursive_absolute(dir)
	var we := WorldEnvironment.new()
	we.environment = EdirnePalace.make_env()
	add_child(we)
	var t0 := Time.get_ticks_usec()
	palace = EdirnePalace.new()
	palace.position = Vector3(3000.0, 0.0, 0.0)
	add_child(palace)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	print("EDIRNE32 kurulum_ms=%.0f" % ms)
	cam = Camera3D.new()
	cam.far = 1500.0
	add_child(cam)
	cam.current = true
	await _kareler(dir)
	get_tree().quit()


func _kareler(dir: String) -> void:
	for i in 12:
		await get_tree().process_frame
	for k: Array in KARELER:
		var from: Vector3 = palace.to_global(k[1])
		var to: Vector3 = palace.to_global(k[2])
		cam.global_position = from
		cam.look_at(to)
		cam.fov = 70.0
		for i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var ci := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var tri := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		print("EDIRNE32 kare=%s cizim=%d ucgen=%d" % [k[0], ci, tri])
		get_viewport().get_texture().get_image().save_png(dir + "sonda_%s.png" % k[0])
	print("EDIRNE32 BITTI")
