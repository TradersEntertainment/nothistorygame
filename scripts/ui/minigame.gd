class_name MiniGame
extends Control
## Mini oyunların tabanı: ekranı dolduran süslü çerçeve, üstte başlık ve durum, solda ev sahibinin portresi ve
## konuşma balonu (say), altta tuş rozetleri (keys), ortada oyunun çizim alanı (area). Bitince finished(score, won).
## Oyuncu (Player._start_minigame) donar, fare görünür; oyun bitince sonuç repliği gelir.
## Başlatma: seviyede Props.interactable(..., "mg:<id>", ...) ve Player bu önekli kimliği kendisi yakalar.

signal finished(score: int, won: bool)

const C_PANEL := Color(0.075, 0.06, 0.05, 0.96)
const C_CREAM := Color("f2e6c9")
const C_ACCENT := Color("6ff2c8")
const C_GOLD := Color("ffd24a")
const C_DIM := Color(1, 1, 1, 0.6)
const C_FRAME := Color("c9a24a")
const C_INK := Color("2a1c12")
const C_RED := Color("e0503a")

var title_font: Font
## Ev sahibi (SPK_*): solda canlı portresi (PortraitStudio: konuşan kafa, ağzı sesle oynar) ve konuşma balonu.
## Boşsa çizim alanı tüm genişliği alır.
var host_speaker := ""
## Asci 44: oyun dünyanın içinde geçer (kendi kamerası): koyu kâğıt, çerçeve ve portre kartı yok, alan bütün ekran
var sahnede := false
## Altta kart sırası olan oyunlarda altyazı ve seçenekler bu kadar yukarı kayar (Hud.alt_pay)
var alt_pay := 0.0
var _studio: PortraitStudio
var panel: Control             # çerçeve (başlık, alan, rozetler bunun içinde)
var area: Control              # oyunun çizim alanı
var _bg: Control
var _bubble: Label
var _bubble_box: PanelContainer
var _host_img: TextureRect
var _status: Label
var _chips: HBoxContainer
var _big: Label
var _tail: Control
var _voice: AudioStreamPlayer
var _records: Control
var _record_rows: Array = []
var _card: Control
var _big_tw: Tween
var _done := false
var _time := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	var vs := get_viewport().get_visible_rect().size
	_bg = Control.new()
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg.draw.connect(_draw_bg)
	add_child(_bg)
	var m := clampf(vs.x * 0.018, 10.0, 26.0)
	panel = Control.new()
	panel.position = Vector2(m, m)
	panel.size = vs - Vector2(m, m) * 2.0
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.draw.connect(_draw_frame)
	add_child(panel)
	var side_w := 0.0
	if host_speaker != "" and not sahnede:
		side_w = clampf(panel.size.x * 0.21, 170.0, 270.0)
		_build_host(side_w)
	area = Control.new()
	area.position = Vector2(side_w + (40.0 if side_w > 0.0 else 26.0), 78)
	area.size = Vector2(panel.size.x - area.position.x - 26.0, panel.size.y - 78.0 - 62.0)
	area.clip_contents = true
	if sahnede:
		area.position = -panel.position
		area.size = vs
	panel.add_child(area)
	_status = Label.new()
	_status.add_theme_font_size_override("font_size", 20)
	_status.add_theme_color_override("font_color", C_GOLD)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_status.position = Vector2(panel.size.x * 0.45, 24)
	_status.size = Vector2(panel.size.x * 0.55 - 28.0, 32)
	panel.add_child(_status)
	_chips = HBoxContainer.new()
	_chips.add_theme_constant_override("separation", 14)
	_chips.position = Vector2(26, panel.size.y - 48)
	_chips.size = Vector2(panel.size.x - 52, 34)
	_chips.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(_chips)
	_cikis = _rozet_satiri(CIKIS, "UI_CH7_LEAVE")
	panel.add_child(_cikis)
	_cikis_yer()
	_big = Label.new()
	_big.add_theme_font_size_override("font_size", 46)
	_big.add_theme_color_override("font_color", C_GOLD)
	_big.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_big.add_theme_constant_override("outline_size", 10)
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_big.size = Vector2(area.size.x, 80)
	_big.position = Vector2(0, area.size.y * (0.17 if sahnede else 0.3))
	_big.pivot_offset = _big.size * 0.5
	_big.modulate.a = 0.0
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(_big)
	setup()
	area.draw.connect(_kart_denetle)      # oyunun kendi çiziminden sonra çalışır
	add_to_group("mini_oyun")
	GameState.pad_changed.connect(_pad_degisti)
	var h := get_tree().get_first_node_in_group("hud")
	if h and alt_pay > 0.0:
		h.set("alt_pay", alt_pay)
	if title_font:
		_big.add_theme_font_override("font", title_font)
	area.move_child(_big, area.get_child_count() - 1)


# ---------------------------------------------------------------- vazgeçme

## Dört oyunda da ortak çıkış: durum yazısının altında "Q · Vazgeç" (kolda Select). Açılan yan oyundan bitirmeden çıkılamıyordu.
## Oyun bitip "E · Devam" gelince satır kalkar. Esc duraklatma menüsünde kalır.
const CIKIS := "Q"
var _cikis: HBoxContainer
var vazgecti := false             # oyuncu yarıda bıraktı


func _cikis_yer() -> void:
	if _cikis:
		_cikis.reset_size()
		_cikis.position = Vector2(panel.size.x - 28.0 - _cikis.get_combined_minimum_size().x, 58.0)


func _input(e: InputEvent) -> void:
	if _done or _time < 0.4 or _cikis == null or not _cikis.visible or not e.is_action_pressed("quit"):
		return
	get_viewport().set_input_as_handled()
	vazgec()


func vazgec() -> void:
	vazgecti = true
	Audio.sfx("ui_select", -12.0, 0.8)
	var s := _simdiye_dek()
	_sahne_topla()
	finish(s[0], s[1])


## Alt sınıf: yarıda bırakana o ana dek kazandığı sayılır [puan, kazandı]
func _simdiye_dek() -> Array:
	return [0, false]


func _physics_process(delta: float) -> void:
	_time += delta
	if _bg:
		_bg.queue_redraw()


## Alt sınıf: arayüzü kurar.
func setup() -> void:
	pass


# ---------------------------------------------------------------- çerçeve

func _build_host(w: float) -> void:
	var card := Control.new()
	card.position = Vector2(26, 78)
	card.size = Vector2(w, panel.size.y - 78.0 - 62.0)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.draw.connect(func():
		var r := Rect2(Vector2.ZERO, Vector2(w, w * 1.02))
		card.draw_rect(r, Color(0.16, 0.11, 0.08))
		# Kemer: portrenin üstünde sivri kemer süsü
		var pts := PackedVector2Array()
		for i in 17:
			var a := PI + PI * i / 16.0
			pts.append(Vector2(w * 0.5 + cos(a) * w * 0.5, w * 0.36 + sin(a) * w * 0.3))
		card.draw_polyline(pts, C_FRAME.darkened(0.2), 2.0)
		card.draw_rect(r.grow(-3), C_FRAME, false, 2.0)
		card.draw_rect(r.grow(1), C_FRAME.darkened(0.5), false, 1.0)
		var font := title_font if title_font else ThemeDB.fallback_font
		card.draw_string(font, Vector2(0, w * 1.02 + 30), tr(host_speaker), HORIZONTAL_ALIGNMENT_CENTER, w, 22, C_CREAM)
		var y := w * 1.02 + 40
		card.draw_line(Vector2(w * 0.2, y), Vector2(w * 0.8, y), C_FRAME.darkened(0.3), 1.5)
		_diamond(card, Vector2(w * 0.5, y), 5.0, C_FRAME))
	panel.add_child(card)
	_host_img = TextureRect.new()
	_host_img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_host_img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_host_img.position = Vector2(6, 6)
	_host_img.size = Vector2(w - 12, w * 1.02 - 12)
	_host_img.pivot_offset = _host_img.size * Vector2(0.5, 1.0)
	if not GameState.autotest:
		_studio = PortraitStudio.new()
		add_child(_studio)
		if _studio.show_for(host_speaker, Hud.SPEAKER_COLORS.get(host_speaker, C_FRAME), false, get_viewport()):
			_host_img.texture = _studio.get_texture()
	card.add_child(_host_img)
	_bubble_box = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f4ead2")
	sb.set_corner_radius_all(12)
	sb.border_color = C_FRAME.darkened(0.25)
	sb.set_border_width_all(2)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	_bubble_box.add_theme_stylebox_override("panel", sb)
	_bubble_box.position = Vector2(0, w * 1.02 + 56)
	_bubble_box.size = Vector2(w, 10)
	_bubble_box.custom_minimum_size = Vector2(w, 0)
	_bubble_box.pivot_offset = Vector2(w * 0.5, 0)
	card.add_child(_bubble_box)
	_bubble = Label.new()
	_bubble.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_bubble.add_theme_font_size_override("font_size", 16 if card.size.y > 420 else 14)
	_bubble.add_theme_color_override("font_color", C_INK)
	_bubble.custom_minimum_size = Vector2(w - 24, 0)
	_bubble_box.add_child(_bubble)
	_bubble_box.visible = false
	# Balonun kuyruğu (portreye doğru); PanelContainer çocuklarını yerleştirdiği için karta eklenir
	_tail = Control.new()
	_tail.position = _bubble_box.position + Vector2(w * 0.5 - 10, -10)
	_tail.visible = false
	_tail.draw.connect(func():
		_tail.draw_colored_polygon(PackedVector2Array([Vector2(0, 12), Vector2(10, 0), Vector2(20, 12)]), Color("f4ead2"))
		_tail.draw_polyline(PackedVector2Array([Vector2(0, 11), Vector2(10, 0), Vector2(20, 11)]), C_FRAME.darkened(0.25), 2.0))
	card.add_child(_tail)
	# Kartın altı: rekorlar kutusu (records ile doldurulur)
	_records = Control.new()
	_records.size = Vector2(w, 0)
	_records.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_records.draw.connect(_draw_records)
	card.add_child(_records)
	_card = card


## Ev sahibinin konuşma balonu (çeviri anahtarı ya da düz metin). Portre hafifçe zıplar.
func say(text: String) -> void:
	if _balon:
		_say_sahne(text)
		return
	if _bubble == null:
		return
	_bubble.text = tr(text)
	Hud._audit(host_speaker, text)
	# Seslendirme varsa balonla birlikte çalar (Hud.voice_stream: o anki dilin dosyası)
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	var vs := hud.voice_stream(text) if hud else null
	if vs:
		if _voice == null:
			_voice = AudioStreamPlayer.new()
			_voice.bus = "Voice" if AudioServer.get_bus_index("Voice") >= 0 else "Master"
			add_child(_voice)
		_voice.stream = vs
		_voice.pitch_scale = GameState.voice_speed()
		_voice.play()
	_bubble_box.visible = true
	_tail.visible = true
	_bubble_box.reset_size()
	_bubble_box.scale = Vector2(0.92, 0.92)
	var tw := create_tween().set_parallel()
	tw.tween_property(_bubble_box, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if _host_img:
		_host_img.scale = Vector2(1.0, 0.96)
		tw.tween_property(_host_img, "scale", Vector2.ONE, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Portre kartının altındaki rekorlar kutusu: [["En iyi puan", "82"], ...]
func records(rows: Array) -> void:
	if _records == null:
		return
	_record_rows = rows
	var h := 44.0 + rows.size() * 26.0
	_records.size = Vector2(_card.size.x, h)
	_records.position = Vector2(0, _card.size.y - h)
	_records.queue_redraw()


func _draw_records() -> void:
	if _record_rows.is_empty():
		return
	var r := Rect2(Vector2.ZERO, _records.size)
	_records.draw_rect(r, Color(0.16, 0.11, 0.08, 0.9))
	_records.draw_rect(r.grow(-3), C_FRAME.darkened(0.3), false, 1.5)
	var font := ThemeDB.fallback_font
	var tf := title_font if title_font else font
	_records.draw_string(tf, Vector2(0, 26), tr("MG_RECORDS"), HORIZONTAL_ALIGNMENT_CENTER, r.size.x, 17, C_GOLD)
	for i in _record_rows.size():
		var y := 54.0 + i * 26.0
		var row: Array = _record_rows[i]
		_diamond(_records, Vector2(16, y - 5), 4.0, C_FRAME)
		_records.draw_string(font, Vector2(28, y), tr(str(row[0])), HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 90, 15, C_CREAM)
		_records.draw_string(font, Vector2(0, y), str(row[1]), HORIZONTAL_ALIGNMENT_RIGHT, r.size.x - 14, 16, C_ACCENT)


## Sağ üstteki durum yazısı (puan, fiyat, sıra...).
func status(text: String) -> void:
	_status.text = text


## Alttaki tuş rozetleri: [["1", "Leblebi"], ["E", "Devam"], ...]
var _tuslar: Array = []


## Oyuncu oyunun ortasında kola (ya da klavyeye) geçerse rozetler yenilenir
func _pad_degisti(_on: bool) -> void:
	keys(_tuslar)


func keys(list: Array) -> void:
	_tuslar = list
	Hud.bosalt(_chips)
	for k in list:
		_chips.add_child(_rozet_satiri(str(k[0]), str(k[1])))
	if _cikis:
		_cikis.visible = not list.any(func(k: Array) -> bool: return str(k[0]) == "E")      # bitti: E kapatır
		((_cikis.get_child(0) as Node).get_child(0) as Label).text = _tus_adi(CIKIS)
		_cikis_yer()


func _tus_adi(k: String) -> String:
	if k == CIKIS:
		return "Select" if GameState.pad else k
	var t := tr(GameState.key_hint(k))
	if not GameState.pad and k != "E":      # WASD, Boşluk, Shift atanabilir; "E: devam" sabit (advance)
		t = GameState.pad_text(t)
	return t


## Tuş rozeti ve yanında ne yaptığı
func _rozet_satiri(tus: String, yazi: String) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 6)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kp := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_FRAME
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 1
	sb.content_margin_bottom = 1
	sb.shadow_color = Color(0, 0, 0, 0.5)
	sb.shadow_offset = Vector2(0, 2)
	sb.shadow_size = 1
	kp.add_theme_stylebox_override("panel", sb)
	var kl := Label.new()
	kl.text = _tus_adi(tus)
	kl.add_theme_font_size_override("font_size", 16)
	kl.add_theme_color_override("font_color", C_INK)
	kp.add_child(kl)
	h.add_child(kp)
	var tl := Label.new()
	tl.text = tr(yazi).get_slice(" (", 0) if GameState.pad else tr(yazi)      # kolda "(ya da fare)" yazılmaz
	tl.add_theme_font_size_override("font_size", 16)
	tl.add_theme_color_override("font_color", C_CREAM)
	if sahnede:
		tl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
		tl.add_theme_constant_override("outline_size", 6)
	h.add_child(tl)
	return h


## Alanın ortasında büyük, sönen yazı (TAM KIVAMINDA!, İsabet!...).
func big(text: String, color := C_GOLD) -> void:
	_big.text = tr(text)
	_big.add_theme_color_override("font_color", color)
	_big.modulate.a = 1.0
	_big.scale = Vector2(0.6, 0.6)
	if _big_tw:
		_big_tw.kill()
	_big_tw = create_tween()
	_big_tw.tween_property(_big, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_big_tw.tween_interval(0.5)
	_big_tw.tween_property(_big, "modulate:a", 0.0, 0.35)


func heading(text: String) -> void:
	var boy := 32
	var ust := 16.0
	if sahnede:
		# Dünyanın içinde oynananlarda üst ortada cetvel var: başlık onun soluna sığar. "Yer · Oyun" iki satıra ayrılır.
		var yf: Font = title_font if title_font else ThemeDB.fallback_font
		var i := text.find(" · ")
		if i > 0:
			var yer := text_label(text.substr(0, i), 18, C_GOLD, panel)
			yer.position = Vector2(28, 10)
			yer.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.85))
			yer.add_theme_constant_override("outline_size", 6)
			text = text.substr(i + 3)
			ust = 30.0
		boy = _sigan(yf, text, 30, panel.size.x * 0.225)
	var l := text_label(text, boy, C_CREAM, panel)
	if sahnede:
		l.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.85))
		l.add_theme_constant_override("outline_size", 7)
	if title_font:
		l.add_theme_font_override("font", title_font)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.position = Vector2(28, ust)


## Eski yardım satırı: artık tuş rozetleri kullanılıyor; metin rozet satırının üstünde küçük yazı olarak kalır.
func footer(text: String) -> Label:
	var l := text_label(text, 13, C_DIM, panel)
	l.position = Vector2(26, panel.size.y - 70)
	l.size = Vector2(panel.size.x - 52, 20)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	return l


func text_label(text: String, size: int, color: Color, parent: Control = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	(parent if parent else area).add_child(l)
	return l


func finish(score: int, won: bool) -> void:
	if _done:
		return
	_done = true
	finished.emit(score, won)


# ---------------------------------------------------------------- dünyanın içinde (sahnede = true)

var _kok: Node3D                  # oyunun dünyadaki parçaları (bitince silinir)
var _cam: Camera3D                # oyunun kendi kamerası (yoksa oyuncununki)
var _eski_cam: Camera3D
var _gizli: Array = []
var _hud_gizli: Array = []
var _konusma_t := 0.0
var _balon: PanelContainer
var _balon_y: Label
var _el_geri := false


## Elde tutulan eşya ve boş sağ el oyun süresince iner (kart ve göstergelerin altından yarım el görünüyordu)
func _el_indir(pl: Player) -> void:
	_el_geri = pl._hand_shown
	pl.show_remote(false)
	pl.stow_hands(true)


func _el_kaldir(pl: Player) -> void:
	pl.stow_hands(false)
	if _el_geri:
		pl.show_remote(true)


## Bölümün göstergeleri (hedef, küçük harita, çanta) oyun bitene dek görünmez; seçim ve altyazı kutusuna dokunulmaz
func _hud_sus(hud: Node) -> void:
	_on_ac()
	if hud == null:
		return
	for c in hud.get_children():
		if c is CanvasItem and c != self and (c as CanvasItem).visible and not c in [hud.get("_choice_box"), hud.get("_sub_box")]:
			(c as CanvasItem).visible = false
			if not c in _hud_gizli:
				_hud_gizli.append(c)


## Oyunun önü açık kalır (her karede): elde tutulan tespit makinesi iner (kartların arkasından beyaz kutu çıkıyordu),
## kamerayla iş arasına giren yaya geçene dek görünmez (börklü yeniçeri kepçenin önünde duruyordu).
var _on_gizli: Array = []
var _on_yayasiz := true      # false: yayaya dokunma (okçuluk: Hasan ve talimdekiler zaten kenarda)


func _on_ac() -> void:
	if _kok == null or not is_inside_tree():
		return
	var pl := get_tree().get_first_node_in_group("player") as Player
	if pl and pl._cam and is_instance_valid(pl._cam) and pl._cam.visible:
		_gizle(pl._cam)
	if not _on_yayasiz or Engine.get_process_frames() % 5 != 0:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var ileri := (-cam.global_basis.z * Vector3(1, 0, 1)).normalized()
	for grup in ["persons", "soldiers", "persons_hikmet"]:
		for n: Node3D in get_tree().get_nodes_in_group(grup):
			var gizli := n in _on_gizli
			if not gizli and (not n.visible or _kok.is_ancestor_of(n) or n == get("_kisi")):
				continue
			var v := (n.global_position - cam.global_position) * Vector3(1, 0, 1)
			var u := v.dot(ileri)
			var yan := (v - ileri * u).length()
			var pay := 0.35 if gizli else 0.0
			var onde := u > -0.45 - pay and u < 1.6 + pay and yan < 0.55 + maxf(u, 0.0) * 0.45 + pay and absf(n.global_position.y - cam.global_position.y) < 3.4
			if onde and not gizli:
				_gizle(n)
				_on_gizli.append(n)
			elif gizli and not onde:
				n.visible = true
				_on_gizli.erase(n)
				_gizli.erase(n)


func _gizle(n: Node3D) -> void:
	if n.visible:
		n.visible = false
		_gizli.append(n)


func _sahne_topla() -> void:
	if _cam and is_instance_valid(_eski_cam):
		_eski_cam.current = true
	for n in _gizli:
		if is_instance_valid(n):
			n.visible = true
	for n in _hud_gizli:
		if is_instance_valid(n):
			n.visible = true
	_gizli.clear()
	_on_gizli.clear()
	_hud_gizli.clear()
	if is_instance_valid(_kok):
		_kok.queue_free()
	_kok = null


func _exit_tree() -> void:
	var h := get_tree().get_first_node_in_group("hud")
	if h:
		h.set("alt_pay", 0.0)
	_sahne_topla()


func _balon_kur() -> void:
	_balon = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f4ead2")
	sb.set_corner_radius_all(12)
	sb.border_color = C_FRAME.darkened(0.25)
	sb.set_border_width_all(2)
	sb.set_content_margin_all(11)
	sb.shadow_color = Color(0, 0, 0, 0.3)
	sb.shadow_size = 6
	_balon.add_theme_stylebox_override("panel", sb)
	_balon_y = Label.new()
	_balon_y.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_balon_y.add_theme_font_size_override("font_size", 18)
	_balon_y.add_theme_color_override("font_color", C_INK)
	_balon_y.custom_minimum_size = Vector2(clampf(area.size.x * 0.21, 200.0, 330.0), 0)
	_balon.add_child(_balon_y)
	_balon.visible = false
	area.add_child(_balon)


func _say_sahne(text: String) -> void:
	_balon_y.text = tr(text)
	_balon.reset_size()
	_konusma_t = 1.6 + _balon_y.text.length() * 0.055
	Hud._audit(host_speaker, text)
	var hud := get_tree().get_first_node_in_group("hud") as Hud
	var vs := hud.voice_stream(text) if hud else null
	if vs:
		if _voice == null:
			_voice = AudioStreamPlayer.new()
			_voice.bus = "Voice" if AudioServer.get_bus_index("Voice") >= 0 else "Master"
			add_child(_voice)
		_voice.stream = vs
		_voice.pitch_scale = GameState.voice_speed()
		_voice.play()


## Konuşma balonu kişinin başının yanında durur; kişi kadrajın dışındaysa kenara yapışır. Ağız sesle oynar.
func _balon_yer(kim: Node3D, hep := false) -> void:
	var ses := _voice != null and _voice.playing
	if kim and "talking" in kim:
		kim.set("talking", ses)
	_balon.visible = _balon_y.text != "" and (_konusma_t > 0.0 or ses or hep)
	if not _balon.visible or kim == null:
		return
	var cam := _cam if _cam else get_viewport().get_camera_3d()
	var bas := kim.global_position + Vector3(0, 1.62, 0)
	var ek := Vector2(area.size.x, area.size.y * 0.3)
	if cam and not cam.is_position_behind(bas):
		ek = cam.unproject_position(bas)
	elif cam and cam.global_basis.x.dot(bas - cam.global_position) < 0.0:
		ek.x = 0.0
	var yan := ek.x + 74.0
	if yan + _balon.size.x > area.size.x - 14.0 and ek.x - 74.0 - _balon.size.x > 10.0:
		yan = ek.x - 74.0 - _balon.size.x          # sağda yer yoksa başın soluna (yüzünü örtmesin)
	_balon.position = Vector2(clampf(yan, 10.0, area.size.x - _balon.size.x - 14.0), clampf(ek.y - _balon.size.y * 0.5, 66.0, area.size.y * 0.5))


func _yazi(f: Font, p: Vector2, t: String, boy: int, c: Color, en := -1.0, hiza := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	area.draw_string_outline(f, p, t, hiza, en, boy, maxi(4, boy / 4), Color(0.05, 0.03, 0.02, 0.85 * c.a))
	area.draw_string(f, p, t, hiza, en, boy, c)


func _rozet(c: Vector2, t: String, col: Color, parla := 0.0, en := 38.0) -> void:
	t = GameState.key_hint(t)      # kolda rakam yerine kol düğmesi
	var r := Rect2(c - Vector2(en, 36) * 0.5, Vector2(en, 36))
	area.draw_style_box(_kutu(Color(0.09, 0.06, 0.04, 0.9).lerp(col, parla * 0.7), col, 8), r)
	area.draw_string(ThemeDB.fallback_font, r.position + Vector2(0, 26), t, HORIZONTAL_ALIGNMENT_CENTER, en, 21, C_CREAM)


func _kutu(zemin: Color, kenar: Color, yari: int, kal := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = zemin
	sb.border_color = kenar
	sb.set_border_width_all(kal)
	sb.set_corner_radius_all(yari)
	return sb


## Üst ve alt kenar karartması: yazılar gökyüzünde de okunsun
func _kenar_golge() -> void:
	var s := area.size
	for k: Array in [[0.0, 120.0, 0.6], [s.y, s.y - 130.0, 0.85]]:
		var c0 := Color(0.04, 0.025, 0.015, k[2])
		var c1 := Color(c0, 0.0)
		area.draw_polygon(PackedVector2Array([Vector2(0, k[0]), Vector2(s.x, k[0]), Vector2(s.x, k[1]), Vector2(0, k[1])]), PackedColorArray([c0, c0, c1, c1]))


## Üst ortada puan şeridi: dolan bar, kazanma eşiği çizgisi, solda puan
func puan_seridi(f: Font, tf: Font, oran: float, esik: float, puan: String, esik_yazi: String, sag := "") -> void:
	var s := area.size
	var en := minf(s.x * 0.34, 460.0)
	var x := (s.x - en) * 0.5
	area.draw_style_box(_kutu(Color(0.06, 0.04, 0.03, 0.72), C_FRAME.darkened(0.2), 10), Rect2(x, 14, en, 24))
	var ilk := clampf(oran, 0.0, 1.0)
	if ilk > 0.02:
		area.draw_style_box(_kutu(Color("e07a2a").lerp(C_GOLD, ilk), Color(0, 0, 0, 0), 8, 0), Rect2(x + 3, 17, (en - 6) * ilk, 18))
	var es := x + 3 + (en - 6) * esik
	area.draw_line(Vector2(es, 11), Vector2(es, 41), C_CREAM, 3.0)
	_yazi(f, Vector2(es - 40, 58), esik_yazi, 15, C_CREAM, 80.0)
	_yazi(tf, Vector2(x - 96, 38), puan, 32, C_GOLD, 86.0, HORIZONTAL_ALIGNMENT_RIGHT)
	if sag != "":
		_yazi(f, Vector2(x + en + 14, 33), sag, 17, C_CREAM, 100.0, HORIZONTAL_ALIGNMENT_LEFT)


## Bitiş kartı açıkken konuşan biri varsa altyazı kartın üstüne çıkar (kart repliği örtüyordu); kart gidince iner
var _kart_var := false
var _kart_acik := false


func _kart_denetle() -> void:
	if _kart_var != _kart_acik:
		_kart_acik = _kart_var
		var h := get_tree().get_first_node_in_group("hud")
		if h:
			h.set_deferred("alt_pay", maxf(alt_pay, 302.0) if _kart_acik else alt_pay)
	_kart_var = false


## Bütün mini oyunların bitiş kartı: parşömen, büyük sayı, üç yıldız, özet ve rekor. t: karttan beri geçen süre
func sonuc_karti(f: Font, tf: Font, t: float, baslik: String, sayi: String, iyi: bool, yildiz: int, ozet: String, rekor := "", yeni := false) -> void:
	_kart_var = true
	var s := area.size
	var k := clampf(t / 0.3, 0.0, 1.0)
	k = 1.0 - pow(1.0 - k, 3.0)
	var en := 420.0
	var boy := 250.0
	var r := Rect2(Vector2(s.x * 0.5 - en * 0.5, s.y - 92.0 - boy * k), Vector2(en, boy))
	var kg := _kutu(Color("efe2c2"), Color("b8904a"), 10, 3)
	kg.shadow_color = Color(0, 0, 0, 0.45)
	kg.shadow_size = 14
	area.draw_style_box(kg, r)
	area.draw_rect(r.grow(-9), Color("b8904a"), false, 1.5)
	area.draw_string(tf, r.position + Vector2(0, 44), baslik, HORIZONTAL_ALIGNMENT_CENTER, en, _sigan(tf, baslik, 24, en - 30.0), C_INK)
	area.draw_string(tf, r.position + Vector2(0, 118), sayi, HORIZONTAL_ALIGNMENT_CENTER, en, _sigan(tf, sayi, 66, en - 30.0), Color("a86a12") if iyi else Color("9a3a28"))
	for i in 3:
		var a := clampf((t - 0.75 - i * 0.18) / 0.2, 0.0, 1.0)
		var c := r.position + Vector2(en * 0.5 + (i - 1) * 46.0, 152)
		_star(area, c, 15.0, Color("cdb98c"))
		if i < yildiz and a > 0.0:
			_star(area, c, 15.0 + 9.0 * (1.0 - a), Color("d8902a"))
	area.draw_string(f, r.position + Vector2(0, 198), ozet, HORIZONTAL_ALIGNMENT_CENTER, en, _sigan(f, ozet, 17, en - 30.0), Color("5a3a22"))
	if rekor != "" and (not yeni or t > 1.2):
		area.draw_string(f, r.position + Vector2(0, 226), rekor, HORIZONTAL_ALIGNMENT_CENTER, en, 18 if yeni else 15, Color("b8402e") if yeni else Color("7a5a3a"))


## Yazının verilen ene sığan boyu
static func _sigan(f: Font, t: String, boy: int, en: float) -> int:
	while boy > 11 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > en:
		boy -= 1
	return boy


## Yazıları açık zeminde okutur (durum satırı, tuş rozetleri sahnenin üstünde)
func _sahne_yazi() -> void:
	_status.add_theme_color_override("font_color", C_CREAM)
	_status.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.85))
	_status.add_theme_constant_override("outline_size", 7)


# ---------------------------------------------------------------- çizim yardımcıları

func _draw_bg() -> void:
	if sahnede:
		return
	var s := _bg.size
	_bg.draw_rect(Rect2(Vector2.ZERO, s), Color(0.02, 0.015, 0.01, 0.72))


func _draw_frame() -> void:
	if sahnede:
		return
	var s := panel.size
	var r := Rect2(Vector2.ZERO, s)
	panel.draw_rect(r, C_PANEL)
	# Silik geometrik desen: sekiz köşeli yıldızlar
	var step := 64.0
	var col := Color(C_FRAME, 0.05)
	var y := 32.0
	while y < s.y:
		var x := 32.0 + (step * 0.5 if int(y / step) % 2 == 1 else 0.0)
		while x < s.x:
			_star(panel, Vector2(x, y), 14.0, col)
			x += step
		y += step
	# Başlık bandı
	panel.draw_rect(Rect2(0, 0, s.x, 64), Color(0.2, 0.12, 0.07, 0.9))
	panel.draw_line(Vector2(14, 64), Vector2(s.x - 14, 64), C_FRAME.darkened(0.2), 2.0)
	# Çift altın kenar ve köşe gülleri
	panel.draw_rect(r.grow(-4), C_FRAME, false, 3.0)
	panel.draw_rect(r.grow(-10), C_FRAME.darkened(0.45), false, 1.5)
	for c in [Vector2(10, 10), Vector2(s.x - 10, 10), Vector2(10, s.y - 10), Vector2(s.x - 10, s.y - 10)]:
		_star(panel, c, 12.0, C_FRAME)
		panel.draw_circle(c, 4.0, C_INK)
	# Alt rozet bandı
	panel.draw_rect(Rect2(14, s.y - 56, s.x - 28, 44), Color(0, 0, 0, 0.25))


static func _star(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	for k in 2:
		var pts := PackedVector2Array()
		for i in 4:
			var a := k * PI / 4.0 + i * PI / 2.0
			pts.append(c + Vector2(cos(a), sin(a)) * r)
		ci.draw_colored_polygon(pts, col)


static func _diamond(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), col)


## Yumuşak dikey geçiş (üst → alt renk).
static func vgrad(ci: CanvasItem, r: Rect2, top: Color, bottom: Color, bands := 24) -> void:
	var h := r.size.y / bands
	for i in bands:
		ci.draw_rect(Rect2(r.position.x, r.position.y + i * h, r.size.x, h + 1.0), top.lerp(bottom, i / float(bands - 1)))


## Elips (doldurulmuş ya da çizgi).
static func ellipse(ci: CanvasItem, c: Vector2, rx: float, ry: float, col: Color, filled := true, width := 2.0, seg := 36) -> void:
	var pts := PackedVector2Array()
	for i in seg + (1 if not filled else 0):
		var a := TAU * i / seg
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	if filled:
		ci.draw_colored_polygon(pts, col)
	else:
		ci.draw_polyline(pts, col, width, true)


## Parlak taş/boncuk: gölge, gövde, parıltı.
static func gem(ci: CanvasItem, c: Vector2, r: float, col: Color) -> void:
	ci.draw_circle(c + Vector2(1.5, 2.0), r, Color(0, 0, 0, 0.35))
	ci.draw_circle(c, r, col.darkened(0.25))
	ci.draw_circle(c - Vector2(r, r) * 0.15, r * 0.8, col)
	ci.draw_circle(c - Vector2(r, r) * 0.38, r * 0.3, Color(1, 1, 1, 0.7))


## Malzeme simgeleri (kazan oyunu ve tarif kartları): 0 leblebi, 1 soğan, 2 et, 3 baharat, 4 pirinç, 5 karabiber.
static func ingredient(ci: CanvasItem, kind: int, c: Vector2, r: float) -> void:
	match kind:
		0:
			for o in [Vector2(-0.45, 0.2), Vector2(0.45, 0.2), Vector2(0, -0.35), Vector2(0.0, 0.55)]:
				gem(ci, c + o * r, r * 0.46, Color("e8c078"))
		1:
			ellipse(ci, c + Vector2(0, r * 0.15), r * 0.8, r * 0.75, Color("9a4a8a"))
			ellipse(ci, c + Vector2(-r * 0.2, r * 0.05), r * 0.35, r * 0.5, Color("c878b8"))
			ci.draw_line(c + Vector2(0, -r * 0.55), c + Vector2(-r * 0.2, -r * 1.05), Color("6aa84a"), 3.0)
			ci.draw_line(c + Vector2(0, -r * 0.55), c + Vector2(r * 0.25, -r * 1.0), Color("6aa84a"), 3.0)
		2:
			ci.draw_line(c + Vector2(r * 0.3, r * 0.3), c + Vector2(r * 0.9, r * 0.9), Color("f0e8d8"), r * 0.28)
			ci.draw_circle(c + Vector2(r * 0.95, r * 0.8), r * 0.18, Color("f0e8d8"))
			ci.draw_circle(c + Vector2(r * 0.8, r * 0.95), r * 0.18, Color("f0e8d8"))
			ellipse(ci, c - Vector2(r * 0.15, r * 0.15), r * 0.75, r * 0.6, Color("b8402e"))
			ellipse(ci, c - Vector2(r * 0.35, r * 0.35), r * 0.3, r * 0.2, Color("d86a50"))
		3:
			ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 0.7, r * 0.9), c + Vector2(r * 0.7, r * 0.9),
				c + Vector2(r * 0.5, -r * 0.4), c + Vector2(-r * 0.5, -r * 0.4)]), Color("8a6a3a"))
			ci.draw_line(c + Vector2(-r * 0.5, -r * 0.4), c + Vector2(r * 0.5, -r * 0.4), Color("4a3020"), 3.0)
			ellipse(ci, c + Vector2(0, -r * 0.55), r * 0.45, r * 0.25, Color("d8702a"))
			for o in [Vector2(-0.2, -0.65), Vector2(0.15, -0.6), Vector2(0.0, -0.75)]:
				ci.draw_circle(c + o * r, r * 0.08, Color("a84a1a"))
		4:
			ellipse(ci, c + Vector2(0, r * 0.3), r * 0.9, r * 0.5, Color("f4f0e4"))
			for o in [Vector2(-0.4, 0.0), Vector2(0.1, -0.15), Vector2(0.45, 0.1), Vector2(-0.1, 0.25)]:
				ellipse(ci, c + o * r, r * 0.16, r * 0.08, Color("ffffff"))
		5:      # karabiber (Asci 44: kırmızı acı biber 1453'te yoktu, Amerika'dan geldi)
			for o in [Vector2(-0.5, 0.35), Vector2(0.1, 0.5), Vector2(0.6, 0.25), Vector2(-0.25, -0.05), Vector2(0.3, -0.1), Vector2(0.0, -0.5), Vector2(-0.6, -0.35)]:
				gem(ci, c + o * r, r * 0.27, Color("6a5a4a"))


## Metni verilen genişliğe göre satırlara böler (draw_string ile çok satırlı yazı için).
static func wrap_text(text: String, font: Font, size: int, width: float) -> PackedStringArray:
	var out := PackedStringArray()
	var cur := ""
	for w in text.split(" "):
		var t := w if cur == "" else cur + " " + w
		if font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width and cur != "":
			out.append(cur)
			cur = w
		else:
			cur = t
	if cur != "":
		out.append(cur)
	return out
