extends Node
## Kayıt denemesi (kapak.sh 8y içinden, geçici kullanıcı klasöründe):
##   ET=kayit SURE=700 bash kapak.sh 8y --bekle=6 --adet=0 --kodbekle=650 --kod='var t = load("res://tests/_cevre/kayit_dene.gd").new()|ch.get_tree().root.add_child(t)|t.kos(ch)'
## Akış şemasından çıkış → sıradaki bölüm kaydı → "Devam Et"; eski bölüme dönmeden önceki oyunun kopyası; hedef kutusu;
## Sonsuz Kuşatma'nın bitiş kartı. Satırlar "KAYIT ok|HATA …", sonda KAYITDENE PASS/FAIL.
## Görüntüsüz: SURE=240 bash bassiz.sh res://tests/_cevre/kayit_dene.tscn --kisim=1 (kayıt) ya da --kisim=2 (Kuşatma)

var iyi := true
var dizin := "C:/oyun/kare/kapak/"


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if get_tree().current_scene == self:
		var ch: Node = (load("res://scenes/chapter8y.tscn") as PackedScene).instantiate()
		get_tree().root.add_child.call_deferred(ch)
		await _bekle(2.0)
		kos(ch)


func _bak(ad: String, kosul: bool, ek: Variant = "") -> void:
	print("KAYIT %s %s %s" % ["ok" if kosul else "HATA", ad, ek])
	iyi = iyi and kosul


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, true, false, true).timeout


func _sahne(ad: String, sn := 150.0) -> Node:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sn * 1000.0:
		var sc := get_tree().current_scene
		if sc != null and sc.scene_file_path.get_file() == ad + ".tscn" and sc.is_node_ready() and not GameState.changing:
			await _bekle(2.5)
			return get_tree().current_scene
		await get_tree().process_frame
	print("KAYIT HATA sahne açılmadı: ", ad)
	iyi = false
	return null


func _cek(ad: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dizin + "kayit_%s.jpg" % ad, 0.92)


## Gerçek girdi olayı: Input.action_press zamanlayıcıdan gelince is_action_just_pressed'i bir kare kaçırıyor
func _tusla(kod: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = kod
	e.physical_keycode = kod
	await _tus(e)


## Koşul tutana kadar (yüklü bilgisayarda kareler seyrek)
func _olana(kosul: Callable, sn := 12.0) -> bool:
	var t := Time.get_ticks_msec()
	while not kosul.call():
		if Time.get_ticks_msec() - t > sn * 1000.0:
			return false
		await get_tree().process_frame
	return true


func _tus(e: InputEvent) -> void:
	e.set("pressed", true)
	Input.parse_input_event(e)
	await _bekle(0.15)
	var b: InputEvent = e.duplicate()
	b.set("pressed", false)
	Input.parse_input_event(b)
	await _bekle(0.3)


func _dugme(m: Node, yazi: String) -> Button:
	for b: Button in m.find_children("*", "Button", true, false):
		if b.text.begins_with(yazi):
			return b
	return null


func kos(ch: Node) -> void:
	if not "oyun_gecici" in ProjectSettings.globalize_path("user://"):
		print("KAYIT HATA geçici kullanıcı klasörü değil, durdu")
		get_tree().quit(1)
		return
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("save_"):
			DirAccess.remove_absolute("user://" + f)
	# 8y'yi asıl sahne yap: müzik ve ortam sesi tablodan seçilsin
	get_tree().current_scene = ch
	await _bekle(0.5)
	if "--kisim=2" in OS.get_cmdline_user_args():
		await _kusatma()
		return
	_bak("8y müzik/ortam/adım (sahne dosyasından)", Audio.current_music() == "tension" and Audio._ambience_name == "amb_wall_day" and Audio.step_surface == "grass")
	ch.phase = "done"
	# Uzunca bir oyun: 2-8 bölüm başları
	GameState._snapshots.clear()
	for n in range(2, 9):
		GameState._snapshots[n] = {"flags": {"iz": n, "ondalik": 0.1234567890123 * n}, "telsiz_bag": 3, "paradox": n, "bag": ["phone", "tape"] as Array[String],
			"outcomes": {n - 1: "%d.1" % (n - 1)}, "scene": "res://scenes/chapter%d.tscn" % n}
	GameState.chapter_outcomes[6] = "6b.1"
	GameState.bag.assign(["phone", "cube"])
	GameState._snapshots.erase(80)
	GameState.snapshot(80)
	await _bekle(0.3)
	var once := GameState.read_auto()
	_bak("oto kayıt bölüm başında", int(once.get("chapter", 0)) == 80 and not once.has("sonraki"))
	# Bölüm biter, akış şeması: Esc → menü → Ana menü
	GameState.flags["deneme_izi"] = 7
	ch._outcome = "8Y.1"
	ch._end_chapter()
	await _olana(func() -> bool: return GameState.sema_bekliyor, 60.0)
	await _bekle(1.0)
	_bak("şema bekliyor", GameState.sema_bekliyor and not get_tree().auto_accept_quit)
	var k := InputEventKey.new()
	k.keycode = KEY_ESCAPE
	k.physical_keycode = KEY_ESCAPE
	await _tus(k)
	await _olana(func() -> bool: return ch.hud._menu != null)
	_bak("şemada menü açıldı", ch.hud._menu != null)
	if ch.hud._menu != null:
		_dugme(ch.hud._menu, tr("UI_MENU_MAIN")).pressed.emit()
	await _olana(func() -> bool: return GameState.changing, 40.0)
	var d := GameState.read_auto()
	var s: Dictionary = d.get("sonraki", {})
	_bak("sıradaki bölüm kaydı", String(s.get("path", "")) == "res://scenes/chapter9.tscn" and s.get("flags", {}).get("deneme_izi", 0) == 7
		and s.get("outcomes", {}).get(80, "") == "8Y.1", [s.get("path"), s.get("chapter"), s.get("bag")])
	_bak("pencere kapatma eski hâline döndü", get_tree().auto_accept_quit and not GameState.sema_bekliyor and GameState.cikista_kaydet == "")
	# Başlık ekranı → ana menü → Devam Et
	var g := await _sahne("chapter1")
	GameState.review_goal = {"final": "big_bang", "step": "x", "ch": 9}
	for i in 60:
		if g.hud._menu != null:
			break
		if g.hud._title_active:
			await _tusla(KEY_SPACE)
		await _bekle(0.4)
	_bak("ana menü açıldı", g.hud._menu != null)
	await _bekle(1.2)
	await _cek("anamenu")
	var dv := _dugme(g.hud._menu, tr("UI_MENU_CONTINUE"))
	_bak("Devam Et sıradaki bölümü yazıyor", dv != null and dv.text.ends_with(GameMenu.chapter_title(9, "res://scenes/chapter9.tscn")), dv.text if dv else "")
	dv.pressed.emit()
	g = await _sahne("chapter9")
	_bak("Devam Et 9'u o anki durumla açtı", GameState.flags.get("deneme_izi", 0) == 7 and GameState.chapter_outcomes.get(80, "") == "8Y.1"
		and GameState._snapshots.has(80) and GameState._snapshots.has(9) and GameState.current_chapter == 9, GameState._snapshots.keys())
	d = GameState.read_auto()
	_bak("9'un kendi kaydı", int(d["chapter"]) == 9 and not d.has("sonraki"))
	_bak("kopya gereksiz, yazılmadı", GameState.read_slot(4).is_empty())
	_bak("başka kayıt eski hedefi sildi", GameState.review_goal.is_empty())
	# Şemada Q
	var c2 := Flowchart.new()
	var sonuc := [""]
	var dinle := func() -> void: sonuc[0] = await g.hud.show_flowchart(c2, true)
	dinle.call()
	await _olana(func() -> bool: return GameState.sema_bekliyor, 40.0)
	await _bekle(1.5)
	await _tusla(KEY_Q)
	await _olana(func() -> bool: return sonuc[0] != "", 20.0)
	_bak("Q: next ve kayıt isteği", sonuc[0] == "next" and GameState.cikista_kaydet == "cik", sonuc[0])
	GameState.cikista_kaydet = ""
	GameState.sema_ac(false)
	# Eski bölüme dönüş: 9 → 3; hedef kalır, tam oyunun kopyası yazılır
	GameState.review_goal = {"final": "big_bang", "step": "Bölüm 9", "ch": 9}
	GameState.rewind_to(3)
	_bak("geri dönüş hedefi korudu", GameState.review_goal.get("final", "") == "big_bang")
	g = await _sahne("chapter3")
	d = GameState.read_auto()
	var y := GameState.read_slot(4)
	_bak("oto kayıt 3'te", int(d["chapter"]) == 3 and not (d["snapshots"] as Dictionary).has(9))
	_bak("tam oyunun kopyası", not y.is_empty() and int(y["chapter"]) == 9 and (y["snapshots"] as Dictionary).size() == 9, y.get("snapshots", {}).keys())
	# Aynı bölümün başına dönmek kopya yazmaz; kısa dal uzun oyunun kopyasını ezmez
	GameState._onceki_yedekle({"snapshots": GameState._snapshots})
	_bak("kaybolan yoksa kopya yok", GameState.read_slot(5).is_empty())
	GameState._onceki_yedekle({"snapshots": {}})
	_bak("saklı oyunun parçası yeniden yazılmaz", GameState.read_slot(5).is_empty())
	var kisa := d.duplicate(true)
	for i in 5:
		kisa["snapshots"][3]["paradox"] = 50 + i
		GameState._write(GameState.AUTO_PATH, kisa)
		GameState._onceki_yedekle({"snapshots": {}})
	_bak("uzun oyun üç küçük kopyayla silinmedi", int(GameState.read_slot(4)["chapter"]) == 9 and not GameState.read_slot(6).is_empty())
	GameState._write(GameState.AUTO_PATH, d)
	# Duraklatma: Çıkış onayı ve Yükle sayfası
	g.hud._set_paused(true)
	await _bekle(0.5)
	_dugme(g.hud._menu, tr("UI_MENU_QUIT")).pressed.emit()
	await _bekle(0.4)
	await _cek("cikis_onay")
	g.hud._menu.show_slots(false)
	await _bekle(0.4)
	await _cek("yukle")
	g.hud._menu.show_slots(true)
	await _bekle(0.3)
	_bak("Kaydet sayfasında kopya satırı yok", _dugme(g.hud._menu, "↺") == null)
	g.hud._menu.picked.emit("resume", 0)
	await _bekle(0.3)
	var yol := GameState.prepare_load(GameState.read_slot(4))
	_bak("kopya 9'u açar", yol == "res://scenes/chapter9.tscn" and GameState.current_chapter == 9, yol)
	GameState.prepare_load(d)
	# Hedef kutusu: karar verilince yalnız final
	GameState.review_goal = {"final": "big_bang", "step": "Bölüm 9 · Teklifler", "ch": 9}
	GameState.set_outcome(9, "9.2")
	g.hud._show_review_goal()
	var kutu: Label = null
	for l: Label in g.hud.find_children("*", "Label", true, false):
		if l.text == (tr("UI_RV_GOAL") % [tr("UI_CH15_FINAL_BIG_BANG"), ""]).rstrip(" ·"):
			kutu = l
	_bak("hedef kutusunda yalnız final", kutu != null, kutu.text if kutu else "")
	if "--kisim=1" in OS.get_cmdline_user_args():
		_bitir()
	else:
		await _kusatma()


func _bitir() -> void:
	print("KAYITDENE %s" % ("PASS" if iyi else "FAIL"))
	get_tree().quit(0 if iyi else 1)


func _kusatma() -> void:
	GameState.flags["arena_side"] = "O"
	GameState.change_scene("res://scenes/arena.tscn")
	var g := await _sahne("arena")
	_bak("arena müziği", Audio.current_music() == "battle_ottoman" and Audio._ambience_name == "amb_battle_o", [Audio.current_music(), Audio._ambience_name])
	await _olana(func() -> bool: return g.duel.active, 40.0)
	await _bekle(1.0)
	g.duel.stop()
	g.duel.finished.emit(false)      # oyuncu düştü: asıl yoldan bitiş kartı
	await _olana(func() -> bool: return g.hud.menu_kapali and g.hud._card_live(), 40.0)
	await _tusla(KEY_ENTER)          # ilk saniye sayılmaz
	await _bekle(3.0)
	_bak("düşerken basılan tuş kartı geçmedi", not GameState.changing)
	await _cek("arena")
	await _tusla(KEY_SPACE)
	await _tusla(KEY_E)
	await _bekle(0.5)
	g.hud.focus_test_unfocused = true
	g.hud._focus_lost()
	await _bekle(0.8)
	_bak("tık ve odak kaybı kartı bozmadı", not GameState.changing and g.hud._menu == null and not get_tree().paused)
	var j := InputEventJoypadButton.new()
	j.button_index = JOY_BUTTON_START
	await _tus(j)
	_bak("Start ana menüye döner", GameState.changing or (get_tree().current_scene != null and "chapter1" in get_tree().current_scene.scene_file_path), GameState.skip_title)
	_bak("ses duraklamış kalmadı", not Audio.held())
	_bitir()
