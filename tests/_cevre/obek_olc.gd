extends Node
## UZAK ÖBEK sınaması (yayın motorunda): bölüm oturunca oyun dondurulur, aynı kamerayla öbekler açık / kapalı / açık çekilir: piksel farkı, çizim
## sayısı, üçgen, çizimin işlemci süresi. Bağımsız değişkenler: --sirasn=<bekleme> --nokta="ad,cx,cy,cz,bx,by,bz,fov;…" ("oyuncu": kendi kamerası)
## --ayarlar="ince/kaba/yakin;…" (ilk ayar kareye girer) --kare=<klasör>
const UO := preload("res://scripts/world/uzak_obek.gd")
var _bekle := 20.0
var _nokta: Array = []
var _ayar: Array = []
var _kl := "C:/oyun/kare/gece28/HIZ/"
var _b := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		var d := a.get_slice("=", 1)
		if a.begins_with("--sirasn="):
			_bekle = float(d)
		elif a.begins_with("--chapter="):
			_b = d
		elif a.begins_with("--kare="):
			_kl = d
		elif a.begins_with("--nokta="):
			for q in d.split(";", false):
				_nokta.append(q.split(","))
		elif a.begins_with("--ayarlar="):
			for q in d.split(";", false):
				_ayar.append(Array(q.split("/")).map(func(s: String) -> float: return float(s)))
	var kok := get_tree().root
	(func() -> void:
		get_parent().remove_child(self)
		kok.add_child(self)
		get_tree().current_scene = null
		var b := (load("res://scenes/main.tscn") as PackedScene).instantiate()
		kok.add_child(b)
		get_tree().current_scene = b
		_kos()).call_deferred()


func _kos() -> void:
	while get_tree().current_scene == null or not get_tree().current_scene.scene_file_path.contains("chapter"):
		await get_tree().process_frame
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var t0 := Time.get_ticks_msec()
	var hazir := false
	while Time.get_ticks_msec() - t0 < _bekle * 1000.0:
		await get_tree().process_frame
		if not hazir and UO.bitti():
			hazir = true
			print("OBEK hazir: %.1f sn sonra %s" % [(Time.get_ticks_msec() - t0) / 1000.0, str(UO.say)])
	get_tree().paused = true
	Engine.time_scale = 0.0
	RenderingServer.viewport_set_measure_render_time(get_tree().root.get_viewport_rid(), true)
	if _nokta.is_empty():
		_nokta.append(PackedStringArray(["oyuncu"]))
	if _ayar.is_empty():
		_ayar.append([UO.ayar["ince"], UO.ayar["kaba"], UO.ayar["yakin"]])
	var kam0 := get_viewport().get_camera_3d()
	print("OBEK kamera %s bakis %s" % [kam0.global_position, kam0.global_position - kam0.global_basis.z * 50.0])
	var kam := Camera3D.new()
	add_child(kam)
	kam.environment = kam0.environment
	kam.attributes = kam0.attributes
	kam.cull_mask = kam0.cull_mask
	kam.near = kam0.near
	kam.far = kam0.far
	for ai in _ayar.size():
		var y: Array = _ayar[ai]
		UO.ayar["ince"] = y[0]
		UO.ayar["kaba"] = y[1]
		UO.ayar["yakin"] = y[2]
		for k in UO.say:
			UO.say[k] = 0
		UO.goster(true)
		if ai > 0:
			UO.yenile()
			for i in 5:
				await get_tree().process_frame
			while not UO.bitti():
				await get_tree().process_frame
		print("OBEK ayar %s %s kume %d" % [str(y), str(UO.say), UO.ornek._kumeler.size() if UO.ornek != null else -1])
		for n: PackedStringArray in _nokta:
			if n[0] == "oyuncu":
				kam.global_transform = kam0.global_transform
				kam.fov = kam0.fov
			else:
				kam.global_position = Vector3(float(n[1]), float(n[2]), float(n[3]))
				kam.look_at(Vector3(float(n[4]), float(n[5]), float(n[6])))
				kam.fov = float(n[7])
			kam.make_current()
			var im: Array = []
			var y2 := ""
			for tur in 3:
				UO.goster(tur != 1)
				for i in 12:
					await get_tree().process_frame
				var vp := get_tree().root.get_viewport_rid()
				var c := 0.0
				var g := 0.0
				for i in 40:
					await RenderingServer.frame_post_draw
					c += RenderingServer.viewport_get_measured_render_time_cpu(vp)
					g += RenderingServer.viewport_get_measured_render_time_gpu(vp)
				var b: Array = []
				for t in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
					for ne in 3:
						b.append(RenderingServer.viewport_get_render_info(vp, t, ne))
				y2 += "  %s: cpu %.2f gpu %.2f nesne %d ucgen %.2fM golge %.2fM" % ["acik" if tur != 1 else "KAPALI", c / 40.0, g / 40.0, b[0], b[1] / 1e6, b[4] / 1e6]
				im.append(get_viewport().get_texture().get_image())
			print("OBEK %s %s%s" % [_b, n[0], y2])
			print("OBEK %s %s fark acik-kapali %s | acik-acik %s" % [_b, n[0], _fark(im[0], im[1], n[0] if ai == 0 else ""), _fark(im[0], im[2], "")])
			if ai == 0:
				(im[0] as Image).save_jpg(_kl + "obek_%s_%s_acik.jpg" % [_b, n[0]], 0.92)
				(im[1] as Image).save_jpg(_kl + "obek_%s_%s_kapali.jpg" % [_b, n[0]], 0.92)
	if "--sinir" in OS.get_cmdline_user_args():
		await _sinir(kam)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gecis="):
			for g in a.get_slice("=", 1).split(",", false):
				await _gecis(g, kam)
	print("OBEK bitti")
	get_tree().quit()


func _cek(ac: bool) -> Array:
	UO.goster(ac)
	for i in 8:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var vp := get_tree().root.get_viewport_rid()
	return [get_viewport().get_texture().get_image(), RenderingServer.viewport_get_render_info(vp, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)]


## Bölüm oyunun kendi geçişiyle değişince (ya da aynısı yeniden açılınca) eskinin öbeği kalmaz, yenisininki kurulur
func _gecis(g: String, kam: Camera3D) -> void:
	var var_mi: bool = UO.ornek != null
	UO.goster(true)
	kam.clear_current()
	get_tree().paused = false
	Engine.time_scale = 1.0
	var eski: Array = []
	if var_mi:
		for k: Dictionary in UO.ornek._kumeler:
			eski.append_array((k["ust"] as Dictionary).keys())
	if var_mi and UO.ornek._kumeler.size() > 60:      # tek üye silinince öbeği hemen çözülür, kalanı yeniden kurulur
		var once_n: int = UO.ornek._kumeler.size()
		var sil: Array = [UO.ornek._kumeler[0]["uye"][0], UO.ornek._kumeler[20]["uye"][0], UO.ornek._kumeler[40]["uye"][0]]
		for n: Node in sil:
			n.free()
		var sonra_n: int = UO.ornek._kumeler.size()
		for i in 400:
			await get_tree().process_frame
		print("OBEK silme: kume %d -> %d -> %d bitti %s" % [once_n, sonra_n, UO.ornek._kumeler.size(), UO.bitti()])
	var once := get_tree().current_scene.get_instance_id()
	print("OBEK gecis %s basliyor" % g)
	if "--dogrudan" not in OS.get_cmdline_user_args():
		GameState.change_scene("res://scenes/chapter%s.tscn" % g, false)
	else:
		get_tree().change_scene_to_file("res://scenes/chapter%s.tscn" % g)      # perdesiz: 26'dan çıkarken parça kapalıyken de çöküyor
	while is_instance_id_valid(once):
		await get_tree().process_frame
	await get_tree().process_frame
	var ara: int = UO.ornek._kumeler.size() if var_mi else -1
	print("OBEK gecis %s eski sahne bosaldi, kume %d -> %d" % [g, eski.size(), ara])
	while get_tree().current_scene == null or not get_tree().current_scene.is_node_ready() or LoadingScreen.current != null:
		await get_tree().process_frame
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 12000:
		await get_tree().process_frame
	get_tree().paused = true
	Engine.time_scale = 0.0
	if var_mi:
		var bozuk := 0
		for k: Dictionary in UO.ornek._kumeler:
			for id: int in k["ust"]:
				var u = UO.ornek._ust[id]["n"] if UO.ornek._ust.has(id) else null
				if not is_instance_valid(u) or not (u as Node).is_inside_tree() or id in eski:
					bozuk += 1
		var a: Array = await _cek(true)
		var e: Array = await _cek(false)
		print("OBEK gecis %s: simdi kume %d (sahipsiz %d) bitti %s, cizim %d / %d fark %s, %s" % [g, UO.ornek._kumeler.size(), bozuk, UO.bitti(),
			a[1], e[1], _fark(a[0], e[0], ""), str(UO.say)])
	else:
		print("OBEK gecis %s tamam (parca kapali)" % g)


## Geçiş uzaklığının iki yanından, sonra bir üye gizlenip bir kopya oynatılınca: açık ile kapalı aynı görünmeli
func _sinir(kam: Camera3D) -> void:
	var sec: Array = []
	for siluet: bool in [false, true]:
		var en := 0
		var k0 := {}
		for k: Dictionary in UO.ornek._kumeler:
			if k.has("kaba") and ((k["uye"][0] as GeometryInstance3D).visibility_range_begin > 0.0) == siluet and k["kaba"][2] > en:
				en = k["kaba"][2]
				k0 = k
		if not k0.is_empty():
			sec.append(k0)
	for j in sec.size():
		var c: Vector3 = sec[j]["kaba"][0]
		var b: float = sec[j]["kaba"][1]
		var yon := Vector3(0.25, 0.16, -1.0).normalized()
		for d: float in [b + float(UO.ayar["pay"]) + 1.0, b - 1.0]:
			kam.global_position = c + yon * d
			kam.look_at(c)
			kam.fov = 55.0
			var a: Array = await _cek(true)
			var e: Array = await _cek(false)
			var ad := "sinir%d_%s" % [j, "uzak" if d > b else "yakin"]
			print("OBEK %s %s uzaklik %.0f cizim %d / %d fark %s" % [_b, ad, d, a[1], e[1], _fark(a[0], e[0], ad)])
			(a[0] as Image).save_jpg(_kl + "obek_%s_%s_acik.jpg" % [_b, ad], 0.92)
			(e[0] as Image).save_jpg(_kl + "obek_%s_%s_kapali.jpg" % [_b, ad], 0.92)
		kam.global_position = c + yon * (b + 20.0)
		kam.look_at(c)
		UO.goster(true)
		var once: Array = await _cek(true)
		var g := sec[j]["uye"][0] as MultiMeshInstance3D
		var o := sec[j]["uye"][1] as MultiMeshInstance3D
		g.visible = false
		o.multimesh.set_instance_transform(0, o.multimesh.get_instance_transform(0).translated(Vector3(0, 6, 0)))
		var dg: int = UO.say["dagilan"]
		var t0 := Time.get_ticks_msec()
		while (UO.say["dagilan"] == dg or not UO.bitti()) and Time.get_ticks_msec() - t0 < 15000:
			await get_tree().process_frame
		var ms := Time.get_ticks_msec() - t0
		var a2: Array = await _cek(true)
		var e2: Array = await _cek(false)
		print("OBEK %s bozma%d dagilan %d, %d ms sonra kuruldu, cizim once %d simdi %d / %d, fark acik-kapali %s | onceye gore %s" % [_b, j, UO.say["dagilan"] - dg, ms,
			once[1], a2[1], e2[1], _fark(a2[0], e2[0], ""), _fark(a2[0], once[0], "")])
		g.visible = true
	# üst düğüm gizlenince öbekleri de gizlenir
	UO.goster(true)
	var u: Node3D = (sec[0]["uye"][0] as Node).get_parent()
	u.visible = false
	var a3: Array = await _cek(true)
	var e3: Array = await _cek(false)
	print("OBEK %s ust gizli: cizim %d / %d fark %s" % [_b, a3[1], e3[1], _fark(a3[0], e3[0], "")])
	u.visible = true


## Farkı 12'yi geçen piksel sayısı, en büyük fark; ad verilirse fark karesi yazılır
func _fark(a: Image, b: Image, ad: String) -> String:
	a.convert(Image.FORMAT_RGB8)
	b.convert(Image.FORMAT_RGB8)
	var x := a.get_data()
	var y := b.get_data()
	if x == y:
		return "AYNI"
	var n := 0
	var en := 0
	var f := PackedByteArray()
	f.resize(x.size())
	for i in range(0, x.size(), 3):
		var d := maxi(absi(x[i] - y[i]), maxi(absi(x[i + 1] - y[i + 1]), absi(x[i + 2] - y[i + 2])))
		en = maxi(en, d)
		if d > 12:
			n += 1
		var p := mini(d * 6, 255)
		f[i] = p
		f[i + 1] = p
		f[i + 2] = p
	if ad != "":
		Image.create_from_data(a.get_width(), a.get_height(), false, Image.FORMAT_RGB8, f).save_jpg(_kl + "obek_%s_%s_fark.jpg" % [_b, ad], 0.9)
	return "%d piksel (%%%.3f), en cok %d" % [n, n * 100.0 / (x.size() / 3), en]
