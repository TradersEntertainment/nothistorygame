extends Node
## Oyuncunun gözünden oynayıp sıralı kare alır (tuşlarla yürür, E'ye basar; ışınlanmaz). kapak.sh içinden:
##   --bekle=1 --kodbekle=640 --kod='load("res://tests/_cevre/duvar_oyna.gd").new().basla(ch, pl, "C:/…/senaryo.gd", "C:/…/kare")'
## Senaryo: "extends RefCounted\nfunc k(o, ch, pl): await …". Günlükte 2 sn'de bir "DO" satırı: süre, evre, yer, hedef.
var ch: Node
var pl: Player
var yer := ""
var n := 0
var gec := true          # açık repliği geçer
var gec_ara := 0.3       # iki geçiş arası (sn): 1,6 ile söz biraz akar, yürüyenler yetişir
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
	if c.get_parent() == get_tree().root:      # hud.spot işareti current_scene içinde arar: bölüm orada değilken işaretler boş kalıyordu
		get_tree().current_scene = c
	var g := GDScript.new()
	g.source_code = FileAccess.get_file_as_string(senaryo)
	if g.reload() != OK:
		print("DO SENARYO BOZUK")
		get_tree().quit()
		return
	await g.new().k(self, ch, pl)
	print("DO BITTI %.0f sn" % t)
	get_tree().quit()


func _process(d: float) -> void:
	if not is_instance_valid(pl) or not is_instance_valid(ch):
		return
	t += d
	_gt += d
	var hud: Node = ch.get("hud")
	if hud == null:
		return
	if gec and _gt > gec_ara and hud and hud.get("line_open"):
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


## Aynı açılışta sıradaki bölüm (kuyruk doluyken bir koşuda iki üç bölüm). sonuc: {9: "9.2"}; bayrak: {"ad": değer}; canta: ["tape"]
func yeni(bolum: String, sonuc := {}, bayrak := {}, canta: Array = []) -> void:
	_birak()
	var eski := ch
	pl = null
	ch = null
	eski.queue_free()
	Engine.time_scale = 1.0
	get_tree().paused = false
	for k in 5:
		await get_tree().process_frame
	GameState.flags.clear()
	GameState.chapter_outcomes.clear()
	GameState._snapshots.clear()      # aynı bölüm ikinci kez açılınca ilk açılışın durumuna dönüyordu
	GameState.flags["fez"] = true
	for k in sonuc:
		GameState.chapter_outcomes[int(k)] = str(sonuc[k])
	for k in bayrak:
		GameState.flags[k] = bayrak[k]
	for id: String in canta:
		if not id in GameState.bag:
			GameState.bag.append(id)
	print("DO BOLUM ", bolum)
	var c: Node = (load("res://scenes/chapter%s.tscn" % bolum) as PackedScene).instantiate()
	get_tree().root.add_child(c)
	get_tree().current_scene = c
	while c.get("player") == null or c.get("hud") == null:
		await get_tree().process_frame
	ch = c
	pl = c.get("player")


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
	var yana := 0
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
		if tak > 0.7 and yana < 4:      # önündekinin yanından dolaşır: bir sağdan bir soldan
			yana += 1
			tak = 0.0
			var tus := "move_right" if yana % 2 == 1 else "move_left"
			Input.action_press(tus)
			var y := 0.0
			while y < 0.5 + 0.35 * yana:
				await get_tree().process_frame
				y += get_process_delta_time()
			Input.action_release(tus)
		if tak > 2.5:
			print("DO TAKILDI %s -> %s donuk=%s" % [pl.global_position, h, pl.frozen])
			break
	Input.action_release("move_forward")
	Input.action_release("sprint")
	return Vector2(h.x - pl.global_position.x, h.z - pl.global_position.z).length() < yakin + 0.2


func bas(ad: String, s := 0.12) -> void:
	await get_tree().process_frame      # kare() ardından hemen basılınca "just_pressed" okuyan iş tuşu görmüyor
	# Yalnız olay: gerçek tuş gibi sonraki karenin başında işlenir. Input.action_press karenin ortasında basıyor, o kare sırası geçmiş
	# "just_pressed" bekleyicisi (UzakHedef.e_bekle) basışı hiç görmüyordu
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


## Açık seçim kutusunda i. seçeneği seçer (kutu açılana dek en çok `en` sn bekler)
func sec(i: int, en := 30.0) -> bool:
	var hud: Node = ch.get("hud")
	if not await kadar(func(): return hud._choice_box.visible, en):
		return false
	await bekle(0.5)
	if hud._choice_box.get_children().any(func(x: Node) -> bool: return x is Button and (x as Button).text == tr("UI_CH6_IGNORE")):      # araya giren telsiz çağrısı: cevaplanır, asıl seçim beklenir
		hud._choice_made.emit(0)
		await bekle(0.6)
		return await sec(i, en)
	print("DO SEC %d / %s" % [i, hud._choice_box.get_children().filter(func(x): return x is Button and not x.is_queued_for_deletion()).map(func(x): return x.text)])
	hud._choice_made.emit(i)
	await bekle(0.2)
	return true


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


## İlk kez oynayan biri gibi: altın işarete yürür, istem çıkınca E'ye basar ([E basılı] ise tutar), seçim kutusunda sıradakini
## (yoksa ilkini) seçer. bitti() olana ya da süre dolana dek. op: "sec" [sıra…], "ara" kare aralığı (sn), "ad", "yakin", "kos",
## "yasak" [istemde geçerse basma]. Döner: bitti mi
func oyna(bitti: Callable, sure := 90.0, op := {}) -> bool:
	var hud: Node = ch.get("hud")
	var sira: Array = (op.get("sec", []) as Array).duplicate()
	var ara := float(op.get("ara", 5.0))
	var yakin := float(op.get("yakin", 1.0))
	var u := 0.0
	var k := 0.0
	var ek := 0.0
	var tak := 0.0
	var yan := 0.0
	var yon := 1
	var deneme := 0
	var son := pl.global_position
	var iz := ""            # tıkanma: hedef, yer, söz, istem 30 sn hiç değişmediyse bırakılır (kuyruk ortak)
	var iz_t := 0.0
	var bitik := 0.0        # bölüm bitti ama beklenen an gelmedi (seçim başka sona götürdü): boşuna beklenmez
	var ayni := {}          # aynı kişiyle ikinci konuşmadan sonra istemi görmezden gelir, işarete yürür (hedef değişince yeniden konuşur)
	var hedef0 := ""
	while u < sure:
		if bitti.is_valid() and bitti.call():
			_birak()
			return true
		var dt := get_process_delta_time()
		var yeni := "%s|%s|%s|%s" % [hud._objective.text if hud.get("_objective") else "", Vector3i(pl.global_position), hud.prompt_text(), hud.simdiki.get("anahtar", hud.simdiki.get("t0", 0))]
		iz_t = 0.0 if yeni != iz or pl.frozen else iz_t + dt
		iz = yeni
		bitik = bitik + dt if str(ch.get("phase")) == "done" else 0.0
		if bitik > 10.0:
			_birak()
			print("DO BASKA_SON ", yeni)
			return false
		if iz_t > 30.0:
			_birak()
			await kare("tikandi")
			print("DO TIKANDI ", yeni)
			return false
		u += dt
		k -= dt
		ek -= dt
		if k <= 0.0:
			k = ara if iz_t < 6.0 else ara * 3.0
			await kare(str(op.get("ad", "o")))
		if hud._choice_box.visible and hud._choice_box.get_child_count() > 0:
			_birak()
			var i: int = sira.pop_front() if not sira.is_empty() else 0
			await sec(i, 1.0)
			continue
		if hud.get("_objective") and hud._objective.text != hedef0:
			hedef0 = hud._objective.text
			ayni.clear()
		var ist: String = hud.prompt_text()
		var olur: bool = ist != "" and (not pl.frozen or hud.konusurken_is) and (ist.contains("[E") or ist.begins_with("E"))
		for y: String in op.get("yasak", []):
			olur = olur and not ist.contains(y)
		olur = olur and int(ayni.get(ist, 0)) < 2
		if olur:
			_birak()
			if ist.contains("basılı"):
				Input.action_press("interact")
				await get_tree().create_timer(1.7, false).timeout
				Input.action_release("interact")
			elif ek <= 0.0:
				ek = 0.8
				if ist.contains("Konuş"):
					ayni[ist] = int(ayni.get(ist, 0)) + 1
				await bas("tespit" if ist.contains("Tespit") and InputMap.has_action("tespit") else "interact")
			await get_tree().process_frame
			continue
		var h: Variant = hud.marker.target_position() if hud.marker else null
		if op.get("once", "") == "secenek" and hud.marker:      # önce renkli yan işler (en yakını), sonra altın hedef
			var en := INF
			for c: Array in hud.marker.choice_positions():
				var uz: float = (c[0] as Vector3).distance_to(pl.global_position)
				if uz < en:
					en = uz
					h = c[0]
		if op.has("yol") and not pl.frozen:      # düz gidilmeyen yer: senaryo ara durak verir (null: işarete doğru)
			var ara_durak: Variant = (op["yol"] as Callable).call(pl.global_position)
			h = ara_durak if ara_durak != null else h
		if pl.frozen or h == null:
			_birak()
			tak = 0.0
			await get_tree().process_frame
			continue
		var d := Vector2(h.x - pl.global_position.x, h.z - pl.global_position.z)
		pl.face(Vector3(h.x, h.y if d.length() < 3.0 else pl.global_position.y + 1.5, h.z))
		if d.length() > (yakin if iz_t < 3.0 else 0.35):      # işarete varıp bir şey olmayınca biraz daha sokulur
			Input.action_press("move_forward")
			if op.get("kos", false):
				Input.action_press("sprint")
		else:
			_birak()
		tak = tak + dt if d.length() > yakin and pl.global_position.distance_to(son) < 0.4 * dt else 0.0
		son = pl.global_position
		if tak > 0.6:      # engele takıldı: iki deneme aynı yana gittikçe uzun kayar, sonra öbür yana (köşede gidip geliyordu)
			tak = 0.0
			deneme += 1
			if deneme % 2 == 1:
				yon = -yon
			yan = 0.8 + 0.45 * minf(deneme, 5.0)
		if yan > 0.0:
			yan -= dt
			Input.action_release("move_left" if yon > 0 else "move_right")
			Input.action_press("move_right" if yon > 0 else "move_left")
			if deneme > 2:      # derin köşe: ileri bırakılır, önce yana çıkılır
				Input.action_release("move_forward")
		else:
			Input.action_release("move_right")
			Input.action_release("move_left")
		await get_tree().process_frame
	_birak()
	print("DO OYNA SURE DOLDU ", sure)
	return false


func _birak() -> void:
	for a: String in ["move_forward", "sprint", "move_left", "move_right", "interact"]:
		Input.action_release(a)


## Konuşmayı geçen tuş olayla basılır: _process içinde action_press, bekleyen arayüze o karede "yeni basıldı" görünmüyordu
func _gec_tusu(basili: bool) -> void:
	var e := InputEventAction.new()
	e.action = "advance"
	e.pressed = basili
	Input.parse_input_event(e)
