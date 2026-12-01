extends "res://tests/_ist/bakis_kare.gd"
## G26 kare aracı (bakis_kare üstüne): bölüm GERÇEK akışında (otomatik oyun) açılır, `bas` sn sonra dünya durur ve verilen
## bakışlardan TAM BOY kareler alınır; önce/sonra aynı araçla (önce: GMODEL=0 ortamıyla). Bakış listesi:
##   bakislar="ad:x,y,z,yaw,egim;ad2:…"   (yaw derece: 0 = +z'ye bakar; egim derece: aşağı eksi)
##   hedef="ad:x,y,z,hx,hy,hz;…"          (göz → hedef noktası)
## Kullanım: xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##   res://tests/_mekan26/kare.tscn -- bolum=9 shots=KLASÖR bas=25 bakislar="goz:0,1.6,-10,180,-5" [onek=once_]
## Satırlar: M26KARE ad=… cizim=… ucgen=… · M26KARE_BITTI
## Bölüm akışına kanca koymaz (iskele bölüme girmez): yalnız sahneyi okur.

var bakislar := ""
var hedefler := ""
var onek := ""
var bekle_ad := ""     # bu adlı düğüm sahnede belirene dek bekle (ör. "OtagHall")


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"bakislar": bakislar = kv[1]
			"hedef": hedefler = kv[1]
			"onek": onek = kv[1]
			"bekle": bekle_ad = kv[1]
	super._ready()
	if bakislar != "" or hedefler != "":
		bak = "m26"


func _tam_boy() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(maxf(bas, 1.0) * 1000.0):
		await get_tree().process_frame
	if bekle_ad != "":
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 240000 and get_tree().root.find_child(bekle_ad, true, false) == null:
			await get_tree().process_frame
		for k in 90:
			await get_tree().process_frame
	get_tree().paused = true
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	_kam.fov = 70.0
	_kam.make_current()
	var liste: Array = []
	for e in bakislar.split(";", false):
		var p := e.split(":")
		var v := p[1].split(",")
		var goz := Vector3(float(v[0]), float(v[1]), float(v[2]))
		var yaw := deg_to_rad(float(v[3]))
		var eg := deg_to_rad(float(v[4]) if v.size() > 4 else 0.0)
		var yon := Vector3(sin(yaw) * cos(eg), sin(eg), cos(yaw) * cos(eg))
		liste.append([p[0], goz, goz + yon * 10.0])
	for e in hedefler.split(";", false):
		var p := e.split(":")
		var v := p[1].split(",")
		liste.append([p[0], Vector3(float(v[0]), float(v[1]), float(v[2])), Vector3(float(v[3]), float(v[4]), float(v[5]))])
	for it: Array in liste:
		var goz: Vector3 = it[1]
		var hd: Vector3 = it[2]
		_kam.global_position = goz
		var up := Vector3.UP if absf((hd - goz).normalized().y) < 0.98 else Vector3.FORWARD
		_kam.look_at(hd, up)
		for k in 5:
			await RenderingServer.frame_post_draw
		var cz := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var tr := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		if shots != "":
			get_viewport().get_texture().get_image().save_jpg(shots.path_join("%s%s_%s.jpg" % [onek, bolum, it[0]]), 0.9)
		print("M26KARE ad=%s%s_%s cizim=%d ucgen=%d goz=%s" % [onek, bolum, it[0], cz, tr, goz])
	print("M26KARE_BITTI bolum=%s" % bolum)
	_bitir("bak")
