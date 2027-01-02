class_name Hud
extends CanvasLayer
## Oyun arayüzü: altyazılar, seçimler, hedef, çanta, tuş takımı, telsiz,
## kırmızı düğme, fes görünümü, karartma, başlık kartları, akış şeması, duraklatma.
## Sahneyi yöneten betik (chapter1.gd) buradaki async fonksiyonları `await` ile çağırır.

const Bekle := preload("res://scripts/veri/bekle.gd")

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
signal _choice_made(index: int)
## Bir replik ekrana geldi (varyantı çözülmüş anahtar). Test ve görsel araçları dinler (tests/_tmp/line_shot.gd).
signal line_shown(key: String)

const C_PANEL := Color(0.065, 0.052, 0.042, 0.84)      # menü, mini oyun ve göstergelerle aynı sıcak koyu
## Ortadaki istemin ve sağ üstteki bildirimlerin en geniş hâli; uzun metin satıra bölünür (tests/ui_fit_check.gd).
const PROMPT_W := 860.0
const TOAST_W := 520.0
const TOAST_ORTA := 330.0      # bundan aşağıdaki bildirim istem satırıyla aynı hizada: dar yazılır
const TOAST_DAR := 262.0
const C_ACCENT := Color("6ff2c8")
const Konusmacilar := preload("res://scripts/veri/konusmacilar.gd")      # renk, mırıltı, yüz, tepki: konuşan herkes tek satırda
static var SPEAKER_COLORS := Konusmacilar.alan("renk")
static var VOICE := Konusmacilar.alan("ses")
const BolumBilgisi := preload("res://scripts/veri/bolum_bilgisi.gd")      # bölüm kapakları orada (KAPAK)
const TelsizYeri := preload("res://scripts/veri/telsiz_yeri.gd")          # telsizden konuşanın kartında arkasındaki yer


## Sahnenin kapağı ("" yok): veri/bolum_bilgisi.gd
static func kapak_adi(yol: String, sahne: Node = null) -> String:
	return BolumBilgisi.kapak(yol, sahne)


const STREET_EYE := preload("res://scripts/street_eye.gd")
var street_eye: Node
const FONT_TITLE := "res://assets/fonts/title.ttf"
const ART := "res://assets/art/"

var mumble: Mumble
var cover_override := ""
## Patlamadan sonra Tolga'nın portresi isli görünür (10B)
var tolga_soot := false
var _cover: TextureRect
var _cover_shade: TextureRect
var _title_font: Font
## Seslendirme: assets/audio/voice/<dil>/<ANAHTAR>.mp3 varsa mırıltının yerine çalınır.
var _voice: AudioStreamPlayer
var fez: FezOverlay
var bag_locked := false

var _crosshair: Control
var _prompt: Label
var _objective_box: PanelContainer
var _legend: HFlowContainer          # seçimli görevde renkli seçenek satırı (işaretlerle aynı renkler)
var _legend_key := ""
var marker: ObjectiveMarker
var minimap: MiniMap
var _world_map: WorldMap
var last_blackout_ms := -100000   # son tam kararma (sahne başı/geçişi) zamanı
var cinematic := false
var marker_in_cinematic := false    # sinematik HUD'da da hedef işareti (Bölüm 16: tavuk; çanta ve imleç yok ama hedef var)
var _objective: Label
var _sub_box: PanelContainer
var _sub_speaker: Label
var _sub_text: Label
var _sub_hint: Label
var _choice_box: VBoxContainer
var _choice_timer: ColorRect
var _bag_box: PanelContainer
var _bag_list: VBoxContainer
var _bag_strip: HBoxContainer
var _held := 0
var _held_label: Label
var _held_kal := 0.0      # "Elde: …" satırının ekranda kalacağı süre
var _signal_box: HBoxContainer
var _signal_bars: Array[ColorRect] = []
var _red_bar: Panel
var _red_label: Label
var _red_box: Panel
var _keypad_box: PanelContainer
var _keypad_display: Label
var _keypad_value := ""
var _keypad_baslik: Label
var _keypad_ipucu: Label      # yalnız eldeki aygıtın tuşları (klavye ya da kol)
var _keypad_active := false
var _fade: ColorRect
var _card: VBoxContainer
var _menu: GameMenu
var _controls: Label
var _bark_id := 0
var _portrait: TextureRect
var _live: LivePortrait
var _studio: PortraitStudio      # konuşan sahnede yoksa canlı kopyası (oyuncunun kendisi, telsiz, uzak ses)
var _radio_mat: ShaderMaterial   # telsizden konuşanın kartında parazit ve tarama çizgileri
var _qte: Label
var _chase_box: VBoxContainer
var _chase_bar: ColorRect
var _underwater: ColorRect
var meters: NihatMeters


## HUD duraklatmada da çalışır (PROCESS_MODE_ALWAYS); tween'ler menü açıkken dursun diye TWEEN_PAUSE_STOP.
func _tw() -> Tween:
	return create_tween().set_pause_mode(Tween.TWEEN_PAUSE_STOP)


## Duraklatma kapanan karede basılan tuş (menüyü kapatan Enter/A) arkadaki repliği ilerletmesin.
var _unpaused_frame := -1


func _pressed(action: String) -> bool:
	var ok := Input.is_action_just_pressed(action) and Engine.get_process_frames() != _unpaused_frame
	if ok and action == "advance":
		tus.gecti()      # konuşmayı geçen basış (ve hemen ardındaki) etkileşim başlatmaz
	return ok


## E / Space / sol tık şu an konuşmanın mı işin mi (tus_sahibi.gd'nin başındaki açıklama)
const TUS := preload("res://scripts/ui/tus_sahibi.gd")
var tus := TUS.new(self)
## Bölüm, ekranda istem göstermeden konuşma sürerken E ile iş yaptırıyorsa açar (E o sürede altyazıyı geçmez)
var konusurken_is := false
## Kart ya da daktilo yazısı bir basış bekliyor: o basış arkadaki işi başlatmaz
var kart_bekliyor := false
var _ipucu_sayfa := ""


## Kaçış çubuğu, tuş uyarısı ya da ritim göstergesi ekranda: oyuncuyu donduran bakışlar (Player.acele) o sırada açılmaz
func sureli_an() -> bool:
	if _qte.visible or (_chase_box.visible and _chase_kacis):
		return true
	for m in get_tree().get_nodes_in_group("ritim_olcer"):
		if m.enabled:
			return true
	return false


func mini_oyun_acik() -> bool:
	for c in get_children():
		if c is MiniGame and not c.is_queued_for_deletion():
			return true
	return false


## Altyazının köşesindeki "E / Boşluk / Tık: devam": o an işin olan tuş yazılmaz
func _devam_yazisi() -> String:
	var t := GameState.tr_pad("UI_CONTINUE")
	if GameState.pad:
		return t.replace("A:", "X:") if tus.bosluk == TUS.IS and tus.e != TUS.IS else t
	var p := t.split(" / ")
	if p.size() == 3:
		if tus.bosluk == TUS.IS:
			p.remove_at(1)
		if tus.e == TUS.IS:
			p.remove_at(0)
	return " / ".join(p)


func devam_yenile() -> void:
	if _sub_hint != null and _sub_hint.text != "":
		_sub_hint.text = _devam_yazisi() + _ipucu_sayfa


func _ready() -> void:
	_start_snaps()
	GameState.pad_changed.connect(_on_pad_changed)
	# İnatçı oyuncu (Stubborn): testte yalnız kaos botuyla (düz yolu yürüyen bot duvara sürtünüp söz açmasın)
	if not GameState.autotest or GameState.has_node("Chaos"):
		add_child(Stubborn.new(self))
	# Sokak gözü (scripts/street_eye.gd): tuhaflık yapınca çevredekiler bakar, döner, söylenir; sokaktakilerle konuşma
	street_eye = STREET_EYE.new()
	street_eye.set("hud", self)
	add_child(street_eye)
	if GameState.pace:
		_pace_t0 = Time.get_ticks_msec() / 1000.0
		var pt := Timer.new()
		pt.wait_time = 0.1
		pt.autostart = true
		pt.timeout.connect(_pace_tick)
		add_child(pt)
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group("hud")
	# Sahne kurulduktan sonra (açılış kararmasında) uzak küçük parçaları ayıkla: Props.cull_small
	get_tree().create_timer(0.25, true).timeout.connect(func():
		var sc := get_tree().current_scene if is_inside_tree() else null
		if sc:
			var t0 := Time.get_ticks_usec()
			var c := Props.cull_small(sc, int(GameState.settings.get("quality", 2)))
			Nature.kisi_bosalt(sc)
			if OS.get_environment("RINFO") != "":
				print("CULLSMALL scene=%s changed=%d %.1fms" % [sc.name, c, (Time.get_ticks_usec() - t0) / 1000.0]))
	GameState.bag_changed.connect(_on_bag_changed)
	if GameState.autotest:
		var at := Timer.new()
		at.wait_time = 0.5
		at.autostart = true
		at.timeout.connect(_crowd_audit)
		at.timeout.connect(_ground_audit.bind(40))
		add_child(at)
		if OS.get_environment("GIRISIM") != "0":
			var gi: Node = load("res://scripts/ui/girisim.gd").new()      # kişi–eşya, kişi–kişi iç içe geçme (çizilen ağa bakar)
			gi.hud = self
			add_child(gi)
		_denetim17()
	if not OS.get_environment("ELDENET") in ["", "0"]:
		var ed: Node = load("res://scripts/npc/el_denet.gd").new()      # el, eşya, gövde ölçüsü (varsayılan kapalı)
		ed.hud = self
		add_child(ed)
	# Yeni sahne kuruldu: önceki sahneden kalan duraklatma ya da geçiş durumu taşınmasın
	if not LoadingScreen.kapsam_acik():       # G19: bölüm ortası kurulum sürerken bayrak inmez
		GameState.changing = false
	GameState.cikista_kaydet = ""
	get_tree().paused = false
	# Vaka Dosyası'ndan bir finale gitmek için dönüldüyse bölüm başında hedefi hatırlat
	if not GameState.review_goal.is_empty() and not GameState.autotest:
		get_tree().create_timer(4.0, false).timeout.connect(_show_review_goal)
	# Olay yan görevleri (bayraklar): saniyede bir kontrol
	var qt := Timer.new()
	qt.wait_time = 1.0
	qt.autostart = true
	qt.process_mode = Node.PROCESS_MODE_PAUSABLE
	qt.timeout.connect(func():
		for id in Quests.check_events():
			quest_update(id, "", true)
		var new_ach := Achievements.check()
		if new_ach.size() > 3:   # eski oyuncu güncellemeyle birçoğunu birden açar: tek özet rozet
			_toast(tr("UI_ACH_MANY") % new_ach.size(), Color("ffcf4a"), 5.0)
		else:
			for aid in new_ach:
				achievement_toast(aid))
	add_child(qt)
	_apply_fonts()
	Tema.sahne(self)      # kutular bölümün geçtiği yerin eşyası: Osmanlı kâğıdı, Bizans parşömeni… (ui/tema.gd)
	mumble = Mumble.new()
	mumble.bus = "Voice"
	add_child(mumble)
	_voice = AudioStreamPlayer.new()
	_voice.bus = "Voice"
	add_child(_voice)

	# Kenarlarda hafif karartma (bütün sahnelerde)
	var vig := ColorRect.new()
	vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = load("res://assets/shaders/vignette.gdshader")
	vig.material = vm
	add_child(vig)

	fez = FezOverlay.new()
	fez.visible = false
	add_child(fez)

	# 0.99.139: nişangâh yuvarlak küçük nokta (ince koyu kenarlı: açık zeminde de görünür). Kare beyaz nokta karelerde
	# karakterin göğsünde "beyaz kare" gibi duruyordu (17e); altyazı açıkken ve kare çekiminde saydamlaşır (_process).
	# İstem çıkınca halkaya açılır: E'ye basılabilecek bir şeye bakıldığı göz ucuyla da görülür.
	_crosshair = Control.new()
	_crosshair.draw.connect(_nisangah_ciz)
	_crosshair.size = Vector2(6, 6)
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.position = Vector2(-3, -3)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_crosshair)

	marker = ObjectiveMarker.new()
	add_child(marker)

	# Mini harita (sağ alt; yalnız 1453 dünyasında görünür), M ile büyük harita
	minimap = MiniMap.new()
	minimap.hud = self
	add_child(minimap)

	# İstemin zemini ve tuş kapağı (yazının arkasında çizilir; yazıyı _prompt tutar)
	_istem_zemin = Control.new()
	_istem_zemin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_istem_zemin.draw.connect(_istem_ciz)
	add_child(_istem_zemin)
	# Uzun istemler (garajda eşyanın yan görev açıklaması) satıra bölünür; genişlik _relayout'ta ekrana göre
	_prompt = _label("", 22, Color.WHITE)
	Tema.boya(_prompt, "yazi")      # kâğıt şeridin üstünde mürekkep (_istem_ciz)
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_prompt.custom_minimum_size = Vector2(PROMPT_W, 30)
	_prompt.position = Vector2(-PROMPT_W * 0.5, 36)
	add_child(_prompt)

	# Hedef (sol üst)
	_objective_box = _panel()
	_objective_box.add_theme_stylebox_override("panel", Tema.kutu("hedef"))
	_objective_box.position = Vector2(24, 70)
	var ov := VBoxContainer.new()
	_objective_box.add_child(ov)
	ov.add_theme_constant_override("separation", 0)
	var hb := _label("", 14, G.ALTIN)
	hb.add_theme_font_override("font", Tema.yazi("kalin"))
	Tema.boya(hb, "baslik")
	ov.add_child(hb)
	_objective = _label("", 20, Color.WHITE)
	Tema.boya(_objective, "yazi")
	ov.add_child(_objective)
	_legend = HFlowContainer.new()
	_legend.add_theme_constant_override("h_separation", 18)
	_legend.custom_minimum_size = Vector2(0, 0)
	_legend.visible = false
	ov.add_child(_legend)
	_objective_box.visible = false
	add_child(_objective_box)
	_objective_box.resized.connect(_place_chase)      # seçenek satırı bir kare sonra boy verir: çubuk yine altına iner

	# Altyazı (alt orta)
	_sub_box = _panel()
	_sub_box.add_theme_stylebox_override("panel", Tema.kutu("konusma"))
	_sub_box.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_sub_box.custom_minimum_size = Vector2(900, 0)
	var sh := HBoxContainer.new()
	sh.add_theme_constant_override("separation", 16)
	_sub_box.add_child(sh)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(112, 112)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_portrait.draw.connect(func(): Tema.cetvel(_portrait, Rect2(Vector2.ZERO, _portrait.size)))      # yazmadaki minyatür gibi çerçeveli
	sh.add_child(_portrait)
	_live = LivePortrait.new()
	_live.box = _sub_box
	add_child(_live)
	_studio = PortraitStudio.new()
	_studio.box = _sub_box
	add_child(_studio)
	_radio_mat = ShaderMaterial.new()
	_radio_mat.shader = load("res://assets/shaders/radio_portrait.gdshader")
	if not GameState.autotest:
		# Bölümün en çok konuşanları boşta kurulsun: ilk replikte takılma olmasın
		_studio.prewarm.call_deferred(["SPK_TOLGA", "SPK_NIHAT", "SPK_HIKMET"])
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	sh.add_child(sv)
	_sub_speaker = _label("", 18, Color.WHITE)
	_sub_speaker.add_theme_font_override("font", Tema.yazi("kalin"))
	Tema.boya(_sub_speaker, "ad")
	var durak_yeri := StyleBoxEmpty.new()      # adın başında altın durak: ortası konuşanın rengi
	durak_yeri.content_margin_left = 22
	_sub_speaker.add_theme_stylebox_override("normal", durak_yeri)
	_sub_speaker.draw.connect(func(): Tema.durak(_sub_speaker, Vector2(8, _sub_speaker.size.y * 0.5), 6.5, _ad_rengi))
	sv.add_child(_sub_speaker)
	_sub_text = _label("", 24, Color.WHITE)
	Tema.boya(_sub_text, "yazi")
	_sub_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING      # yazılan sözcük satır sonunda alta atlamasın
	_sub_text.custom_minimum_size = Vector2(730, 0)
	sv.add_child(_sub_text)
	_sub_hint = _label("", 13, Color(1, 1, 1, 0.5))
	Tema.boya(_sub_hint, "soluk")
	_sub_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sv.add_child(_sub_hint)
	_sub_box.visible = false
	add_child(_sub_box)
	_sub_box.visibility_changed.connect(_qte_yerles)
	_apply_sub_size()
	GameState.settings_changed.connect(_apply_sub_size)

	# Seçimler (orta)
	_choice_box = VBoxContainer.new()
	_choice_box.set_anchors_preset(Control.PRESET_CENTER)
	_choice_box.custom_minimum_size = Vector2(520, 0)
	_choice_box.add_theme_constant_override("separation", 10)
	_choice_box.visible = false
	add_child(_choice_box)

	# Çanta şeridi (sağ üst) ve çanta paneli
	_bag_strip = HBoxContainer.new()
	_bag_strip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_bag_strip.add_theme_constant_override("separation", 6)
	_bag_strip.visible = false
	add_child(_bag_strip)
	_bag_box = _panel()
	_bag_box.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_bag_list = VBoxContainer.new()
	_bag_list.add_theme_constant_override("separation", 6)
	_bag_box.add_child(_bag_list)
	_bag_box.visible = false
	add_child(_bag_box)

	# Telsiz sinyali (sağ alt)
	_signal_box = HBoxContainer.new()
	_signal_box.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_signal_box.add_theme_constant_override("separation", 4)
	_signal_box.alignment = BoxContainer.ALIGNMENT_END
	var sl := _label(tr("UI_SIGNAL"), 15, C_ACCENT)
	_outline(sl)                          # açık zeminde (garaj ışığı, gök) okunmuyordu
	sl.size_flags_vertical = Control.SIZE_SHRINK_END
	_signal_box.add_child(sl)
	for i in 5:
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(8, 8 + i * 6)
		bar.size_flags_vertical = Control.SIZE_SHRINK_END
		_signal_box.add_child(bar)
		_signal_bars.append(bar)
	_signal_box.visible = false
	add_child(_signal_box)

	# Kırmızı düğme basılı tutma çubuğu
	# ASCI 44: kırmızı yazı kırmızı zeminde okunmuyor, ince çizgi havada duruyordu; koyu yuvarlak kutu, krem yazı, yollu çubuk
	_red_box = Panel.new()
	var rk := StyleBoxFlat.new()
	rk.bg_color = Color(0.07, 0.06, 0.06, 0.82)
	rk.border_color = Color(0.75, 0.2, 0.15, 0.9)
	rk.set_border_width_all(2)
	rk.set_corner_radius_all(9)
	_red_box.add_theme_stylebox_override("panel", rk)
	_red_box.set_anchors_preset(Control.PRESET_CENTER)
	_red_box.position = Vector2(-116, 64)
	_red_box.size = Vector2(232, 50)
	_red_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_red_box.visible = false
	add_child(_red_box)
	var ry := Panel.new()
	ry.add_theme_stylebox_override("panel", G.kutu(Color(1, 1, 1, 0.13), Color(0, 0, 0, 0), 4, 0))
	ry.position = Vector2(16, 32)
	ry.size = Vector2(200, 8)
	ry.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_red_box.add_child(ry)
	_red_label = _label(tr("UI_RED_HOLD"), 16, Color("f6e9d2"))
	_red_label.set_anchors_preset(Control.PRESET_CENTER)
	_red_label.position = Vector2(-108, 68)
	_red_label.custom_minimum_size = Vector2(216, 0)
	_red_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_red_label.visible = false
	add_child(_red_label)
	_red_bar = Panel.new()
	_red_bar.add_theme_stylebox_override("panel", G.kutu(Color("ff3b30"), Color(0, 0, 0, 0), 4, 0))
	_red_bar.set_anchors_preset(Control.PRESET_CENTER)
	_red_bar.position = Vector2(-100, 96)
	_red_bar.size = Vector2(0, 8)
	add_child(_red_bar)

	# Tuş takımı
	_keypad_box = _panel()
	_keypad_box.set_anchors_preset(Control.PRESET_CENTER)
	var kv := VBoxContainer.new()
	kv.add_theme_constant_override("separation", 10)
	_keypad_box.add_child(kv)
	_keypad_baslik = _label(tr("UI_KEYPAD_TITLE"), 18, C_ACCENT)
	kv.add_child(_keypad_baslik)
	_keypad_display = _label("----", 72, C_ACCENT)
	_keypad_display.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_keypad_display.custom_minimum_size = Vector2(420, 90)
	kv.add_child(_keypad_display)
	_keypad_ipucu = _label("", 17, Color(1, 1, 1, 0.85))
	_keypad_ipucu.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kv.add_child(_keypad_ipucu)
	_keypad_box.visible = false
	add_child(_keypad_box)

	# Kontroller ipucu (alt)
	_controls = _label("", 14, Color(1, 1, 1, 0.85))
	var ksb := StyleBoxFlat.new()      # koyu zemin: yazı halının ve makinenin üstünde kayboluyordu
	ksb.bg_color = Color(0.05, 0.05, 0.06, 0.6)
	ksb.set_corner_radius_all(6)
	ksb.set_content_margin_all(5)
	ksb.content_margin_left = 10
	ksb.content_margin_right = 10
	_controls.add_theme_stylebox_override("normal", ksb)
	_controls.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_controls.position = Vector2(18, -40)
	_controls.visible = false
	add_child(_controls)

	# QTE uyarısı (büyük, sarı)
	_qte = _label("", 40, Color("ffd60a"))
	_outline(_qte, 6)
	var qsb := StyleBoxFlat.new()
	qsb.bg_color = Color(0.05, 0.05, 0.06, 0.62)
	qsb.set_corner_radius_all(10)
	qsb.content_margin_left = 18
	qsb.content_margin_right = 18
	qsb.content_margin_top = 6
	qsb.content_margin_bottom = 8
	_qte.add_theme_stylebox_override("normal", qsb)
	_qte.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_qte.custom_minimum_size = Vector2(900, 60)
	# Uzun uyarı iki satıra iner (eskiden tek satırda sağa taşıp ekranın kenarında kesiliyordu: "…geri çık")
	_qte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_qte.visible = false
	add_child(_qte)

	# Kovalamaca çubuğu (üst orta)
	_chase_box = VBoxContainer.new()
	_chase_box.add_theme_constant_override("separation", 4)
	var cl := _label("", 17, Color("ffd2c8"))       # açık renk, kalın kontur: kırmızı sancak önünde de okunur
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_outline(cl, 7)
	# Yazının altında koyu zemin, yazının kendi genişliğinde (24o: geri sayım askerin yüzünde ve yıldızlarda okunmuyordu)
	var czemin := G.kutu(Color(0.07, 0.045, 0.03, 0.74), Color(0.79, 0.64, 0.36, 0.4), 8, 1)
	czemin.content_margin_left = 12
	czemin.content_margin_right = 12
	czemin.content_margin_top = 2
	czemin.content_margin_bottom = 3
	cl.add_theme_stylebox_override("normal", czemin)
	cl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_chase_box.add_child(cl)
	# Öbür göstergelerle aynı çizim (Gosterge): koyu oluk, pirinç kenar. _chase_bar yalnız boyu ve rengi tutar.
	_chase_track = Control.new()
	_chase_track.custom_minimum_size = Vector2(360, 18)
	_chase_track.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_chase_track.draw.connect(_chase_ciz)
	_chase_box.add_child(_chase_track)
	_chase_bar = ColorRect.new()
	_chase_bar.color = Color("ff5a4a")
	_chase_bar.size = Vector2(0, 10)
	_chase_bar.visible = false
	_chase_track.add_child(_chase_bar)
	_chase_box.visible = false
	add_child(_chase_box)

	# Su altı
	_underwater = ColorRect.new()
	_underwater.color = Color(0.1, 0.35, 0.45, 0.55)
	_underwater.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_underwater.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_underwater.visible = false
	add_child(_underwater)
	# Fes püskülünün hemen üstünde, yazıların ve arayüzün altında durur
	move_child(_underwater, fez.get_index() + 1)

	# Nihat'ın göstergeleri (sağ üst; Nihat bölümlerinde çantanın yerine)
	meters = NihatMeters.new()
	meters.visible = false
	add_child(meters)

	# Karartma ve kartlar (en üstte)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	_cover = TextureRect.new()
	_cover.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.visible = false
	add_child(_cover)
	# Kapağın alt üçte birini karartan degrade (yazı oraya biner)
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0))
	g.set_color(1, Color(0, 0, 0, 0.85))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0.45)
	gt.fill_to = Vector2(0, 1)
	_cover_shade = TextureRect.new()
	_cover_shade.texture = gt
	_cover_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cover_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cover_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.add_child(_cover_shade)
	_card = VBoxContainer.new()
	_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.add_theme_constant_override("separation", 18)
	_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card)
	# Altyazı karartmanın üstünde (kartın altında): karanlıkta telsiz ve ara konuşmalar okunur (yalnız kart kalıyordu)
	move_child(_sub_box, _fade.get_index())


	get_viewport().size_changed.connect(_relayout)
	_relayout()


# ---------------------------------------------------------------- yardımcılar

func _label(text: String, font_size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Açık zeminde de okunsun: koyu dış çizgi.
func _outline(l: Label, px := 5) -> void:
	l.add_theme_constant_override("outline_size", px)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))


func _panel() -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = C_PANEL
	sb.border_color = Color(G.PIRINC, 0.55)
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(10)
	sb.set_content_margin_all(16)
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


## Mini oyunun alt kart sırasının yüksekliği: altyazı ve seçenekler onun üstüne çıkar (MiniGame.alt_pay)
var alt_pay := 0.0:
	set(v):
		alt_pay = v
		_relayout()


## Kılıç dövüşünde yalnız gereken görünür: "Elde…" satırı, çanta şeridi ve telsiz çekilir; hedef kutusu rakibin can çubuğunun altına iner
var _dovus_tw: Tween
var dovus := false:
	set(v):
		if v == dovus:
			return
		dovus = v
		if _dovus_tw:
			_dovus_tw.kill()
		if not is_inside_tree():
			return
		_dovus_tw = create_tween().set_parallel(true)
		for n in [_held_label, _bag_strip, _signal_box, marker]:
			if n != null:
				_dovus_tw.tween_property(n, "modulate:a", 0.0 if v else 1.0, 0.25)
		_dovus_tw.tween_property(_objective_box, "position:y", 96.0 if v else 70.0, 0.25)


## Bitirici kamerası: hedef kutusu ve bildirimler çekilir; bu sırada gelen bildirim kamera dönünce çıkar
var bitirici := false:
	set(v):
		if v == bitirici:
			return
		bitirici = v
		if _objective_box:
			_objective_box.modulate.a = 0.0 if v or _istem_vizor else 1.0
		for t in _toasts:
			if is_instance_valid(t):
				t.visible = not v


## Mini oyun sürerken telsiz seçimi gelirse oyun bekler: 1–4 hem teklif hem seçenekti
func _mini_bekle() -> void:
	for m in get_tree().get_nodes_in_group("mini_oyun"):
		var dur := _choice_box.visible
		if m is Control and (m as Control).visible == dur:
			(m as Control).visible = not dur
			m.process_mode = Node.PROCESS_MODE_DISABLED if dur else Node.PROCESS_MODE_PAUSABLE


func _relayout() -> void:
	if not is_inside_tree():
		return
	var vs := get_viewport().get_visible_rect().size
	_sub_eni()
	# Kutu metne göre küçülür (önceki uzun replikten kalan boyda kalmasın) ve ekranın altından taşmaz
	_sub_box.reset_size()
	_sub_box.position = Vector2((vs.x - _sub_box.size.x) * 0.5, minf(vs.y - 190.0, vs.y - _sub_box.size.y - 16.0) - alt_pay)
	_place_choices()
	_bag_strip.position = Vector2(vs.x - 5 * 58 - 24, 24)
	if _held_label:
		_held_yer(vs)
	_place_bag_box()
	relayout_corner()
	_keypad_yer()
	_controls.position = Vector2(24, vs.y - 34)
	var c := vs * 0.5
	# 0.99.139: ortanın altında (altyazının üstünde): ortanın üstünde konuşanın yüzüne biniyordu (17e değnek)
	_qte.position = c + Vector2(-450, 120)
	_qte_yerles()
	# Fesin kenarının ve "Elde" satırının altında (fes takılıyken üst şerit fesle kaplı; "KADIRGA" yazısı onun üstünde okunmuyordu)
	_chase_box.position = Vector2(c.x - 180, 112)
	_place_chase()
	if meters:
		meters.position = Vector2(vs.x - meters.size.x - 24, 24)
	_crosshair.position = c - Vector2(3, 3)
	_place_prompt()
	_red_box.position = c + Vector2(-116, 64)
	_red_label.position = c + Vector2(-108, 68)
	_red_bar.position = c + Vector2(-100, 96)


## Seçenekler ekranın ortasında; çok seçenek ya da küçük ekranda altyazının üstünde kalacak kadar yukarı çıkar.
## Kutuyu boşaltır: silinecek satır hemen gizlenir. Yalnız queue_free ile o karede eski satırlar kutunun boyuna katılıyordu:
## arka arkaya gelen ikinci seçimde kutu iki kat boylu sayılıp konuşanın yüzüne çıkıyordu
static func bosalt(kutu: Node) -> void:
	for c in kutu.get_children():
		if c is CanvasItem:
			(c as CanvasItem).visible = false
		c.queue_free()


func _place_choices() -> void:
	if not is_inside_tree():
		return
	var vs := get_viewport().get_visible_rect().size
	var h := _choice_box.get_combined_minimum_size().y
	# Altyazı açıksa onun üstünde, değilse ekranın altında (eskiden ekran ortasındaydı: konuşanın yüzünü örtüyordu)
	var y := ((vs.y - 190.0 - 27.0 - h) if _sub_box.visible else (vs.y - 60.0 - h)) - alt_pay
	# Üstte kovalama/merak çubuğu açıksa onun altında kalır (12'de "Sultanın merakı" ilk seçeneği örtüyordu)
	var top := 70.0
	if _chase_box.visible:
		top = maxf(top, _chase_box.position.y + _chase_box.get_combined_minimum_size().y + 10.0)
	# HEDEF kutusu (sol üst) uzunsa seçeneklerin altında kalıyordu (6'da "C: Urban" okunmuyordu)
	if _objective_box.visible and _objective_box.position.x + _objective_box.size.x > (vs.x - 520) * 0.5:
		top = maxf(top, _objective_box.position.y + _objective_box.get_combined_minimum_size().y + 10.0)
	_choice_box.position = Vector2((vs.x - 520) * 0.5, maxf(top, y))
	# Sağdaki Tarih Defteri kartı uzun seçenek listesinin sağ ucuna biniyordu (6): seçenek açıkken gizlenir (sayfa defterde)
	if _choice_box.visible and is_instance_valid(_lore_panel) and _lore_panel.get_global_rect().intersects(_choice_box.get_global_rect()):
		_lore_panel.visible = false


## Yalnız sahne notundan oluşan satır ("(Sessizce bir mum yakar.)"): konuşma değil, eylem; sesi yoksa mırıltı da çalmaz.
static func _is_note(text_key: String) -> bool:
	var t := TranslationServer.translate(text_key).strip_edges()
	return t.begins_with("(") and t.ends_with(")") and t.count("(") == 1


func is_talking() -> bool:
	return _sub_box != null and _sub_box.visible


## Seçim kutusu açık (oyuncu karar veriyor): sayaçlar bu sırada akmasın.
func is_choosing() -> bool:
	return _choice_box != null and _choice_box.visible


## Sağ alt köşe: mini harita (ekran yüksekliğinin %22'si: 720p'de altyazı kutusunun sağında kalır) ve görünürse onun
## üstünde telsiz sinyali
func relayout_corner() -> void:
	if not is_inside_tree():
		return
	var vs := get_viewport().get_visible_rect().size
	var d := clampf(vs.y * 0.22, 140.0, 280.0)
	if minimap:
		minimap.size = Vector2(d, d)
		minimap.position = Vector2(vs.x - d - 22.0, vs.y - d - 22.0)
	var lift := d + 14.0 if minimap and minimap.visible else 0.0
	_signal_box.position = Vector2(vs.x - 140, vs.y - 70 - lift)


## Harita için serbest an: menü, foto modu, tuş takımı, başlık kartı ya da büyük harita açık değil
func map_free() -> bool:
	return _menu == null and _photo == null and not _keypad_active and not _in_title and _world_map == null


## Altyazı ya da seçenekler verilen dikdörtgenin üstüne biniyor mu (mini harita soluklaşır); birkaç piksellik değme
## sayılmaz (720p'de 5 piksel yüzünden bütün konuşmalarda soluk kalıyordu)
func subtitle_overlaps(r: Rect2) -> bool:
	for c: Control in [_sub_box, _choice_box]:
		if c.visible and c.get_global_rect().intersection(r).get_area() > r.get_area() * 0.15:
			return true
	return false


## Büyük harita açılabilir mi: oyuncu serbest (konuşma, ara sahne, kararma, seçenek yok) ve bölümde 1453 dünyası var.
## Konuşmada açılmaz: replik zamanlayıcıları duraklatmada da işler.
func map_ready() -> bool:
	return map_free() and not cinematic and not is_talking() and not is_faded() and not _choice_box.visible \
		and get_tree().get_first_node_in_group("active_duel") == null \
		and not GameState.changing and is_inside_tree() and MapView.texture() != null \
		and MapView.field(get_tree()) != null and get_tree().get_first_node_in_group("player") != null


## Harita açıkken HUD sahneyle birlikte giderse (bölüm değişimi) bekleyen open_world_map hiç sürmez: duraklatma kalkmalı
func _exit_tree() -> void:
	foto_bekle()
	tus.birak()
	if _world_map != null and is_inside_tree():
		get_tree().paused = false
		Audio.hold(false)


## Büyük harita (M): oyun durur; kapanınca fare eski kipine döner
func open_world_map() -> void:
	var before := Input.mouse_mode
	get_tree().paused = true
	Audio.hold(true)
	Audio.sfx("menu_open", -10.0)
	_world_map = WorldMap.new()
	_world_map.hud = self
	_world_map.title_font = _title_font
	add_child(_world_map)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _world_map.closed
	if is_instance_valid(_world_map) and not _world_map.is_queued_for_deletion():
		_world_map.queue_free()
	_world_map = null
	Audio.sfx("menu_close", -10.0)
	get_tree().paused = false
	_unpaused_frame = Engine.get_process_frames()      # haritayı kapatan basış (kolda B) bölümde iş yapmasın
	Audio.hold(false)
	Input.mouse_mode = before


## Kendiliğinden ilerlemede replikten sonraki soluk (sn)
## (v0.96: 0,9 sn idi; replikler arasında ölü an kalıyordu. Ses kaydının kendi sonundaki sessizlik de soluk sayılır.)
## Seslide asıl ara sıradaki sözün başında beklenir (SozTempo: soru-cevap, laf kesme, espri vuruşu ayrı); burada yalnız
## sesin gerçekten bittiği görülür.
func line_gap(voiced: bool) -> float:
	return (0.06 if SozTempo.ACIK else 0.35) if voiced else 0.5


const SozTempo := preload("res://scripts/ui/soz_tempo.gd")
const SozOnden := preload("res://scripts/ses/soz_onden.gd")      # sözün sesi iş parçacığında okunur
const Dinle := preload("res://scripts/npc/dinle.gd")
const ElOrtmez := preload("res://scripts/player/el_ortmez.gd")
const Donus := preload("res://scripts/npc/donus.gd")
var _saat := 0.0                      # oyun saati (sn; menüde durur). Duvar saati film çekiminde ve takılmada sözler arasını bozuyordu
var _son_soz := {}                    # biten son sesli replik: {spk, key, sn}; oyuncu tuşla geçtiyse boş
var _birakilacak: Array = []          # son sözün dinleyenleri: hemen değil, konuşma sürmezse az sonra bırakılır
var _birak_no := 0


## Önceki sözle bu söz arasındaki soluk. Önceki altyazı bu sürede ekranda kalır (yanıp sönmesin). Bölüm araya kendi esini
## ya da bir hareket koyduysa üstüne beklenmez.
func _soz_arasi_bekle(speaker_key: String, text_key: String) -> void:
	if _son_soz.is_empty() or not SozTempo.ACIK:
		return
	var o := _son_soz
	_son_soz = {}
	var gecen := _saat - float(o["sn"])
	var hemen := gecen <= maxf(0.12, 2.5 * get_process_delta_time())
	var kalan := 0.0
	if hemen or SozTempo.ES.has(text_key):
		kalan = SozTempo.ara(o["spk"], o["key"], speaker_key, text_key) - 0.14 - gecen      # 0,14: iki kaydın ucundaki sessizlik + bitişin görülmesi
	elif text_key in SozTempo.BOLUM_ESI:
		kalan = SozTempo.BOLUM_PAY
	if kalan < 0.02:
		return
	if hemen:
		_sub_box.visible = true
	while kalan > 0.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if get_tree().paused:
			continue
		kalan -= get_process_delta_time()
		if _pressed("advance"):
			return


## Son sözün vuruşu kararmaya ve karta yenmesin: söz biteli SozTempo.SON_PAY dolmadıysa kalanı beklenir. Tuşla geçilen sözde beklenmez.
func _son_soz_payi() -> void:
	if _fast() or _son_soz.is_empty() or not SozTempo.ACIK:
		return
	var kalan: float = SozTempo.SON_PAY - (_saat - float(_son_soz["sn"]))
	if kalan > 0.02:
		await get_tree().create_timer(kalan, false).timeout


func _fast() -> bool:
	return GameState.autotest and not GameState.pace


# ---------------------------------------------------------------- tempo ölçümü (PACE)

var _pace_t0 := -1.0
var _pace_dead := -1.0
var _pace_key := ""


func _pace_now() -> float:
	return Time.get_ticks_msec() / 1000.0 - _pace_t0


func _pace_tick() -> void:
	if Engine.time_scale > 1.01:
		Engine.time_scale = 1.0          # bölümün otomatik testteki hızlandırması ölçümde kapalı
	var pl := get_tree().get_first_node_in_group("player") as Player
	var dead := pl != null and pl.frozen and not line_open and not _choice_box.visible
	if dead and _pace_dead < 0.0:
		_pace_dead = _pace_now()
	elif not dead and _pace_dead >= 0.0:
		var d := _pace_now() - _pace_dead
		if d >= 0.8:
			print("PACE dead t=%.1f len=%.1f after=%s fade=%.2f card=%s" % [_pace_dead, d, _pace_key, _fade.color.a, _card.get_child_count() > 0])
		_pace_dead = -1.0


# ---------------------------------------------------------------- oyun içi

## target: hedefin yeri (Node3D ya da Vector3); ekranda baklava ve uzaklıkla gösterilir. h: Node3D'de yükseklik.
func _show_review_goal() -> void:
	var sc := get_tree().current_scene
	if GameState.review_goal.is_empty() or sc == null or not sc.scene_file_path.get_file().begins_with("chapter"):
		return
	var g: Dictionary = GameState.review_goal
	var box := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.1, 0.1, 0.16, 0.88)
	sb.border_color = Color("ffd24a")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	box.add_theme_stylebox_override("panel", sb)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := Label.new()
	l.text = (tr("UI_RV_GOAL") % [tr("UI_CH15_FINAL_" + str(g.get("final", "")).to_upper()), GameState.hedef_adimi()]).rstrip(" ·")      # adım boşsa yalnız final
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color("f2e6c9"))
	if l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x > TOAST_W:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = TOAST_W
	box.add_child(l)
	# Bildirim sütununda durur: ortada "Elde: …" satırını ve uzun hedef kutusunun ucunu örtüyordu
	kose_koy(box, 9.0)


## choices: seçimli görevlerde her seçenek ayrı renkte işaretlenir: [[hedef, ad], ...] (hedef Node3D, Vector3 ya da
## Callable; null dönen seçenek o an gizlenir). Hedef kutusunun altında aynı renklerle seçenek satırı çıkar.
## main_label: seçenekler varken altın ana hedefin adı (seçenek satırının başında, işaretin üstünde).
func set_objective(text: String, target: Variant = null, h := 1.6, choices: Array = [], main_label := "") -> void:
	if _hedef_tutan != 0 and is_instance_id_valid(_hedef_tutan):      # araya giren iş sürüyor: bölümün yazdığı saklanır, iş bitince o konur
		_hedef_sakli = [text, target, h, choices, main_label]
		return
	if text != "" and text != _hedef_ham and _sayisiz(text) != _sayisiz(_hedef_ham):      # yeni hedef yazıldı (sayaç ya da uzaklık değişince ses çıkmaz)
		Tema.ses("hedef_yeni")
	_hedef_ham = text
	_hedef_cagri = [text, target, h, choices, main_label]
	text = GameState.pad_text(text)        # kolda tuş adları kol düğmesiyle
	if marker:
		marker.set_target(target if text != "" else null, h)
		var cols: Array = marker.set_choices(choices if text != "" else [])
		marker.main_label = main_label
		# Seçenek satırı (adı olanlar): yalnız değişince yeniden kurulur (saatli hedefler her saniye yazılıyor)
		var key := main_label + "#" if main_label != "" and not choices.is_empty() and text != "" else ""
		for i in choices.size():
			if text != "" and str(choices[i][1]) != "":
				key += "%s|%d;" % [str(choices[i][1]), i]
		if key != _legend_key:
			_legend_key = key
			bosalt(_legend)
			if key.begins_with(main_label + "#") and main_label != "":
				var mrow := HBoxContainer.new()
				mrow.add_theme_constant_override("separation", 6)
				mrow.add_child(_hedef_yazisi("◆", 18, ObjectiveMarker.GOLD))
				mrow.add_child(_hedef_yazisi(main_label, 17))
				_legend.add_child(mrow)
			for i in choices.size():
				if text == "" or str(choices[i][1]) == "":
					continue
				var row := HBoxContainer.new()
				row.add_theme_constant_override("separation", 6)
				row.add_child(_hedef_yazisi("◆", 18, cols[i]))
				row.add_child(_hedef_yazisi(str(choices[i][1]), 17))
				_legend.add_child(row)
		_legend.visible = key != ""
	_objective_box.visible = text != ""
	(_objective_box.get_child(0).get_child(0) as Label).text = tr("UI_OBJECTIVE")
	_hedef_yaz(text)


## Hedef kâğıdındaki seçenek satırı: işaret dünyadaki işaretin rengi (kâğıtta okunacak koyulukta), yazı mürekkep
func _hedef_yazisi(yazi: String, boy: int, renk := Color.TRANSPARENT) -> Label:
	var l := _label(yazi, boy, renk)
	if renk.a > 0.0:
		l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		l.add_theme_color_override("font_color", Tema.kagitta(renk, 3.2))
	else:
		Tema.boya(l, "yazi")
	return l


static func _sayisiz(t: String) -> String:
	for r in "0123456789":
		t = t.replace(r, "")
	return t


var _hedef_cagri: Array = ["", null, 1.6, [], ""]      # son set_objective'in bütün değerleri: kisiyle_konus sonradan geri koyar
var _hedef_tutan := 0        # hedef satırını tutan işin kimliği (hedef_tut)
var _hedef_sakli: Array = []


## Görev dışında araya giren iş (surdakilerin karşılığı: combat/sur_nobeti.gd) hedef satırını alır. Bu sürede bölümün set_objective
## çağrıları ekrana çıkmaz, sonuncusu saklanır; hedef_birak bölümün o anki doğru hedefini koyar. Kendi yazısını hedef_tutan_yaz yazar.
func hedef_tut(kim: Object) -> void:
	if _hedef_tutan != 0 and is_instance_id_valid(_hedef_tutan):
		return
	_hedef_sakli = _hedef_cagri.duplicate()
	_hedef_tutan = kim.get_instance_id()


func hedef_tutan_yaz(kim: Object, text: String, target: Variant = null, h := 1.6) -> void:
	if _hedef_tutan != kim.get_instance_id():
		return
	_hedef_tutan = 0
	set_objective(text, target, h)
	_hedef_tutan = kim.get_instance_id()


## Bölümün kendi hedef yazısı: araya giren iş satırı tutuyorsa saklanan, yoksa ekrandaki
func bolum_hedefi() -> String:
	return str(_hedef_sakli[0]) if _hedef_tutan != 0 and is_instance_id_valid(_hedef_tutan) and not _hedef_sakli.is_empty() else _hedef_ham


func hedef_birak(kim: Object) -> void:
	if _hedef_tutan != kim.get_instance_id():
		return
	_hedef_tutan = 0
	var s := _hedef_sakli
	_hedef_sakli = []
	if typeof(s[1]) == TYPE_OBJECT and not is_instance_valid(s[1]):
		s[1] = null
	s[3] = (s[3] as Array).filter(func(c: Array) -> bool: return typeof(c[0]) != TYPE_OBJECT or is_instance_valid(c[0]))
	callv("set_objective", s)


var _hedef_ham := ""         # tuş adları çevrilmemiş hali: oyuncu kola ya da klavyeye geçince yeniden yazılır


func _hedef_yaz(text: String) -> void:
	# Uzun hedef sağ üstteki "Elde: …" ipucunun altına kadar uzanıyordu: 540 px'i geçen satır kelime sınırından bölünür
	var f := _objective.get_theme_font("font")
	var fs := _objective.get_theme_font_size("font_size")
	# HIZ: birçok bölüm hedefi her kare yazar. Yazı aynıysa bölünmesi de aynıdır, ölçülmez; reset_size boyu en küçük boya
	# eşitler, zaten eşitse işi yoktur (seçenek satırı değişince boy yine yenilenir)
	if text == _hedef_son and f == _hedef_f and fs == _hedef_fs and _objective.text == _hedef_bolunmus:
		if _objective_box.size != _objective_box.get_combined_minimum_size():
			_objective_box.reset_size()
		_place_chase()
		return
	var out: PackedStringArray = []
	for line in text.split("\n"):
		var kelime := _hedef_bol(line, " ", f, fs)
		# " · " ile ayrılmış parçalar bütün kalır: satır "raporla ·" ile bitiyor, "Saat" bir satırda "14:00" ötekinde duruyordu.
		# Satır sayısı artacaksa kelimeden bölünür, yalnız sondaki ayraç düşer
		var parca := _hedef_bol(line, " · ", f, fs) if " · " in line else kelime
		if parca.size() > kelime.size() or Array(parca).any(func(s: String) -> bool: return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 540.0):
			parca = kelime
		for s in parca:
			out.append(s.trim_suffix(" ·").trim_prefix("· ") if parca.size() > 1 else s)
	_objective.text = "\n".join(out)
	_hedef_son = text
	_hedef_f = f
	_hedef_fs = fs
	_hedef_bolunmus = _objective.text
	_objective_box.reset_size()
	_place_chase()


static func _hedef_bol(line: String, ayrac: String, f: Font, fs: int) -> PackedStringArray:
	var out: PackedStringArray = []
	var cur := ""
	for w in line.split(ayrac):
		var t := w if cur == "" else cur + ayrac + w
		if cur != "" and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > 540.0:
			out.append(cur)
			cur = w
		else:
			cur = t
	out.append(cur)
	return out


var _hedef_son := ""         # _hedef_yaz'ın son yazdığı (tuş adları çevrilmiş) yazı, yazı tipi, boyu ve bölünmüş hali
var _hedef_f: Font
var _hedef_fs := 0
var _hedef_bolunmus := ""


## Birden çok hedefin hepsi (seçenekler ya da toplanacaklar) ayrı renkli işaret olsun: set_objective'in choices'ı.
## Her kimlik için bir hedef; skip true dönen (bitmiş) gizlenir. labels: kimlik → ad (boş ad: yalnız işaret).
func spots(ids: Array, skip := Callable(), labels := {}, h := 1.6) -> Array:
	var out: Array = []
	for id in ids:
		var one := spot(id)
		var sid = id
		# Biten iş renk satırından da düşer: işareti kalkmış işin adı listede yapılacakmış gibi duruyordu (10h gecesi).
		# Adını "✓" ile kendisi yazan liste (8'in parçaları) kalır
		var ad := str(labels.get(id, ""))
		if skip.is_valid() and skip.call(sid) and not ad.begins_with("✓"):
			ad = ""
		out.append([func(): return null if skip.is_valid() and skip.call(sid) else one.call(), ad, h])
	return out


## Hedef işaretçisi için: etkileşim kimliği (interact_id) verilen nesneyi sahnede bulur (bulunca önbelleğe alır).
## Birden çok kimlik verilirse henüz duran en yakınını gösterir (ör. kalan ipuçları).
## skip: kimliği alır, true dönerse o hedef atlanır (ör. taranmış ipucu).
func spot(ids: Variant, skip := Callable()) -> Callable:
	var list: Array = ids if ids is Array else [ids]
	var cache := {}
	var miss := {}      # bulunamayan kimlik: yeniden arama en çok ~0,4 sn'de bir (her karede sahne taranmasın)
	return func():
		var cam := get_viewport().get_camera_3d()
		var best: Node3D = null
		var bd := INF
		for id in list:
			if skip.is_valid() and skip.call(id):
				continue
			var n = cache.get(id)
			# Önbellekteki nesne artık canlı değilse (toplandı, çarpışması kapandı) aynı kimlikli canlı bir başkasını ara
			if n == null or not is_instance_valid(n) or not (n as Node3D).is_inside_tree() or not _interact_live(n):
				var now := Time.get_ticks_msec()
				if now < int(miss.get(id, 0)):
					continue
				n = _find_interact(get_tree().current_scene, str(id), true)
				cache[id] = n
				if n == null:
					miss[id] = now + 400
			if n == null or not (n as Node3D).is_inside_tree() or not _interact_live(n):
				continue
			var d: float = cam.global_position.distance_to((n as Node3D).global_position) if cam else 0.0
			if d < bd:
				bd = d
				best = n
		return best


## HIZ: bütün sahneyi değil, Props.interactable'ın grubunu gezer (grup ağaç sırasındadır: ilk bulunan aynı). Bulunamayan hedef
## 0,4 sn'de bir bütün sahneyi baştan sona geziyordu.
static func _find_interact(node: Node, id: String, live := false) -> Node3D:
	if node == null:
		return null
	for n in node.get_tree().get_nodes_in_group("interact_govde"):
		if n is Node3D and str(n.get_meta("interact_id", "")) == id and node.is_ancestor_of(n) \
				and (not live or _interact_live(n as Node3D)):
			return n
	return null


## Toplanmış/kapatılmış etkileşimler (görünmez ya da çarpışması kapalı) hedef sayılmaz
static func _interact_live(n: Node3D) -> bool:
	if not n.is_visible_in_tree():
		return false
	if n is CollisionObject3D and (n as CollisionObject3D).collision_layer == 0:
		return false
	return true


func set_prompt(text: String) -> void:
	if text == "" and tus.vizor:      # her karede kendi istemini silen bölüm deklanşörün istemini de siliyordu
		return
	tus.istem_yazildi(text)
	# Kol kullanılıyorsa "E · ..." istemleri kol düğmesiyle gösterilir
	_istem_ham = text
	text = GameState.istem_text(text)      # kolda tuş adları kol düğmesiyle ([E] → [X], Space → A); atanmış tuş kendi adıyla
	_prompt.text = text
	if text == "" and _istem_zemin != null:
		_istem_zemin.visible = false      # yazı gidince zemini bir kare daha boş kutu olarak kalıyordu


var _istem_ham := ""


func prompt_text() -> String:
	return _prompt.text


## Tuş öğretimi: yazı oyuncu işi yapana dek (`oldu` doğru dönene dek) istem yerinde durur, süreyle silinmez. Bakılan şeyin
## istemi, vizör, söz ve kararma önde gelir; öğretim onlar bitince yeniden görünür. Bölüm biterken `oldu` doğru dönmeli.
##   hud.ogret(GameState.tr_pad("UI_FEZ_HINT"), func() -> bool: return phase != "bag" or Input.is_action_pressed("fez"))
func ogret(yazi: String, oldu: Callable) -> void:
	if GameState.autotest:
		return
	while is_inside_tree() and oldu.is_valid() and not oldu.call():
		if _prompt.text == "" and not tus.vizor and not line_open and not is_faded():
			set_prompt(yazi)
		await get_tree().process_frame
	if is_inside_tree() and _istem_ham == yazi:
		set_prompt("")


## E'Yİ BEKLE (ortak parça): süre yok, oyuncu basana dek bekler; boş duran oyuncuya hatırlatır. Bölümlerde "8 sn basmazsa kendisi
## yapar" diyen bekleyişler vardı: istem okunmadan iş oyuncunun elinden alınıyordu.
##   if await hud.e_bekle(tr("UI_PROMPT14_READ"), {"hatirla": ["SPK_MUFIDE", ["D14_M_HADI"]]}): …
## Yerinde (donuk ya da masada) yapılan iş içindir; bir kişiye ya da eşyaya yaklaşmayı isteyen işte Uzak.e_bekle. ayar:
##   "hatirla": Callable ya da [konuşan, [anahtarlar]]   boş durulunca (sözler sırayla, birer kez); istem ayrıca yeniden parlar
##   "sn": 12.0       ilk hatırlatmaya dek boş duruş (sonrakiler 24, 48… sn: başına vurulmaz)
##   "surer": Callable -> bool    yanlış dönünce iş kapanır, false döner
## Test botu beklemez, hemen true.
func e_bekle(istem: String, ayar := {}) -> bool:
	if GameState.autotest:
		return true
	await get_tree().process_frame      # sözü geçen E buna sayılmasın
	var surer: Callable = ayar.get("surer", Callable())
	var hatirlat := hatirlatici(ayar.get("hatirla"), float(ayar.get("sn", 12.0)))
	var basti := false
	while is_inside_tree() and not basti:
		if surer.is_valid() and not bool(surer.call()):
			break
		tus.is_yazisi = istem      # söz akarken de E bu işindir
		if _istem_ham != istem and not tus.vizor:
			set_prompt(istem)
		await get_tree().process_frame
		if not is_inside_tree():
			return false
		if get_tree().paused:
			continue
		basti = Input.is_action_just_pressed("interact")
		hatirlat.call()
	if tus.is_yazisi == istem:
		tus.is_yazisi = ""
	if _istem_ham == istem:
		set_prompt("")
	return basti


## Kendi döngüsü olan iş için hatırlatıcı (bulaşık ovma, ip çözme): döngü her karede çağırır, hiçbir tuşa basılmadan sn geçince
## `hatirla` bir kez çalışır, sonra aralık ikiye katlanır. Menüde ve söz söylenirken saymaz; basan oyuncuda baştan sayar.
##   var h := hud.hatirlatici(["SPK_KADRI", ["D4_K_2"]])
##   while sayi < 6: await get_tree().process_frame; h.call(); …
func hatirlatici(hatirla: Variant = null, sn := 12.0) -> Callable:
	var d := {"bos": 0.0, "sinir": sn}
	return func() -> void:
		if not is_inside_tree() or get_tree().paused or line_open or is_talking():
			return
		if Input.is_anything_pressed():
			d["bos"] = 0.0
			return
		d["bos"] += get_process_delta_time() / maxf(Engine.time_scale, 0.01)
		if d["bos"] < d["sinir"]:
			return
		d["bos"] = 0.0
		d["sinir"] = minf(d["sinir"] * 2.0, 60.0)
		_istem_t = 0.0      # istem yeniden belirir
		if hatirla is Callable and (hatirla as Callable).is_valid():
			(hatirla as Callable).call()
		elif hatirla is Array and hatirla.size() > 1:
			bark_sec(hatirla[0], hatirla[1], 4.0, false, {"sirayla": true, "bir_kez": true})


const G := preload("res://scripts/ui/gosterge.gd")
const Tema := preload("res://scripts/ui/tema.gd")
var _ad_rengi := Color.WHITE      # konuşanın rengi: adının başındaki durakta
var _istem_zemin: Control
var _istem_t := 0.0          # istem açılışı 0..1 (yazı ve zemin birlikte belirir)
var _istem_son := ""
var _nisan_t := 0.0          # nişangâhın halkaya açılması


## Nişangâh: küçük nokta; istem varken etrafında halka
func _nisangah_ciz() -> void:
	var c := Vector2(3, 3)
	var k := smoothstep(0.0, 1.0, _nisan_t)
	if k > 0.01:
		_crosshair.draw_arc(c, lerpf(4.0, 10.0, k), 0, TAU, 32, Color(0, 0, 0, 0.45 * k), 4.0, true)
		_crosshair.draw_arc(c, lerpf(4.0, 10.0, k), 0, TAU, 32, Color(1.0, 0.94, 0.8, 0.95 * k), 2.0, true)
	_crosshair.draw_circle(c, 3.4, Color(0, 0, 0, 0.35))
	_crosshair.draw_circle(c, 2.4, Color(1, 1, 1, 0.8))


## İki noktadan önceki söz tuş mu, başlık mı? "Daktilo: rapora yazacak bir şey yok", "Yan görev: …", "Yürü: halatı bırak"
## istemlerinde başlık tuş kapağının içinde, basılacak bir tuşmuş gibi duruyordu
const TUS_SOZLERI := ["basılı", "hold", "sol", "sağ", "left", "right", "boşluk", "space", "shift", "ctrl", "enter", "esc", "tab", "alt", "tekerlek", "wheel",
	"fare", "mouse", "select", "start", "tetikler", "triggers"]

static func _tus_adi(s: String) -> bool:
	var ilk := s.strip_edges().get_slice(" ", 0)
	return (ilk.length() <= 4 and ilk == ilk.to_upper()) or ilk.to_lower() in TUS_SOZLERI or OS.find_keycode_from_string(ilk) != KEY_NONE


## İstemin arkasındaki kâğıt şerit; baştaki tuş, şeridin ucuna konmuş taş (Osmanlı: çini, Bizans: mermer karo)
func _istem_ciz() -> void:
	var t := _prompt.text
	if t == "" or not _prompt.visible:
		return
	var f := _prompt.get_theme_font("font")
	var boy := _prompt.get_theme_font_size("font_size")
	var satir := maxi(1, _prompt.get_line_count())
	var en := 0.0
	for p in t.split("\n"):
		en = maxf(en, f.get_string_size(p, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x)
	en = minf(en, _prompt.size.x)
	var orta := _prompt.position.x + _prompt.size.x * 0.5
	var sh := float(_prompt.get_line_height()) + _prompt.get_theme_constant("line_spacing")
	var a := _istem_t * _prompt.modulate.a
	var satirlar := t.split("\n")
	var ilk := satirlar[0]
	var i := ilk.find(" · ")
	var sinir := 12 if " / " in ilk.left(12) else 9      # "Sağ tık / G · …": iki tuş adı da kapakta
	var ara := 3
	var kose := ilk.find("] ")
	if ilk.begins_with("[") and kose > 0 and kose <= 12:      # "[E] Al: hançer": fiil tuş kapağının içine giriyordu
		i = kose + 1
		ara = 1
	elif i <= 0 or i > sinir:
		i = ilk.find(": ")      # iki yazım da var: "E · Konuş", "E: Kapıyı aç"
		ara = 2
		if i > 0 and not _tus_adi(ilk.left(i)):
			i = -1
	# Tuşlu istem: kapak ve yazı burada çizilir (nokta kapağın kenarına yapışıyordu); yazının kendisi saklanır. Altındaki açıklama
	# satırları da burada: çok satırlı istemde ("[E] Al: Termos Çay" ve ne işe yaradığı) tuş düz yazı kalıyordu
	_istem_tuslu = satir == satirlar.size() and i > 0 and (i <= sinir or ara == 1)
	_prompt.self_modulate.a = 0.0 if _istem_tuslu else _istem_t
	_istem_zemin.modulate.a = a      # kutular paylaşılan resim: belirme bütün düğümle olur
	var serit := Tema.kutu("istem")
	if not _istem_tuslu:
		_istem_zemin.draw_style_box(serit, Rect2(orta - en * 0.5 - 16.0, _prompt.position.y - 7.0, en + 32.0, sh * satir + 13.0))
		return
	var tk := ilk.substr(0, i).trim_prefix("[").trim_suffix("]")
	var kalan := ilk.substr(i + ara)
	var tw := Tema.tus_boyu(tk).x
	var kw := f.get_string_size(kalan, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	var x := orta - (tw + 9.0 + kw) * 0.5
	var y := _prompt.position.y
	var taban := y + f.get_ascent(boy)
	if satir == 1:
		_istem_zemin.draw_style_box(serit, Rect2(x + tw * 0.5, y - 7.0, tw * 0.5 + 9.0 + kw + 20.0, sh + 14.0))
	else:
		var pay := 8.0      # kapak ilk satırdan uzun: açıklama ona değmesin
		for k in range(1, satir):
			en = maxf(en, f.get_string_size(satirlar[k], HORIZONTAL_ALIGNMENT_LEFT, -1, boy - 2).x)
		en = maxf(en, tw + 9.0 + kw)
		_istem_zemin.draw_style_box(serit, Rect2(orta - en * 0.5 - 18.0, y - 11.0, en + 36.0, sh * satir + pay + 22.0))
		for k in range(1, satir):
			var sw := f.get_string_size(satirlar[k], HORIZONTAL_ALIGNMENT_LEFT, -1, boy - 2).x
			_istem_zemin.draw_string(f, Vector2(orta - sw * 0.5, taban + sh * k + pay), satirlar[k], HORIZONTAL_ALIGNMENT_LEFT, -1, boy - 2, Color(Tema.renk("yazi"), 0.82))
	Tema.tus(_istem_zemin, Vector2(x + tw * 0.5, y + sh * 0.5), tk)
	_istem_zemin.draw_string(f, Vector2(x + tw + 9.0, taban), kalan, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, Tema.renk("yazi"))


var _istem_tuslu := false
var _istem_vizor := false
const VIZOR_ALT := 0.694      # tespit makinesinin çerçevesinin alt kenarı / ekran boyu (tespit_cam._draw): istem oraya iner, çekilen kişinin gövdesini örtmez
var _istem_k: Array = []      # son çizimdeki değerler


func _istem_tick(delta: float) -> void:
	if _prompt.text != _istem_son:
		if _istem_son == "" or _prompt.text == "":
			_istem_t = 0.0
		_istem_son = _prompt.text
	# E konuşmayı geçiyorken "[E] ..." istemi saklanır: tek tuşa ekranda iki ayrı anlam yazılmasın
	var sus: bool = tus.e == TUS.KONUSMA and tus._e_var(_istem_ham)
	var var_mi := _prompt.text != "" and not sus
	_istem_t = move_toward(_istem_t, 1.0 if var_mi else 0.0, delta * 9.0)
	if tus.vizor != _istem_vizor:
		_istem_vizor = tus.vizor
		_place_prompt()
		_objective_box.modulate.a = 0.0 if _istem_vizor or bitirici else 1.0      # hedef kutusu vizörün çerçevesine biniyordu
	_prompt.self_modulate.a = 0.0 if (_istem_tuslu and var_mi) or sus else _istem_t
	_istem_zemin.visible = var_mi and _prompt.visible
	if _istem_zemin.visible:
		# HIZ: _istem_ciz'in okuduğu bir şey değişince çizilir (istem dururken her karede yeniden çiziliyordu)
		var k := [_prompt.text, _istem_t, _prompt.modulate.a, _prompt.position, _prompt.size, _prompt.get_line_count(), _prompt.get_line_height(),
			_prompt.get_theme_font("font"), _prompt.get_theme_font_size("font_size"), get_viewport().get_screen_transform(), get_viewport().get_visible_rect().size, Tema.simdi()]
		if k != _istem_k:
			_istem_k = k
			_istem_zemin.queue_redraw()
	var n := move_toward(_nisan_t, 1.0 if var_mi else 0.0, delta * 8.0)
	if n != _nisan_t:
		_nisan_t = n
		_crosshair.queue_redraw()


func show_crosshair(on: bool) -> void:
	_crosshair.visible = on


## Altyazı boyutu ayarı (0.8 - 1.6).
func _apply_sub_size() -> void:
	var k := float(GameState.settings.get("subs", 1.0))
	_sub_speaker.add_theme_font_size_override("font_size", int(18 * k))
	_sub_text.add_theme_font_size_override("font_size", int(24 * k))
	_sub_eni()


## Sözün satır eni: yazı boyuyla genişler ama kutu ekrana sığar (büyük yazı + büyük arayüz ölçeğinde iki yandan taşıyordu)
func _sub_eni() -> void:
	var k := float(GameState.settings.get("subs", 1.0))
	var ekran := get_viewport().get_visible_rect().size.x if is_inside_tree() else 1280.0
	_sub_box.custom_minimum_size.x = minf(900.0, ekran - 48.0)
	_sub_text.custom_minimum_size.x = minf(730.0 * clampf(k, 1.0, 1.3), ekran - 232.0)


var _controls_key := "UI_CONTROLS"


## Kontrol kartı. key: bölümün o anda geçerli tuşlarını anlatan metin (kol sürümü key_PAD).
func show_controls(on: bool, key := "UI_CONTROLS") -> void:
	_controls_key = key
	_controls.text = GameState.tus_satiri(key)
	_controls.visible = on
	_controls.reset_size()      # zemini yazı kadar olsun (önceki uzun satırın boyunda kalıyordu)


func _on_pad_changed(_on: bool) -> void:
	if _controls.visible:
		_controls.text = GameState.tus_satiri(_controls_key)
	# Ekranda duran hedef, istem ve "Elde…" satırı da öbür aygıtın tuşlarıyla yazılır (eskiden sıradaki değişikliğe dek kalıyordu)
	if _hedef_ham != "":
		_hedef_yaz(GameState.pad_text(_hedef_ham))
	if _istem_ham != "" and _prompt.text != "":
		_prompt.text = GameState.istem_text(_istem_ham)
	if _held_label != null:
		set_held(_held, _held_item)


var _fez_last := -1   # başarım sayacı: ilk çağrı (bölüm başı) sayılmaz


func set_fez(on: bool) -> void:
	fez.visible = on
	if _fez_last != -1 and _fez_last != int(on) and not GameState.autotest:
		GameState.bump_stat("fez_toggles")
	_fez_last = int(on)


## Sinematik: çanta, telsiz ve nişangâh gizlenir.
var _fez_before_cine := false


## 0.99.139: konuşma sürerken (altyazı açık) ve kare çekiminde nişangâh saydamlaşır; görünürlüğü (visible) öbür yerler
## yönetir, bu yalnız saydamlıktır (çakışmaz).
func _process(delta: float) -> void:
	if not get_tree().paused:
		_saat += delta
	if _crosshair == null:
		return
	tus.adim()
	# Konuşurken yapılan işte (istem ekranda) nişangâh kalır: oyuncu neye bastığını görsün; başlık ekranında nokta yazının üstüne düşüyordu
	var gizle: bool = _in_title or (line_open and tus.e != TUS.IS) or GameState.shots_dir != "" or GameState.dialog_shots_dir != ""
	_crosshair.modulate.a = move_toward(_crosshair.modulate.a, 0.0 if gizle else 1.0, delta * 6.0)
	_istem_tick(delta)
	_mini_bekle()
	# "Elde: …" satırı eşya değişince okunacak kadar durur, sonra söner (bölüm boyunca sağ üstte asılı kalıyordu)
	if _held_label != null and _held_label.is_visible_in_tree():
		var pl := get_tree().get_first_node_in_group("player") as Player if _held_label.self_modulate.a > 0.0 or _held_kal > 0.0 else null
		if pl != null and pl._stow_n > 0:      # elde bölümün eşyası (kanca, tepsi, kâğıt) varken "Elde: Telsiz-Kumanda" yanlıştı; süresi de işlemez
			_held_label.self_modulate.a = 0.0
		else:
			_held_kal -= delta
			_held_label.self_modulate.a = move_toward(_held_label.self_modulate.a, 1.0 if _held_kal > 0.0 else 0.0, delta * (5.0 if _held_kal > 0.0 else 1.5))


func set_cinematic(on: bool) -> void:
	var zaten := cinematic
	cinematic = on
	_bag_strip.visible = not on
	_signal_box.visible = not on and _signal_on
	_crosshair.visible = not on
	if _held_label:
		_held_label.visible = not on
		_toast_it()
	# Sinematik kamerada fesin püskülü (birinci şahıs katmanı) görünmez
	if on:
		if not zaten or fez.visible:      # sinematikken ikinci kez açılınca başındaki fes unutuluyordu (Tolga fessiz görünüyordu)
			_fez_before_cine = fez.visible
		fez.visible = false
	elif _fez_before_cine:
		fez.visible = true
		_fez_before_cine = false


## Tolga'nın başında şu an fes var mı: bölümün koyduğu fes katmanı (sinematikte katman gizlenir, fes yine baştadır).
## "fez" bayrağı 1453'e gidince takacağını söyler; 2026 sahnelerinde bayrak açık olsa da fes başta değildir.
## Nihat oynanırken katman Nihat'ın fötrüdür; Tolga'nınki bayraktan okunur. Ayna, fotoğraf modu, kartın kopyası buna bakar.
func tolga_wears_fez() -> bool:
	if nihat_mode:
		return bool(GameState.flags.get("fez", true))
	return fez.visible or (cinematic and _fez_before_cine)


## Kaftan da 1453 kılığının parçası: fes baştayken (ya da Tolga fesi 1453'te kendi çıkardıysa: bayrak da kapalı) üstünde.
## 2026 sahnesinde bölüm fesi kaldırır ama "fez" bayrağı açık kalır: kaftan o zaman dolapta (15: "dolapta bir kaftan var").
## Fesi 1453'te çıkaran Tolga'da bayrak 2026'da da kapalıdır; bölüm bunu kilik_dolapta ile söyler.
var kilik_dolapta := false      # gündelik kılık: 1453 kıyafeti dolapta (15'in garajı ve pazartesisi)

func tolga_wears_kaftan() -> bool:
	if kilik_dolapta or not GameState.flags.get("has_kaftan", false):
		return false
	return tolga_wears_fez() or not bool(GameState.flags.get("fez", true))


## Nihat bölümleri: fes yerine fötr şapka, çanta ve telsiz yerine göstergeler.
## Nihat oynanıyor mu (görev bitiş replikleri kimin ağzından)
var nihat_mode := false


func set_nihat_mode(on: bool) -> void:
	nihat_mode = on
	fez.style = "fedora" if on else "fez"
	meters.visible = on
	_bag_strip.visible = not on
	_signal_box.visible = not on and _signal_box.visible
	_relayout()


## Telsiz sinyali yalnız set_signal çağrıldıktan sonra görünür (Bölüm 1'de kumanda verilmeden sinematikten çıkınca
## da açılıyordu); hide_signal ile yeniden gizlenir.
var _signal_on := false


func hide_signal() -> void:
	_signal_on = false
	_signal_box.visible = false


func set_signal(level: int) -> void:
	_signal_on = true
	_signal_box.visible = not cinematic
	for i in _signal_bars.size():
		_signal_bars[i].color = C_ACCENT if i < level else Color(1, 1, 1, 0.18)


var _qte_ham := ""      # tuş adları çevrilmeden (tus_sahibi E'nin işte olduğunu bundan anlar)


## ustte: uyarı karartmanın üstünde durur (gözü oyuncu kararttığı hâlde yapacağı işin yazısı da kararıp okunmuyordu, 1)
func set_qte(text: String, ustte := false) -> void:
	_qte_ham = text
	if _fade != null and ustte != (_qte.get_index() > _fade.get_index()):
		move_child(_qte, (_sub_box if ustte else _fade).get_index())
	text = GameState.pad_text(text)        # kolda yırtma tuşu X, Space → A
	_qte.text = text
	_qte.visible = text != ""
	_qte_yerles()


## Ekranın ortasında "dur", "yana atla" gibi bir uyarı var mı (keşif kartı bekler)
func uyari_acik() -> bool:
	return _qte != null and _qte.visible


## 0.99.140: koyu zemin yazıyı sarar (900 px'lik sabit şerit kısa uyarıda boş kalıyordu); en çok 900 px, uzun uyarı iki
## satıra iner. Ortası ekranın ortasında, ortanın 120 px altında. Altyazı açıkken yazı küçülür ve kutu altyazının üst
## kenarına yaslanır (ikinci satırı altyazının altında kalıyordu).
func _qte_yerles() -> void:
	if _qte == null or _qte.text == "":
		return
	var soz := _sub_box.visible
	if _qte_dar != soz:
		_qte_dar = soz
		_qte.add_theme_font_size_override("font_size", 28 if soz else 40)
	var f := _qte.get_theme_font("font")
	var fs := _qte.get_theme_font_size("font_size")
	# HIZ: her kare aynı uyarıyı yazan bölümlerde ölçüm ve yerleşim, sonuç üst üste iki kez aynı çıkınca yinelenmez (ilk
	# hesap kelime kaydırmanın eski genişliğiyle yapılabiliyor). Yazı, ekran boyu ya da kutu değişirse baştan
	var girdi := [_qte.text, f, fs, get_viewport().get_visible_rect().size, _sub_box.position.y if soz else 0.0]
	var once := [_qte.size, _qte.position, _qte.custom_minimum_size]
	if girdi != _qte_girdi or once != _qte_cikti:
		_qte_ayni = 0
	elif _qte_ayni >= 2:
		return
	var w := 36.0
	for satir in _qte.text.split("\n"):
		w = maxf(w, f.get_string_size(satir, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 36.0 + 12.0)
	# Tek satıra sığan yazıda kaydırma kapalı: kaydırmalı ölçü bir kare geriden geliyor, uyarı ilk karede boş ve upuzun bir pano olarak
	# parlıyordu. İki satıra inen yazı da ölçüsü oturana dek (bir kare) saydam durur
	var sarar := w > 900.0
	_qte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if sarar else TextServer.AUTOWRAP_OFF
	_qte.modulate.a = 0.0 if sarar and (_qte_girdi.is_empty() or _qte_girdi[0] != _qte.text) and is_inside_tree() else 1.0
	w = minf(w, 900.0)
	_qte.custom_minimum_size = Vector2(w, 44 if soz else 60)
	_qte.size = Vector2(w, 0)
	_qte.reset_size()
	var c := get_viewport().get_visible_rect().size * 0.5
	_qte.position = c + Vector2(-w * 0.5, 120)
	if soz:
		_qte.position.y = minf(_qte.position.y, _sub_box.position.y - _qte.size.y - 8.0)
	_qte_cikti = [_qte.size, _qte.position, _qte.custom_minimum_size]
	_qte_girdi = girdi
	if _qte_cikti == once:
		_qte_ayni += 1
	# Yazıyı bir kez veren yer için ölçüm bir sonraki karede yinelenir: ilki eski genişlikle sarıp kutuyu dört satır boyunda
	# bırakıyordu (tüfeğin önünde ekranın dibine inen koyu pano, 26)
	if _qte_ayni < 2 and is_inside_tree() and not get_tree().process_frame.is_connected(_qte_yerles):
		get_tree().process_frame.connect(_qte_yerles, CONNECT_ONE_SHOT)


var _qte_dar := false      # altyazı açık: uyarı küçük yazıyla altyazının üstünde
var _qte_girdi: Array = []
var _qte_cikti: Array = []
var _qte_ayni := 0


var _chase_track: Control


## Kovalama çubuğu: tehlike (kırmızı) nabız gibi parlar
func _chase_ciz() -> void:
	var r := Rect2(Vector2(6, 5), Vector2(348, 10))
	G.oluk(_chase_track, r)
	var oran := clampf(_chase_bar.size.x / 360.0, 0.0, 1.0)
	var acil := _chase_bar.color.is_equal_approx(Color("ff5a4a"))
	G.bolge(_chase_track, r, 0.0, oran, _chase_bar.color, (0.35 + 0.35 * sin(Time.get_ticks_msec() * 0.011)) if acil else 0.0)
	if oran > 0.02:
		G.ibre(_chase_track, r, r.position.x + r.size.x * oran, G.KREM)


## Kovalayanın yakınlığı: 0 (uzak) .. 1 (yakaladı)
var _music_before_chase := ""
var chase_music := "chase"   # bölüm değiştirebilir (13: geri sayım, 16: tavuk)
var _chase_tehlike := false     # gerçek kovalama ya da dar süre (gece saati, şüphe, tarayıcı değil): defter kartı bekler
var _chase_kacis := false     # çubuk kovalama/süre mi (true), kaynak mı (nefes, merak)


## chase = false: kovalama değil, bir kaynak çubuğu (nefes, mum, kapının sağlamlığı): müzik değişmez, dolu çubuk iyi (açık
## mavi), azaldıkça turuncu ve kırmızı.
## chase = false, music = false: DOLAN İŞ çubuğu (çekiç, kazı, soğutma): müzik yok, renk hep açık mavi (kaynak renkleriyle işe
## başlayan oyuncu kırmızı çubuk görüyordu).
func set_chase(label_text: String, v: float, chase := true, music := true) -> void:
	if label_text != "" and not _chase_box.visible:
		_music_before_chase = ""
		if chase and music and Audio.current_music() != "chicken":
			_music_before_chase = Audio.current_music()
			Audio.music(chase_music, 0.6)
	elif label_text == "" and _chase_box.visible and _music_before_chase != "":
		Audio.music(_music_before_chase)
		_music_before_chase = ""
	_chase_kacis = chase
	_chase_tehlike = chase and music
	_chase_box.visible = label_text != ""
	(_chase_box.get_child(0) as Label).text = label_text
	_place_chase()
	_chase_bar.size = Vector2(360.0 * clampf(v, 0.0, 1.0), 10)
	if chase:
		_chase_bar.color = Color("ff5a4a") if v > 0.6 else Color("ffb13b")
	elif not music:
		_chase_bar.color = Color("7cc8ff")
	else:
		_chase_bar.color = Color("7cc8ff") if v > 0.5 else (Color("ffb13b") if v > 0.25 else Color("ff5a4a"))
	_chase_track.queue_redraw()


## Göstergede eşik çentiği ve altında kısa adı: oyuncu neye yetişmesi gerektiğini görür (11'dekinin ortak hâli)
func gosterge_esik(oran: float, yazi: String) -> void:
	_chase_track.custom_minimum_size.y = 38.0
	var x := 6.0 + 348.0 * oran
	var c := ColorRect.new()
	c.color = Color("f2e6c9")
	c.position = Vector2(x - 1.0, 2.0)
	c.size = Vector2(2.0, 16.0)
	_chase_track.add_child(c)
	var l := _label(yazi, 14, Color("f2e6c9"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size = Vector2(120.0, 18.0)
	l.position = Vector2(x - 60.0, 18.0)
	_outline(l, 5)
	_chase_track.add_child(l)


## Kovalama/sayaç çubuğu HEDEF kutusuyla çakışmasın: kutunun altına iner. Yerleşim yenilenince (_relayout) ve hedef
## değişince de çağrılır: eskiden yalnız set_chase'te hesaplanıyor, _relayout 112 px'e geri koyuyordu; 24O'da "Ay geri
## gelene kadar" sayacı hedef yazısının içine düşüyordu (görsel denetim)
func _place_chase() -> void:
	if _chase_box == null or _objective_box == null:
		return
	var top := 112.0
	if _objective_box.visible and _chase_box.visible:
		var ob := Rect2(_objective_box.position, _objective_box.get_combined_minimum_size().max(_objective_box.size))
		if ob.end.x > _chase_box.position.x and ob.end.y + 8.0 > top:
			top = ob.end.y + 8.0
	_chase_box.position.y = top


## Tırmanma nefesi (Traversal her fizik adımında çağırır); halka ilk gerektiğinde kurulur.
var _stamina: StaminaRing


func set_stamina(v: float, on: bool, tired: bool) -> void:
	if _stamina == null:
		if not on:
			return
		_stamina = StaminaRing.new()
		add_child(_stamina)
		move_child(_stamina, _crosshair.get_index() + 1)
	_stamina.show_value(v, on and not cinematic, tired)


func set_underwater(on: bool) -> void:
	_underwater.visible = on
	Flame.update_day(get_viewport())
	var gun := lerpf(0.26, 1.0, Flame._day)      # gece suyun altı karanlıktır (gündüzün camgöbeği kalıyordu)
	_underwater.color = Color(0.1 * gun, 0.35 * gun, 0.45 * gun, 0.55)
	Audio.set_underwater(on)
	(load("res://scripts/player/yuzme.gd") as GDScript).call("sis", self, on)      # suyun altı bulanık


## "Bütçe yetmedi" haritası: ok çizilir, Hikmet yorum yapar.
func budget_map(title_text: String, from_text: String, to_text: String, seconds := 3.0, kuzeyden := false) -> void:
	var m := BudgetMap.new()
	m.kuzeyden = kuzeyden
	m.title = title_text
	m.from_label = from_text
	m.to_label = to_text
	add_child(m)              # harita HUD'un (mini harita, Zaman Perdesi) üstünde, altyazının altında
	move_child(_sub_box, -1)
	if _fast():
		m.progress = 1.0
		await get_tree().process_frame
		m.queue_free()
		return
	var tw := _tw()
	tw.tween_property(m, "progress", 1.0, seconds * 0.7)
	await get_tree().create_timer(seconds, false).timeout
	m.queue_free()


## Sahne kararırken ya da bir kart çıkarken geçici ipuçları silinir: bir önceki anın "A/D ile dengede kal"
## gibi istemleri yeni sahnede (hücre, başka yer) asılı kalmasın. Hedef ve konuşma kutusu dokunulmaz.
func clear_transient() -> void:
	# Tarih Defteri / keşif kartı karartmada kapanır (Perde I kapanışında karanlığın üstünde parlak kalıyordu)
	for pnl in [_lore_panel, _disc_panel]:
		if is_instance_valid(pnl):
			pnl.queue_free()
	if _prompt:
		_prompt.text = ""
		# Oyuncu aynı nesneye bakmaya devam ediyorsa "E · ..." istemi bir sonraki karede geri gelsin
		var sc := get_tree().current_scene if is_inside_tree() else null
		var pl = sc.get("player") if sc else null
		if pl is Player:
			(pl as Player).focus_id = ""
	if _qte:
		set_qte("")
	if _red_label:
		set_red_progress(0.0)
	if _chase_box and _chase_box.visible:
		set_chase("", 0.0)


## Basılı tutma çubuğu. label: çubuğun altındaki yazı (boşsa "kırmızı düğme"; ara bölümde "Kızarıyor…" gibi).
func set_red_progress(v: float, label := "") -> void:
	_red_label.text = label if label != "" else tr("UI_RED_HOLD")
	_red_label.visible = v > 0.0
	_red_box.visible = v > 0.0
	if _red_box.visible:      # açık istem varsa onun altına iner (iki satırlı istemin ikinci satırını örtüyordu)
		var ist := _prompt.visible and _prompt.text != ""
		_red_box.position.y = get_viewport().get_visible_rect().size.y * 0.5 + (52.0 + _prompt.get_line_count() * float(_prompt.get_line_height()) if ist else 64.0)
		_red_label.position.y = _red_box.position.y + 4.0      # yazı ve dolan çubuk kutunun çocuğu değil: birlikte iner
		_red_bar.position.y = _red_box.position.y + 32.0
	_red_bar.size = Vector2(200.0 * clampf(v, 0.0, 1.0), 8)


func update_bag(bag: Array) -> void:
	bosalt(_bag_strip)
	_bag_strip.visible = not cinematic         # sinematikte gizli kalır (telsizli replik şeridi geri getiriyordu)
	for i in 5:
		var slot := ColorRect.new()
		slot.custom_minimum_size = Vector2(52, 52)
		slot.color = Color(1, 1, 1, 0.0 if bag.is_empty() else 0.08)      # çanta boşken gökyüzünde beş soluk kare duruyordu
		if i < bag.size():
			slot.color = Color(0, 0, 0, 0)
			var ic := TextureRect.new()
			ic.texture = load(ART + "icons/%s.svg" % bag[i])
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.size = Vector2(52, 52)
			slot.add_child(ic)
			var l := _label(str(i + 1), 13, Color("1d2330"))
			l.remove_theme_color_override("font_shadow_color")
			slot.add_child(l)
			l.position = Vector2(8, 5)
			# Şarjlı eşya: kalan şerit/avuç/bardak (×3), koyu bir rozetin içinde (açık renkli simgenin üstünde okunsun)
			if GameState.CHARGES.has(bag[i]):
				var badge := PanelContainer.new()
				var bs := StyleBoxFlat.new()
				bs.bg_color = Color(0.08, 0.09, 0.11, 0.9)
				bs.set_corner_radius_all(7)
				bs.content_margin_left = 4
				bs.content_margin_right = 4
				bs.content_margin_top = 0
				bs.content_margin_bottom = 0
				badge.add_theme_stylebox_override("panel", bs)
				badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
				var cl := _label("×%d" % _charge_of(bag[i]), 13, Color("ffd24a"))
				badge.add_child(cl)
				slot.add_child(badge)
				badge.position = Vector2(27, 33)
		if i + 1 == _held and i < bag.size():
			var frame := ReferenceRect.new()
			frame.border_color = G.ALTIN
			frame.border_width = 3.0
			frame.editor_only = false
			frame.size = Vector2(52, 52)
			frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot.add_child(frame)
		_bag_strip.add_child(slot)
	# Açık çanta paneli
	bosalt(_bag_list)
	_bag_list.add_child(_label(tr("UI_BAG_TITLE") + "  %d/5" % bag.size(), 18, G.ALTIN))
	for i in 5:
		var txt := "%d. %s" % [i + 1, Items.gorunen_ad(bag[i], self) if i < bag.size() else tr("UI_BAG_EMPTY")]
		if i < bag.size() and GameState.CHARGES.has(bag[i]):
			txt += "  ·  " + charge_text(bag[i], _charge_of(bag[i]))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var ic2 := TextureRect.new()
		ic2.custom_minimum_size = Vector2(34, 34)
		ic2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic2.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		if i < bag.size():
			ic2.texture = load(ART + "icons/%s.svg" % bag[i])
		row.add_child(ic2)
		row.add_child(_label(txt, 18, Color.WHITE if i < bag.size() else Color(1, 1, 1, 0.4)))
		_bag_list.add_child(row)
	# Cep: çantanın gözlerine girmeyen, 1453'te bulunan eşyalar (yedek fes, Misafir İzni)
	var pk := GameState.pocket()
	if not pk.is_empty():
		var names: Array = []
		for id in pk:
			names.append(Items.gorunen_ad(id, self))
		_bag_list.add_child(_label(tr("UI_BAG_POCKET") % " · ".join(names), 16, Color("ffd24a")))
	_bag_list.add_child(_label(tr("UI_BAG_LOCKED") if bag_locked else GameState.tus_satiri("UI_BAG_HINT"), 13, Color(1, 1, 1, 0.6)))
	_place_bag_box.call_deferred()


## Şarj (garajda seçilirken eşya henüz çantada değilse tam şarj).
func _charge_of(id: String) -> int:
	return GameState.charge(id) if id in GameState.bag else int(GameState.CHARGES.get(id, 1))


## "2 şerit", "1 cup": şarj birimiyle.
static func charge_text(id: String, n: int) -> String:
	var u := "UNIT_%s_1" % id.to_upper() if n == 1 else "UNIT_%s" % id.to_upper()
	return TranslationServer.translate("UI_BAG_CHARGE") % [n, TranslationServer.translate(u)]


## Çanta değişti (GameState.bag_changed): şerit yenilenir, köşede ne olduğu yazar. Bu bölümde çanta hiç
## gösterilmediyse (Nihat, Hikmet) yalnız bildirim çıkar.
func _on_bag_changed(item: String, event: String, use: String) -> void:
	if _bag_strip.get_child_count() > 0:
		var vis := _bag_strip.visible
		update_bag(GameState.bag)
		_bag_strip.visible = vis
	var nm := Items.gorunen_ad(item, self)
	var where: String = GameState.use_text(use)
	match event:
		"spend":
			_toast(tr("UI_ITEM_SPENT") % [nm, charge_text(item, GameState.charge(item))], C_ACCENT, 3.2)
		"empty":
			_toast(tr("UI_ITEM_EMPTY") % [nm, where], Color("ffb27a"), 4.5)
		"give":
			_toast(tr("UI_ITEM_GIVEN") % [nm, where], Color("ffd24a"), 4.5)
		"gain":
			_toast(tr("UI_ITEM_POCKET" if GameState.in_pocket(item) else "UI_ITEM_GAINED") % nm, Color("6ff2c8"), 4.0)
		"lose":
			_toast(tr("UI_ITEM_LOST") % [nm, where], Color("ff8a7a"), 4.5)


## Eşya bitti ya da birine verildi: Tolga sonuncusunun nereye gittiğini söyler (GameState.gone_text). Eşya çantadaysa
## ya da bu oyunda hiç olmadıysa sessiz geçer.
func say_gone(item: String) -> void:
	var t := GameState.gone_text(item)
	if t != "":
		await say("SPK_TOLGA", t)


## Elde tutulan eşya: çanta şeridinde çerçeve ve altında adı (0 = Telsiz-Kumanda).
var _held_item := ""


func set_held(i: int, item: String) -> void:
	_held = i
	_held_item = item
	if _held_label == null:
		_held_label = _label("", 14, G.KREM)
		_outline(_held_label, 6)            # "Elde: ..." açık zeminde okunmuyordu
		_held_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		# ASCI 44: açık gökte ve toprakta okunmuyordu: öbür kutularla aynı koyu zemin, yalnız yazı kadar
		var hz := StyleBoxFlat.new()
		hz.bg_color = Color(C_PANEL, 0.72)
		hz.set_corner_radius_all(5)
		hz.content_margin_left = 9
		hz.content_margin_right = 9
		hz.content_margin_top = 2
		hz.content_margin_bottom = 3
		_held_label.add_theme_stylebox_override("normal", hz)
		_held_label.modulate.a = 0.0 if dovus else 1.0
		add_child(_held_label)
		if _fade:
			move_child(_held_label, _fade.get_index())      # karartmanın altında: siyah karede parlak kalıyordu
		_relayout()
	var eski := _held_label.text
	if i < 0:
		_held_label.text = GameState.tus_satiri("UI_HELD") % tr("UI_HELD_EMPTY")
	else:
		var pl = get_tree().current_scene.get("player") if get_tree().current_scene else null
		var pocket: bool = item == "" and pl is Player and not (pl as Player).remote_out()
		_held_label.text = GameState.tus_satiri("UI_HELD") % (Items.gorunen_ad(item, self) if item != "" else tr("UI_HELD_POCKET" if pocket else "UI_HELD_REMOTE"))
		if not GameState.pad:       # kolda "eli boşalt" klavye tuşunu (X) göstermesin; kol düğmesi bağlanınca eklenecek
			_held_label.text += "   " + tr("UI_HELD_FREE_HINT") % GameState.key_name("hands_free")
	if _held_label.text != eski:
		_held_kal = 7.0
	_held_label.visible = _bag_strip.visible
	_held_yer(get_viewport().get_visible_rect().size if is_inside_tree() else Vector2(1280, 720))
	_toast_it()
	update_bag(GameState.bag)


## Eldeki eşya yazısı sağ üstte, yazı kadar geniş (sağ kenarı sabit)
func _held_yer(vs: Vector2) -> void:
	_held_label.size = Vector2.ZERO
	_held_label.reset_size()
	_held_label.position = Vector2(vs.x - 22.0 - _held_label.size.x, 82)


## Eldeki eşyayı birine göstermek: ITEM_REACTIONS matrisi (10 eşya × 12 karakter).
const REACT_CHARS := Konusmacilar.TEPKI


var _replay_i := {}


## Sokak insanı konuşması (SideEvents.street_talk, StreetEye, show_reaction): konuşan KİŞİ belli. Kartın adı kişinin rol
## etiketi (UI_STREET_*; satır metni ve ses anahtarı değişmez), portresi kişinin kendi canlı kafası (LivePortrait: başlık,
## saç, sakal, ten, giysi aynen). Kameranın yüzü göremediği ya da kişinin uzak olduğu durumda portre GİZLENİR; stüdyoda
## kurulan başka bir yüz asla gösterilmez. Kişi, altyazı göründüğü anda konuşmaya başlar (ağzı oynar, oyuncuya döner) ve
## altyazı başka bir satırla değişince susar. Test okur: last_line_who / last_line_name.
var _street_who: Node3D
var _street_name := ""
var _street_tk := ""
var _street_secs := 4.0
var _street_held: Node3D
var last_line_who: Node3D
var last_line_name := ""


func street_bark(who: Node3D, role: String, text_key: String, seconds := 4.0, interrupt := false) -> void:
	if who == null or not is_instance_valid(who) or not who.is_inside_tree():
		return
	_street_who = who
	_street_name = SideEvents.role_label(role)
	_street_tk = GameState.line_variant(text_key)
	_street_secs = seconds          # sesi uzunsa bark uzatır
	_bark_srcs[_street_tk] = who          # ses konuşan kişinin olduğu yerden gelir (uzaklık, sağ/sol)
	bark(SideEvents.street_speaker(text_key), text_key, seconds, interrupt)


## Tanık sözü: Nihat'ı gören KİŞİ söyler (altyazıda adı `name_key`, portresi kendi yüzü, ağzı oynar); konuşmacıyı (ses) çağıran
## seçer. Ses kişinin olduğu yerden gelir: uzaklaştıkça kısılır (30 m'de ~12 dB), sağ/sol yönü olur.
func witness_bark(who: Node3D, name_key: String, speaker_key: String, text_key: String, seconds := 2.6) -> void:
	if who == null or not is_instance_valid(who) or not who.is_inside_tree():
		return
	_street_who = who
	_street_name = name_key
	_street_tk = GameState.line_variant(text_key)
	_street_secs = seconds
	_bark_srcs[_street_tk] = who
	bark(speaker_key, text_key, seconds)


## Ayak üstü sözün ses kaynağı (söz anahtarı -> konuşan düğüm); bark çalmaya başlarken tüketir
var _bark_srcs := {}
var _voice_panner: AudioEffectPanner
const SRC_NEAR := 3.0
const SRC_FAR := 30.0
const SRC_FAR_DB := -12.0


## Kaynak düğümün dinleyiciye göre kısılma (dB) ve sağ/sol değeri
func _src_mix(src: Node3D) -> Vector2:
	var cam := get_viewport().get_camera_3d()
	if cam == null or not cam.is_inside_tree():
		return Vector2.ZERO
	var at := src.global_position + Vector3(0, 1.4, 0)
	var d := cam.global_position.distance_to(at)
	var db := SRC_FAR_DB * smoothstep(SRC_NEAR, SRC_FAR, d)
	var loc := cam.global_transform.affine_inverse() * at
	var side := loc.x / maxf(0.001, Vector2(loc.x, loc.z).length())
	return Vector2(db, clampf(side * 0.8 * smoothstep(1.0, 8.0, d), -0.8, 0.8))


func _set_voice_pan(v: float) -> void:
	if _voice_panner == null:
		if absf(v) < 0.001:
			return
		var bi := AudioServer.get_bus_index("Voice")
		if bi < 0:
			return
		_voice_panner = AudioEffectPanner.new()
		AudioServer.add_bus_effect(bi, _voice_panner)
	_voice_panner.pan = v


## bark çalmadan hemen önce: kaynak varsa ses kısılır/yönlenir ve söz sürerken izlenir; yoksa yön ortaya döner.
## (say yolu da aynı oynatıcıyı kullanır: oynatıcı başka sese geçince ya da susunca yön ortaya döner.)
func _voice_follow(text_key: String) -> void:
	var src = _bark_srcs.get(text_key)
	_bark_srcs.erase(text_key)
	if not (src is Node3D) or not is_instance_valid(src) or not (src as Node3D).is_inside_tree():
		_set_voice_pan(0.0)
		return
	var node := src as Node3D
	var base := _voice.volume_db
	var stream := _voice.stream
	var m := _src_mix(node)
	_voice.volume_db = base + m.x
	_set_voice_pan(m.y)
	await get_tree().process_frame
	while is_inside_tree() and (_voice.playing or get_tree().paused) and _voice.stream == stream and is_instance_valid(node) and node.is_inside_tree():
		m = _src_mix(node)
		_voice.volume_db = base + m.x
		_set_voice_pan(m.y)
		await get_tree().process_frame
	if _voice.stream == stream:
		_voice.volume_db = base
	_set_voice_pan(0.0)


## Sokak sözü için hud meşgul mü (ayak üstü tepki sözü ancak sessizken söylenir)
func street_busy() -> bool:
	return get_tree().paused or cinematic or line_open or is_talking() or _chain_running > 0 or _say_waiting > 0 \
		or is_choosing() or (_voice != null and _voice.playing)


## YAYA-1: replik ya da arka plan konuşması sürüyor (kutu açık, zincirin iki satırı arası, sıradaki replik bekliyor):
## dolaşan yabancıyla "E · Konuş" istemi ve etkileşimi çıkmaz (Player._update_focus, SideEvents.interact). Kutudaki söz
## sokak insanının kendi sözüyse (street_bark) engel değil: onunla konuşma eskisi gibi sürer.
func yabanci_susar() -> bool:
	return line_open or _chain_running > 0 or _say_waiting > 0 or (is_talking() and last_line_who == null)


func _street_line(text_key: String) -> bool:
	return _street_who != null and is_instance_valid(_street_who) and text_key == _street_tk




func show_reaction(target: String, item: String) -> void:
	if target == "npc:crowd":
		# Sokaktaki kişi: eşya tepkisini o kişi söyler (adı rol etiketi, portresi kendi yüzü); satır ve ses aynı
		var fw := SideEvents.street_focus(get_tree())
		var ctx := SideEvents.street_ctx(get_tree())
		var role := SideEvents.street_role(fw, ctx)
		var sk := "REACT_SOLDIER_%s" % item.to_upper()
		var cs := SideEvents.crowd_set(get_tree())
		var ck := "REACT_CROWD_%s_%s" % [cs, item.to_upper()]
		var spk: String = SideEvents.CROWD_SPEAKER[cs]
		var key: String = ck if tr(ck) != ck else "REACT_CROWD_%s_ANY" % cs
		if role in ["OSMSOL", "JAN", "AZAP"] and tr(sk) != sk:
			spk = "SPK_SOLDIER"
			key = sk
		if fw != null and not SideEvents.street_story(fw):
			street_bark(fw, role, key, 5.0, true)
		else:
			bark(spk, key, 5.0)
		return
	var who := target.trim_prefix("npc:").get_slice(":", 0)   # "clerk:2" -> "clerk", "npc:kid" -> "kid"
	if REACT_CHARS.has(who):
		var c: Array = REACT_CHARS[who]
		# Tekrar oynayan (bir final görmüş) oyuncuya ana karakterlerden arada yeni espri
		var rk := "REACT_%s_REPLAY" % c[0]
		if FinalReview.seen_count() > 0 and randf() < 0.35 and tr(rk + "_1") != rk + "_1":
			var ri := int(_replay_i.get(rk, 0))
			_replay_i[rk] = ri + 1
			var k2 := "%s_%d" % [rk, ri % 5 + 1]
			if tr(k2) != k2:
				bark(c[1], k2, 5.5)
				return
		var key := "REACT_%s_%s" % [c[0], item.to_upper()]
		if tr(key) != key:
			bark(c[1], key, 5.5)
			return
	if target.begins_with("item:") or target in ["panel", "face", "table", "exit", "mirror"] or target.begins_with("shelf_"):
		bark("SPK_TOLGA", "ITEM_SHOW_THING", 2.5)
	else:
		bark("SPK_TOLGA", "ITEM_SHOW_PERSON", 3.0)


## Yan görev ilerlemesi: köşede bir rozet (selfie fotoğrafını Player.selfie_shot çeker).
func quest_update(item: String, _target: String, done: bool) -> void:
	var q: Dictionary = Quests.LIST[item]
	var text := tr("UI_QUEST_DONE") % tr(Quests.title_key(item)) if done else \
		tr("UI_QUEST_PROGRESS") % [tr(Quests.title_key(item)), Quests.progress_of(item), int(q["need"])]
	_toast(text, Color("ffd24a") if done else C_ACCENT, 4.5 if done else 2.8)
	Audio.sfx("stamp" if done else "ui_confirm", -6.0 if done else -10.0)
	if done and tr("QUEST_%s_DONE" % item.to_upper()) != "QUEST_%s_DONE" % item.to_upper():
		_gorev_sozu("QUEST_%s_DONE" % item.to_upper())


## Görevin bitiş sözü o ana bağlı değildir: konuşmanın ortasında biten görevde bark onu 6 sn bekletip atıyordu.
## Bir saniyelik ilk sessizlikte söylenir (konuşmanın iki satırı arasına da girmez).
func _gorev_sozu(key: String) -> void:
	await get_tree().create_timer(1.2, false).timeout
	var sessiz := 0.0
	var w := 0.0
	while not _fast() and sessiz < 1.0 and w < 120.0:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		w += dt
		sessiz = 0.0 if yabanci_susar() or _voice.playing else sessiz + dt
	bark("SPK_NIHAT" if nihat_mode else "SPK_TOLGA", key, 3.5)


## Tarih Defteri sayfası: sol altta parşömen panel (akış durmaz), birkaç saniye sonra söner.
var _lore_panel: Control


var _foto_kart: Control
var _lore_sira := 0

## Ekranda oyuncunun o an tuşla sürdüğü bir gösterge var mı (denge, ritim, mini oyun)
func _is_gostergesi() -> bool:
	return get_children().any(func(c: Node) -> bool:
		return (c is BalanceMeter or c is RowMeter or c is MiniGame) and (c as CanvasItem).visible and (c as CanvasItem).modulate.a > 0.05)


## Süreli iş sürüyor (32o Rum ateşi): defter kartı iş bitince açılır
var kart_beklesin := false
const KART_SURE := 11.0      # defter kartı ekranda (sn)
const KART_OKUNDU := 5.0      # bundan az kaldıysa tehlike geçince yeniden açılır


## Oyuncu canıyla uğraşıyor: karşısında dövüşen var ya da kovalama ya da dar süre göstergesi açık. Defter kartı karşısındakini örtmez;
## her bölümde kendiliğinden (bölüm ayrıca yazmaz).
func _kart_tehlike() -> bool:
	return kart_beklesin or (not _fast() and ((_chase_box.visible and _chase_tehlike) or get_tree().get_first_node_in_group("active_duel") != null))


## Defter ve keşif kartı aynı anda açılmaz (biri öbürünün yazısını örtüyordu): ikincisi birincinin sönmesini bekler
func _kart_acik(p) -> bool:
	return is_instance_valid(p) and not (p as Node).is_queued_for_deletion()


## Açık kart tehlike başlayınca 0,3 sn'de söner; okunacak kadar kalmadıysa sonra yeniden açılır
## ac: kartı yeniden açan çağrı (yerine yenisi geldiyse kendisi hiçbir şey yapmaz)
func _kart_gozle(p: Control, tw: Tween, ac: Callable) -> void:
	var t := 0.0
	while is_instance_valid(p) and not p.is_queued_for_deletion() and is_inside_tree():
		if _kart_tehlike():
			if tw and tw.is_valid():
				tw.kill()
			var s := _tw()
			s.tween_property(p, "modulate:a", 0.0, 0.3)
			s.tween_callback(p.queue_free)
			if t < KART_OKUNDU:
				ac.call()
			return
		await get_tree().process_frame
		if is_inside_tree() and not get_tree().paused:
			t += get_process_delta_time()


func lore_page(id: String) -> void:
	# İş göstergesi (33o: denge çubuğunun A tuşu, hedef sayacı) ya da fotoğraf kartı ekrandayken kart bekler; sayfa zaten defterde
	_lore_sira += 1
	var sira := _lore_sira
	var bek := 0.0
	while _kart_tehlike() or _kart_acik(_disc_panel) or (bek < 60.0 and not _fast() and (_is_gostergesi() or is_instance_valid(_foto_kart))):
		await get_tree().process_frame
		if not is_inside_tree() or sira != _lore_sira:      # sonraki sayfa geldi: yalnız o gösterilir
			return
		if not get_tree().paused and not _kart_tehlike():
			bek += get_process_delta_time()
	if is_instance_valid(_lore_panel):
		_lore_panel.queue_free()
	var key := "LORE_" + id.to_upper()
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("efe2c0")
	sb.border_color = Color("8a6a3a")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 12
	sb.content_margin_bottom = 14
	p.add_theme_stylebox_override("panel", sb)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	p.add_child(v)
	var head := Label.new()
	head.text = tr("UI_LORE_HEAD") % [Lore.found_count(), Lore.total()]
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", Color("8a4a2a"))
	v.add_child(head)
	var t := Label.new()
	t.text = tr(key + "_T")
	t.add_theme_font_size_override("font_size", 22)
	t.add_theme_color_override("font_color", Color("3a2412"))
	v.add_child(t)
	var body := Label.new()
	body.text = _lore_yazi(key)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size = Vector2(430, 0)
	body.add_theme_font_size_override("font_size", 17)
	body.add_theme_color_override("font_color", Color("3a2a1a"))
	v.add_child(body)
	add_child(p)
	_lore_panel = p
	p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	await get_tree().process_frame
	if not is_instance_valid(p) or not is_inside_tree():
		return
	var vp := get_viewport().get_visible_rect().size
	p.position = Vector2(vp.x - p.size.x - 24, vp.y * 0.62 - p.size.y)     # sağda: soldaki konuşanı örtüyordu
	if get_children().any(func(c: Node) -> bool: return c is GunDrill and (c as GunDrill).visible):      # top başında sağda iş listesi var: kart hedefin altında, solda
		p.position = Vector2(24, vp.y * 0.25)      # iki satırlık hedefin altı
	p.modulate.a = 0.0
	var tw := _tw()
	tw.tween_property(p, "modulate:a", 1.0, 0.3)
	tw.tween_interval(0.05 if _fast() else KART_SURE)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)
	_kart_gozle(p, tw, func() -> void:
		if sira == _lore_sira:
			lore_page(id))


## Keşif kartı (Yaşayan İstanbul, docs/CITY_LIFE.md §2): bir tarihî yapıya ilk kez yaklaşınca üstte ortada yapının
## adı ve kısa tarihi. Tarih Defteri sayfasıyla aynı kâğıt üslubu; birkaç saniye kalır, oyunu durdurmaz.
var _disc_panel: Control
var _disc_sira := 0


func discovery_card(name_key: String, info_key: String, found: int, total: int) -> void:
	_disc_sira += 1
	var sira := _disc_sira
	while _kart_tehlike() or _kart_acik(_lore_panel):
		await get_tree().process_frame
		if not is_inside_tree() or sira != _disc_sira:
			return
	if is_instance_valid(_disc_panel):
		_disc_panel.queue_free()
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("efe2c0")
	sb.border_color = Color("b08a3a")
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(6)
	sb.content_margin_left = 20
	sb.content_margin_right = 20
	sb.content_margin_top = 10
	sb.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	p.add_child(v)
	var head := Label.new()
	head.text = tr("UI_DISCOVERED") % [found, total]
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", Color("8a4a2a"))
	v.add_child(head)
	var t := Label.new()
	t.text = tr(name_key)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", Color("3a2412"))
	v.add_child(t)
	var body := Label.new()
	body.text = _lore_yazi(info_key)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.custom_minimum_size = Vector2(460, 0)
	body.add_theme_font_size_override("font_size", 17)
	body.add_theme_color_override("font_color", Color("3a2a1a"))
	v.add_child(body)
	p.modulate.a = 0.0      # yerine konana dek görünmez (ilk karede sol üstte hedefin üstünde beliriyordu)
	add_child(p)
	_disc_panel = p
	Audio.sfx("paper_tear", -18.0, 1.6)
	await get_tree().process_frame
	if not is_instance_valid(p) or not is_inside_tree():
		return
	var vp := get_viewport().get_visible_rect().size
	p.position = Vector2((vp.x - p.size.x) * 0.5, _ust_bos((vp.x - p.size.x) * 0.5, p.size.x))
	if p.position.y > vp.y * 0.33:      # sağdaki bildirimler kartı ekranın ortasına itiyorsa sola, hedef kutusunun altına konur
		p.position = Vector2(24.0, _ust_bos(24.0, p.size.x))
	p.modulate.a = 0.0
	var tw := _tw()
	tw.tween_property(p, "modulate:a", 1.0, 0.4)
	tw.tween_interval(0.05 if _fast() else 7.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.8)
	tw.tween_callback(p.queue_free)
	_kart_gozle(p, tw, func() -> void:
		if sira == _disc_sira:
			discovery_card(name_key, info_key, found, total))


## Tarih Defteri yazısı: düzeltilmiş hâli varsa o (strings.csv'de var olan satır ezilmez, yanına "_V2" eklenir)
func _lore_yazi(key: String) -> String:
	var yeni := tr(key + "_V2")
	return yeni if yeni != key + "_V2" else tr(key)


## Üstte ortaya konan kartın yüksekliği: aynı sütundaki hedef kutusu, sayaç çubuğu, "Elde: …" satırı ve bildirimlerin altı
func _ust_bos(x: float, en: float) -> float:
	var y := 70.0
	for c: Control in [_objective_box, _held_label, _chase_box] + _toasts:
		if is_instance_valid(c) and c.visible and c.modulate.a > 0.05:
			var k := Rect2(c.position, c.get_combined_minimum_size().max(c.size))
			if k.position.x < x + en and k.end.x > x:
				y = maxf(y, k.end.y + 8.0)
	return y


## Başarım açıldı: altın rozet (görev rozetinin biraz altında), mühür sesi.
func achievement_toast(id: String) -> void:
	get_tree().create_timer(0.6, false).timeout.connect(func():
		_toast(tr("UI_ACH_UNLOCKED") % tr(Achievements.title_key(id)), Color("ffcf4a"), 5.0, 140.0)
		Audio.sfx("stamp", -4.0))


var _toasts: Array[Control] = []


## Sağ üstte rozet; aynı anda birden çoksa alt alta dizilir.
func _toast(text: String, color: Color, seconds: float, _y := 90.0) -> void:
	while bitirici and is_inside_tree():
		await get_tree().process_frame
	var p := _panel()
	p.add_theme_stylebox_override("panel", Tema.kutu("bildirim"))      # bildirim de dönemin kâğıdında (koyu çağdaş kutuydu)
	var l := _label(text, 20, Tema.kagitta(color))
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0))
	# Uzun bildirim ("… verildi: Ayasofya'da saray halkının arasında; …") satıra bölünür
	if l.get_theme_font("font").get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x > TOAST_W:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = TOAST_W
	p.add_child(l)
	add_child(p)
	if _fade:
		move_child(p, _fade.get_index())      # bildirim karartmanın altında kalır (siyah karede parlak duruyordu)
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	# Alt alta: iki satırlık bildirim bir sonrakinin üstüne binmesin
	_toasts.append(p)
	p.tree_exited.connect(func(): _toasts.erase(p))
	if not is_inside_tree():
		return
	p.modulate.a = 0.0          # boyutu ölçülene dek görünmez (ilk karede sağ kenarda "Ce" diye kesik görünüyordu)
	for i in 2:                 # satırlara bölünen yazının boyu ikinci karede bellidir
		await get_tree().process_frame
		# Sahne bu karede değiştiyse HUD ağaçtan çıkmıştır (viewport yok): bildirim sessizce düşer
		if not is_inside_tree() or not is_instance_valid(p):
			return
	p.reset_size()
	var y := _toast_y(p)
	p.set_meta("ust", y)
	# Listenin altına inen bildirim ekranın ortası hizasındadır: geniş kalırsa "[E] …" isteminin üstüne biniyordu
	if y > TOAST_ORTA and p.size.x > TOAST_DAR + 40.0:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = TOAST_DAR
		for i in 2:
			await get_tree().process_frame
			if not is_inside_tree() or not is_instance_valid(p):
				return
		p.reset_size()
		y = _toast_y(p)
		p.set_meta("ust", y)
		_toast_it(_toasts.find(p) + 1)
	p.position = Vector2(get_viewport().get_visible_rect().size.x - p.size.x - 24, y)
	# Açık çantanın üstüne binmesin: çantanın soluna
	if _bag_box.visible and p.get_global_rect().intersects(_bag_box.get_global_rect()):
		p.position.x = maxf(24.0, _bag_box.position.x - p.size.x - 16.0)
	p.modulate.a = 0.0
	var tw := _tw()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_interval(0.05 if _fast() else seconds)
	tw.tween_property(p, "modulate:a", 0.0, 0.4)
	tw.tween_callback(p.queue_free)


## Bildirim sütununda p'nin yeri: "Elde: …" satırının (Nihat'ta sağ üstteki göstergelerin), ekranda duran önceki bildirimlerin
## ve açık Tarih Defteri kartının altı. Duran bildirimin gerçek yerine bakılır: üstteki sönünce yenisi, altta kalanın üstüne biniyordu
func _toast_y(p: Control) -> float:
	var y := 90.0
	if meters != null and meters.visible:
		y = meters.position.y + (152.0 if meters.persuade >= 0.0 else 82.0) + 10.0
	elif _held_label != null and _held_label.visible and not dovus:
		y = _held_label.position.y + _held_label.size.y + 6.0
	for t in _toasts:
		if t == p:
			break
		if is_instance_valid(t):
			y = maxf(y, float(t.get_meta("ust", y)) + t.get_combined_minimum_size().y + 8.0)
	if is_instance_valid(_lore_panel) and _lore_panel.visible and not _lore_panel.is_queued_for_deletion():
		var d := _lore_panel.get_global_rect()
		if y < d.end.y and y + p.get_combined_minimum_size().y > d.position.y:
			y = d.end.y + 8.0
	# Sağdaki sabit liste (topun adımları): ikinci bildirim altında kalıp okunmuyordu
	for l in get_tree().get_nodes_in_group("ust_liste"):
		var k: Rect2 = l.liste_kutusu()
		if k.has_area() and y < k.end.y and y + p.get_combined_minimum_size().y > k.position.y:
			y = k.end.y + 8.0
	return y


## Ekranda duran bildirimleri (bas'tan sonrakileri) gerekirse aşağı iter: üstteki kutu uzayınca ya da "Elde: …" satırı sonradan
## görününce üst üste biniyorlardı
func _toast_it(bas := 0) -> void:
	for t in _toasts.slice(bas):
		if is_instance_valid(t) and t.has_meta("ust"):
			var y := _toast_y(t)
			if y > float(t.get_meta("ust")):
				t.set_meta("ust", y)
				t.position.y = y


## Hazır bir kartı bildirim sütununa koyar (Siege.kose_karti): sonradan gelen rozetler altına dizilir, süresi dolunca sağa
## çekilir.
func kose_koy(p: Control, seconds: float) -> void:
	add_child(p)
	if _fade:
		move_child(p, _fade.get_index())
	_toasts.append(p)
	p.tree_exited.connect(func(): _toasts.erase(p))
	p.modulate.a = 0.0
	await get_tree().process_frame
	await get_tree().process_frame      # satırlara bölünen yazının boyu ikinci karede bellidir
	if not is_inside_tree() or not is_instance_valid(p):
		return
	p.reset_size()
	var y := _toast_y(p)
	p.set_meta("ust", y)
	var x := get_viewport().get_visible_rect().size.x - p.size.x - 24.0
	p.position = Vector2(x + 60.0, y)
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.3)
	tw.parallel().tween_property(p, "position:x", x, 0.45).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(seconds)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.parallel().tween_property(p, "position:x", x + 60.0, 0.5).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_callback(p.queue_free)


## Selfie: arayüzü bir kareliğine gizleyip ekranı çeker, albüme kaydeder, flaş ve polaroid gösterir.
## Son çekilen kare (tespit makinesinin baskısı bunu gösterir).
var last_snap: Image


## Kareyi albüme kaydeder, ekran beyaz parlar. polaroid=false: köşedeki fotoğraf kartını çağıran sonra gösterir
## (show_polaroid; tespit makinesi baskı çıkıp makine inince) ya da hiç göstermez (fotoğraf modu).
func snap_photo(who: String, polaroid := true) -> String:
	if GameState.autotest:
		return ""
	var was := visible
	visible = false
	# Ayrı katmandaki yazılı kartlar (tutanak kartı gibi) HUD'la gizlenmiyor, kareye giriyordu
	var kartlar: Array = find_children("*", "CanvasLayer", true, false) + get_tree().root.get_children()
	var can: Control = null      # can çubuğu (yazısı yok; katmanını oyuncu her karede açıyor)
	if get_tree().current_scene:
		kartlar += get_tree().current_scene.get_children()
		var oy = get_tree().current_scene.get("player")
		if oy is Player:      # kalkanın "Sana nişan alıyor!" yazısı oyuncunun içinde
			kartlar += (oy as Player).find_children("*", "CanvasLayer", true, false)
			can = (oy as Player).get("_hp_bar")
	kartlar = kartlar.filter(func(k: Node) -> bool:
		return k is CanvasLayer and k != self and k.visible and k.find_children("*", "Label", true, false).any(func(l: Node) -> bool: return (l as Label).is_visible_in_tree()))
	for k: CanvasLayer in kartlar:
		k.visible = false
	if can:
		can.visible = false
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if is_instance_valid(can):
		can.visible = true
	for k in kartlar:
		if is_instance_valid(k):
			(k as CanvasLayer).visible = true
	if not is_inside_tree():
		return ""
	var img := get_viewport().get_texture().get_image()
	visible = was
	DirAccess.make_dir_recursive_absolute(Quests.ALBUM_DIR)
	_watermark(img)
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	var path := Quests.ALBUM_DIR + "%s_%s.png" % [stamp, who]
	_foto_yaz(img.duplicate(), path)
	# Tespit karesi selfie değil: eskiden her kuşatma karesi "selfies" sayıyordu, on bölümde "Tarihle Selfie" kendiliğinden açılıyordu
	GameState.bump_stat("photo_mode_shots" if who == "photo" else ("tespit_shots" if who.begins_with("siege") else "selfies"))
	Audio.sfx("camera", -4.0)
	var flash := ColorRect.new()
	flash.color = Color.WHITE
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	_tw().tween_property(flash, "modulate:a", 0.0, 0.35).finished.connect(flash.queue_free)
	last_snap = img
	if polaroid:
		show_polaroid(who)
	return path


## HIZ: PNG'nin sıkıştırılıp yazılması arka planda (oyun flaştan önce donuyordu). Önce ".tmp" ada yazılır, bitince adını alır:
## albüm yarım dosyayı görmez. foto_bekle süren yazımı bitirtir: albüm okunmadan, sahne ve oyun kapanmadan önce.
static var _foto_is: Array[int] = []

static func _foto_yaz(img: Image, path: String) -> void:
	foto_bekle()
	_foto_is.append(WorkerThreadPool.add_task(func() -> void:
		if img.save_png(path + ".tmp") == OK:
			DirAccess.rename_absolute(path + ".tmp", path)))


static func foto_bekle() -> void:
	for i in _foto_is:
		Bekle.gorev(i)
	_foto_is.clear()


static var _wm: Array = []      # [en, küçültülmüş logo, şerit]


## Köşedeki fotoğraf kartı: beyaz çerçeve, altında "Tolga ve <kişi> · 1453" (tespitte "Tespit · <kare> · 1453").
## kare: PHOTO_<kim> yerine yazılacak ad (aynı makine o yolda başka bir şey çektiyse).
func show_polaroid(who: String, kare := "") -> void:
	if last_snap == null or not is_inside_tree():
		return
	var img := last_snap
	var vs := get_viewport().get_visible_rect().size
	var frame := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("f4f1ea")
	sb.set_content_margin_all(10)
	sb.content_margin_bottom = 8
	frame.add_theme_stylebox_override("panel", sb)
	var col := VBoxContainer.new()
	frame.add_child(col)
	var pic := TextureRect.new()
	pic.texture = ImageTexture.create_from_image(img)
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.custom_minimum_size = Vector2(300, 200)
	col.add_child(pic)
	var cap := Label.new()
	cap.text = (tr("UI_SIEGE_CAPTION") if who.begins_with("siege") else tr("UI_PHOTO_CAPTION")) \
		% (kare if kare != "" else tr("PHOTO_" + who.to_upper()))
	if who == "siege33o":
		cap.text = cap.text.replace("1453", "1452")      # Boğazkesen'in uyarı atışı 26 Kasım 1452
	# Uzun altyazı kartı genişletip ekranın sağından taşıyordu: resmin eninde, gerekirse iki satır
	cap.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cap.custom_minimum_size.x = 300.0
	cap.size.x = 300.0
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cap.add_theme_color_override("font_color", Color("1d2330"))
	cap.add_theme_font_size_override("font_size", 16)
	col.add_child(cap)
	add_child(frame)
	_foto_kart = frame
	# Sağdan girer, konuşma kutusunun, mini haritanın ve telsiz sinyalinin ÜSTÜNDE durur (alttan çıkıp sözün sağ ucunu ve
	# haritayı örtüyordu: 24o, 37o). Tarih Defteri kartı sağda açıksa soldan girer.
	var fh := frame.get_combined_minimum_size().y
	var alt := vs.y - 204.0
	if _sub_box.visible:
		alt = minf(alt, _sub_box.position.y - 14.0)
	if minimap and minimap.visible:
		alt = minf(alt, _signal_box.position.y if _signal_box.visible else minimap.position.y)
	var solda := is_instance_valid(_lore_panel) and _lore_panel.visible and _lore_panel.position.x > vs.x * 0.5
	var x0 := -360.0 if solda else vs.x + 20.0
	var x1 := 40.0 if solda else vs.x - 360.0
	frame.position = Vector2(x0, maxf(96.0, alt - fh - 22.0))
	frame.rotation = -0.04 if solda else 0.04
	var tw := _tw()
	tw.tween_property(frame, "position:x", x1, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(2.4)
	tw.tween_property(frame, "position:x", x0, 0.4)
	tw.tween_callback(frame.queue_free)


## Albüm fotoğrafının sağ alt köşesine oyunun logosu (paylaşılan her fotoğraf oyunu tanıtsın).
func _watermark(img: Image) -> void:
	var w := int(img.get_width() * 0.22)
	var pad := int(w * 0.04)
	if _wm.is_empty() or int(_wm[0]) != w:
		var tex := load("res://assets/art/posters/logo_wm.png") as Texture2D
		if tex == null:
			return
		var lg := tex.get_image()
		if lg == null:
			return
		lg.decompress()
		lg.convert(Image.FORMAT_RGBA8)
		var h := int(w * lg.get_height() / float(lg.get_width()))
		lg.resize(w, h, Image.INTERPOLATE_BILINEAR)
		# Okunsun diye arkasına yarı saydam koyu şerit
		var serit := Image.create(w + pad * 2, h + pad * 2, false, Image.FORMAT_RGBA8)
		serit.fill(Color(0.08, 0.09, 0.12, 0.55))
		_wm = [w, lg, serit]
	var logo: Image = _wm[1]
	var bg: Image = _wm[2]
	img.convert(Image.FORMAT_RGBA8)
	var at := Vector2i(img.get_width() - bg.get_width() - pad, img.get_height() - bg.get_height() - pad)
	img.blend_rect(bg, Rect2i(Vector2i.ZERO, bg.get_size()), at)
	img.blend_rect(logo, Rect2i(Vector2i.ZERO, logo.get_size()), at + Vector2i(pad, pad))


func toggle_bag(open: bool) -> void:
	_bag_box.visible = open
	_place_bag_box()


## İstem ekranın ortasında, artının altında. Çanta açıkken (garajda eşya seçerken) çantanın soluna kayar: uzun
## açıklama çantanın üstüne biniyordu.
func _place_prompt() -> void:
	if not is_inside_tree():
		return
	var vs := get_viewport().get_visible_rect().size
	var pw := minf(PROMPT_W, vs.x - 80.0)
	var cx := vs.x * 0.5
	if _bag_box.visible:
		var right := _bag_box.position.x - 24.0
		pw = minf(pw, right - 48.0)
		cx = minf(cx, right - pw * 0.5)
	_prompt.custom_minimum_size.x = pw
	_prompt.size.x = pw
	_prompt.position = Vector2(cx - pw * 0.5, vs.y * VIZOR_ALT - 46.0 if tus.vizor else vs.y * 0.5 + (104.0 if "\n" in _prompt.text else 36.0))      # açıklamalı istem eşyanın üstünü örtüyordu


## Açık çanta paneli sağa yaslanır: en uzun eşya adı ve şarjı da ekranda kalır (önceden sol kenarı sabitti, uzun satır
## sağdan taşıyordu). Silinen satırlar kare sonunda gider; yer bir sonraki karede de yeniden hesaplanır.
func _place_bag_box() -> void:
	if not is_inside_tree():
		return
	var vs := get_viewport().get_visible_rect().size
	_bag_box.reset_size()
	var w := _bag_box.get_combined_minimum_size().x
	_bag_box.position = Vector2(maxf(24.0, vs.x - w - 24.0), vs.y * 0.5 - 170)
	_place_prompt()


func is_bag_open() -> bool:
	return _bag_box.visible


# ---------------------------------------------------------------- diyalog

## Engelleyen replik: oyuncu devam tuşuna basana kadar bekler.
## Replik ekrandayken true: oyuncu yürüyemese de etrafa bakabilir (Player._look_ok).
var line_open := false
var acik_anahtar := ""      # ekranda açık (ya da en son açılan) repliğin anahtarı

## Yürürken konuşma: replik dizisini oyuncu serbestken arka planda söyler (çağıran beklemez). Bu sırada gelen başka
## bir say() dizinin bitmesini bekler (sözler üst üste binmez, sıra bozulmaz). lines: [[konuşan, anahtar], ...]
var _chain_running := 0
signal chain_done


func say_chain(lines: Array) -> void:
	await soz_akisi(lines)


## say_chain'in tarifli hâli: söz oyuncu serbestken akar, sıra ve ses aynıdır. satırlar: [[konuşan, anahtar], [konuşan, anahtar, Callable]]
## (Callable satır başlarken çağrılır: el hareketi, bir yere vurma). opts:
##   "konusan": Node3D, "menzil": 9.0   oyuncu ondan bu kadar uzaklaştıysa SIRADAKİ satır bekler, dönünce sürer (söz kaybolmaz)
##   "bekle": Callable -> bool          true döndükçe sıradaki satır bekler (yoldas durup oyuncuyu beklerken: func(): return y.bekliyor)
##   "is": true                         söz akarken oyuncunun E'si işindir, sözü geçmez (ekranda [E] istemi olmayan iş)
##   "birakilmaz": true                 kisiyle_konus bu akışı düşürmez, sonuna dek bekler (ana sahnenin sözü)
##   "is_sozu": ["ANAHTAR", ...]        oyuncunun işini anlatan sözler: düşerse kisiyle_konus onları konuşmadan sonra söyletir
## Bölüm akışı söz bitmeden ilerlemesin: `await hud.soz_akisi(...)` ya da sonradan `await hud.soz_bitsin()`.
func soz_akisi(lines: Array, opts := {}) -> void:
	_chain_running += 1
	_birakilmaz += 1 if opts.get("birakilmaz", false) else 0
	# İki iş sözü üst üste binebilir (18b): ilk başlayan eski hâli saklar, son biten geri koyar
	if opts.get("is", false):
		if _is_zinciri == 0:
			_is_once = konusurken_is
		_is_zinciri += 1
		konusurken_is = true
	for sira in lines.size():
		var l: Array = lines[sira]
		var bekledi := 0.0
		var cagri := ""
		while not GameState.autotest and not _zincir_kes and not _zincir_son and _soz_beklesin(opts):
			await get_tree().process_frame
			if not is_inside_tree():
				return
			# Uzaklaşan oyuncu sözün onu beklediğini bilmiyordu (34o, 35o: hedef boş, bölüm sessizce duruyordu).
			# Başka hedef yoksa konuşanı gösterir, oyuncu dönünce kaldırır.
			bekledi += get_process_delta_time()
			_soz_oyuncuyu_bekler = bekledi > 0.6
			if bekledi > 2.5 and cagri == "" and _hedef_ham == "" and is_instance_valid(opts.get("konusan")):
				cagri = tr("UI_OBJ_LISTEN_TO") % _konusan_adi(opts["konusan"], lines)
				set_objective(cagri, opts["konusan"], 1.9)
		_soz_oyuncuyu_bekler = false
		if cagri != "" and _hedef_ham == cagri:
			set_objective("")
		if _zincir_son and not _zincir_kes:      # kisiyle_konus: başlamamış sözler düşer, neyin düştüğü bilinir
			for d: Array in lines.slice(sira):
				_dusen.append([d[0], d[1], str(d[1]) in opts.get("is_sozu", [])])
			break
		if _zincir_kes:
			break
		if l.size() > 2 and (l[2] as Callable).is_valid():
			(l[2] as Callable).call()
		# Konuşanın ağzı oynasın (bölümlerin _h/_t yardımcılarındaki gibi)
		var who := find_speaker(l[0])
		var mouth := who != null and is_instance_valid(who) and "talking" in who
		if mouth:
			who.set("talking", true)
		_akan_is_sozu = str(l[1]) in opts.get("is_sozu", [])
		_ses_iste(l[1])
		if sira + 1 < lines.size():
			_ses_iste(lines[sira + 1][1])
		await say(l[0], l[1], true)
		if mouth and is_instance_valid(who):
			who.set("talking", false)
	_birakilmaz -= 1 if opts.get("birakilmaz", false) else 0
	if opts.get("is", false):
		_is_zinciri -= 1
		if _is_zinciri == 0:
			konusurken_is = _is_once
	_chain_running -= 1
	if _chain_running == 0:
		_zincir_kes = false
	chain_done.emit()


## Ana sahnenin bir repliği zincirin bitmesini bekliyor: uzaklaşan oyuncu artık beklenmez (yoksa ikisi de beklerdi)
var _zincir_beklenen := 0
var _is_zinciri := 0          # süren iş sözü sayısı ve ilkinden önceki konusurken_is
var _is_once := false


## Beklenen kişinin adı: satırlardan sahnede o kişiye ait olanı; bulunamazsa düğümün kendi "spk" işareti
func _konusan_adi(kim: Node3D, lines: Array) -> String:
	for l: Array in lines:
		if not _is_player_voice(l[0]) and find_speaker(l[0]) == kim:
			return tr(l[0])
	var spk := str(kim.get_meta("spk", kim.get_meta("speaker", "")))
	if spk != "":
		return tr(spk)
	for l: Array in lines:
		if not _is_player_voice(l[0]) and not l[0] in REMOTE_VOICES:
			return tr(l[0])
	return "..."


func _soz_beklesin(opts: Dictionary) -> bool:
	if _zincir_beklenen > 0:
		return false
	var b: Callable = opts.get("bekle", Callable())
	if b.is_valid() and bool(b.call()):
		return true
	var k = opts.get("konusan")
	if not is_instance_valid(k) or not (k as Node3D).is_visible_in_tree():
		return false
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	# Donuk oyuncu yanaşamaz: beklenirse söz de bölüm de sonsuza dek durur (7'de zindan yolu)
	if pl != null and pl.get("frozen") == true:
		return false
	return pl != null and pl.global_position.distance_to((k as Node3D).global_position) > float(opts.get("menzil", 9.0))


## Akan söz (ve açık replik) bitene dek bekler: bölümün akışı bundan sonra ilerler
func soz_bitsin() -> void:
	while is_inside_tree() and (_chain_running > 0 or line_open):
		await get_tree().process_frame


## Yürürken süren konuşma bırakılır: oyuncu birine yanaşıp onunla konuşmaya başladı (kişinin önünde sözün bitmesini
## beklemez). Yalnız zincirin o anki satırı ve kalanı düşer; ana sahnenin sözüne dokunmaz.
var _zincir_kes := false


func zincir_birak() -> void:
	if _chain_running > 0:
		_zincir_kes = true
		AudioAudit.cut_ok_until = Time.get_ticks_msec() + 600


## KİŞİYLE KONUŞMAYA BAŞLAMA (ortak parça). Yolda biri konuşurken oyuncu başkasına E basınca kişi "söz bitsin" diye
## bekliyordu ya da cümle ortasından kesiliyordu. Artık açık cümle sonuna dek duyulur, sıradaki sözler düşer, konuşma başlar.
##   hud.kisiyle_konus(halil, func() -> void: await _halil_sahnesi())
## Sıra: istem hemen kalkar, kişi oyuncuya döner → açık cümle biter (E ile geçilebilir) → hedef "Dinle: X" → `konusma` →
## hedef ve istem yenilenir. Döner: konuşma oldu mu (oyuncu beklerken uzaklaştıysa ya da başka konuşma sürüyorsa false; bölüm
## "konuşuldu" bilgisini konusma'nın İÇİNDE yazar). ayar:
##   "hedef": [yazı, hedef, h] ya da Callable   konuşmadan sonraki hedef. Verilmezse ve konusma yeni hedef koymadıysa eskisi döner
##   "is_sozu": ["ANAHTAR", ...]    düşerse konuşmadan sonra söylenecek sözler (akışın kendi "is_sozu" listesi de geçerlidir)
##   "dusur": true                  ekranda hedef yokken de düşür. Verilmezse hedefsiz anda söz DÜŞMEZ: düşen söz oyuncunun
##                                  işini anlatan tek şey olabilir
##   "menzil": 5.0 · "ad": "SPK_X"  bekleme sırasında en çok uzaklık · "Dinle: X"teki ad (yoksa kişinin "spk" işareti)
## Akış `{"is": true}` ile başlatılmışsa yolda da kişinin [E] istemi görünür (yoksa E sözü geçer: tus_sahibi.gd).
## Hızlı bot ve ölçüm: söz sonuna dek dinlenir, sonra konusma.
var _konusma_acik := false


func kisiyle_konus(kisi: Node3D, konusma: Callable, ayar := {}) -> bool:
	if _konusma_acik or not konusma.is_valid():
		return false
	if GameState.autotest:
		await soz_bitsin()
		await konusma.call()
		return true
	_konusma_acik = true
	set_prompt("")
	_kisi_don(kisi)
	var kalan := await cumle_bitsin(ayar)
	var pl := get_tree().get_first_node_in_group("player") as Node3D if is_inside_tree() else null
	if not is_inside_tree() or not is_instance_valid(kisi) \
			or (pl != null and pl.global_position.distance_to(kisi.global_position) > float(ayar.get("menzil", 5.0))):
		_konusma_acik = false
		if is_inside_tree():
			_istem_yenile()
			_kalan_soyle(kalan)
		return false
	var eski := _hedef_cagri
	var bizim := ""
	var ad := str(ayar.get("ad", kisi.get_meta("spk", kisi.get_meta("speaker", ""))))
	if _hedef_ham != "" and ad != "":
		bizim = tr("UI_OBJ_LISTEN_TO") % tr(ad)
		set_objective(bizim, kisi, 1.9)
	await konusma.call()
	_konusma_acik = false
	if not is_inside_tree():
		return true
	var h: Variant = ayar.get("hedef")
	if h is Callable and (h as Callable).is_valid():
		(h as Callable).call()
	elif h is Array:
		callv("set_objective", h)
	elif bizim != "" and _hedef_ham == bizim:
		if typeof(eski[1]) == TYPE_OBJECT and not is_instance_valid(eski[1]):
			eski[1] = null      # hedefin kendisi konuşma sırasında kalktı: yazı kalır, işaret düşer
		callv("set_objective", eski)
	_istem_yenile()
	_kalan_soyle(kalan)
	return true


func konusma_acik() -> bool:
	return _konusma_acik


## Açık cümle sonuna dek duyulur, akan sözün başlamamış satırları düşer. Döner: konuşmadan sonra yine söylenecek sözler
## ("is_sozu"). Ekranda hedef yoksa (ve "dusur" verilmediyse) ya da akış "birakilmaz" ise hiçbir söz düşmez, akış sonuna dek beklenir.
var _zincir_son := false
var _birakilmaz := 0
var _akan_is_sozu := false
var _dusen: Array = []           # [konuşan, anahtar, iş sözü mü]
var _cumle_bekleyen := 0


func cumle_bitsin(ayar := {}) -> Array:
	if GameState.autotest or not (_chain_running > 0 or line_open or _say_waiting > 0):
		await soz_bitsin()
		return []
	var is_once := konusurken_is
	var is_zinciri := _is_zinciri > 0
	konusurken_is = false            # beklerken E yine sözündür: basan oyuncu açık cümleyi geçebilir
	var duser: bool = _birakilmaz == 0 and (_hedef_ham != "" or bool(ayar.get("dusur", false)))
	_cumle_bekleyen += 1
	if duser:
		_zincir_son = true
	var bos := 0
	while is_inside_tree() and bos < 3:      # üç boş kare: satır satır söyleten sarmalayıcının (YururSoz) kalanı da düşsün
		await get_tree().process_frame
		bos = 0 if _chain_running > 0 or line_open or _say_waiting > 0 else bos + 1
	_cumle_bekleyen -= 1
	if not is_zinciri:
		konusurken_is = is_once
	if _cumle_bekleyen > 0:
		return []
	_zincir_son = false
	var dusen := _dusen
	_dusen = []
	var kalan: Array = []
	for d: Array in dusen:
		if d[2] or str(d[1]) in ayar.get("is_sozu", []):
			kalan.append([d[0], d[1]])
	if not dusen.is_empty():
		print("SOZ_DUSTU %s sonra=%d hedef='%s'" % [", ".join(dusen.map(func(d: Array) -> String: return str(d[1]))), kalan.size(), _hedef_ham.replace("\n", " ")])
	return kalan


func _kalan_soyle(kalan: Array) -> void:
	if not kalan.is_empty():
		soz_akisi(kalan)


func _istem_yenile() -> void:
	var pl := get_tree().get_first_node_in_group("player")
	if pl != null and pl.has_method("odak_yenile"):
		pl.call("odak_yenile")


## Seslenilen kişi bekletirken de oyuncuya döner (işine dönük duran, "duymadı" sanılıyordu). Yatan, kaptaki ve işi olan dönmez.
func _kisi_don(kisi: Node3D) -> void:
	var pl := get_tree().get_first_node_in_group("player") as Node3D
	if pl == null or not is_instance_valid(kisi) or not kisi.is_inside_tree() or not kisi.has_method("face_toward") \
			or kisi.get_meta("no_turn", false) or Donus.kapta(kisi) or Unclip.lying(kisi):
		return
	var is_adi = kisi.get("activity")
	if (is_adi is String and is_adi != "") or kisi.get("_busy") == true or Vector2(pl.global_position.x - kisi.global_position.x,
			pl.global_position.z - kisi.global_position.z).length() < 0.3:
		return
	var r0 := kisi.rotation
	kisi.call("face_toward", pl.global_position)
	var r1 := kisi.rotation
	kisi.rotation = r0
	Donus.cevir(kisi, r1.y)


## Arka plandaki konuşma sürüyor mu (bölümler bir sonraki ana sahneden önce bekleyebilir)
func chain_busy() -> bool:
	return _chain_running > 0


## Akış oyuncunun dönmesini bekliyor (menzil dışı, "bekle"): söz yok, E'nin geçeceği bir şey de yok
var _soz_oyuncuyu_bekler := false

## E şu an sözün mü: satır açık ya da iki satırın arasındayız. Oyuncuyu bekleyen akış E'yi tutmaz (uzaklaşıp sura çıkan oyuncu
## merdivenden inemiyordu: akış onun dönmesini, o akışın bitmesini bekliyordu)
func e_sozde() -> bool:
	return (line_open or (_chain_running > 0 and not _soz_oyuncuyu_bekler)) and not konusurken_is


## İç ses (v0.99.13): Tolga'nın düşündüğü, karşısındakinin duymadığı satır. Seslendirilmez (eskiden kütüphanede
## şehzadenin önünde yüksek sesle okunuyordu: "Ali Kuşçu'yu çağıracak"), altyazı soluk. tools/voice_map.py bu çağrıyı
## seslendirme listesine almaz.
var _inner := false
var _inner_voiced := false


## voiced: iç ses altyazı rengiyle ama seslendirilerek söylenir (44b: karanlıkta ve hayranlık anında Tolga)
func think(speaker_key: String, text_key: String, voiced := false) -> void:
	_inner = true
	_inner_voiced = voiced
	await say(speaker_key, text_key)
	_inner = false
	_inner_voiced = false


## G31: şimdiki satır (g_deri_yuz okur) ve sesin konumu (sn; ses yoksa satır başından beri geçen)
var simdiki := {}
func satir_konum() -> float:
	if simdiki.get("ses", false) and _voice.playing:
		return _voice.get_playback_position() / GameState.voice_speed()
	return (Time.get_ticks_msec() - int(simdiki.get("t0", 0))) / 1000.0


## G33: çalan sesin anahtarı, GERÇEK oynatma konumu (akış sn'si; karıştırıcı arabelleği ve çıkış gecikmesi düzeltilmiş:
## kulağa o an ulaşan örnek) ve akışın süresi. Ses çalmıyorsa ["", -1, 0]. Yüz (g_deri_yuz) dudakları buna göre biçimlendirir.
func ses_durum() -> Array:
	if _voice == null or not _voice.playing or _voice.stream == null:
		return ["", -1.0, 0.0]
	var p := _voice.get_playback_position() + (AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()) \
		* _voice.pitch_scale
	return [_voice.stream.resource_path.get_file().get_basename(), maxf(p, 0.0), _voice.stream.get_length()]


## SÖZ İŞİN ÜSTÜNDE: söz ile iş (eşya uzatma, yanına yürüme) birlikte sürer, ikisi de bitince döner; eskiden önce söz biter, iş
## sessizlikte yapılırdı. İş, söz ekrana geldikten gec sn sonra başlar. ile(): sözü bölümün kendi işlevi söylüyorsa.
##   await hud.say_ile("SPK_TOLGA", "ANAHTAR", func() -> void: await Handover.pass_to(self, player, kisi, esya))
## SAYILE0=1 ve hızlı bot: sırayla
static var SAYILE := not OS.has_environment("SAYILE0")

func say_ile(kim: String, anahtar: String, is_yap: Callable, gec := 0.25) -> void:
	await ile(func() -> void: await say(kim, anahtar), is_yap, gec)


func ile(soz: Callable, is_yap: Callable, gec := 0.25) -> void:
	if _fast() or not SAYILE:
		await soz.call()
		if is_inside_tree() and is_yap.is_valid():
			await is_yap.call()
		return
	var bitti := [false]
	var basla := func(_k: String) -> void:
		if gec > 0.0:
			await get_tree().create_timer(gec, false).timeout
		if is_inside_tree() and is_yap.is_valid():
			await is_yap.call()
		bitti[0] = true
	line_shown.connect(basla, CONNECT_ONE_SHOT)
	await soz.call()
	if line_shown.is_connected(basla):      # söz hiç açılmadı: iş yine de yapılır
		line_shown.disconnect(basla)
		basla.call("")
	while is_inside_tree() and not bitti[0]:
		await get_tree().process_frame


func say(speaker_key: String, text_key: String, _from_chain := false) -> void:
	var ses := _ses_iste(text_key)
	if not _from_chain:
		_zincir_beklenen += 1
		while _chain_running > 0:
			await get_tree().process_frame
		_zincir_beklenen -= 1
	# Başka bir replik açıksa (beklenmeden başlatılmış ya da ayrı bir akıştan) o bitene dek sırada bekler: üstüne binip
	# sesini kesiyor, altyazısını karıştırıyordu (ses denetimi: 20'de Giustiniani, 39O'da kasabalı). En çok 30 sn.
	var queued := 0.0
	while line_open and queued < 30.0:
		await get_tree().process_frame
		if not get_tree().paused:
			queued += get_process_delta_time()
	# "Hemen söyle" denen uyarı iki satırın arasına girer (bark)
	while _acil > 0 and not line_open and queued < 30.0:
		await get_tree().process_frame
		if not get_tree().paused:
			queued += get_process_delta_time()
	# Az önce başlayan ayak üstü sözün sesi bitsin: replik onu yarıda kesmesin. Eskiden en çok 3 sn bekleniyordu;
	# 3'te ipucu hemen taranınca Nihat'ın 5 sn'lik "Çay demlenene kadar..." sözü ortasında kesiliyordu (ses denetimi)
	_say_waiting += 1
	await _wait_bark_voice(8.0)
	if not _fast():
		await _soz_arasi_bekle(speaker_key, text_key)
	_say_waiting -= 1
	# Duraklatma menüsü açıkken yeni replik başlamaz: Audio.hold yalnız o an çalanı durduruyor, sonraki replik menünün
	# arkasında çalıyordu. Beklerken başka replik açıldıysa o da bitsin.
	while get_tree().paused or (line_open and queued < 30.0):
		await get_tree().process_frame
		if not get_tree().paused:
			queued += get_process_delta_time()
	# Seslenilen kişi beklerken sırası gelen söz artık açılmaz (kisiyle_konus)
	if _from_chain and _zincir_son and not _zincir_kes:
		_dusen.append([speaker_key, text_key, _akan_is_sozu])
		_sub_box.visible = false
		return
	_bark_busy = false
	line_open = true
	acik_anahtar = text_key
	await _ses_okunsun(ses)
	# Durum varyantı (fessiz, gün batımı penceresi): eşya/jest tabloları asıl anahtarla bakılır
	var base_key := text_key
	text_key = GameState.line_variant(text_key)
	_turn_speaker(speaker_key)
	_audit(speaker_key, text_key)
	_clear_sightline(speaker_key)
	if GameState.dialog_shots_dir != "":
		_shot_key = text_key
		_dialog_shot(text_key)
	if GameState.autotest:
		_vis_audit(speaker_key, text_key)
		_layout_audit()
		_say_staging(speaker_key, text_key)
		_ground_audit()
		_portrait_audit(speaker_key, text_key)
	# Denetim: ekran tamamen kararmış/beyazken (kart yokken) konuşma = sahne kurulmamış ya da açılmamış
	var radio_card := false
	if _fade.color.a > 0.95 and not _card_live() and not base_key in DARK_OK:
		if "RADIO" in text_key or base_key in RADIO_DARK:
			# Karanlıkta telsiz görüşmesi: ne olduğu anlaşılsın diye telsiz kartı
			radio_card = true
			_radio_card()
		else:
			print("WARN_SAY_ON_FADE key=%s scene=%s" % [text_key, get_tree().current_scene.scene_file_path.get_file() if get_tree().current_scene else ""])
	_show_line(speaker_key, tr(text_key), true)
	if not radio_card and not "RADIO" in text_key:
		_focus_speaker(speaker_key)
	var turned := _face_listeners(speaker_key, text_key)
	_line_prop(speaker_key, base_key)
	_stage_action(speaker_key, text_key)
	line_shown.emit(text_key)
	GameState.note_line(text_key)
	if _fast():
		await get_tree().process_frame
		_sub_box.visible = false
		if _choice_box.visible:
			_place_choices()
		_release_listeners(turned)
		sightline = PackedVector3Array()
		line_open = false
		if radio_card:
			clear_card()
		return
	var text_len := _sub_text.text.length()
	var dur := clampf(text_len * 0.028, 0.4, 2.2)
	var vs: AudioStream = null if (_inner and not _inner_voiced) else voice_stream(text_key)
	if vs:
		_voice.stream = vs
		_voice.volume_db = VoiceGain.db(text_key)   # kısık/bağıran kayıtlar dengelenir
		_voice.pitch_scale = GameState.voice_speed()
		_voice.play()
		dur = clampf(GameState.voice_len(vs) * 0.85, 0.4, 12.0)
	elif not _inner and not _is_note(text_key):
		mumble.speak(dur, VOICE.get(speaker_key, 180.0))
	# G31: okunabilir şimdiki satır (yüz: konuşan kişi, anahtar, süre; ses konumu satir_konum())
	simdiki = {"kisi": find_speaker(speaker_key), "spk": speaker_key, "anahtar": text_key, "t0": Time.get_ticks_msec(),
		"sure": GameState.voice_len(vs) if vs else dur, "ses": vs != null}
	if GameState.pace:
		# Ölçüm: başsız sürücüde ses çalmaz; replik sesi (ya da okuma süresi) ve ardındaki soluk kadar sürer
		var hold := (GameState.voice_len(vs) if vs else maxf(dur, clampf(text_len * 0.045 + 0.8, 1.4, 8.0))) + line_gap(vs != null)
		print("PACE say t=%.1f len=%.1f key=%s" % [_pace_now(), hold, text_key])
		_pace_key = text_key
		var gecen := 0.0      # bırakılan akan söz filmde de kesilir (zincir_birak): sonuna dek sürüyor, oyunda olmayan donma gösteriyordu
		while gecen < hold and not (_zincir_kes and _from_chain):
			await get_tree().process_frame
			gecen += get_process_delta_time() / maxf(Engine.time_scale, 0.01)
		_sub_box.visible = false
		if _choice_box.visible:
			_place_choices()
		_son_soz = {"spk": speaker_key, "key": text_key, "sn": _saat} if vs else {}
		_dinleyen_ertele(turned)
		sightline = PackedVector3Array()
		line_open = false
		if radio_card:
			clear_card()
		return
	# Uzun replik sayfalara bölünür (kutuya en çok üç satır): ses kesilmeden sürer, sayfalar sesin (sessizde okuma
	# süresinin) payına göre ilerler; ilerleme tuşu sayfayı tamamlar, sonra sonrakine geçer. Eskiden kutu ekranın
	# altından taşıyordu (D21_N_WHO).
	var pages := _paginate(_sub_text.text)
	var voice_len := GameState.voice_len(vs)
	var page_start := 0.0
	var gecildi := false      # oyuncu tuşla geçti: sıradaki söz beklemeden başlar
	for pi in pages.size():
		if _zincir_kes and _from_chain:
			break
		var last := pi == pages.size() - 1
		var share := float(pages[pi].length()) / float(maxi(text_len, 1))
		if pages.size() > 1:
			_sub_text.text = pages[pi]
			_ipucu_sayfa = "  %d/%d" % [pi + 1, pages.size()]
			_sub_hint.text = _devam_yazisi() + _ipucu_sayfa
			_relayout()
		var pdur := dur * share if pages.size() > 1 else dur
		var tw := _tw().set_pause_mode(Tween.TWEEN_PAUSE_STOP)
		_sub_text.visible_ratio = 0.0
		tw.tween_property(_sub_text, "visible_ratio", 1.0, maxf(pdur, 0.2))
		if pi == 0:
			await get_tree().create_timer(0.08, false).timeout      # 0,2'ydi: hızlı ilerleyenin basışı boşa gidiyordu
		# Kendiliğinden ilerleme (ayar): ses bittikten (sessiz replikte okuma süresinden) sonra kısa bir soluk
		var auto: bool = GameState.settings.get("auto_advance", true)
		var read_t := clampf(pages[pi].length() * 0.045 + 0.8, 1.4, 8.0) * clampf(float(GameState.settings.get("read_time", 1.0)), 1.0, 2.5)
		var page_voice_end := page_start + voice_len * share
		var idle := 0.0
		var page_t := 0.0
		while true:
			await get_tree().process_frame
			if get_tree().paused:
				continue        # menü açıkken replik durur (ses de Audio.hold ile durur); menüdeki tıklama ilerletmez
			if _zincir_kes and _from_chain:
				tw.kill()
				break
			page_t += get_process_delta_time()
			if _pressed("advance"):
				if _voice.playing:
					GameState.playtest_event("skips")      # oyun testi: ses bitmeden geçilen replik
				if _sub_text.visible_ratio < 1.0:
					tw.kill()
					_sub_text.visible_ratio = 1.0
					if last:
						mumble.stop_speaking()
				else:
					gecildi = last
					break
			if not auto or _sub_text.visible_ratio < 1.0:
				continue
			if not last:
				# Ara sayfa: sesin bu sayfaya düşen payı bitince (sessizde okuma süresi dolunca) sıradakine
				var heard := _voice.get_playback_position() / GameState.voice_speed() if _voice.playing else INF
				if (vs and heard >= page_voice_end) or (not vs and page_t >= read_t):
					break
			elif not _voice.playing:
				idle += get_process_delta_time()
				if idle >= (line_gap(true) if vs else maxf(line_gap(false), read_t - pdur)):
					break
		page_start = page_voice_end
	mumble.stop_speaking()
	_voice.stop()
	_sub_box.visible = false
	if _choice_box.visible:
		_place_choices()
	_son_soz = {"spk": speaker_key, "key": text_key, "sn": _saat} if vs and not gecildi else {}
	_dinleyen_ertele(turned)
	sightline = PackedVector3Array()
	line_open = false
	if radio_card:
		clear_card()


const PAGE_LINES := 3.0


## Metni kutuya (en çok PAGE_LINES satır) sığan sayfalara böler: önce cümle sonlarından, cümle tek başına sığmazsa
## sözcük sözcük. Sığıyorsa tek sayfa döner.
func _paginate(text: String) -> PackedStringArray:
	var font := _sub_text.get_theme_font("font")
	var fs := _sub_text.get_theme_font_size("font_size")
	var w := maxf(_sub_text.size.x, _sub_text.custom_minimum_size.x)
	if font == null or w < 50.0:
		return PackedStringArray([text])
	var max_h := font.get_height(fs) * (PAGE_LINES + 0.4)
	var fits := func(t: String) -> bool:
		return font.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, fs).y <= max_h
	if fits.call(text):
		return PackedStringArray([text])
	var re := RegEx.new()
	re.compile("[^.!?…]+[.!?…]+[\"'»)]*\\s*|[^.!?…]+$")
	var sentences: Array[String] = []
	for m in re.search_all(text):
		var t := m.get_string().strip_edges()
		if t != "":
			sentences.append(t)
	var pages := PackedStringArray()
	var cur := ""
	for sen in sentences:
		var cand := sen if cur == "" else cur + " " + sen
		if fits.call(cand):
			cur = cand
			continue
		if cur != "":
			pages.append(cur)
			cur = ""
		if fits.call(sen):
			cur = sen
			continue
		for word in sen.split(" ", false):
			var c2 := word if cur == "" else cur + " " + word
			if fits.call(c2):
				cur = c2
			else:
				if cur != "":
					pages.append(cur)
				cur = word
	if cur != "":
		pages.append(cur)
	return pages if pages.size() > 0 else PackedStringArray([text])


## Replik sürerken oyuncunun gözünden konuşanın başına uzanan çizgi (boşsa replik yok). Dolaşan halk (Walker) ve
## sur onarım ekibi (WallFight) bu çizgiyi kesmez ("sight_dodgers" grubu, dodge(eye, head, konuşan)).
var sightline := PackedVector3Array()


## p noktasının (yerde) göz-baş çizgisine uzaklığı; çizginin iki ucu dışındaysa INF. Çizgi yoksa INF.
## Göz ucunda pay yok: payı çizginin %5'iydi, 6,7 m'lik çizgide oyuncunun 32 cm önünde duran taşıyıcı "çizgide değil" sayılıyor,
## kimse onu çekmiyordu (26 VISAUDIT personhidden D26_G_LADDER). Yalnız gözün arkasında kalan sayılmaz.
func sightline_gap(p: Vector3) -> float:
	if sightline.size() < 2:
		return INF
	var a := Vector2(sightline[0].x, sightline[0].z)
	var b := Vector2(sightline[1].x, sightline[1].z)
	var q := Vector2(p.x, p.z)
	var ab := b - a
	if ab.length_squared() < 0.25:
		return INF
	var t := (q - a).dot(ab) / ab.length_squared()
	if t <= 0.0 or t >= 0.95:
		return INF
	return (a + ab * t).distance_to(q)


func _clear_sightline(speaker_key: String) -> void:
	sightline = PackedVector3Array()
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	if not (pl is Player) or (pl as Player).camera == null:
		return
	var who := _portrait_speaker(speaker_key)      # asker de: Hasan ile Hüseyin konuşurken elde uzatılan eşya yüzlerinde kalıyordu
	if who == null or who == pl:
		return
	var eye := (pl as Player).camera.global_position
	var head := _head_of(who)
	if eye.distance_to(head) > 20.0:
		return
	sightline = PackedVector3Array([eye, head])
	for w in get_tree().get_nodes_in_group("sight_dodgers"):
		w.dodge(eye, head, who)
	if not _fast():
		ElOrtmez.bak(pl, self, who)      # oyuncunun elindeki eşya da konuşanın yüzünden çekilir


## Bir karakterin baş merkezi: iskeleti varsa gerçek baş (oturan, eğilen), yoksa ayakta boy.
func _head_of(n: Node3D) -> Vector3:
	var rg = n.get("rig")
	if rg is Rig and (rg as Rig).head != null:
		return (rg as Rig).head.global_position + Vector3(0, 0.1, 0)
	return n.global_position + Vector3(0, 1.5 * n.scale.y, 0)


## Replikte adı geçen ve gösterilen eşya elde gerçekten görünsün ("Kartvizitim." deyip boş el uzatılmasın).
## anahtar -> [eşya, kim göstermeli]: "self" yalnız konuşan oyuncunun kendisiyse, "any" her durumda. Başkası eşyayı eline alıp veriyorsa
## (10h: Theodoros'un mektubu) buraya yazılmaz: aynı mektup hem onun elinde hem oyuncunun elinde görünüyordu.
const LINE_PROPS := {
	"D3_N_END_33": ["card", "self"],
	"D3_N_TEA": ["tea", "self"],
	"D7_N_TEA": ["tea", "self"],
	"D7_N_TEA_DONE": ["tea", "self"],
	"D6B_T_LETTER": ["letter", "self"],
	"D6B_T_SEALED": ["letter", "self"],
	"D8_H_PHONE": ["card", "self"],
	"D10A_T_04_CUBE": ["cube", "self"],
	"D4B_T_SELFIE": ["pole", "self"],
}
const _SPEAKER_STYLE := {"SPK_TOLGA": "tolga", "SPK_NIHAT": "nihat", "SPK_HIKMET": "hikmet"}


func _line_prop(speaker_key: String, text_key: String) -> void:
	if not LINE_PROPS.has(text_key) or _fast():
		return
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	if not (pl is Player):
		return
	var spec: Array = LINE_PROPS[text_key]
	if spec[1] == "self" and _SPEAKER_STYLE.get(speaker_key, "") != (pl as Player).hand_style:
		return
	var elde = (pl as Player).get("_prop_item")
	if is_instance_valid(elde) and not (elde as Node).is_queued_for_deletion() and str((elde as Node).get_meta("tur", "")) == str(spec[0]):
		return      # aynı eşya zaten elinde: üstüne ikincisi çıkıyordu (7: iki çay bardağı)
	(pl as Player).show_prop(spec[0], 2.6)


## Sahne notu -> hareket: replikteki "(Okur)", "(Kalemi uzatır)", "(Gözleri dolar)" gibi notlar konuşan karaktere
## oynatılır. Sıra önemli: ilk eşleşen kazanır. Notlar Türkçe metinden okunur (oyun dili ne olursa olsun).
## Notu olmayan ama belli bir hareket isteyen replikler (çay ikramı gibi): anahtar -> hareket
const LINE_GESTURES := {
	"D7_HUSEYIN_TEA": "offer_cup",
	"D7_HASAN_TEA": "sip",
	"D15_G_N4": "offer_cup",
	"D3_H_24": "offer_cup",
	# 1453'te su: kil bardak (cam çay bardağı çıkıyordu)
	"D26O_H_02": "sip_su",
	"D32O_H_WATER": "sip_su",
	"D31O_T_06": "none",      # eğilen cemaat, oturan Tolga değil
}

const STAGE_ACTIONS := [
	["çayını karıştır", "stir_cup"],      # yalın "karıştırır" yok: Sorucu Ağa "defterini karıştırır" derken çay karıştırıyordu
	["mühür vur", "stamp"], ["mührü vurur", "stamp"], ["vurur", "stamp"],
	["imzala", "write"], ["imzanızı al", "write"], ["yazar", "write"], ["not al", "write"], ["karala", "write"], ["doldurur", "write"], ["tutanağa", "write"],
	["yudum", "sip"], ["içer.", "sip"], ["içer,", "sip"], ["içer ", "sip"],
	["tadar", "eat"], ["çiğner", "eat"], ["bir tane al", "eat"], ["bir avuç al", "eat"], ["bir tane yer", "eat"], ["yine de yer", "eat"],
	["koklar", "sniff"], ["burnunu çek", "sniff"], ["yüzüne sür", "sniff"], ["ellerine döker", "sniff"],
	["ellerini uzat", "offer2"], ["tartar", "offer2"],
	["uzatır", "offer"], ["geri verir", "offer"], ["dürter", "point"], ["masasına koyar", "offer"], ["cebine koyar", "offer"],
	["formu indir", "offer"], ["kalemini bırakır", "offer"], ["kalemi geri al", "offer"], ["rozetini masaya", "offer"],
	["okur", "read"], ["sayfaları çevir", "read"], ["inceler", "read"], ["küpü çevir", "read"], ["defterini", "read"],
	["katlar", "read"], ["bakar, kapatır", "read"], ["eşyaya bakar", "read"],
	["gözleri dol", "tearful"], [" ağlar", "tearful"], ["topu gösterir", "point"], ["sesi titre", "tearful"], ["eli titri", "tearful"],
	["iç çeker", "sigh"],
	["şapkasını çıkar", "hat"], ["kukuletayı indir", "hat"], ["sarığını tut", "hat"],
	["öne eğil", "lean"], ["toprağa eğil", "lean"], ["telsize eğil", "lean"], ["küpeşteye eğil", "lean"],
	[" eğil", "bow"], ["başını hafifçe eğer", "bow"], ["başını eğer", "bow"], ["alnına götürür", "bow"],
	["haç çıkar", "cross_self"],
	# 2. tur sahne notu denetimi: tabloda olmayan notlar hiç oynamıyordu
	["dikme", "swing"], ["çekiçle", "swing"], ["selam ver", "wave"], ["el salla", "wave"],
	["yutkun", "think"], ["gözlüğünü", "think"], ["başını kaldır", "surprise"], ["kolu bırakır", "sigh"], ["ter içinde", "sigh"],
	["kulağını", "lean"], ["dudağına", "whisper"], ["çakar", "offer2"], ["döker", "offer2"],
	["fısılda", "whisper"], ["fısıltıyla", "whisper"],
	["başını salla", "nod"], ["gülümser", "nod"], ["göz kırp", "wink"],
	["güler", "laugh"],
	["omuz silk", "shrug"],
	["poz verir", "cheer"], ["çan çalar", "wave"],
	["kaşları çatıl", "think"], ["kafası karış", "think"], ["susar", "think"], ["durur", "think"], ["donup kal", "surprise"],
]


func _stage_action(speaker_key: String, text_key: String) -> void:
	if _fast():
		return
	var tro := TranslationServer.get_translation_object("tr")
	var src: String = String(tro.get_message(text_key)) if tro else tr(text_key)
	var notes := ""
	for m in RegEx.create_from_string("\\(([^)]*)\\)").search_all(src):
		notes += " " + m.get_string(1).to_lower()
	if notes != "":
		notes += " "
	var kind := ""
	if LINE_GESTURES.has(text_key):
		if notes == "":
			notes = " "
		kind = LINE_GESTURES[text_key]
	if notes == "":
		return
	if notes.find("hologram") >= 0:
		return      # "(Hologram) Şüpheli küpü çeviriyor": anlatılan hologramın işi, konuşan Nihat'ın değil
	# "(Telsiz)", "(Büro telsizi)", "(Telsizden)": hat açılır (bip) ve cızırdar (telsiz replikleri sessiz geliyordu)
	if notes.find("telsiz") >= 0 and notes.find("yakından") < 0:      # yüz yüzeyken ("çok yakından") hat sesi yok
		Audio.sfx("radio_beep", -12.0, 1.2)
		# Tolga'nın kumandası cepten çıkar (telsiz o): konuşma boyunca elde
		var plr = get_tree().current_scene.get("player") if get_tree().current_scene else null
		if plr is Player:
			(plr as Player).radio_listen(5.0)
		Audio.sfx("radio_static", -16.0)
	elif notes.find("cızırtı") >= 0 or notes.find("hat ") >= 0:
		Audio.sfx("radio_static", -16.0, 0.8)       # "(Cızırtılı)" sabit hat
	if notes.find("yırt") >= 0:
		Audio.sfx("kagit_yirt", -0.5)                # "(Kâğıt yırtılma sesi)"
	if notes.find("daktilo") >= 0:
		Audio.sfx("typewriter", -12.0)
	if notes.find("kapı") >= 0 and (notes.find("açıl") >= 0 or notes.find("çal") >= 0):
		Audio.sfx("kapi_oda", -4.0)
	for pair in STAGE_ACTIONS:
		if kind != "":
			break
		if notes.find(pair[0]) >= 0:
			kind = pair[1]
			break
	# "(Kalkar)" tek başına: oturan ayağa kalkar ("kaşı kalkar", "tutup kalkar" değil)
	if notes.strip_edges() == "kalkar":
		kind = "stand"
	# Tek kelimelik "(Yer)" notu ("yere", "yerleştirir" değil)
	if kind == "" and (" " + notes.replace(",", " ").replace(".", " ") + " ").find(" yer ") >= 0:
		kind = "eat"
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	var who := _speaker_node(speaker_key, pl)
	if who == null:
		# Konuşan oyuncunun kendisi: birinci şahıs el hareketi
		if pl is Player and _SPEAKER_STYLE.get(speaker_key, "") == (pl as Player).hand_style:
			_self_action(pl as Player, notes, kind, text_key)
		return
	# "Tolga'ya döner/bakar": konuşan oyuncuya döner
	if pl is Node3D and (notes.find("tolga'ya") >= 0 or notes.find("döner") >= 0) and who.get("look_target") == null:
		who.set("look_target", pl)
	# "(Gider)", "(Arkandan koşarak)" değil: konuşan yürüyüp uzaklaşır
	if (notes.find("gider") >= 0 or notes.find("uzaklaşır") >= 0) and who.has_method("leave") and pl is Node3D:
		who.leave((pl as Node3D).global_position, 4.0, 3.0)
		return
	if kind == "stand":
		var rg = who.get("rig")
		if rg and String(rg.activity).begins_with("sit"):
			rg.activity = ""
			if who.has_method("set_activity"):
				who.set_activity("")
		return
	if kind != "" and kind != "none" and who.has_method("emote"):
		who.emote(kind)


func _self_action(pl: Player, notes: String, kind: String, anahtar := "") -> void:
	if notes.find("oturur") >= 0:
		pl.sit_view(true)
	if kind == "bow":
		pl.duck(0.3, 1.0)        # "(Eğiliyor)": birinci şahısta göz hizası iner, kalkar
	elif kind == "lean":
		pl.duck(0.22, 1.4)       # "(Küpeşteye eğilir)": birinci şahısta öne eğilme
	if notes.find("telefon") >= 0 or notes.find("kulağını") >= 0:
		pl.hand_gesture("ear")      # "(Kulağını duvara dayar)" de el kulağa
	elif notes.find("dudağına") >= 0:
		pl.hand_gesture("mouth")    # "(Parmağını dudağına götürür.) Şşşt."
	elif notes.find("döker") >= 0:
		pl.hand_gesture("pour")     # "(Fıçılara kolonya döker.)"
	elif notes.find("mektub") >= 0 or notes.find("mühr") >= 0:
		pl.show_prop("letter", 2.2)
	elif notes.find("rubik") >= 0 or (notes.find("küp") >= 0 and notes.find("küpeşte") < 0):      # "küpeşteye eğilir" küp değil
		if not LINE_PROPS.has(anahtar):       # eşyası _line_prop'ta çıktıysa ikinci küp gelmesin (10A: elde üst üste iki küp)
			pl.show_prop("cube", 2.2)
	elif kind in ["sip", "eat"] or notes.find("leblebi") >= 0 and notes.find("atar") < 0:
		pl.hand_gesture("mouth")
	elif notes.find("atar") >= 0 or notes.find("uzat") >= 0 or notes.find("gösterir") >= 0 or notes.find("başparmağ") >= 0:
		pl.hand_gesture("show")
	elif notes.find("takar") >= 0 or notes.find("dokunur") >= 0 or notes.find("çıkarır") >= 0:
		pl.hand_gesture("reach")


## Konuşan karakterin sahnedeki düğümü: konuşan (talking) ya da oyuncuya en yakın karakter. Oyuncunun kendisiyse yok.
func _speaker_node(speaker_key: String, pl) -> Node3D:
	if pl is Player and _SPEAKER_STYLE.get(speaker_key, "") == (pl as Player).hand_style:
		return null
	var here: Vector3 = (pl as Node3D).global_position if pl is Node3D else Vector3.ZERO
	var best: Node3D = null
	var bd := 4.5     # konuştuğu bilinmiyorsa yalnız dibindeki karakter (uzaktaki rastgele biri oynamasın)
	for g in ["persons", "soldiers", "persons_hikmet"]:
		for n in get_tree().get_nodes_in_group(g):
			var c := n as Node3D
			if c == null or not c.is_visible_in_tree():
				continue
			var d := c.global_position.distance_to(here)
			if c.get("talking") == true and d < 30.0:
				d -= 100.0   # konuştuğu bilinen önce (uzaktan konuşsa da)
			if d < bd:
				bd = d
				best = c
	if speaker_key == "SPK_HIKMET" and best and not (best is Hikmet) and bd > -90.0:
		return null   # Hikmet telsizdeyse başkasına oynatma
	return best


## Oyuncunun kendi sesi mi (Tolga oynanırken Tolga, Nihat oynanırken Nihat): onun yüzü çekilmez, çizimi kalır.
func _is_player_voice(speaker_key: String) -> bool:
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	if pl is Player:
		return _SPEAKER_STYLE.get(speaker_key, "") == (pl as Player).hand_style
	return speaker_key == "SPK_TOLGA"


## Sahnede değilken konuşuyorsa telsizden (ya da kulaklıktan) konuşan 2026 kadrosu: kartında parazit olur
const REMOTE_VOICES := ["SPK_HIKMET", "SPK_NIHAT", "SPK_TOLGA", "SPK_MUFIDE", "SPK_RIZA"]

## Konuşan karakterin kim olduğu: tasarlanmış yüz adı ya da "spk" işareti.
static var SPEAKER_FACE := Konusmacilar.alan("yuz")


func find_speaker(speaker_key: String) -> Node3D:
	# Birden çok aday varsa (ör. 1453'teki ve garajdaki Hikmet) kameraya en yakın olan konuşur
	var cam := get_viewport().get_camera_3d()
	var best: Node3D = null
	var best_d := INF
	var cands: Array = []
	if speaker_key == "SPK_HIKMET":
		for n in get_tree().get_nodes_in_group("persons_hikmet"):
			if (n as Node3D).is_visible_in_tree():
				cands.append(n)
	if cands.is_empty():
		var fid: String = SPEAKER_FACE.get(speaker_key, "")
		for n in get_tree().get_nodes_in_group("persons"):
			var c := n as Node3D
			if c == null or not c.is_visible_in_tree():
				continue
			if c.get_meta("spk", "") == speaker_key or c.get_meta("speaker", "") == speaker_key or (fid != "" and c.get("face_id") == fid):
				cands.append(c)
	for c in cands:
		var d := (c as Node3D).global_position.distance_to(cam.global_position) if cam else 0.0
		if d < best_d:
			best_d = d
			best = c
	return best


## Portre denetimi (otomatik testte): kart stüdyo kopyasına düştü, ama konuşan telsizden konuşan 2026 kadrosundan, oyuncunun
## kendisi ya da bir cihaz değil. O kişi sahnede duruyorsa "spk" işareti eksiktir: kart oyundaki yüzle uyuşmaz (giysi,
## başlık). Sahnede değilse (ekran dışından seslenen) ya da işaretli ama henüz görünmüyorsa stüdyo doğrudur. Uzaklığa
## bakılmaz: otomatik test etkileşimi oyuncuyu masaya yürütmeden oynatır. Bölümde replik başına bir kez yazar (konuşmacı
## başına yazınca aynı genel konuşmacının sonraki replikleri, ör. 26'da kafiledeki asker, gözden kaçıyordu); testi
## düşürmez (tests/run_tests.sh WARN_ satırlarını listeler).
var _portrait_reported := {}


func _portrait_audit(speaker_key: String, text_key: String) -> void:
	if _portrait_reported.has(text_key) or _is_player_voice(speaker_key) or speaker_key in REMOTE_VOICES \
			or PortraitLooks.DEVICES.has(speaker_key) or speaker_key == "SPK_SINERJI":
		return
	var sc := get_tree().current_scene
	var who := _portrait_speaker(speaker_key)
	if who:
		# Sahnedeki konuşanın kart kamerasıyla yüzü arasında duvar, direk, sandık: kartta yüz yerine o görünür
		var by := _portrait_view_blocker(who)
		if by != "":
			_portrait_reported[text_key] = true
			print("WARN_PORTRAIT_BLOCKED speaker=%s key=%s scene=%s by=%s" % [speaker_key, text_key,
				sc.scene_file_path.get_file() if sc else "", by])
		return
	if _tagged_in_scene(speaker_key):
		return
	_portrait_reported[text_key] = true
	print("WARN_PORTRAIT_STUDIO speaker=%s key=%s scene=%s" % [speaker_key, text_key, sc.scene_file_path.get_file() if sc else ""])


## Kart kamerası konuşanın yüzünü görebiliyor mu (LivePortrait.swing: önü kapalıysa başın çevresinde açık bir yer arar):
## hiçbir açıdan göremiyorsa öndeki engelin adı, görebiliyorsa "". Kişiler ve oyuncu engel sayılmaz.
func _portrait_view_blocker(who: Node3D) -> String:
	var p := LivePortrait.pose(who)
	var s := LivePortrait.swing(who, p)
	if s.y > 0.4:
		return ""
	var b := LivePortrait.blocker(who, p[0], p[1])
	return String(b.name) if b else "?"


## Sahnede bu konuşmacı olarak işaretli biri var mı (görünmese de: karanlıktan seslenen, sonra çıkan yeniçeri gibi)
func _tagged_in_scene(speaker_key: String) -> bool:
	var fid: String = SPEAKER_FACE.get(speaker_key, "")
	for g in ["persons", "soldiers"]:
		for n in get_tree().get_nodes_in_group(g):
			if n.get_meta("spk", "") == speaker_key or n.get_meta("speaker", "") == speaker_key or (fid != "" and n.get("face_id") == fid):
				return true
	return false


## Kartın canlı portresi için sahnedeki konuşan: kişiler (find_speaker) ya da "spk" işaretli askerler (Hasan ile
## Hüseyin çoğu bölümde Soldier'dır; görünürlük denetimi yalnız kişilere bakar, o yüzden ayrı aranır). İkinci bir rolle
## de konuşan asker "speaker" işareti taşır (2'de kıyıdaki ikizler hem kendileri hem "asker").
func _portrait_speaker(speaker_key: String) -> Node3D:
	var who := find_speaker(speaker_key)
	if who:
		return who
	var cam := get_viewport().get_camera_3d()
	var best_d := INF
	for n in get_tree().get_nodes_in_group("soldiers"):
		var c := n as Node3D
		if c == null or not c.is_visible_in_tree() or (c.get_meta("spk", "") != speaker_key and c.get_meta("speaker", "") != speaker_key):
			continue
		var d := c.global_position.distance_to(cam.global_position) if cam else 0.0
		if d < best_d:
			best_d = d
			who = c
	return who


## Konuşanın gövdesi: aynı konuşan anahtarını taşıyan kişi (persons) ve askerlerden (soldiers) kameraya en yakını.
## find_speaker yalnız kişilere bakıyor; yanına gelen asker yerine kıyıdaki uzak bir "asker" bulunuyordu.
func _speaker_body(speaker_key: String, pl: Player) -> Node3D:
	var eye := pl.camera.global_position
	var who: Node3D = null
	var best := INF
	for g in ["persons", "soldiers"]:
		for n in get_tree().get_nodes_in_group(g):
			var c := n as Node3D
			if c == null or c == pl or not c.is_visible_in_tree():
				continue
			if c.get_meta("spk", "") != speaker_key and c.get_meta("speaker", "") != speaker_key:
				continue
			var dd := c.global_position.distance_to(eye)
			if dd < best:
				best = dd
				who = c
	if who == null:
		who = _portrait_speaker(speaker_key)
	return null if who == pl else who


## Konuşan oyuncuya sırtını dönüp konuşmasın (animasyon denetimi 3. tur; SAYFACE raporunun çoğu buydu): yakındaki
## (4.5 m içi) konuşan sırtı dönükse ve başka birine bakmıyorsa gövdesiyle oyuncuya döner. Gözü oyuncudaysa
## (look_target) oyunda zaten döner; otomatik testte ışınlanma/kararma anı kısa olduğundan orada hemen döndürülür.
## İş yapan (activity), oturan/çömelen (pose), sahne hareketindeki (_busy) ve "no_turn"/"afar" işaretli olan dönmez.
func _turn_speaker(speaker_key: String) -> void:
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	if not (pl is Player) or (pl as Player).camera == null or not (pl as Player).camera.current:
		return
	var p := pl as Player
	if _SPEAKER_STYLE.get(speaker_key, "") == p.hand_style:
		return
	var who := _speaker_body(speaker_key, p)
	if who == null or who.get_meta("no_turn", false) or Donus.kapta(who) or who.has_meta("afar") or not who.has_method("face_toward"):
		return
	if Unclip.lying(who):
		return      # yerde yatan konuşan (26: vurulan Giustiniani) oyuncuya dönerken ayağa dikiliyordu
	var act = who.get("activity")
	var pose = who.get("pose")
	var busy = who.get("_busy")
	var lt = who.get("look_target")
	if (busy is bool and busy) or (pose is String and pose != "stand"):
		return
	if act is String and act != "" and not (lt == p and _fast()):
		return      # alet işindeki yalnız testte (ışınlanma) oyuncuya döndürülür; oyunda Stage.gaze_dir yaklaşınca çeviriyor
	if lt != null and lt != p:
		return      # bilerek başka birine bakıyor (padişaha, baltacıya)
	var to := p.global_position - who.global_position
	to.y = 0.0
	if to.length() < 0.3 or to.length() > (8.0 if lt == p else 4.5):
		return
	var fwd := who.global_transform.basis.z
	fwd.y = 0.0
	if fwd.length() < 0.01:
		return
	var dot := fwd.normalized().dot(to.normalized())
	if lt == p:
		if _fast() and dot < 0.7:
			who.call("face_toward", p.global_position)
		return
	if dot > -0.3:
		return
	if _fast():
		who.call("face_toward", p.global_position)
		return
	if Dinle.ACIK and Dinle.tur(who, true) == 2 and not who.has_meta("no_face_player"):
		return      # sözünü söylediği kişiye Dinle döndürür (_dinle_ac)
	var r0 := who.rotation
	who.call("face_toward", p.global_position)
	var r1 := who.rotation
	who.rotation = r0
	Donus.cevir(who, r1.y)


## Sahneleme raporu (animasyon denetimi 2. tur; testi düşürmez): konuşan oyuncudan 4.5-20 m uzaktaysa SAYDIST, 8 m
## içinde sırtı dönükse SAYFACE basar. Bağıran (ünlemli) ve "afar"/"cameo" işaretli konuşanlar SAYDIST'e girmez.
## Bölüm 4 şikâyeti: "her şey uzaktan konuşuluyor".
func _say_staging(speaker_key: String, text_key: String) -> void:
	if _fade.color.a > 0.9 or "RADIO" in text_key or text_key.contains("_T_"):
		return
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	if not (pl is Player) or (pl as Player).camera == null or not (pl as Player).camera.current:
		return
	if _SPEAKER_STYLE.get(speaker_key, "") == (pl as Player).hand_style:
		return
	var eye := (pl as Player).camera.global_position
	var who := _speaker_body(speaker_key, pl as Player)
	if who == null:
		return
	var scene := sc.scene_file_path.get_file()
	var d := eye.distance_to(who.global_position + Vector3(0, 1.5 * who.scale.y, 0))
	var txt := tr(text_key)
	var shout := txt.strip_edges().ends_with("!") or "(Bağır" in txt or "(Seslen" in txt or "(Uzaktan" in txt
	# "(Güverteden)", "(Surun tepesinden)": yerini söyleyen sahne notu uzaktan konuşulduğunu zaten bildirir
	var st := txt.strip_edges()
	if st.begins_with("(") and st.find(")") > 0:
		var note := st.substr(1, st.find(")") - 1).strip_edges()
		for suf in ["dan", "den", "tan", "ten"]:
			if note.ends_with(suf):
				shout = true
	if d > 4.5 and d <= 20.0 and not shout and not who.has_meta("afar") and not who.has_meta("cameo"):
		print("SAYDIST key=%s scene=%s speaker=%s d=%.1f" % [text_key, scene, speaker_key, d])
	if d <= 8.0:
		var to := eye - who.global_position
		to.y = 0.0
		var fwd := who.global_transform.basis.z
		fwd.y = 0.0
		if to.length() > 0.3 and fwd.length() > 0.01 and fwd.normalized().dot(to.normalized()) < -0.3:
			print("SAYFACE key=%s scene=%s speaker=%s d=%.1f dot=%.2f" % [text_key, scene, speaker_key, d, fwd.normalized().dot(to.normalized())])


## Yerleşim denetimi (LAYOUTAUDIT=1, yalnız testte): tests/layout_audit.gd yalnız o zaman yüklenir (tests/ dışa
## aktarılmaz). Havada asılı eşya, tabeladan taşan yazı, ardı duvar açık kapı, duvara yapışık oturan, koridor ortasında
## duran kişi, testere dişi gölge.
static var _layout_script: Script = null
func _layout_audit() -> void:
	if not OS.has_environment("LAYOUTAUDIT"):
		return
	if _layout_script == null:
		_layout_script = load("res://tests/layout_audit.gd")
	if _layout_script:
		_layout_script.call("maybe_scan", get_tree())


## Görünürlük denetimi (otomatik testte, her replikte): konuşan duvarın arkasında mı, oyuncu duvara mı bakıyor,
## serbest dolaşırken konuşan görüş dışında mı. "VISAUDIT tür key=… scene=…" satırı basar (testi düşürmez;
## tests/run_tests.sh bunları listeler). Örnek hata: Bölüm 17 Büro'da Nihat koridorda, oyuncu ofiste duvara bakıyordu.
func _vis_audit(speaker_key: String, text_key: String) -> void:
	if _fade.color.a > 0.9 or "RADIO" in text_key:
		return
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	if not (pl is Player):
		return
	var p := pl as Player
	if p.camera == null or not p.camera.current or not p.is_visible_in_tree():
		return
	var scene := sc.scene_file_path.get_file()
	var eye := p.camera.global_position
	var space := p.get_world_3d().direct_space_state
	var fwd := -p.camera.global_transform.basis.z
	var q := PhysicsRayQueryParameters3D.create(eye, eye + fwd * 0.5)
	q.exclude = [p.get_rid()]
	var hit := space.intersect_ray(q)
	if not hit.is_empty() and hit["collider"] is Node and not _is_person_part(hit["collider"]) and _is_visible_occluder(hit["collider"]):
		print("VISAUDIT wall key=%s scene=%s at=%s" % [text_key, scene, eye.snapped(Vector3.ONE * 0.1)])
	if _SPEAKER_STYLE.get(speaker_key, "") == p.hand_style:
		return
	var who := find_speaker(speaker_key)
	if who == null or who == p:
		return
	var head := who.global_position + Vector3(0, 1.5 * who.scale.y, 0)
	var d := eye.distance_to(head)
	if who.has_meta("cameo") and d > 5.0:
		return   # sahnedeki kısa görünüm (ör. Bizans koridorundaki Nihat): replik telsizden
	if who.has_meta("afar") and d > 5.0:
		return   # uzaktan seslenen (kule tepesindeki gözcü): mazgalın ardında kalması doğal
	if d > 20.0:
		return   # uzaktaki biri (ya da telsizden konuşan birinin sahnedeki kopyası): denetlenmez
	var q2 := PhysicsRayQueryParameters3D.create(eye, head)
	q2.exclude = [p.get_rid()]
	var h2 := space.intersect_ray(q2)
	if not h2.is_empty():
		var col = h2["collider"]
		if col is Node and not who.is_ancestor_of(col) and not _is_person_part(col) and _is_visible_occluder(col) and eye.distance_to(h2["position"]) < d - 0.4:
			# src: kapatan katının ağaçtaki yeri (adsız düğümlerde "@Node3D@2440" kökü göstermiyordu)
			print("VISAUDIT hidden key=%s scene=%s speaker=%s by=%s/%s hit=%s eye=%s head=%s src=%s" % [text_key, scene, speaker_key,
				(col as Node).get_parent().name, (col as Node).name, (h2["position"] as Vector3).snapped(Vector3.ONE * 0.1), eye.snapped(Vector3.ONE * 0.1), head.snapped(Vector3.ONE * 0.1),
				audit_src(col as Node)])
			return
	# Başka bir karakter (yoldan geçen işçi, asker) konuşanın önüne girmiş mi: gövde ve baş, göz-baş çizgisine yakın
	head = _head_of(who)
	for g in ["persons", "soldiers"]:
		for n in get_tree().get_nodes_in_group(g):
			var c := n as Node3D
			if c == null or c == who or c == p or not c.is_visible_in_tree() or who.is_ancestor_of(c) or c.is_ancestor_of(who):
				continue
			# Ölen (yere yığılıyor ya da yatıyor) görüşü kapatmaz: kalabalık ve zemin denetimleri gibi sayılmaz. 26'da yaralı
			# Giustiniani'ye bakarken o an düşmekte olan yeniçerinin başı çizgiye giriyordu.
			if c.has_meta("corpse"):
				continue
			# Gerçek baş ve göğüs (oturan, eğilen kişi ayaktaki boyda sayılmasın); iskeleti yoksa ayakta boy
			var pts: Array[Vector3] = [c.global_position + Vector3(0, 1.25 * c.scale.y, 0), c.global_position + Vector3(0, 1.6 * c.scale.y, 0)]
			var rg = c.get("rig")
			if rg is Rig and (rg as Rig).head != null:
				var hp := (rg as Rig).head.global_position
				pts = [hp + Vector3(0, 0.1, 0), hp - Vector3(0, 0.3, 0)]
			for pt in pts:
				var seg := head - eye
				var t := clampf((pt - eye).dot(seg) / seg.length_squared(), 0.0, 1.0)
				if t > 0.08 and t < 0.92 and (eye + seg * t).distance_to(pt) < 0.28:
					print("VISAUDIT personhidden key=%s scene=%s speaker=%s by=%s/%s(%s) at=%s eye=%s head=%s src=%s" % [text_key, scene, speaker_key,
						c.get_parent().name, c.name, ",".join(c.get_meta_list()), c.global_position.snapped(Vector3.ONE * 0.1), eye.snapped(Vector3.ONE * 0.1), head.snapped(Vector3.ONE * 0.1),
						audit_src(c)])
					return
	# Çarpışması olmayan görünür ağlar da görüşü kapatır (topun namlusu, direk, çadır): yönlü kutu testi
	var blocker := _mesh_between(sc, p, who, eye, head)
	if blocker != null:
		print("VISAUDIT meshhidden key=%s scene=%s speaker=%s by=%s/%s mesh=%s size=%s at=%s box=%s eye=%s head=%s src=%s" % [text_key, scene, speaker_key,
			blocker.get_parent().name, blocker.name, blocker.mesh.get_class(), (blocker.global_transform.basis.get_scale() * blocker.get_aabb().size).snapped(Vector3.ONE * 0.1),
			blocker.global_position.snapped(Vector3.ONE * 0.1), (blocker.global_transform * blocker.get_aabb().position).snapped(Vector3.ONE * 0.1),
			eye.snapped(Vector3.ONE * 0.1), head.snapped(Vector3.ONE * 0.1), audit_src(blocker)])
		return
	if not p.frozen and fwd.angle_to((head - eye).normalized()) > deg_to_rad(70.0):
		print("VISAUDIT offview key=%s scene=%s speaker=%s" % [text_key, scene, speaker_key])


## Testte bölüm sonu denetimi: oyuncunun kamerasında (elinde) görünen eşya kalmış mı. Bir evrenin eşyası (37o'da zil ve
## kalkan) bırakılmayınca bölüm sonuna dek elde kalıyordu. "HELDAUDIT" basılır; test düşer.
func _held_audit(scene: Node) -> void:
	if not GameState.autotest or scene == null:
		return
	var pl = scene.get("player")
	if not (pl is Player) or (pl as Player).camera == null:
		return
	var left: Array[String] = []
	var cands: Array[Node] = []
	for c in (pl as Player).camera.get_children():
		# Taşıma pivotu (Carry) yükü bir kat aşağıda tutar: pivot değil, yükün kendisi denetlenir
		if c.has_meta("carry_pivot"):
			if (c as Node3D).visible:
				cands.append_array(c.get_children())
		else:
			cands.append(c)
	for c in cands:
		if c is Node3D and (c as Node3D).visible and not c.is_queued_for_deletion() and not (c is Light3D or c is RayCast3D or c is Camera3D) \
				and c != (pl as Player).leg and c != (pl as Player).hand and c != (pl as Player).free_hand and not c.has_meta("transient"):
			left.append(str(c.name))
	# Bırakılmayan uzanma (reach_grab → release_grab yok): sol el bölüm sonuna dek bir noktaya uzanık kalır (v0.99.94;
	# 30O'da yaralıyı taşırken el ekranın ortasında havadaydı, 1'de kumandayı alan el, 35O'da ipi tutan el kalıyordu)
	if bool((pl as Player).get("_grab")):
		left.append("free_hand_grab")
	if not left.is_empty():
		print("HELDAUDIT scene=%s left=%s" % [scene.scene_file_path.get_file(), ",".join(left)])


## G17 denetimleri (yalnız otomatik testte; tests/ dışa aktarılmaz, yol ile yüklenir): hayvanlar havada/gömük,
## görünmez zemin, iş istasyonu aleti, donuk bekleme (PACE). Ayrıntı tests/_denetim17/denetim17.gd. NO_DENETIM17 kapatır.
func _denetim17() -> void:
	if OS.has_environment("NO_DENETIM17") or not ResourceLoader.exists("res://tests/_denetim17/denetim17.gd"):
		return
	var s: Script = load("res://tests/_denetim17/denetim17.gd")
	if s:
		var d: Node = s.new()
		d.name = "Denetim17"
		d.set("hud", self)
		add_child(d)


## Yere gömülü karakter denetimi (otomatik testte): oyuncunun 30 m yakınındaki insanların ayağının altında,
## ayak hizasından yüksekte katı bir zemin var mı (karakter tahtaya/toprağa gömülmüş). Oturanlar sayılmaz.
## Her karakter bir kez bildirilir: "VISAUDIT sunk scene=… who=… feet=… floor=…".
var _sunk_seen := {}

## limit > 0: süreli denetimde her seferinde en çok bu kadar kişi (sırayla); replikte hepsi
func _ground_audit(limit := 0) -> void:
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	if not (pl is Player):
		return
	if _fade.color.a > 0.95:
		return
	var space := (pl as Player).get_world_3d().direct_space_state
	var eyes := _audit_eyes(pl)
	var chars := _audit_chars()
	if limit > 0 and chars.size() > limit:
		var rr := _ground_rr % chars.size()
		_ground_rr = (rr + limit) % chars.size()
		chars = (chars + chars).slice(rr, rr + limit)
	for n in chars:
		var who := n as Node3D
		if _sunk_seen.has(who.get_instance_id()) or not _near_eyes(who.global_position, eyes, 30.0):
			continue
		var act := _act_of(who)
		if act.begins_with("sit") or act in ["row", "lie", "sleep"]:
			continue
		if absf(who.global_rotation.x) > 0.4 or absf(who.global_rotation.z) > 0.4:
			continue   # yatan / devrilen (yaralı, taşınan)
		if who.has_meta("climber") or who.has_meta("corpse") or who.has_meta("no_ground") or who.has_meta("no_audit") \
				or who.has_meta("airborne"):
			continue   # merdivende, mazgalda, dilde (kendi işareti) ya da yerde yatan ceset: altında zemin aranmaz
		var feet := who.global_position
		var q := PhysicsRayQueryParameters3D.create(feet + Vector3(0, 1.3, 0), feet + Vector3(0, -0.5, 0))
		q.exclude = [(pl as Player).get_rid()]
		for tries in 6:
			var h := space.intersect_ray(q)
			if h.is_empty():
				break
			var col = h["collider"]
			if col is Node and (who.is_ancestor_of(col) or _is_person_part(col) or (not _is_visible_occluder(col) and not (col as Node).has_meta("ground"))):
				q.exclude = q.exclude + [(col as CollisionObject3D).get_rid()]
				continue
			var fy: float = (h["position"] as Vector3).y
			# Taşıyıcısıyla (gemi, kayık) aynı karede kaydırılan gövdenin fizik sunucusundaki yeri bir kare geride: ışın onun eski
			# yerine (küpeşteye) çarpar; bu kare ölçülmez (katının içi denetimindeki gibi)
			var phys_xf: Transform3D = PhysicsServer3D.body_get_state((col as CollisionObject3D).get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM)
			if not phys_xf.origin.is_equal_approx((col as Node3D).global_transform.origin):
				break
			# Görünen ama çarpışmasız bir eşyanın (güverte, araba tablası) üstünde duran havada değildir
			if fy < feet.y - 0.15 and fy > feet.y - 1.5 and not _is_mounted(who) and not Unclip.on_mesh(who, feet):
				_sunk_seen[who.get_instance_id()] = true
				print("VISAUDIT float scene=%s who=%s/%s spk=%s feet=%s floor=%.2f by=%s/%s act=%s meta=%s src=%s shape=%s lp=%s" % [sc.scene_file_path.get_file(),
					who.get_class() if who.get_script() == null else (who.get_script() as Script).get_global_name(), who.get_parent().name,
					who.get_meta("spk", ""), feet.snapped(Vector3.ONE * 0.1), fy, (col as Node).get_parent().name, (col as Node).name, act,
					",".join(who.get_meta_list()), audit_src(who), _shape_desc(col, int(h.get("shape", 0))), who.position.snapped(Vector3.ONE * 0.01)])
			# Alçak bir tablanın, kirişin altında duran (ayağı içinde değil) gömülü değildir
			if fy > feet.y + 0.12 and fy < feet.y + 1.0 and not Unclip.under(who, feet, fy):
				_sunk_seen[who.get_instance_id()] = true
				var walking: bool = who.get_meta("walker", false)
				print("VISAUDIT sunk%s scene=%s who=%s/%s spk=%s feet=%s floor=%.2f by=%s/%s act=%s meta=%s src=%s shape=%s lp=%s" % [" walker" if walking else "", sc.scene_file_path.get_file(),
					who.get_class() if who.get_script() == null else (who.get_script() as Script).get_global_name(), who.get_parent().name,
					who.get_meta("spk", ""), feet.snapped(Vector3.ONE * 0.1), fy, (col as Node).get_parent().name, (col as Node).name, act,
					",".join(who.get_meta_list()), audit_src(who), _shape_desc(col, int(h.get("shape", 0))), who.position.snapped(Vector3.ONE * 0.01)])
			break


## Kalabalık denetimi (otomatik testte, yarım saniyede bir): oyuncunun 35 m yakınındaki insanlar
##   overlap: iki kişi iç içe (yatayda 0.35 m'den yakın, aynı boyda)
##   insolid: bir kişinin gövdesi görünür bir katının (direk, duvar, sandık) içinde
## Her kişi (ya da çift) bir kez bildirilir. Oturanlar, yatanlar, bindirilmişler ve taşınanlar sayılmaz.
var _crowd_seen := {}
var _overlap_prev := {}      # bir önceki denetimde iç içe olan çiftler
var _solid_rr := 0           # katının içi denetiminin sırası
var _ground_rr := 0          # zemin denetiminin sırası

func _crowd_audit() -> void:
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	if not (pl is Player) or _fade.color.a > 0.95:
		return
	var eyes := _audit_eyes(pl)
	var who: Array[Node3D] = []
	for n in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
		var p := n as Node3D
		if p == null or not p.is_visible_in_tree() or not _near_eyes(p.global_position, eyes, 35.0):
			continue
		if p is Soldier and (p as Soldier).pose != "stand":
			continue   # ip çeken, işaret eden, kürekteki asker: pozu kendi yerinde
		var act := _act_of(p)
		if act.begins_with("sit") or act in ["row", "lie", "sleep", "ride", "swim"]:
			continue
		if absf(p.global_rotation.x) > 0.4 or absf(p.global_rotation.z) > 0.4 or _is_mounted(p) or p.has_meta("no_audit") or p.has_meta("corpse"):
			continue   # yerde yatan ceset ayakta biri değildir (üstünden geçilir)
		who.append(p)
	var name_of := func(p: Node3D) -> String:
		var par := p.get_parent()
		var pn := str(par.name)
		if par.get_script() != null and (par.get_script() as Script).get_global_name() != "":
			pn = (par.get_script() as Script).get_global_name()
		var act := str(p.get("activity")) if p.get("activity") != null else ""
		return "%s%s%s%s" % [pn, ("(" + str(p.get_meta("spk")) + ")") if p.has_meta("spk") else "", "[walker]" if p.has_meta("walker") else "",
			("{" + act + "}") if act != "" else ""]
	# İç içe: aynı çift üç ardışık denetimde (0,5 sn arayla) iç içeyse. Yürürken birbirinin yanından geçen ikisi (kalabalık,
	# tellal) bir an çakışır, sayılmaz; testi rastgele düşürüyordu. Duran ya da birlikte yürüyen çift yakalanır.
	var now_pairs := {}
	# Izgara (0,5 m): askerlerle kalabalık yüzlerce kişi; her çift yerine yalnız komşu gözler (eskiden O(n²), düşük kare
	# hızında atış ve dövüş botlarını yavaşlatıyordu)
	var grid := {}
	for i in who.size():
		var gp := who[i].global_position
		var key := Vector2i(floori(gp.x / 0.5), floori(gp.z / 0.5))
		if not grid.has(key):
			grid[key] = []
		(grid[key] as Array).append(i)
	var cand: Array = []
	for key: Vector2i in grid:
		for dx in range(-1, 2):
			for dz in range(-1, 2):
				var other = grid.get(key + Vector2i(dx, dz))
				if other == null:
					continue
				for i: int in grid[key]:
					for j: int in other:
						if j > i:
							cand.append(Vector2i(i, j))
	for ij: Vector2i in cand:
		var i := ij.x
		var j := ij.y
		# Aynı kişi listede iki kez (iki gruptan toplanan) olabiliyor: kendisiyle "iç içe" sayılıyordu (31o, kaos koşusu)
		if who[i] != who[j]:
			var a: Vector3 = who[i].global_position
			var b: Vector3 = who[j].global_position
			if Vector2(a.x - b.x, a.z - b.z).length() < 0.35 and absf(a.y - b.y) < 0.6:
				var key := "o%d_%d" % [mini(who[i].get_instance_id(), who[j].get_instance_id()), maxi(who[i].get_instance_id(), who[j].get_instance_id())]
				# Üç ardışık denetimde (1 sn) iç içeyse sayılır: yük altında (CI, düşük kare hızı) yan yana geçen iki
				# yürüyen (CityLife) iki denetime birden yakalanıp testi rastgele düşürüyordu; duran çift yine yakalanır
				now_pairs[key] = int(_overlap_prev.get(key, 0)) + 1
				if int(now_pairs[key]) < 3:
					continue
				if not _crowd_seen.has(key):
					_crowd_seen[key] = true
					print("VISAUDIT overlap scene=%s a=%s b=%s at=%s src=%s|%s" % [sc.scene_file_path.get_file(), name_of.call(who[i]), name_of.call(who[j]),
						a.snapped(Vector3.ONE * 0.1), audit_src(who[i]), audit_src(who[j])])
	_overlap_prev = now_pairs
	var space := (pl as Player).get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.14
	cap.height = 0.9
	# Katının içi: her denetimde en çok 40 kişi (sırayla); bütün kalabalığa her yarım saniyede şekil sorgusu pahalıydı
	var n_who := who.size()
	var rr := _solid_rr
	_solid_rr = (_solid_rr + 40) % maxi(n_who, 1)
	for w in mini(n_who, 40):
		var p: Node3D = who[(rr + w) % n_who]
		var id := "s%d" % p.get_instance_id()
		if _crowd_seen.has(id):
			continue
		var q := PhysicsShapeQueryParameters3D.new()
		q.shape = cap
		q.transform = Transform3D(Basis(), p.global_position + Vector3(0, 1.05, 0))
		q.collision_mask = 1
		q.exclude = [(pl as Player).get_rid()]
		for h in space.intersect_shape(q, 8):
			var col = h["collider"]
			if not (col is StaticBody3D) or p.is_ancestor_of(col) or _is_person_part(col) or not _is_visible_occluder(col):
				continue
			# Fizik sunucusundaki yeri henüz güncellenmemiş gövde (aynı karede taşınan gemi, kayık): görünen yeri başka
			var phys_xf: Transform3D = PhysicsServer3D.body_get_state((col as CollisionObject3D).get_rid(), PhysicsServer3D.BODY_STATE_TRANSFORM)
			if not phys_xf.origin.is_equal_approx((col as Node3D).global_transform.origin):
				continue
			_crowd_seen[id] = true
			# Çarpışan asıl parça (birleşik gövdelerde ilk parça değil)
			var sz := ""
			var co := col as CollisionObject3D
			var owner_id := co.shape_find_owner(int(h["shape"]))
			var sh := co.shape_owner_get_shape(owner_id, 0) if owner_id >= 0 else null
			if sh is BoxShape3D:
				var xf := co.global_transform * co.shape_owner_get_transform(owner_id)
				sz = "%s@%s" % [(sh as BoxShape3D).size.snapped(Vector3.ONE * 0.1), xf.origin.snapped(Vector3.ONE * 0.1)]
			print("VISAUDIT insolid scene=%s who=%s at=%s by=%s size=%s pos=%s src=%s|%s" % [sc.scene_file_path.get_file(), name_of.call(p),
				p.global_position.snapped(Vector3.ONE * 0.1), (col as Node).get_parent().name, sz, (col as Node3D).global_position.snapped(Vector3.ONE * 0.1),
				audit_src(p), audit_src(col)])
			break


## Denetim satırında çarpışan parçanın boyu ve yeri (kutuysa): hangi nesne olduğu buradan bulunur
func _shape_desc(col: Object, idx: int) -> String:
	var co := col as CollisionObject3D
	if co == null:
		return ""
	var owner_id := co.shape_find_owner(idx)
	if owner_id < 0:
		return ""
	var sh := co.shape_owner_get_shape(owner_id, 0)
	var xf := co.global_transform * co.shape_owner_get_transform(owner_id)
	if sh is BoxShape3D:
		return "%s@%s" % [(sh as BoxShape3D).size.snapped(Vector3.ONE * 0.01), xf.origin.snapped(Vector3.ONE * 0.01)]
	return "%s@%s" % [sh.get_class(), xf.origin.snapped(Vector3.ONE * 0.01)]


## Diyalog ağacı görüntüsü (--dialogshots): sahnenin ilk repliğinde ve sonra her dördüncü replikte, kart ve altyazı ekrana
## oturunca; 640 genişliğinde JPEG, adı replik anahtarı
var _dshot_n := 0
var _shot_key := ""          # ekrandaki son replik: kare çekilene dek değiştiyse kare o anahtarla kaydedilmez

func _dialog_shot(text_key: String) -> void:
	_dshot_n += 1
	if (_dshot_n - 1) % GameState.dialog_shot_every != 0:
		return
	# Denetim modunda (her replik) kısa bekleme: otomatik test replikleri hızlı geçtiği için 0,45 sn çoğunu kaçırıyordu.
	# DSHOT_GECIKME (sn; yalnız kare denetimi, PACE=1 ile): kare repliğin ortasında (el hareketi ve tutuş oturmuş)
	var gec := float(OS.get_environment("DSHOT_GECIKME")) if OS.has_environment("DSHOT_GECIKME") \
		else (0.12 if GameState.dialog_shot_every == 1 else 0.45)
	await get_tree().create_timer(gec, true, false, true).timeout
	if not line_open or _fade.color.a > 0.9:
		return
	if _shot_key != text_key:
		return      # replik çoktan değişti: ekrandaki başka bir repliğin karesi bu anahtarla kaydedilmesin
	await RenderingServer.frame_post_draw
	if _shot_key != text_key:
		return
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	if not _tamboy():
		img.resize(640, int(640.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	DirAccess.make_dir_recursive_absolute(GameState.dialog_shots_dir)
	img.save_jpg(GameState.dialog_shots_dir.path_join(text_key + ".jpg"), 0.85 if _tamboy() else 0.78)


## --tamboy (yalnız kare denetimi): diyalog ve oynanış kareleri küçültülmeden, tam boy, kalite 85
static func _tamboy() -> bool:
	return "--tamboy" in OS.get_cmdline_user_args()


## Karakterin iş hareketi: kişinin activity'si, yoksa (asker) iskeletinkinin (kürekteki asker yalnız rig.activity'yi kurar)
func _act_of(n: Node) -> String:
	var a = n.get("activity")
	if a != null and str(a) != "":
		return str(a)
	var rg = n.get("rig")
	if rg != null and rg is Rig:
		return str((rg as Rig).activity)
	return ""


## Denetimlerin baktığı yerler: oyuncu ve (ara sahnede başka yere bakan) etkin kamera. Ara sahne kamerasının gösterdiği
## kalabalık oyuncudan uzakta olabilir (Fatih'in girişi, gemi geçişi); eskiden yalnız oyuncunun çevresi denetleniyordu.
func _audit_eyes(pl: Node3D) -> Array[Vector3]:
	var out: Array[Vector3] = [pl.global_position]
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_to(pl.global_position) > 3.0:
		out.append(cam.global_position)
	return out


func _near_eyes(p: Vector3, eyes: Array[Vector3], r: float) -> bool:
	for e in eyes:
		if p.distance_to(e) <= r:
			return true
	return false


## Yerdeki/gömülü denetimine giren karakterler (kişiler, askerler, Hikmet); bütün sahne ağacını taramak yerine gruplar
func _audit_chars() -> Array:
	var seen := {}
	for g: String in ["persons", "soldiers", "persons_hikmet"]:
		for n in get_tree().get_nodes_in_group(g):
			if (n is Person or n is Soldier or n is Hikmet) and (n as Node3D).is_visible_in_tree():
				seen[n] = true
	return seen.keys()


## Denetim satırlarında bir karakterin kaynağı: sahne kökünden kişiye ataların sınıf (betik) ya da düğüm adları,
## adsız düğümler sınıf adıyla (ör. "Chapter26>BattleExtras>Node3D>Person"). Hangi kurucunun yerleştirdiği buradan bulunur.
static func audit_src(n: Node) -> String:
	var parts := PackedStringArray()
	var root: Node = n.get_tree().current_scene if n.is_inside_tree() else null
	var q: Node = n
	while q != null and q != root:
		var s := q.get_script() as Script
		var nm: String = str(s.get_global_name()) if s != null and s.get_global_name() != "" else str(q.name)
		if nm.begins_with("@"):
			nm = q.get_class()
		parts.insert(0, nm)
		q = q.get_parent()
	if root != null:
		parts.insert(0, str(root.name))
	return ">".join(parts)


func _is_mounted(n: Node) -> bool:
	var q: Node = n.get_parent()
	while q != null:
		if q is Horse:
			return true
		q = q.get_parent()
	return false


## Göz ile konuşanın başı arasındaki ilk görünür ağ (oyuncu, konuşan, insanlar, çok küçük ya da çok büyük
## parçalar, saydam ve ışık parçaları sayılmaz). Kutular ağın kendi ekseninde test edilir (döndürülmüş namlu da doğru).
func _mesh_between(sc: Node, p: Node, who: Node, eye: Vector3, head: Vector3) -> MeshInstance3D:
	var d := eye.distance_to(head)
	for n in sc.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null or not mi.is_visible_in_tree() or mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		if p.is_ancestor_of(mi) or who.is_ancestor_of(mi) or _is_person_part(mi):
			continue
		if mi.get_parent() and (mi.get_parent().name == "Dressing" or mi.get_parent().has_meta("dressing")):
			continue    # birleşik eşya ağı: kutusu parçaların tamamını kapsar, kutu testi yanıltır (kara surlarında
			            # ikinci Dressing'in adı çakışıp "@Node3D@…" oluyordu: 26o'da Hasan "görünmüyor" sanılıyordu)
		if mi.mesh is TorusMesh:
			continue    # ince halka: kutusu içini de kapsar
		var gone := false
		var q: Node = mi
		while q != null and not gone:
			gone = q.is_queued_for_deletion()
			q = q.get_parent()
		if gone:
			continue    # bu karede silinen sahne (otomatik testte başlık kartı beklemez)
		var m := mi.material_override as BaseMaterial3D
		if m and (m.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED or m.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED):
			continue
		var box := mi.get_aabb()
		var gs := mi.global_transform.basis.get_scale() * box.size
		if gs.x > 25.0 or gs.y > 25.0 or gs.z > 25.0 or maxf(gs.x, maxf(gs.y, gs.z)) < 0.35 or minf(gs.x, minf(gs.y, gs.z)) < 0.03:
			continue
		var dims := [absf(gs.x), absf(gs.y), absf(gs.z)]
		dims.sort()
		if dims[1] < 0.15:
			continue    # ince direk, sırık, halat: bir yüzü örtemez
		if mi.mesh is ArrayMesh and gs.x > 8.0 and gs.z > 8.0:
			continue    # birleşik (çok parçalı) ağ: kutusu aradaki boşlukları da kapsar, kutu testi yanıltır
		var inv := mi.global_transform.affine_inverse()
		var a := inv * eye
		var b := inv * head
		if box.has_point(a) or box.has_point(b):
			continue
		var at = box.intersects_segment(a, b)
		if at == null:
			continue
		var gp := mi.global_transform * (at as Vector3)
		if eye.distance_to(gp) < d - 0.5 and gp.distance_to(head) > 0.5:
			if mi.has_meta("birlesik") and not _ag_orter(mi, eye, head):
				continue
			return mi
	return null


## Birleşik ağ (direk + seren, bütün gövde): kutusu aradaki boşlukları da kapsar. Üçgenlerin kendisine bakılır: gözden
## başın ortasına ve dört yanına (12 cm) giden beş çizgiden ikisi kesiliyorsa gerçekten örtüyordur.
static func _ag_orter(mi: MeshInstance3D, eye: Vector3, head: Vector3) -> bool:
	var uc := mi.mesh.get_faces()
	var inv := mi.global_transform.affine_inverse()
	var yan := (head - eye).cross(Vector3.UP).normalized() * 0.12
	var n := 0
	for o: Vector3 in [Vector3.ZERO, yan, -yan, Vector3(0, 0.12, 0), Vector3(0, -0.12, 0)]:
		var a := inv * eye
		var b := inv * (head + o)
		for k in range(0, uc.size(), 3):
			if Geometry3D.segment_intersects_triangle(a, b, uc[k], uc[k + 1], uc[k + 2]) != null:
				n += 1
				break
	return n >= 2


## Görünen bir engel mi: konuşma alanları (Interact_*) ve görünmez sınırlar sayılmaz.
func _is_visible_occluder(n: Node) -> bool:
	if String(n.name).begins_with("Interact_") or n is Area3D:
		return false
	var q: Node = n
	while q != null:
		if q.is_queued_for_deletion():
			return false
		q = q.get_parent()
	if n.has_meta("facade") or n.has_meta("wall"):
		return true
	for c in n.get_children():
		if c is GeometryInstance3D and (c as GeometryInstance3D).is_visible_in_tree():
			return true
	return false


func _is_person_part(n: Node) -> bool:
	var q: Node = n
	while q != null:
		if q is Person or q is Hikmet or q is Soldier:
			return true
		q = q.get_parent()
	return false


## Ara sahnede (oyuncu donmuşken) kamera konuşana yumuşakça döner: Fatih'le konuşurken bağıran Hikmet görünsün.
## Konuşan zaten görüş alanındaysa, çok yakın/uzaksa ya da oynanan karakterin kendisiyse dönülmez.
func _focus_speaker(speaker_key: String) -> void:
	if GameState.autotest or cinematic:
		return
	var sc := get_tree().current_scene
	var pl = sc.get("player") if sc else null
	if not (pl is Player):
		return
	var p := pl as Player
	# bakis_tut: bölüm bakışı bir şeyde tutuyor (3: telsiz). konusurken_is: el işi sürüyor, konuşan arkadaysa baş işten kalkmaz
	# (28o: kazık çakan oyuncu "Kâtip!" deyince geriye dönüyor, tokmak boşa sallanıyordu)
	if not p.frozen or p.camera == null or not p.camera.current or p.has_meta("bakis_tut") or konusurken_is:
		return
	# Ekranda iş göstergesi açık (10z ateş çubuğu, 10b döküm): baş yine işte kalır. Aşçı konuşunca bakış ona dönüyor, taşan kazan
	# kadrajın dışında kalıyordu
	if tus != null and tus._gosterge_acik():
		return
	if _SPEAKER_STYLE.get(speaker_key, "") == p.hand_style:
		return
	var who := find_speaker(speaker_key)
	if who == null or who == p:
		return
	var head := who.global_position + Vector3(0, 1.5 * who.scale.y, 0)
	var eye := p.camera.global_position
	var d := eye.distance_to(head)
	if d < 1.2 or d > 28.0 or (who.has_meta("cameo") and d > 5.0):      # koridordaki Nihat: replik telsizden (24: alay başlarken bakış duvarın ardındaki ona dönüyordu)
		return
	var fwd := -p.camera.global_transform.basis.z
	if fwd.angle_to((head - eye).normalized()) < deg_to_rad(22.0):
		return
	var to := head - p.global_position
	var yaw := atan2(-to.x, -to.z)
	var pitch := atan2(to.y - p.eye_height, Vector2(to.x, to.z).length())
	var tw := p.create_tween().set_parallel(true)
	tw.tween_property(p, "rotation:y", p.rotation.y + wrapf(yaw - p.rotation.y, -PI, PI), 0.45).set_trans(Tween.TRANS_SINE)
	tw.tween_property(p.camera, "rotation:x", clampf(pitch, -1.2, 1.2), 0.45).set_trans(Tween.TRANS_SINE)


## Söz bitince ağız hemen kapanır, ama bakış ve yüz ifadesi kısa süre kalır: sıradaki söz gelirse dinleyen başını çevirip
## geri dönmeden yeni konuşana bakar (eskiden her satır arasında herkes bırakılıp yeniden dönüyordu)
func _dinleyen_ertele(turned: Array) -> void:
	_release_listeners(_birakilacak)
	_birakilacak = turned
	for n in turned:
		if is_instance_valid(n):
			n.talking = false
	if _dinle != null:
		_dinle.birak()
		_son_konusan_sn = _saat
		_son_bitis_kare = Engine.get_process_frames()
	_birak_no += 1
	get_tree().create_timer(Dinle.BIRAK if _dinle != null else 0.8, false).timeout.connect(_dinleyen_birak.bind(_birak_no))


func _dinleyen_birak(no: int) -> void:
	if no == _birak_no:
		var b := _birakilacak
		_birakilacak = []
		_release_listeners(b)


func _release_listeners(turned: Array) -> void:
	for n in turned:
		if is_instance_valid(n):
			if _dinle == null:
				Dinle.al(n)      # yalnız bu replik için döndürülenler bırakılır (bölümün verdiği bakış kalır)
			n.talking = false
			var r = n.get("rig")
			if r is Rig:
				r.mood = ""


## Bilerek karanlıkta söylenen replikler (telsizden gelen ses, kapanış): denetim uyarısı vermez.
## Anahtarında RADIO geçmeyen ama karanlıkta telsize söylenen replikler (telsiz kartı çıkar)
const RADIO_DARK := ["D3_H_END_34B", "D3_H_END_34B_KIND"]
const DARK_OK := ["D2_H_24", "D21_T_WAIT", "D10L_T_COLLAPSE", "D10L_N_DIG_1", "D10L_N_DIG_2"]


func _radio_card() -> void:
	var l := Label.new()
	l.text = "📻  " + tr("UI_RADIO_CARD")
	l.add_theme_font_size_override("font_size", 26)
	l.add_theme_color_override("font_color", Color("6ff2c8"))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(l)


## Oyuncunun kendisi ya da telsizdeki sesler: kimseyi döndürmez.
const _SELF_SPEAKERS := ["SPK_TOLGA", "SPK_NIHAT", "SPK_HIKMET", "SPK_SINERJI"]


## Karşıdaki biri konuşurken yakındaki boşta duran askerler/kişiler oyuncuya döner
## (sırtı dönük konuşma olmasın). Konuşan (en yakın) ağzını oynatır. Satır bitince bırakılır.
func _face_listeners(speaker_key: String, text_key := "") -> Array:
	var eski := _birakilacak
	_birakilacak = []
	_birak_no += 1
	var yeni := _dinle_ac(speaker_key, text_key) if Dinle.ACIK and not _fast() else _dinleyen_sec(speaker_key, text_key, eski)
	# Önceki sözün dinleyenlerinden bu sözde yeri olmayan bırakılır; kalanın yüzü yeni söze göre
	for n in eski:
		if not is_instance_valid(n):
			continue
		if not n in yeni:
			_release_listeners([n])
		elif not n.talking and n.get("rig") is Rig:
			(n.get("rig") as Rig).mood = ""
	return yeni


## Sözün çevresi Dinle parçasına verilir (scripts/npc/dinle.gd): dinleyenler kendi gecikmeleriyle konuşana, konuşan sözünü
## söylediği kişiye bakar. Burada yalnız kim konuşuyor, kime söylüyor, kimler duyuyor bulunur. Döner: ağzı bu sözle oynayan
var _dinle: Node
var _son_konusan: Node3D
var _son_konusan_sn := -99.0
var _son_bitis_kare := 0
var _son_muhatap: Node3D
const MUHATAP_SN := 6.0      # iki söz arası bundan uzunsa yeni konuşma sayılır: ilk söz oyuncuya
const DUYAR := 6.0           # m
## Adı anılmadan seslenilenler (Türkçe metinde): kime
const HITAP := {"Sultanım": "SPK_FATIH", "Hünkârım": "SPK_FATIH", "Şehzadem": "SPK_SEHZADE", "İmparatorum": "SPK_EMPEROR", "Efendimiz": "SPK_EMPEROR"}
const HITAP_TOLGA := ["Frenk", "Evlât", "Evlat", "Kâtip", "Yabancı", "Sigortacı"]


func _dinle_ac(speaker_key: String, text_key: String) -> Array:
	var cam := get_viewport().get_camera_3d()
	if cam == null or _inner:
		return []      # içinden konuşuyor: kimse dönmez, bakanlar bakmayı sürdürür
	var sc := get_tree().current_scene
	var p = sc.get("player") if sc else null
	var me: Node3D = p if p is Node3D and (p as Node3D).is_inside_tree() else cam
	var oyuncu: bool = p is Player and _SPEAKER_STYLE.get(speaker_key, "") == (p as Player).hand_style
	var kim: Node3D = me if oyuncu else _portrait_speaker(speaker_key)
	var uzak := kim != null and kim.global_position.distance_to(me.global_position) > DUYAR
	if not oyuncu and speaker_key in _SELF_SPEAKERS and (kim == null or uzak or kim.has_meta("cameo")):
		return []      # telsizden gelen ses kimseyi döndürmez
	if _dinle == null:
		_dinle = Dinle.kur(self, [], null)
		_dinle.process_mode = Node.PROCESS_MODE_PAUSABLE
		_dinle.tut = func() -> bool: return _choice_box.visible      # sorusunu soran, cevabı beklerken bakmayı sürdürür
	var adaylar: Array = []
	var yakin: Node3D = null
	var yd := 9.0
	for n: Node in get_tree().get_nodes_in_group("persons") + get_tree().get_nodes_in_group("soldiers"):
		var c := n as Node3D
		if c == null or c == kim or not c.is_visible_in_tree():
			continue
		var d := c.global_position.distance_to(me.global_position)
		if d < DUYAR or (kim != null and c.global_position.distance_to(kim.global_position) < DUYAR):
			adaylar.append(c)
		if kim == null and d < yd and Dinle.tur(c) == 2 and (c.get("look_target") == null or Dinle.bizim_mi(c)):
			yd = d
			yakin = c
	var out: Array = []
	if kim == null:
		kim = yakin      # konuşan sahnede yok ya da işaretsiz: en yakındaki konuşur gibi yapar
		if kim == null:
			return []
	var muhatap: Node3D = null
	if oyuncu:
		# Oyuncuyu az önce konuştuğu kişiler dinler; yoldan geçen durup dönmez
		var l: Array = _dinle.dinleyenler()
		if _son_konusan != null and is_instance_valid(_son_konusan) and _saat - _son_konusan_sn < MUHATAP_SN:
			l.append(_son_konusan)
		adaylar = adaylar.filter(func(c: Node3D) -> bool: return c in l or c.get("look_target") == me)
	else:
		muhatap = _muhatap_bul(kim, me, text_key, adaylar)
		if kim.get("talking") == false:
			kim.set("talking", true)
			out.append(kim)
			var r = kim.get("rig")
			if r is Rig and text_key != "":      # yüz ifadesi repliğe göre (Türkçe metinden; notlar ve noktalama)
				r.mood = Rig.mood_of(speaker_key, _tr_metin(text_key))
	_dinle.dinle(adaylar, kim, {"muhatap": muhatap, "genel": me, "taze": _son_bitis_kare, "obekler": _obekler(text_key),
		"menzil": INF if uzak else Dinle.MENZIL})
	_son_konusan = kim
	_son_konusan_sn = _saat
	_son_muhatap = muhatap
	return out


func _tr_metin(text_key: String) -> String:
	var t := TranslationServer.get_translation_object("tr")
	var s: String = t.get_message(text_key) if t else ""
	return s if s != "" else tr(text_key)


## Sözün kime söylendiği: adıyla seslenilen, yoksa az önce konuşan, konuşma yeni başlıyorsa ya da oyuncu konuştuysa oyuncu
func _muhatap_bul(kim: Node3D, me: Node3D, text_key: String, yakinlar: Array) -> Node3D:
	var metin := _tr_metin(text_key)
	var adlar := [tr("SPK_TOLGA")] + HITAP_TOLGA
	if me is Player and (me as Player).hand_style != "tolga":
		adlar = []
		for s: String in _SPEAKER_STYLE:
			if _SPEAKER_STYLE[s] == (me as Player).hand_style:
				adlar = [tr(s).get_slice(" ", 0)]
	for ad: String in adlar:
		if _seslenir(metin, ad):
			return me
	for h: String in HITAP:
		if _seslenir(metin, h):
			var b := _portrait_speaker(HITAP[h])
			if b != null and b != kim and b in yakinlar:
				return b
	for c: Node3D in yakinlar:
		var spk := str(c.get_meta("spk", c.get_meta("speaker", "")))
		if spk == "" and str(c.get("face_id")) != "":
			spk = str(SPEAKER_FACE.find_key(c.get("face_id")))
		if spk.begins_with("SPK_") and _seslenir(metin, tr(spk).get_slice(" ", 0)):
			return c
	if _saat - _son_konusan_sn > MUHATAP_SN or _son_konusan == null or not is_instance_valid(_son_konusan):
		return me
	if _son_konusan == kim:
		return _son_muhatap if is_instance_valid(_son_muhatap) and _son_muhatap.is_visible_in_tree() else me
	return _son_konusan if _son_konusan == me or _son_konusan in yakinlar else me


## Metinde bu adla sesleniliyor mu ("Hasan, bak", "Git, Tolga.", "Halil Paşa!"): ad cümlenin başında ya da virgülden sonra, ardı noktalama
static func _seslenir(metin: String, ad: String) -> bool:
	if ad.length() < 3 or metin.findn(ad) < 0:
		return false
	var re := RegEx.new()
	re.compile("(?i)(?:^|[.,;:!?…—\\)\"]\\s*)" + ad + "(?:\\s(?:Bey|Beyim|Efendi|Paşa|Ağa|Usta|Reis|Hoca|Amca|Hatun|Çelebi|Aşçıbaşı))?\\s*(?:[.,;!?…]|$)")
	return re.search(metin) != null


## Sözün öbek sonları (sn): dinleyen orada başını sallar. Ses çizelgesindeki susmalardan; çizelge yoksa boş (Dinle kendi aralığını kullanır)
func _obekler(text_key: String) -> Array:
	var c := LipSync.cizelge(text_key)
	var out: Array = []
	if c.is_empty():
		return out
	var t: PackedFloat32Array = c["t"]
	var v: PackedByteArray = c["v"]
	for i in t.size() - 1:
		if v[i] == LipSync.DINLENME and i > 0 and t[i + 1] - t[i] > 0.2:
			out.append(t[i] / GameState.voice_speed())
	if t.size() > 1:
		out.append(t[t.size() - 1] / GameState.voice_speed())
	return out


## DINLE0=1 ve hızlı bot: dinleyenler aynı karede döner, söz bitince bırakılır
func _dinleyen_sec(speaker_key: String, text_key: String, eski: Array) -> Array:
	var out: Array = []
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return out
	var me: Node3D = cam
	var sc := get_tree().current_scene
	var p = sc.get("player") if sc else null
	if p is Node3D and (p as Node3D).is_inside_tree():
		me = p
	if speaker_key in _SELF_SPEAKERS:
		# Oyuncu cevap verirken az önce konuştuğu kişiler ona bakmayı sürdürür (eskiden tam o anda başlarını çeviriyorlardı)
		if p is Player and not _inner and _SPEAKER_STYLE.get(speaker_key, "") == (p as Player).hand_style:
			for n in eski:
				if is_instance_valid(n) and n is Node3D and n.has_meta("_hud_turned") and (n as Node3D).global_position.distance_to(me.global_position) < 6.0:
					Dinle.ver(n, me)
					out.append(n)
		return out
	var here := me.global_position
	var near: Node3D = null
	var nd := 9.0
	var cands: Array = []
	# Konuşanın kendisi sahnedeyse (yüzü ya da "spk" işareti) ağzını o oynatır; yanındaki rastgele biri değil
	var known := find_speaker(speaker_key)
	for n in get_tree().get_nodes_in_group("soldiers") + get_tree().get_nodes_in_group("persons"):
		var c := n as Node3D
		if c == null or c == known or not c.is_visible_in_tree() or (c.get("look_target") != null and not (c in eski and c.has_meta("_hud_turned"))):
			continue
		if Unclip.lying(c):
			continue   # yatan (yaralı, uyuyan) söz sürerken dönmez: ayak ucundan savruluyor ya da ayağa dikiliyordu (37o, 31o)
		if c.has_meta("garrison"):
			continue   # nöbetteki asker (surda, sırada) konuşmaya dönmez
		if c is Soldier and ((c as Soldier).pose != "stand" or ((c as Soldier).rig != null and (c as Soldier).rig.activity != "")):
			continue   # G17: iş istasyonundaki asker (pozu "stand", işi rig.activity'de: aşçı kepçeyle) işini bırakıp dönmez
		if c is Person and ((c as Person)._busy or (c as Person).rig == null or (c as Person).rig.activity != ""):
			continue
		var d := Vector2(c.global_position.x - here.x, c.global_position.z - here.z).length()
		if d < nd:
			nd = d
			near = c
		if d < 4.5:
			cands.append(c)
	if known:
		near = null
		if known.get("talking") == false:
			known.talking = true
			out.append(known)
			var kr = known.get("rig")
			if kr is Rig and text_key != "":
				var ktr := TranslationServer.get_translation_object("tr")
				var ksrc: String = ktr.get_message(text_key) if ktr else ""
				kr.mood = Rig.mood_of(speaker_key, ksrc if ksrc != "" else tr(text_key))
	if near and not near in cands:
		cands.append(near)
	# Kimin kime baktığı: konuşan sahnedeyse yakındakiler konuşana döner (Fatih konuşurken askerler Fatih'e bakar);
	# konuşanın bölümce verilmiş bir bakışı yoksa ve oyuncuya yakınsa, oyuncuya döner (sözü ona). Konuşan sahnede
	# değilse (uzakta, görünmüyor) en yakındaki konuşur gibi yapar ve oyuncuya bakar.
	if known and (known.get("look_target") == null or (known in eski and known.has_meta("_hud_turned"))) and known.get("rig") != null \
			and (known.get("rig") as Rig).activity == "" and not known.has_meta("no_face_player") and not Unclip.lying(known) \
			and known.global_position.distance_to(here) < 6.0:
		Dinle.ver(known, me)
		if not known in out:
			out.append(known)
	for c in cands:
		Dinle.ver(c, known if known else me)
		out.append(c)
	if near:
		near.talking = true
		# Yüz ifadesi repliğe göre (Türkçe metinden; notlar ve noktalama)
		var r = near.get("rig")
		if r is Rig and text_key != "":
			var trt := TranslationServer.get_translation_object("tr")
			var src: String = trt.get_message(text_key) if trt else ""
			r.mood = Rig.mood_of(speaker_key, src if src != "" else tr(text_key))
	return out


## Seslendirme dosyası (varsa). Dil: oyunun o anki dili.
func voice_stream(text_key: String) -> AudioStream:
	if text_key == "" or " " in text_key:
		return null
	return SozOnden.al(_ses_yolu(text_key))


static func _ses_yolu(text_key: String) -> String:
	return "res://assets/audio/voice/%s/%s.mp3" % [TranslationServer.get_locale().substr(0, 2), text_key]


## HIZ: söz istenir istenmez sesi iş parçacığında okunmaya başlar; dosyanın yolunu döndürür (beklenecek ses yoksa ""). Sözü açan karede diskten
## okumak 21-26 ms tutuyordu, her sözde oyun bir an takılıyordu
const SES_BEKLE := 0.25               # sn: okuma bundan uzun sürerse söz daha çok beklemez, kalanı eskisi gibi o karede okunur
static var _bos_ses: AudioStreamWAV

## Ayak üstü sözün sesi daha okunuyorken çalan boş ses: bölümler sözün sürdüğünü _voice.playing'den anlar, bir iki karelik boşluk olmasın
static func _bosluk() -> AudioStreamWAV:
	if _bos_ses == null:
		_bos_ses = AudioStreamWAV.new()
		_bos_ses.mix_rate = 8000
		var b := PackedByteArray()
		b.resize(4000)
		_bos_ses.data = b      # 0,5 sn, SES_BEKLE'den uzun
	return _bos_ses


func _ses_iste(text_key: String) -> String:
	if _fast() or text_key == "" or " " in text_key:
		return ""
	var yol := _ses_yolu(GameState.line_variant(text_key))
	SozOnden.iste(yol)
	return yol


func _ses_okunsun(yol: String) -> void:
	var t0 := Time.get_ticks_msec()
	while yol != "" and not SozOnden.hazir(yol) and Time.get_ticks_msec() - t0 < SES_BEKLE * 1000.0 and is_inside_tree():
		await get_tree().process_frame


## Söylenmeden atılan ayak üstü söz ses denetiminde yazılır (--audioaudit): hikâyenin tek açıklaması olan söz kaybolmasın
func _bark_atildi(anahtar: String, neden: String) -> void:
	if GameState.pace:
		print("PACE drop t=%.1f key=%s %s" % [_pace_now(), anahtar, neden])      # film koşularında (izle.sh) da görünür
	var ad := GameState.get_node_or_null("AudioAudit") as AudioAudit
	if ad:
		ad._report("drop_line", anahtar, neden)


## Aynı bağırış döngüde üst üste gelmesin (oyuncu filmleri: 26'da "Komutanı gemiye!" 49 kez, 39o'da "Kiremit!" 23 kez). Bir
## iş sürerken ilk üçü olduğu gibi söylenir, sonra araları açılır (20, 40, 80 sn...); iş değişince baştan sayılır. Oyuncunun
## bastığı tuşa yanıt olan söz (E, eşya) hep söylenir. Uyarının yazısı, işareti ve sesi bölümde, onlara dokunulmaz.
var _bark_kac := {}                   # sözün anahtarı -> [iş, kaç kez söylendi, son söylendiği an (ms)]


func _bark_fazla(anahtar: String) -> bool:
	if anahtar == "" or GameState.autotest or not _bark_kac.has(anahtar) or Time.get_ticks_msec() - tus.is_ms < 700:
		return false
	var k: Array = _bark_kac[anahtar]
	return k[0] == _bark_evre() and k[1] >= 3 and Time.get_ticks_msec() - int(k[2]) < 20000 * int(pow(2.0, mini(k[1] - 3, 6)))


## SON SÖYLENENİ ATLA (ortak parça): bir listeden sıradaki ayak üstü sözü seçer. Önce hiç duyulmamış olan, hepsi duyulduysa en eski
## duyulan gelir; son söylenen ikinci kez üst üste gelmez. Kuyruktayken atılan (bark: bayat, üst üste) söz söylenmiş sayılmaz.
##   hud.bark_sec("SPK_VAN", ["D5_V_1", "D5_V_3", "D5_V_4"], 3.5, true)
## ayar: "sirayla": true (uyarı kademesi: liste sırası; yoksa rastgele) · "bir_kez": true (hepsi duyulunca susar, "" döner)
## Döner: seçilen anahtar. Yalnız seçmek için hud.sec_soz(liste, ayar).
const SEC_BEKLER := 25000             # ms: bark sırada en çok 20 sn bekler; bu sürede seçilen de duyulmuş sayılır
var _secilen := {}                    # anahtar -> seçildiği an (ms; aynı ms'dekiler sırayla ayrılsın diye küsuratlı)
var _secim_no := 0


func sec_soz(anahtarlar: Array, ayar := {}) -> String:
	var simdi := Time.get_ticks_msec()
	var yeni: Array = []
	var eski := ""
	var eski_ms := INF
	var son := ""
	var son_ms := -1.0
	for a: String in anahtarlar:
		var ms := float(_bark_kac[a][2]) if _bark_kac.has(a) else -1.0
		if _secilen.has(a) and simdi - float(_secilen[a]) < SEC_BEKLER:
			ms = maxf(ms, float(_secilen[a]))
		if ms < 0.0:
			yeni.append(a)
			continue
		if ms < eski_ms:
			eski_ms = ms
			eski = a
		if ms >= son_ms:
			son_ms = ms
			son = a
	var k := ""
	if not yeni.is_empty():
		k = yeni[0] if ayar.get("sirayla", false) or GameState.autotest else yeni.pick_random()
	elif not ayar.get("bir_kez", false):
		k = eski
		if k == son and anahtarlar.size() > 1:      # aynı anda seçilmiş iki söz
			k = anahtarlar[(anahtarlar.find(son) + 1) % anahtarlar.size()]
	if k != "":
		_secim_no += 1
		_secilen[k] = simdi + fmod(_secim_no * 0.0001, 0.9)
	return k


func bark_sec(speaker_key: String, anahtarlar: Array, seconds := 4.0, interrupt := false, ayar := {}) -> String:
	var k := sec_soz(anahtarlar, ayar)
	if k != "":
		bark(speaker_key, k, seconds, interrupt)
	return k


func _bark_say(anahtar: String, evre: String) -> void:
	var k: Array = _bark_kac.get(anahtar, ["", 0, 0])
	_bark_kac[anahtar] = [evre, int(k[1]) + 1 if k[0] == evre else 1, Time.get_ticks_msec()]


## Engellemeyen replik: kendi kendine kaybolur (eşya yorumları gibi).
## interrupt = true: çalan sözü bekleme, hemen söyle (çığlık, darbe anı).
func bark(speaker_key: String, text_key: String, seconds := 4.0, interrupt := false) -> void:
	# Önceki ayak üstü sözün sesi sürüyorsa onu kesmez, bitince söylenir (eskiden aynı karede gelen iki söz birbirini
	# kesiyordu: asker uyarısı + Tolga, telsizin iki satırı). Arka planda konuşma (say_chain) sürerken de o anki repliği
	# kesmez: replik bitince söylenir. Menü açıkken de bekler (o an istenen söz hiç söylenmiyordu).
	# Tek kapı: iki ayrı bekleme döngüsü, sırada bekleyen birkaç sözü aynı karede birlikte bırakıyordu; hepsi art arda
	# çalıp birbirini ilk saniyede kesiyordu (ses denetimi: 33O'da on söz zincirleme kesiliyordu)
	# Sırada bir replik bekliyorsa ayak üstü söz ona yol verir (5'te art arda alınan parçaların sözleri Hikmet'in
	# repliğini 8 sn bekletip sonunda biri yarıda kesiliyordu)
	# "Hemen söyle" (interrupt): konuşma zincirinin bitmesini değil, yalnız o anki satırı bekler, iki satırın arasına girer
	# (say() ona yol verir). Zincirin sonunda birlikte bırakılıp birbirini kesen ya da bayat gelen uyarı kalmaz.
	var gen := _cut_gen
	var evre := _bark_evre()
	var sokak := text_key != "" and (_bark_srcs.has(text_key) or _bark_srcs.has(GameState.line_variant(text_key)))
	if not sokak and _bark_fazla(text_key):
		_bark_atildi(text_key, "ust uste")
		await get_tree().create_timer(seconds, false).timeout      # sözü bekleyen döngünün hızı değişmesin
		return
	if not sokak:
		_bark_sira += 1
	var sira := _bark_sira
	var ses := _ses_iste(text_key)
	var sinir := 9.0 if interrupt else (6.0 if sokak else 20.0)      # seslendirilmiş bir satır 7-8 sn sürebiliyor
	var waited := 0.0
	var acil := false
	while true:
		var voice_busy := not _fast() and ((_bark_busy and _voice.playing and (not interrupt or waited > 0.0)) or (_say_waiting > 0 and not interrupt))
		# Duraklatmada duran sesin playing'i false döner: sıradaki söz onu bitmiş sanıp menünün arkasında çalıyordu
		if not (get_tree().paused or ((voice_busy or line_open or (_chain_running > 0 and not interrupt)) and waited <= sinir)):
			break
		if interrupt and line_open and not acil:
			acil = true
			_acil += 1
		await get_tree().process_frame
		if not is_inside_tree():
			return      # beklerken sahne değişti (HUD ağaçtan çıktı): söz bayat, her karede get_tree() hatası verirdi
		if not get_tree().paused:
			waited += get_process_delta_time()
	if acil:
		_acil -= 1
	if gen != _cut_gen:
		return      # beklerken ses olayla kesildi (suya çarpma vb.): bayat söz söylenmez
	# Uzun bekleyen söz, anı geçtiyse söylenmez: "anteni aldın" sözü parça çoktan saklandıktan sonra gelmesin. Aynı hedef
	# sürüyorsa ve ardından yeni söz istenmediyse hâlâ yerindedir, sırası gelince söylenir (eskiden 6 sn'yi geçen her söz
	# sessizce atılıyordu: 35O'da konvoyun geldiği hiç duyulmuyordu)
	if waited > sinir or (waited > 6.0 and (sira != _bark_sira or evre != _bark_evre())):
		_bark_atildi(text_key, "bekleme=%.1f" % waited)
		return
	if interrupt and _voice.playing:
		AudioAudit.cut_ok_until = Time.get_ticks_msec() + 400     # çığlık, darbe: bilerek keser
	if line_open:
		_bark_atildi(text_key, "replik surerken")
		return      # açık bir replik hâlâ sürüyor: ayak üstü söz onun sesini ve altyazısını kesmesin (atlanır)
	_bark_id += 1
	var my_id := _bark_id
	_bark_say(text_key, evre)
	if text_key != "":
		text_key = GameState.line_variant(text_key)
	_audit(speaker_key, text_key)
	if GameState.autotest and not _street_line(text_key):
		_portrait_audit(speaker_key, text_key)
	_show_line(speaker_key, tr(text_key), false)
	_sub_text.visible_ratio = 1.0
	if _is_note(text_key):
		_stage_action(speaker_key, text_key)     # "(Tuğrayı görür, kâğıdı alnına götürür.)": salt eylem notu jestle oynar
	line_shown.emit(text_key)
	GameState.note_line(text_key)
	if not _fast():
		if not SozOnden.hazir(ses):
			_bark_busy = true
			_voice.stream = _bosluk()
			_voice.play()
			await _ses_okunsun(ses)
			if not is_inside_tree():
				return
			if my_id != _bark_id or line_open:      # bu iki karede söz kesildi ya da yenisi geldi
				return
		var vs := voice_stream(text_key)
		_bark_busy = vs != null
		if vs:
			var sn := GameState.voice_len(vs) + 0.3
			if _street_held != null and sn > _street_secs:      # sokaktaki, sesi bitene dek konuşur gibi durur
				SideEvents.street_hold(_street_held, sn)
			_voice.stream = vs
			_voice.volume_db = VoiceGain.db(text_key)
			_voice.pitch_scale = GameState.voice_speed()
			_voice_follow(text_key)
			_voice.play()
			# Ses süreden uzunsa altyazı sesin sonuna kadar kalır
			seconds = maxf(seconds, GameState.voice_len(vs) + 0.3) if seconds < 20.0 else seconds
		elif not _is_note(text_key):
			mumble.speak(minf(1.6, _sub_text.text.length() * 0.028), VOICE.get(speaker_key, 180.0))
	await get_tree().create_timer(0.01 if _fast() else seconds, false).timeout
	if my_id == _bark_id and not line_open:          # arada başlayan bir replik varsa onun altyazısı kalır
		_sub_box.visible = false
		if _choice_box.visible:
			_place_choices()


## Ayak üstü sözün sesi çalarken bekler (en çok max_s; menüde sayılmaz). Otomatik testte beklemez.
## Menü, harita, foto kipi açıkken dönmez: duran sesin playing'i false'tur; söz bitmiş sayılıyor, ardından istenen
## sözleri de bark menü açık diye atıyordu (33o'nun sıralı sözleri).
var _acil := 0                        # satır arasını bekleyen "hemen söyle" sözü sayısı (say ona yol verir)
var _bark_sira := 0                   # istenen ayak üstü sözlerin (sokaktakiler dışında) sayacı: ardından yenisi geldi mi


## Sözün istendiği an sürüyor mu: hedef yazısı (sayıları dışında) aynı mı
func _bark_evre() -> String:
	var t := _hedef_ham
	for d in "0123456789":
		t = t.replace(d, "")
	return t


var _bark_busy := false
var _say_waiting := 0                 # ayak üstü sözün bitmesini bekleyen replik sayısı (bark ona yol verir)
var _cut_gen := 0
func _wait_bark_voice(max_s: float) -> void:
	var w := 0.0
	while not _fast() and (get_tree().paused or (_bark_busy and _voice.playing and w < max_s)):
		await get_tree().process_frame
		if not is_inside_tree():
			return
		if not get_tree().paused:
			w += get_process_delta_time()


## Konuşan sesi olaya göre keser (suya çarpınca yarıda kalan çığlık gibi); altyazı da kalkar.
func cut_voice(fade := 0.06) -> void:
	AudioAudit.cut_ok_until = Time.get_ticks_msec() + int(fade * 1000.0) + 300     # bilerek kesilen söz: denetçi saymaz
	_bark_id += 1
	_cut_gen += 1
	_bark_busy = false
	_sub_box.visible = false
	if _street_held != null:
		SideEvents.street_release(_street_held)
		_street_held = null
	mumble.stop_speaking()
	if not _voice.playing:
		return
	var db := _voice.volume_db
	var tw := _tw()
	tw.tween_property(_voice, "volume_db", db - 40.0, fade)
	await tw.finished
	_voice.stop()
	_voice.volume_db = db


## Rapor çekimleri (SHOT_PORTRAITS=1): otomatik testte de kartın canlı portresi kurulur (tests/_tmp çekim betikleri)
static var _shot_portraits := OS.has_environment("SHOT_PORTRAITS")

## Ses denetimi (VOICE_AUDIT=1): kimin hangi repliği söylediğini yazar; tools/voice_audit.py ses haritasıyla karşılaştırır.
static var _audit_on := OS.has_environment("VOICE_AUDIT")
static func _audit(speaker_key: String, text_key: String) -> void:
	if _audit_on:
		print("VOICEAUDIT|%s|%s" % [speaker_key, text_key])


func _show_line(speaker_key: String, text: String, blocking: bool) -> void:
	if text.contains("(H)"):      # replikteki fes tuşu: kolda Select, klavyede atanmış tuş
		text = text.replace("(H)", "(%s)" % (GameState.key_hint("H") if GameState.pad else GameState.key_name("fez")))
	var street: bool = _street_who != null and is_instance_valid(_street_who) and text == tr(_street_tk)
	var st_who: Node3D = _street_who if street else null
	if _street_held != null and _street_held != st_who:
		SideEvents.street_release(_street_held)          # altyazı başka bir satıra geçti: önceki konuşan susar
	_street_held = st_who
	last_line_who = st_who
	last_line_name = _street_name if street else ""
	_sub_speaker.text = tr(_street_name if street else speaker_key)
	if street:
		_street_who = null
		SideEvents.street_hold(st_who, _street_secs)
	Tema.boya(_sub_text, "ic_ses" if _inner else "yazi")
	# Kartta her zaman canlı bir kafa: konuşan sahnedeyse (ve oyuncunun kendisi değilse) onun oyundaki yüzü
	# (LivePortrait); değilse aynı görünüşle stüdyoda kurulan kopyası (PortraitStudio: oyuncunun kendisi, telsiz,
	# uzak ses). İkisinde de ağız sesle oynar. Otomatik testte portre çekilmez.
	# Sokak satırı: yalnız konuşan kişinin kendi kafası; gösterilemiyorsa portre gizli (stüdyo yüzü yok).
	var tex: Texture2D = null
	var radio := false
	if street and (not GameState.autotest or _shot_portraits):
		var cam0 := get_viewport().get_camera_3d()
		if cam0 == null or st_who.global_position.distance_to(cam0.global_position) <= 40.0:
			if _portrait_view_blocker(st_who) == "" and _live.show_for(st_who, get_viewport()):
				_studio.stop()
				tex = _live.get_texture()
		if tex == null:
			_live.stop()
			_studio.stop()
	elif not street and (not GameState.autotest or _shot_portraits):
		var who: Node3D = null
		var uzak: Node3D = null
		var mine := _is_player_voice(speaker_key)
		if not mine:
			who = _portrait_speaker(speaker_key)
			var cam := get_viewport().get_camera_3d()
			if who and cam and who.global_position.distance_to(cam.global_position) > 40.0:
				uzak = who
				who = null
		if who and _live.show_for(who, get_viewport()):
			_studio.stop()
			tex = _live.get_texture()
		else:
			_live.stop()
			radio = not mine and speaker_key in REMOTE_VOICES
			# Telsizdekinin arkasında kendi yeri (odası, garajı); sahnede ama uzaktaysa oyundaki yeri
			if _studio.show_for(speaker_key, SPEAKER_COLORS.get(speaker_key, Color("8ecbff")), speaker_key == "SPK_TOLGA" and tolga_soot,
					get_viewport() if not radio or uzak != null else null, uzak, TelsizYeri.resim(speaker_key) if radio and uzak == null else ""):
				tex = _studio.get_texture()
	_portrait.texture = tex
	_portrait.material = _radio_mat if radio else null
	_portrait.visible = tex != null
	_ad_rengi = SPEAKER_COLORS.get(speaker_key, Color.WHITE)
	_sub_speaker.queue_redraw()
	_sub_text.text = text
	_ipucu_sayfa = ""
	_sub_hint.text = _devam_yazisi() if blocking else ""
	_sub_box.visible = true
	if _choice_box.visible:
		_place_choices()
	_relayout()


## Süreli (timeout > 0) ya da süresiz seçim. Seçilen dizini, süre dolarsa -1 döner.
## soru: seçeneklerin üstünde tek satırlık soru (konuşma satırı olmayan seçimlerde neyin seçildiği anlaşılsın)
func choose(option_keys: Array, timeout := 0.0, autotest_pick := 0, soru := "") -> int:
	# Kararlar varsayılan süresiz: oyuncu seçmeden oyun ilerlemez (ayar: "Süreli kararlar"; otomatik test süreyi korur)
	if timeout > 0.0 and not GameState.settings.get("timed_choices", false) and not GameState.autotest:
		timeout = 0.0
	bosalt(_choice_box)
	if soru != "":
		var ql := Label.new()
		ql.text = tr(soru)
		ql.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ql.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ql.custom_minimum_size = Vector2(520, 0)
		ql.add_theme_font_size_override("font_size", 22)
		ql.add_theme_color_override("font_color", Color("ffd98a"))
		var qs := _choice_style(Color(0.065, 0.052, 0.042, 0.9))
		qs.content_margin_top = 8
		qs.content_margin_bottom = 8
		ql.add_theme_stylebox_override("normal", qs)
		_choice_box.add_child(ql)
	for i in option_keys.size():
		var b := Button.new()
		b.text = tr(option_keys[i])
		if timeout <= 0.0:
			b.text = b.text.trim_prefix("⏱ ")      # "Süreli kararlar" kapalı: saat yalnız o seçenek süreliymiş gibi duruyordu
		b.add_theme_font_size_override("font_size", 22)
		b.custom_minimum_size = Vector2(520, 52)
		# Uzun seçenek alt satıra iner (kutu 520 px'te ortalanır; sağdan taşıp kesiliyordu)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.focus_mode = Control.FOCUS_NONE
		# Koyu, neredeyse opak satır: parlak gökyüzü ve tentenin önünde okunmuyordu (varsayılan düğme yarı saydam)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_color_override("font_color", G.KREM)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_stylebox_override("normal", _choice_style(Color(0.065, 0.052, 0.042, 0.9), true))
		b.add_theme_stylebox_override("hover", _choice_style(Color(0.2, 0.15, 0.075, 0.95), true, G.ALTIN))
		b.add_theme_stylebox_override("pressed", _choice_style(Color(0.32, 0.24, 0.1, 0.97), true, G.ALTIN))
		b.pressed.connect(func(): _choice_made.emit(i))
		# Solda basılacak tuşun kapağı (kolda kolun düğmesi)
		var tk: String = GameState.key_hint(str(i + 1))
		b.draw.connect(func(): G.tus(b, b.get_theme_font("font"), Vector2(32, b.size.y * 0.5), tk, 0.55 if b.is_hovered() else 0.0))
		b.mouse_entered.connect(func(): Audio.sfx("ui_select", -18.0))
		_choice_box.add_child(b)
		if not GameState.autotest:      # sırayla belirir: gözü yukarıdan aşağı okutur (basış hemen geçerli)
			b.modulate.a = 0.0
			b.create_tween().tween_property(b, "modulate:a", 1.0, 0.12).set_delay(0.045 * i)
	_choice_timer = ColorRect.new()
	_choice_timer.color = Color("ff5a4a")
	_choice_timer.custom_minimum_size = Vector2(520, 6)
	_choice_box.add_child(_choice_timer)
	_choice_timer.visible = timeout > 0.0
	# Seçenekler de dönemin kâğıdında durur (ortak giydirme hazırdı, buradan çağrılmıyordu: koyu, çağdaş düğmeler kalmıştı)
	Tema.secim_giydir(_choice_box, range(option_keys.size()).map(func(i: int) -> String: return GameState.key_hint(str(i + 1))))
	_choice_box.visible = true
	_place_choices.call_deferred()
	if _fast():
		await get_tree().process_frame
		_choice_box.visible = false
		return autotest_pick
	_choice_covers(true)
	if GameState.autotest:
		# Gerçek hızlı çekim (PACE): seçenekler bir an ekranda kalır, sonra testin seçimi yapılır (süresiz seçimde
		# sonsuza dek bekliyor, süreli seçimde varyantın seçimi yerine zaman aşımı dönüyordu)
		await get_tree().create_timer(1.2, false).timeout
		_choice_box.visible = false
		_choice_covers(false)
		Audio.sfx("ui_confirm", -10.0)
		return autotest_pick
	var prev_mouse := Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var result := -1
	var left := timeout
	var picked := [-1]
	var cb := func(i: int): picked[0] = i
	_choice_made.connect(cb)
	while true:
		await get_tree().process_frame
		if get_tree().paused:
			continue        # menüde D-pad / tuşlar arkadaki seçimi yapmasın, süre de dolmasın
		for i in option_keys.size():
			if _pressed("choice_%d" % (i + 1)):
				picked[0] = i
		if picked[0] >= 0:
			result = picked[0]
			break
		if timeout > 0.0:
			var before := left
			left -= get_process_delta_time()
			if int(before) != int(left) and left > 0.0:
				Audio.sfx("timer_tick", -14.0)
			_choice_timer.custom_minimum_size.x = 520.0 * maxf(0.0, left / timeout)
			if left <= 0.0:
				break
	_choice_made.disconnect(cb)
	_choice_box.visible = false
	_choice_covers(false)
	if result >= 0:
		Audio.sfx("ui_confirm", -10.0)
	Input.mouse_mode = prev_mouse
	return result


## Oyun testi bölüm sonu anketi (GameState.change_scene bölüm bitince çağırır): oyun durur, imleç görünür, cevap döner.
func playtest_survey() -> Dictionary:
	var was_paused := get_tree().paused
	var prev_mouse := Input.mouse_mode
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var sv := PlaytestSurvey.new()
	add_child(sv)
	var ans: Dictionary = await sv.done
	get_tree().paused = was_paused
	Input.mouse_mode = prev_mouse
	return ans


func _choice_style(bg: Color, tuslu := false, kenar := Color(0.79, 0.64, 0.29, 0.6)) -> StyleBoxFlat:
	var s := G.kutu(bg, kenar, 9, 2 if kenar.a > 0.9 else 1)
	s.content_margin_left = 62 if tuslu else 14
	s.content_margin_right = 14
	s.content_margin_top = 9      # iki satıra kırılan seçenek kutunun kenarına değiyordu
	s.content_margin_bottom = 9
	return s


## Seçenekler açıkken HEDEF kutusu ve Tarih Defteri kartı saklanır (çok satırlı seçim yukarı çıkınca üst üste
## biniyordu); seçim bitince geri gelir.
var _covers_hidden: Array = []
var secimde_gosterge := false      # kararın kendisi göstergeye bağlıysa (12 merak): gösterge seçim açıkken de görünür

func _choice_covers(hide: bool) -> void:
	if hide:
		_covers_hidden.clear()
		for n in [_objective_box, _lore_panel, _held_label, _chase_box]:      # "Elde" ve gösterge ilk seçenekle çakışıyordu
			if n == _chase_box and secimde_gosterge:
				continue
			if is_instance_valid(n) and n.visible:
				n.visible = false
				_covers_hidden.append(n)
	else:
		for n in _covers_hidden:
			if is_instance_valid(n):
				n.visible = n != _objective_box or _objective.text != ""     # seçim sırasında hedef silindiyse boş kutu çıkmasın
		_covers_hidden.clear()


## Açık bir seçimi kapatır (ekran görüntüsü modu için).
func choose_cancel() -> void:
	_choice_box.visible = false


# ---------------------------------------------------------------- tuş takımı

## ekran verilirse (Callable(yazı)) rakamlar makinenin kendi ekranında belirir, kutuda yalnız tuşlar yazar: kutu, yılın yazılacağı
## ekranın tam önünde duruyordu.   await hud.keypad("1453", func(t: String) -> void: panel_screen.text = t)
func keypad(autotest_value := "1453", ekran := Callable()) -> String:
	_keypad_value = ""
	_keypad_display.text = "----"
	_keypad_baslik.visible = not ekran.is_valid()
	_keypad_display.visible = not ekran.is_valid()
	_keypad_ipucu.text = GameState.tr_pad("UI_KEYPAD_KB")
	_keypad_box.visible = true
	_keypad_yer()
	if _fast():
		await get_tree().process_frame
		_keypad_box.visible = false
		return autotest_value
	if GameState.autotest:
		# PACE: rakamlar yazılır gibi görünür, sonra testin değeri
		for i in autotest_value.length():
			await get_tree().create_timer(0.3, false).timeout
			_keypad_display.text = autotest_value.substr(0, i + 1) + "-".repeat(maxi(0, 4 - i - 1))
		await get_tree().create_timer(0.4, false).timeout
		_keypad_box.visible = false
		return autotest_value
	_keypad_active = true
	var once := ""
	while _keypad_active:
		_keypad_yer()
		if _keypad_display.text != once:
			if once != "":
				Audio.sfx("radio_beep", -16.0, 1.5)      # her rakam öter (tuşlar sessizdi)
			once = _keypad_display.text
			if ekran.is_valid():
				ekran.call(once)
		await get_tree().process_frame
	_keypad_box.visible = false
	return _keypad_value


## Ortada; yalnız tuş satırıysa ortanın altında, altyazının üstünde
func _keypad_yer() -> void:
	if not is_inside_tree():
		return
	var vs := get_viewport().get_visible_rect().size
	_keypad_box.reset_size()
	var b := _keypad_box.size
	var y := vs.y * 0.5 - 130.0 if _keypad_display.visible else vs.y * 0.5 + 110.0
	if _sub_box.visible:
		y = minf(y, _sub_box.position.y - b.y - 10.0)
	_keypad_box.position = Vector2((vs.x - b.x) * 0.5, y)


func keypad_visible(on: bool) -> void:
	_keypad_box.visible = on


func keypad_show(text: String) -> void:
	_keypad_display.text = text


var _keypad_pad := 0       # kol oyuncusunun seçtiği rakam (yukarı/aşağı ile değişir, A ile yazılır)


## Kol: yukarı/aşağı rakamı değiştirir, A rakamı yazar (dört rakam yazılmışsa onaylar), B siler.
## (Eskiden tuş takımı yalnız klavyeyle çalışıyordu: kolla oynayan Bölüm 1'de kilitleniyordu.)
func _keypad_joy(event: InputEvent) -> void:
	if event is InputEventJoypadMotion and absf(event.axis_value) > 0.6 and event.axis == JOY_AXIS_LEFT_Y:
		_keypad_pad = posmod(_keypad_pad + (-1 if event.axis_value < 0 else 1), 10)
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_DPAD_UP:
				_keypad_pad = posmod(_keypad_pad + 1, 10)
			JOY_BUTTON_DPAD_DOWN:
				_keypad_pad = posmod(_keypad_pad - 1, 10)
			JOY_BUTTON_A:
				if _keypad_value.length() == 4:
					_keypad_active = false
				else:
					_keypad_value += str(_keypad_pad)
			JOY_BUTTON_B:
				if _keypad_value.length() > 0:
					_keypad_value = _keypad_value.left(_keypad_value.length() - 1)
			_:
				return
	else:
		return
	var rest := 4 - _keypad_value.length()
	_keypad_display.text = _keypad_value + ("[%d]" % _keypad_pad + "-".repeat(rest - 1) if rest > 0 else "")
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if _typing and not get_tree().paused and event.is_pressed() and not event.is_echo() \
			and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		if event.is_action_pressed("pause"):
			return       # duraklatma menüsü açılabilsin (kolda Start; menü açıkken tıklama ve A menünündür)
		_type_hits += 1
		get_viewport().set_input_as_handled()
		return
	if _keypad_active and event.is_action_pressed("pause"):
		_keypad_value = ""      # Esc / Start: vazgeç (bölüm "" değerini geri çekilme sayar)
		_keypad_active = false
		get_viewport().set_input_as_handled()
		return
	if _keypad_active and (event is InputEventJoypadButton or event is InputEventJoypadMotion):
		_keypad_joy(event)
		return
	if not _keypad_active or not (event is InputEventKey) or not event.pressed:
		return
	var k: int = event.physical_keycode
	if k >= KEY_0 and k <= KEY_9 and _keypad_value.length() < 4:
		_keypad_value += str(k - KEY_0)
	elif k >= KEY_KP_0 and k <= KEY_KP_9 and _keypad_value.length() < 4:
		_keypad_value += str(k - KEY_KP_0)
	elif k == KEY_BACKSPACE and _keypad_value.length() > 0:
		_keypad_value = _keypad_value.left(_keypad_value.length() - 1)
	elif (k == KEY_ENTER or k == KEY_KP_ENTER) and _keypad_value.length() == 4:
		_keypad_active = false
	_keypad_display.text = _keypad_value + "-".repeat(4 - _keypad_value.length())
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- karartma ve kartlar

func fade_to(alpha: float, seconds: float, color := Color.BLACK) -> void:
	# Açık dünya (acikdunya/yol.gd): bölüm sonu kararması yok, oyuncu serbest kalacak; varışta ışınlama geri alınır
	if GameState.yol_gd().kararma(self, alpha):
		clear_transient()
		return
	if alpha <= 0.05:
		var ysc := get_parent()
		GameState.yol_gd().geri_koy(ysc.get("player") as Player if ysc else null)
	elif alpha >= 0.5:
		var bas := _saat
		await _son_soz_payi()
		if not is_inside_tree():
			return
		if seconds >= 0.6:      # pay kararmanın kendi süresinden düşülür: beklemeden çağıran bölümde bitiş anı kaymaz
			seconds = maxf(seconds - (_saat - bas), 0.3)
	_fade.color = Color(color.r, color.g, color.b, _fade.color.a)
	if alpha >= 0.95:
		clear_transient()
		last_blackout_ms = Time.get_ticks_msec()
	if _fast():
		_fade.color.a = alpha
		return
	var tw := _tw()
	tw.tween_property(_fade, "color:a", alpha, seconds)
	await tw.finished


func is_faded() -> bool:
	return _fade.color.a > 0.4 or (_card != null and _card_live())


func set_fade(alpha: float, color := Color.BLACK) -> void:
	_fade.color = Color(color.r, color.g, color.b, alpha)
	if alpha >= 0.95:
		last_blackout_ms = Time.get_ticks_msec()


## Siyah ekranda ortalanmış satırlar. lines: [[metin, boyut, renk], ...]
func card(lines: Array, hold: float) -> void:
	# Açık dünya: oyuncu göreve yürüyorsa ilk kart kapıdır; varınca başlık canlı görüntünün üstünde yazar
	if await GameState.yol_gd().kart_kapisi(self, lines):
		return
	await _son_soz_payi()
	if not is_inside_tree():
		return
	clear_card()
	clear_transient()
	# Bölüm başlığı (44 pt ilk satır): kapak resmi arkada, yazı alt üçte birde. Nihat sayfadan sayfaya çektiyse önce
	# kısa girdap (GameState.pending_jump, v0.99.6)
	var is_title: bool = lines.size() > 0 and int(lines[0][1]) == 44
	if is_title and not GameState.pending_jump.is_empty():
		var j: Dictionary = GameState.pending_jump
		GameState.pending_jump = {}
		await play_jump(j)
	if is_title:
		_show_cover()
	var sigan := get_viewport().get_visible_rect().size.x - 100.0
	# Beyaz perdede açık renkli yazı mürekkebe döner ("DOSYA AÇIK KALDI", "Öğle" bembeyaz ekranda okunmuyordu)
	var beyaz := _fade.color.a > 0.6 and _fade.color.get_luminance() > 0.6 and not _cover.visible
	for spec in lines:
		var renk: Color = spec[2] if spec.size() > 2 else Color.WHITE
		if beyaz and renk.get_luminance() > 0.45:
			renk = Color(0.165, 0.165, 0.19, renk.a)
		var l := _label(BolumSirasi.fill_number(String(spec[0])), spec[1], renk)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if int(spec[1]) >= 34 and _title_font != null:
			l.add_theme_font_override("font", _title_font)
		l.modulate.a = 0.0
		_card.add_child(l)
		# Ekrandan uzun satır iki yandan kesiliyordu (finallerin cümleleri): yalnız o, dengeli satırlara bölünür
		var en := l.get_minimum_size().x
		if en > sigan:
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.custom_minimum_size.x = minf(sigan, en / ceilf(en / sigan) * 1.15)
			l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		if not _fast():
			_tw().tween_property(l, "modulate:a", 1.0, 0.6)
	# Osmanlı tarafı: başlığın altında önceki bölümün kısa özeti (hikâye kopmasın)
	var prev := BolumSirasi.recap(get_tree().current_scene.scene_file_path if get_tree().current_scene else "", "PREV") if is_title else ""
	if prev != "":
		var rl := _label(tr("UI_RECAP_PREV_HEAD") + " " + prev, 19, Color(1, 1, 1, 0.75))
		rl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rl.custom_minimum_size.x = 900.0
		rl.modulate.a = 0.0
		_card.add_child(rl)
		if not _fast():
			_tw().tween_property(rl, "modulate:a", 1.0, 0.6).set_delay(0.8)
		hold += 2.5
	if not _fast():
		var gec: Label = null
		if hold >= 2.4 and not GameState.autotest and GameState.shots_dir == "":
			gec = _label(GameState.tr_pad("UI_CONTINUE"), 15, Color(1, 1, 1, 0.5))
			gec.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			gec.modulate.a = 0.0
			if beyaz or (lines.size() > 0 and lines[0].size() > 2 and (lines[0][2] as Color).get_luminance() < 0.4):
				gec.add_theme_color_override("font_color", Color(0.15, 0.15, 0.2, 0.55))      # beyaz perdede koyu yazı
			_card.add_child(gec)
		await _okuma_payi(hold, 1.2 if is_title else 0.6, gec)


## Ekrandaki kartın süresi: okuyan sonuna kadar bekler, okuyup bitiren ilerleme tuşuyla geçer (bölüm başlığı özetle 5 sn'yi
## buluyor, hiçbir tuş geçmiyordu). en_az: yanlışlıkla atlanmasın, arkada kurulan sahneye de pay kalsın.
func _okuma_payi(sure: float, en_az: float, ipucu: Label = null) -> void:
	var t := 0.0
	kart_bekliyor = true
	while t < sure:
		await get_tree().process_frame
		if get_tree().paused:
			continue
		t += get_process_delta_time()
		if t < en_az:
			continue
		if ipucu != null and is_instance_valid(ipucu):
			ipucu.modulate.a = minf(1.0, (t - en_az) * 2.0)
		if not GameState.autotest and _pressed("advance"):
			break
	kart_bekliyor = false


## Islak ekran (v0.99.8; havuzdan çıkınca, sırılsıklam asansörden inince): hafif mavi buğu ve ekran kenarlarından
## aşağı kayan su damlaları; secs sonra kaybolur. Otomatik testte ve çekimde gösterilmez.
func wet(secs := 3.0) -> void:
	# Ara bölümün canlı çekiminde (shots17) görünür: ıslaklık da denetlenir
	if (_fast() or GameState.shots_dir != "") and not GameState.flags.has("shots17"):
		return
	var layer := Control.new()
	layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	var fog := ColorRect.new()
	fog.set_anchors_preset(Control.PRESET_FULL_RECT)
	fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fog.color = Color(0.72, 0.86, 1.0, 0.1)
	layer.add_child(fog)
	var vp := get_viewport().get_visible_rect().size
	# 0.99.139: damla çerçevesiz, ortası saydam, kenarı hafif koyu, üst yanında küçük parıltı (camdaki su damlası).
	# Kalın beyaz çerçeveli yuvarlak panel çizgi film balonu gibi duruyordu (17e karesi). Boyut ekran yüksekliğine göre.
	var dt := _damla_doku()
	var olc := vp.y / 900.0
	for i in 16:
		var d := TextureRect.new()
		d.mouse_filter = Control.MOUSE_FILTER_IGNORE
		d.texture = dt
		d.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		d.stretch_mode = TextureRect.STRETCH_SCALE
		var r := randf_range(9.0, 22.0) * olc
		d.size = Vector2(r, r * 1.3)
		d.material = _damla_mat()
		# Damlalar ekranın kenarlarında: konuşanın yüzünü kapatmasın
		var edge := randf_range(0.0, 0.22) if i % 2 == 0 else randf_range(0.78, 1.0)
		d.position = Vector2(vp.x * edge, randf_range(-40.0, vp.y * 0.55))
		layer.add_child(d)
		var tw := d.create_tween()
		tw.tween_interval(randf_range(0.0, secs * 0.3))
		tw.tween_property(d, "position:y", d.position.y + randf_range(140.0, 420.0), secs * randf_range(0.5, 0.9)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var fade := layer.create_tween()
	fade.tween_interval(secs * 0.65)
	fade.tween_property(layer, "modulate:a", 0.0, secs * 0.35)
	fade.tween_callback(layer.queue_free)


static var _damla_tex: Texture2D
static var _damla_m: ShaderMaterial


## 0.99.140: camdaki damla arkadaki görüntüyü kırar (küçük ters mercek: ekran dokusu damlanın ortasına göre ters ve
## büyütülmüş örneklenir), kenarı hafif koyu, altında toplanan ışık, sol üstte parıltı. Önceki yarı saydam halka dokusu
## ekranın önünde uçuşan sabun köpüğü gibi duruyordu (17e havuz ve Büro kareleri).
static func _damla_mat() -> ShaderMaterial:
	if _damla_m:
		return _damla_m
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D ekran : hint_screen_texture, filter_linear_mipmap;
varying vec4 renk;
void vertex() { renk = COLOR; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = length(p);
	if (d > 1.0) { discard; }
	float maske = 1.0 - smoothstep(0.82, 1.0, d);
	vec2 px = SCREEN_PIXEL_SIZE * 28.0;
	vec3 c = texture(ekran, SCREEN_UV - p * px * (1.0 - 0.6 * d * d)).rgb;
	c *= 1.0 - 0.28 * smoothstep(0.55, 1.0, d);
	c += vec3(0.18) * (1.0 - smoothstep(0.0, 0.4, length(p - vec2(0.0, 0.55))));
	c = mix(c, vec3(1.0), 0.85 * (1.0 - smoothstep(0.0, 0.13, length(p - vec2(-0.3, -0.36)))));
	COLOR = vec4(c, maske * renk.a);
}
"""
	_damla_m = ShaderMaterial.new()
	_damla_m.shader = sh
	return _damla_m


## Su damlası dokusu (bir kez üretilir): kenarı koyu-saydam halka, ortası çok saydam, sol üstte parıltı.
static func _damla_doku() -> Texture2D:
	if _damla_tex:
		return _damla_tex
	var n := 48
	var im := Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var c := Vector2(n, n) * 0.5
	for y in n:
		for x in n:
			var p := (Vector2(x, y) + Vector2(0.5, 0.5) - c) / (n * 0.5)
			var d := p.length()
			if d > 1.0:
				im.set_pixel(x, y, Color(0, 0, 0, 0))
				continue
			# Gövde: ortası neredeyse saydam açık mavi, kenara doğru koyulaşan kırılma halkası, en dışta yumuşak geçiş
			var kenar := smoothstep(0.55, 0.95, d) * (1.0 - smoothstep(0.95, 1.0, d))
			var col := Color(0.55, 0.62, 0.68, 0.06 + 0.32 * kenar)
			# Alt yanda ışığın kırılıp toplandığı açık hilal
			var alt := (1.0 - smoothstep(0.0, 0.35, (p - Vector2(0.0, 0.55)).length())) * 0.5
			col = col.lerp(Color(0.95, 0.98, 1.0, 0.45), alt)
			# Sol üstte küçük parıltı
			var par := 1.0 - smoothstep(0.0, 0.16, (p - Vector2(-0.32, -0.38)).length())
			col = col.lerp(Color(1, 1, 1, 0.85), par)
			im.set_pixel(x, y, col)
	_damla_tex = ImageTexture.create_from_image(im)
	return _damla_tex


## Işınlanma girdabı (v0.99.6): j = {"from", "to", "caption", "glitch"}; beyaz parlamadan sonra siyaha döner.
## Otomatik testte ve çekimde oynamaz.
func play_jump(j: Dictionary) -> void:
	if _fast() or GameState.shots_dir != "":
		return
	var v := TimeVortex.new()
	add_child(v)
	await v.play_text(String(j.get("from", "")), String(j.get("to", "")), float(j.get("secs", 1.9)), bool(j.get("glitch", false)),
		String(j.get("caption", "")))
	set_fade(1.0, Color.WHITE)
	v.queue_free()
	var tw := _tw()
	tw.tween_property(_fade, "color", Color(0, 0, 0, 1), 0.35)
	await tw.finished


## Daktilo: yazı ekranın altında harf harf belirir (Perde I kapanışı, Nihat'ın raporu).
func typewriter(text: String, per_char := 0.08) -> void:
	var l := _label("", 34, Color("f2e6c9"))
	_outline(l, 8)                     # açık zeminde (gökyüzü, taş) okunmuyordu
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var vs := get_viewport().get_visible_rect().size
	# Uzun rapor metni (Bölüm 14 öneri raporu) tek satırda ekrandan taşıyordu: ekranın %80'inde sarılır
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector2(vs.x * 0.1, vs.y * 0.24)
	var cross_was := _crosshair != null and _crosshair.visible
	if _crosshair:
		_crosshair.visible = false     # nişangâh noktası yazının ("1453") üstüne düşüyordu
	l.size = Vector2(vs.x * 0.8, 60)
	add_child(l)
	if _fast():
		l.text = text
		await get_tree().process_frame
		l.queue_free()
		if _crosshair and cross_was:
			_crosshair.visible = true
		return
	kart_bekliyor = true
	var n := 0
	var bek := 0.0
	while n < text.length():
		if not get_tree().paused:
			bek -= get_process_delta_time()
			if n > 3 and not GameState.autotest and _pressed("advance"):
				n = text.length()      # ilerleme tuşu yazıyı tamamlar
				l.text = text
				break
			while bek <= 0.0 and n < text.length():
				n += 1
				bek += maxf(per_char, 0.001)
				if text[n - 1] != " ":
					Audio.sfx("typewriter", -8.0, randf_range(0.92, 1.08))
			l.text = text.substr(0, n)
		await get_tree().process_frame
	Audio.sfx("typewriter_bell", -8.0)
	await _okuma_payi(1.6, 0.3)
	var tw := _tw()
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	await tw.finished
	l.queue_free()
	if _crosshair and cross_was:
		_crosshair.visible = true


## Daktiloyu oyuncu yazar (v0.99.95; 14'te Nihat'ın raporu kendiliğinden diziliyordu): her tuş vuruşu 3-5 harf, satır
## bitince zil. Dört saniye dokunulmazsa kendisi yavaşça yazmaya devam eder (takılıp kalınmaz). Otomatik testte anında.
var _typing := false
var _type_hits := 0

func typewriter_keys(text: String) -> void:
	if _fast():
		await typewriter(text, 0.0)
		return
	var l := _label("", 34, Color("f2e6c9"))
	_outline(l, 8)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var vs := get_viewport().get_visible_rect().size
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.position = Vector2(vs.x * 0.1, vs.y * 0.24)
	l.size = Vector2(vs.x * 0.8, 60)
	add_child(l)
	var hint := _label(tr("UI_TYPE_HINT"), 20, Color(1, 1, 1, 0.7))
	_outline(hint, 6)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.position = Vector2(vs.x * 0.1, vs.y * 0.82)
	hint.size = Vector2(vs.x * 0.8, 30)
	add_child(hint)
	var cross_was := _crosshair != null and _crosshair.visible
	if _crosshair:
		_crosshair.visible = false
	_type_hits = 0
	_typing = true
	var i := 0
	var idle := 0.0
	var auto_t := 0.0
	while i < text.length():
		await get_tree().process_frame
		if get_tree().paused:
			continue
		var dt := get_process_delta_time()
		var add := 0
		if _type_hits > 0:
			add = _type_hits * randi_range(3, 5)
			_type_hits = 0
			idle = 0.0
		else:
			idle += dt
			if idle > 4.0:
				auto_t += dt
				if auto_t >= 0.07:
					auto_t = 0.0
					add = 1
		if add > 0:
			var was := i
			i = mini(text.length(), i + add)
			l.text = text.substr(0, i)
			if text.substr(was, i - was).strip_edges() != "":
				Audio.sfx("typewriter", -8.0, randf_range(0.92, 1.08))
			if hint.modulate.a > 0.0 and idle == 0.0:
				hint.modulate.a = maxf(0.0, hint.modulate.a - 0.25)
	_typing = false
	hint.queue_free()
	Audio.sfx("typewriter_bell", -8.0)
	await _okuma_payi(1.6, 0.9)
	var tw := _tw()
	tw.tween_property(l, "modulate:a", 0.0, 0.6)
	await tw.finished
	l.queue_free()
	if _crosshair and cross_was:
		_crosshair.visible = true


func add_card_line(text: String, font_size: int, color := Color.WHITE) -> Label:
	var l := _label(BolumSirasi.fill_number(text), font_size, color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_card.add_child(l)
	return l


func clear_card() -> void:
	bosalt(_card)
	_card.alignment = BoxContainer.ALIGNMENT_CENTER
	_card.offset_bottom = 0.0
	_cover.visible = false


func _show_cover() -> void:
	var key := cover_override
	if key == "":
		var scene := get_tree().current_scene
		if scene != null:
			key = kapak_adi(scene.scene_file_path, scene)
	var path := ART + "covers/" + key + ".jpg"
	if key == "" or not ResourceLoader.exists(path):
		return
	_cover.texture = load(path)
	_cover.visible = true
	_card.alignment = BoxContainer.ALIGNMENT_END
	_card.offset_bottom = -70.0
	if not _fast():
		_cover.modulate.a = 0.0
		_tw().tween_property(_cover, "modulate:a", 1.0, 0.6)


## Başlık yazı tipi (Alfa Slab One). Dosya yoksa varsayılan kalır.
func _apply_fonts() -> void:
	# Arayüz yazı tipi project.godot'ta (gui/theme/custom_font); burada yalnız başlık yazı tipi
	if ResourceLoader.exists(FONT_TITLE):
		_title_font = load(FONT_TITLE)


## Açılış uyarısı, başlık ve ana menü. Oyuncununki ui/ana_menu.gd (oyun açılırken bölüm kurulmadan da o çalışır); burada yalnız
## Bölüm 1'in doğrudan açıldığı yol ve otomatik testin kısa başlığı durur. 0: yeni oyun; -1: sahne değişiyor.
## Başlık akışı sürerken pencere odağı kaybedince duraklatma menüsü açılmaz.
var _in_title := false


func title_screen() -> int:
	_in_title = true
	GameState.deneme_kosusu = false      # başlığa dönüldü: Yaratıcı Menüsü'nün denemesi bitti
	GameState.review_goal = {}           # Vaka Dosyası'nın hedefi o oyunundu: yeni oyunda, denemede çıkmasın
	var r := await _title_flow()
	_in_title = false
	return r


func _title_flow() -> int:
	set_fade(1.0)
	if not GameState.autotest and get_parent():
		var am: Node = load("res://scripts/ui/ana_menu.gd").new()
		get_parent().add_child(am)
		set_fade(0.0)             # menünün kendi karartması var; bizimki arkasındaki resmi (katman 5) kapatırdı
		var r: int = await am.ac()
		set_fade(1.0)
		am.queue_free()
		return r
	await card([[tr("UI_DISCLAIMER_1"), 40]], 2.2)
	var l2 := add_card_line(tr("UI_DISCLAIMER_2"), 22, Color(1, 1, 1, 0.7))
	if not _fast():
		await get_tree().create_timer(2.0, false).timeout
	l2.queue_free()
	clear_card()
	# Testte tuşa basan yok: hızlı testte hemen, PACE/ses denetiminde de (eskiden burada sonsuza dek bekliyordu)
	if not _fast():
		await get_tree().create_timer(1.4, false).timeout
	return 0


## Yeni oyunun başında: kaç karar, kaç son; birkaç örnek. Tuşa basınca ya da 14 sn sonra geçer.
## Farklı bölüm sonucu: bölüm betiklerinin akış kartlarında "outcome": true olan birbirinden farklı kimlik sayısı
## (25 Aralık 2026: 169). Say: grep -ho '"id": "[^"]*"[^}]*"outcome": true' scripts/chapter*.gd | sort -u
const SONUC_N := 169
const INTRO_EXAMPLES := ["UI_INTRO_EX_1", "UI_INTRO_EX_2", "UI_INTRO_EX_3", "UI_INTRO_EX_4", "UI_INTRO_EX_5"]


## Bir oyunda oynanan bölüm sayısı: son ana hikâye bölümünün ekran numarası (Perde I–III'ün 12 bölümü + kuşatmanın
## o taraftaki sayfaları + kuşatmadan sonraki 13–15). Taraflar farklı uzunlukta olduğundan uzun olan taraf sayılır.
## Gizli Bölüm 16 (G), Büro önsözü ve soğuk açılış sayılmaz.
static func _chapters_in_run() -> int:
	var last: int = BolumSirasi.AFTER[BolumSirasi.AFTER.size() - 1]
	return maxi(BolumSirasi.number_of(last, "B"), BolumSirasi.number_of(last, "O"))


func intro_notice() -> void:
	if _fast():
		return
	set_fade(1.0)
	clear_card()
	var head := add_card_line(tr("UI_INTRO_HEAD"), 34, Color("ffd24a"))
	if _title_font:
		head.add_theme_font_override("font", _title_font)
	add_card_line(tr("UI_INTRO_COUNTS") % [_chapters_in_run(), 80, SONUC_N, Achievements.FINALS_TOTAL], 22, Color("f2e6c9"))
	add_card_line("", 8)
	for k in INTRO_EXAMPLES:
		add_card_line("· " + tr(k), 18, Color(1, 1, 1, 0.85))
	add_card_line("", 8)
	add_card_line(GameState.pad_text(tr("UI_INTRO_FLOW")), 16, C_ACCENT)      # kolda "Start → Bölümler"
	add_card_line(tr("UI_PRESS_ANY"), 16, Color(1, 1, 1, 0.55))
	for c in _card.get_children():
		(c as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		(c as Label).custom_minimum_size = Vector2(900, 0)
	await get_tree().create_timer(0.8, false).timeout
	var t := 0.0
	while t < 14.0:
		await get_tree().process_frame
		t += get_process_delta_time()
		if Input.is_action_just_pressed("advance") or Input.is_action_just_pressed("continue"):
			break
	clear_card()


## Gizli Yaratıcı Menüsü: bölüm seç. 0 = geri.
func creator_menu() -> int:
	var latest := GameState.LATEST_CHAPTER
	await card([[tr("UI_DEV_TITLE"), 40, Color("ffd60a")], [tr("UI_DEV_SUB"), 18, Color(1, 1, 1, 0.7)]], 0.0)
	for n in range(1, latest + 1):
		var line := "[%d]  %s" % [n, tr("UI_CH%d_TITLE" % n)]
		if n == latest:
			line += "  " + tr("UI_DEV_NEW")
		add_card_line(line, 24, Color("f2e6c9") if n == latest else Color(1, 1, 1, 0.85))
	add_card_line(tr("UI_DEV_SIEGE"), 22, Color("ffd60a"))
	add_card_line(tr("UI_DEV_HINT"), 18, C_ACCENT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await get_tree().process_frame
	var pick := -1
	while pick < 0:
		await get_tree().process_frame
		for n in range(1, latest + 1):
			if Input.is_action_just_pressed("choice_%d" % n):
				pick = n
		if Input.is_action_just_pressed("continue"):
			pick = latest
		elif Input.is_action_just_pressed("pause"):
			pick = 0
		elif _key_edge(KEY_K):
			clear_card()
			pick = await _siege_menu()
			if pick == 0:
				return await creator_menu()
	clear_card()
	return pick


var _keys_down: Dictionary = {}


## Tuşa yeni basıldı mı (Yaratıcı Menüsü'nün harf ve 0 tuşları; eylem tanımı olmayanlar için).
func _key_edge(k: Key) -> bool:
	var down := Input.is_physical_key_pressed(k)
	var was: bool = _keys_down.get(k, false)
	_keys_down[k] = down
	return down and not was


## Kuşatma sayfası: taraf (B/O), sonra bölüm. Dönen değer: 100 + bölüm (Bizans), 200 + bölüm (Osmanlı);
## 117/217 yerine 99: Büro önsözü (taraf orada seçilir). 0: geri.
func _siege_menu() -> int:
	await card([[tr("UI_DEV_SIEGE_TITLE"), 36, Color("ffd60a")], [tr("UI_DEV_SIEGE_SIDE"), 20, Color(1, 1, 1, 0.85)]], 0.0)
	var side := ""
	while side == "":
		await get_tree().process_frame
		if _key_edge(KEY_B):
			side = "B"
		elif _key_edge(KEY_O):
			side = "O"
		elif _key_edge(KEY_P):
			clear_card()
			return 99
		elif Input.is_action_just_pressed("pause"):
			clear_card()
			return 0
	clear_card()
	# Liste 10'dan uzunsa sayfalar: 1–9, 0 bu sayfanın bölümleri; ← → sayfa değiştirir
	var list := BolumSirasi.chapters(side)
	var page := 0
	while true:
		clear_card()
		await card([[tr("UI_DEV_SIEGE_TITLE") + "  ·  " + tr("UI_C17_SIDE_" + side) + ("  (%d/%d)" % [page + 1, ceili(list.size() / 10.0)] if list.size() > 10 else ""), 30, Color("ffd60a")]], 0.0)
		var shown := list.slice(page * 10, page * 10 + 10)
		for i in shown.size():
			var ch: int = shown[i]
			var own := "res://scenes/chapter%d%s.tscn" % [ch, "o" if side == "O" else "b"]
			var key := "UI_CH%d%s_TITLE" % [ch, "O" if side == "O" else "B"] if ResourceLoader.exists(own) else "UI_CH%d_TITLE" % ch
			add_card_line("[%d]  %s" % [(i + 1) % 10, tr(key).replace("{N}", str(BolumSirasi.NUMBER_BASE + page * 10 + i + 1))], 20, Color("f2e6c9"))
		add_card_line(tr("UI_DEV_SIEGE_HINT"), 18, C_ACCENT)
		var turn := 0
		while turn == 0:
			await get_tree().process_frame
			for n in range(1, 11):
				var hit := Input.is_action_just_pressed("choice_%d" % n) if n < 10 else _key_edge(KEY_0)
				if hit and n <= shown.size():
					clear_card()
					return (200 if side == "O" else 100) + int(shown[n - 1])
			if _key_edge(KEY_RIGHT) and (page + 1) * 10 < list.size():
				turn = 1
			elif _key_edge(KEY_LEFT) and page > 0:
				turn = -1
			if Input.is_action_just_pressed("pause"):
				clear_card()
				return 0
		page += turn
	return 0


## Klasik film geçişi: gazete dönerek ekrana gelir, bir süre durur, kaybolur.
func spin_newspaper(tex: Texture2D, hold: float) -> void:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var vs := get_viewport().get_visible_rect().size
	var h := vs.y * 0.86
	r.size = Vector2(h * tex.get_width() / float(tex.get_height()), h)
	r.position = (vs - r.size) * 0.5
	r.pivot_offset = r.size * 0.5
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.scale = Vector2(0.05, 0.05)
	r.rotation = -TAU * 2.0
	add_child(r)
	var t := 0.05 if _fast() else 0.9
	var tw := _tw().set_parallel(true)
	tw.tween_property(r, "scale", Vector2.ONE, t).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(r, "rotation", -0.04, t).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	await tw.finished
	await get_tree().create_timer(0.01 if _fast() else hold, false).timeout
	var out := _tw()
	out.tween_property(r, "modulate:a", 0.0, 0.05 if _fast() else 0.4)
	await out.finished
	r.queue_free()


# ---------------------------------------------------------------- akış şeması

## Bölüm sonu akış şeması. "next", "replay" ya da "quit" döner.
func show_flowchart(chart: Flowchart, can_continue := false) -> String:
	var scene := get_tree().current_scene
	var pl = scene.get("player") if scene else null
	if pl is Player:
		(pl as Player).sheathe_blade(true)      # bölüm bitti: savaşta elde kalan kılıç kınına
	_held_audit(scene)
	var yola: bool = can_continue and GameState.yol_gd().acik_mi()
	if chart.strip == null and scene != null:
		var digits := scene.scene_file_path.get_file().get_basename().trim_prefix("chapter").to_int()
		var sp := ART + "flow/ch%d.png" % digits
		if digits > 0 and ResourceLoader.exists(sp):
			chart.strip = load(sp)
	# Açık dünya: şema ekranı kaplamaz, menüde durur; sıradaki bölümü yine bölümün kendi "next" dalı ister
	if yola and GameState.yol_gd().sema_sakla(chart):
		GameState.sema_ac(true)
		return "next"
	Audio.music("flowchart")
	Audio.ambience("none")
	add_child(chart)
	move_child(chart, get_child_count() - 1)
	if can_continue:
		preload("res://scripts/veri/onden_dosya.gd").sessizce(BolumSirasi.sonraki_sahne(scene))      # şema okunurken sıradaki bölümün dosyaları
	if _fast():
		await get_tree().process_frame
		return "quit"
	if GameState.autotest:
		# PACE çekimi: şema birkaç saniye görünür, sonra çıkılır (tuş bekleyip zaman aşımına düşüyordu)
		await get_tree().create_timer(4.0, false).timeout
		return "quit"
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if can_continue:
		GameState.sema_ac(true)      # buradan çıkan oyuncu bitirdiği bölümü kaybetmez (GameState.cikista_kaydet)
		_sema = chart
	await get_tree().create_timer(0.4, false).timeout
	var ne := await _sema_tus(chart, can_continue)
	_sema = null
	return ne


## Bölümün kendisi bu şemada bekliyor: sıradaki bölüm daha kayda girmedi
var _sema: Flowchart


## Şemada menü istendi: bölümün "next" dalı sıradaki yolu kurdu, change_scene onu kayda yazdı ama sahneyi açmadı
## (GameState._semadan_cik). Şema ekranda durur, menü şimdi açılır; bölümün işi bittiği için şemanın tuşlarına buradan bakılır.
func sema_surdur(path: String, jump: bool) -> void:
	GameState.sema_ac(true)
	var chart: Flowchart = null
	for c in get_children():
		if c is Flowchart and not c.is_queued_for_deletion():
			chart = c
	_set_paused(true)
	match await _sema_tus(chart, true):
		"next":
			GameState.change_scene(path, jump)
		"replay":
			GameState.replay_scene()


func _sema_tus(chart: Flowchart, can_continue: bool) -> String:
	while true:
		await get_tree().process_frame
		if GameState.cikista_kaydet != "":
			return "next"        # menü açılıyor ya da çıkılıyor: bölüm sıradaki yolu kurar, change_scene kaydeder
		if get_tree().paused or GameState.changing or GameState._pt_survey_busy:
			continue        # menü açıkken akış şeması tuşlara tepki vermesin (Devam et/Ayarlar sonraki bölüme atmasın)
		if can_continue and _pressed("continue"):
			chart.queue_free()
			return "next"
		if _pressed("red_button"):
			return "replay"
		if _pressed("quit"):
			if not can_continue:
				return "quit"
			GameState.cikista_kaydet = "cik"
			return "next"
	return "quit"


# ---------------------------------------------------------------- duraklatma

## Foto modu açılabilir mi: Tolga oynanıyor, menü ya da başlık açık değil.
func _photo_player() -> Player:
	var sc := get_tree().current_scene
	if sc == null or _menu != null or _in_title or _photo != null or cinematic or _choice_box.visible:
		return null
	var p = sc.get("player")
	if p is Player and (p as Player).hand_style == "tolga" and (p as Player).is_inside_tree() and not (p as Player).frozen:
		return p
	return null


var _photo: PhotoMode


func open_photo_mode() -> void:
	var p := _photo_player()
	if p == null or GameState.autotest:
		return
	_photo = PhotoMode.new(p, self)
	add_child(_photo)
	await _photo.closed
	_unpaused_frame = Engine.get_process_frames()      # kipi kapatan basış (kolda B) bölümde iş yapmasın
	_photo = null


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("photo_mode"):
		open_photo_mode()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("map") and map_ready():
		get_viewport().set_input_as_handled()
		open_world_map()
		return
	if event.is_action_pressed("pause") and not _keypad_active and not _in_title and _menu == null and _photo == null \
			and get_node_or_null("PlaytestSurvey") == null and not menu_kapali \
			and _world_map == null and not GameState.changing and is_inside_tree():
		_set_paused(true)
		get_viewport().set_input_as_handled()


var _mouse_before_pause := Input.MOUSE_MODE_CAPTURED
## Kendi Esc/Start tuşu olan kart açık (Sonsuz Kuşatma'nın sonucu): duraklatma menüsü araya girmez
var menu_kapali := false


## Pencere odağı kaybedilince (Alt+Tab, Steam katmanı) oynanıştaysa duraklatma menüsü açılır. Testlerde, ekran
## görüntüsü modunda, başlık akışında, akış şemasında ve Vaka Dosyası'nda açılmaz; Esc'nin koşulları da aranır.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		foto_bekle()
	if what != NOTIFICATION_APPLICATION_FOCUS_OUT or not is_inside_tree():
		return
	# Bildirim kökten yayılırken bu düğüm ve ataları çocuk eklemeye kapalıdır: menü burada eklenirse ağaca giremez
	# ("Parent node is busy setting up children"), oyun duraklamış, menüsüz ve çıkışsız kalır (v0.99.116'ya kadar
	# her odak kaybında böyleydi; bölüm açılışındaki kararmada "siyah ekran"). Menü yayılma bitince açılır.
	_focus_lost.call_deferred()


## Denetim sahnesi (tests/focus_check) pencereyi "odaksız" sayar: başsız çalışmada pencere hep odaklı görünür
var focus_test_unfocused := false


func _focus_lost() -> void:
	if not is_inside_tree():
		return
	# Anlık odak titremesi (bildirim balonu, sınıf yönetim yazılımı, pencere kipi değişimi) oyunu duraklatmasın:
	# kısa bir süre sonra pencere hâlâ odaksızsa duraklat. Gerçek Alt+Tab'da pencere odaksız kalır.
	await get_tree().create_timer(0.4, true, false, true).timeout
	if not is_inside_tree() or (DisplayServer.window_is_focused() and not focus_test_unfocused):
		return
	if OS.has_environment("ODAK_SAYMA"):      # hız ölçümü (arac/yuk_olc.sh): duraklayan oyunun karesi yalandan 6 ms çıkıyordu
		return
	print("ODAK: pencere odağı kaybedildi, oyun duraklatıldı (menü açık)")
	if GameState.autotest or GameState.shots_dir != "" or GameState.dialog_shots_dir != "" or GameState.changing:
		return
	if get_tree().paused or menu_kapali or _in_title or _keypad_active or _menu != null or _photo != null \
			or _world_map != null or get_node_or_null("PlaytestSurvey") != null:
		return
	for c in get_children():
		if (c is Flowchart or c is FinalReview) and not c.is_queued_for_deletion():
			return
	_set_paused(true)


## Menü kapanınca odak onu açmadan önceki düğmeye döner: Vaka Dosyası'nda kolla "Devam" denince seçim kayboluyordu
func _odak_ver(c: Variant) -> void:      # Variant: düğme menü açıkken silinmiş olabilir
	if is_instance_valid(c) and (c as Control).is_visible_in_tree() and not (c as Control).is_queued_for_deletion():
		(c as Control).grab_focus()


func _set_paused(on: bool) -> void:
	if on and _sema != null:
		_sema.dondur()
		GameState.cikista_kaydet = "dur"      # önce sıradaki bölüm kayda girer, sonra menü açılır (sema_surdur)
		return
	get_tree().paused = on
	if on:
		GameState.playtest_event("pauses")
		Audio.hold(true)
		var odak := get_viewport().gui_get_focus_owner()
		_mouse_before_pause = Input.mouse_mode
		# Ağır çekimde açılan menü olağan hızda çalışır, kapanınca ağır çekim kaldığı yerden sürer (hız 1'e dönüyordu)
		var hiz := Engine.time_scale
		Engine.time_scale = 1.0
		Tema.ses("ac")
		var m := GameMenu.new("pause")
		m.title_font = _title_font
		_menu = m
		add_child(m)
		if not m.is_inside_tree():
			# Menü eklenemediyse (ağaç meşgul) oyun menüsüz duraklı kalmasın
			_menu = null
			m.free()
			get_tree().paused = false
			Engine.time_scale = hiz
			Audio.hold(false)
			return
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var res: Array = await m.picked
		_menu = null
		m.queue_free()
		_odak_ver(odak)
		Tema.ses("kapa")
		get_tree().paused = false
		_unpaused_frame = Engine.get_process_frames()
		Audio.hold(false)
		var action: String = res[0]
		if action in ["resume", "photo", "bug", "yol_bas", "yol_gec"]:
			Engine.time_scale = hiz
		var arg: int = res[1]
		match action:
			"resume":
				Input.mouse_mode = _mouse_before_pause
			"photo":
				Input.mouse_mode = _mouse_before_pause
				open_photo_mode()
			"bug":
				Input.mouse_mode = _mouse_before_pause
				GameState.bug_report()
			"yol_bas":
				Input.mouse_mode = _mouse_before_pause
				GameState.yol_gd().basa_don()
			"yol_gec":
				Input.mouse_mode = _mouse_before_pause
				GameState.yol_gd().gec()
			"chapter":
				GameState.rewind_to(arg)
			"restart":
				GameState.restart_chapter()
			"load":
				GameState.load_run(GameState.read_slot(arg))
			"main_menu" when GameState.sema_bekliyor:
				GameState.cikista_kaydet = "menu"      # bölüm bitti: show_flowchart sıradaki bölümü kaydettirip menüye döner
			"main_menu":
				# Önce kararır ve yazı çıkar (ağır bölümün kapanması bir iki saniye sürer: oyun dondu/çöktü sanılmasın),
				# sonra sahne değişir
				set_fade(1.0)
				clear_card()
				add_card_line(tr("UI_MENU_RETURNING"), 26, Color(1, 1, 1, 0.75))
				await get_tree().process_frame
				await get_tree().process_frame
				GameState.skip_title = false
				GameState.change_scene("res://scenes/chapter1.tscn")
			"quit" when GameState.sema_bekliyor:
				GameState.cikista_kaydet = "cik"
			"quit":
				if not await GameState.quit_game():
					_odak_ver(odak)         # soru kartı odağı almıştı
					Engine.time_scale = hiz
					_set_paused(true)       # Geri: duraklatma menüsü yeniden açılır


## Ekranda gerçekten bir kart var mı (clear_card'dan sonra silinmeyi bekleyen çocuklar sayılmaz).
func _card_live() -> bool:
	for c in _card.get_children():
		if not c.is_queued_for_deletion():
			return true
	return false


## Denetim turu (--dialogshots + --snapevery): repliklerden bağımsız, her N saniyede bir oynanış karesi
## (t0001.jpg ...). Ekran tamamen kararmışsa atlanır. Gerçek zamanla sayar (ağır çekim süreyi uzatmasın).
var _snap_n := 0


func _start_snaps() -> void:
	if GameState.snap_every <= 0.0 or GameState.dialog_shots_dir == "":
		return
	var tm := Timer.new()
	tm.wait_time = GameState.snap_every
	tm.ignore_time_scale = true
	tm.autostart = true
	add_child(tm)
	tm.timeout.connect(_snap_shot)


func _snap_shot() -> void:
	if _fade.color.a > 0.9:
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	_snap_n += 1
	if not _tamboy():
		img.resize(640, int(640.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	DirAccess.make_dir_recursive_absolute(GameState.dialog_shots_dir)
	img.save_jpg(GameState.dialog_shots_dir.path_join("t%04d.jpg" % _snap_n), 0.85 if _tamboy() else 0.75)
