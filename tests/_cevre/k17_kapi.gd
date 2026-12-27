extends "res://scripts/chapter17.gd"
## Bölüm 17 önsözünün sonu → koridor → 1815 kapısı → dönüş → asansör, gerçek tuşlarla. Başsız:
##   SURE=240 bash C:/oyun/arac/bassiz.sh res://tests/_cevre/k17_kapi.tscn [--an=kapi: sahada o andan] [--dogru: kapıya uğramadan asansöre]
var hata := 0


func _bak(ad: String, olur: bool, ek := "") -> void:
	hata += 0 if olur else 1
	print("K17 %s %s %s [%d sn]" % ["tamam" if olur else "HATA", ad, ek, Time.get_ticks_msec() / 1000])


func _bas(ad: String, on: bool) -> void:
	var e := InputEventAction.new()
	e.action = ad
	e.pressed = on
	Input.parse_input_event(e)


func _bekle(f: Callable, sn: float) -> bool:
	var t := 0.0
	while not f.call():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t > sn:
			return false
	return true


func _yuru(p: Vector3, sn := 60.0) -> bool:      # Büro'nun yerelinde
	var g := bureau.to_global(p)
	var r := await _bekle(func() -> bool:
		var d := g - player.global_position
		player.rotation.y = atan2(-d.x, -d.z)
		_bas("move_forward", true)
		return Vector2(d.x, d.z).length() < 0.5, sn)
	_bas("move_forward", false)
	return r


var _kabin_soz := false

## Asansör açıldıktan sonra kabindeki konuşmayı baştan izler; durum değiştikçe yazar
func _kabin_izle() -> void:
	var son := ""
	var t := 0.0
	while is_inside_tree() and t < 200.0:
		t += get_process_delta_time()
		var u := get_node_or_null("KapiUgrak")
		var hal := "acik=%s kabin=%s soz=%s zincir=%s donuk=%s oynandi=%s surer=%s" % [bureau.lift_open, bureau.in_cabin(player), hud.is_talking(), hud.chain_busy(),
			player.frozen, u.kapi.oynandi if u != null and is_instance_valid(u.kapi) else -1, bureau.lift_bekle.is_valid() and bureau.lift_bekle.call()]
		if hal != son:
			print("K17 KABIN %.1f %s" % [t, hal])
			son = hal
		_kabin_soz = _kabin_soz or (bureau.lift_open and bureau.in_cabin(player) and hud.chain_busy())
		await get_tree().process_frame


func _an_arg() -> String:
	for q in OS.get_cmdline_user_args():
		if q.begins_with("--an="):
			return q.substr(5)
	return ""


func _run() -> void:
	preload("res://tests/_cevre/k16_taslak.gd").yukle()
	Engine.time_scale = 6.0
	_build_bureau()
	hud.set_fade(0.0)
	_oyna()
	await _asansore_yuru([["SPK_NIHAT", "D17_N_RULE"], ["SPK_TOLGA", "D17_T_RULE"]])
	print("K17 ASANSORE GECILDI z=%.1f" % bureau.to_local(player.global_position).z)
	await _send_off(Siege.first_path())
	_bak("asansor gitti", true)
	Engine.time_scale = 1.0
	print("K17 BITTI hata=%d" % hata)
	get_tree().quit()


func _oyna() -> void:
	await get_tree().create_timer(1.0).timeout
	var u := get_node_or_null("KapiUgrak")
	_bak("ugrak kuruldu", u != null and u.kapi != null)
	var iz := bureau.get_children().filter(func(q: Node) -> bool: return q.get_script() == preload("res://scripts/level/camurlu_iz.gd") or String(q.name).contains("CamurluIz")).size()
	_bak("iki cift iz", iz == 2, str(iz))
	if "--dogru" in OS.get_cmdline_user_args():
		await _yuru(Vector3(0.0, 0, 0.0))      # Nihat geride kalan oyuncuyu bekler: önce birlikte yürünür
		await _yuru(Vector3(0.3, 0, -28.0))
		_bak("nihat panelde", await _bekle(func() -> bool: return nihat.position.distance_to(Bureau.NIHAT_PANEL_POS) < 0.6, 90.0), str(nihat.position))
		await _yuru(Vector3(0.0, 0, -34.0))
		await _yuru(Bureau.LIFT_IN)
		return
	if "--yakin" in OS.get_cmdline_user_args():      # kısa koşu: koridorun ortasından
		await _bekle(func() -> bool: return not hud.chain_busy(), 60.0)
		player.global_position = bureau.to_global(Vector3(0.0, 0.05, -58.0))
	else:
		await _yuru(Vector3(0.0, 0, 0.0))
	await _yuru(Vector3(0.0, 0, -66.4))
	_bak("nihat pesinden geldi", await _bekle(func() -> bool: return nihat.global_position.distance_to(player.global_position) < 2.6, 90.0),
		"%s oyuncu %s" % [nihat.position, player.position])
	var st: Node3D = load("res://scripts/uc_sekme_1815.gd").kapi_yeri(bureau)
	_bak("kapi sahnesi", st != null)
	await _yuru(Vector3(signf(st.position.x) * 0.9, 0, bureau.to_local(st.global_position).z), 15.0)
	player.face(st.global_position + Vector3(0, 1.0, 0))
	_bak("yuklendi", await _bekle(func() -> bool: return u.kapi._yuklendi, 240.0))
	_bak("istem", await _bekle(func() -> bool: return player.focus_id == "door:1815" and bureau.prompt_for("door:1815") != "", 20.0),
		"%s / %s donuk=%s soz=%s" % [player.focus_id, bureau.prompt_for("door:1815"), player.frozen, hud.chain_busy()])
	var yer := player.global_position
	_bas("interact", true)
	await get_tree().process_frame
	await get_tree().process_frame
	_bas("interact", false)
	_bak("saha", await _bekle(func() -> bool: return is_instance_valid(u.kapi.saha), 200.0))
	if not is_instance_valid(u.kapi.saha):
		get_tree().quit()
		return
	var s: Node = u.kapi.saha
	s.atla = _an_arg() if _an_arg() != "" else "kapi"
	_bak("sahada", await _bekle(func() -> bool: return s.an != "", 60.0), str(s.an))
	_bak("sahada nihat", is_instance_valid(s.nihat) and s.nihat.is_visible_in_tree() and not nihat.is_visible_in_tree())
	await get_tree().create_timer(2.0).timeout
	var b: Vector3 = s.buro.global_position
	player.global_position = b + s.buro.global_basis.z * 3.0
	player.face(b + Vector3(0, 1.3, 0))
	_bas("move_forward", true)
	_bak("donus", await _bekle(func() -> bool: return not u.kapi.iceride, 40.0), str(u.kapi.son_sonuc))
	_bas("move_forward", false)
	var dy := bureau.to_local(player.global_position)
	_bak("koridorun ortasinda, onu acik", absf(dy.x) < 0.2 and yer.distance_to(player.global_position) < 2.0 and (-player.global_basis.z).z > 0.9, str(dy))
	_bak("nihat yaninda", nihat.is_visible_in_tree() and nihat.global_position.distance_to(player.global_position) < 2.5)
	var iz_yol := []      # tuşa basmadan yerinde kalmalı
	for i in 15:
		await get_tree().create_timer(0.2).timeout
		iz_yol.append("%.1f:%s hiz=%.1f donuk=%s ileri=%s nihat=%s" % [i * 0.2, bureau.to_local(player.global_position).snappedf(0.01), player.velocity.length(), player.frozen,
			Input.is_action_pressed("move_forward"), bureau.to_local(nihat.global_position).snappedf(0.01)])
	var oynadi := bureau.to_local(player.global_position).distance_to(dy)
	_bak("nihat onunde gorunur", (nihat.global_position - player.global_position).normalized().dot(-player.global_basis.z) > 0.7, iz_yol[-1])
	# Nihat'ı duran oyuncunun içinden geçirmeye çalışır: oyuncu yerinden oynamamalı
	nihat.global_position = player.global_position + player.global_basis.z * 0.5
	await get_tree().create_timer(1.5).timeout
	oynadi = maxf(oynadi, bureau.to_local(player.global_position).distance_to(dy))
	_bak("donuste yerinde", oynadi < 0.3, "%.2f m" % oynadi)
	if oynadi >= 0.3:
		print("K17 YOL " + "\nK17 YOL ".join(iz_yol))
	_bak("koridorda soz", await _bekle(func() -> bool: return hud.chain_busy(), 6.0))
	_bak("kapi yeniden cekmez", not u.kapi.hazir())
	await _bekle(func() -> bool: return not hud.chain_busy(), 40.0)
	_bak("soz bitti", not hud.chain_busy())
	for q: Vector3 in [Vector3(0.0, 0, -60.0), Vector3(0.0, 0, -51.0), Vector3(0.0, 0, -42.0), Vector3(0.2, 0, -34.0)]:
		_bak("donuste yol acik z=%.0f" % q.z, await _yuru(q, 25.0), "oyuncu %s nihat %s" % [bureau.to_local(player.global_position).snappedf(0.01), nihat.position.snappedf(0.01)])
	_kabin_izle()
	_bak("asansor acildi", await _bekle(func() -> bool: return bureau.lift_open, 90.0))
	_bak("nihat panele dondu", await _bekle(func() -> bool: return nihat.position.distance_to(Bureau.NIHAT_PANEL_POS) < 0.7, 60.0), str(nihat.position))
	await _yuru(Bureau.LIFT_IN)
	_bak("kabinde", bureau.in_cabin(player))
	_bak("kabinde soz", await _bekle(func() -> bool: return _kabin_soz, 60.0))
