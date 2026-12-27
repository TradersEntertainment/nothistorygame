extends RefCounted
## CANLI KALABALIK, BÖLÜMÜN İÇİNDE: en kalabalık öbeğin karşısına geçer; donuk ↔ canlı on kez değişip kare süresini ölçer, kare ve film çeker.
## SURE=400 bash C:/oyun/arac/kapak.sh <bolum> --bekle=8 --adet=0 --kod=C:/oyun/ot/tests/_cevre/kalabalik_bolum.gd --kodbekle=300 [--kuz=4]
## → C:/oyun/kare/hareket/kalabalik/bolum_<bolum>/, günlükte KBOLUM …

static func kos(ch, _pl):
	var tree: SceneTree = ch.get_tree()
	var a := {"bolum": "x", "kuz": "4.0", "sn": "2.0"}
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--") and s.find("=") > 0:
			a[s.substr(2, s.find("=") - 2)] = s.substr(s.find("=") + 1)
	var cok := a.has("tur")      # kapak_aday --tur: birden çok bölüm tek açılışta, çıkışı o yapar
	if cok:
		a["bolum"] = str(ch.scene_file_path).get_file().get_basename().trim_prefix("chapter")
	var out := "C:/oyun/kare/hareket/kalabalik/bolum_%s" % a["bolum"]
	DirAccess.make_dir_recursive_absolute(out)
	var kok: Node = ch
	var tani := {}
	for n in ch.find_children("*", "MultiMeshInstance3D", true, false):
		if n.has_meta("crowd_spec"):
			var sp: Dictionary = n.get_meta("crowd_spec")
			var ne := "canli" if n.has_meta("kalabalik_canli") else ("poz:" + str(sp["pose"]) if str(sp.get("pose", "")) != "" else "model_yok" if str(n.multimesh.mesh.get_meta("gderi", "")) == "" else "kol_" + str(sp.get("arm", "")))
			tani[ne] = int(tani.get(ne, 0)) + n.multimesh.instance_count
	print("KBOLUM %s dagilim %s" % [a["bolum"], tani])
	var k: Node = kok.get_meta("kalabalik_canli_dugum") if kok.has_meta("kalabalik_canli_dugum") else null
	if k == null:
		for n in tree.root.find_children("KalabalikCanli*", "", true, false):
			k = n
	if k == null:
		print("KBOLUM %s canli katman yok" % a["bolum"])
		_cik(tree, cok)
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	# En kalabalık yer
	var p: Array = []
	for q in k.kume:
		if not is_instance_valid(q["mmi"]) or not (q["mmi"] as Node3D).is_visible_in_tree():
			continue
		var mm: MultiMesh = q["mmi"].multimesh
		for j in mm.instance_count:
			var g: Transform3D = q["mmi"].global_transform * mm.get_instance_transform(j)
			if g.basis.x.length() > 0.5:
				p.append([g.origin, g.basis.z.normalized()])
	for c in tree.root.find_children("*", "CanvasLayer", true, false):
		(c as CanvasLayer).visible = false      # kare ve filmde yazı kutusu kalabalığı örtmesin
	print("KBOLUM %s kume=%d kopya=%d" % [a["bolum"], k.kume.size(), p.size()])
	var en := -1
	var iyi: Array = []
	for i in range(0, p.size(), maxi(1, p.size() / 150)):
		var n := 0
		var yon := Vector3.ZERO
		for o in p:
			if (o[0] as Vector3).distance_to(p[i][0]) < 9.0:
				n += 1
				yon += o[1]
		if n > en:
			en = n
			iyi = [p[i][0], yon]
	if iyi.is_empty():
		_cik(tree, cok)
		return
	var y: Vector3 = iyi[1]
	y.y = 0.0
	y = y.normalized() if y.length() > 0.3 else Vector3.BACK
	var cam := Camera3D.new()
	cam.fov = 62
	kok.add_child(cam)
	# Öbeğin önü: yüzlerinin baktığı yanda, en öndeki kopyadan kuz metre açıkta
	var on := 0.0
	for o in p:
		var f: Vector3 = o[0] - iyi[0]
		if f.length() < 9.0 and absf(f.cross(y).y) < 3.0:
			on = maxf(on, f.dot(y))
	cam.global_position = iyi[0] + y * (on + float(a["kuz"])) + Vector3(0, 1.65, 0)
	cam.look_at(iyi[0] + Vector3(0, 1.2, 0))
	cam.make_current()
	print("KBOLUM kamera %s hedef %s komsu=%d" % [cam.global_position, iyi[0], en])
	var t := Time.get_ticks_msec()
	while (k._piser or k.sayi == 0) and Time.get_ticks_msec() - t < 90000:
		cam.make_current()
		await tree.process_frame
	await _otur(k, tree)
	print("KBOLUM pisme_sn=%.1f canli=%d figur=%d" % [(Time.get_ticks_msec() - t) / 1000.0, k.sayi, k._cizim.size()])
	var isler := [0, 0, 0, 0, 0]      # dur, konuşan (sağa / sola), ufka bakan, mızrağına yaslanan
	for q in k._yakin:
		for z: Dictionary in q["canli"].values():
			isler[z.get("is", 0)] += 1
	print("KBOLUM %s SONUC isler dur=%d konusan=%d ufuk=%d yaslanan=%d" % [a["bolum"], isler[0], isler[1] + isler[2], isler[3], isler[4]])
	await tree.create_timer(1.0).timeout
	# Ölçüm: oyun durdurulur (yalnız çizim ve bu katman kalır), donuk ↔ canlı kısa dilimlerle 10 kez değişir. Dolu makinede başka
	# koşuların yükü iki hâle eşit düşsün; dilim ortancalarının FARKLARININ ortancası alınır
	var vp: RID = (kok.get_viewport() as Viewport).get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	tree.paused = true
	var fark := {"kare": [], "cpu": [], "gpu": [], "cizim": [], "ucgen": []}      # çizim çağrısı ve üçgen (bin) makinenin yükünden etkilenmez
	var ort := {"donuk": [], "canli": []}
	for tur in 10:
		var bu := {}
		for hal in (["donuk", "canli"] if tur % 2 == 0 else ["canli", "donuk"]):
			_hal(k, hal)
			await _otur(k, tree)
			cam.make_current()
			var l: Dictionary = await _olc(vp, float(a["sn"]) * 0.4e6, tree)
			bu[hal] = l
			(ort[hal] as Array).append(l["kare"])
		for m in fark:
			(fark[m] as Array).append(bu["canli"][m] - bu["donuk"][m])
	for d: Dictionary in [fark, ort]:
		for m in d:
			(d[m] as Array).sort()
			d[m] = d[m][5]
	# Canlının süresi nereden geliyor? Kopyalar çizili dururken: uzaktakiler her kare (tam) / iki karede bir (yarim), evre hiç yazılmaz
	# (durgun: yazımı seyreltmenin en çok kazandırabileceği), 7 m'den ötede bir basamak sade ağ (sade2)
	_hal(k, "canli")
	await _otur(k, tree)
	var neden := {"tam": {}, "durgun": {}, "sade2": {}}
	for tur in 8:
		var bu := {}
		for hal in (["yarim", "tam", "durgun", "sade2"] if tur % 2 == 0 else ["sade2", "durgun", "tam", "yarim"]):
			k.yari = hal != "tam"
			k.process_mode = Node.PROCESS_MODE_DISABLED if hal == "durgun" else Node.PROCESS_MODE_ALWAYS
			for c: Dictionary in k._cizim.values():
				if not c.is_empty():
					(c["mm"][1] as MultiMesh).mesh = c["f"].aglar[2 if hal == "sade2" else 1]
			for i in 20:
				await tree.process_frame
			cam.make_current()
			bu[hal] = await _olc(vp, float(a["sn"]) * 0.3e6, tree)
		for hal in neden:
			for m in bu["yarim"]:
				((neden[hal] as Dictionary).get_or_add(m, []) as Array).append(bu[hal][m] - bu["yarim"][m])
	k.yari = true
	for c: Dictionary in k._cizim.values():
		if not c.is_empty():
			(c["mm"][1] as MultiMesh).mesh = c["f"].aglar[1]
	for hal in neden:
		var yazi := ""
		for m in neden[hal]:
			(neden[hal][m] as Array).sort()
			yazi += " %s=%+.2f" % [m, (neden[hal][m][3] + neden[hal][m][4]) * 0.5]
		print("KBOLUM SONUC %s %s - yarim:%s · yakin malzeme=%d uzak=%d" % [a["bolum"], hal, yazi, k._suren.size(), k._uzak.size()])
	# Katmanın kendi işi (betik): elle çağrılır, süresi doğrudan ölçülür
	k.process_mode = Node.PROCESS_MODE_DISABLED
	var is_us: Array = []
	for i in 240:
		var b := Time.get_ticks_usec()
		k._process(1.0 / 60.0)
		is_us.append(Time.get_ticks_usec() - b)
		await tree.process_frame
	is_us.sort()
	print("KBOLUM SONUC %s donuk=%.2f canli=%.2f fark kare=%+.2f cpu=%+.2f gpu=%+.2f ms cizim=%+.0f ucgen=%+.0f bin · katman betigi orta=%d us p95=%d us · canli_kopya=%d kume=%d" % [a["bolum"], ort["donuk"], ort["canli"],
		fark["kare"], fark["cpu"], fark["gpu"], fark["cizim"], fark["ucgen"], is_us[120], is_us[228], k.sayi, k.kume.size()])
	tree.paused = false
	k.process_mode = Node.PROCESS_MODE_ALWAYS
	# Kare ve film (12 kare/sn, 8 sn): donuk, canlı
	for hal in ["donuk", "canli"]:
		_hal(k, hal)
		await _otur(k, tree)
		cam.make_current()
		var kr: Array[Image] = []
		var t1 := Time.get_ticks_msec()
		for i in 96:
			while Time.get_ticks_msec() - t1 < i * 83:
				await tree.process_frame
			await RenderingServer.frame_post_draw
			var im := kok.get_viewport().get_texture().get_image()
			if i == 0:
				im.save_jpg("%s/%s.jpg" % [out, hal], 0.9)
			im.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
			kr.append(im)
		DirAccess.make_dir_recursive_absolute("%s/%s" % [out, hal])
		for i in kr.size():
			kr[i].save_jpg("%s/%s/%03d.jpg" % [out, hal, i], 0.88)
	print("KBOLUM BITTI")
	_cik(tree, cok)


static func _cik(tree: SceneTree, cok: bool) -> void:
	if not cok:
		tree.quit()


static func _hal(k: Node, hal: String) -> void:
	if hal == "donuk":
		for q in k.kume:
			if is_instance_valid(q["mmi"]):
				k._birak(q)
		k._yaz()
		k.process_mode = Node.PROCESS_MODE_DISABLED
	else:
		k.process_mode = Node.PROCESS_MODE_ALWAYS
		k._yok_t = 0.0


## Canlı kopya sayısı değişmez olana dek bekler (yoklama başına en çok on kopya canlanır; yarım dolmuş hâl ölçülmesin)
static func _otur(k: Node, tree: SceneTree) -> void:
	var t0 := Time.get_ticks_msec()
	var son := -1
	var t := t0
	while Time.get_ticks_msec() - t < 900 and Time.get_ticks_msec() - t0 < 9000:
		if k.sayi != son:
			son = k.sayi
			t = Time.get_ticks_msec()
		await tree.process_frame


## Bir dilim ölçüm: her sayının ortancası
static func _olc(vp: RID, us: float, tree: SceneTree) -> Dictionary:
	var l := {"kare": [], "cpu": [], "gpu": [], "cizim": [], "ucgen": []}
	var t0 := Time.get_ticks_usec()
	while Time.get_ticks_usec() - t0 < us:
		var b := Time.get_ticks_usec()
		await tree.process_frame
		(l["kare"] as Array).append((Time.get_ticks_usec() - b) / 1000.0)
		(l["cpu"] as Array).append(RenderingServer.viewport_get_measured_render_time_cpu(vp) + RenderingServer.get_frame_setup_time_cpu())
		(l["gpu"] as Array).append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
		(l["cizim"] as Array).append(float(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		(l["ucgen"] as Array).append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0)
	for m in l:
		(l[m] as Array).sort()
		l[m] = l[m][l[m].size() / 2]
	return l
