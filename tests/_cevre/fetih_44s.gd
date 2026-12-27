extends Node
## 44b başsız: --is=ip (iniş: iki el ipte mi; yüzerken telefon elde mi) · --is=cokus (iyi kürek çeken oyuncu: tonoz uyarısı çöküşten önce mi)
## --is=avlu (işareti izleyen oyuncu duvara takılmadan Eudokia'ya varıyor mu, 0,9 m yol açık mı, konuşan kadrajda mı)

class Sehirsiz extends "res://scripts/chapter44b.gd":
	func _build_city() -> void:
		if not "--is=avlu" in OS.get_cmdline_user_args() or yard != null:
			return
		_build_yard()      # şehirsiz: yalnız avlu ve düz yer
		var yer := StaticBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = WorldBoundaryShape3D.new()
		yer.add_child(c)
		add_child(yer)
	func _free_city() -> void:
		pass


func _ready() -> void:
	_dene.call_deferred()


func _dene() -> void:
	var ch = load("res://scenes/chapter44b.tscn").instantiate()
	ch.set_script(Sehirsiz)      # şehir kurulmaz: açılış iki dakika kısalır
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	if not "phone" in GameState.bag:
		GameState.bag.append("phone")
	Engine.time_scale = 3.0
	while not is_instance_valid(ch.player) or not is_instance_valid(ch.hud):
		await get_tree().process_frame
	await get_tree().create_timer(4.0).timeout
	Engine.time_scale = 1.0
	ch.hud.set_fade(0.0)
	ch.light_kind = "phone"
	print("S44 acildi gercek=%.0f" % (Time.get_ticks_msec() / 1000.0))
	ch.hud.zincir_birak()
	if "--is=cokus" in OS.get_cmdline_user_args():
		await _cokus(ch)
	elif "--is=su" in OS.get_cmdline_user_args():
		await _su(ch)
	elif "--is=avlu" in OS.get_cmdline_user_args():
		await _avlu(ch)
	else:
		await _ip(ch)
	get_tree().quit()


func _ip(ch) -> void:
	var pl = ch.player
	var bitti := [false]
	var f := func() -> void:
		await ch._descend()
		await ch._dark()
		await ch._to_boat()
	f.call()
	while not ch._ip_elde:
		await get_tree().process_frame
	await get_tree().create_timer(0.7).timeout
	Input.action_press("move_back")
	var t := 0.0
	var son := 0.0
	var en := [0.0, 0.0]
	while ch._ip_elde and t < 20.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		var ip: Vector3 = Vector3(ch.cis.fall_well.x - 0.04, 0, ch.cis.fall_well.z - 0.3)
		var u := []
		for i in 2:
			var el: Node3D = [pl.free_hand, pl.hand][i]
			var yum: Vector3 = pl.camera.to_global(el.position + el.quaternion * pl.YUMRUK)
			u.append(Vector2(yum.x - ip.x, yum.z - ip.z).length())
			if t > 0.6:
				en[i] = maxf(en[i], u[i])
		if t - son > 0.45:
			son = t
			print("S44 ip t=%.1f aci=%.0f sol=%s gor=%s ipe=%.2f sag=%s gor=%s ipe=%.2f" % [t, rad_to_deg(pl.camera.rotation.x), pl.free_hand.position.snapped(Vector3.ONE * 0.01), pl.free_hand.is_visible_in_tree(), u[0], pl.hand.position.snapped(Vector3.ONE * 0.01), pl.hand.is_visible_in_tree(), u[1]])
	Input.action_release("move_back")
	print("S44 IP bitti t=%.1f en_uzak sol=%.2f sag=%.2f" % [t, en[0], en[1]])
	await _suda(ch)


func _su(ch) -> void:
	var pl = ch.player
	ch._build_cistern()
	pl.gravity_on = false
	pl.global_position = Vector3(ch.cis.fall_well.x, ch.CisternLevel.WATER_Y - 1.25, ch.cis.fall_well.z + 1.4)
	pl.su_y = ch.CisternLevel.WATER_Y
	pl.floating = true
	pl.yuzme.set("kuru_el", "phone")
	pl.frozen = false
	var f := func() -> void:
		await ch._dark()
		await ch._to_boat()
	f.call()
	await _suda(ch)


func _suda(ch) -> void:
	var pl = ch.player
	var t := 0.0
	while ch.phase != "dark" and t < 60.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	await get_tree().create_timer(0.6).timeout
	print("S44 dusus sonrasi el goster=%s sol=%s sag=%s" % [pl._hand_shown, pl.free_hand.is_visible_in_tree(), pl.hand.is_visible_in_tree()])
	await get_tree().process_frame
	Input.action_press("kick")
	await get_tree().process_frame
	await get_tree().process_frame
	Input.action_release("kick")
	for i in 8:
		await get_tree().create_timer(0.8).timeout
		print("S44 su %s isik=%s eldeki=%s goster=%s stow=%d kuru=%s el=%s dunya_y=%.2f su=%.2f" % [ch.phase, ch.light_on, pl.held_item(), pl._hand_shown, pl._stow_n, pl.yuzme._kuru(), pl.hand.position.snapped(Vector3.ONE * 0.01), pl.hand.global_position.y, pl.su_y])


func _cokus(ch) -> void:
	var pl = ch.player
	pl.frozen = true
	ch._free_city()
	ch._build_cistern()
	pl.gravity_on = false
	pl.velocity = Vector3.ZERO
	ch.yboat.visible = true
	ch.boat.global_position = Vector3(-28.2, ch.boat.global_position.y, 20.4)
	ch.yboat.global_position = Vector3(-28.4, ch.yboat.global_position.y, 13.3)
	ch._boat_yaw = 0.0
	pl.global_position = ch.boat.to_global(ch.SEAT)
	pl.pinned = true
	pl.eye_height = 1.12
	ch._seat_player()
	pl.rotation.y = 0.0
	ch._player_yaw_last = 0.0
	ch._bag_yanasma = true
	ch._yk_otur(false)
	ch.light_on = true
	pl.frozen = false
	ch.hud.line_shown.connect(func(k): print("S44 SOZ %.1f %s kalan=%.0f" % [ch._qt, k, ch._flat(ch.boat.global_position - ch.cis.exit_well)]))
	ch._quake()
	while not ch.meter.enabled or ch.phase != "quake":
		await get_tree().process_frame
	var s = load("C:/oyun/log/ekip/fetih/s44b_4.gd").new()
	s.o = self
	s.ch = ch
	s.pl = pl
	var coktu := [-1.0]
	var izle := func() -> void:
		while is_instance_valid(ch) and not ch._collapsed:
			await get_tree().process_frame
		print("S44 COKTU qt=%.1f kalan=%.0f uyari_duyuldu=%s" % [ch._qt, ch._flat(ch.boat.global_position - ch.cis.exit_well), ch._uyari_duyuldu])
	izle.call()
	await s.kurek(func(): return s.siradaki(ch.cis.exit_well), func(): return ch._qt > 0.0 and ch._flat(ch.boat.global_position - ch.cis.exit_well) < 2.0, 70.0)
	print("S44 VARDI qt=%.1f olay=%s" % [ch._qt, ch.events])


## Dünyada 0,9 m genişlikte (yarıçap 0,45) dik silindir a'dan b'ye sürülür: takıldığı yer (yoksa INF)
func _yol_olc(ch, a: Vector3, b: Vector3) -> Vector3:
	var sil := CylinderShape3D.new()
	sil.radius = 0.45
	sil.height = 1.5
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = sil
	q.collision_mask = ch.player.collision_mask
	q.exclude = [ch.player.get_rid()]
	var n := int(a.distance_to(b) / 0.1) + 1
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.95, 0))
		var c: Array = ch.get_world_3d().direct_space_state.intersect_shape(q, 4)
		if not c.is_empty():
			print("S44 YOL takili %s kime=%s" % [p.snapped(Vector3.ONE * 0.01), c.map(func(x): return str((x["collider"] as Node).get_path()).right(60))])
			return p
	return Vector3.INF


func _yuru(ch, sure: float) -> bool:
	var pl = ch.player
	var t := 0.0
	var son := -1.0
	Input.action_press("move_forward")
	while t < sure and Vector2(pl.global_position.x - ch.eudokia.global_position.x, pl.global_position.z - ch.eudokia.global_position.z).length() > 2.8:
		var h: Variant = ch.hud.marker.target
		if h is Node3D:
			h = (h as Node3D).global_position
		if h is Vector3:
			pl.face(Vector3(h.x, pl.global_position.y + 1.5, h.z))
		await get_tree().process_frame
		t += get_process_delta_time()
		if t - son > 0.5:
			son = t
			print("S44 yuru t=%.1f yer=%s isaret=%s" % [t, pl.global_position.snapped(Vector3.ONE * 0.1), ch.hud.marker.target])
	Input.action_release("move_forward")
	var vardi: bool = t < sure
	print("S44 YURU vardi=%s t=%.1f" % [vardi, t])
	return vardi


## Oyuncudan Eudokia'ya giden ışının çarptığı şey ve işaretin o an gösterdiği yer
func _isin(ch) -> void:
	var pl = ch.player
	var a: Vector3 = pl.global_position + Vector3(0, 1.35, 0)
	var b: Vector3 = ch.eudokia.global_position + Vector3(0, 1.35, 0)
	var q := PhysicsRayQueryParameters3D.create(a, b, 1)
	q.exclude = [pl.get_rid()]
	var c: Dictionary = pl.get_world_3d().direct_space_state.intersect_ray(q)
	var Uzak := load("res://scripts/npc/uzak_hedef.gd")
	print("S44 ISIN %s -> %s carpan=%s yer=%s gorulur=%s hedef='%s' isaret=%s" % [a, b, c.get("collider"), c.get("position"), Uzak.gorulur(pl, ch.eudokia.global_position), ch.hud.get("_hedef_ham"), ch.hud.marker.target])


func _avlu(ch) -> void:
	var pl = ch.player
	ch.battery = 0.0
	ch.set_meta("telefon_pil", 0.0)
	pl.show_remote(true)
	pl.hold_now("phone")
	await get_tree().create_timer(0.6).timeout
	print("S44 avlu oncesi eldeki=%s goster=%s" % [pl.held_item(), pl._hand_shown])
	ch._yard_end()
	while pl.frozen or str(ch.hud.get("_hedef_ham")) != ch.tr("UI_OBJ44_RETURN"):      # açılışın hedefi de Eudokia'yı gösterir: avlununki beklenir
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	print("S44 avlu basi eldeki=%s goster=%s" % [pl.held_item(), pl._hand_shown])
	var bas: Vector3 = pl.global_position
	var kapi: Vector3 = ch.AVLU_KAPISI
	var ic: Vector3 = Vector3(kapi.x, 0, kapi.z - 2.4)
	print("S44 GENIS bas-kapi=%s kapi-ic=%s ic-eudokia=%s" % [_yol_olc(ch, bas, kapi), _yol_olc(ch, kapi, ic), _yol_olc(ch, ic, ch.eudokia.global_position + (ic - ch.eudokia.global_position).normalized() * 1.6)])
	# Filmde duvara yürünen yer: sokakta gezen oyuncu işareti izleyince içeri girmeli
	pl.global_position = Vector3(-13.1, 0, -43.4)
	for i in 4:
		await get_tree().create_timer(0.1).timeout
		_isin(ch)
	await _yuru(ch, 25.0)
	pl.face(pl.global_position + Vector3(0, 1.5, -5))      # konuşana bakmayan oyuncu
	var t := 0.0
	var dis := {}
	var top := {}
	while not ch.hud.is_choosing() and t < 90.0:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		if ch.hud.line_open:
			var a := str(ch.hud.simdiki.get("anahtar"))
			var k: Node3D = {"D44B_E_BACK": ch.eudokia, "D44B_Y_BUCKET": ch.yakovos, "D44B_Y_BUCKET_KID": ch.yakovos, "D44B_K_HORSE": ch.kid, "D44B_TW_DJINN": ch._yard_tw[0]}.get(a)
			if k:
				top[a] = float(top.get(a, 0.0)) + dt
				var y: Vector3 = pl.camera.to_local(k.global_position + Vector3(0, 1.4, 0))
				if absf(rad_to_deg(atan2(y.x, -y.z))) > 38.0:
					dis[a] = float(dis.get(a, 0.0)) + dt
	print("S44 SOZ sureleri=%s kadraj_disi=%s eldeki=%s goster=%s" % [top, dis, pl.held_item(), pl._hand_shown])
	for n in ch._yard_tw:
		print("S44 komsu %s elde=%s" % [n.global_position.snapped(Vector3.ONE * 0.1), n.rig.get("_held") if n.rig else null])
	await _sayi(ch)


## Seçim kartında "1"e iki kez basınca eline eşya gelmemeli; yarım saniye sonra basınca gelmeli
func _sayi(ch) -> void:
	var pl = ch.player
	pl.show_remote(true)
	pl.select_item(0, false)
	pl.frozen = false
	await get_tree().create_timer(0.5).timeout
	var once: int = pl.held
	await _tus(KEY_1)
	pl.frozen = false
	await get_tree().create_timer(0.12).timeout
	pl.frozen = false
	await _tus(KEY_1)
	var hemen: int = pl.held
	await get_tree().create_timer(0.6).timeout
	pl.frozen = false
	await _tus(KEY_1)
	print("S44 SAYI once=%d ikinci_basis=%d (0 olmali) yarim_sn_sonra=%d (1 olmali) secim_acik=%s" % [once, hemen, pl.held, ch.hud.is_choosing()])


func _tus(k: Key) -> void:
	for b in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = b
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame
