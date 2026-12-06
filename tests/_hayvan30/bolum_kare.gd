extends "res://tests/_ist/bakis_kare.gd"
## G30 bölüm kareleri (bakis_kare üstüne): bölüm GERÇEK akışında (otomatik oyun) açılır, `bas` sn sonra (ya da `bekle`
## sınıfından bir hayvan sahnede belirince) dünya durur; oyuncunun gerçek bakışından bir kare, sonra en yakın `en_cok` hayvanın
## her birine göz hizasından (1,6 m) yan ve 3/4 kare. Önce/sonra aynı araçla (önce: HAYVAN=0).
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 --resolution 1600x900 \
##     res://tests/_hayvan30/bolum_kare.tscn -- bolum=26 shots=KLASÖR bas=20 [sinif=Horse] [en_cok=3] [onek=sonra_] [uzak=1]
## uzak=1: ayrıca oyuncudan 70 m ve 300 m geriden (yükseltilmiş) kareler (çoklu/uzak hayvan katmanı).
## Satırlar: HAYVANBOLUMKARE ad=… cizim=… ucgen=… · HAYVANBOLUMKARE_BITTI

var sinif := ""
var onek := ""
var uzak := false
var dur_kare := false


func _ready() -> void:
	for a: String in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		if kv.size() < 2:
			continue
		match kv[0]:
			"sinif": sinif = kv[1]
			"onek": onek = kv[1]
			"uzak": uzak = kv[1] == "1"
	super._ready()
	bak = "g30"


func _hayvanlar() -> Array:
	var out: Array = []
	var siniflar := sinif.split(",", false)
	for n in get_tree().root.find_children("*", "Node3D", true, false):
		var gn := str((n.get_script() as Script).get_global_name()) if n.get_script() != null else ""
		if siniflar.is_empty():
			if n.is_in_group("hayvanlar"):
				out.append(n)
		elif gn in siniflar and (n as Node3D).is_visible_in_tree():
			out.append(n)
	return out


func _tam_boy() -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(maxf(bas, 1.0) * 1000.0) or (sinif != "" and _hayvanlar().is_empty() and Time.get_ticks_msec() - t0 < 240000):
		await get_tree().process_frame
	for k in 20:
		await get_tree().process_frame
	var pl: Node3D = ch.get("player")
	# 1. oyuncunun gerçek bakışı (oyunun kamerası)
	for n in get_tree().root.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	await _kaydet(onek + "oyuncu")
	get_tree().paused = true
	_kam.fov = 60.0
	_kam.make_current()
	var hl := _hayvanlar()
	var ref: Vector3 = pl.global_position if pl else Vector3.ZERO
	hl.sort_custom(func(a: Node3D, b: Node3D) -> bool: return a.global_position.distance_to(ref) < b.global_position.distance_to(ref))
	var i := 0
	for h: Node3D in hl:
		if i >= en_cok:
			break
		var p := h.global_position
		var yan := h.global_basis.x.normalized()
		var on := h.global_basis.z.normalized()
		_kam.global_position = p + yan * 5.0 + Vector3(0, 1.6, 0)
		_kam.look_at(p + Vector3(0, 1.0, 0))
		await _kaydet("%shayvan%d_yan" % [onek, i])
		_kam.global_position = p + (yan + on).normalized() * 4.5 + Vector3(0, 1.6, 0)
		_kam.look_at(p + Vector3(0, 0.9, 0))
		await _kaydet("%shayvan%d_34" % [onek, i])
		i += 1
	if uzak and pl:
		var ileri := -(pl.global_basis.z).normalized()
		for d: float in [70.0, 300.0]:
			_kam.global_position = pl.global_position - ileri * d + Vector3(0, 1.6 + d * 0.08, 0)
			_kam.look_at(pl.global_position + Vector3(0, 1.0, 0))
			await _kaydet("%suzak_%d" % [onek, int(d)])
	print("HAYVANBOLUMKARE_BITTI n=%d" % hl.size())
	get_tree().quit()


func _kaydet(ad: String) -> void:
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute(shots)
	im.save_png("%s/%s_%s.png" % [shots, bolum, ad])
	var ciz := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var ucg := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	print("HAYVANBOLUMKARE ad=%s_%s cizim=%d ucgen=%d" % [bolum, ad, ciz, ucg])
