class_name Gosterge
extends CanvasLayer
## GÖSTERGE: ekrandaki bütün yazı ve ibreler (oyunun ui/ renk ve biçimi). Adımlar yalnız bu işlevleri çağırır, kendileri çizmez.

const KREM := Color("f2e6c9")
const PIRINC := Color("c9a24a")
const YESIL := Color("4fb56a")
const KIRMIZI := Color("d8503a")
const ALTIN := Color("ffd24a")
const ZEMIN := Color(0.062, 0.046, 0.034, 0.88)

var yazi: Font
var kalin: Font
var baslik: Font
var _kok: Control
var _ciz: Control
var _hedef: PanelContainer
var _hedef_y: Label
var _ipucu: PanelContainer
var _ipucu_y: Label
var _buyuk: Label
var _buyuk_t := 0.0
var _liste: PanelContainer
var _liste_k: VBoxContainer
var _kenar: TextureRect
var _perde: ColorRect
var _sec: HBoxContainer
var _sec_k: Array = []
var _uyari: PanelContainer
var _uyari_y: Label
var isaret := Vector3.INF           # dünyadaki hedef işareti
var arti := true                    # ortadaki nokta
var arti_dolu := false
var isi := -1.0                     # 0..1 namlu sıcaklığı; <0 gizli
var isi_yazi := ""
var ritim := -1.0                   # 0..1 tokmak işareti; <0 gizli
var ritim_alan := Vector2(0.38, 0.62)
var ritim_iyi := 0
var ritim_kac := 3
var ilerleme := -1.0                # basılı tutma halkası


static func kutu(renk := ZEMIN, kenar := Color(0.79, 0.64, 0.29, 0.55), k := 1.0, yar := 7) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = renk
	s.border_color = kenar
	s.set_border_width_all(int(k))
	s.set_corner_radius_all(yar)
	s.content_margin_left = 16
	s.content_margin_right = 16
	s.content_margin_top = 9
	s.content_margin_bottom = 10
	return s


## Bir kutuyu ekranın kenarına ya da ortasına oturtur; içi değişince boyu kendi değişir
static func yerlestir(c: Control, yatay: int, dikey: int, bosluk: int) -> MarginContainer:
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for k: String in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(k, 24)
	m.add_theme_constant_override("margin_top", bosluk if dikey == Control.SIZE_SHRINK_BEGIN else 0)
	m.add_theme_constant_override("margin_bottom", bosluk if dikey == Control.SIZE_SHRINK_END else 0)
	c.size_flags_horizontal = yatay
	c.size_flags_vertical = dikey
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(c)
	return m


func etiket(p: String, boy: int, renk: Color, f: Font = null) -> Label:
	var l := Label.new()
	l.text = p
	l.add_theme_font_override("font", f if f else yazi)
	l.add_theme_font_size_override("font_size", boy)
	l.add_theme_color_override("font_color", renk)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func kur() -> void:
	yazi = load("res://yazi/ui_regular.ttf")
	kalin = load("res://yazi/ui_bold.ttf")
	baslik = load("res://yazi/title.ttf")
	_kok = Control.new()
	_kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_kok)
	# ekran kenarı parlaması
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 1))
	g.set_offset(0, 0.35)
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.width = 128
	gt.height = 128
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(1.05, 1.05)
	_kenar = TextureRect.new()
	_kenar.texture = gt
	_kenar.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_kenar.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kenar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kenar.visible = false
	_kok.add_child(_kenar)
	_ciz = Control.new()
	_ciz.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ciz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ciz.draw.connect(_cizim)
	_kok.add_child(_ciz)
	# hedef
	_hedef = PanelContainer.new()
	_hedef.add_theme_stylebox_override("panel", kutu())
	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 1)
	hv.add_child(etiket(Tanim.s("D_HEDEF"), 14, ALTIN, kalin))
	_hedef_y = etiket("", 19, Color.WHITE)
	hv.add_child(_hedef_y)
	_hedef.add_child(hv)
	_hedef.visible = false
	_kok.add_child(yerlestir(_hedef, Control.SIZE_SHRINK_BEGIN, Control.SIZE_SHRINK_BEGIN, 22))
	# uyarı (sağ üst)
	_uyari = PanelContainer.new()
	_uyari.add_theme_stylebox_override("panel", kutu(ZEMIN, Color(KIRMIZI, 0.9), 2))
	_uyari_y = etiket("", 20, Color("ff9a78"), kalin)
	_uyari.add_child(_uyari_y)
	_uyari.visible = false
	_kok.add_child(yerlestir(_uyari, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_BEGIN, 182))
	# ipucu (altın ortası)
	_ipucu = PanelContainer.new()
	_ipucu.add_theme_stylebox_override("panel", kutu(Color(0.062, 0.046, 0.034, 0.80), Color(PIRINC, 0.35)))
	_ipucu_y = etiket("", 21, KREM, kalin)
	_ipucu.add_child(_ipucu_y)
	_ipucu.visible = false
	_kok.add_child(yerlestir(_ipucu, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END, 172))
	# büyük geri bildirim
	_buyuk = etiket("", 40, ALTIN, baslik)
	_buyuk.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.02, 0.9))
	_buyuk.add_theme_constant_override("outline_size", 10)
	_buyuk.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_buyuk.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	_buyuk.anchor_top = 0.24
	_buyuk.anchor_bottom = 0.24
	_buyuk.visible = false
	_kok.add_child(_buyuk)
	# iş listesi (sağ)
	_liste = PanelContainer.new()
	_liste.add_theme_stylebox_override("panel", kutu())
	_liste_k = VBoxContainer.new()
	_liste_k.add_theme_constant_override("separation", 5)
	_liste.add_child(_liste_k)
	_liste.visible = false
	_kok.add_child(yerlestir(_liste, Control.SIZE_SHRINK_END, Control.SIZE_SHRINK_BEGIN, 22))
	# seçim
	_sec = HBoxContainer.new()
	_sec.add_theme_constant_override("separation", 26)
	_sec.visible = false
	_kok.add_child(yerlestir(_sec, Control.SIZE_SHRINK_CENTER, Control.SIZE_SHRINK_END, 236))
	_perde = ColorRect.new()
	_perde.color = Color(0, 0, 0, 0)
	_perde.set_anchors_preset(Control.PRESET_FULL_RECT)
	_perde.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_perde.visible = false
	_kok.add_child(_perde)


# ------------------------------------------------------------------ yazılar
func hedef(p: String) -> void:
	_hedef.visible = p != ""
	if _hedef_y.text != p:
		_hedef_y.text = p


func ipucu(p: String) -> void:
	_ipucu.visible = p != ""
	if _ipucu_y.text != p:
		_ipucu_y.text = p


func uyari(p: String) -> void:
	_uyari.visible = p != ""
	if _uyari_y.text != p:
		_uyari_y.text = p


func buyuk(p: String, renk := ALTIN, sn := 1.6) -> void:
	_buyuk.text = p
	_buyuk.add_theme_color_override("font_color", renk)
	_buyuk.visible = true
	_buyuk_t = sn
	_buyuk.pivot_offset = Vector2(_kok.size.x * 0.5, 28)
	_buyuk.scale = Vector2.ONE * 1.35
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(_buyuk, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Sağdaki iş listesi: [[anahtar, bitti]], sira: yapılacak satır (-1: gizle)
func liste(bas: String, ler: Array, sira: int) -> void:
	_liste.visible = sira >= 0
	for c in _liste_k.get_children():
		_liste_k.remove_child(c)
		c.queue_free()
	if sira < 0:
		return
	_liste_k.add_child(etiket(Tanim.s(bas), 17, ALTIN, kalin))
	for i in ler.size():
		var b := PanelContainer.new()
		b.add_theme_stylebox_override("panel", kutu(Color(PIRINC, 0.28) if i == sira else Color(0, 0, 0, 0), Color(PIRINC, 0.8) if i == sira else Color(0, 0, 0, 0), 1.0, 4))
		(b.get_theme_stylebox("panel") as StyleBoxFlat).set_content_margin_all(4)
		b.add_child(etiket((">  " if i == sira else "·   ") + Tanim.s(ler[i]), 17, Color.WHITE if i == sira else Color(KREM, 0.75 if i > sira else 0.35)))
		_liste_k.add_child(b)


func perde(alfa: float, sn: float) -> void:
	_perde.visible = true
	var t := create_tween().set_ignore_time_scale(true)
	t.tween_property(_perde, "color:a", alfa, sn)
	await t.finished
	_perde.visible = alfa > 0.0


# ------------------------------------------------------------------ seçim
func secim(ler: Array) -> void:
	for c in _sec.get_children():
		_sec.remove_child(c)
		c.queue_free()
	_sec_k.clear()
	for i in ler.size():
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(370, 128)
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_theme_constant_override("separation", 8)
		var n := etiket(str(i + 1), 26, ALTIN, baslik)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var l := etiket(ler[i], 21, Color.WHITE, kalin)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(n)
		v.add_child(l)
		p.add_child(v)
		_sec.add_child(p)
		_sec_k.append(p)
	_sec.visible = not ler.is_empty()
	secili(0)


func secili(i: int) -> void:
	for k in _sec_k.size():
		var on := k == i
		(_sec_k[k] as PanelContainer).add_theme_stylebox_override("panel", kutu(Color(0.17, 0.115, 0.055, 0.95) if on else ZEMIN, ALTIN if on else Color(PIRINC, 0.35), 3.0 if on else 1.0, 9))
		(_sec_k[k] as PanelContainer).modulate.a = 1.0 if on else 0.72


# ------------------------------------------------------------------ çizim
func _process(dt: float) -> void:
	var e: Efekt = Demo.o.efekt
	_kenar.visible = e.kenar > 0.01
	if _kenar.visible:
		_kenar.modulate = Color(e.kenar_renk, e.kenar)
	if _buyuk_t > 0.0:
		_buyuk_t -= dt / maxf(Engine.time_scale, 0.05)
		_buyuk.modulate.a = clampf(_buyuk_t * 3.0, 0.0, 1.0)
		_buyuk.visible = _buyuk_t > 0.0
	_ciz.queue_redraw()


func _oluk(r: Rect2) -> void:
	_ciz.draw_rect(r.grow(4), Color(0.05, 0.035, 0.025, 0.9))
	_ciz.draw_rect(r.grow(4), Color(PIRINC, 0.8), false, 1.5)


func _elmas(p: Vector2, r: float, renk: Color) -> void:
	_ciz.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -r), p + Vector2(r, 0), p + Vector2(0, r), p + Vector2(-r, 0)]), renk)


func _yaz(p: Vector2, s: String, boy: int, renk: Color, f: Font = null) -> void:
	var fo := f if f else kalin
	var w := fo.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x
	_ciz.draw_string_outline(fo, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, 6, Color(0.04, 0.03, 0.02, 0.85))
	_ciz.draw_string(fo, p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, boy, renk)


func _cizim() -> void:
	var b := _ciz.size
	var o := b * 0.5
	if arti:
		_ciz.draw_circle(o, 4.0 if arti_dolu else 3.0, Color(0, 0, 0, 0.45))
		_ciz.draw_circle(o, 2.4 if arti_dolu else 1.7, ALTIN if arti_dolu else Color(1, 1, 1, 0.9))
	if ilerleme >= 0.0:
		_ciz.draw_arc(o, 21, 0, TAU, 40, Color(0, 0, 0, 0.5), 6.0)
		_ciz.draw_arc(o, 21, -PI * 0.5, -PI * 0.5 + TAU * clampf(ilerleme, 0.0, 1.0), 40, ALTIN, 4.0)
	if isaret != Vector3.INF:
		_isaret(b)
	if isi >= 0.0:
		var r := Rect2(o.x - 190, 128, 380, 15)
		_oluk(r)
		for i in 38:
			var u := i / 37.0
			var c := YESIL.lerp(ALTIN, clampf(u * 2.4, 0.0, 1.0)).lerp(KIRMIZI, clampf((u - 0.42) * 3.0, 0.0, 1.0))
			_ciz.draw_rect(Rect2(r.position + Vector2(i * 10.0, 0), Vector2(10, r.size.y)), c * Color(0.85, 0.85, 0.85))
		var x := r.position.x + r.size.x * clampf(isi, 0.0, 1.0)
		_ciz.draw_line(Vector2(x, r.position.y - 7), Vector2(x, r.end.y + 7), Color(0.05, 0.03, 0.02), 6.0)
		_ciz.draw_line(Vector2(x, r.position.y - 6), Vector2(x, r.end.y + 6), Color.WHITE, 3.0)
		_elmas(Vector2(x, r.position.y - 9), 6, Color.WHITE)
		_yaz(Vector2(o.x, r.position.y - 20), isi_yazi, 18, KREM)
		_yaz(Vector2(r.end.x - 44, r.end.y + 25), Tanim.s("UI_20O_CATLAR"), 15, Color("ff8a68"))
	if ritim >= 0.0:
		var r := Rect2(o.x - 180, b.y * 0.62, 360, 20)
		_oluk(r)
		_ciz.draw_rect(r, Color(0.23, 0.16, 0.10))
		var y0 := r.position.x + r.size.x * ritim_alan.x
		var ic := ritim > ritim_alan.x and ritim < ritim_alan.y
		_ciz.draw_rect(Rect2(y0, r.position.y, r.size.x * (ritim_alan.y - ritim_alan.x), r.size.y), YESIL if not ic else Color("8df0a4"))
		var x := r.position.x + r.size.x * ritim
		_ciz.draw_line(Vector2(x, r.position.y - 8), Vector2(x, r.end.y + 8), Color(0.05, 0.03, 0.02), 7.0)
		_ciz.draw_line(Vector2(x, r.position.y - 7), Vector2(x, r.end.y + 7), Color.WHITE, 4.0)
		for i in ritim_kac:
			_elmas(Vector2(o.x + (i - (ritim_kac - 1) * 0.5) * 30.0, r.position.y - 24), 9, ALTIN if i < ritim_iyi else Color(0.1, 0.08, 0.06, 0.8))
			_ciz.draw_polyline(PackedVector2Array([Vector2(o.x + (i - (ritim_kac - 1) * 0.5) * 30.0, r.position.y - 33), Vector2(o.x + (i - (ritim_kac - 1) * 0.5) * 30.0 + 9, r.position.y - 24), Vector2(o.x + (i - (ritim_kac - 1) * 0.5) * 30.0, r.position.y - 15), Vector2(o.x + (i - (ritim_kac - 1) * 0.5) * 30.0 - 9, r.position.y - 24), Vector2(o.x + (i - (ritim_kac - 1) * 0.5) * 30.0, r.position.y - 33)]), PIRINC, 1.5)


func _isaret(b: Vector2) -> void:
	var kam := _ciz.get_viewport().get_camera_3d()
	if kam == null:
		return
	var m := kam.global_position.distance_to(isaret)
	var yz := "%d m" % int(round(m))
	var ark := kam.is_position_behind(isaret)
	var p := kam.unproject_position(isaret)
	var k := Rect2(Vector2(60, 90), b - Vector2(120, 330))
	if not ark and k.has_point(p):
		var z := sin(Time.get_ticks_msec() * 0.005) * 3.0
		_elmas(p + Vector2(0, z), 11, Color(0.05, 0.03, 0.02, 0.8))
		_elmas(p + Vector2(0, z), 8, ALTIN)
		if m > 3.0:
			_yaz(p + Vector2(0, 30 + z), yz, 15, ALTIN)
		return
	var y := kam.global_transform.basis.inverse() * (isaret - kam.global_position)
	var v := Vector2(y.x, -y.y if not ark else absf(y.y) + 0.6)
	v = v.normalized() if v.length() > 0.01 else Vector2.DOWN
	var o := k.get_center()
	var q := o + v * minf(k.size.x * 0.5 / maxf(0.01, absf(v.x)), k.size.y * 0.5 / maxf(0.01, absf(v.y)))
	var t := v.orthogonal()
	_ciz.draw_colored_polygon(PackedVector2Array([q + v * 17, q - v * 9 + t * 13, q - v * 3, q - v * 9 - t * 13]), ALTIN)
	_yaz(q - v * 28 + Vector2(0, 6), yz, 15, ALTIN)
