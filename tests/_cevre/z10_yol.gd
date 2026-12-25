extends "res://scripts/chapter10z.gd"
## Yalnız yürüyüşler (görüntüsüz): tezgâhın çevresinden kazan başına, sonra kaçış; her adımda yer ve süre
func _l(m: String) -> void:
	var y := "C:/oyun/log/z10_yol.txt"
	var f := FileAccess.open(y, FileAccess.READ_WRITE if FileAccess.file_exists(y) else FileAccess.WRITE)
	f.seek_end()
	f.store_line("%.1f %s | tolga (%.2f, %.2f) kadri (%.2f, %.2f)" % [Time.get_ticks_msec() / 1000.0, m, player.global_position.x, player.global_position.z, kadri.global_position.x, kadri.global_position.z])
	f.close()

func _run() -> void:
	get_tree().current_scene = self
	hud.set_fade(0.0)
	player.global_position = TOLGA_AT + Vector3(0, 0.1, 0)
	for i in 20:
		await get_tree().physics_frame
	_l("bas fps=%d" % Engine.get_frames_per_second())
	var t0 := Time.get_ticks_msec()
	var y := Stage._dolas(player, player.global_position, OCAK_TOLGA[0], Callable(), true)
	_l("dolas %d ms %s" % [Time.get_ticks_msec() - t0, str(y)])
	for i in 0:
		var g := Time.get_ticks_msec()
		await _ocaga(i)
		_l("ocak%d %d ms, kazana %.2f m, bakis %s" % [i, Time.get_ticks_msec() - g, Vector2(player.global_position.x - STOVES[i].x, player.global_position.z - STOVES[i].z).length(), str(-player.camera.global_basis.z)])
		g = Time.get_ticks_msec()
		await _kasik(true, STOVES[i])
		_kasik(false)
		_l("kasik %d ms" % (Time.get_ticks_msec() - g))
	for son in [0, 1]:
		player.global_position = OCAK_TOLGA[son] + Vector3(0, 0.05, 0)
		kadri.global_position = OCAK_KADRI[son]
		await get_tree().physics_frame
		await get_tree().physics_frame
		var g := Time.get_ticks_msec()
		await _kacis(son)
		_l("kacis%d %d ms" % [son, Time.get_ticks_msec() - g])
	get_tree().quit()
	return
	day.make_night()
	_menu = [2, 2, 2]
	_ziyafet_yeri()
	await get_tree().create_timer(0.2).timeout
	_l("fatih otur %s sofra_y=%.3f" % [str(fatih.global_position), _sofra_y])
	fatih.set_activity("")
	fatih.position.y = CampDay.height(fatih.position.x, fatih.position.z)
	fatih.hold_item(_plate_model(1), false, false)
	var g = Time.get_ticks_msec()
	await _sultan_gelir(DOOR + Vector3(-1.2, 0, -0.6))
	_l("sultan %d ms %s" % [Time.get_ticks_msec() - g, str(fatih.global_position)])
	get_tree().quit()
