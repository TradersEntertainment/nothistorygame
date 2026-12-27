extends RefCounted
## CANLI KALABALIK, BÖLÜMÜN İÇİNDE: en kalabalık öbeğin karşısına geçer; donuk ↔ canlı üç kez değişip kare süresini ölçer, kare ve film çeker.
## SURE=400 bash C:/oyun/arac/kapak.sh <bolum> --bekle=8 --adet=0 --kod=C:/oyun/ot/tests/_cevre/kalabalik_bolum.gd --kodbekle=300 [--kuz=4]
## → C:/oyun/kare/hareket/kalabalik/bolum_<bolum>/, günlükte KBOLUM …

static func kos(ch, _pl):
	var tree: SceneTree = ch.get_tree()
	var a := {"bolum": "x", "kuz": "4.0", "sn": "2.0"}
	for s in OS.get_cmdline_user_args():
		if s.begins_with("--") and s.find("=") > 0:
			a[s.substr(2, s.find("=") - 2)] = s.substr(s.find("=") + 1)
	var tur := a.has("tur")      # kapak_aday --tur: birden çok bölüm tek açılışta, çıkışı o yapar
	if tur:
		a["bolum"] = str(ch.scene_file_path).get_file().get_basename().trim_prefix("chapter")
	var out := "C:/oyun/kare/hareket/kalabalik/bolum_%s" % a["bolum"]
	DirAccess.make_dir_recursive_absolute(out)
	var kok: Node = ch
	var tani := {}
	for n in ch.find_children("*", "MultiMeshInstance3D", true, false):
		if n.has_meta("crowd_spec"):
			var sp: Dictionary = n.get_meta("crowd_spec")
			var ne := "canli" if n.has_meta("kalabalik_canli") else ("poz" if str(sp.get("pose", "")) != "" else "model_yok" if str(n.multimesh.mesh.get_meta("gderi", "")) == "" else "kol_" + str(sp.get("arm", "")))
			tani[ne] = int(tani.get(ne, 0)) + n.multimesh.instance_count
	print("KBOLUM %s dagilim %s" % [a["bolum"], tani])
	var k: Node = kok.get_meta("kalabalik_canli_dugum") if kok.has_meta("kalabalik_canli_dugum") else null
	if k == null:
		for n in tree.root.find_children("KalabalikCanli*", "", true, false):
			k = n
	if k == null:
		print("KBOLUM %s canli katman yok" % a["bolum"])
		_cik(tree, tur)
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
		_cik(tree, tur)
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
	print("KBOLUM pisme_sn=%.1f canli=%d figur=%d" % [(Time.get_ticks_msec() - t) / 1000.0, k.sayi, k._cizim.size()])
	await tree.create_timer(1.0).timeout
	var son := {"donuk": [], "canli": []}
	for tur in 3:
		for hal in ["donuk", "canli"]:
			if hal == "donuk":
				for q in k.kume:
					if is_instance_valid(q["mmi"]):
						k._birak(q)
				k._yaz()
				k.process_mode = Node.PROCESS_MODE_DISABLED
			else:
				k.process_mode = Node.PROCESS_MODE_INHERIT
				k._yok_t = 0.0
			await tree.create_timer(1.2).timeout
			cam.make_current()
			if tur == 0:
				await RenderingServer.frame_post_draw
				kok.get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [out, hal], 0.9)
			var l: Array[float] = []
			var t0 := Time.get_ticks_usec()
			while Time.get_ticks_usec() - t0 < float(a["sn"]) * 1e6:
				var b := Time.get_ticks_usec()
				await tree.process_frame
				l.append((Time.get_ticks_usec() - b) / 1000.0)
			l.sort()
			(son[hal] as Array).append(l[l.size() / 2])
			print("KBOLUM %s tur=%d orta_ms=%.2f p95=%.2f canli=%d" % [hal, tur, l[l.size() / 2], l[int(l.size() * 0.95)], k.sayi])
	(son["donuk"] as Array).sort()
	(son["canli"] as Array).sort()
	print("KBOLUM SONUC %s donuk=%.2f canli=%.2f fark=%+.2f ms canli_kopya=%d" % [a["bolum"], son["donuk"][1], son["canli"][1], son["canli"][1] - son["donuk"][1], k.sayi])
	for i in 24:
		await RenderingServer.frame_post_draw
		kok.get_viewport().get_texture().get_image().save_jpg("%s/film_%02d.jpg" % [out, i], 0.85)
		await tree.create_timer(0.22).timeout
	print("KBOLUM BITTI")
	_cik(tree, tur)


static func _cik(tree: SceneTree, tur: bool) -> void:
	if not tur:
		tree.quit()
