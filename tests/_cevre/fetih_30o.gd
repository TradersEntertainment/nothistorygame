extends Node
## 30o: kuleden iniş (E, S, hedefin bitmesi) ve sondaki sargı işi, bölümün kendi işlevleriyle (başsız mantık denemesi)

func _ready() -> void:
	_dene.call_deferred()


func _bas(ad: String) -> void:
	await get_tree().process_frame
	Input.action_press(ad)
	var e := InputEventAction.new()
	e.action = ad
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(0.12, false).timeout
	Input.action_release(ad)
	var e2 := InputEventAction.new()
	e2.action = ad
	Input.parse_input_event(e2)
	await get_tree().process_frame


func _dene() -> void:
	var ch = load("res://scenes/chapter30o.tscn").instantiate()
	get_tree().root.add_child(ch)
	Engine.time_scale = 3.0
	var t := 0.0
	while (not is_instance_valid(ch.player) or ch.player.frozen) and t < 90.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	var pl = ch.player
	print("D30 acilis %.0f evre=%s yer=%s" % [t, ch.phase, pl.global_position])
	if OS.get_environment("D30") != "esir":      # D30=esir: yalnız yenilgi sonu (makine yavaşken süre yetmiyor)
		await _zafer(ch, pl)
	# Sarılmayan yaralı: süre dolunca iş kapanır, istem ve hedef kalmaz
	ch.wounded.visible = true
	ch.wounded.global_position = pl.global_position + Vector3(0, 0, -1.2)
	var kb := [false]
	ch._sargi_acik = true
	ch._yarayi_bagla(kb)
	for i in 12:
		await get_tree().process_frame
	var once: String = ch.hud.prompt_text()
	ch._sargi_acik = false
	for i in 4:
		await get_tree().process_frame
	print("D30 kapanis once='%s' sonra='%s' hedef='%s' bitti=%s" % [once, ch.hud.prompt_text(), ch.hud.get("_hedef_ham"), kb[0]])
	# Ateş sepetleri yerinde mi
	for n in ch.find_children("AtesSepeti*", "Node3D", true, false):
		print("D30 sepet %s" % n.global_position)
	# Yenilgi sonu: el uzatan azap, sonra kâtibi kaldırıp götüren er
	const KolunaGir := preload("res://scripts/npc/koluna_gir.gd")
	pl.global_position = Vector3(12.8, Blachernae.zemin_y(12.8, 11.3) + 0.05, 12.05)
	ch._lie_injured()
	var y0: Vector3 = pl.global_position
	ch._yat.kalk_olur = true
	pl.face(ch.ladder.point_at(1.2))
	for i in 5:
		await get_tree().process_frame
	print("D30 yerde yer=%s istem='%s' dayanak_uzak=%.2f" % [y0, ch.hud.prompt_text(), Vector2(y0.x - ch.ladder.point_at(0.0).x, y0.z - ch.ladder.point_at(0.0).z).length()])
	Input.action_press("move_forward")
	await get_tree().create_timer(9.0, false).timeout
	Input.action_release("move_forward")
	print("D30 surundu %.2f m hedef='%s' goz=%.2f" % [pl.global_position.distance_to(y0), ch.hud.get("_hedef_ham"), pl.eye_height])
	await _bas("interact")
	await get_tree().create_timer(1.0, false).timeout
	print("D30 dogruluyor goz=%.2f deniyor=%s istem='%s'" % [pl.eye_height, ch._yat.deniyor, ch.hud.prompt_text()])
	await get_tree().create_timer(1.8, false).timeout
	print("D30 dustu goz=%.2f deneme=%d istem='%s'" % [pl.eye_height, ch._yat.deneme, ch.hud.prompt_text()])
	ch._yat.birak()
	pl.global_position = y0
	var az = Soldier.new(Color("6a4a3a"), "stand", "azap")
	ch.add_child(az)
	az.global_position = Vector3(11.65, Blachernae.zemin_y(11.65, 11.3), 11.3)
	az.look_target = pl
	for i in 60:
		await get_tree().process_frame
	pl.face(az.global_position + Vector3(0, 1.2, 0))
	KolunaGir.el_uzat(az, pl, 1.4)
	for k in 5:
		await get_tree().create_timer(0.35, false).timeout
		var el = az.rig.elbow_r
		var av: Vector3 = el.to_global(el.get_meta("hand", Vector3(0, -0.27, 0)))
		print("D30 el %d avuc=%s goz=%s uzak=%.2f ekranda=%s" % [k, av, pl.camera.global_position, av.distance_to(pl.camera.global_position), pl.camera.unproject_position(av)])
	az.queue_free()
	var grant = ch._captors(pl.global_position)
	pl.face(grant.global_position + Vector3(0, 1.5, 0))
	var kg = KolunaGir.kur(ch, pl, ch.hud, ch._kaldiran, {"istem": ch.tr("UI_PROMPT30O_OMUZ"), "hedef": ch.tr("UI_OBJ30O_ESIR"),
		"yol": Vector3(-1.0, 0.0, -0.05), "onde": grant, "isikci": ch._mesaleci,
		"zemin": func(x: float, z: float) -> float: return Blachernae.zemin_y(x, z)})
	kg.gotur([["SPK_TOLGA", "D30O_T_CAPTIVE"], ["SPK_NIHAT", "D30O_N_CAPTIVE"]])
	for i in 12:
		await get_tree().process_frame
	print("D30 kaldir istem='%s'" % ch.hud.prompt_text())
	await _bas("interact")
	Input.action_press("move_forward")
	t = 0.0
	var son := -9.0
	while is_instance_valid(kg) and t < 70.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t - son > 6.0:
			son = t
			var o: Vector3 = pl.global_position
			print("D30 yol %.1f oyuncu=%s goz=%.2f er=%s grant=%s isik=%s hedef='%s' soz=%s" % [t, o.snapped(Vector3.ONE * 0.01), pl.eye_height,
				(ch._kaldiran.global_position - o).snapped(Vector3.ONE * 0.01), (grant.global_position - o).snapped(Vector3.ONE * 0.01),
				(ch._mesaleci.global_position - o).snapped(Vector3.ONE * 0.01), ch.hud.get("_hedef_ham"), ch.hud.simdiki.get("anahtar", "")])
		if t > 12.0:      # bırakınca er kendisi yürütür
			Input.action_release("move_forward")
	for i in 4:
		await get_tree().process_frame
	print("D30 goturme bitti %.1f sn yer=%s hedef='%s'" % [t, pl.global_position, ch.hud.get("_hedef_ham")])
	get_tree().quit()


func _zafer(ch, pl) -> void:
	var t := 0.0
	pl.global_position = ch.tower_ladder.top_exit() + Vector3(0, 0.1, 0)
	for i in 30:
		await get_tree().physics_frame
	ch.hud.konusurken_is = true      # gerçek akışta söz "is" kipinde sürer
	ch._kuleden_yuru()
	for i in 20:
		await get_tree().process_frame
	print("D30 tepede yer=%s kulede=%s istem=%s hedef=%s inilir=%s" % [pl.global_position, ch._kulede(), ch.hud.prompt_text(), ch.hud.get("_hedef_ham"), ch.tower_ladder.inilir])
	await _bas("interact")
	print("D30 tutundu=%s t=%.1f" % [pl.ladder != null, pl._ladder_t])
	Input.action_press("move_back")
	t = 0.0
	while ch._kulede() and t < 20.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	Input.action_release("move_back")
	for i in 5:
		await get_tree().process_frame
	print("D30 indi %.1f sn yer=%s hedef='%s' istem='%s'" % [t, pl.global_position, ch.hud.get("_hedef_ham"), ch.hud.prompt_text()])
	# Sargı
	pl.global_position = Vector3(10.0, Blachernae.zemin_y(10.0, 35.0) + 0.1, 35.0)
	ch.zaganos.global_position = Vector3(10.5, Blachernae.zemin_y(10.5, 38.0), 38.0)
	for i in 30:
		await get_tree().physics_frame
	await ch._yarali_birak()
	pl.frozen = false
	var b := [false]
	ch._yarayi_bagla(b)
	for k in 2:
		t = 0.0
		while ch.hud.prompt_text() == "" and t < 8.0:
			await get_tree().process_frame
			t += get_process_delta_time()
		print("D30 sargi %d istem='%s' hedef='%s' uzak=%.2f" % [k, ch.hud.prompt_text(), ch.hud.get("_hedef_ham"), pl.global_position.distance_to(ch.wounded.global_position)])
		await _bas("interact")
	t = 0.0
	while not b[0] and t < 10.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	var kn = ch.wounded.rig.knee_r
	print("D30 bagli=%s %.1f sn diz=%s hedef='%s'" % [b[0], t, kn.global_position, ch.hud.get("_hedef_ham")])
	for c in kn.get_children():
		if c is MeshInstance3D and c.name != "Baked":
			print("D30   sarim %s kutu=%s" % [c.name, c.global_transform * c.get_aabb()])
	var g = ch.wounded.get_node_or_null("GDeri")
	if g:
		var sk = g.skel
		for bn in ["L_Calf", "R_Calf", "L_Foot", "R_Foot"]:
			print("D30   %s %s" % [bn, (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bn)).origin)])
