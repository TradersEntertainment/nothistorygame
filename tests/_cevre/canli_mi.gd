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
	if "--sur" in OS.get_cmdline_user_args():
		await _sur(sc)
		get_tree().quit()
		return
	if "--kusak" in OS.get_cmdline_user_args():
		await _kusak(sc)
		get_tree().quit()
		return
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


## Kuşak: yerdeki kılıç ve kalkanı alır, çeker, savurur, kalkanı kaldırır, kınına sokar. Her adım oyuncunun gözünden bir kare; tuşlar gerçek olay
func _kusak(sc: Node) -> void:
	var o: Node3D = sc.get("player")
	var hud = get_tree().get_first_node_in_group("hud")
	var bekle := func(n: int) -> void:
		for _i in n:
			get_tree().paused = false
			if hud.is_choosing() or hud.is_talking():      # telsiz çağrısı: geçilir
				_tus("choice_2")
			await get_tree().process_frame
	var kare := func(ad: String) -> void:
		(await _al()).save_jpg("C:/oyun/kare/kusak_%s.jpg" % ad)
	o.global_position = Vector3(9.9, 0.05, -1.0)
	o.call("face", Vector3(9.8, 0.0, 1.1))
	await bekle.call(500)
	print("CANLI kusak odak=%s" % o.focus_id)
	await kare.call("1yer")
	for tur in ["kilic", "kalkan"]:
		o.interacted.emit("kusak:" + tur)
		await bekle.call(30)
	await kare.call("2aldi")
	o.call("face", Vector3(4.0, 1.4, 4.0))
	await bekle.call(120)
	_tus("choice_6")
	await bekle.call(60)
	print("CANLI kusak elde=%s kalkan=%s" % [o.has_kept_blade(), o.kalkan.var_mi()])
	await kare.call("3elde")
	_tus("sword_attack")
	for k in 6:
		await bekle.call(4)
		await kare.call("4vur%d" % k)
	await bekle.call(80)
	print("CANLI kusak vurustan_sonra elde=%s darbe=%s" % [o.has_kept_blade(), o.has_meta("kilic_darbesi")])
	Input.action_press("dive")
	await bekle.call(40)
	print("CANLI kusak kalkan_yukari=%s" % o.kalkan.yukari)
	await kare.call("5kalkan")
	Input.action_release("dive")
	await bekle.call(40)
	_tus("choice_6")
	await bekle.call(90)
	print("CANLI kusak kinda elde=%s bayrak=%s" % [o.has_kept_blade(), GameState.flags.get("kusak")])
	await kare.call("6kin")


## Ordugâhtan sura koşar: 60 metrede bir kare ve hız; sur önünde 2 saniyede bir kare
func _sur(sc: Node) -> void:
	var o: Node3D = sc.get("player")
	var hud = get_tree().get_first_node_in_group("hud")
	var K = load("res://scripts/player/kusak.gd").bul(o)
	K.al("kilic")
	K.al("kalkan")
	o.global_position = Vector3(-8.0, 1.0, 335.0)
	await _sn(4.0)
	K.cek(true)
	for x: float in [-8.0, 0.0]:      # dış surun üst kesiti
		var l := PackedStringArray()
		for z in range(396, 412):
			l.append("%d:%.1f" % [z, get_tree().root.find_child("SurKarsilama", true, false)._zemin(x, z, 13.0)])
		print("CANLI kesit x=%d %s" % [int(x), " ".join(l)])
	var son := o.global_position
	var t0 := Time.get_ticks_msec()
	var kare_t := 0.0
	var i := 0
	var takil := 0.0
	var en_uzun := 0.0
	while Time.get_ticks_msec() - t0 < 55000 and i < 24:
		get_tree().paused = false
		if hud.is_choosing():
			_tus("choice_2")
		if not o.frozen:
			o.call("face", Vector3(o.global_position.x + (20.0 if takil > 1.0 else 0.0), o.global_position.y + (6.0 if o.global_position.z > 370.0 else 1.5), o.global_position.z + 40.0))
			if o.global_position.z > 381.0:      # hendeğin kenarında durur
				Input.action_release("move_forward")
			else:
				Input.action_press("move_forward")
			Input.action_press("sprint")
		await get_tree().process_frame
		var dt := get_process_delta_time()
		en_uzun = maxf(en_uzun, dt)
		takil = takil + dt if Vector2(o.velocity.x, o.velocity.z).length() < 1.0 else maxf(0.0, takil - dt)
		kare_t += dt
		if o.global_position.distance_to(son) > 60.0 or (o.global_position.z > 350.0 and kare_t > 1.6) or kare_t > 14.0:
			son = o.global_position
			var y = get_tree().get_first_node_in_group("yer_kurali")
			if "--dus" in OS.get_cmdline_user_args():      # az canla vurulup düşer; sonra sur dibinde durur
				if i == 7:
					o.hp = 5.0
				elif i == 13:
					o.global_position = Vector3(-12.0, 0.8, 394.6)
			var kk: bool = i % 10 >= 7 and not "--dus" in OS.get_cmdline_user_args()
			if kk:
				Input.action_press("dive")
			else:
				Input.action_release("dive")
			print("CANLI can=%.0f kalkan=%s tutulan=%d dusme=%d" % [o.hp, o.kalkan.yukari, o.kalkan.tutulan, o.downs])
			print("CANLI sur %d t=%.1f yer=%s takil=%.1f enuzun=%.0fms kural=%s kademe=%s kusku=%s yakalandi=%s donuk=%s" % [i, (Time.get_ticks_msec() - t0) / 1000.0, son, takil, en_uzun * 1000.0,
				str(y != null) + " elde=%s" % o.has_kept_blade(), y.kademe if y else -1, y.kusku if y else -1, y.caught if y else -1, o.frozen])
			(await _al()).save_jpg("C:/oyun/kare/sur_%02d.jpg" % i)
			i += 1
			kare_t = 0.0
			if i == 21 and not "--dus" in OS.get_cmdline_user_args():      # hendeğe iner, en yakın merdivenin dibine gelir, tırmanır
				var en: Ladder = null
				for m in get_tree().root.find_child("SurKarsilama", true, false).find_children("*", "Ladder", true, false):
					if m.global_position.z < 387.5 and (en == null or m.global_position.distance_to(o.global_position) < en.global_position.distance_to(o.global_position)):
						en = m
				print("CANLI merdiven=%s" % (en.global_position if en else "YOK"))
				if en != null:
					o.global_position = en.global_position + Vector3(0, 0.1, 1.3)
					for q in 900:
						get_tree().paused = false
						o.call("face", Vector3(en.global_position.x, o.global_position.y + 1.5, 370.0))
						Input.action_press("move_forward")
						await get_tree().process_frame
						if q == 100:
							(await _al()).save_jpg("C:/oyun/kare/sur_99.jpg")
						if o.global_position.y > -0.3 and q > 60:
							break
					print("CANLI tirmandi yer=%s" % o.global_position)
			en_uzun = 0.0
	Input.action_release("move_forward")
	Input.action_release("sprint")


func _tus(ad: String) -> void:
	for b in [true, false]:
		var e: InputEvent = InputMap.action_get_events(ad)[0].duplicate()
		e.pressed = b
		Input.parse_input_event(e)
