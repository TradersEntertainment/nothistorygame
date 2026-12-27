extends Node
## Oyuncunun gözünden oynayıp sıralı kare alır (tuşlarla yürür, E'ye basar; ışınlanmaz). kapak.sh içinden:
##   --bekle=1 --kodbekle=640 --kod='load("res://tests/_cevre/duvar_oyna.gd").new().basla(ch, pl, "C:/…/senaryo.gd", "C:/…/kare")'
## Senaryo: "extends RefCounted\nfunc k(o, ch, pl): await …". Günlükte 2 sn'de bir "DO" satırı: süre, evre, yer, hedef.
var ch: Node
var pl: Player
var yer := ""
var n := 0
var gec := true          # açık repliği geçer
var t := 0.0
var _gt := 0.0
var _yt := 0.0
var _hedef := ""


func basla(c: Node, p: Node, senaryo: String, klasor: String) -> void:
	ch = c
	pl = p
	yer = klasor
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(yer)
	c.get_tree().root.add_child(self)
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string(senaryo)
	if g.reload() != OK:
		print("DO SENARYO BOZUK")
		get_tree().quit()
		return
	await g.new().k(self, ch, pl)
	print("DO BITTI %.0f sn" % t)
	get_tree().quit()


## Aynı açılışta başka bölüme geçer (kuyruk doluyken): senaryonun sonunda. Kareler `klasor`a, sıra baştan
func yeni(bolum: String, bayrak: Dictionary, senaryo: String, klasor: String) -> void:
	print("DO BOLUM BITTI %.0f sn" % t)
	Engine.time_scale = 1.0
	get_tree().paused = false
	for e in ["move_forward", "sprint", "interact"]:
		Input.action_release(e)
	var eski := ch
	pl = null
	ch = null
	eski.queue_free()
	for i in 6:
		await get_tree().process_frame
	for b in bayrak:
		GameState.flags[b] = bayrak[b]
	GameState._snapshots.clear()      # aynı bölüm yeniden açılınca ilk açılışın bayraklarına dönmesin
	yer = klasor
	n = 0
	t = 0.0
	DirAccess.make_dir_recursive_absolute(yer)
	var c: Node = (load("res://scenes/chapter%s.tscn" % bolum) as PackedScene).instantiate()
	get_tree().root.add_child(c)
	var u := 0.0
	while not is_instance_valid(c.get("player")) and u < 240.0:
		await get_tree().create_timer(0.5).timeout
		u += 0.5
	await get_tree().create_timer(1.0).timeout
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	ch = c
	pl = c.get("player")
	print("DO YENI BOLUM ", bolum)
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string(senaryo)
	if g.reload() != OK:
		print("DO SENARYO BOZUK ", senaryo)
		return
	await g.new().k(self, ch, pl)


func _process(d: float) -> void:
	if not is_instance_valid(pl):
		return
	t += d
	_gt += d
	var hud: Node = pl.get_tree().get_first_node_in_group("hud") if pl.get_tree().has_group("hud") else ch.get("hud")
	if gec and _gt > 0.3 and hud and hud.get("line_open"):
		_gt = 0.0
		_gec_tusu(true)
		await get_tree().process_frame
		await get_tree().process_frame
		_gec_tusu(false)
	_yt += d
	var h := str(hud.get("_hedef_ham")) if hud else ""
	if _yt > 2.0 or h != _hedef:
		_yt = 0.0
		_hedef = h
		print("DO %.1f faz=%s yer=%s hp=%.0f donuk=%s istem='%s' hedef='%s'" % [t, ch.get("phase"), pl.global_position.snapped(Vector3.ONE * 0.1), pl.hp, pl.frozen,
			hud.prompt_text() if hud else "", h.replace("\n", " / ")])


func bekle(s: float) -> void:
	await get_tree().create_timer(s, false).timeout


func kadar(f: Callable, en := 60.0) -> bool:
	var u := 0.0
	while u < en:
		if f.call():
			return true
		await get_tree().process_frame
		u += get_process_delta_time()
	print("DO KADAR DOLDU ", en)
	return false


## Tuşla yürür (duvardan geçmez). Önü kapanınca oyuncu gibi yana döner, engelin yanından dolanır. Varınca true
func git(h: Vector3, sure := 25.0, kos := true, yakin := 0.6) -> bool:
	var u := 0.0
	var tak := 0.0
	var son := pl.global_position
	var sap := 0.0          # yoldan sapma açısı ve kalan süresi
	var sap_t := 0.0
	var kac := 0
	var yan := 1.0
	while u < sure:
		var d := Vector2(h.x - pl.global_position.x, h.z - pl.global_position.z)
		if d.length() < yakin:
			break
		var yon := Vector3(d.x, 0, d.y).normalized().rotated(Vector3.UP, sap if sap_t > 0.0 else 0.0)
		pl.face(Vector3(pl.global_position.x, pl.global_position.y + 1.55, pl.global_position.z) + yon * 4.0)
		Input.action_press("move_forward")
		if kos:
			Input.action_press("sprint")
		await get_tree().process_frame
		var dt := get_process_delta_time()
		u += dt
		sap_t -= dt
		tak = tak + dt if pl.global_position.distance_to(son) < 0.5 * dt else 0.0
		son = pl.global_position
		if tak > 0.35:
			tak = 0.0
			kac += 1
			if kac > 14:
				print("DO TAKILDI %s -> %s donuk=%s" % [pl.global_position, h, pl.frozen])
				break
			if kac % 3 == 0:
				yan = -yan
			sap = yan * deg_to_rad(55.0 + 22.0 * (kac % 3))
			sap_t = 0.55 + 0.12 * kac
	Input.action_release("move_forward")
	Input.action_release("sprint")
	if kac > 0:
		print("DO DOLANDI %d kez -> %s kalan=%.1f" % [kac, h.snapped(Vector3.ONE * 0.1), Vector2(h.x - pl.global_position.x, h.z - pl.global_position.z).length()])
	return Vector2(h.x - pl.global_position.x, h.z - pl.global_position.z).length() < yakin + 0.2


func bas(ad: String, s := 0.12) -> void:
	# action_press zamanlayıcıdan sonra (_process bittikten sonra) çağrılınca o karenin "yeni basıldı" bilgisi kaçıyordu: tuş yalnız olayla basılır
	var e := InputEventAction.new()
	e.action = ad
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(s, false).timeout
	Input.action_release(ad)
	var e2 := InputEventAction.new()
	e2.action = ad
	e2.pressed = false
	Input.parse_input_event(e2)


func bak(p: Vector3) -> void:
	pl.face(p)
	for i in 3:
		await get_tree().process_frame


func kare(ad: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	n += 1
	im.save_jpg(yer.path_join("%02d_%s.jpg" % [n, ad]), 0.88)
	print("DO KARE %02d_%s t=%.1f" % [n, ad, t])


func seri(ad: String, adet: int, ara: float) -> void:
	for i in adet:
		await kare("%s%d" % [ad, i])
		await bekle(ara)


## Konuşmayı geçen tuş olayla basılır: _process içinde action_press, bekleyen arayüze o karede "yeni basıldı" görünmüyordu
func _gec_tusu(basili: bool) -> void:
	var e := InputEventAction.new()
	e.action = "advance"
	e.pressed = basili
	Input.parse_input_event(e)
