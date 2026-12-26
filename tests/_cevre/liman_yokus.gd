extends "res://scripts/chapter35o.gd"
## bassiz.sh: 35o yokuşu oyuncu gibi (bot kipi kapalı, tuşlarla) görüntüsüz oynanır; evreleri ve hataları yazar

var _u := 0.0
var _son := ""


func _run() -> void:
	var bot := "bot" in OS.get_cmdline_user_args() or "slip" in OS.get_cmdline_user_args()
	GameState.autotest = bot
	Engine.time_scale = 3.0
	hud.set_fade(0.0)
	_yaz()
	if not bot:
		_oyna()
	await _slope()
	print("YOKUS bitti u=%.0f slips=%d snaps=%d" % [_u, slips, snaps])
	if bot or "gece" in OS.get_cmdline_user_args():
		GameState.autotest = true
		await _night()
		print("GECE bitti sonuc=%s tutulan=%d" % [_outcome, caught])
	get_tree().quit()


func _yaz() -> void:
	while is_inside_tree():
		_u += get_process_delta_time()
		var h := "faz=%s kazik=%d usta=%s daya=%s istem='%s' takoz=%s" % [phase, _post, _usta_hal, _daya.durum if is_instance_valid(_daya) else "-", hud.prompt_text(),
			(_takoz.elde if is_instance_valid(_takoz) else "-")]
		if h != _son:
			_son = h
			print("%.1f s=%.1f ibre=%.2f p=%s urban=%s %s" % [_u, level.convoy_s, balance.value, player.global_position.snapped(Vector3.ONE * 0.1), urban.global_position.snapped(Vector3.ONE * 0.1), h])
		await get_tree().process_frame


func _bas(tus: String) -> void:
	for b in [true, false]:
		var e := InputEventAction.new()
		e.action = tus
		e.pressed = b
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _oyna() -> void:
	while phase != "slope":
		await get_tree().process_frame
	var geri := "gec" in OS.get_cmdline_user_args()      # takoza hiç gitmeyen oyuncu
	while phase == "slope" and is_instance_valid(_daya):
		await get_tree().process_frame
		var istem: String = hud.prompt_text()
		if _daya.durum == "kayiyor" and _daya._t > 0.5:
			await _bas("jump")
		elif player.frozen:
			if balance.value > 0.1:
				Input.action_press("interact")
			elif balance.value < -0.1:
				Input.action_release("interact")
		else:
			Input.action_release("interact")
			await get_tree().create_timer(2.0, false).timeout
			if geri and _usta_hal in ["kos", "tek"]:
				continue
			var y: Vector3 = _gy(ThraceRoad.POST2 + TUT_YER)
			if _tasiyor:
				pass
			elif _usta_hal == "getir" or _post == 3:
				y = _gy(ThraceRoad.POST3 + TUT_YER3)
			elif _takoz.elde:
				y = _gy(_son_teker() + Vector3(1.3, 0, 0.8))
			else:
				y = _gy(TAKOZ_YER + Vector3(-0.5, 0, -1.0))
			player.global_position = y + Vector3(0, 0.05, 0)
			await get_tree().process_frame
			await get_tree().process_frame
			print("  istem: ", hud.prompt_text())
			await _bas("interact")
