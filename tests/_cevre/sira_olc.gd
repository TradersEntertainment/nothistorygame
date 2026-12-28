extends Node
## KİŞİ SIRASI ÖLÇÜMÜ (scripts/npc/kisi_sirasi.gd): asıl oyunu açar, bölüm oturunca sırayı açık/kapalı değiştirerek kare süresini ve kişilerin
## uçlarının (el, ayak, baş) ekranda kareden kareye sıçramasını yazar. Bağımsız değişkenler: --sirasn=<bekleme sn> --tur=<açık+kapalı tur> --kare=<klasör>
const Sira := preload("res://scripts/npc/kisi_sirasi.gd")
const Ara := preload("res://scripts/npc/ara_poz.gd")
var _bekle := 25.0
var _tur := 4
var _kare := ""
var _dt: Array[float] = []
var _son := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = -100000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sirasn="):
			_bekle = float(a.get_slice("=", 1))
		elif a.begins_with("--tur="):
			_tur = int(a.get_slice("=", 1))
		elif a.begins_with("--kare="):
			_kare = a.substr(7)
	var kok := get_tree().root
	(func() -> void:
		get_parent().remove_child(self)
		kok.add_child(self)
		get_tree().current_scene = null
		var b := (load("res://scenes/main.tscn") as PackedScene).instantiate()
		kok.add_child(b)
		get_tree().current_scene = b
		_kos()).call_deferred()


func _process(_d: float) -> void:
	var now := Time.get_ticks_usec()
	if _son > 0:
		_dt.append((now - _son) / 1000.0)
	_son = now


func _kisiler() -> Array:
	var l: Array = []
	for grp in ["persons", "soldiers"]:
		for n in get_tree().get_nodes_in_group(grp):
			var gd: Node = n.get_node_or_null("GDeri")
			if gd != null and gd.get("skel") != null and gd.get("_sr") != null and (n as Node3D).is_visible_in_tree() and n.get_viewport() == get_tree().root:
				l.append(gd)
	return l


func _yuzde(d: Array, p: float) -> float:
	if d.is_empty():
		return 0.0
	d.sort()
	return float(d[mini(int(d.size() * p), d.size() - 1)])


func _kos() -> void:
	while get_tree().current_scene == null or not get_tree().current_scene.scene_file_path.contains("chapter"):
		await get_tree().process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	Sira.acik = true
	print("SIRA sahne=%s yukleme_ms=%d" % [get_tree().current_scene.scene_file_path.get_file(), Time.get_ticks_msec()])
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < _bekle * 1000.0:
		await get_tree().process_frame
	var vp := get_tree().root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var haller := ["ara", "kapali"] if not OS.has_environment("SIRA_UC") else ["ara", "sira", "kapali"]
	var sonuc := {}
	var sic := {}
	for tur in _tur * haller.size():
		var ad: String = haller[tur % haller.size()]
		sonuc.get_or_add(ad, [])
		for g in _kisiler():      # kip değişmeden ara poz geri alınır (yoksa kapalıyken yazılan poz sınamayı bozar)
			g.ara_geri()
			if g._ara != null:
				g._ara.suruyor = false
				g._ara.kok = false
				g._ara._ilk = true
		Ara.sina_kotu = 0
		Sira.acik = ad != "kapali"
		Ara.acik = ad == "ara"
		for i in 12:
			await get_tree().process_frame
		var l := _kisiler()
		var s0 := Sira.say.duplicate()
		var once := {}
		_dt.clear()
		var n := 0
		var u0 := Time.get_ticks_msec()
		var son_us := 0
		var hz := {}      # uzaklık bandı -> [kişi x sn, hesap]
		var a0 := Ara.say.duplicate()
		while n < 60 or Time.get_ticks_msec() - u0 < 2500:
			await get_tree().process_frame
			n += 1
			son_us += int(preload("res://scripts/npc/g_deri.gd").son_us)
			if Sira.acik:
				var f := Engine.get_process_frames()
				for g in l:
					if is_instance_valid(g) and g._sr != null:
						var b := "zor" if g._sr.zor else ("dis" if not g._sr.icinde else ("0-8" if g._sr.d < 8.0 else ("8-14" if g._sr.d < 14.0 else ("14-30" if g._sr.d < 30.0 else "30+"))))
						if b != "zor" and b != "dis":
							b += " hizli" if g._sr.v > 1.0 else " yavas"
						var h: Array = hz.get_or_add(b, [0.0, 0, 0.0])
						h[0] += get_process_delta_time()
						h[1] += int(g._sr.sira == f - 1)
						h[2] += g._sr.us * float(g._sr.sira == f - 1)
		var orta := _yuzde(_dt.duplicate(), 0.5)
		var ucda := _yuzde(_dt.duplicate(), 0.95)
		(sonuc[ad] as Array).append(orta)
		var s1 := Sira.say
		print("SIRA %s orta=%.1f ms p95=%.1f (%.0f kare/sn) kisi=%d tum_ms=%.1f cizim_cpu=%.1f gpu=%.1f | karede sirada %.1f hesap %.1f zorunlu %.1f" % [ad, orta, ucda, 1000.0 / maxf(orta, 0.1), l.size(),
			son_us / 1000.0 / n, RenderingServer.viewport_get_measured_render_time_cpu(vp), RenderingServer.viewport_get_measured_render_time_gpu(vp),
			float(s1[1] - s0[1]) / maxf(s1[0] - s0[0], 1.0), float(s1[2] - s0[2]) / maxf(s1[0] - s0[0], 1.0), float(s1[3] - s0[3]) / maxf(s1[0] - s0[0], 1.0)])
		if Sira.acik:
			var a1 := Ara.say
			var sat := PackedStringArray()
			for b: String in hz:
				sat.append("%s: %.1f kisi %.1f Hz %.0f us" % [b, hz[b][0] / ((Time.get_ticks_msec() - u0) / 1000.0), hz[b][1] / maxf(hz[b][0], 0.001), hz[b][2] / maxf(hz[b][1], 1)])
			print("SIRA dagilim %s | %s | ara yazma %.1f/kare %.2f ms/kare isin_sinir=%.1f sina_kotu=%d" % [ad, ", ".join(sat), float(a1[0] - a0[0]) / n, float(a1[2] - a0[2]) / 1000.0 / n, Sira.isin_sinir, Ara.sina_kotu])
		# sıçrama: ölçüm kare süresini uzatır, ayrı bölümde
		var kam := get_tree().root.get_camera_3d()
		for i in 60:
			await RenderingServer.frame_post_draw
			var od := 540.0 / tan(deg_to_rad(kam.fov) * 0.5)
			for g in l:
				if not is_instance_valid(g) or not is_instance_valid(g.kisi) or not kam.is_position_in_frustum(g.kisi.global_position + Vector3.UP):
					continue
				var m := kam.global_position.distance_to(g.kisi.global_position)
				var uc := PackedVector3Array()
				for b: int in g._sr.kem if g._sr != null else []:
					uc.append((g.skel as Skeleton3D).global_transform * (g.skel as Skeleton3D).get_bone_global_pose(b).origin)
				if once.has(g):
					var en := 0.0
					var o1: PackedVector3Array = once[g][0]
					var o2: PackedVector3Array = once[g][1]
					var tit := 0.0
					for j in mini(uc.size(), o1.size()):
						en = maxf(en, uc[j].distance_to(o1[j]))
						if o2.size() == uc.size():
							tit = maxf(tit, (uc[j] - 2.0 * o1[j] + o2[j]).length())
					var sn := "%s %s" % [ad, "0-8" if m < 8.0 else ("8-15" if m < 15.0 else ("15-30" if m < 30.0 else "30+"))]
					(sic.get_or_add(sn, []) as Array).append(en * od / maxf(m, 0.5))
					if o2.size() == uc.size():
						(sic.get_or_add("titreme " + sn, []) as Array).append(tit * od / maxf(m, 0.5))
				once[g] = [uc, once[g][0] if once.has(g) else PackedVector3Array()]
		if _kare != "" and tur < haller.size():
			for i in 6:
				for j in 3:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s_%s_%d.jpg" % [_kare, ad, i], 0.88)
	for ad: String in sonuc:
		print("SIRA SONUC %s ms=%s" % [ad, str((sonuc[ad] as Array).map(func(x: float) -> float: return snappedf(x, 0.1)))])
	var adlar := sic.keys()
	adlar.sort()
	for ad: String in adlar:
		var d: Array = sic[ad]
		print("SIRA sicrama_px %s orta=%.2f p90=%.1f p99=%.1f en=%.1f (%d)" % [ad, _yuzde(d, 0.5), _yuzde(d, 0.9), _yuzde(d, 0.99), _yuzde(d, 1.0), d.size()])
	print("SIRA bitti")
	get_tree().quit()
