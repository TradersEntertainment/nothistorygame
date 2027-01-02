class_name GameMenu
extends Control
## Ana menü (Hikmet'in garajında) ve duraklatma menüsü: devam, yeni oyun, bölümler,
## kayıt yuvaları, ayarlar. Seçim picked sinyaliyle bildirilir; sahne değişimini Hud yapar.
##   main  : continue, new, load(slot), chapter(n), quit
##   pause : resume, chapter(n), load(slot), main_menu, quit

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
## Bu dosya oyun açılırken derlenir: ağır betiğin (Hud, TolgaQuips, Flowchart…) sınıf adı burada geçmez (veri/hazirlik.gd).
const BolumBilgisi := preload("res://scripts/veri/bolum_bilgisi.gd")
const Hazirlik := preload("res://scripts/veri/hazirlik.gd")
const KapakResmi := preload("res://scripts/ui/kapak_resmi.gd")
const DosyaVar := preload("res://scripts/veri/dosya_var.gd")
const Tema := preload("res://scripts/ui/tema.gd")
const Cilt := preload("res://scripts/ui/menu_cilt.gd")
signal picked(action: String, arg: int)

const C_CREAM := Color("f2e6c9")
const C_ACCENT := Color("ffd24a")      # mini oyunlar ve göstergelerle aynı altın (eskiden telsiz yeşiliydi)
const C_DIM := Color(1, 1, 1, 0.6)
const COVERS := {1: "ch1", 2: "ch2", 3: "ch3", 4: "ch4a", 5: "ch5", 6: "ch6a", 7: "ch7", 8: "ch8", 9: "ch9",
	10: "ch10", 11: "ch11", 12: "ch12", 13: "ch13", 14: "ch14", 15: "ch15", 17: "ch17", 18: "ch18", 19: "ch19", 20: "ch20", 21: "ch21", 22: "ch22", 23: "ch23", 24: "ch24", 25: "ch25", 26: "ch26", 27: "ch27", 29: "ch29", 28: "ch28o", 30: "ch30", 32: "ch32o", 37: "ch37o", 38: "ch38o", 39: "ch39o", 31: "ch31o", 33: "ch33o", 34: "ch34o", 35: "ch35o", 40: "ch17e"}

var mode := "main"
var title_font: Font
var _panel: PanelContainer
var _box: VBoxContainer
var _cilt: Cilt            # duraklatmada: sayfanın arkasındaki kitap (ana menüde yok)
var _cilt_en := 0.0        # açılmış kapağın eni; 0: bu sayfada kapak görünmez
var _on_root := true
## Kök sayfalar (ana menü, duraklatma) 720p'ye sığsın diye sıkı düzen: küçük düğme yazısı/dolgusu ve dar aralık.
## Diğer sayfalar eski ölçülerde kalır; _clear her sayfa değişiminde bunu kapatır, show_root açar.
var _compact := false
var _auto: Dictionary = {}
## Ayarlarda Tolga'nın yorumları (v0.92): ayarlar sayfası ilk açılınca kurulur, sayfalar arasında kalır
var _quips: Control            # TolgaQuips
static var _opened_settings := false     # oyun açıldığından beri ayarlar açıldı mı (ilk açılışta hep konuşur)
## Yeni sürüm bandı (Guncelleyici): yalnız ana menünün kök sayfasında, sağ üstte
var _bant: Control


const BULANIK := """shader_type canvas_item;
uniform sampler2D ekran : hint_screen_texture, repeat_disable, filter_linear;
void fragment() {
	vec3 c = vec3(0.0);
	float w = 0.0;
	for (int x = -3; x <= 3; x++) {
		for (int y = -3; y <= 3; y++) {
			float k = 1.0 / (1.0 + float(x * x + y * y) * 0.35);
			c += texture(ekran, SCREEN_UV + vec2(float(x), float(y)) * SCREEN_PIXEL_SIZE * 5.0).rgb * k;
			w += k;
		}
	}
	COLOR = vec4(mix(c / w, vec3(0.04, 0.03, 0.025), 0.62), 1.0);
}
"""
var _kapatti_3b := false      # duraklatmada arkadaki oyun çizilmiyor (_arkayi_dondur)
var _durdurulan := {}               # SubViewport -> menüden önceki [çizim kipi, işleme kipi]


func _init(p_mode := "main") -> void:
	mode = p_mode


func _ready() -> void:
	GameState.pad_changed.connect(_tus_yaz)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_STOP
	# Arka plan: ana menüde soldan karartan degrade (garaj sağda görünür), duraklatmada düz karartma
	if mode == "main":
		const CanliResim := preload("res://scripts/ui/canli_resim.gd")
		if CanliResim.var_mi():      # ASCI 44: yeni 3B garajın derinlikli canlı resmi
			var cr := CanliResim.new()
			cr.kur()
			cr.modulate.a = 0.0
			add_child(cr)
			create_tween().tween_property(cr, "modulate:a", 1.0, 0.8)
		elif ResourceLoader.exists("res://assets/art/covers/menu_bg.png"):
			var pic := TextureRect.new()
			pic.texture = load("res://assets/art/covers/menu_bg.png")
			pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			pic.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pic.modulate.a = 0.0
			add_child(pic)
			create_tween().tween_property(pic, "modulate:a", 1.0, 0.8)
		var g := Gradient.new()
		g.set_color(0, Color(0.03, 0.03, 0.05, 0.92))
		g.set_color(1, Color(0.03, 0.03, 0.05, 0.0))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = Vector2(0.25, 0)
		gt.fill_to = Vector2(0.75, 0)
		var bg := TextureRect.new()
		bg.texture = gt
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)
	elif not _arkayi_dondur():
		var dim := ColorRect.new()
		# Arkadaki oyun bulanık ve koyu: hedef kutusu, işaretler ve altyazı menünün arasından okunmasın
		var bul := Shader.new()
		bul.code = BULANIK
		var bm := ShaderMaterial.new()
		bm.shader = bul
		dim.material = bm
		dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(dim)
	_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.065, 0.052, 0.042, 0.0 if mode == "main" else 0.94)
	sb.border_color = Color("c9a24a")
	sb.set_corner_radius_all(12)
	sb.set_content_margin_all(28)
	_panel.add_theme_stylebox_override("panel", sb)
	if mode == "pause":      # yerin kitabı: kapak açılır, sayfası kâğıt (ui/tema.gd, ui/menu_cilt.gd)
		_cilt = Cilt.new()
		add_child(_cilt)
		_panel.add_theme_stylebox_override("panel", Tema.kutu("menu_ic"))
		_panel.item_rect_changed.connect(_kitap_izle)
	add_child(_panel)
	if _cilt != null:
		add_child(_cilt.ust)
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 10)
	_panel.add_child(_box)
	# Sağ alt köşede soluk sürüm etiketi (ana menü ve duraklatma)
	var ver := version_label()
	if ver != null:
		add_child(ver)
	get_viewport().size_changed.connect(_layout)
	if mode == "main":
		_auto = GameState.read_auto()
		_tolga_onden()
	show_root()


## Ana menüde bölüm kurulu değildir: Tolga'nın portresi ayarlar açılınca ilk kez kuruluyor, sayfa donuyordu. Hazırlık bitince ve
## oyuncu bir süre hiçbir şeye dokunmuyorken gizlice kurulur (bir kez, 0,1-0,3 sn).
func _tolga_onden() -> void:
	const DURGUN := 1.5
	var t := 0.0
	var fare := Vector2.ZERO
	while is_inside_tree() and _quips == null:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		var f := get_global_mouse_position()
		if f != fare or Input.is_anything_pressed() or not Hazirlik.hepsi() or KapakResmi.suruyor():
			t = 0.0
		fare = f
		t += get_process_delta_time()
		if t > DURGUN:
			_quips_kur()
			await _portre_isit()


## Kurulan portre bir kez de görünmeden çizilir: ilk lafta gölgelendirici ve doku yüklemesi 0,15 sn takılıyordu
func _portre_isit() -> void:
	for i in 3:
		await get_tree().process_frame
	if GameState.autotest or not is_instance_valid(_quips) or _quips.visible:
		return
	var st: Node = _quips.get("_studio")
	st.set("box", null)      # laf kutusu kapalıyken stüdyo kendini durdurur
	st.call("show_for", "SPK_TOLGA", Color("8ecbff"), false, get_viewport())
	for i in 2:
		await get_tree().process_frame
	if is_instance_valid(st):
		st.set("box", _quips)      # laf başlamadıysa bir sonraki karede kendisi durur


func _quips_kur() -> void:
	_quips = load("res://scripts/ui/tolga_quips.gd").new()
	add_child(_quips)
	if _cilt != null:
		_quips.add_theme_stylebox_override("panel", Tema.kutu("kose"))
		Tema.kagida(_quips)


## Duraklatmada arkadaki oyun kıpırdamaz ama her karede bütün 3B sahnesi yeniden çiziliyor, işlemci oyundaki kadar çalışıyordu.
## Son oyun karesi bir kez bulanıklaştırılıp menünün arkasına konur (görünüş aynı), 3B çizim menü kapanana dek durur.
## false: 3B zaten kapalı ya da pencere yok; o zaman eski canlı bulanıklık.
func _arkayi_dondur() -> bool:
	var kok := get_tree().root
	if DisplayServer.get_name() == "headless" or get_viewport() != kok or kok.disable_3d:
		return false
	var sv := SubViewport.new()
	sv.size = kok.size
	sv.disable_3d = true
	sv.gui_disable_input = true
	sv.render_target_update_mode = SubViewport.UPDATE_ONCE      # kökten önce çizilir: kökün dokusunda hâlâ menüsüz son kare durur
	var r := ColorRect.new()
	r.size = Vector2(sv.size)
	var bul := Shader.new()
	bul.code = BULANIK.replace("hint_screen_texture, ", "").replace("SCREEN_UV", "UV").replace("SCREEN_PIXEL_SIZE", "(1.0 / vec2(textureSize(ekran, 0)))")
	var bm := ShaderMaterial.new()
	bm.shader = bul
	bm.set_shader_parameter("ekran", kok.get_texture())
	r.material = bm
	sv.add_child(r)
	add_child(sv)
	var dim := TextureRect.new()
	dim.texture = sv.get_texture()
	dim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dim.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED      # menü açıkken pencere boyu değişirse
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	kok.disable_3d = true
	_kapatti_3b = true
	# Donmuş karenin altında kalan canlı portre, telefon ve gözetleme görünümleri de her karede 3B çizmesin, içindekiler kıpırdamasın
	# (Hud duraklatmada da işler: konuşma kartındaki kişi menü açıkken görünmeden canlanıyordu, karenin işlemci süresinin çoğu oydu)
	for v: SubViewport in kok.find_children("*", "SubViewport", true, false):
		var k := v.render_target_update_mode
		if v != sv and k != SubViewport.UPDATE_DISABLED and k != SubViewport.UPDATE_ONCE:
			_durdurulan[v] = [k, v.process_mode]
			v.render_target_update_mode = SubViewport.UPDATE_DISABLED
			v.process_mode = Node.PROCESS_MODE_DISABLED
	return true


func _exit_tree() -> void:
	if _kapatti_3b:
		_kapatti_3b = false
		get_tree().root.disable_3d = false
		for v: Variant in _durdurulan:
			if is_instance_valid(v):
				(v as SubViewport).process_mode = _durdurulan[v][1]
				if (v as SubViewport).render_target_update_mode == SubViewport.UPDATE_DISABLED:
					(v as SubViewport).render_target_update_mode = _durdurulan[v][0]
		_durdurulan.clear()


func _layout() -> void:
	var vs := get_viewport().get_visible_rect().size
	if _cilt != null:
		Tema.kagida(_box)      # sayfaların koyu zemine göre seçilmiş renkleri mürekkebe döner
	# Kök sayfadaki düğme listesi önce kendi doğal boyunda açılır; sığmıyorsa aşağıda kısalıp kaydırılır
	# (en büyük arayüz ölçeğinde de düğmeler kesilmez, odak kaydırır)
	for c in _box.get_children():
		if c is ScrollContainer and c.has_meta("fit_list"):
			c.custom_minimum_size.y = (c.get_child(0) as Control).get_combined_minimum_size().y
	_panel.reset_size()
	var ps := _panel.get_combined_minimum_size()
	# Sayfa ekrana sığmazsa (720p'de albümünde fotoğraf olan yan görevler sayfası: "Geri" ekranın altında kalıyordu)
	# kaydırılan liste kısalır
	var over := ps.y - (vs.y - 40.0)
	if over > 0.0:
		for c in _box.get_children():
			if c is ScrollContainer:
				c.custom_minimum_size.y = maxf(160.0, c.custom_minimum_size.y - over)
				_panel.reset_size()
				ps = _panel.get_combined_minimum_size()
				break
	var x := 80.0 if (mode == "main" and _on_root) else (vs.x - ps.x) * 0.5
	if _yana:      # Tolga'nın lafı sağda durur: ayarlar paneli ona yer açar
		x = clampf(vs.x - ps.x - 276.0, 20.0, x)
	if _cilt != null:
		if _cilt_en > 0.0:
			_cilt_en = clampf(vs.x - ps.x - 60.0, 0.0, ps.x)
			x = _cilt.sayfa_x(vs.x, ps.x, _cilt_en)
		_kitap_boy = ps.y
		_panel.position = Vector2(x, maxf(20.0, (vs.y - ps.y) * 0.5)).round()
		_cilt.yerles(Rect2(_panel.position, _panel.size), _cilt_en)
		return
	var sb := _panel.get_theme_stylebox("panel") as StyleBoxFlat
	var duz: bool = mode == "main" and _on_root
	sb.bg_color.a = 0.0 if duz else 0.94
	sb.set_border_width_all(0 if duz else 2)
	_panel.position = Vector2(x, maxf(20.0, (vs.y - ps.y) * 0.5))


## Sayfa sonradan uzarsa (alt satıra kayan yazı) kitabın kapağı da onunla büyür; ekrana sığmayan sayfa yeniden yerleşir
var _kitap_boy := 0.0


func _kitap_izle() -> void:
	_cilt.yerles(Rect2(_panel.position, _panel.size), _cilt_en)
	if _panel.size.y > _kitap_boy + 1.0:
		_kitap_boy = _panel.size.y
		_layout.call_deferred()


## Alttaki tuş satırı; menü açıkken kola ya da klavyeye geçilince yenilenir
var _tus_yazi: Label


func _tus_yaz(kol: bool) -> void:
	if not is_instance_valid(_tus_yazi):
		return
	if mode == "main":
		_tus_yazi.text = "▲▼ + A · B: " + tr("UI_MENU_KEYS").get_slice(": ", 1) if kol else tr("UI_MENU_KEYS")
	else:
		var zipla := "" if kol else " · " + GameState.pad_text(tr("UI_TUS_ZIPLA"))      # kolun satırında "A: zıpla" zaten yazıyor
		_tus_yazi.text = GameState.tus_satiri("UI_CONTROLS") + zipla + " · " + GameState.pad_text(tr("UI_KACIN_TUS"))
	_layout.call_deferred()


## Kolda uzun sayfa kaydırma: sağ çubuk her listede; içinde odaklanacak düğmesi olmayan listede (yan görevler, başarımlar)
## sol çubuk ve D-pad de (odak yalnız "Geri"de duruyor, liste hiç kaymıyordu)
func _process(delta: float) -> void:
	if not GameState.pad or not is_visible_in_tree():
		return
	var sag := Input.get_axis("look_up", "look_down")
	var sol := Input.get_axis("ui_up", "ui_down")
	if absf(sag) + absf(sol) < 0.2:
		return
	var od := get_viewport().gui_get_focus_owner()
	for sc: ScrollContainer in _box.find_children("*", "ScrollContainer", true, false):
		var v := sag if od != null and sc.is_ancestor_of(od) else (sag if absf(sag) > absf(sol) else sol)
		sc.scroll_vertical += int(round(v * 900.0 * minf(delta, 0.05)))


func _input(event: InputEvent) -> void:
	if _waiting_action != "" and event is InputEventKey and event.pressed and not event.echo:
		get_viewport().set_input_as_handled()
		var kc := (event as InputEventKey).physical_keycode
		if kc != KEY_ESCAPE:
			# Çakışma: tuş başka bir eyleme aitse iki eylem yer değiştirir (ikisi de aynı tuşa bağlı kalmasın)
			var old := _key_of(_waiting_action)
			var clash := ""
			for other in GameState.REBINDABLE:
				if other != _waiting_action and _key_of(other) == kc:
					clash = other
			GameState.rebind(_waiting_action, kc)
			if clash != "" and old != 0:
				GameState.rebind(clash, old)
			Audio.sfx("ui_confirm", -8.0)
			_quip("keys", "rebind")
			if clash != "":
				_waiting_action = ""
				show_keys()          # takas edilen eylemin düğmesi de yenilensin
				return
		if is_instance_valid(_waiting_button):
			_waiting_button.text = GameState.key_name(_waiting_action)
		_waiting_action = ""
		return
	if _waiting_action != "" and event is InputEventJoypadButton and event.pressed:
		# Klavye tuşu beklerken kol düğmesi: vazgeçilir (bekleyiş açık kalıp sonraki tuşu yutuyordu)
		get_viewport().set_input_as_handled()
		if is_instance_valid(_waiting_button):
			_waiting_button.text = GameState.key_name(_waiting_action)
		_waiting_action = ""
		return
	if event is InputEventJoypadButton and event.pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B and not _on_root:
		get_viewport().set_input_as_handled()
		_ses("geri")
		show_root()
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		if not _on_root:
			_ses("geri")
			show_root()
		elif mode == "pause":
			picked.emit("resume", 0)


# ---------------------------------------------------------------- yapı taşları

## Köşe için küçük, soluk "v0.99.112" etiketi (sağ alt; ana menü, duraklatma ve başlık ekranı). VERSION yoksa null.
static func version_label() -> Label:
	var v := GameState.version_text()
	if v == "":
		return null
	var l := Label.new()
	l.text = "v" + v
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", Color(1, 1, 1, 0.35))
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.grow_vertical = Control.GROW_DIRECTION_BEGIN
	l.offset_left = -14.0
	l.offset_right = -14.0
	l.offset_top = -10.0
	l.offset_bottom = -10.0
	return l


var _yana := false


func _clear(root: bool) -> void:
	_panel.modulate.a = 1.0      # kurulurken bırakılan bölümler sayfası (show_chapters)
	_on_root = root
	_yana = false
	_waiting_action = ""          # sayfa değişince bekleyen tuş atama iptal olur (sonraki tuş yanlış eyleme gitmesin)
	_waiting_button = null
	_compact = false
	_box.add_theme_constant_override("separation", 10)
	_cilt_en = 0.0
	if _cilt == null:
		(_panel.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(28)
	if root and _quips:
		_quips.hush()
	if is_instance_valid(_bant):
		_bant.queue_free()
	_bant = null
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()


func _label(text: String, size: int, color := C_CREAM, font: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_y", 2)
	if font != null:
		l.add_theme_font_override("font", font)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box.add_child(l)
	return l


var _kutular := {}            # aynı kutu bütün düğmelerde paylaşılır


func _style(bg: Color, border: Color) -> StyleBoxFlat:
	var a := [bg, border, _compact]
	if _kutular.has(a):
		return _kutular[a]
	var s := StyleBoxFlat.new()
	_kutular[a] = s
	s.bg_color = bg
	s.set_corner_radius_all(8)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 4 if _compact else 8
	s.content_margin_bottom = 4 if _compact else 8
	s.border_width_left = 4
	s.border_color = border
	return s


func _button(text: String, cb: Callable, enabled := true, parent: Control = null, size := -1) -> Button:
	if size < 0:
		size = 20 if _compact else 24
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(420, 0)
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", C_CREAM)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_focus_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.3))
	b.add_theme_stylebox_override("normal", _style(Color(1, 1, 1, 0.05), Color(0, 0, 0, 0)))
	b.add_theme_stylebox_override("hover", _style(Color(1, 1, 1, 0.14), C_ACCENT))
	b.add_theme_stylebox_override("focus", _style(Color(1, 1, 1, 0.14), C_ACCENT))
	b.add_theme_stylebox_override("pressed", _style(Color(1.0, 0.82, 0.35, 0.25), C_ACCENT))
	b.add_theme_stylebox_override("disabled", _style(Color(1, 1, 1, 0.02), Color(0, 0, 0, 0)))
	b.disabled = not enabled
	b.pressed.connect(func():
		_ses("sec")
		cb.call())
	b.mouse_entered.connect(func():
		if not b.disabled:
			b.grab_focus())
	b.focus_entered.connect(func(): _ses("gez"))
	(parent if parent != null else _box).add_child(b)
	return b


## Duraklatmada yerin kendi menü sesi (Tema.ses); ana menü şimdilik eski sesiyle
func _ses(olay: String) -> void:
	if _cilt != null:
		Tema.ses(olay)
	else:
		Audio.sfx(Tema.ESKI_SES[olay][0], Tema.ESKI_SES[olay][1])


func _spacer(h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	_box.add_child(c)


## İlk satır odaklanınca liste birkaç piksel kayıp başlığın altında kesiliyordu
func _basa_sar(sc: ScrollContainer) -> void:
	for i in 3:
		await get_tree().process_frame
		if not is_instance_valid(sc) or not sc.is_inside_tree():
			return
	sc.scroll_vertical = 0


func _finish_page() -> void:
	_layout.call_deferred()
	# Kaydırılan liste varsa odak önce onun ilk denetimine gider (ayarlarda en alttaki "Geri" değil)
	for sc in _box.find_children("*", "ScrollContainer", false, false):
		for f in (sc as Node).find_children("*", "Control", true, false):
			var fc := f as Control
			if fc.focus_mode != Control.FOCUS_NONE and fc.is_visible_in_tree() \
					and not (fc is BaseButton and (fc as BaseButton).disabled):
				fc.grab_focus.call_deferred()
				_basa_sar(sc as ScrollContainer)
				return
	for c in _box.get_children():
		if c is Button and not (c as Button).disabled:
			(c as Button).grab_focus.call_deferred()
			return


## Sonsuz Kuşatma: taraf seçimi (0 = Bizans, 1 = Osmanlı) ve rekorlar.
func show_arena() -> void:
	_clear(false)      # alt sayfa: Esc ve koldaki B "Geri" gibi çalışır
	_label(tr("UI_MENU_ARENA"), 36, C_ACCENT, title_font)
	_spacer(6)
	_button(tr("UI_MENU_ARENA_B") + "   ·   " + tr("UI_ARENA_BEST") % int(GameState.stats.get("arena_best_B", 0)), func(): picked.emit("arena", 0))
	_button(tr("UI_MENU_ARENA_O") + "   ·   " + tr("UI_ARENA_BEST") % int(GameState.stats.get("arena_best_O", 0)), func(): picked.emit("arena", 1))
	_spacer(6)
	_label(GameState.pad_text(tr("UI_DUEL_HINT")), 14, C_DIM)
	_button(tr("UI_MENU_BACK"), show_root)
	_finish_page()


## Bölüm adı; dal bölümlerinde (chapter10b gibi) sahne adından.
static func chapter_title(n: int, scene := "") -> String:
	var keys: Array = ["UI_CH%d_TITLE" % n, "UI_CH%dA_TITLE" % n, "UI_CH%dO_TITLE" % n]
	var base := scene.get_file().get_basename()
	if base.begins_with("chapter") and not base.trim_prefix("chapter").is_valid_int():
		keys.push_front("UI_CH%s_TITLE" % base.trim_prefix("chapter").to_upper())
	for k in keys:
		var t: String = String(TranslationServer.translate(k))
		if t != k:
			# "BÖLÜM 9 — TEKLİFLER" → "Teklifler"
			if "—" in t:
				t = t.split("—")[-1].strip_edges()
			return BolumSirasi.baslik(t)      # tire ve büyük harf tek yerde: İngilizcede "The chrono-Matic" yazıyordu
	return GameState.display_no(n)


static func _time_text(sec: float) -> String:
	var m := int(sec / 60.0)
	return "%d:%02d" % [m / 60, m % 60]


# ---------------------------------------------------------------- sayfalar

func show_root() -> void:
	_clear(true)
	_compact = true
	_box.add_theme_constant_override("separation", 4)
	if _cilt == null:
		(_panel.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(16)
	var first_btn := -1       # düğme listesinin başladığı çocuk sırası (kaydırılan listeye taşınır)
	if mode == "main":
		var logo := TextureRect.new()
		logo.texture = load("res://assets/art/posters/fez.svg")
		logo.custom_minimum_size = Vector2(0, 64)
		logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT
		_box.add_child(logo)
		_label(tr("UI_TITLE"), 40, C_CREAM, title_font).autowrap_mode = TextServer.AUTOWRAP_OFF
		_spacer(4)
		first_btn = _box.get_child_count()
		if not _auto.is_empty():
			_button(tr("UI_MENU_CONTINUE") + "   ·   " + _kayit_yeri(_auto), func(): picked.emit("continue", 0))
		_button(tr("UI_MENU_NEW"), func():
			if _auto.is_empty():
				picked.emit("new", 0)
			else:
				_confirm(tr("UI_MENU_NEW_CONFIRM"), func(): picked.emit("new", 0)))
		_button(tr("UI_MENU_CHAPTERS"), func(): show_chapters(_auto), GameState.reached_chapters(_auto).size() > 1)
		_button(tr("UI_MENU_ARENA"), show_arena)
		# 0.99.137 (sahibi: "yarat yazmak zor, alternatif buton koy"): Yaratıcı Menüsü düğmesi (başlıkta "yarat" kodu da çalışır)
		_button(tr("UI_MENU_CREATOR"), func(): picked.emit("creator", 0))
		_button(tr("UI_MENU_LOAD"), func(): show_slots(false), _any_slot())
		_button(tr("UI_MENU_QUESTS") + "   ·   %d/%d" % [GameState.quests_ever.size(), Quests.LIST.size()], show_quests)
		_button(tr("UI_MENU_ACH") + "   ·   %d/%d" % [Achievements.unlocked_count(), Achievements.LIST.size()], show_achievements)
		_settings_row()
		_button(tr("UI_MENU_QUIT"), func(): picked.emit("quit", 0))
		_wrap_list(first_btn)
		_spacer(6)
		_label(tr("SPK_HIKMET") + ": " + tr(_hikmet_line()), 18, Color("ffc98a"))
		_tus_yazi = _label("", 14, C_DIM)
		_tus_yaz(GameState.pad)
		if GameState.guncelleyici != null:
			_bant = GameState.guncelleyici.bant()
			add_child(_bant)
	else:
		var yol := GameState.yol_gd()
		# Kayıtsız sahnede (Sonsuz Kuşatma, açılıştaki gedik) current_chapter 1'dir: garajın adı yazılmaz
		var kayitsiz := GameState.kayitsiz_sahne()
		var yer := chapter_title(GameState.current_chapter, _scene_of(GameState.run_data(), GameState.current_chapter))
		if kayitsiz == "arena":
			yer = tr("UI_ARENA_TITLE_" + str(GameState.flags.get("arena_side", "B")))
		elif kayitsiz != "" and get_tree().current_scene.has_meta("baslik"):      # Kum Havuzu'ndan yapılan bölüm kendi adını yazar
			yer = tr(str(get_tree().current_scene.get_meta("baslik")))
		elif kayitsiz == "chapter0":
			yer = tr("UI_CH0_PLACE").get_slice("\n", 0)
		elif kayitsiz != "":
			yer = ""
		if get_viewport().get_visible_rect().size.x >= 800.0:      # başlık ve bölüm adı açılmış kapağın içinde yazar
			_cilt_en = 1.0      # gerçek en _layout'ta sayfaya göre
			_cilt.yaz(tr("UI_PAUSE"), (yer + "\n" if yer != "" else "") + _time_text(GameState.play_time))
		else:
			_label(tr("UI_PAUSE"), 36, C_ACCENT, title_font)
			_label((yer + "   ·   " if yer != "" else "") + _time_text(GameState.play_time), 16, C_DIM)
		_spacer(2)
		first_btn = _box.get_child_count()
		_button(tr("UI_MENU_RESUME"), func(): picked.emit("resume", 0))
		_button(tr("UI_MENU_PHOTO").replace("F2", GameState.key_name("photo_mode")), func(): picked.emit("photo", 0))
		_button(tr("UI_MENU_BUG"), func(): picked.emit("bug", 0))
		var yolda: bool = yol.yolda()
		if yol.sema_no() > 0:      # açık dünya: sonucun kâğıdı ve şeması ekranı kaplamadı, burada durur
			_button(tr("UI_YOL_CHART"), show_sonuc)
		if yolda:
			var ikili := HBoxContainer.new()      # tek satır: yoldaki kök sayfa 720p'de "Çıkış"ı kırpmasın
			ikili.add_theme_constant_override("separation", 10)
			_box.add_child(ikili)
			for d: Array in [["UI_YOL_RESTART", "yol_bas"], ["UI_YOL_SKIP", "yol_gec"]]:
				var yb := _button(tr(d[0]), func(): picked.emit(d[1], 0), yol.gidilir(), ikili, 18)
				yb.custom_minimum_size = Vector2.ZERO
				yb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_button(_yol_yazi("UI_YOL_REPLAY", "UI_MENU_RESTART"), func(): _tekrar_sor(yol.biten_no(), show_root))
		else:
			_button(tr("UI_MENU_RESTART"), func():
				_confirm(tr("UI_MENU_RESTART_CONFIRM"), func(): picked.emit("restart", 0)))
		_button(tr("UI_MENU_CHAPTERS"), func(): show_chapters(GameState.run_data()), GameState.current_chapter > 1)
		if kayitsiz in ["", "chapter0"]:      # Sonsuz Kuşatma ve Kum Havuzu bölümü hikâye değildir: yuvaya boş koşu yazılıyordu
			_button(tr("UI_MENU_SAVE"), func(): show_slots(true), not GameState._saving_disabled())
		_button(tr("UI_MENU_LOAD"), func(): show_slots(false), _any_slot())
		_button(tr("UI_MENU_QUESTS") + "   ·   %d/%d" % [Quests.done_count(), Quests.LIST.size()], show_quests)
		_button(tr("UI_MENU_ACH") + "   ·   %d/%d" % [Achievements.unlocked_count(), Achievements.LIST.size()], show_achievements)
		_settings_row()
		# Bölüm bittiyse (akış şeması) çıkarken sıradaki bölüm kaydedilir: kaybolan bir şey yok, sorulmaz
		_button(tr("UI_MENU_MAIN"), func():
			if GameState.sema_bekliyor:
				picked.emit("main_menu", 0)
			else:
				_confirm("%s?\n%s" % [tr("UI_MENU_MAIN"), tr("UI_YOL_SAVE_NOTE")] if yolda else tr("UI_MENU_MAIN_CONFIRM"), func(): picked.emit("main_menu", 0)))
		_button(tr("UI_MENU_QUIT"), func():
			if GameState.sema_bekliyor or kayitsiz != "" or GameState.deneme_kosusu:
				picked.emit("quit", 0)
			else:
				_confirm("%s?\n%s" % [tr("UI_MENU_QUIT"), tr("UI_YOL_SAVE_NOTE" if yolda else "UI_MENU_SAVE_NOTE")], func(): picked.emit("quit", 0)))
		_wrap_list(first_btn)
		_spacer(4)
		_tus_yazi = _label("", 14, C_DIM)
		_tus_yazi.custom_minimum_size = Vector2(420, 0)
		_tus_yaz(GameState.pad)
	_finish_page()


## Kök sayfanın düğmelerini (çocuk sırası from'dan sona) kaydırılan bir listeye taşır. Sığıyorsa kaydırma çubuğu
## görünmez ve sayfa eskisi gibi durur; sığmazsa (çok büyük arayüz ölçeği) _layout listeyi kısaltır, odak kaydırır.
func _wrap_list(from: int) -> void:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	sc.set_meta("fit_list", true)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(list)
	var kids := _box.get_children().slice(from)
	for k in kids:
		_box.remove_child(k)
		list.add_child(k)
	_box.add_child(sc)
	_box.move_child(sc, from)


## "Ayarlar" ve yanında küçük "Künye" düğmesi tek satırda (kök sayfa 720p'de zaten uzun: bir satır daha eklenmesin).
func _settings_row() -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	_box.add_child(row)
	var ab := _button(tr("UI_MENU_SETTINGS"), show_settings, true, row)
	if _cilt != null:      # sayfa "Künye" kadar genişlemesin: iki düğme bir satıra sığar
		ab.custom_minimum_size.x = 260.0
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := _button(tr("UI_MENU_CREDITS"), show_credits, true, row, 18)
	b.custom_minimum_size = Vector2(0, 0)
	b.size_flags_vertical = Control.SIZE_FILL


static func _scene_of(data: Dictionary, n: int) -> String:
	if data.is_empty() or not (data["snapshots"] as Dictionary).has(n):
		return ""
	var snap: Dictionary = data["snapshots"][n]
	return _yol_sahnesi(n, String(snap.get("scene", "")), snap.get("outcomes", {}))


## 4 ve 6'nın iki yolu tek sahnededir (chapter4._ready, chapter6._ready): surların içi yolunda ad ve kapak sahne adının
## b'lisinden gelsin diye "chapter6b" döner ("Surların içi", ch6b.jpg). Açılacak dosya yolu değildir.
static func _yol_sahnesi(n: int, scene: String, outs: Dictionary) -> String:
	return BolumBilgisi.yol_sahnesi(scene if scene != "" else "chapter%d.tscn" % n, outs) if n in [4, 6] else scene


## Tanığın tarafı kayıttan ("" bilinmiyor): ana menüde GameState.flags boştur, Osmanlı kaydının bölümleri Bizans
## sırasıyla numaralanıyordu. Kaza rotasında evinin tarafı (Siege.home_side gibi).
static func _kayit_tarafi(data: Dictionary) -> String:
	var fl: Dictionary = (data.get("sonraki", {}) as Dictionary).get("flags", {})
	if fl.is_empty():
		var ulasilan := GameState.reached_chapters(data)
		fl = ((data.get("snapshots", {}) as Dictionary).get(ulasilan[-1], {}) as Dictionary).get("flags", {})
	var dt: Dictionary = fl.get("siege_detour", {})
	return str(dt.get("from", fl.get("siege_side", "")))


## Kayıt yüklenince açılacak bölümün adı (bölüm bitince çıkıldıysa sıradaki bölüm)
static func _kayit_yeri(d: Dictionary) -> String:
	var s: Dictionary = d.get("sonraki", {})
	if not s.is_empty():
		return chapter_title(int(s["chapter"]), _yol_sahnesi(int(s["chapter"]), String(s["path"]), s.get("outcomes", {})))
	var n := int(d["chapter"])
	return chapter_title(n, _scene_of(d, n))


func _any_slot() -> bool:
	for i in range(1, GameState.SLOTS + GameState.ONCEKI + 1):
		if not GameState.read_slot(i).is_empty():
			return true
	return false


## Ana menüde Hikmet'in cümlesi: son finale göre (CHAPTERS §10).
func _hikmet_line() -> String:
	match GameState.last_final:
		"":
			return "UI_MENU_H_MID" if not _auto.is_empty() else "UI_MENU_H_FIRST"
		"empty_desk", "two_neighbours":
			return "UI_MENU_H_T2"
		"another_year":
			return "UI_MENU_H_T3"
		"late_by_49_years":
			return "UI_MENU_H_T3_BACK"
		"time_repair":
			return "UI_MENU_H_N4"
		"night_shift":
			return "UI_MENU_H_T4"
		"sultans_repair":
			return "UI_MENU_H_W4"
		"red_button":
			return "UI_MENU_H_RED"
	return "UI_MENU_H_DONE"


func _confirm(text: String, yes: Callable) -> void:
	_clear(false)
	var l := _label(text, 22)
	l.custom_minimum_size = Vector2(460, 0)
	_spacer(8)
	_button(tr("UI_MENU_NO"), show_root)
	_button(tr("UI_MENU_YES"), yes)
	_finish_page()


## Yazısı tabloya girmemiş anahtarın yerine var olan en yakını
func _yol_yazi(anahtar: String, yedek: String) -> String:
	var t := tr(anahtar)
	return t if t != anahtar else tr(yedek)


## Biten görevi baştan oyna: önce sorulur ("Geri" ve "Hayır" gelinen sayfaya döner)
func _tekrar_sor(no: int, geri: Callable) -> void:
	_clear(false)
	var ad := chapter_title(no, _scene_of(GameState.run_data(), no))
	var l := _label(_yol_yazi("UI_YOL_REPLAY_CONFIRM", "UI_MENU_REWIND_CONFIRM").replace("%s", ad), 22)
	l.custom_minimum_size = Vector2(460, 0)
	_spacer(8)
	_button(tr("UI_MENU_NO"), geri)
	_button(tr("UI_MENU_YES"), func(): picked.emit("chapter", no))
	_finish_page()


## Açık dünya: son bölümün tutanak kâğıdı ve akış şeması. Görev bitince ekranı kaplamadılar; kâğıt üstte, şema altında
func show_sonuc() -> void:
	_clear(false)
	var yol := GameState.yol_gd()
	var no: int = yol.sema_no()
	_label(tr("UI_YOL_CHART"), 34, C_CREAM, title_font)
	var vs := get_viewport().get_visible_rect().size
	var en := minf(1120.0, vs.x - 110.0)
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.custom_minimum_size = Vector2(en, vs.y - 230.0)
	_box.add_child(sc)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 14)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(col)
	var hud := get_tree().get_first_node_in_group("hud") as CanvasLayer
	if hud != null and (GameState.flags.get("dossier", {}) as Dictionary).has(str(no)):
		var masa := Control.new()      # kâğıt hafif eğik durur: kap içinde eğim sıfırlanıyor
		col.add_child(masa)
		var kagit := BolumSirasi.kagit(hud, no)
		var damga := BolumSirasi.damga(hud)
		masa.add_child(kagit)
		masa.add_child(damga)
		kagit.reset_size()
		masa.custom_minimum_size.y = kagit.size.y + 34.0
		kagit.pivot_offset = kagit.size * 0.5
		kagit.position = Vector2((en - 14.0 - kagit.size.x) * 0.5, 17.0)
		kagit.rotation = -0.012
		damga.reset_size()
		BolumSirasi.damga_koy(damga, kagit)
		damga.modulate.a = 0.9
	var sema: Control = yol.saklanan_sema()
	if sema != null:
		sema.custom_minimum_size = Vector2(0, 600)
		sema.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		col.add_child(sema)
	var alt := HBoxContainer.new()
	alt.add_theme_constant_override("separation", 10)
	_box.add_child(alt)
	var geri := _button(tr("UI_MENU_BACK"), show_root, true, alt)
	_button(_yol_yazi("UI_YOL_REPLAY", "UI_MENU_RESTART"), func(): _tekrar_sor(no, show_sonuc), true, alt)
	_layout.call_deferred()
	geri.grab_focus.call_deferred()


const KARE_KART := 10      # bölümler sayfasında karede en çok bu kadar kart


## Bölümler: bu oyunda ulaşılan bölümler, kapaklarıyla. Seçilen bölümün başına dönülür.
func show_chapters(data: Dictionary) -> void:
	_clear(false)
	_label(tr("UI_MENU_CHAPTERS"), 34, C_CREAM, title_font)
	var note := _label(tr("UI_MENU_CHAPTERS_NOTE"), 16, C_DIM)
	var grid := GridContainer.new()
	# Büyük arayüz ölçeğinde ekran dar kalır: beş sütun iki yandan taşıyordu
	grid.columns = clampi(int((get_viewport().get_visible_rect().size.x - 110.0) / 212.0), 3, 5)
	note.custom_minimum_size = Vector2(grid.columns * 212 - 12, 0)
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	# Kuşatmada 40 karta çıkıyor: ızgara kaydırılır (_layout sığdırır), "Geri" hep altta görünür
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = true
	sc.set_meta("fit_list", true)
	sc.add_child(grid)
	_box.add_child(sc)
	var reached := GameState.reached_chapters(data)
	var taraf := _kayit_tarafi(data) if mode == "main" else ""
	var acik: Array = []      # açık kartlar: [ızgaradaki sıra, düğme]
	var list: Array[int] = []
	# Kuşatma (17–26) oynanış sırasında Bölüm 12'nin ardındadır; önce Büro önsözü (zamanın dışında, v0.99.6)
	for n in range(1, GameState.LATEST_CHAPTER + 1):
		list.append(n)
		# Ara Bölüm "Beyaz Havlu" (yalnız Bizans yolu): oynandıysa 8 ile 9 arasında
		if n == 8 and GameState.INTERLUDE_8Y in reached:
			list.append(GameState.INTERLUDE_8Y)
		if n == 12:
			if BolumSirasi.BUREAU in reached:
				list.append(BolumSirasi.BUREAU)
			for m: int in BolumSirasi.ORDER:
				if m in reached:
					list.append(m)
	for n in list:
		# Kuşatmada 40 kart: tek karede kurulunca sayfa takılıyordu, birkaç kareye yayılır (bu sırada pano görünmez, sıçramaz)
		if grid.get_child_count() > 0 and grid.get_child_count() % KARE_KART == 0:
			_panel.modulate.a = 0.0
			await get_tree().process_frame
			if not is_instance_valid(grid) or not grid.is_inside_tree() or grid.is_queued_for_deletion():
				return
		var open := n in reached
		var card := VBoxContainer.new()
		card.add_theme_constant_override("separation", 4)
		grid.add_child(card)
		var pic := TextureRect.new()
		pic.custom_minimum_size = Vector2(200, 112)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var path := "res://assets/art/covers/%s.jpg" % COVERS.get(n, "")
		var own := "res://assets/art/covers/ch%s.jpg" % _scene_of(data, n).get_file().get_basename().trim_prefix("chapter")
		if n != BolumSirasi.BUREAU and _scene_of(data, n) != "" and DosyaVar.var_mi(own):
			path = own
		if open and DosyaVar.var_mi(path):
			KapakResmi.koy(pic, path)
		else:
			var ph := GradientTexture2D.new()
			var g := Gradient.new()
			g.set_color(0, Color("2a2f3c") if open else Color("15171c"))
			g.set_color(1, Color("1a1d26") if open else Color("0e0f12"))
			if _cilt != null and not open:      # henüz yazılmamış yaprak: boş kâğıt, ortasında soluk gül
				g.set_color(0, Tema.renk("kagit").darkened(0.1))
				g.set_color(1, Tema.renk("kagit").darkened(0.2))
				pic.draw.connect(func():
					var gul := Tema.simge("satir_gul", 1.5)
					if gul != null:
						pic.draw_texture(gul, ((pic.size - gul.get_size()) * 0.5).round(), Color(1, 1, 1, 0.3)))
			ph.gradient = g
			pic.texture = ph
		if _cilt != null:
			pic.draw.connect(func(): Tema.cetvel(pic, Rect2(Vector2.ZERO, pic.size)))
		card.add_child(pic)
		var title := chapter_title(n, _scene_of(data, n))
		var sn := BolumSirasi.number_of(n, taraf)
		var b := _button(("%s  " % (str(sn) if sn > 0 else GameState.display_no(n))) + (title.get_slice(" (", 0) if open else "· · ·"), func():
			_confirm(tr("UI_MENU_REWIND_CONFIRM") % title, func(): picked.emit("chapter", n)), open, card, 14)
		b.custom_minimum_size = Vector2(200, 0)
		b.clip_text = true
		if open:
			acik.append([grid.get_child_count() - 1, b])
			# Kolla gelinen kartın kapağı da görünsün (fareyle gezerken liste oynamaz)
			b.focus_entered.connect(func():
				if not b.get_global_rect().has_point(b.get_global_mouse_position()):
					sc.ensure_control_visible(card))
		else:
			b.focus_mode = Control.FOCUS_NONE
	_spacer(6)
	var geri := _button(tr("UI_MENU_BACK"), show_root)
	_kart_komsulari(acik, grid.columns, geri)
	_layout.call_deferred()
	# Odak ulaşılan son bölümde: uzun listede oyuncu kaldığı yerden bakar
	var son: Button = acik[-1][1]
	son.grab_focus.call_deferred()
	for i in 3:
		await get_tree().process_frame
		if not is_instance_valid(sc) or not sc.is_inside_tree():
			return
		if i == 1 and _panel.modulate.a < 1.0:
			_layout()      # kartlar ayrı karelerde yerleşince üstteki not ikinci satıra inip panoyu uzatıyordu
			_panel.modulate.a = 1.0
	sc.ensure_control_visible(son.get_parent() as Control)


## Kol/ok tuşu: Godot'nun yakınlık araması kaydırılan ızgarada satır atlıyor. Yukarı ve aşağı en yakın dolu satıra, sağ ve
## sol sıradaki açık karta gider; en alttan "Geri"ye inilir.
func _kart_komsulari(acik: Array, sutun: int, geri: Button) -> void:
	for i in acik.size():
		var b: Button = acik[i][1]
		var yer: int = acik[i][0]
		var hedef := {"top": b, "bottom": geri, "left": acik[maxi(i - 1, 0)][1], "right": acik[mini(i + 1, acik.size() - 1)][1]}
		var en := {"top": 1 << 30, "bottom": 1 << 30}
		for o: Array in acik:
			var satir := int(o[0]) / sutun - yer / sutun
			if satir == 0:
				continue
			var yon := "bottom" if satir > 0 else "top"
			var uzak := absi(satir) * 100 + absi(int(o[0]) % sutun - yer % sutun)
			if uzak < int(en[yon]):
				en[yon] = uzak
				hedef[yon] = o[1]
		for yon: String in hedef:
			b.set("focus_neighbor_" + yon, b.get_path_to(hedef[yon]))
	geri.focus_neighbor_top = geri.get_path_to(acik[-1][1])
	for yon in ["bottom", "left", "right"]:
		geri.set("focus_neighbor_" + yon, NodePath("."))


## Kayıt yuvaları: kaydet (save = true) ya da yükle. Yüklemede yuvaların altında "↺" satırları: eski bir bölüme dönmeden
## (ya da başka kayıt yüklemeden) önceki oyunun kopyaları (GameState._onceki_yedekle).
func show_slots(save: bool, alt_yazi := "") -> void:
	_clear(false)
	_label(tr("UI_MENU_SAVE") if save else tr("UI_MENU_LOAD"), 34, C_CREAM, title_font)
	_label(tr("UI_YOL_SAVE_NOTE" if save and GameState.yol_gd().yolda() else "UI_MENU_SAVE_NOTE"), 16, C_DIM)
	for i in range(1, GameState.SLOTS + (0 if save else GameState.ONCEKI) + 1):
		var d := GameState.read_slot(i)
		if i > GameState.SLOTS and d.is_empty():
			continue
		var text := (tr("UI_MENU_SLOT") % i if i <= GameState.SLOTS else "↺") + "   ·   "
		if d.is_empty():
			text += tr("UI_MENU_SLOT_EMPTY")
		else:
			text += "%s   ·   %s   ·   %s" % [_kayit_yeri(d), str(d.get("date", "")).substr(0, 16).replace("T", " "), _time_text(float(d.get("play_time", 0.0)))]
		var slot := i
		if save:
			_button(text, func():
				var do_save := func():
					GameState.save_slot(slot)
					Audio.sfx("save", -6.0)
					Audio.sfx("stamp", -6.0)
					show_slots(true, tr("UI_MENU_SAVED"))
				if d.is_empty():
					do_save.call()
				else:
					_confirm(tr("UI_MENU_OVERWRITE"), do_save), true, null, 20)
		else:
			_button(text, func(): picked.emit("load", slot), not d.is_empty(), null, 20)
	_spacer(6)
	_button(tr("UI_MENU_BACK"), show_root)
	if alt_yazi != "":
		_label(alt_yazi, 18, C_ACCENT)      # sayfa kapanmadan önce: sonra eklenen yazı ölçülmeden yerleşiyor, panel ekranın altına taşıyordu
	_finish_page()


## Yan görevler: her eşyanın görevi, bu oyundaki ilerleme, daha önce tamamlananlar (★) ve selfie albümü.
func show_quests() -> void:
	_clear(false)
	_sustur()
	_label(tr("UI_MENU_QUESTS"), 34, C_CREAM, title_font)
	var in_run := mode == "pause"
	# İki sütun kart; uzun liste kaydırılır (720p'de de sığsın)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true      # kolla gezinirken odak kaydırılan listenin görünür alanına gelsin
	scroll.custom_minimum_size = Vector2(900, minf(get_viewport().get_visible_rect().size.y * 0.58, 560.0))
	_box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for id in Quests.LIST:
		var need := int(Quests.LIST[id]["need"])
		var got := Quests.progress_of(id) if in_run else 0
		var ever := GameState.quests_ever.has(id)
		var cell := VBoxContainer.new()
		cell.custom_minimum_size = Vector2(430, 0)
		cell.add_theme_constant_override("separation", 0)
		grid.add_child(cell)
		var head := Label.new()
		head.text = ("★ " if ever else "☆ ") + tr(Quests.title_key(id)) + "  ·  " + Quests.where_text(id) + \
			(("   %d/%d" % [mini(got, need), need]) if in_run else "")
		head.add_theme_font_size_override("font_size", 17)
		head.add_theme_color_override("font_color", Color("ffd24a") if ever else (C_ACCENT if got >= need else C_CREAM))
		head.custom_minimum_size = Vector2(430, 0)
		head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cell.add_child(head)
		var info := Label.new()
		info.text = tr(Quests.hint_key(id))
		info.add_theme_font_size_override("font_size", 14)
		info.add_theme_color_override("font_color", Color(C_CREAM, 0.72))
		info.custom_minimum_size = Vector2(430, 0)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cell.add_child(info)
	var pics := Quests.album()
	_spacer(6)
	if in_run:
		_label(tr("UI_TUT_MENU") % load("res://scripts/ui/tutanak.gd").kayitlar().size(), 18, C_ACCENT)
	_label(tr("UI_QUEST_ALBUM") % pics.size(), 20, C_CREAM)
	if pics.is_empty():
		_label(GameState.pad_text(tr("UI_QUEST_ALBUM_EMPTY")), 15, C_DIM)
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		_box.add_child(row)
		for path in pics.slice(0, 5):
			var t := TextureRect.new()
			KapakResmi.fotograf(t, path)
			t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			t.custom_minimum_size = Vector2(128, 80)
			row.add_child(t)
		_button(tr("UI_QUEST_ALBUM_OPEN"), func(): OS.shell_open(ProjectSettings.globalize_path(Quests.ALBUM_DIR)), true, null, 18)
	_spacer(6)
	_button(tr("UI_MENU_BACK"), show_root)
	_finish_page()


## Başarımlar: iki sütun kart; açılanlar altın, gizli ve kilitli olanlar "???".
func show_achievements() -> void:
	_clear(false)
	_sustur()
	_label(tr("UI_MENU_ACH") + "   %d/%d" % [Achievements.unlocked_count(), Achievements.LIST.size()], 34, C_CREAM, title_font)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true      # kolla gezinirken odak kaydırılan listenin görünür alanına gelsin
	scroll.custom_minimum_size = Vector2(900, minf(get_viewport().get_visible_rect().size.y * 0.62, 600.0))
	_box.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for a in Achievements.LIST:
		var id: String = a["id"]
		var got := GameState.achievements.has(id)
		var hidden: bool = a["secret"] and not got
		var cell := VBoxContainer.new()
		cell.custom_minimum_size = Vector2(430, 0)
		cell.add_theme_constant_override("separation", 0)
		grid.add_child(cell)
		var head := Label.new()
		head.text = ("◆ " if got else "◇ ") + ("???" if hidden else tr(Achievements.title_key(id)))
		head.add_theme_font_size_override("font_size", 17)
		head.add_theme_color_override("font_color", Color("ffcf4a") if got else C_CREAM)
		cell.add_child(head)
		var info := Label.new()
		info.text = tr("UI_ACH_SECRET") if hidden else tr(Achievements.desc_key(id))
		info.add_theme_font_size_override("font_size", 14)
		info.add_theme_color_override("font_color", Color(C_CREAM, 0.72))
		info.custom_minimum_size = Vector2(430, 0)
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cell.add_child(info)
	_spacer(6)
	_button(tr("UI_MENU_BACK"), show_root)
	_finish_page()


## Godot'nun MIT lisans bildirimi (motorun lisansı her dağıtımda gösterilmeli; hukuki metin çevrilmez).
const GODOT_MIT := "Copyright (c) 2014-present Godot Engine contributors (see AUTHORS.md).\n" + \
	"Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur.\n\n" + \
	"Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated " + \
	"documentation files (the \"Software\"), to deal in the Software without restriction, including without limitation " + \
	"the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to " + \
	"permit persons to whom the Software is furnished to do so, subject to the following conditions:\n\n" + \
	"The above copyright notice and this permission notice shall be included in all copies or substantial portions of " + \
	"the Software.\n\n" + \
	"THE SOFTWARE IS PROVIDED \"AS IS\", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO " + \
	"THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE " + \
	"AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF " + \
	"CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER " + \
	"DEALINGS IN THE SOFTWARE."


## Künye: oyun, motor (Godot, MIT), yazı tipleri, modeller, ses ve yapay zekâ notu (assets/CREDITS.md "Güncel durum").
## Kaydırılan liste; her paragraf odak alır, kolla aşağı inildikçe liste kayar (follow_focus). Esc / B geri döner.
func show_credits() -> void:
	_clear(false)
	_label(tr("UI_MENU_CREDITS"), 34, C_CREAM, title_font)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	scroll.custom_minimum_size = Vector2(760, minf(get_viewport().get_visible_rect().size.y * 0.62, 600.0))
	_box.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	var ver := GameState.version_text()
	_credit(col, tr("UI_TITLE") + ("   ·   v" + ver if ver != "" else ""), 24, C_ACCENT)
	_set_header(col, "UI_CREDITS_ENGINE")
	_credit(col, "Godot Engine (godotengine.org) · " + tr("UI_CREDITS_GODOT_USES"), 17, C_CREAM)
	_credit(col, GODOT_MIT, 12, C_DIM)
	_credit(col, tr("UI_CREDITS_GODOT_THIRD"), 15, C_CREAM)
	_set_header(col, "UI_CREDITS_FONTS")
	_credit(col, tr("UI_CREDITS_FONTS_TEXT"), 16, C_CREAM)
	_set_header(col, "UI_CREDITS_MODELS")
	_credit(col, tr("UI_CREDITS_MODELS_TEXT"), 16, C_CREAM)
	_set_header(col, "UI_CREDITS_AUDIO")
	_credit(col, tr("UI_CREDITS_AUDIO_TEXT"), 16, C_CREAM)
	_set_header(col, "UI_CREDITS_AI_HEAD")
	_credit(col, tr("UI_CREDITS_AI"), 16, C_CREAM)
	_spacer(6)
	_button(tr("UI_MENU_BACK"), show_root)
	_finish_page()


## Künye paragrafı: odak alabilir (kolla gezinirken liste kayar); odaktayken biraz parlar.
func _credit(col: VBoxContainer, text: String, size: int, color: Color) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(720, 0)
	l.focus_mode = Control.FOCUS_ALL
	l.focus_entered.connect(func(): l.modulate = Color(1.25, 1.25, 1.25))
	l.focus_exited.connect(func(): l.modulate = Color.WHITE)
	col.add_child(l)


func show_settings() -> void:
	_clear(false)
	_yana = true
	_label(tr("UI_MENU_SETTINGS"), 34, C_CREAM, title_font)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true      # kolla gezinirken odak kaydırılan listenin görünür alanına gelsin
	scroll.custom_minimum_size = Vector2(660, minf(get_viewport().get_visible_rect().size.y * 0.62, 600.0))
	_box.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(col)
	_set_header(col, "UI_SET_H_SOUND")
	_set_slider(col, "UI_SET_MASTER", "master", 0.0, 1.0, 0.05)
	_set_slider(col, "UI_SET_MUSIC", "music", 0.0, 1.0, 0.05)
	_set_slider(col, "UI_SET_SFX", "sfx", 0.0, 1.0, 0.05)
	_set_slider(col, "UI_SET_VOICE", "voice", 0.0, 1.0, 0.05)
	_set_slider(col, "UI_SET_VOICE_SPEED", "voice_speed", 0.8, 1.8, 0.05, "%d%%", 100.0)
	_set_header(col, "UI_SET_H_CONTROLS")
	_set_slider(col, "UI_SET_MOUSE", "mouse", 0.3, 2.5, 0.05)
	_set_slider(col, "UI_SET_PAD", "pad_sens", 0.3, 2.5, 0.05)
	_set_check(col, "UI_SET_INVERT", "invert_y")
	_button(tr("UI_SET_KEYS"), show_keys, true, col, 20).set_meta("tema_duz", true)
	_set_header(col, "UI_SET_H_DISPLAY")
	_set_check(col, "UI_SET_FULLSCREEN", "fullscreen")
	_set_check(col, "UI_SET_VSYNC", "vsync")
	_set_cycle(col, "UI_SET_QUALITY", "quality", ["UI_SET_Q0", "UI_SET_Q1", "UI_SET_Q2", "UI_SET_Q3"])
	var note := Label.new()
	note.text = tr("UI_SET_QUALITY_NOTE")
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", C_DIM)
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.custom_minimum_size = Vector2(620, 0)
	col.add_child(note)
	_set_slider(col, "UI_SET_UI_SCALE", "ui_scale", 0.7, 1.25, 0.05, "%d%%", 100.0)      # kutular, yazılar ve menüler birlikte
	_set_slider(col, "UI_SET_FOV", "fov", 60.0, 100.0, 1.0, "%d°")
	_set_slider(col, "UI_SET_FX", "fx", 0.0, 1.0, 0.25, "%d%%", 100.0)
	_set_cycle(col, "UI_SET_DIFF", "difficulty", ["UI_SET_DIFF0", "UI_SET_DIFF1", "UI_SET_DIFF2"])
	_set_slider(col, "UI_SET_SUBS", "subs", 0.8, 1.6, 0.05, "%d%%", 100.0)
	_set_check(col, "UI_SET_MARKERS", "markers")
	_set_check(col, "UI_SET_MINIMAP", "minimap")
	_set_check(col, "UI_SET_YOL", "yol")
	_set_check(col, "UI_SET_AUTO_ADV", "auto_advance")
	_set_check(col, "UI_SET_TIMED", "timed_choices")
	_set_check(col, "UI_SET_FPS", "fps")
	_set_header(col, "UI_SET_H_A11Y")
	_set_check(col, "UI_SET_SWAY", "sway")
	_set_check(col, "UI_SET_MOVE_CAM", "hareket_kamera")      # HareketHis.AYAR (koşu/iniş kamera efektleri)
	_set_check(col, "UI_SET_TOGGLE", "toggle_hold")
	_set_slider(col, "UI_SET_REACT", "react", 1.0, 2.0, 0.25, "%d%%", 100.0)
	_set_slider(col, "UI_SET_READ", "read_time", 1.0, 2.5, 0.25, "%d%%", 100.0)
	# 0.99.137: "Yeni karakter modelleri" anahtarı kalktı (yeni modeller her zaman açık; GDeri.acik)
	# Oyun testi (isteğe bağlı): bölüm sonu anketi ve yerel test günlüğü; veri bilgisayarda kalır
	_set_header(col, "UI_SET_H_PLAYTEST")
	_set_check(col, "UI_SET_PLAYTEST", "playtest")
	var pnote := Label.new()
	pnote.text = tr("UI_SET_PLAYTEST_NOTE")
	pnote.add_theme_font_size_override("font_size", 13)
	pnote.add_theme_color_override("font_color", C_DIM)
	pnote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pnote.custom_minimum_size = Vector2(620, 0)
	col.add_child(pnote)
	_button(tr("UI_SET_PLAYTEST_OPEN"), GameState.playtest_folder, true, col, 20).set_meta("tema_duz", true)
	_set_check(col, "UI_GUNC_AYAR", Guncelleyici.AYAR)
	_set_header(col, "UI_SET_H_LANG")
	_button(tr("UI_SET_LANG"), func():
		GameState.toggle_locale()
		show_settings()
		_quip("lang", TranslationServer.get_locale()), true, col, 20).set_meta("tema_duz", true)
	_spacer(6)
	_button(tr("UI_MENU_BACK"), show_root)
	_finish_page()
	# Ayarlar ilk kez açılınca Tolga hep, sonra arada bir laf atar
	if not _opened_settings or randf() < 0.25:
		_quip("open", true)
	_opened_settings = true


## Geniş sayfada (yan görevler, başarımlar) Tolga'nın kutusu "Geri" düğmesinin üstüne biniyordu
func _sustur() -> void:
	if is_instance_valid(_quips):
		_quips.hush()


## Bir ayar değişti: Tolga yorum yapar (kaydırıcıda bırakınca, düğmede hemen; art arda değişikliklerde sonuncusuna)
func _quip(key: String, value: Variant) -> void:
	if not Hazirlik.hepsi():
		# Oyun yeni açıldı, Tolga'nın yüzü ve sesi arkada hazırlanıyor: hazır olunca, ayarlar hâlâ açıksa son lafını söyler
		var ilk := _laf.is_empty()
		_laf = [key, value]
		if ilk:
			while is_inside_tree() and not Hazirlik.hepsi():
				await get_tree().process_frame
			var l := _laf
			_laf = []
			if is_inside_tree() and _yana:
				_quip(l[0], l[1])
		return
	if _quips == null or not is_instance_valid(_quips):
		_quips_kur()
	_quips.setting_changed(key, value)


var _laf: Array = []


func _set_header(col: VBoxContainer, key: String) -> void:
	var l := Label.new()
	l.text = tr(key)
	l.add_theme_font_size_override("font_size", 22)
	l.add_theme_color_override("font_color", Color("ffd24a"))
	if title_font:
		l.add_theme_font_override("font", title_font)
	col.add_child(l)


func _set_row(col: VBoxContainer, key: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	var l := Label.new()
	l.text = tr(key)
	l.custom_minimum_size = Vector2(270, 0)
	l.add_theme_font_size_override("font_size", 19)
	l.add_theme_color_override("font_color", C_CREAM)
	row.add_child(l)
	return row


## Kaydırıcı; fmt verilirse yanında değer yazar (mul: gösterim çarpanı).
func _set_slider(col: VBoxContainer, label_key: String, key: String, lo: float, hi: float, step: float, fmt := "", mul := 1.0) -> void:
	var row := _set_row(col, label_key)
	var s := HSlider.new()
	s.min_value = lo
	s.max_value = hi
	s.step = step
	s.value = float(GameState.settings[key])
	s.custom_minimum_size = Vector2(240, 28)
	s.focus_entered.connect(func(): Audio.sfx("ui_select", -16.0))
	row.add_child(s)
	var v := Label.new()
	v.add_theme_font_size_override("font_size", 16)
	v.add_theme_color_override("font_color", C_DIM)
	v.custom_minimum_size = Vector2(64, 0)
	v.text = fmt % int(round(s.value * mul)) if fmt != "" else ""
	row.add_child(v)
	s.value_changed.connect(func(x: float):
		GameState.set_setting(key, x)
		if fmt != "":
			v.text = fmt % int(round(x * mul))
		if key == "sfx":
			Audio.sfx("ui_select", -6.0)
		_quip(key, x))


func _set_check(col: VBoxContainer, label_key: String, key: String) -> void:
	var c := CheckButton.new()
	c.text = tr(label_key).replace("F3", GameState.key_name("fps_toggle"))      # atanmış tuş
	c.add_theme_font_size_override("font_size", 19)
	c.add_theme_color_override("font_color", C_CREAM)
	c.button_pressed = bool(GameState.settings[key])
	c.toggled.connect(func(on: bool):
		GameState.set_setting(key, on)
		_quip(key, on))
	col.add_child(c)


## Seçenekler arasında dönen düğme (grafik kalitesi).
func _set_cycle(col: VBoxContainer, label_key: String, key: String, opts: Array) -> void:
	var row := _set_row(col, label_key)
	var b := Button.new()
	b.add_theme_font_size_override("font_size", 19)
	b.custom_minimum_size = Vector2(240, 36)
	b.text = tr(opts[int(GameState.settings[key])])
	b.pressed.connect(func():
		var n := (int(GameState.settings[key]) + 1) % opts.size()
		GameState.set_setting(key, n)
		b.text = tr(opts[n])
		Audio.sfx("ui_confirm", -8.0)
		_quip(key, n))
	row.add_child(b)


## Tuş atama sayfası: her eylemin birincil tuşu; tıkla, sonra yeni tuşa bas (Esc vazgeçer).
var _waiting_action := ""
var _waiting_button: Button


## Eylemin (ilk) klavye tuşu; yoksa 0.
func _key_of(action: String) -> int:
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			return (ev as InputEventKey).physical_keycode
	return 0


func show_keys() -> void:
	_clear(false)
	_label(tr("UI_SET_KEYS"), 34, C_CREAM, title_font)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true      # kolla gezinirken odak kaydırılan listenin görünür alanına gelsin
	scroll.custom_minimum_size = Vector2(620, minf(get_viewport().get_visible_rect().size.y * 0.56, 540.0))
	_box.add_child(scroll)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	scroll.add_child(col)
	var pay := Control.new()      # ilk satırın odak çerçevesi listenin üst kenarında kesiliyordu
	pay.custom_minimum_size.y = 2.0
	col.add_child(pay)
	for action in GameState.REBINDABLE:
		var row := _set_row(col, "UI_ACT_" + String(action).to_upper())
		var b := Button.new()
		b.add_theme_font_size_override("font_size", 18)
		b.custom_minimum_size = Vector2(220, 34)
		b.text = GameState.key_name(action)
		b.pressed.connect(func():
			_waiting_action = action
			_waiting_button = b
			b.text = tr("UI_SET_PRESS_KEY"))
		row.add_child(b)
	var hint := Label.new()
	hint.text = tr("UI_SET_KEYS_HINT")
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", C_DIM)
	_box.add_child(hint)
	_button(tr("UI_SET_KEYS_RESET"), func():
		GameState.reset_keys()
		show_keys()
		_quip("keys", "reset"), true, null, 18)
	_button(tr("UI_MENU_BACK"), show_settings)
	_finish_page()
