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
	get_tree().quit()
