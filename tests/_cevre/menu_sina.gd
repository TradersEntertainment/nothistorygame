extends Node
## Bölümler sayfası, Sonsuz Kuşatma sayfası ve duraklatmadan dönen odak: klavye olaylarıyla, gerçek oyuncu gibi gezilir.
##   görüntüsüz: bash bassiz.sh res://tests/_cevre/menu_sina.tscn
##   kareler (kare/kapak/menu_*.jpg): ET=menu SURE=400 bash kapak.sh 15 --bekle=5 --adet=0 --kodbekle=200 --kod='var t = load("res://tests/_cevre/menu_sina.gd").new()|ch.get_tree().root.add_child(t)|t.kos()'
var iyi := true
var _kat: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kat = CanvasLayer.new()
	_kat.layer = 120
	add_child(_kat)
	if get_tree().current_scene == self:
		kos.call_deferred()


func _bak(ad: String, kosul: bool, ek: Variant = "") -> void:
	print("SINA %s %s | %s" % ["ok" if kosul else "HATA", ad, ek])
	iyi = iyi and kosul


func _kare(n := 4) -> void:
	for i in n:
		await get_tree().process_frame


func _tus(k: Key) -> void:
	for b in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = b
		get_viewport().push_input(e)
	await _kare(2)


func _cek(ad: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await _kare(6)
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/menu_%s.jpg" % ad, 0.9)


## Baştan sona oynanmış kayıt; surların içi yolu (2.3 → 4b → 6b)
func _veri(taraf: String) -> Dictionary:
	var s := {}
	for ch: int in range(1, 13) + [Siege.BUREAU] + Siege.chapters(taraf) + [13, 14, 15]:
		var yol := "res://scenes/chapter%d.tscn" % ch
		if ch in Siege.ORDER:
			yol = Siege.scene_path(ch, taraf)
		elif ch == Siege.BUREAU:
			yol = Siege.PROLOGUE
		s[ch] = {"flags": {"siege_side": taraf} if GameState.play_order(ch) > 12.49 else {}, "scene": yol,
			"outcomes": {2: "2.3", 4: "4b.1"}, "bag": [], "telsiz_bag": 0, "paradox": 0}
	return {"version": 1, "chapter": 15, "snapshots": s, "play_time": 3600.0, "date": "2026-12-25 12:00:00"}


func _menu(kip: String, veri: Dictionary) -> GameMenu:
	var m := GameMenu.new(kip)
	_kat.add_child(m)
	m._auto = veri
	m.show_root()
	await _kare()
	return m


func _odak() -> Control:
	return get_viewport().gui_get_focus_owner()


func _bolumler(taraf: String, ad: String) -> void:
	var veri := _veri(taraf)
	var m: GameMenu = await _menu("main", veri)
	m.show_chapters(veri)
	await _kare(40)      # kartlar birkaç kareye yayılır, kapaklar iş parçacığından gelir
	var vs := get_viewport().get_visible_rect().size
	var sc: ScrollContainer = m._box.find_children("*", "ScrollContainer", false, false)[0]
	var grid: GridContainer = sc.get_child(0)
	var yazi: Array = grid.find_children("*", "Button", true, false).map(func(b): return (b as Button).text)
	print("SINA %s sütun=%d kart=%d ekran=%s: %s" % [ad, grid.columns, yazi.size(), vs, yazi])
	var pr := m._panel.get_global_rect()
	_bak(ad + " panel ekranda", pr.position.x >= 0.0 and pr.position.y >= 0.0 and pr.end.x <= vs.x and pr.end.y <= vs.y, pr)
	var geri: Button = m._box.get_children().back()
	_bak(ad + " Geri görünüyor", geri.get_global_rect().end.y <= vs.y and geri.get_global_rect().position.y >= sc.get_global_rect().end.y, geri.get_global_rect())
	var bek := 1
	var sira := true
	for y: String in yazi:
		if not y.begins_with("B ") and not y.begins_with(str(bek) + " "):
			sira = false
			print("SINA beklenen %d, yazan %s" % [bek, y])
		if not y.begins_with("B "):
			bek += 1
	_bak(ad + " numaralar sıralı", sira)
	_bak(ad + " ı harfi", "2  Yağlı kızaklar" in yazi and "8  Hırdavatçı" in yazi)
	_bak(ad + " surların içi", "6  Surların içi" in yazi and String((grid.get_child(5).get_child(0) as TextureRect).texture.resource_path).ends_with("ch6b.jpg")
		and String((grid.get_child(3).get_child(0) as TextureRect).texture.resource_path).ends_with("ch4b.jpg"))
	_bak(ad + " odak son bölümde", _odak() is Button and (_odak() as Button).text == yazi.back(), (_odak() as Button).text if _odak() is Button else "yok")
	await _cek(ad + "_son")
	# Yukarı: her basışta bir satır, kartın tamamı görünür
	var adim := 0
	var tam := true
	var bir := true
	while adim < 20:
		var once := _odak()
		await _tus(KEY_UP)
		var son := _odak()
		if son == once:
			break
		adim += 1
		var fark := once.get_parent().get_index() / grid.columns - son.get_parent().get_index() / grid.columns
		bir = bir and fark == 1
		var kr := (son.get_parent() as Control).get_global_rect()
		var sr := sc.get_global_rect()
		if kr.position.y < sr.position.y - 1.0 or kr.end.y > sr.end.y + 1.0:
			tam = false
			print("SINA kart kesik %s liste %s" % [kr, sr])
	_bak(ad + " yukarı satır satır", bir and adim == (yazi.size() - 1) / grid.columns, adim)
	_bak(ad + " kart tam görünür", tam)
	await _cek(ad + "_bas")
	adim = 0
	while adim < 20 and _odak() != geri:
		await _tus(KEY_DOWN)
		adim += 1
	_bak(ad + " aşağı inince Geri", _odak() == geri, adim)
	await _tus(KEY_UP)
	_bak(ad + " Geri'den son karta", (_odak() as Button).text == yazi.back())
	await _tus(KEY_LEFT)
	_bak(ad + " sol", (_odak() as Button).text == yazi[-2])
	# Kolla oynayanın faresi listenin ortasında durur: liste kayınca odağı fare çalmasın
	var fm := InputEventMouseMotion.new()
	fm.position = sc.get_global_rect().get_center()
	fm.global_position = fm.position
	fm.relative = Vector2(3, 3)
	get_viewport().push_input(fm)
	await _kare(3)
	(grid.get_child(grid.get_child_count() - 1).get_child(1) as Button).grab_focus()
	await _kare(3)
	var yol: Array = []
	for i in 4:
		await _tus(KEY_UP)
		await _kare(4)
		yol.append(_odak().get_parent().get_index() / grid.columns)
	_bak(ad + " duran fare odağı çalmıyor", yol.size() == 4 and yol[0] == yol[1] + 1 and yol[1] == yol[2] + 1 and yol[2] == yol[3] + 1, yol)
	# Geri tuşu
	await _tus(KEY_ESCAPE)
	_bak(ad + " Esc kök sayfaya", m._on_root)
	m.queue_free()
	await _kare()


func kos(kisa := false) -> void:
	await _kare(3)
	var bassiz := DisplayServer.get_name() == "headless"
	GameState.autotest = GameState.autotest or bassiz      # kayıt ve ayar yazılmasın
	GameState.flags = {}
	TranslationServer.set_locale("tr")
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if bassiz:
		get_window().size = Vector2i(1280, 720)
	await _bolumler("O", "osmanli")
	if kisa:
		print("SINA kisa %s" % ("PASS" if iyi else "FAIL"))
		get_tree().quit()
		return
	if bassiz:
		await _bolumler("B", "bizans")
		get_window().content_scale_factor = 1.25
		await _kare()
		await _bolumler("O", "buyuk")
		get_window().content_scale_factor = 1.0
		await _kare()
	# Az bölümlü kayıt: kaydırma yok, sayfa kendi boyunda
	var az := _veri("B")
	for k: int in (az["snapshots"] as Dictionary).keys():
		if GameState.play_order(k) > 3.0:
			az["snapshots"].erase(k)
	az["chapter"] = 3
	var m: GameMenu = await _menu("main", az)
	m.show_chapters(az)
	await _kare(8)
	_bak("az bölüm odak 3'te", (_odak() as Button).text.begins_with("3  "), (_odak() as Button).text)
	await _tus(KEY_DOWN)
	_bak("az bölüm aşağı Geri", (_odak() as Button).text == tr("UI_MENU_BACK"), (_odak() as Button).text)
	await _cek("az")
	# Sonsuz Kuşatma: Esc geri götürür
	m.show_arena()
	await _kare(6)
	await _cek("arena")
	_bak("arena alt sayfa", not m._on_root)
	await _tus(KEY_ESCAPE)
	_bak("arena Esc kökte", m._on_root and m._box.get_child_count() > 5)
	m.queue_free()
	await _kare()
	# Vaka Dosyası'nda duraklat, devam et: odak aynı düğmede
	var h: Hud = get_tree().get_first_node_in_group("hud") as Hud
	if h == null:
		h = Hud.new()
		add_child(h)
	await _kare(4)
	GameState._snapshots = _veri("B")["snapshots"]
	GameState.flags = {"siege_side": "B", "sadakat": 60}
	var r := FinalReview.new()
	r.final_id = "ordinary_monday"
	r.outcomes = {2: "2.1", 3: "3.2", 4: "4a.1", 6: "6a.1", 7: "7.1", 8: "8.2", 9: "9.6", 10: "10O.1", 11: "11.2", 12: "12.1", 13: "13.1", 14: "14.1"}
	h.add_child(r)
	await _kare(8)
	await _tus(KEY_DOWN)
	await _tus(KEY_DOWN)
	var once := _odak()
	h._set_paused(true)
	await _kare(6)
	_bak("duraklatma odağı aldı", h._menu != null and _odak() != once and h._menu.is_ancestor_of(_odak()))
	await _tus(KEY_ENTER)
	await _kare(6)
	_bak("Devam'dan sonra odak yerinde", h._menu == null and once != null and _odak() == once, _odak())
	await _tus(KEY_DOWN)
	_bak("yön tuşu yine çalışıyor", _odak() != once and _odak() != null and r.is_ancestor_of(_odak()))
	await _cek("vaka")
	print("SINA %s" % ("PASS" if iyi else "FAIL"))
	get_tree().quit()
