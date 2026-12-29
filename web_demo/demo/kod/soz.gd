class_name Soz
extends CanvasLayer
## SÖZ: sıraya giren konuşmalar. Altyazı hep açık; kartta konuşanın portresi ve adı (ilk kez konuşurken altında kim olduğu). Boşluk geçer.
##   de([["SPK_URBAN", "D20O_U_01"], …]) sıraya koyar, oyunu bekletmez · await bitsin() · sus()

signal basladi(kim: String, sn: float)

var kimler: Dictionary
var ses: Ses
var girdi: Girdi
var gos: Gosterge
var _sira: Array = []
var _t := 0.0
var _sn := 0.0
var _kart: PanelContainer
var _res: TextureRect
var _ad: Label
var _alt: Label
var _yazi: Label
var _gec: Label
var _taniti := {}
var _tut: Array = []
var bekle := false        # gülle uçarken yeni söz başlamaz


func kur(k: Dictionary, g: Gosterge, s: Ses, gi: Girdi) -> void:
	kimler = k
	ses = s
	girdi = gi
	gos = g
	layer = 2
	_kart = PanelContainer.new()
	var b := Gosterge.kutu(Color(0.055, 0.04, 0.03, 0.92))
	b.content_margin_left = 12
	b.content_margin_top = 12
	b.content_margin_bottom = 12
	_kart.add_theme_stylebox_override("panel", b)
	_kart.custom_minimum_size = Vector2(470, 0)
	_kart.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	_kart.add_child(h)
	_res = TextureRect.new()
	_res.custom_minimum_size = Vector2(76, 76)
	_res.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_res.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_res.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(_res)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 3)
	h.add_child(v)
	var u := HBoxContainer.new()
	u.add_theme_constant_override("separation", 12)
	v.add_child(u)
	_ad = g.etiket("", 18, Color.WHITE, g.kalin)
	_alt = g.etiket("", 15, Color(Gosterge.KREM, 0.7))
	_alt.size_flags_vertical = Control.SIZE_SHRINK_END
	u.add_child(_ad)
	u.add_child(_alt)
	_yazi = g.etiket("", 19, Color.WHITE)
	_yazi.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_yazi.custom_minimum_size = Vector2(350, 50)
	v.add_child(_yazi)
	_gec = g.etiket(Tanim.s("D_GEC"), 13, Color(Gosterge.KREM, 0.55))
	_gec.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v.add_child(_gec)
	_kart.visible = false
	add_child(Gosterge.yerlestir(_kart, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_END, 22))      # sol altta: ortadaki ellerin ve işin önünü kapatmaz


## Kutu sol üste geçer (altta kart ya da başka bir şey varken)
func yukari(e: bool) -> void:
	_kart.size_flags_vertical = Control.SIZE_SHRINK_BEGIN if e else Control.SIZE_SHRINK_END
	(_kart.get_parent() as MarginContainer).add_theme_constant_override("margin_top", 22 if e else 0)


func de(ler: Array) -> void:
	for s: Array in ler:
		_sira.append(s)


## Perde arkasında bir kez çizilsin diye: kart bütün harflerle açılır, portreler yüklenir
func isit(h: String) -> void:
	_kart.visible = true
	_ad.text = h
	_yazi.text = h
	_sn = 100.0
	_t = 90.0      # bütün harfler açık
	for k: String in kimler:
		var y := String((kimler[k] as Dictionary).get("portre", ""))
		if ResourceLoader.exists(y):
			_tut.append(load(y))
	if not _tut.is_empty():
		_res.texture = _tut[0]


func suruyor() -> bool:
	return _kart.visible or not _sira.is_empty() and not bekle


func bitsin() -> void:
	while suruyor():
		await get_tree().process_frame


func sus() -> void:
	_sira.clear()
	_kapat()


func _kapat() -> void:
	ses.soz_sus()
	_kart.visible = false
	_sn = 0.0


func _process(dt: float) -> void:
	var gdt := dt / maxf(Engine.time_scale, 0.05)
	gos.sol_dolu = _kart.get_global_rect().end.x if _kart.visible and _kart.size_flags_vertical == Control.SIZE_SHRINK_END else 0.0
	if _kart.visible:
		_t += gdt
		_yazi.visible_ratio = clampf(_t / maxf(0.3, _sn * 0.72), 0.0, 1.0)
		if girdi.basildi("gec") and _t > 0.15:
			_kapat()
		elif _t > _sn + 0.45:
			_kapat()
	elif not _sira.is_empty() and not bekle:
		var s: Array = _sira.pop_front()
		var k: Dictionary = kimler.get(s[0], {})
		_res.texture = load(k["portre"]) if k.has("portre") and ResourceLoader.exists(k["portre"]) else null
		_res.visible = _res.texture != null      # yüzü bilinmeyen (surdan bağıran gözcü): boş çerçeve durmasın
		_ad.text = Tanim.s(s[0])
		_ad.add_theme_color_override("font_color", Color(String(k.get("renk", "ffffff"))))
		_alt.text = Tanim.s(k["alt"]) if k.has("alt") and not _taniti.has(s[0]) else ""
		_taniti[s[0]] = true
		_yazi.text = Tanim.s(s[1])
		_yazi.visible_ratio = 0.0
		_t = 0.0
		_sn = ses.soz(s[1])
		if _sn <= 0.0:
			_sn = 1.2 + _yazi.text.length() * 0.055
		_kart.visible = true
		basladi.emit(s[0], _sn)
