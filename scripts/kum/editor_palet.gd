extends VBoxContainer
## KUM PALETİ: katalogdaki kayıtlar kategoriye göre; dönem süzgeci, arama, dönem paketinin hazır girdileri, tembel simgeler.
## Kurulum: var p = Palet.new(); add_child(p); p.kur("1453"); p.secildi.connect(func(kayit, ayar, anahtar): …); p.isaretle(anahtar)
## Ayarlar: kur(donem) ("" = bütün dönemler). dugme(kimlik) → Button. simge_ac = false: simge pişmez (görüntüsüz koşu)

signal secildi(kayit: String, ayar: Dictionary, anahtar: String)

const Donem := preload("res://scripts/kum/donem.gd")
const ACIK_BAS := ["yapi", "sur"]

var donem := ""
var simge_ac := true
var _dugme := {}          # anahtar -> Button
var _bas := {}            # kategori -> [başlık düğmesi, kap]
var _ara: LineEdit
var _kaydir: ScrollContainer
var _ic: VBoxContainer
var _bekleyen: Array = []
var _pisiyor := false


func _init() -> void:
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	_ara = LineEdit.new()
	_ara.placeholder_text = tr("UI_KUM_ED_ARA")
	_ara.clear_button_enabled = true
	_ara.text_changed.connect(func(_t: String) -> void: _suz())
	add_child(_ara)
	_kaydir = ScrollContainer.new()
	_kaydir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_kaydir.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(_kaydir)
	_ic = VBoxContainer.new()
	_ic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_kaydir.add_child(_ic)


func dugme(anahtar: String) -> Button:
	return _dugme.get(anahtar)


func kur(p_donem: String) -> void:
	donem = p_donem
	for c in _ic.get_children():
		_ic.remove_child(c)
		c.queue_free()
	_dugme.clear()
	_bas.clear()
	_bekleyen.clear()
	var hazir: Array = Donem.oku(donem).get("hazir", []) if donem != "" else []
	for kat: String in KumKatalog.KATEGORILER:
		var bas := Button.new()
		bas.toggle_mode = true
		bas.focus_mode = Control.FOCUS_NONE
		bas.flat = true
		bas.alignment = HORIZONTAL_ALIGNMENT_LEFT
		bas.add_theme_color_override("font_color", Color("8fd0a8"))
		bas.add_theme_color_override("font_pressed_color", Color("8fd0a8"))
		bas.button_pressed = ACIK_BAS.has(kat)
		_ic.add_child(bas)
		var kap := VBoxContainer.new()
		_ic.add_child(kap)
		_bas[kat] = [bas, kap]
		bas.toggled.connect(func(_a: bool) -> void: _suz())
		for i in hazir.size():
			var h: Dictionary = hazir[i]
			if String(h.get("kategori", "")) == kat and KumKatalog.var_mi(String(h["kayit"])):
				_ekle(kap, "hazir:%d" % i, "★ " + Donem.ad_sec(h.get("ad"), String(h["kayit"])), String(h["kayit"]), h.get("ayar", {}))
		for k: Dictionary in KumKatalog.kayitlar():
			if String(k["kategori"]) == kat and KumKatalog.donemde(k, donem):
				_ekle(kap, String(k["kimlik"]), KumKatalog.ad(k), String(k["kimlik"]), {})
	_suz()


func _ekle(kap: Node, anahtar: String, ad: String, kayit: String, ayar: Dictionary) -> void:
	var b := Button.new()
	b.text = ad
	b.toggle_mode = true
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	b.custom_minimum_size = Vector2(0, 40)
	b.expand_icon = true
	b.tooltip_text = (ad + "\n" + String(KumKatalog.kayit(kayit).get("not", ""))).strip_edges()
	b.set_meta("kayit", kayit)
	b.set_meta("ayar", ayar)
	b.pressed.connect(func() -> void: secildi.emit(kayit, ayar.duplicate(), anahtar))
	kap.add_child(b)
	_dugme[anahtar] = b


func isaretle(anahtar: String) -> void:
	for k: String in _dugme:
		(_dugme[k] as Button).set_pressed_no_signal(k == anahtar)


## Arama metni ve kategori aç/kapa. Aramada bütün kategoriler açılır
func _suz() -> void:
	var a := _ara.text.strip_edges().to_lower()
	for kat: String in _bas:
		var bas: Button = _bas[kat][0]
		var kap: VBoxContainer = _bas[kat][1]
		var n := 0
		for b: Button in kap.get_children():
			b.visible = a == "" or b.text.to_lower().contains(a) or String(b.get_meta("kayit")).contains(a)
			n += 1 if b.visible else 0
		bas.visible = n > 0
		kap.visible = n > 0 and (a != "" or bas.button_pressed)
		bas.text = "%s %s (%d)" % ["▾" if kap.visible else "▸", tr("UI_KUM_ED_KAT_" + kat.to_upper()), n]
		if kap.visible:
			for b: Button in kap.get_children():
				if b.visible and b.icon == null and not _bekleyen.has(b):
					_bekleyen.append(b)
	if simge_ac and not _pisiyor:
		_pisir()


## Simgeler yalnız açık kategoriler için, kare başına bir tane pişer
func _pisir() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_pisiyor = true
	while not _bekleyen.is_empty():
		var b: Variant = _bekleyen.pop_front()
		if not is_inside_tree():
			break
		if not is_instance_valid(b) or not (b as Button).is_visible_in_tree():
			continue
		var tx: Texture2D = await KumKatalog.simge(self, String((b as Button).get_meta("kayit")), (b as Button).get_meta("ayar"))
		if tx and is_instance_valid(b):
			(b as Button).icon = tx
	_pisiyor = false


## Bekleyen simgeler bitene dek bekler (kareler için)
func bekle() -> void:
	while _pisiyor and is_inside_tree():
		await get_tree().process_frame
