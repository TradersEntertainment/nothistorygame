extends Node
const CisternLevel := preload("res://scripts/level/cistern.gd")
## 44b: kuyudan tırmanış oyuncunun W'siyle sonuna varıyor mu, Boşluk ve S düşürüyor mu, kaç sn sürüyor (başsız mantık denemesi)

func _ready() -> void:
	_dene.call_deferred()


func _dene() -> void:
	var ch = load("res://scenes/chapter44b.tscn").instantiate()
	get_tree().root.add_child(ch)
	var t := 0.0
	while (not is_instance_valid(ch.player) or not is_instance_valid(ch.hud) or t < 1.0) and t < 60.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	var pl = ch.player
	print("CIK acilis %.0f evre=%s" % [t, ch.phase])
	ch.hud.zincir_birak()
	if ch.cis == null:
		ch._build_cistern()
	await get_tree().process_frame
	var goal: Vector3 = ch.cis.get("exit_well")
	var floor_y: float = CisternLevel.IMPOST_Y + CisternLevel.VAULT_H + 4.6
	pl.global_position = Vector3(goal.x, CisternLevel.WATER_Y + 0.25, goal.z + 0.12)
	pl.rotation.y = 0.0
	var bitti := [false]
	(func() -> void:
		await ch._kuyudan_cik(floor_y, 0.9)
		bitti[0] = true).call()
	await get_tree().process_frame
	print("CIK basladi hedef='%s' merdiven=%s boy=%.1f" % [ch.hud.get("_hedef_ham"), pl.ladder != null, pl.ladder.height if pl.ladder else -1.0])
	Input.action_press("move_forward")
	t = 0.0
	var son := 0.0
	var basti := false
	while not bitti[0] and t < 60.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if t - son > 2.0:
			son = t
			print("CIK t=%.1f y=%.2f lt=%.2f x=%.2f z=%.2f" % [t, pl.global_position.y, pl._ladder_t, pl.global_position.x - goal.x, pl.global_position.z - goal.z])
		if t > 5.0 and not basti:
			basti = true
			var y0: float = pl.global_position.y
			Input.action_release("move_forward")
			Input.action_press("jump")
			await get_tree().create_timer(0.3, false).timeout
			Input.action_release("jump")
			Input.action_press("move_back")
			await get_tree().create_timer(0.8, false).timeout
			Input.action_release("move_back")
			print("CIK bosluk+S sonrasi fark=%.2f merdiven=%s" % [pl.global_position.y - y0, pl.ladder != null])
			Input.action_press("move_forward")
	print("CIK bitti=%s t=%.1f y=%.2f hedef_y=%.2f donuk=%s hedef='%s'" % [bitti[0], t, pl.global_position.y, floor_y, pl.frozen, ch.hud.get("_hedef_ham")])
	get_tree().quit()
