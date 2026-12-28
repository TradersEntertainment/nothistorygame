extends Node
## Deniz ve kıyı bölümleri: istenen ana kadar bölümün kendi botu oynar, sonra bot kapanır (gerçek oyun), an kurulur ve oyuncunun
## ekranı kaydedilir. Yazıya ve sonuca da bakar (P7D satırları).
##   … res://tests/_cevre/p7_dene.tscn -- --is=33o_dusus --out=C:/oyun/kare/gece28/P7
## İşler: 33o_dusus 33o_kurek 17o_haber 17o_sessiz 17_top 18_bekle 29o_kanca 19o_foto 38o_ibre

const ILK := {"33o_dusus": "33o", "33o_kurek": "33o", "33o_tayfa": "33o", "17o_haber": "17o", "17o_sessiz": "17o", "17_top": "17", "18_bekle": "18", "29o_kanca": "29o", "29o_tayfa": "29o", "38o_foto": "38o",
	"19o_foto": "19o", "38o_ibre": "38o", "33o_batan": "33o", "29o_sultan": "29o"}
var surucu := false
var ad := ""
var out := "C:/oyun/kare/gece28/P7"
var ch: Node
var pl: Player
var hud: Hud


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if surucu:
		return
	var r: Node = load("res://tests/_cevre/p7_dene.gd").new()
	r.surucu = true
	r.name = "P7"
	get_tree().root.add_child.call_deferred(r)
	r.kos.call_deferred()


func yaz(s: String) -> void:
	print("P7D %s %.1f %s" % [ad, Time.get_ticks_msec() / 1000.0, s])


func bekle(sn: float) -> void:
	await get_tree().create_timer(sn, false).timeout


func olunca(k: Callable, en_cok := 200.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not k.call():
		await get_tree().process_frame
		if (Time.get_ticks_msec() - t0) / 1000.0 > en_cok:
			yaz("OLMADI (%d sn) evre=%s hedef=%s" % [en_cok, ch.get("phase"), hud._objective.text])
			return false
	return true


func kare(n: String) -> void:
	yaz("KARE %s evre=%s yer=%s can=%.0f hedef=\"%s\" istem=\"%s\" qte=\"%s\"" % [n, ch.get("phase"), pl.global_position.snappedf(0.01), pl.hp, hud._objective.text,
		hud._prompt.text, hud._qte.text if "text" in hud._qte else "?"])
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	if im != null:
		im.save_jpg("%s/%s.jpg" % [out, n], 0.88)


func tus(k: Key, sn := 0.1) -> void:
	for b in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = b
		Input.parse_input_event(e)
		if b:
			await bekle(sn)


func bot(on: bool) -> void:
	GameState.autotest = on
	if not on:
		Engine.time_scale = 1.0
		for a in ["move_forward", "move_back", "move_left", "move_right", "sprint", "interact", "jump", "dive"]:
			Input.action_release(a)
	yaz("bot %s evre=%s" % [on, ch.get("phase")])


func kos() -> void:
	if DisplayServer.get_name() != "headless":      # odak almaz: başka pencereye geçilince oyun duraklayıp deneme takılıyordu
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--is": ad = v
			"--out": out = v
	DirAccess.make_dir_recursive_absolute(out)
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	var b: String = ILK[ad]
	GameState.autotest = true
	GameState.ensure_defaults_for(maxi(1, b.to_int()))
	GameState.skip_title = true
	GameState.change_scene("res://scenes/chapter%s.tscn" % b, false)
	while true:
		await get_tree().process_frame
		var sc := get_tree().current_scene
		if sc != null and sc.scene_file_path.ends_with("chapter%s.tscn" % b) and sc.get("hud") is Hud and sc.get("player") is Player:
			ch = sc
			break
	hud = ch.get("hud")
	pl = ch.get("player")
	yaz("acildi")
	await call("_" + ad)
	yaz("BITTI")
	get_tree().quit()


# ---------------------------------------------------------------- 33o

func _33o_dusus() -> void:
	await olunca(func(): return ch.phase == "scaffold")
	bot(false)
	await bekle(1.0)
	pl.global_position = Vector3(-4.0, Bogaz.DECK2_Y + 0.05, -20.6)
	await olunca(func(): return ch._yardimci.look_target == pl, 220.0)
	await bekle(2.0)
	pl.face(Vector3(-3.0, Bogaz.DECK2_Y + 0.8, -22.0))
	await bekle(0.3)
	await kare("33o_1_kat2_once")
	# Yürüme yolunda, 1 numaralı kalasın üstünde bekler (altında işçi var)
	pl.global_position = Vector3(-7.0, Bogaz.WALK_Y + 0.1, Bogaz.WALK_Z)
	pl.face(Vector3(-2.0, Bogaz.WALK_Y - 2.0, Bogaz.WALK_Z))
	await bekle(1.0)
	await kare("33o_2_catirdi")
	await olunca(func(): return pl.global_position.y < Bogaz.WALK_Y - 0.6, 20.0)
	for k in 14:
		await kare("33o_3_dusus_%02d" % k)
		await bekle(0.25)
	yaz("yerde=%s y=%.2f (2. kat %.2f) goz=%.2f donuk=%s dusus=%s" % [pl.is_on_floor(), pl.global_position.y, Bogaz.DECK2_Y, pl.eye_height, pl.frozen, ch.scaffold_falls])
	pl.face(Vector3(-6.4, Bogaz.DECK2_Y + 0.6, -21.6))
	await bekle(0.4)
	await kare("33o_4_kalas_yerde")
	await bekle(2.0)
	# Yedek merdivene tutunur: kalas yenilenir, işçi yerine döner
	pl.global_position = Vector3(-9.0, Bogaz.DECK2_Y + 0.05, -19.7)
	pl.face(Vector3(-9.0, Bogaz.DECK2_Y + 2.0, -21.5))
	Input.action_press("move_forward")
	await bekle(3.5)
	Input.action_release("move_forward")
	yaz("merdivende=%s kalas_yeni=%s" % [pl.ladder != null, not ch._plank_gone[1]])
	await kare("33o_5_merdiven")
	pl.ladder = null
	pl.global_position = Vector3(-2.2, Bogaz.TOP_Y + 0.1, -23.2)
	await olunca(func(): return ch.phase == "crane", 20.0)
	for k in 8:
		await kare("33o_6_vince_%d" % k)
		await bekle(0.35)


func _33o_kurek() -> void:
	var y := tr("UI_OBJ33O_ROW")
	await olunca(func(): return hud._objective.text.begins_with(y.left(12)), 260.0)
	bot(false)
	await kare("33o_k0_kurek")
	await olunca(func(): return float(ch._kurek.ayar["kendi_sn"]) < 2.0, 150.0)
	await kare("33o_k1_bos_barut")
	pl.face(ch.level.small_gun.global_position + Vector3(0, 1.5, 0))
	for k in 3:
		await bekle(0.3)
		await kare("33o_k2_kiyi_%d" % k)
	pl.face(ch.genoa.global_position + Vector3(0, 5, 0))
	await bekle(1.5)
	await kare("33o_k3_gemi")
	bot(true)
	await olunca(func(): return ch.phase == "hold", 200.0)
	bot(false)
	await bekle(2.0)
	var t: Array = (ch.genoa.get_meta("crew") as Array).filter(func(c): return c is Person)
	for q: Array in [[0, "sohbet"], [3, "roda"], [5, "kangal"], [2, "gozcu"]]:
		pl.face(t[q[0]].global_position + Vector3(0, 1.0, 0))
		await bekle(0.5)
		await kare("33o_k4_%s" % q[1])
	bot(true)
	await olunca(func(): return ch.cam != null and ch.cam.is_inside_tree(), 260.0)
	bot(false)
	ch.cam.sure = 20.0
	await bekle(2.5)
	await kare("33o_k5_batan_foto")


## Durdurulan gemide herkesin işi: güverteye konup bakılır
func _33o_tayfa() -> void:
	if not await olunca(func(): return ch.phase == "toll" and is_instance_valid(ch.genoa), 260.0):
		return
	bot(false)
	await bekle(1.0)
	pl.frozen = false
	pl.global_position = ch.genoa.to_global(Vector3(-0.4, SeaBattle.CARRACK_DECK + 0.05, 0.2))
	var t: Array = (ch.genoa.get_meta("crew") as Array).filter(func(c): return c is Person)
	await bekle(1.0)
	for q: Array in [[3, "roda"], [5, "kangal"], [2, "gozcu"], [0, "sohbet"]]:
		var p: Person = t[q[0]]
		var uz := (p.global_position - pl.global_position) * Vector3(1, 0, 1)
		if uz.length() > 2.6:
			pl.global_position = p.global_position - uz.normalized() * 2.4 + Vector3(0, 0.05, 0)
			pl.global_position.y = ch.genoa.to_global(Vector3(0, SeaBattle.CARRACK_DECK + 0.05, 0)).y
		pl.face(p.global_position + Vector3(0, 0.8, 0))
		await bekle(0.7)
		await kare("33o_t_%s" % q[1])
		yaz("is=%s kilit=%d diz=%.2f/%.2f" % [p.rig.activity, p.rig.lock, p.rig.knee_l.rotation.x, p.rig.knee_r.rotation.x])
	ch._bos_barut()
	pl.face(t[3].global_position + Vector3(0, 0.8, 0))
	await bekle(0.5)
	await kare("33o_t_irkilme")


# ---------------------------------------------------------------- 17o

func _kundakci(haber: bool) -> void:
	var e := "17o_%s" % ("haber" if haber else "sessiz")
	await olunca(func(): return ch.gun_crew != null and is_instance_valid(ch.gun_crew) and ch.gun_crew.state == "fly", 200.0)
	bot(false)
	if not await olunca(func(): return ch._coco_sunk, 30.0):
		return
	if haber:
		await olunca(func(): return ch._gozcude, 40.0)
		await bekle(0.8)
		pl.face(ch._kayik.global_position + Vector3(0, 0.8, 0))
		await bekle(0.4)
		await kare(e + "_1_istem")
		await tus(KEY_E)
		await bekle(0.3)
		await kare(e + "_2_haber")
		yaz("haber=%s kayik_uzak=%.0f" % [ch._haber, ch._kayik.global_position.distance_to(pl.global_position)])
	var fp: Vector3 = ch.FIRE_GALLEY + Vector3(-1.0, ch.YANGIN_Y, 0)
	var k := 0
	while ch.phase != "fire" and k < 60 and not is_instance_valid(ch._fire_light):
		if k % 5 == 3:
			pl.face(fp)
			await bekle(0.15)
			await kare("%s_3_once_%02d" % [e, k])
			yaz("su=%.1f" % ch._pours)
		await bekle(0.8)
		k += 1
	pl.face(fp)
	yaz("DUSTU su=%.1f alev=%d isik=%.1f" % [ch._pours, ch.fire_nodes.size(), ch._fire_light.light_energy if is_instance_valid(ch._fire_light) else -1.0])
	for i in 4:
		await kare("%s_4_ates_%d" % [e, i])
		await bekle([0.4, 1.2, 3.0, 1.0][i])
		pl.face(fp)
	yaz("sonra su=%.1f alev=%d" % [ch._pours, ch.fire_nodes.size()])


func _17o_haber() -> void:
	await _kundakci(true)


func _17o_sessiz() -> void:
	await _kundakci(false)


# ---------------------------------------------------------------- 17

func _17_top() -> void:
	if not await olunca(func(): return ch.phase == "guns", 330.0):
		return
	bot(false)
	ch._gun_t = 2.9
	ch._egil()
	for k in 10:
		await bekle(0.45)
		await kare("17_top_%02d" % k)
		yaz("hiz=%.2f sayac=%.2f olcer=%s" % [ch._speed, ch._gun_t, ch.meter.enabled])


# ---------------------------------------------------------------- 18

func _18_bekle() -> void:
	# Beş bölüm bölümün kendi kare kurulumundaki gibi (_run_shots) kurulur; adım adı değişince botun döngüsü bekler
	if not await olunca(func(): return ch.phase == "build", 420.0):
		return
	GameState.shots_dir = "yok"
	for i in ch.SECTIONS - 1:
		ch.step = "barrels"
		ch._do_barrels()
		ch.lashes = 2
		(ch.sections[ch.built].get_node("Rope") as Node3D).visible = true
		ch._do_planks()
	GameState.shots_dir = ""
	ch.step = "dur"
	bot(false)
	await olunca(func(): return not hud.chain_busy(), 40.0)
	await bekle(1.0)
	yaz("kurulu=%d" % ch.built)
	(ch.sections[ch.built].get_node("Barrels") as Node3D).visible = true
	ch.lashes = 0
	ch._menzilde = true
	ch._dalga_gelecek = false
	ch.step = "lash"
	ch._update_objective()
	ch._son_atislar()
	pl.frozen = false
	pl.global_position = Vector3(0.6, ch.DECK_Y + 0.05, ch._bas_z(ch.built) - 1.6)
	pl.face(Vector3(0.0, 0.6, ch._bas_z(ch.built) + 2.0))
	await bekle(1.0)
	await kare("18_1_once")
	var oldu: bool = await olunca(func(): return ch.step == "cek", 60.0)
	yaz("surukleme=%s misses=%s" % [oldu, ch.misses])
	for k in 4:
		pl.face(Vector3(0.0, 0.6, ch._bas_z(ch.built) + 2.0))
		await kare("18_2_surukleme_%d" % k)
		await bekle(0.6)
	# Oyuncu gibi: halata bakar, E'yi basılı tutar
	pl.global_position = Vector3(0.0, ch.DECK_Y + 0.05, ch._bas_z(ch.built) - 0.7)
	pl.face(ch._lash_point.global_position)
	await bekle(0.5)
	yaz("odak=%s donuk=%s" % [pl.focus_id, pl.frozen])
	Input.action_press("interact")
	await bekle(1.5)
	await kare("18_3_cekerken")
	await olunca(func(): return ch.step != "cek", 25.0)
	Input.action_release("interact")
	yaz("cekildi adim=%s misses=%s" % [ch.step, ch.misses])
	await bekle(0.5)
	await kare("18_3_sonra")
	# Karşı surdakiler (yakınlaştırmadan, oyuncunun gözü)
	pl.face(ch.SUR_TOPU)
	await bekle(2.0)
	await kare("18_4_sur")


# ---------------------------------------------------------------- 29o

func _29o_kanca() -> void:
	if not await olunca(func(): return ch.phase == "alongside", 420.0):
		return
	bot(false)
	for g: Node3D in ch.ships:
		var k := 0
		for c: Node in g.get_meta("crew", []):
			if c is Person and not ch._borda.has(c):
				ch._gemici_isi(c, k % 3)
				k += 1
	await olunca(func(): return ch.phase == "hooks", 60.0)
	await bekle(1.0)
	for z: float in [-4.4, 0.6, 4.2]:
		pl.face(ch.carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.CARRACK_DECK + 0.9, z)))
		await bekle(0.25)
		await tus(KEY_E)
		await bekle(1.3)
		await kare("29o_1_kanca_%d" % int(z + 5.0))
	yaz("kanca=%d takili=%d" % [ch.hooks_caught, ch._takili().size()])
	for k in 12:
		var a: Person = ch._azap[0] if k % 2 == 0 else ch._azap[1]
		pl.face(a.global_position + Vector3(0, 1.0, 0))
		await bekle(0.15)
		await kare("29o_2_azap_%02d" % k)
		yaz("azap0=%s azap1=%s mesgul=%s" % [ch._azap[0].position.snappedf(0.01), ch._azap[1].position.snappedf(0.01), ch._azap_mesgul])
		await bekle(0.55)
		if k in [4, 8]:
			pl.face(ch.carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.CARRACK_DECK + 0.9, -2.0 + k)))
			await bekle(0.2)
			await tus(KEY_E)
	for k in ch.ships.size():
		pl.face(ch.ships[k].global_position + Vector3(0, 6.0, 0))
		await bekle(0.5)
		await kare("29o_3_gemi_%d" % k)
	bot(true)
	if not await olunca(func(): return ch.phase == "fell", 120.0):
		return
	bot(false)
	await bekle(1.5)
	await kare("29o_4_dustu")
	for z: float in [-1.0, 2.0]:
		pl.face(ch.carrack.to_global(Vector3(-SeaBattle.RAIL_X, SeaBattle.CARRACK_DECK + 0.9, z)))
		await bekle(0.3)
		await tus(KEY_E)
		await bekle(1.4)
	for k in 6:
		await kare("29o_5_sonra_%d" % k)
		yaz("azap0=%s azap1=%s mesgul=%s" % [ch._azap[0].position.snappedf(0.01), ch._azap[1].position.snappedf(0.01), ch._azap_mesgul])
		await bekle(0.8)


## Kürekle yaklaşırken öbür gemilerin küpeştesindekiler
func _29o_tayfa() -> void:
	if not await olunca(func(): return ch.phase == "row", 120.0):
		return
	bot(false)
	for g: Node3D in ch.ships:
		var k := 0
		for c: Node in g.get_meta("crew", []):
			if c is Person and not ch._borda.has(c):
				ch._gemici_isi(c, k % 3)
				k += 1
	for s: float in [0.0, 14.0, 26.0]:
		var kala: float = ch._total - ch._d
		await olunca(func(): return ch._total - ch._d < kala - s or ch.phase != "row", 60.0)
		for g in ch.ships.size():
			var en: Person = null
			for c: Node in ch.ships[g].get_meta("crew", []):
				if c is Person and not ch._borda.has(c):
					en = c
			if en == null:
				continue
			pl.face(en.global_position + Vector3(0, 1.2, 0))
			await bekle(0.3)
			await kare("29o_t%d_gemi%d" % [int(s), g])
			yaz("uzaklik=%.0f is=%s" % [en.global_position.distance_to(pl.global_position), en.rig.activity])


# ---------------------------------------------------------------- 19o, 38o

func _19o_foto() -> void:
	# Makine evre değişince iki fizik adımı sonra açılır: bot tam o arada bırakılır (kendisi tek karede çekiyor)
	var son := Time.get_ticks_msec() + 300000
	while ch.phase != "leave":      # hızlı koşuda iki fizik adımı tek kareye sığıyor: adım adım bakılır
		await get_tree().physics_frame
		if Time.get_ticks_msec() > son:
			yaz("OLMADI leave evre=%s" % ch.phase)
			return
	bot(false)
	await olunca(func(): return ch.cam != null and is_instance_valid(ch.cam) and ch.cam.sure > 0.0, 30.0)
	await bekle(3.0)
	pl.face(ch.ship.global_position + Vector3(0, 4.0, 0))
	await bekle(0.6)
	await kare("19o_foto")
	var hal: Person = ch.brig_crew[4]
	yaz("sure=%.0f doldu=%s halatci=%s diz=%.2f uzak=%.0f" % [ch.cam.sure, ch.cam.doldu, hal.rig.activity, hal.rig.knee_l.rotation.x,
		hal.global_position.distance_to(pl.global_position)])
	await olunca(func(): return ch.cam.doldu or ch.cam.done, 40.0)
	await bekle(0.5)
	await kare("19o_foto_doldu")


func _38o_foto() -> void:
	if not await olunca(func(): return ch.phase == "chase" and ch.cam != null and is_instance_valid(ch.cam) and ch.cam.is_inside_tree(), 480.0):
		return
	bot(false)
	await olunca(func(): return ch.cam.sure > 0.0, 60.0)
	pl.face(ch.cam.target.global_position)
	await bekle(1.5)
	await kare("38o_kovala_foto")


## Bot, makine açılmadan bırakılır: süre yalnız oyuncuda işliyor (bot fotoğrafı tek karede çekiyor)
func _makine(an: Callable, n: String, sonra: float) -> void:
	var son := Time.get_ticks_msec() + 400000
	while not an.call():
		await get_tree().physics_frame
		if Time.get_ticks_msec() > son:
			yaz("OLMADI an evre=%s" % ch.phase)
			return
	bot(false)
	if not await olunca(func(): return ch.cam != null and is_instance_valid(ch.cam) and ch.cam.sure > 0.0 and ch.cam.active, 60.0):
		return
	await bekle(sonra)
	pl.face(ch.cam.target.global_position)
	await bekle(1.0)
	await kare(n)


func _33o_batan() -> void:
	await _makine(func(): return ch.phase == "big" and ch.crew.state == "fly", "33o_batan_foto", 2.0)


func _29o_sultan() -> void:
	await _makine(func(): return ch.phase == "sultan", "29o_sultan_foto", 2.0)


func _38o_ibre() -> void:
	if not await olunca(func(): return ch.balance != null and ch.balance.visible, 300.0):
		return
	bot(false)
	for k in 7:
		await kare("38o_ibre_%d" % k)
		yaz("bal=%.2f kayma=%d" % [ch._bal, ch.ladder_slips])
		await bekle(1.0)
	# Oyuncu tutar: A/D ile ortaya getirir
	var t := 0.0
	while t < 8.0:
		var yon := -signf(ch._bal) if absf(ch._bal) > 0.12 else 0.0
		for q: Array in [["move_left", yon < 0.0], ["move_right", yon > 0.0]]:
			if q[1]:
				Input.action_press(q[0])
			else:
				Input.action_release(q[0])
		await bekle(0.2)
		t += 0.2
	yaz("tutunca bal=%.2f kayma=%d" % [ch._bal, ch.ladder_slips])
	await kare("38o_ibre_tutunca")
	bot(true)
	if not await olunca(func(): return ch.phase == "chase" and ch.cam != null and is_instance_valid(ch.cam) and ch.cam.is_inside_tree(), 330.0):
		return
	bot(false)
	await olunca(func(): return ch.cam.sure > 0.0, 60.0)
	pl.face(ch.cam.target.global_position)
	await bekle(1.5)
	await kare("38o_kovala_foto")
