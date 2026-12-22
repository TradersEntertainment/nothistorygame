extends "res://tests/_agiz33e/cek.gd"
## G33h: tests/_agiz33g/poz.gd kopyası + --hata=<n> (gölgelendirici sınıf boyaması, agiz_hata tekdüzesi; yalnız ölçüm).
## G33g STATİK POZ KARELERİ (tests/_agiz33f/poz.gd'nin eşi; oyun içi, gerçek bölüm sahnesi ve ışığı). Farklar:
## (1) diş gölgesi / köşe dişi / uzak elips tekdüzeleri SABİT POZA göre yazılır (33f aracında kişinin kendi o anki
##     ağırlığından yazılan gölge görünüyordu: sessiz kişide dişler × 0,38);
## (2) özel poz "AD=çene/yuvarlak/geniş[/m/f]" (vizem birimi: çene × cene_a / konusma, yuvarlak × kose_o, geniş × kose_e);
## (3) --kam=oyun: cek.gd oyun yerleşimi (2,4 m, fov 60) ile kare (ağız ortalı küçük kırpım + ACIK'ta tam kare).
## Kullanım: godot --path . --rendering-driver opengl3 --resolution 1280x720 res://tests/_agiz33g/poz.tscn --
##   --bolum=10a --spk=SPK_TOLGA --cikti=/mutlak [--kam=yakin|oyun] [--pozlar=DINLENME;ACIK;Y=0.3/0.5/0]

var pozlar: PackedStringArray = ["DINLENME", "ACIK", "GENIS_E", "GENIS_I", "YUVARLAK_O", "YUVARLAK_U", "KAPALI", "ORTA", "DIS"]
var kam := "yakin"
var aci := -99.0
var hata := 0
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
				"pozlar": pozlar = kv[1].split(";")
				"kam": kam = kv[1]
				"aci": aci = float(kv[1])
				"hata": hata = int(kv[1])
		var h: Node = (get_script() as GDScript).new()
		for p in ["bolum", "spk", "cikti", "bekle", "pozlar", "kam", "aci", "hata"]:
			h.set(p, get(p))
		h.name = "Agiz33gPoz"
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
	_kam.far = 40.0
	get_tree().root.add_child(_kam)
	_kisi = hud.find_speaker(spk)
	if _kisi == null or not is_instance_valid(_kisi) or str(_kisi.get_meta("spk", "")) != spk:
		_kisi = await _yarat(hud)
	if _kisi == null:
		print("AGIZ33G HATA konusan yok")
		get_tree().quit()
		return
	var g = _kisi.get_node_or_null("GDeri")
	var y = g._yuz if g else null
	if y == null:
		print("AGIZ33G HATA yuz yok")
		get_tree().quit()
		return
	print("AGIZ33G KISI model=%s cene_a=%.3f konusma=%.3f kose_o=%.3f kose_e=%.3f" % [str(g.ad), y.cene_a, y.konusma, y.kose_o, y.kose_e])
	# G33g tur 2: yüz malzemesi uzak (ShaderMaterial) mı; ağız elipsi yazılıyor mu
	var smn := 0
	var top := 0
	for n in g.model.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			top += 1
			if mi.get_surface_override_material(i) is ShaderMaterial:
				smn += 1
	print("AGIZ33G MALZ yuzey=%d shader=%d uzak_kont=%s" % [top, smn, str(y.UZAK_KONT)])
	_aci = aci
	_kamera_yerles("yakin")
	_kam.current = true
	for pz_ in pozlar:
		var pz := String(pz_)
		var ad := pz
		var p := [0.0, 0.0, 0.0, 0.0, 0.0]
		if "=" in pz:
			ad = pz.get_slice("=", 0)
			var d := pz.get_slice("=", 1).split("/")
			for i in mini(d.size(), 5):
				p[i] = float(d[i])
		else:
			var vi := LipSync.AD.find(pz)
			if vi < 0:
				continue
			var q: Array = LipSync.POZ[vi]
			p = [float(q[0]), float(q[1]), float(q[2]), 1.0 if vi == LipSync.KAPALI else 0.0, 1.0 if vi == LipSync.F else 0.0]
		_sabit = {}
		for k in Yuz.IFADE + Yuz.EK_IFADE:
			_sabit[k] = 0.0
		_sabit["agiz_ac"] = float(p[0]) * y.cene_a / maxf(y.konusma, 0.01)
		_sabit["agiz_o"] = float(p[1]) * y.kose_o
		_sabit["agiz_e"] = float(p[2]) * y.kose_e
		_sabit["agiz_m"] = float(p[3])
		_sabit["agiz_f"] = float(p[4])
		_sabit_acik = true
		for i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		var sk: Skeleton3D = y.skel
		var orta := 0.5 * (sk.get_bone_global_pose(sk.find_bone("Agiz_R")).origin + sk.get_bone_global_pose(sk.find_bone("Agiz_L")).origin)
		var ap := get_viewport().get_camera_3d().unproject_position(sk.global_transform * orta)
		var yar := Vector2i(180, 121) if kam == "yakin" else Vector2i(60, 40)
		var r := Rect2i(int(ap.x) - yar.x, int(ap.y) - yar.y, 2 * yar.x, 270 if kam == "yakin" else 90)
		r = r.intersection(Rect2i(Vector2i.ZERO, im.get_size()))
		im.get_region(r).save_png(cikti.path_join("poz_%s.png" % ad))
		if ad == "ACIK":
			im.save_png(cikti.path_join("tam_%s.png" % ad))
		var kk := get_viewport().get_camera_3d()
		var bs := ""
		for bn in ["Agiz_R", "Agiz_L", "DudakUst", "DudakAlt"]:
			var sp := kk.unproject_position(sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bn)).origin) - Vector2(r.position)
			bs += " %s=%d,%d" % [bn, int(sp.x), int(sp.y)]
		var mm: Vector3 = Vector3.ZERO
		if not y._uzak_malz.is_empty():
			mm = (y._uzak_malz[0] as ShaderMaterial).get_shader_parameter("agiz_m")
		var gm: Vector3 = sk.global_transform * (0.25 * (sk.get_bone_global_pose(sk.find_bone("Agiz_R")).origin + sk.get_bone_global_pose(sk.find_bone("Agiz_L")).origin \
			+ sk.get_bone_global_pose(sk.find_bone("DudakUst")).origin + sk.get_bone_global_pose(sk.find_bone("DudakAlt")).origin))
		bs += " agiz_m_fark=%.4f" % mm.distance_to(gm)
		if not y._uzak_malz.is_empty():
			var sm0 := y._uzak_malz[0] as ShaderMaterial
			bs += " kes=%s dil_ac=%s" % [str(sm0.get_shader_parameter("agiz_kes")), str(sm0.get_shader_parameter("agiz_dil_ac"))]
		print("AGIZ33G POZ %s ax=%d ay=%d dis_an=%.3f%s" % [ad, int(ap.x), int(ap.y), y.dis_golge(), bs])
	print("AGIZ33G BITTI")
	get_tree().quit()


func _kamera_yerles(kip: String) -> void:
	super._kamera_yerles(kam if kip == "yakin" else kip)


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
	y._uzak_yaz()
	if hata != 0:
		for m: ShaderMaterial in y._uzak_malz:
			m.set_shader_parameter("agiz_hata", hata)
