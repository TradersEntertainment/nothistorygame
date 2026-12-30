extends Node
## Canlılık ve titreme denetimi: bölümü açar, sabit kameradan art arda kare alır.
##   -- --bolum=6 --yer=x,y,z,bx,by,bz;…   her yerde: 24 ardışık kare (yer titremesi: kare farkı) + 6 kare 1,5 sn arayla (kişiler kıpırdıyor mu)
## Çıktı: C:/oyun/kare/canli_<bölüm>_<yer>_<n>.jpg ve "CANLI yer=… titreme=… kipirti=…"

var surucu := false
var bolum := "6"
var yerler: PackedStringArray = []


func _ready() -> void:
	if not surucu:
		var r: Node = (load("res://tests/_cevre/canli_mi.gd") as GDScript).new()
		r.surucu = true
		get_tree().root.add_child.call_deferred(r)
		return
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--bolum="):
			bolum = a.trim_prefix("--bolum=")
		elif a.begins_with("--yer="):
			yerler = a.trim_prefix("--yer=").split(";", false)
	_kos.call_deferred()


func _kos() -> void:
	GameState.reset_run()
	GameState.skip_title = true
	GameState.ensure_defaults_for(bolum.to_int())
	GameState.change_scene("res://scenes/chapter%s.tscn" % bolum)
	await _sn(1.0)
	while GameState.changing or get_tree().current_scene == null or LoadingScreen.current != null:
		await get_tree().process_frame
	await _sn(12.0)
	var sc := get_tree().current_scene
	for h in get_tree().get_nodes_in_group("hud"):
		h.visible = false
	if "--kol" in OS.get_cmdline_user_args():
		await _kol(sc)
		get_tree().quit()
		return
	if "--duran" in OS.get_cmdline_user_args():
		await _duran(sc)
		get_tree().quit()
		return
	if "--goz" in OS.get_cmdline_user_args():
		await _goz(sc)
		get_tree().quit()
		return
	if "--yuru" in OS.get_cmdline_user_args():
		await _yuru(sc)
		get_tree().quit()
		return
	var cam := Camera3D.new()
	sc.add_child(cam)
	cam.fov = 70.0
	cam.far = 4000.0
	for i in yerler.size():
		var f := yerler[i].split_floats(",")
		var p := Vector3(f[0], f[1], f[2])
		var b := Vector3(f[3], f[4], f[5])
		p.y += CampDay.height(p.x, p.z)
		b.y += CampDay.height(b.x, b.z)
		var o: Node3D = sc.get("player")
		if o != null:
			o.global_position = p + (p - b).normalized() * 0.6 - Vector3(0, p.y - CampDay.height(p.x, p.z), 0)
		cam.look_at_from_position(p, b)
		cam.current = true
		get_tree().paused = false
		await _sn(6.0)
		var top := 0.0
		var ilk: Image = null
		var once: Image = null
		for k in 24:
			cam.current = true
			var im := await _al()
			if once != null:
				var d := _fark(once, im)
				top = maxf(top, d)
				if d > 0.04:
					once.save_jpg("C:/oyun/kare/canli_%s_%d_titre_a.jpg" % [bolum, i])
					im.save_jpg("C:/oyun/kare/canli_%s_%d_titre_b.jpg" % [bolum, i])
			once = im
		var kip := 0.0
		for k in 6:
			get_tree().paused = false
			cam.current = true
			var im := await _al()
			im.save_jpg("C:/oyun/kare/canli_%s_%d_%d.jpg" % [bolum, i, k])
			if ilk != null:
				kip = maxf(kip, _fark(ilk, im))
			ilk = im
			await _sn(1.5)
		print("CANLI yer=%d titreme=%.4f kipirti=%.4f" % [i, top, kip])
	for n in sc.find_children("*", "", true, false):
		if n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("kalabalik_canli.gd"):
			print("CANLIKALABALIK ", n.get_path(), " ", n.get("_canli") if n.get("_canli") != null else "")
	get_tree().quit()


## Oyuncunun kendi kamerasıyla yürürken TEK KARELİK sıçrama arar: k. kare iki komşusundan farklı, komşular birbirine benzerse yer
## o karede bozulmuştur. --yer her satırı: başlangıç (x,y,z) ve varış (x,y,z); y kullanılmaz
func _yuru(sc: Node) -> void:
	var o: Node3D = sc.get("player")
	for i in yerler.size():
		var f := yerler[i].split_floats(",")
		var a := Vector3(f[0], 0, f[2])
		var b := Vector3(f[3], 0, f[5])
		var k3: Array = []
		var tam: Array = []
		var say := 0
		var n := maxi(30, int(a.distance_to(b) / 0.1))
		for k in n:
			get_tree().paused = false
			var p := a.lerp(b, float(k) / n)
			p.y = CampDay.height(p.x, p.z) + 0.02
			o.global_position = p
			o.call("face", p + (b - a).normalized() * (1.6 if i % 2 == 0 else 3.0) + Vector3(0, 0.0, 0))
			var im := await _al()
			tam.append(im)
			var q := im.duplicate() as Image
			for _i in 6:      # gerçek kutu ortalaması (TRILINEAR örnekliyordu: hareket titreme sanılıyordu)
				q.shrink_x2()
			k3.append(q)
			if k3.size() > 3:
				k3.pop_front()
				tam.pop_front()
			if k3.size() == 3 and k > 8:
				var s := 0
				for y in range(q.get_height() / 2, q.get_height()):
					for x in int(q.get_width() * 0.72):      # sağdaki el dışarıda
						var l0: float = k3[0].get_pixel(x, y).get_luminance()
						var l1: float = k3[1].get_pixel(x, y).get_luminance()
						var l2: float = k3[2].get_pixel(x, y).get_luminance()
						if absf(l1 - l0) > 0.02 and absf(l1 - l2) > 0.02 and absf(l0 - l2) < 0.01:
							s += 1
				if s >= 2:
					say += 1
					print("SICRAMA yer=%d kare=%d blok=%d p=(%.1f %.1f)" % [i, k - 1, s, p.x, p.z])
					if say <= 3:
						for z in 3:
							tam[z].save_jpg("C:/oyun/kare/sicra_%s_%d_%d%s.jpg" % [bolum, i, say, ["a", "b", "c"][z]])
			if k == 60:
				im.save_jpg("C:/oyun/kare/yuru_%s_%d.jpg" % [bolum, i])
		print("CANLI yuru yer=%d sicrama=%d / %d" % [i, say, n])


## Alt yarıdaki (yer) piksellerin kaçı belirgin değişti (0..1)
func _fark(a: Image, b: Image) -> float:
	var n := 0
	var t := 0
	for y in range(a.get_height() / 2, a.get_height(), 6):
		for x in range(0, a.get_width(), 6):
			t += 1
			if absf(a.get_pixel(x, y).get_luminance() - b.get_pixel(x, y).get_luminance()) > 0.06:
				n += 1
	return float(n) / t


func _al() -> Image:
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _sn(s: float) -> void:
	var son := Time.get_ticks_msec() + int(s * 1000.0)
	while Time.get_ticks_msec() < son:
		await get_tree().process_frame


## Oyuncunun kendi gözü: --yer her satırı durduğu yer (x,-,z) ve baktığı yer (x,y,z). 4 sn yürüyüş payı sonra 3 kare (1 sn arayla)
func _goz(sc: Node) -> void:
	var o: Node3D = sc.get("player")
	for i in yerler.size():
		var f := yerler[i].split_floats(",")
		var p := Vector3(f[0], CampDay.height(f[0], f[2]) + 0.02, f[2])
		var b := Vector3(f[3], CampDay.height(f[3], f[5]) + f[4], f[5])
		for k in 260:
			get_tree().paused = false
			o.global_position = p
			o.call("face", b)
			await get_tree().process_frame
			if k in [120, 190, 259]:
				var im := await _al()
				im.save_jpg("C:/oyun/kare/goz_%s_%d_%d.jpg" % [bolum, i, [120, 190, 259].find(k)])
	var u = sc.get("day").get("urban")
	print("CANLI goz bitti, urban dondu=%s" % [u.rig.is_dondu])


## Kol ağı bozuluyor mu: --yer satırı (x,-,z,bx,by,bz); her yer iki kez: elle tutulan oyuncu (her kare yerine konur) ve serbest oyuncu.
## Kolun her kemiğinin ilk karedeki yerine göre en çok sapması yazılır; 6 cm'yi geçince kemik adı ve kare
func _kol(sc: Node) -> void:
	var o: Node3D = sc.get("player")
	for i in yerler.size():
		var f := yerler[i].split_floats(",")
		var p := Vector3(f[0], CampDay.height(f[0], f[2]) + 0.02, f[2])
		var b := Vector3(f[3], CampDay.height(f[3], f[5]) + f[4], f[5])
		for tut in ([false] if "--tek" in OS.get_cmdline_user_args() else [false, true]):
			o.global_position = p
			o.call("face", b)
			var ilk: Array = []
			var enc := 0.0
			var yaz := 0
			for k in 420:
				get_tree().paused = false
				if tut:
					o.global_position = p
					o.call("face", b)
				await get_tree().process_frame
				var isk: Skeleton3D = o.rig._iskelet
				if k < 60 or isk == null:
					continue
				var bas: Array = []
				for q in isk.get_bone_count():
					bas.append(isk.get_bone_global_pose(q).origin)
				if ilk.is_empty():
					ilk = bas
				for q in bas.size():
					var d: float = (bas[q] - ilk[q]).length()
					enc = maxf(enc, d)
					if d > 0.06 and yaz < 6 and k % 10 == 0:
						yaz += 1
						print("KOL yer=%d tut=%s kare=%d kemik=%s sapma=%.2f olcek=%s hand=%s" % [i, tut, k, isk.get_bone_name(q), d, isk.get_bone_global_pose(q).basis.get_scale(), o.hand.position])
				if k == 419:
					(await _al()).save_jpg("C:/oyun/kare/kol_%s_%d_%s.jpg" % [bolum, i, "tut" if tut else "serbest"])
			print("CANLI kol yer=%d tut=%s encok=%.3f oyuncu=%s" % [i, tut, enc, o.global_position - p])


## Ayakta duruşu olan kopyaların (crowd_spec pose) en çok üç kümesine oyuncu gözüyle 3 m'den bakar (3 kare, 3 sn arayla); sonunda eldeki kumandayı kullanır
func _duran(sc: Node) -> void:
	var o: Node3D = sc.get("player")
	var gor := {}
	for m: MultiMeshInstance3D in sc.find_children("*", "MultiMeshInstance3D", true, false):
		var z := str((m.get_meta("crowd_spec", {}) as Dictionary).get("pose", ""))
		if gor.has(z) or gor.size() >= 3 or not z in ["sohbet_iki_el", "sohbet_el", "goge_isaret"] or m.visibility_range_begin > 0.0 or m.multimesh.instance_count == 0:
			continue
		var t := m.global_transform * m.multimesh.get_instance_transform(0)
		if absf(t.origin.x) > 36.0 or t.origin.z > 33.0:
			continue
		gor[z] = true
		var p := t.origin + t.basis.z.normalized().rotated(Vector3.UP, 0.7) * 3.0
		p.y = CampDay.height(p.x, p.z) + 0.02
		o.global_position = p
		for k in 900:
			get_tree().paused = false
			o.call("face", t.origin + Vector3(0, 1.3, 0))
			await get_tree().process_frame
			if k in [500, 700, 899]:
				(await _al()).save_jpg("C:/oyun/kare/duran_%s_%d.jpg" % [z, [500, 700, 899].find(k)])
		print("CANLI duran %s %s" % [z, t.origin])
	for h in get_tree().get_nodes_in_group("hud"):
		h.visible = true
	o.call("select_item", 0)
	for k in 700:
		await get_tree().process_frame
	o.call("_use_held")
	for k in 20:
		await get_tree().process_frame
	(await _al()).save_jpg("C:/oyun/kare/duran_kumanda.jpg")
	print("CANLI duran bitti")
