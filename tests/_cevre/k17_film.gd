extends "res://tests/_cevre/k17_kapi.gd"
## 1815 uğrağının filmi, oyuncunun gözünden ve ayağıyla: Bölüm 17 önsözünün sonu, koridordaki izler, kapı, Waterloo sabahı, dönüş, asansör.
##   bash tools/donem1815/k17_kos.sh film <ad> k17_film.tscn      (--kare=<klasör>: film yerine seçilmiş anların kareleri · --an=kapi: yalnız saha kapısı, dönüş ve asansör)
var kare_yeri := ""


func _run() -> void:
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--kare="):
			kare_yeri = q.substr(7)
	preload("res://tests/_cevre/k16_taslak.gd").yukle()
	Engine.time_scale = 2.0 if kare_yeri != "" else 1.0
	_build_bureau()
	hud.set_fade(0.0)
	_oyna()
	await _asansore_yuru([["SPK_NIHAT", "D17_N_RULE"], ["SPK_TOLGA", "D17_T_RULE"]])
	await _send_off(Siege.first_path())
	print("K17 FILM kare=%d son" % Engine.get_process_frames())
	Engine.time_scale = 1.0
	print("K17 BITTI hata=%d" % hata)
	get_tree().quit()


func _cek(ad: String) -> void:
	print("K17 FILM kare=%d %s" % [Engine.get_process_frames(), ad])
	if kare_yeri != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(kare_yeri + ad + ".jpg", 0.92)


func _sn(t: float) -> void:
	await _bekle(func() -> bool: return false, t)


## Yumuşak bakış
func _don(p: Vector3, sn := 0.8) -> void:
	var y0 := player.rotation.y
	var x0 := player.camera.rotation.x
	var d := p - player.camera.global_position
	var y1 := atan2(-d.x, -d.z)
	var x1 := atan2(d.y, Vector2(d.x, d.z).length())
	var t := 0.0
	while t < sn:
		t += get_process_delta_time()
		var u := smoothstep(0.0, 1.0, minf(t / sn, 1.0))
		player.rotation.y = y0 + angle_difference(y0, y1) * u
		player.camera.rotation.x = lerpf(x0, x1, u)
		await get_tree().process_frame


func _yuru(p: Vector3, sn := 60.0, yakin := 0.45) -> bool:
	var g := bureau.to_global(p)
	var once := player.global_position
	var r := await _bekle(func() -> bool:
		var d := g - player.global_position
		player.rotation.y = lerp_angle(player.rotation.y, atan2(-d.x, -d.z), 0.1)
		player.camera.rotation.x = lerpf(player.camera.rotation.x, -0.12, 0.04)
		_bas("move_forward", absf(angle_difference(player.rotation.y, atan2(-d.x, -d.z))) < 0.35)      # önce döner, sonra yürür: kavis çizip kapı kanadına giriyordu
		return Vector2(d.x, d.z).length() < yakin or (g - once).dot(d) < 0.0, sn)
	_bas("move_forward", false)
	return r


func _oyna() -> void:
	await _sn(0.5)
	var u := get_node_or_null("KapiUgrak")
	_bak("ugrak", u != null and u.kapi != null)
	var kisa := _an_arg() != ""
	if kisa:
		await _bekle(func() -> bool: return not hud.chain_busy(), 60.0)
		player.global_position = bureau.to_global(Vector3(0.0, 0.05, -58.0))
	else:
		await _yuru(Vector3(0.0, 0, 0.2))
		await _yuru(Vector3(0.1, 0, -31.0))
		await _don(bureau.to_global(Vector3(0.3, 0.0, -36.5)), 0.9)
		await _cek("f00_izler_asansor")
		await _sn(1.2)
		await _yuru(Vector3(-0.3, 0, -46.0))
	await _yuru(Vector3(-0.1, 0, -64.4))
	var st: Node3D = load("res://scripts/uc_sekme_1815.gd").kapi_yeri(bureau)
	await _don(st.global_position + Vector3(-0.5, -0.5, 0.3), 0.8)
	await _cek("f01_izler_kapi")
	await _sn(0.9)
	await _yuru(Vector3(signf(st.position.x) * 0.2, 0, bureau.to_local(st.global_position).z), 8.0, 0.2)      # tam önüne, sonra bir adım yaklaş
	await _don(st.global_position + Vector3(0, 0.85, 0), 0.7)
	_bak("istem", await _bekle(func() -> bool: return player.focus_id == "door:1815" and bureau.prompt_for("door:1815") != "", 120.0), player.focus_id)
	_bas("interact", true)
	await _bekle(func() -> bool: return false, 0.1)
	_bas("interact", false)
	await _sn(6.0)
	await _cek("f02_kapida_konusma")
	_bak("saha", await _bekle(func() -> bool: return is_instance_valid(u.kapi.saha), 60.0))
	if kisa:
		u.kapi.saha.atla = _an_arg()
	var o: Node = load("res://tests/_cevre/k15_film.gd").new()
	o.gomulu = true
	o.ch = self
	o.kare = kare_yeri
	add_child(o)
	await o.saha_bitti
	hata += int(o.hata)
	o.queue_free()
	for t: String in ["move_forward", "move_back", "move_left", "move_right", "interact"]:
		_bas(t, false)
	print("K17 DONUS yer=%s yon=%.2f" % [bureau.to_local(player.global_position), rad_to_deg(player.rotation.y)])
	await _don(bureau.to_global(Vector3(0.0, 1.2, -56.0)), 0.5)      # saha botu son karelerde başka yana çevirmiş olabilir
	await _sn(0.6)
	print("K17 DONUS2 yer=%s nihat=%s ileri=%s" % [bureau.to_local(player.global_position), bureau.to_local(nihat.global_position), Input.is_action_pressed("move_forward")])
	_bak("donuste yerinde", absf(bureau.to_local(player.global_position).x) < 0.15, "")
	await _cek("f90_donus")
	await _sn(5.0)
	await _cek("f91_islak_izler")
	await _bekle(func() -> bool: return not hud.chain_busy(), 20.0)
	await _don(st.global_position + Vector3(0, 0.45, 0), 1.0)
	await _sn(1.6)
	await _cek("f92_kucuk_er")
	await _yuru(Vector3(0.0, 0, -45.0))
	await _yuru(Vector3(0.2, 0, -34.0))
	await _bekle(func() -> bool: return bureau.lift_open and nihat.position.distance_to(Bureau.NIHAT_PANEL_POS) < 0.7, 60.0)
	await _yuru(Bureau.LIFT_IN)
	await _sn(4.0)
	await _cek("f93_kabinde")
