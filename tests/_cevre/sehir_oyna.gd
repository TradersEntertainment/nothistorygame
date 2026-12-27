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
	print("DO BITTI %.0f sn donuk=%.0f sn" % [t, donuk_top])
	get_tree().quit()


## Bölümü (başlık ekranı olmadan) baştan açar; bayrak ve çanta çağırandan kurulur
func ac(bolum: String, en := 240.0) -> void:
	if is_instance_valid(ch):
		ch.queue_free()
		for i in 3:
			await get_tree().process_frame
	GameState._snapshots.clear()      # aynı bölüm ikinci kez açılınca eski başlangıca dönüyor, verilen bayraklar siliniyordu
	GameState.skip_title = true
	GameState.settings["timed_choices"] = false
	ch = (load("res://scenes/chapter%s.tscn" % bolum) as PackedScene).instantiate()
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	pl = null
	t = 0.0
	donuk_top = 0.0
	var son := Time.get_ticks_msec() + int(en * 1000.0)
	while Time.get_ticks_msec() < son and not is_instance_valid(ch.get("player")):
		await get_tree().process_frame
	pl = ch.get("player")


## Şu an çalan replik geçilsin mi: gec=false iken oyuncu gibi dinler. Donuk (girdisiz) süreyi toplar
var donuk_top := 0.0
var _dk := 0.0
var _dkh := false


func _process(d: float) -> void:
	if not is_instance_valid(pl):
		return
	t += d
	_gt += d
	if pl.frozen:
		donuk_top += d
		_dk += d
	elif _dk > 0.0:
		if _dk > 4.0:
			print("DO DONUKTU %.1f sn (bitis t=%.1f)" % [_dk, t])
		_dk = 0.0
	var hud: Node = pl.get_tree().get_first_node_in_group("hud") if pl.get_tree().has_group("hud") else ch.get("hud")
	if gec and _gt > 0.3 and hud and hud.get("line_open"):
		_gt = 0.0
		bas("advance", 0.06)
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


## Tuşla yürür (duvardan geçmez). Varınca true; takılırsa ya da süre dolarsa false
func git(h: Vector3, sure := 25.0, kos := true, yakin := 0.6) -> bool:
	var u := 0.0
	var tak := 0.0
	var son := pl.global_position
	while u < sure:
		var d := Vector2(h.x - pl.global_position.x, h.z - pl.global_position.z)
		if d.length() < yakin:
			break
		pl.face(Vector3(h.x, pl.global_position.y + 1.55, h.z))
		Input.action_press("move_forward")
		if kos:
			Input.action_press("sprint")
		await get_tree().process_frame
		var dt := get_process_delta_time()
		u += dt
		tak = tak + dt if pl.global_position.distance_to(son) < 0.3 * dt else 0.0
		son = pl.global_position
		if tak > 2.5:
			print("DO TAKILDI %s -> %s donuk=%s" % [pl.global_position, h, pl.frozen])
			break
	Input.action_release("move_forward")
	Input.action_release("sprint")
	return Vector2(h.x - pl.global_position.x, h.z - pl.global_position.z).length() < yakin + 0.2


## Yalnız olayla: Input.action_press aynı karede "just_pressed"i harcıyor, bölümün beklediği karede görünmüyordu
func bas(ad: String, s := 0.12) -> void:
	var e := InputEventAction.new()
	e.action = ad
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(s, false).timeout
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


## Oyuncu fareyi çevirir gibi döner (bir anda değil)
func don(p: Vector3, sn := 0.5) -> void:
	var u := 0.0
	var y0 := pl.rotation.y
	var x0 := pl.camera.rotation.x
	pl.face(p)
	var y1 := pl.rotation.y
	var x1 := pl.camera.rotation.x
	while u < sn:
		u += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, u / sn)
		pl.rotation.y = lerp_angle(y0, y1, k)
		pl.camera.rotation.x = lerpf(x0, x1, k)
		await get_tree().process_frame


## Dışarıdan bakan kamerayla tek kare (yer aramak için)
func dis(ad: String, c: Vector3, b: Vector3, fov := 50.0) -> void:
	var k := Camera3D.new()
	k.fov = fov
	get_tree().root.add_child(k)
	k.cull_mask = pl.camera.cull_mask
	k.attributes = pl.camera.attributes
	k.look_at_from_position(c, b, Vector3.UP)
	k.make_current()
	for i in 3:
		await get_tree().process_frame
	await kare(ad)
	pl.camera.make_current()
	k.queue_free()


func seri(ad: String, adet: int, ara: float) -> void:
	for i in adet:
		await kare("%s%d" % [ad, i])
		await bekle(ara)


## Bir açılışta birden çok senaryo: alt senaryoyu koşar (kendisi o.ac ile bölümünü açar)
func alt(yol: String) -> void:
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string(yol)
	if g.reload() != OK:
		print("DO SENARYO BOZUK ", yol)
		return
	print("DO ==== ", yol.get_file())
	await g.new().k(self, ch, pl)
	for a in ["interact", "move_forward", "move_left", "move_right", "sprint", "jump", "dive"]:
		Input.action_release(a)
	gec = true
