extends "res://tests/_agiz33e/cek.gd"
## G33f STATİK POZ KARELERİ (oyun içi, gerçek bölüm sahnesi ve ışığı): konuşan bulunur (cek.gd gibi), yakın kamera
## (cek.gd yakın planı: aynı açı/uzaklık), sonra yüz ağırlıkları sırayla vizem pozlarına sabitlenir (g_deri_yuz.gd
## _hedefler'in dönüşümüyle: çene × cene_a / konusma, yuvarlak × kose_o, geniş × kose_e; KAPALI'da agiz_m) ve her poz
## için bir kare (ağız ortalı 360×270 kırpım) kaydedilir. Ses/çizelge yok; yalnız görünüş incelemesi için.
## Kullanım: godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_agiz33f/poz.tscn --
##   --bolum=43o --spk=SPK_FATIH --cikti=/mutlak/dizin [--pozlar=DINLENME,ACIK,GENIS_E,GENIS_I,YUVARLAK_O,YUVARLAK_U,KAPALI]

var pozlar: PackedStringArray = ["DINLENME", "ACIK", "GENIS_E", "GENIS_I", "YUVARLAK_O", "YUVARLAK_U", "KAPALI", "ORTA"]
var _sabit := {}
var _sabit_acik := false


func _ready() -> void:
	if get_parent() != get_tree().root or get_tree().current_scene == self:
		for a in OS.get_cmdline_user_args():
			var kv := a.trim_prefix("--").split("=", true, 1)
			if kv.size() < 2:
				continue
			match kv[0]:
				"bolum": bolum = kv[1]
				"spk": spk = kv[1]
				"cikti": cikti = kv[1]
				"bekle": bekle = float(kv[1])
				"pozlar": pozlar = kv[1].split(",")
		var h: Node = (get_script() as GDScript).new()
		for p in ["bolum", "spk", "cikti", "bekle", "pozlar"]:
			h.set(p, get(p))
		h.name = "Agiz33fPoz"
		get_tree().root.add_child.call_deferred(h)
		get_tree().change_scene_to_file.call_deferred("res://scenes/chapter%s.tscn" % bolum)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100000
	DirAccess.make_dir_recursive_absolute(cikti)
	Engine.time_scale = HIZ
	await get_tree().create_timer(bekle).timeout
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	var w := 0.0
	while hud and hud.line_open and w < 20.0:
		await get_tree().process_frame
		w += get_process_delta_time()
	Engine.time_scale = 1.0
	hud._fade.color = Color(0, 0, 0, 0)
	hud.visible = false
	_oyun_kam = get_viewport().get_camera_3d()
	_kam = Camera3D.new()
	_kam.far = 12.0
	get_tree().root.add_child(_kam)
	_kisi = hud.find_speaker(spk)
	if _kisi == null or not is_instance_valid(_kisi) or str(_kisi.get_meta("spk", "")) != spk:
		_kisi = await _yarat(hud)
	if _kisi == null:
		print("AGIZ33F HATA konusan yok")
		get_tree().quit()
		return
	var g = _kisi.get_node_or_null("GDeri")
	var y = g._yuz if g else null
	if y == null:
		print("AGIZ33F HATA yuz yok")
		get_tree().quit()
		return
	print("AGIZ33F KISI model=%s cene_a=%.3f konusma=%.3f kose_o=%.3f kose_e=%.3f" % [str(g.ad), y.cene_a, y.konusma, y.kose_o, y.kose_e])
	_kip = "yakin"
	_aci = -99.0
	_kamera_yerles("yakin")
	_kam.current = true
	for pz in pozlar:
		var vi := LipSync.AD.find(pz)
		if vi < 0:
			continue
		var p: Array = LipSync.POZ[vi]
		_sabit = {}
		for k in Yuz.IFADE + Yuz.EK_IFADE:
			_sabit[k] = 0.0
		_sabit["agiz_ac"] = float(p[0]) * y.cene_a / maxf(y.konusma, 0.01)
		_sabit["agiz_o"] = float(p[1]) * y.kose_o
		_sabit["agiz_e"] = float(p[2]) * y.kose_e
		if vi == LipSync.KAPALI:
			_sabit["agiz_m"] = 1.0
		if vi == LipSync.F:
			_sabit["agiz_f"] = 1.0
		_sabit_acik = true
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var sk: Skeleton3D = y.skel
		var orta := 0.5 * (sk.get_bone_global_pose(sk.find_bone("Agiz_R")).origin + sk.get_bone_global_pose(sk.find_bone("Agiz_L")).origin)
		var ap := get_viewport().get_camera_3d().unproject_position(sk.global_transform * orta)
		var r := Rect2i(int(ap.x) - 180, int(ap.y) - 121, 360, 270)
		r = r.intersection(Rect2i(Vector2i.ZERO, im.get_size()))
		im.get_region(r).save_png(cikti.path_join("poz_%s.png" % pz))
		if pz == "ACIK":
			im.save_png(cikti.path_join("tam_%s.png" % pz))
		print("AGIZ33F POZ %s" % pz)
	print("AGIZ33F BITTI")
	get_tree().quit()


func _process(_dt: float) -> void:
	if not _sabit_acik or not is_instance_valid(_kisi):
		return
	_kamera_yerles("yakin")
	var g = _kisi.get_node_or_null("GDeri")
	var y = g._yuz if g else null
	if y == null:
		return
	for k in _sabit:
		y.w[k] = _sabit[k]
	y._uygula()
