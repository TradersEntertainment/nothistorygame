extends Node
## P6 kareleri: tek pencereli açılışta birkaç bölümün değişen anları, oyuncunun gözünden ve ekran yazılarıyla.
##   res://tests/_cevre/p6_kare.tscn --cikti=C:/oyun/kare/gece28/P6 [--yalniz=10,9]
## Her sahne kendi bölümünü açar, oyuncuyu işin başına koyar (yalnız başlangıçta), gerisini bölümün kendi akışı oynar.

var cikti := "C:/oyun/kare/gece28/P6"
var yalniz: PackedStringArray = []
var ch: Node
var pl: Player
var _ad := ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cikti="):
			cikti = a.get_slice("=", 1)
		elif a.begins_with("--yalniz="):
			yalniz = a.get_slice("=", 1).split(",")
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_NO_FOCUS, true)
	await get_tree().process_frame      # kök düğüm _ready sırasında meşgul: ilk bölüm eklenemiyordu
	var isler := {"10": _on_tepsi, "11": _on_bir, "16": _on_alti, "12": _on_iki, "9": _dokuz, "8y": _sekiz_y, "10a": _on_a, "10z": _on_z}
	for k: String in isler:
		if not yalniz.is_empty() and not k in yalniz:
			continue
		_ad = k
		var bitti := [false]
		var t0 := Time.get_ticks_msec()
		var kos := func() -> void:
			await (isler[k] as Callable).call()
			bitti[0] = true
		kos.call()
		var sn := 0.0      # kurulum donmaları sayılmaz (kare başına en çok 0,5 sn)
		var son := t0
		while not bitti[0] and sn < 200.0:
			await get_tree().process_frame
			sn += minf((Time.get_ticks_msec() - son) / 1000.0, 0.5)
			son = Time.get_ticks_msec()
		print("KARE %s %s %d sn" % [k, "bitti" if bitti[0] else "YARIM KALDI", (Time.get_ticks_msec() - t0) / 1000])
		if is_instance_valid(ch):
			ch.queue_free()
		Engine.time_scale = 1.0
		get_tree().paused = false
		await get_tree().create_timer(1.0).timeout
	get_tree().quit()


func _ac(bolum: String, hazirla := Callable()) -> void:
	GameState.reset_run()
	GameState.autotest = false
	GameState.ensure_defaults_for(bolum.to_int())
	if hazirla.is_valid():
		hazirla.call()
	ch = (load("res://scenes/chapter%s.tscn" % bolum) as PackedScene).instantiate()
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	while not is_instance_valid(ch.get("player")):
		await get_tree().process_frame
	pl = ch.player


func _bekle(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.resize(1280, 720, Image.INTERPOLATE_BILINEAR)
	im.save_jpg(cikti.path_join("%s_%s.jpg" % [_ad, ad]), 0.88)
	print("KARE %s_%s yer=%s hedef=%s istem=%s" % [_ad, ad, pl.global_position.snappedf(0.1), str(ch.hud._hedef_ham).left(70), ch.hud.prompt_text()])


func _bas(tus: Key) -> void:
	for b in [true, false]:
		var e := InputEventKey.new()
		e.keycode = tus
		e.physical_keycode = tus
		e.pressed = b
		Input.parse_input_event(e)
		await _bekle(0.12)


# ---------------------------------------------------------------- 10: tepsi yolu, eşikte arama

func _on_tepsi() -> void:
	await _ac("10")
	while str(ch.phase) != "free" or pl.frozen:
		await get_tree().process_frame
	ch._busy = true
	while ch.hud.chain_busy() or ch._aga_mesgul or ch._ikiz_yolda:
		await get_tree().process_frame
	ch._tries = 3
	var kos := func() -> void:
		await ch._fail()
		ch._busy = false
	kos.call()
	while not is_instance_valid(ch._tepsi) or not ch.hud.chain_busy():      # Kadri yanaşıp söze başlar
		await get_tree().process_frame
	await _bekle(2.0)
	await _cek("0_kadri")
	Stage.walk_player(pl, pl.global_position + Vector3(0, 0, 9.0), 0.0, Vector3.INF, 4.0)      # söz bitmeden yola çıkan oyuncu
	await _bekle(3.0)
	await _cek("0_erken")
	pl.global_position = ch._tepsi.global_position * Vector3(1, 0, 1) + Vector3(1.0, CampDay.height(-7.8, -6.5) + 0.05, 0.4)
	pl.face(ch._tepsi.global_position)
	await _bekle(0.6)
	await _cek("a_ficida")
	ch._tepsi_al()
	await _bekle(1.4)
	await _cek("b_elde")
	var k: Person = ch.day.kadri
	var g: float = ch.GATE_Z
	pl.global_position = ch._at(Vector3(0.2, 0, g + 10.5)) + Vector3(0, 0.1, 0)
	pl.face(ch._at(Vector3(0, 0, g)) + Vector3(0, 1.4, 0))
	var ky: Vector3 = ch._at(Vector3(1.5, 0, g + 6.0))
	k.discount_move(ky - k.position)
	k.position = ky
	await _bekle(0.4)
	await _cek("c_yaklasma")
	await Stage.walk_player(pl, ch._at(Vector3(0, 0, g + 2.1)), 0.0, Vector3.INF, 9.0)
	pl.frozen = false
	for i in 26:
		await _cek("d_kapi_%02d" % i)
		await _bekle(1.0)
		if str(ch.hud._hedef_ham).begins_with(tr("UI_OBJ10O_ICERI")) and not pl.frozen:
			break
	await _cek("e_iceri")
	Stage.walk_player(pl, ch._at(Vector3(0, 0, g - 2.6)), 0.0, Vector3.INF, 6.0)
	await _bekle(1.6)
	await _cek("f_gecis")


# ---------------------------------------------------------------- 10a: yanlış raf, yerdeki dosya, doğru raf işareti

func _on_a() -> void:
	await _ac("10a")
	while str(ch.phase) != "free":
		if ch.hud.prompt_text() != "":
			await _bas(KEY_E)
		await get_tree().process_frame
		if str(ch.phase) == "free" or Time.get_ticks_msec() % 5000 < 20:
			pl.frozen = false
	pl.frozen = false
	ch._take()
	await _bekle(1.0)
	var renk: String = ch.DOCS[ch._el[0]]
	var yanlis := "green" if renk != "green" else "red"
	var raf: Vector3 = ch.archive.to_global(ch.SHELVES[yanlis])
	pl.global_position = raf + Vector3(-1.2, 0.05, 2.2)
	pl.face(raf + Vector3(0, 1.7, 0))
	await _bekle(0.6)
	await _cek("a_rafta")
	for i in 3:
		ch._place(yanlis)
		await _bekle(1.6)
		if i == 0:
			pl.face(ch.archive.to_global(ch._yerde[0]["yer"]))
			await _bekle(0.4)
			await _cek("b_yerde")
		while not ch._yerde.is_empty():
			ch._yerden(int(ch._yerde[0]["no"]))
			await _bekle(0.4)
	pl.global_position = ch.archive.to_global(Vector3(0, 0.05, -2.0))
	pl.face(ch.archive.to_global(ch.SHELVES[renk] + Vector3(0, 1.8, 0)))
	await _bekle(0.8)
	await _cek("c_dogru_raf")


# ---------------------------------------------------------------- 9: Paşa'nın teklifi yürürken

func _dokuz() -> void:
	await _ac("9", func() -> void: GameState.chapter_outcomes[6] = "6a.4")
	while str(ch.phase) != "free" or pl.frozen:
		await get_tree().process_frame
	var p: Node3D = ch._npc_node("pasha")
	pl.global_position = p.global_position + p.global_basis.z * 2.2 + Vector3(0, 0.1, 0)
	pl.face(p.global_position + Vector3(0, 1.45, 0))
	await _bekle(0.5)
	await _cek("a_once")
	ch._talk("pasha")
	for i in 7:
		await _bekle(3.2)
		if not pl.frozen:      # oyuncu çevresinde gezer
			var a := deg_to_rad([0.0, 25.0, 50.0, 70.0, 40.0, 10.0, -20.0][i])
			pl.global_position = p.global_position + p.global_basis.z.rotated(Vector3.UP, a) * 2.8 + Vector3(0, 0.1, 0)
			pl.face(p.global_position + Vector3(0, 1.45, 0))
			await _bekle(0.3)
		await _cek("b_%d" % i)


# ---------------------------------------------------------------- 8y: dış kapıda serbest dinleme, köprü

func _sekiz_y() -> void:
	await _ac("8y", func() -> void: GameState.chapter_outcomes[6] = "6b.1")
	while str(ch.phase) != "peri" or pl.frozen:
		await get_tree().process_frame
	pl.global_position = Vector3(0.0, ch._gy(0.0, ch.GATE_TRIGGER_Z + 0.4) + 0.1, ch.GATE_TRIGGER_Z + 0.4)
	pl.face(ch._yer(0.0, ch.GATE_Z))
	for i in 14:
		await _bekle(2.6)
		await _cek("a_kapi_%02d" % i)
		if str(ch.phase) == "out":
			break
	Stage.walk_player(pl, ch._yer(0.0, ch.BRIDGE_Z + 2.0, 0.0), 0.0, Vector3.INF, 9.0)
	for i in 6:
		await _bekle(1.8)
		await _cek("b_kopru_%d" % i)


# ---------------------------------------------------------------- 10z: sabahki cevap menüde

func _on_z() -> void:
	await _ac("10z", func() -> void: GameState.flags["ch9_trial_kadri"] = 1)
	while pl.frozen:
		await get_tree().process_frame
	for i in 40:
		await _bekle(1.0)
		if str(ch.hud._hedef_ham).contains("✓"):
			break
		if not pl.frozen and pl.global_position.distance_to(ch.kadri.global_position) > 3.0:
			pl.global_position = ch.kadri.global_position + ch.kadri.global_basis.z * 2.2 + Vector3(0, 0.1, 0)
	await _cek("a_corba_belli")
	for i in 12:
		await _bekle(1.0)
		if ch.hud._choice_box.visible or i > 8:
			break
	await _cek("b_ana_yemek")
	await _bas(KEY_2)
	await _bekle(6.0)
	await _cek("c_sonra")


# ---------------------------------------------------------------- 11: Tolga'yı yol sözleri sürerken bulan oyuncu

func _on_bir() -> void:
	await _ac("11", func() -> void: GameState.chapter_outcomes[7] = "7.1")
	while str(ch.phase) != "seek" or pl.frozen:
		await get_tree().process_frame
	var t: Node3D = ch.tolga_npc
	pl.global_position = t.global_position + t.global_basis.z * 2.4 + Vector3(0, 0.1, 0)
	pl.face(t.global_position + Vector3(0, 1.0, 0))
	await _bekle(1.5)
	await _cek("a_buldu")
	ch._taradi = true
	ch._confront()
	for i in 8:
		await _bekle(1.6)
		await _cek("b_%d" % i)


# ---------------------------------------------------------------- 16: ilk gagadan sonra hedef kedinin hâline uyar

func _on_alti() -> void:
	await _ac("16")
	while str(ch.phase) != "free" or pl.frozen:
		await get_tree().process_frame
	pl.global_position = ch.REMOTE + Vector3(-0.8, 0.05, 0.7)
	pl.face(ch.REMOTE + Vector3(0, 0.1, 0.05))
	for i in 20:
		await _bekle(0.4)
		if int(ch._pecks) >= 1:
			break
		ch._gidakla()
		ch._peck()
	await _cek("a_ilk_gaga")
	for i in 6:
		await _bekle(1.6)
		if is_instance_valid(ch.cat):
			pl.face(ch.cat.global_position + Vector3(0, 0.2, 0))
			await _bekle(0.2)
		await _cek("b_kedi_%d_%s" % [i, str(ch._kedi_hal)])
	for i in 6:
		ch._gidakla()
		await _bekle(0.5)
	await _cek("c_kovaladi_%s" % str(ch._kedi_hal))


# ---------------------------------------------------------------- 12: "Ama yaklaş": işaretin bir adım gerisinde duran da varır

func _on_iki() -> void:
	await _ac("12", func() -> void: GameState.chapter_outcomes[10] = "10O.2")
	while pl.frozen:
		await get_tree().process_frame
	await _bekle(3.0)
	await _cek("0_giris")
	await Stage.walk_player(pl, OtagHall.TOLGA_SPOT, 0.0, Vector3.INF, 3.0)
	var n := 0
	while (ch._tepsi != null or ch._tepsi_yolda) and n < 34:      # iç oğlanı tepsiyi elden alıyor
		await _cek("0_tepsi_%02d" % n)
		n += 1
		if ch._tepsi != null:
			await _bekle(0.3)
		else:      # el değiştirirken sık sık: ne kameranın dibinde?
			print("EL12 %d sol=%s gor=%s sag=%s gor=%s ik=%s" % [n, pl.free_hand.position, pl.free_hand.visible, pl.hand.position, pl.hand.visible, pl._both_r])
			for v: VisualInstance3D in get_tree().root.find_children("*", "VisualInstance3D", true, false):
				if v.is_visible_in_tree() and v.global_position.distance_to(pl.camera.global_position) < 0.75 and v is GeometryInstance3D:
					print("  YAKIN12 %s %s" % [str(v.get_path()).right(110), pl.camera.to_local(v.global_position)])
			await _bekle(0.08)
	ch._yaklas()
	await _bekle(0.4)
	await _cek("a_yaklas")
	await Stage.walk_player(pl, ch.YAKIN + Vector3(0, 0, 1.3), 0.0, Vector3.INF, 3.0)
	await _bekle(1.6)
	await _cek("b_vardi")
	await _bekle(4.0)
	await _cek("c_soz")
