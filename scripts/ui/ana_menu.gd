extends CanvasLayer
## BAŞLIK VE ANA MENÜ (ortak parça): uyarı yazısı, başlık ekranı, ana menü, Yaratıcı Menüsü. Hiçbir bölüm kurulmadan çalışır: oyun
## açılırken ve menüye dönülürken boot.gd, Bölüm 1 doğrudan açılınca Hud.title_screen çağırır.
##   var m := AnaMenu.new(); add_child(m); var r: int = await m.ac()      0: yeni oyun · -1: sahne değişiyor ya da çıkılıyor
## Bu dosya ve andıkları açılışta derlenir: ağır betiğin (Hud, Player, Props…) sınıf adı burada geçmez (veri/hazirlik.gd).

const Arka := preload("res://scripts/ui/title_backdrop.gd")
const Hazirlik := preload("res://scripts/veri/hazirlik.gd")
const YENI_OYUN := "res://scenes/chapter0.tscn"      # yeni oyun: soğuk açılış (29 Mayıs 1453, gedik)
const FONT_TITLE := "res://assets/fonts/title.ttf"
const LOGO := "res://assets/art/posters/fez.svg"
const ARENA := "res://scenes/arena.tscn"
const C_ACCENT := Color("6ff2c8")
## Gizli kod: başlık ekranında "yarat" yazmak Yaratıcı Menüsü'nü açar. Kodun başı yazılıp bırakılırsa oyun yine başlar.
const KOD := "yarat"

var _fade: ColorRect
var _card: VBoxContainer
var _font: Font
var _surum: Label             # başlık ekranının köşesindeki sürüm etiketi
var _baslikta := false
var _yazilan := ""
var _yazilan_t := 0.0


func _init() -> void:
	name = "AnaMenu"
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	if ResourceLoader.exists(FONT_TITLE):
		_font = load(FONT_TITLE)
	add_child(Arka.new())         # başlığın ve menünün arkasında hücum gecesi (katman 5)
	_fade = ColorRect.new()
	_fade.color = Color.BLACK
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_card = VBoxContainer.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_theme_constant_override("separation", 18)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)


## uyari: açılıştaki iki satırlık uyarı (oyun açılırken; menüye dönüşte yinelenmez)
func ac(uyari := true) -> int:
	var kayit := GameState.read_auto()
	Hazirlik.sahne(YENI_OYUN if kayit.is_empty() else GameState.kayit_yolu(kayit))
	if uyari:
		await _uyari()
	if not is_inside_tree():
		return -1
	while (await _baslik()) == "yarat":
		if await _yaratici():
			return -1
	return await _menu()


func _uyari() -> void:
	var l := _yaz(tr("UI_DISCLAIMER_1"), 40, Color.WHITE)
	if _font != null:
		l.add_theme_font_override("font", _font)
	var sigan := get_viewport().get_visible_rect().size.x - 100.0
	if l.get_minimum_size().x > sigan:      # büyük arayüz ölçeği: ekrandan taşmasın
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = sigan
	l.modulate.a = 0.0
	create_tween().tween_property(l, "modulate:a", 1.0, 0.6)
	await _oku(2.2, 0.6)
	_yaz(tr("UI_DISCLAIMER_2"), 22, Color(1, 1, 1, 0.7))
	await _oku(2.0, 0.6)


## Okuyan sonuna kadar bekler, okuyup bitiren tuşla geçer
func _oku(sn: float, en_az: float) -> void:
	var t := 0.0
	while t < sn and is_inside_tree():
		await get_tree().process_frame
		t += get_process_delta_time()
		if t >= en_az and Input.is_action_just_pressed("advance"):
			return


## Başlık ekranı: bir tuşa basınca "", gizli kod yazılınca "yarat"
func _baslik() -> String:
	_temizle()
	_karart(0.12, 1.8)      # hücum karesi görünsün; yazılar gölgeli
	await get_tree().create_timer(0.4).timeout
	var logo := TextureRect.new()
	logo.texture = load(LOGO)
	logo.custom_minimum_size = Vector2(0, 130)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_card.add_child(logo)
	var t := _yaz(tr("UI_TITLE"), 76, Color("f2e6c9"))
	if _font != null:
		t.add_theme_font_override("font", _font)
	var hint := _yaz(tr("UI_PRESS_ANY"), 22, Color(1, 1, 1, 0.88))
	var lang := _yaz(tr("UI_LANG_HINT"), 16, C_ACCENT)
	for l: Label in [t, hint, lang]:      # parlak karenin üstünde okunsun
		l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.03, 0.85))
		l.add_theme_constant_override("shadow_offset_x", 0)
		l.add_theme_constant_override("shadow_offset_y", 3 if l == t else 2)
		l.add_theme_constant_override("shadow_outline_size", 14 if l == t else 9)
	_surum = GameMenu.version_label()      # sağ alt köşede soluk "v…" (VERSION yoksa yok)
	if _surum != null:
		add_child(_surum)
	_yazilan = ""
	_baslikta = true
	var sonuc := ""
	while true:
		await get_tree().process_frame
		if _yazilan == KOD:
			sonuc = "yarat"
			break
		if _yazilan != "":
			# Kodun başı yazıldı ama devam edilmedi: normal başla
			_yazilan_t += get_process_delta_time()
			if _yazilan_t > 0.9:
				break
			continue
		if Input.is_action_just_pressed("language"):
			GameState.toggle_locale()
			t.text = tr("UI_TITLE")
			hint.text = tr("UI_PRESS_ANY")
			lang.text = tr("UI_LANG_HINT")
		elif Input.is_anything_pressed() and not Input.is_action_pressed("language") and not _kod_tusu():
			break
	_baslikta = false
	_temizle()
	if is_instance_valid(_surum):
		_surum.queue_free()          # ana menü kendi sürüm etiketini gösterir
	return sonuc


## Ana menü. 0: yeni oyun; -1: sahne değişiyor
func _menu() -> int:
	_karart(0.35, 0.8)
	while true:
		var onceki := Audio.current_music()
		Audio.music("menu", 1.2)
		var m := GameMenu.new("main")
		m.title_font = _font
		add_child(m)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var res: Array = await m.picked
		m.queue_free()
		Audio.music(onceki, 1.0)
		var arg: int = res[1]
		match String(res[0]):
			"new":
				return 0
			"continue":
				GameState.load_run(GameState.read_auto())
			"load":
				GameState.load_run(GameState.read_slot(arg))
			"chapter":
				GameState.load_run(GameState.read_auto(), arg)
			"arena":
				GameState.flags["arena_side"] = "O" if arg == 1 else "B"
				GameState.change_scene(ARENA)
			"creator":
				if not await _yaratici():
					continue
			"quit":
				# Oyun testi: gönderilmemiş cevap varsa önce "Kopyala / Çık / Geri" kartı; Geri'de menü yeniden açılır
				if not await GameState.quit_game():
					continue
		return -1
	return -1


## Kapaklı Yaratıcı Menüsü (düğme ya da "yarat" kodu): seçilen bölümü kendisi açar. false: geri dönüldü
func _yaratici() -> bool:
	var cm := CreatorMenu.new(_font)
	add_child(cm)
	var res: Array = await cm.picked
	cm.queue_free()
	if String(res[0]) == "":
		return false
	CreatorMenu.launch(res[0], res[1])
	return true


func _yaz(metin: String, boy: int, renk: Color) -> Label:
	var l := Label.new()
	l.text = metin
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", renk)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(l)
	return l


func _temizle() -> void:
	for c in _card.get_children():
		_card.remove_child(c)
		c.queue_free()


func _karart(alfa: float, sn: float) -> void:
	create_tween().tween_property(_fade, "color:a", alfa, sn)


## Kodun ilk harfine basılıyken hemen başlama (kod mu yazılıyor, bekle)
func _kod_tusu() -> bool:
	return Input.is_physical_key_pressed(OS.find_keycode_from_string(KOD[0].to_upper()))


func _input(event: InputEvent) -> void:
	if not _baslikta or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var c := char(event.unicode).to_lower() if event.unicode > 0 else ""
	var next := _yazilan + c
	if c != "" and KOD.begins_with(next):
		_yazilan = next
		_yazilan_t = 0.0
	elif _yazilan != "":
		_yazilan_t = 1.0      # yanlış harf: kod değilmiş, normal başla
