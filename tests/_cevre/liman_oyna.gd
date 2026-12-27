extends Node
## Oyuncunun gözünden oynayıp sıralı kare alır (tuşlarla yürür, E'ye basar; ışınlanmaz). kapak.sh içinden:
##   --bekle=1 --kodbekle=640 --kod='load("res://tests/_cevre/liman_oyna.gd").new().basla(ch, pl, "C:/…/senaryo.gd", "C:/…/kare")'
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


## sonraki: aynı açılışta ardından oynanacaklar, [[bölüm, senaryo, klasör], …] (kuyruk doluyken; toplamı 700 sn'yi aşmasın)
func basla(c: Node, p: Node, senaryo: String, klasor: String, sonraki := []) -> void:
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
	for s: Array in sonraki:
		await _sonraki(s)
	get_tree().quit()


func _sonraki(s: Array) -> void:
	Engine.time_scale = 1.0
	GameState.autotest = false
	for a: String in InputMap.get_actions():
		Input.action_release(a)
	film = 0.0
	gec = true
	pl = null
	ch.queue_free()
	get_tree().paused = false
	for k in 6:
		await get_tree().process_frame
	ch = (load("res://scenes/chapter%s.tscn" % s[0]) as PackedScene).instantiate()
	get_tree().root.add_child(ch)
	for k in 1200:
		if is_instance_valid(ch.get("player")):
			break
		await get_tree().create_timer(0.25).timeout
	pl = ch.get("player")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	yer = s[2]
	n = 0
	t = 0.0
	DirAccess.make_dir_recursive_absolute(yer)
	print("DO TUR %s" % yer.get_file())
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string(s[1])
	if g.reload() != OK:
		print("DO SENARYO BOZUK")
		return
	await g.new().k(self, ch, pl)
	print("DO BITTI %.0f sn" % t)


func _process(d: float) -> void:
	if not is_instance_valid(pl):
		return
	t += d
	_gt += d
	_film(d)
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


func bas(ad: String, s := 0.12) -> void:
	# yalnız olay: action_press aynı karede "yeni basıldı"yı yakıp bölümün process_frame döngüsünden gizliyordu
	# Vizör açıkken E'nin karşılığı "tespit" eylemidir (gerçek tuş ikisini de basar, tek eylem olayı basmaz)
	var hud: Node = ch.get("hud") if is_instance_valid(ch) else null
	if ad == "interact" and hud and hud.get("tus") and bool(hud.get("tus").get("kamera")):
		ad = "tespit"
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
	if DisplayServer.get_name() == "headless":
		n += 1
		print("DO KARE %02d_%s t=%.1f" % [n, ad, t])
		await get_tree().process_frame
		return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(960, 540, Image.INTERPOLATE_BILINEAR)
	n += 1
	im.save_jpg(yer.path_join("%02d_%s.jpg" % [n, ad]), 0.88)
	print("DO KARE %02d_%s t=%.1f" % [n, ad, t])


## Arka planda her `ara` sn'de bir kare (0: durdur). Senaryo oynarken film gibi.
var film := 0.0
var film_ad := "f"
var _ft := 0.0
var _cek := false


func _film(d: float) -> void:
	if film <= 0.0 or _cek:
		return
	_ft += d
	if _ft < film:
		return
	_ft = 0.0
	_cek = true
	await kare("%s_%03d" % [film_ad, int(t)])
	_cek = false


func seri(ad: String, adet: int, ara: float) -> void:
	for i in adet:
		await kare("%s%d" % [ad, i])
		await bekle(ara)


## Denetim karesi: kişiye 2,2 m yandan ve biraz yukarıdan ayrı kamerayla bakar (oturan, çömelen, kürek çekenin ayağı ve dizi)
func yakin(kisi: Node3D, ad: String, uzak := 2.2) -> void:
	if not is_instance_valid(kisi):
		return
	var c := Camera3D.new()
	c.fov = 55.0
	c.near = 0.03
	ch.add_child(c)
	var eski := pl.get_viewport().get_camera_3d()
	for k in 2:
		var yan := kisi.global_basis.x.normalized() * (1.0 if k == 0 else -1.0) + kisi.global_basis.z.normalized() * 0.7
		c.global_position = kisi.global_position + yan.normalized() * uzak + Vector3(0, 1.35, 0)
		c.look_at(kisi.global_position + Vector3(0, 0.45, 0))
		c.current = true
		await bekle(0.12)
		await kare("yakin_%s%d" % [ad, k])
	if is_instance_valid(eski):
		eski.current = true
	c.queue_free()


## Konuşmayı geçen tuş olayla basılır: _process içinde action_press, bekleyen arayüze o karede "yeni basıldı" görünmüyordu
func _gec_tusu(basili: bool) -> void:
	var e := InputEventAction.new()
	e.action = "advance"
	e.pressed = basili
	Input.parse_input_event(e)
