extends Node
## Açılış ve menü ölçümü (arac/menu_olc.sh): asıl açılışı (main.tscn) koşar, oyuncu gibi menüye gider, HER sayfayı açar, bir bölüme girer,
## duraklatma menüsünün sayfalarını açar, ana menüye döner. Her adımda en uzun kareyi yazar (50 ms üstü takılma sayılır).
##   MENUOLC ilk_ready_ms / ilk_kare_ms / baslik_ms / menu_ms · MENUOLC adim=<ad> en_uzun_ms=… ort_ms=…
## Argümanlar: --olc-bolum=5 (duraklatma sayfaları hangi bölümde; 0: yalnız ana menü) · --olc-kare=<klasör> (her sayfanın karesi) · --olc-hemen (menü çıkar
## çıkmaz "Yeni oyun": arkadaki hazırlık bitmeden)

const MENU := "res://scripts/ui/game_menu.gd"
const YARAT := "res://scripts/ui/creator_menu.gd"

var _surucu := false
var _son := 0
var _en := 0.0
var _top := 0.0
var _n := 0
var _adim := "acilis"
var _bolum := "5"
var _kare := ""
var _hemen := false
var _cik := false
var _durgun := false
var _takilma: Array[String] = []


func _ready() -> void:
	if not _surucu:
		print("MENUOLC ilk_ready_ms=%d" % Time.get_ticks_msec())
		var s: Node = (load("res://tests/_cevre/menu_olc.gd") as GDScript).new()
		s.set("_surucu", true)
		s.name = "MenuOlcSurucu"
		s.process_mode = Node.PROCESS_MODE_ALWAYS
		s.process_priority = -2000
		get_tree().root.add_child.call_deferred(s)
		(func() -> void:
			var b := (load("res://scenes/main.tscn") as PackedScene).instantiate()
			get_tree().root.add_child(b)
			get_tree().current_scene = b
			queue_free()).call_deferred()
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--olc-bolum="):
			_bolum = a.get_slice("=", 1)
		elif a.begins_with("--olc-kare="):
			_kare = a.get_slice("=", 1)
		elif a == "--olc-hemen":
			_hemen = true
		elif a == "--olc-cik":
			_cik = true
		elif a == "--olc-durgun":      # yalnız profil: ana menüde ve bölümde duraklatılmışken 6 sn boş bekler (arac/menu_profil.sh)
			_durgun = true
	_son = Time.get_ticks_usec()
	_kos()


var _hz: GDScript = null
var _hz_soyle := 0
var _od_bas := 0


func _process(_d: float) -> void:
	if not _surucu:
		return
	if _hz == null and ResourceLoader.exists("res://scripts/veri/hazirlik.gd"):
		_hz = load("res://scripts/veri/hazirlik.gd")
	if _hz != null and _hz_soyle == 0 and int(_hz.get("durum")) == 1:
		_hz_soyle = 1
		print("MENUOLC arka_hazirlik basladi @%d" % Time.get_ticks_msec())
	if _hz != null and _hz_soyle < 2 and int(_hz.get("durum")) == 2:
		_hz_soyle = 2
		print("MENUOLC arka_hazirlik bitti @%d sure_ms=%d" % [Time.get_ticks_msec(), int(_hz.get("sure_ms"))])
	if _hz_soyle == 2:      # menü beklerken sıradaki bölümün dosyaları okunuyor mu (veri/onden_dosya.gd sessizce)
		var od: GDScript = load("res://scripts/veri/onden_dosya.gd")
		if _od_bas == 0 and not (od.get("_yolda") as PackedStringArray).is_empty():
			_od_bas = Time.get_ticks_msec()
		elif _od_bas > 0 and (od.get("_sira") as PackedStringArray).is_empty() and (od.get("_yolda") as PackedStringArray).is_empty():
			print("MENUOLC onden_dosya okunan=%d sure_ms=%d" % [(od.get("_tut") as Dictionary).size(), Time.get_ticks_msec() - _od_bas])
			_od_bas = -1
	var now := Time.get_ticks_usec()
	var ms := (now - _son) / 1000.0
	_son = now
	if ms > 45.0 and _hz_soyle == 2:
		var o2: GDScript = load("res://scripts/veri/onden_dosya.gd")
		print("MENUOLC takilma ms=%.0f adim=%s okunan=%d yolda=%s" % [ms, _adim, (o2.get("_tut") as Dictionary).size(), ", ".join(Array(o2.get("_yolda") as PackedStringArray).map(func(y: String) -> String: return y.get_file()))])
	_en = maxf(_en, ms)
	_top += ms
	_n += 1
	if ms > 50.0:
		_takilma.append("%s:%.0f@%d" % [_adim, ms, now / 1000])


func _yaz() -> void:
	if _n > 0:
		print("MENUOLC adim=%s en_uzun_ms=%.0f ort_ms=%.1f kare=%d" % [_adim, _en, _top / _n, _n])


func _basla(ad: String) -> void:
	_yaz()
	_adim = ad
	_en = 0.0
	_top = 0.0
	_n = 0


func _bekle(sn: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < sn * 1000.0:
		await get_tree().process_frame


func _bul(yol: String, n: Node = null) -> Node:
	if n == null:
		n = get_tree().root
	if n.get_script() != null and (n.get_script() as Script).resource_path == yol and not n.is_queued_for_deletion():
		return n
	for c in n.get_children():
		var r := _bul(yol, c)
		if r != null:
			return r
	return null


func _tus(k: Key) -> void:
	for bas in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = bas
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _foto(ad: String) -> void:
	if _kare == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var g := get_viewport().get_texture().get_image()
	if g:
		DirAccess.make_dir_recursive_absolute(_kare)
		g.save_jpg(_kare.path_join(ad + ".jpg"), 0.88)
	_son = Time.get_ticks_usec()


## Menü çıkana kadar bekler; başlık ekranında duruyorsa bir tuşa basar
func _menuye(sinir := 200.0) -> Node:
	var t0 := Time.get_ticks_msec()
	var bas := 0
	while Time.get_ticks_msec() - t0 < sinir * 1000.0:
		var m := _bul(MENU)
		if m != null:
			return m
		if Time.get_ticks_msec() - bas > 700:
			bas = Time.get_ticks_msec()
			await _tus(KEY_ENTER)
		await get_tree().process_frame
	return null


func _tam_kayit() -> Dictionary:
	var B := load("res://scripts/bolum_sirasi.gd")
	var s := {}
	for n in range(1, 16):
		s[n] = {"scene": "res://scenes/chapter%d.tscn" % n, "outcomes": {}, "flags": {}}
	for n: int in B.ORDER:
		s[n] = {"scene": "res://scenes/chapter%d.tscn" % n, "outcomes": {}, "flags": {}}
	return {"snapshots": s, "chapter": 15, "play_time": 1000.0}


func _sayfalar(m: Node, on: String) -> void:
	var gs := get_node("/root/GameState")
	var veri := _tam_kayit()
	var liste := [["bolumler", func(): m.show_chapters(veri)], ["yukle", func(): m.show_slots(false)], ["gorevler", func(): m.show_quests()],
		["basarimlar", func(): m.show_achievements()], ["kunye", func(): m.show_credits()], ["ayarlar", func(): m.show_settings()],
		["tuslar", func(): m.show_keys()]]
	if on == "ana":
		liste.push_front(["arena", func(): m.show_arena()])
	else:
		liste.append(["kaydet", func(): m.show_slots(true)])
	for x: Array in liste:
		_basla(on + "/" + x[0])
		(x[1] as Callable).call()
		await _bekle(1.6)
		await _foto(on + "_" + x[0])
		_basla(on + "/kok")
		m.show_root()
		await _bekle(0.5)
	_basla(on + "/ayar_degis")
	m.show_settings()
	await _bekle(0.3)
	for k in ["music", "fov", "vsync"]:
		gs.set_setting(k, gs.settings[k])
		await _bekle(0.2)
	gs.set_setting("quality", gs.settings["quality"])
	await _bekle(0.6)
	m.show_root()
	await _bekle(0.4)


func _kos() -> void:
	await get_tree().process_frame
	print("MENUOLC ilk_kare_ms=%d" % Time.get_ticks_msec())
	var t0 := Time.get_ticks_msec()
	var baslik := false
	var m: Node = null
	while m == null and Time.get_ticks_msec() - t0 < 200000:
		await get_tree().process_frame
		if not baslik:
			for l in get_tree().root.find_children("*", "Label", true, false):
				if (l as Label).text == tr("UI_PRESS_ANY") and (l as Label).is_visible_in_tree():
					baslik = true
					print("MENUOLC baslik_ms=%d" % Time.get_ticks_msec())
					_basla("baslik")
					await _bekle(1.0)
					await _foto("baslik")
					m = await _menuye()
					break
	if m == null:
		print("MENUOLC HATA menu acilmadi")
		get_tree().quit(1)
		return
	print("MENUOLC menu_ms=%d" % Time.get_ticks_msec())
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	if _cik:
		print("MENUOLC TAMAM cikis istendi @%d derleme=%d" % [Time.get_ticks_msec(), int(_hz.get("durum"))])
		m.picked.emit("quit", 0)
		return
	if _hemen:
		await _bolume(m, "")
		return
	if _durgun:
		while int(_hz.get("durum")) != 2:
			await get_tree().process_frame
		await _bekle(4.0)
		print("MENUOLC PROFIL ana_menu")
		await _bekle(6.0)
		print("MENUOLC PROFIL yukleme")
		await _bolume(m, _bolum)
		return
	_basla("ana/acilis")
	await _bekle(2.5)
	await _foto("ana_kok")
	await _sayfalar(m, "ana")
	_basla("yaratici")
	m.picked.emit("creator", 0)
	var c: Node = null
	while c == null:
		await get_tree().process_frame
		c = _bul(YARAT)
	await _bekle(3.0)
	await _foto("yaratici")
	_basla("yaratici/kaydir")
	var sc: ScrollContainer = c.get("_scroll")
	for i in 60:
		sc.scroll_vertical += 90
		await get_tree().process_frame
	await _bekle(0.5)
	await _foto("yaratici_alt")
	_basla("yaratici/geri")
	c.picked.emit("", {})
	await get_tree().process_frame
	m = await _menuye()
	await _bekle(1.0)
	if _bolum == "0":
		_son_yaz()
		return
	await _bolume(m, _bolum)


func _bolume(m: Node, b: String) -> void:
	var gs := get_node("/root/GameState")
	_basla("bolum_yukleme")
	var t0 := Time.get_ticks_msec()
	if b == "":
		m.picked.emit("new", 0)
		b = "0"
	else:
		gs.deneme_kosusu = true
		gs.ensure_defaults_for(int(b))
		gs.change_scene("res://scenes/chapter%s.tscn" % b)
	var s: Node = null
	while s == null or not s.scene_file_path.ends_with("chapter%s.tscn" % b) or not s.is_node_ready() or gs.changing:
		await get_tree().process_frame
		s = get_tree().current_scene
	print("MENUOLC bolum=%s yukleme_ms=%d" % [b, Time.get_ticks_msec() - t0])
	_basla("bolum_oyun")
	# Ölçüm penceresi odağı kaybederse duraklatma menüsü kendiliğinden açılıyor, ölçülen menünün üstünde kalıyordu
	var hud := get_tree().get_first_node_in_group("hud")
	if hud != null:
		hud.menu_kapali = true
	await _bekle(12.0)
	hud = get_tree().get_first_node_in_group("hud")
	if hud != null and hud._menu != null:
		hud._menu.picked.emit("resume", 0)
		await _bekle(2.0)
	await _foto("bolum")
	if hud == null or _hemen:
		_son_yaz()
		return
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_basla("oyun_durmadan")
	await _bekle(3.0)
	_basla("duraklat")
	hud._set_paused(true)
	await _bekle(0.6)
	m = _bul(MENU)
	_basla("durgun")
	if _durgun:
		await _bekle(2.0)
		print("MENUOLC PROFIL duraklatildi")
		await _bekle(8.0)
		print("MENUOLC PROFIL bitti")
		# Duraklatılmış karenin süresi nereye gidiyor: sırayla kapatılıp ölçülür
		_basla("dur_a/duz")
		await _bekle(2.0)
		var kap: Array[CanvasLayer] = []
		for k: CanvasLayer in get_tree().root.find_children("*", "CanvasLayer", true, false):
			if k != m and not m.is_ancestor_of(k) and not k.is_ancestor_of(m) and k.visible:
				kap.append(k)
				k.visible = false
		_basla("dur_b/oteki_katman_yok_%d" % kap.size())
		await _bekle(2.0)
		var gizli: Array[CanvasItem] = []
		for c in hud.get_children():
			if c is CanvasItem and c != m and (c as CanvasItem).visible:
				gizli.append(c)
				(c as CanvasItem).visible = false
		_basla("dur_c/hud_cizim_yok_%d" % gizli.size())
		await _bekle(2.0)
		for c in gizli:
			c.visible = true
		for k in kap:
			k.visible = true
		OS.low_processor_usage_mode = true
		_basla("dur_d/az_islem")
		await _bekle(2.0)
		OS.low_processor_usage_mode = false
		_son_yaz()
		return
	await _bekle(3.0)
	print("MENUOLC durgun islem_ms=%.1f fizik_ms=%.1f cizim=%d" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0,
		Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	await _foto("dur_kok")
	if m != null:
		await _sayfalar(m, "dur")
		_basla("devam")
		m.picked.emit("resume", 0)
		if _kare != "":      # ilk üç kare: ekranı okuyan efektler kararmasın
			for i in 3:
				await _foto("devam_ilk%d" % i)
		await _bekle(1.0)
		await _foto("devam")
		_basla("duraklat2")
		hud._set_paused(true)
		await _bekle(0.6)
		m = _bul(MENU)
		_basla("menuye_donus")
		t0 = Time.get_ticks_msec()
		m.picked.emit("main_menu", 0)
		await _bekle(0.2)
		m = await _menuye()
		print("MENUOLC donus_ms=%d (uyari yazilari dahil)" % (Time.get_ticks_msec() - t0))
		_basla("ana2/acilis")
		await _bekle(2.0)
		await _foto("ana_donus")
	_son_yaz()


func _son_yaz() -> void:
	_basla("bitti")
	print("MENUOLC 50ms_ustu=%d %s" % [_takilma.size(), " ".join(_takilma)])
	print("MENUOLC TAMAM dugum=%d" % int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	get_tree().quit()
