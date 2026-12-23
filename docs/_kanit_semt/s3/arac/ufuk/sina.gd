extends Node3D
## Hafif sınama: v2 arazisi + deniz + eski köyler (şehir YOK), ozel_ufuk ile/ufuksuz, bütün kameralar tek açılışta.
##   GODOT=… ../kos.sh -s res://docs/_kanit_semt/s3/arac/ufuk/sina.tscn out=KLASÖR [yeni=1] [isik=gunduz,aksam] [kare=a,b] [en=960] [olc=1]
const Gun := preload("res://scripts/world/ist/ist3d_gun.gd")
const K := {   # göz (e, n, h oyun m), bakılan (e, n, h), fov
	"sarayburnu_adalar": [[850, 250, 6.0], [7600, -14500, 60.0], 70.0], "sarayburnu_dar": [[850, 250, 6.0], [7600, -14500, 60.0], 28.0],
	"marmara_guney": [[-600, -760, 9.0], [1200, -40000, 60.0], 70.0], "marmara_dar": [[-600, -760, 9.0], [6500, -40000, 60.0], 28.0],
	"bogaz_kd": [[600, 900, 100.0], [6800, 9500, 20.0], 70.0], "uskudar_bati": [[2900, 1900, 60.0], [-9000, 500, 20.0], 70.0],
	"yukari_dogu": [[1500, 1200, 100.0], [15400, -4200, 40.0], 70.0], "yukari_bati": [[-3000, 500, 100.0], [-16000, 2500, 20.0], 70.0],
	"adalar_yakin": [[850, 250, 6.0], [7900, -14500, 70.0], 13.0], "guney_yakin": [[-600, -760, 9.0], [3500, -30000, 200.0], 16.0], "bogaz_yakin": [[600, 900, 100.0], [6800, 9500, 20.0], 24.0],
	"dogu_yakin": [[1500, 1200, 100.0], [15400, -4200, 40.0], 24.0], "bati_yakin": [[-3000, 500, 100.0], [-16000, 2500, 20.0], 24.0],
	"yukari_kuzey": [[-2500, 3500, 100.0], [-3500, 16000, 20.0], 70.0], "yer_bati": [[-5200, 900, 1.7], [-16000, 2500, 20.0], 70.0]}
var cam: Camera3D
var ay := {}


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() == 2:
			ay[kv[0]] = kv[1]
	var en := int(ay.get("en", "960"))
	get_window().size = Vector2i(en, en * 9 / 16)
	cam = Camera3D.new()
	cam.far = 40000.0
	cam.near = 0.1
	add_child(cam)
	cam.current = true
	IstDunya.butce_us = 3000000
	IstDunya.sehir_bagla = false
	var t := Time.get_ticks_msec()
	var kipler := String(ay.get("isik", "gunduz")).split(",")
	var dunya := IstDunya.build(self, kipler[0] == "gece", Vector3.ZERO)
	dunya.izle = cam
	print("UFUKSINA dunya_ms=%d" % (Time.get_ticks_msec() - t))
	if ay.has("yeni"):
		var kok := Node3D.new()
		dunya.add_child(kok)
		load("res://scripts/world/ist/semt/ozel_ufuk.gd").kur(kok, "sina")
		if ay.has("olc"):            # ölçüm: pus tam (%100) → sırtın rengi göğün ufkuna eşit çıkmalı
			for t2 in get_tree().root.find_children("Ton", "Node", true, false):
				t2.set("en_az", 0.99999)
				t2.set("en_cok", 0.99999)
				t2.set("_imza", [])
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ay["out"])
	var we: WorldEnvironment = dunya.find_child("Gok", true, false)
	for ad: String in K:
		if ay.has("kare") and not ad in String(ay["kare"]).split(","):
			continue
		var q: Array = K[ad]
		cam.fov = q[2]
		cam.global_position = _yer(q[0])
		cam.look_at(_yer(q[1]), Vector3.UP)
		for i in 4:
			await get_tree().process_frame
		for kip: String in kipler:
			if kip != "oyun":            # oyun: dunya.gd'nin kendi göğü ve güneşi
				Gun.ortama(kip, we, dunya._sun)
				we.environment.fog_mode = Environment.FOG_MODE_EXPONENTIAL
				if kip == "gunduz":
					dunya._sun.rotation_degrees = Vector3(-46, 130, 0)
			dunya._pus_y = INF
			for i in 4:
				await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.save_jpg(String(ay["out"]).path_join("%s_%s%s.jpg" % [ad, kip, "" if ay.has("yeni") else "_eski"]), 0.93)
	print("UFUKSINA BITTI cizim=%d" % RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	get_tree().quit()


func _yer(q: Array) -> Vector3:
	var p := IstGeo.w2(q[0], q[1])
	return Vector3(p.x, maxf(IstGeo.h(p.x, p.y), 0.0) + float(q[2]), p.y)
