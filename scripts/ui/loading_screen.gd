class_name LoadingScreen
extends CanvasLayer
## Bölüm geçişlerinde yükleme ekranı (GameState._change_with_loader kurar ve kaldırır).
##   Arka plan: gidilen bölümün kapağı (assets/art/covers), karartılmış ve yavaşça yakınlaşan; kapağı olmayan sahnede
##   koyu degrade. Ortada bölüm adı ve tarihi; altta dönen saat çarkı, gerçek yükleme ilerlemesine bağlı çubuk ve her
##   açılışta değişen bir "tarihten" bilgisi ya da oyun ipucu (UI_LOADTIP_*).
## Eskiden düz siyah ekranda "Yükleniyor." yazıyordu (v0.99.13); oyun takıldı sanılıyordu.

const BolumSirasi := preload("res://scripts/bolum_sirasi.gd")
const BolumBilgisi := preload("res://scripts/veri/bolum_bilgisi.gd")
const FONT_TITLE := "res://assets/fonts/title.ttf"
const TIPS := 14
const GOLD := Color("d9b45a")

var _cover: TextureRect
var _kapak_yol := ""             # iş parçacığında açılan kapak
var _rs_bar: RID
var _rs_spin: RID
var _bar_bg: ColorRect
var _label: Label
var _spinner: Control
var _t := 0.0
var _progress := 0.0
var _shown := 0.0
var _kok: Control
var _gec := 0                    # ms; 0: perde baştan görünür (gecik)
var _acildi := 0
const YuklemeOyunu := preload("res://scripts/ui/yukleme_oyunu.gd")      # beklerken "Gerçek mi, uydurma mı?"
var _oyun: YuklemeOyunu


func _init(path: String) -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	_kok = root
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	var bg := ColorRect.new()
	bg.color = Color(0.03, 0.025, 0.02)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	# Kapak: tam ekranı doldurur (kırparak), karartılır; _process'te yavaşça yakınlaşır
	var yol := BolumBilgisi.yol_sahnesi(path, GameState.chapter_outcomes)      # surların içi yolunda "Ordugâh" adı ve kapağı çıkıyordu
	var key := BolumBilgisi.kapak(yol)
	var cp := "res://assets/art/covers/%s.jpg" % key
	if key != "" and ResourceLoader.exists(cp):
		_cover = TextureRect.new()
		# Kapak iş parçacığında açılır (düğmeye basılan kare takılmasın); gelince yumuşakça belirir (_kapak_bak)
		if ResourceLoader.has_cached(cp) or ResourceLoader.load_threaded_request(cp) != OK:
			_cover.texture = load(cp)
		else:
			_kapak_yol = cp
		_cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_cover.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
		_cover.modulate = Color(0.55, 0.52, 0.48, 0.0)
		root.add_child(_cover)
	# Alttan yukarı koyulaşan perde: yazılar her kapakta okunsun
	var shade := TextureRect.new()
	var g := Gradient.new()
	g.set_color(0, Color(0, 0, 0, 0.15))
	g.set_color(1, Color(0, 0, 0, 0.9))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	shade.texture = gt
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(shade)

	var box := VBoxContainer.new()
	box.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_top = -250.0
	box.offset_bottom = -40.0
	box.offset_left = 80.0
	box.offset_right = -80.0
	box.add_theme_constant_override("separation", 10)
	root.add_child(box)
	var title := _title(yol, path)
	if title != "":
		var tl := Label.new()
		tl.text = title
		if ResourceLoader.exists(FONT_TITLE):
			tl.add_theme_font_override("font", load(FONT_TITLE))
		tl.add_theme_font_size_override("font_size", 34)
		tl.add_theme_color_override("font_color", Color("f2e6c9"))
		tl.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		tl.add_theme_constant_override("shadow_offset_y", 2)
		box.add_child(tl)
		var sub := _sub(yol)
		if sub != "":
			var sl := Label.new()
			sl.text = sub
			sl.add_theme_font_size_override("font_size", 18)
			sl.add_theme_color_override("font_color", GOLD)
			box.add_child(sl)
	# İpucu / tarihten bilgi
	var tip := Label.new()
	tip.text = TranslationServer.translate("UI_LOADTIP_%d" % (1 + randi() % TIPS))
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.custom_minimum_size = Vector2(0, 52)
	tip.add_theme_font_size_override("font_size", 17)
	tip.add_theme_color_override("font_color", Color(1, 1, 1, 0.72))
	box.add_child(tip)
	# Çark + "Yükleniyor..." + ilerleme çubuğu
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	box.add_child(row)
	_spinner = Control.new()
	_spinner.custom_minimum_size = Vector2(30, 30)
	row.add_child(_spinner)
	# G19: çark ve çubuk doğrudan RenderingServer tuval öğesine çizilir. Kurulumun ortasındaki nabız force_draw yapar ama
	# Control'lerin yeniden çizimi (queue_redraw, ColorRect boyutu) ertelenmiş kuyrukta bekler, kurulum bitmeden işlenmez:
	# eski pump() perdeyi 150 ms'de bir çiziyordu ama çark ve çubuk hep aynı karede donuk kalıyordu.
	_rs_spin = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_rs_spin, _spinner.get_canvas_item())
	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	row.add_child(col)
	_label = Label.new()
	_label.text = TranslationServer.translate("UI_LOADING")
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	col.add_child(_label)
	_bar_bg = ColorRect.new()
	_bar_bg.color = Color(1, 1, 1, 0.12)
	_bar_bg.custom_minimum_size = Vector2(0, 4)
	col.add_child(_bar_bg)
	_rs_bar = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_rs_bar, _bar_bg.get_canvas_item())
	_oyun = YuklemeOyunu.new(_kok)


## Yükleme perdesi açıkken bölüm kurulumunda pencereyi canlı tutar. Sahne dosyası iş parçacığında yüklenir ama seviye
## kurucuları (LandWalls, ByzCity, CampDay...) _ready içinde ana iş parçacığında 3-6 sn binlerce parça kurar; bu
## sürede pencere işletim sisteminin iletilerine cevap vermiyor, Windows "yanıt vermiyor" diyordu (tests/load_time).
## Props her parçada pump() çağırır: 150 ms'de bir pencere iletileri işlenir (giriş bu arada yutulur), perde ve
## saat çarkı ilerler, bir kare çizilir (perdeye tıklama yutulur). Perde yokken (oyun içi, otomatik test) hiçbir şey
## yapmaz.
static var current: LoadingScreen = null
static var _last_pump := 0


## Eski ad (Props._place): genel nabza yönlenir.
static func pump() -> void:
	nabiz("props")


## G19 — Genel nabız. Ağır kurulum döngüleri (v2 şehri, ordugâh, pişirme, SiegeField...) bunu sık sık çağırır; son
## nabızdan 150 ms geçtiyse pencere iletileri işlenir (Windows "yanıt vermiyor" demesin), perde açıksa perde de çizilir.
## Yalnız açık bir kurulum kapsamında (kurulum_basla/kurulum_bitir ya da yükleme perdesi) çalışır: oynanışta Props._place
## (kor parçası vb.) çağırınca tek bir if ile döner; kare ortasında olay boşaltmak tuş/fare olaylarını kaybettirirdi.
## Perde yokken force_draw YOK (yarım 3B sahne çizilir, frame_post_draw bekleyen eşyordamlar kurucunun ortasında uyanır).
## Otomatik testte process_events çağrılmaz (botların Input.parse_input_event olayları boşalmasın), yalnız saat tutulur;
## pencereli kanıt koşusu YUKLEME_OLAY=1 ile olayları işler. Yalnız ana iş parçacığı; iç içe çağrı yok.
const Donma := preload("res://scripts/level/donma_gunlugu.gd")
static var _kapsam := 0
static var _kapsam_evre := ""
static var _nabizda := false
static var _olay := -1             # -1 bilinmiyor, 0 kapalı (otomatik test), 1 açık
static var _changing_once := false
static var _once := -1
static var _cizim := 0           # ölçüm: perde çizimi sayısı (pencereli kanıt)
static var _olay_n := 0          # ölçüm: olay işleme sayısı


static func nabiz(kaynak := "") -> void:
	if kaynak != "" and OS.get_thread_caller_id() == OS.get_main_thread_id():
		Donma.son_is = kaynak      # donma günlüğü: oyun donarsa en son bu işteydi
	if _kapsam <= 0 and current == null and not yerlesiyor and not _olc_acik:
		return
	if _once < 0:
		_once = 1 if OS.get_environment("YUKLEME_ONCE") == "1" else 0
	if _once == 1:
		return            # ölçüm: "önce" (nabızsız; yalnız kareler canlılık noktası)
	if _nabizda or OS.get_thread_caller_id() != OS.get_main_thread_id():
		return
	var now := Time.get_ticks_msec()
	if _last_pump == 0:
		_last_pump = now
		_son_kaynak = kaynak
		return
	var gap := now - _last_pump
	if gap < 150:
		if _iz > 0:
			_son_cagri = kaynak
			_son_cagri_t = now
		return
	_bosluk_yaz(gap, kaynak)
	_last_pump = now
	_son_kaynak = kaynak
	if _kapsam <= 0 and current == null and not yerlesiyor:
		return
	if _olay < 0:
		_olay = 1 if (not GameState.autotest or OS.get_environment("YUKLEME_OLAY") == "1") else 0
	if _olay == 0:
		return
	_nabizda = true
	var root := (Engine.get_main_loop() as SceneTree).root
	var perde := current != null and is_instance_valid(current) and current.is_inside_tree()
	if current != null and not perde:
		current = null
	if perde:
		current._process(minf(gap / 1000.0, 0.25))
	var was := root.gui_disable_input
	root.gui_disable_input = true
	DisplayServer.process_events()
	root.gui_disable_input = was
	if perde:
		# Yalnız perde çizilir: arkadaki yarım kurulmuş 3B sahne (opak perdenin altında görünmez) çizilseydi her pompada
		# yeni malzemelerin gölgelendiricileri derlenirdi (yazılımla çizimde kare başına 50 sn)
		var d3 := root.disable_3d
		root.disable_3d = true
		RenderingServer.force_draw(true, 0.0)
		root.disable_3d = d3
		_cizim += 1
	_olay_n += 1
	_nabizda = false
	_last_pump = Time.get_ticks_msec()


## Bölüm ortası perdesi (GameState.kurulum_perdesi_bekle): perde kurulu ama saydam bekler, yalnız `ms`den uzun süren
## kurulumda belirir. Kısa kurulumda ekran eskisi gibi siyah kalır, yükleme ekranı parlayıp sönmez. modulate doğrudan
## RenderingServer'a yazılır: kurulumun ortasındaki nabızda da görünür.
func gecik(ms: int) -> void:
	_gec = ms
	_acildi = Time.get_ticks_msec()
	_kok.modulate.a = 0.0


## Perde kalkıyor: saydamlığı artık çağıranın solması yönetir
func gecikme_bitti() -> void:
	_gec = 0


## Bölüm ortası kurulum bitti, kişiler giyiniyor ve süs yerleşiyor (GameState._yerlesme_bekle, birkaç kare): nabız sürer,
## ama oyun içi sayılır (g_deri_cesit.gd kurulumdan sonra doğana yalnız yüklü modellerden seçer; perde uzadı diye değişmez)
static var yerlesiyor := false

## Kurulumdan birkaç fizik karesi sonra biten iş (Dressing.auto): perde onu da bekler. Silinen nesnenin işi sayılmaz
static var _isler := {}


static func is_basladi(o: Object) -> void:
	_isler[o.get_instance_id()] = true


static func is_bitti(o: Object) -> void:
	_isler.erase(o.get_instance_id())


static func is_suren() -> bool:
	for id: int in _isler.keys():
		if not is_instance_id_valid(id):
			_isler.erase(id)
	return not _isler.is_empty()


## Perdesiz kurulum kapsamı (bölüm ortası yeniden kurulum, beyaz kararma altında): nabız bu sürede çalışır, sahne
## değişimi beklemede sayılır (GameState.changing: duraklatma menüsü açılmaz, Hud._ready bayrağı indirmez).
static func kurulum_basla(evre := "") -> void:
	if _kapsam == 0:
		_kapsam_evre = evre
		_last_pump = Time.get_ticks_msec()
		_changing_once = GameState.changing
		GameState.changing = true
	_kapsam += 1


static func kurulum_bitir() -> void:
	if _kapsam <= 0:
		return
	_kapsam -= 1
	if _kapsam == 0:
		GameState.changing = _changing_once
		_changing_once = false


static func kapsam_acik() -> bool:
	return _kapsam > 0


## Nabız şu an çalışır mı (kurulum kapsamı, perde ya da ölçüm penceresi açık): ağır tek çağrılar (önbellek okuma) iş
## parçacığına alınıp beklerken nabız atılır
static func nabiz_acik() -> bool:
	return _kapsam > 0 or current != null or _olc_acik


## G19 — YUKLEMEAUDIT: yükleme penceresindeki en uzun "canlılık boşluğu" (iki nabız ya da kare arası; ana iş parçacığı
## bu sürede pencere iletisi işlemedi). Pencere sahne değişiminin (ya da bölüm ortası kurulumun) başından sahne hazır
## olduktan 5 kare sonrasına kadar. Ölçüm kipinde (otomatik test ya da YUKLEMEAUDIT=1) her kare de bir canlılık noktasıdır.
##   ilk_kare_ms: sahne hazır olduktan sonraki ilk tam kare (çizim dahil); bosalt_ms: eski sahnenin boşaltılması.
static var _olc_acik := false
static var _olc_evre := ""
static var _olc_scene := ""
static var _olc_t0 := 0
static var _olc_en := 0
static var _olc_kaynak := ""
static var _olc_bosalt := -1
static var _olc_ilk_kare := -1
static var _olc_kare_en := 0     # pencereli: perde kalktıktan sonraki ilk 60 karenin en uzunu
static var _son_kaynak := ""
static var _olcer: Node = null


static func olcum_kipi() -> bool:
	return GameState.autotest or OS.get_environment("YUKLEMEAUDIT") == "1"


static var _iz := -1
static var _son_cagri := ""
static var _son_cagri_t := 0


static func _bosluk_yaz(gap: int, kaynak: String) -> void:
	if _iz < 0:
		_iz = int(OS.get_environment("YUKLEME_IZ")) if OS.get_environment("YUKLEME_IZ") != "" else 0
	if _iz > 0 and gap >= _iz:
		print("YUKLEMEIZ %d %s>%s son_cagri=%s +%d" % [gap, _son_kaynak, kaynak, _son_cagri, Time.get_ticks_msec() - _son_cagri_t])
		if gap >= 500:      # uzun boşluk: hangi kurulumun içinde
			print("YUKLEMEYER ", " < ".join(get_stack().slice(2, 9).map(func(k: Dictionary) -> String: return "%s:%d" % [String(k["source"]).get_file(), k["line"]])))
	if _olc_acik and gap > _olc_en:
		_olc_en = gap
		_olc_kaynak = "%s>%s" % [_son_kaynak if _son_kaynak != "" else "bas", kaynak if kaynak != "" else "?"]


## Ölçüm penceresi açılır (ölçüm kipinde). sahne_bekle: yeni sahnenin hazır olmasını bekler (sahne değişimi); değilse
## olcum_kapat() çağrılana kadar açık kalır (bölüm ortası kurulum).
static func olcum_ac(evre: String, sahne_bekle: bool) -> void:
	if not olcum_kipi():
		return
	if _olc_acik:
		_olc_evre += "+" + evre
		return
	_olc_acik = true
	_olc_evre = evre
	_olc_scene = ""
	_olc_t0 = Time.get_ticks_msec()
	_olc_en = 0
	_olc_kaynak = ""
	_olc_bosalt = -1
	_olc_ilk_kare = -1
	_olc_kare_en = 0
	_son_kaynak = "bas:" + evre
	_last_pump = _olc_t0
	var tree := Engine.get_main_loop() as SceneTree
	if is_instance_valid(_olcer):      # önceki evrenin ölçeri 65 kareyi dolduramadıysa yeni evreye kendi eski başlangıcını yazıyordu
		_olcer.set_process(false)
		_olcer.queue_free()
	_olcer = _Olcer.new()
	_olcer.set("sahne_bekle", sahne_bekle)
	_olcer.set("eski", tree.current_scene)
	tree.root.add_child.call_deferred(_olcer)


static func olcum_kapat() -> void:
	if _olc_acik and is_instance_valid(_olcer):
		_olcer.set("bitti", true)


static func olcum_bosalt(ms: int) -> void:
	if _olc_acik:
		_olc_bosalt = ms


static func _kare(now: int) -> void:
	if _last_pump > 0:
		var gap := now - _last_pump
		if gap > 0:
			_bosluk_yaz(gap, "kare")
	_last_pump = now
	_son_kaynak = "kare"


static func _olcum_yaz(sc: Node) -> void:
	var scene := ""
	if sc != null and is_instance_valid(sc):
		scene = sc.scene_file_path.get_file().get_basename()
		if scene == "" and sc.get_child_count() > 0:
			scene = String(sc.name)
	var top := Time.get_ticks_msec() - _olc_t0
	var satir := "scene=%s evre=%s toplam_ms=%d en_uzun_bosluk_ms=%d kaynak=%s ilk_kare_ms=%d bosalt_ms=%d" % [
		scene, _olc_evre, top, _olc_en, _olc_kaynak, _olc_ilk_kare, _olc_bosalt]
	if DisplayServer.get_name() != "headless":
		satir += " olay=%d perde_cizim=%d" % [_olay_n, _cizim]
	print("YUKLEMEAUDIT " + satir)
	# İki kademe: tek başına koşuda hedef < 1000 ms (aday, listelenir). Kesin hata Windows'un "yanıt vermiyor" eşiğinde
	# (5000 ms): CI makinesi ve 4–8 parçalı paket CPU'yu paylaşınca 1–2,5 sn'lik boşluklar görülebilir; nabızsız eski
	# kurulumlar 29–37 sn'ydi, gerileme yine yakalanır
	if _olc_en >= 5000:
		print("YUKLEMEAUDIT_KESIN " + satir)
	elif _olc_en >= 1000:
		print("YUKLEMEAUDIT_ADAY " + satir)
	_olc_acik = false
	_olcer = null


## Ölçüm penceresinin kare saati: her _process bir canlılık noktası; sahne hazır olunca 5 kare sonra satırı basar.
class _Olcer extends Node:
	var sahne_bekle := true
	var bitti := false
	var eski: Node = null
	var _hazir_t := -1
	var _sayac := 0
	var _kare60 := 0
	var _sc: Node = null

	func _init() -> void:
		name = "YuklemeOlcer"
		process_mode = Node.PROCESS_MODE_ALWAYS
		process_priority = -1000

	## Uzun karenin ne kadarı işlem (betik, kurulum), ne kadarı çizim (gölgelendirici, doku, ağ yükleme): YUKLEMEKARE
	var _son_ciz := 0
	var _cizbas := 0
	var _fiz0 := 0      # son çizimden sonraki ilk fizik adımı; _fizn: kaç adım; _surec: process başı
	var _fizn := 0
	var _surec := 0

	func _ready() -> void:
		if LoadingScreen._iz > 0 or OS.get_environment("YUKLEME_IZ").to_int() > 0:
			get_tree().physics_frame.connect(func() -> void:
				if _fizn == 0:
					_fiz0 = Time.get_ticks_msec()
				_fizn += 1)
			get_tree().process_frame.connect(func() -> void: _surec = Time.get_ticks_msec())
			RenderingServer.frame_pre_draw.connect(func() -> void: _cizbas = Time.get_ticks_msec())
			RenderingServer.frame_post_draw.connect(func() -> void:
				var s := Time.get_ticks_msec()
				if _son_ciz > 0 and s - _son_ciz >= 300:
					print("YUKLEMEKARE islem_ms=%d (fizik %d ms/%d adım, process %d ms) cizim_ms=%d hazir=%s kare=%d" % [_cizbas - _son_ciz,
						maxi(_surec - _fiz0, 0) if _fizn > 0 else 0, _fizn, maxi(_cizbas - maxi(_surec, _son_ciz), 0), s - _cizbas, _hazir_t >= 0, _sayac])
				_fizn = 0
				_son_ciz = s)

	func _process(_d: float) -> void:
		var now := Time.get_ticks_msec()
		var gap := now - LoadingScreen._last_pump
		LoadingScreen._kare(now)
		if _hazir_t >= 0:
			if LoadingScreen._olc_ilk_kare < 0:
				LoadingScreen._olc_ilk_kare = now - _hazir_t
			if _sayac >= 5:
				LoadingScreen._olc_kare_en = maxi(LoadingScreen._olc_kare_en, gap)
		var sc := get_tree().current_scene
		if _hazir_t < 0:
			var hazir := false
			if sahne_bekle:
				hazir = sc != null and sc != eski and is_instance_valid(sc) and sc.is_node_ready()
			else:
				hazir = bitti
			if hazir:
				_hazir_t = now
				_sc = sc
			return
		_sayac += 1
		if _sayac == 5:
			if is_instance_valid(_sc):      # bolum acilir acilmaz baska sahneye gecilmisse olculecek sahne kalmadi
				LoadingScreen._olcum_yaz(_sc)
			if DisplayServer.get_name() == "headless":
				queue_free()
				return
		if _sayac >= 65:
			if DisplayServer.get_name() != "headless":
				print("YUKLEMEAUDIT_PENCERE scene=%s ilk_kare_ms=%d sonraki60_en_ms=%d" % [
					_sc.scene_file_path.get_file().get_basename() if is_instance_valid(_sc) else "",
					LoadingScreen._olc_ilk_kare, LoadingScreen._olc_kare_en])
			queue_free()


func _enter_tree() -> void:
	current = self
	_last_pump = 0 if not _olc_acik else _last_pump


func _exit_tree() -> void:
	if _oyun != null:
		_oyun.birak()
	if current == self:
		current = null


## Gerçek yükleme ilerlemesi (0–1): ResourceLoader.load_threaded_get_status'tan
func set_progress(p: float) -> void:
	_progress = clampf(maxf(_progress, p), 0.0, 1.0)


## Kapağı beklemeden koyar: kurulumu aynı karede başlayan perdede (bölüm ortası) sonradan gelen resim çizilemez
func kapak_hemen() -> void:
	if _cover and _kapak_yol != "":
		_cover.texture = ResourceLoader.load_threaded_get(_kapak_yol)
	_kapak_yol = ""


func _process(delta: float) -> void:
	_t += delta
	if _gec > 0:
		_kok.modulate.a = clampf((Time.get_ticks_msec() - _acildi - _gec) / 250.0, 0.0, 1.0)
	# Çubuk ilerlemeye yumuşakça yetişir; ilerleme gelmezse de yavaşça kıpırdar (donmuş görünmesin)
	# G19: kurulum (sahne _ready'si, 5–55 sn) ilerleme bildirmez: çubuk zamanla %95'e yaklaşır (nabızla da çizilir).
	# Eğri yavaş: 0,08'de 24'ün kurulumu yarıdayken çubuk dolmuş görünüyordu (G19 pencereli kareleri)
	_shown = minf(lerpf(_shown, maxf(_progress, minf(0.95, 1.0 - exp(-_t * 0.04))), minf(1.0, delta * 4.0)), 1.0)
	if _bar_bg and _rs_bar.is_valid():
		RenderingServer.canvas_item_clear(_rs_bar)
		RenderingServer.canvas_item_add_rect(_rs_bar, Rect2(Vector2.ZERO, Vector2(_bar_bg.size.x * _shown, _bar_bg.size.y)), GOLD)
	if _label:
		_label.text = TranslationServer.translate("UI_LOADING") + ".".repeat(1 + int(_t * 3.0) % 3)
	if _cover and _kapak_yol != "" and ResourceLoader.load_threaded_get_status(_kapak_yol) != ResourceLoader.THREAD_LOAD_IN_PROGRESS:
		kapak_hemen()
	if _cover and _kapak_yol == "":
		_cover.modulate.a = minf(1.0, _cover.modulate.a + delta * 2.5)
		var s := 1.0 + minf(_t, 20.0) * 0.006
		_cover.pivot_offset = _cover.size * 0.5
		_cover.scale = Vector2(s, s)
	if _spinner and _rs_spin.is_valid():
		_draw_spinner()
	if _oyun != null:
		_oyun.ciz()


## Saat çarkı: dönen altın yay ve içinde ters dönen kısa ibre (RenderingServer tuval öğesine; nabızda da güncellenir)
func _draw_spinner() -> void:
	var ci := _rs_spin
	RenderingServer.canvas_item_clear(ci)
	if _spinner.size.x < 8.0:
		return            # yerleşim henüz yapılmadı
	var c := _spinner.size * 0.5
	var r := minf(c.x, c.y) - 2.0
	_yay(ci, c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.12), 3.0)
	var a := _t * 4.0
	_yay(ci, c, r, a, a + PI * 0.7, 24, GOLD, 3.0)
	var h := -_t * 1.3
	RenderingServer.canvas_item_add_line(ci, c, c + Vector2(cos(h), sin(h)) * r * 0.55, Color(1, 1, 1, 0.7), 2.0, true)
	RenderingServer.canvas_item_add_circle(ci, c, 2.5, GOLD)


static func _yay(ci: RID, c: Vector2, r: float, a0: float, a1: float, n: int, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for k in n + 1:
		var t := lerpf(a0, a1, float(k) / n)
		pts.append(c + Vector2(cos(t), sin(t)) * r)
	RenderingServer.canvas_item_add_polyline(ci, pts, PackedColorArray([col]), w, true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		if _oyun != null:
			_oyun.birak()
		for rid: RID in [_rs_spin, _rs_bar]:
			if rid.is_valid():
				RenderingServer.free_rid(rid)


static func _key(path: String) -> String:
	return path.get_file().get_basename().trim_prefix("chapter").to_upper()


## yol: tek sahnede iki yolu olan bölümde yolun adı (BolumBilgisi.yol_sahnesi); path: açılan sahne (numara ondan)
static func _title(yol: String, path: String) -> String:
	if not path.get_file().begins_with("chapter"):
		return ""
	var k := _key(path)
	for key: String in ["UI_CH%s_TITLE" % _key(yol), "UI_CH%s_TITLE" % k, "UI_CH%sA_TITLE" % k]:
		var t := String(TranslationServer.translate(key))
		if t != key:
			return BolumSirasi.fill_number(t, path).replace("  ", " ")
	return ""


static func _sub(path: String) -> String:
	var k := _key(path)
	var no := k.trim_suffix("B")
	for key: String in ["UI_CH%s_SUB" % k, "UI_CH%sA_SUB" % k, "UI_CH%s_SUB_%s" % [no, k if k != no else k + "A"]]:      # 6a/6b, 4a/4b
		var t := String(TranslationServer.translate(key))
		if t != key:
			return t
	return ""
