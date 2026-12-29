extends Control
## Menünün cildi: sayfanın (GameMenu._panel) arkasında kitabın kapağı ve sayfa kalınlığı, yanında açılmış kapağın içi. Açılırken kapak döner (0,24 sn);
## düğmeler baştan çalışır, oyuncu beklemez. Osmanlı kitabının sırtı sağdadır: kapak sağa açılır, sayfa solda kalır. Öbürlerinde kapak sola açılır.
##   var c := Cilt.new(); add_child(c); add_child(panel); add_child(c.ust); c.yaz(baslik, alt); c.yerles(sayfa_dikdortgeni, kapak_eni)   # en 0: kapak görünmez

const Tema := preload("res://scripts/ui/tema.gd")
const TemaKutu := preload("res://scripts/ui/tema_kutu.gd")
const SURE := 0.24
const TASMA := 9.0       # kapağın sayfadan taşan payı

var ust := Control.new()         # sayfanın önünde: dönen kapak ve cilt payının gölgesi
var _sayfa := Rect2()
var _en := 0.0
var _t := 0.0
var _saga := true
var _baslik := Label.new()
var _alt := Label.new()
var _basladi := false
var _golge: GradientTexture2D
var _isik: GradientTexture2D


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	ust.mouse_filter = MOUSE_FILTER_IGNORE
	ust.draw.connect(_ust_ciz)
	_saga = Tema.simdi() == "osmanli"
	if DisplayServer.get_name() == "headless" or GameState.autotest:
		_t = 1.0
	for l: Label in [_baslik, _alt]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = MOUSE_FILTER_IGNORE
		Tema.boya(l, "kapak")
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.55))
		l.add_theme_constant_override("shadow_offset_y", 1)
		add_child(l)
	_baslik.add_theme_font_override("font", Tema.yazi("baslik"))
	_baslik.add_theme_font_size_override("font_size", 30)
	_alt.add_theme_font_size_override("font_size", 17)
	var g := Gradient.new()
	g.set_color(0, Color(0.12, 0.05, 0.02, 0.42))
	g.set_color(1, Color(0.12, 0.05, 0.02, 0.0))
	g.add_point(0.35, Color(0.12, 0.05, 0.02, 0.13))
	_golge = GradientTexture2D.new()
	_golge.gradient = g
	_golge.width = 32
	_golge.height = 1
	# Kapağın içine sol üstten vuran ışık, kenara doğru koyulma: dokunun yinelenmesi de göze çarpmaz
	var h := Gradient.new()
	h.set_color(0, Color(1.0, 0.86, 0.62, 0.13))
	h.set_color(1, Color(0.05, 0.0, 0.02, 0.42))
	h.add_point(0.5, Color(0.3, 0.1, 0.06, 0.04))
	_isik = GradientTexture2D.new()
	_isik.gradient = h
	_isik.fill = GradientTexture2D.FILL_RADIAL
	_isik.fill_from = Vector2(0.42, 0.36)
	_isik.fill_to = Vector2(1.12, 1.0)


## Kapağın içindeki yazı (duraklatma başlığı, bölüm adı ve süre)
func yaz(baslik: String, alt: String) -> void:
	_baslik.text = baslik
	_alt.text = alt


func yerles(sayfa: Rect2, en: float) -> void:
	if sayfa == _sayfa and en == _en:
		return
	_sayfa = sayfa
	_en = en
	_yazi_yer()
	queue_redraw()
	ust.queue_redraw()


## Sayfa ile kapağın birlikte kapladığı en: menü ortalanırken
static func toplam(sayfa_en: float, en: float) -> float:
	return sayfa_en + (en + TASMA if en > 0.0 else 0.0)


## Sayfanın sol kenarı: kitap ekranın ortasında durur
func sayfa_x(ekran: float, sayfa_en: float, en: float) -> float:
	var x := (ekran - toplam(sayfa_en, en)) * 0.5
	return x if _saga else x + toplam(sayfa_en, en) - sayfa_en


func _kapak_yeri() -> Rect2:
	var r := _sayfa.grow_individual(0, TASMA, 0, TASMA)
	return Rect2(Vector2(_sayfa.end.x + TASMA * 0.5 if _saga else _sayfa.position.x - TASMA * 0.5 - _en, r.position.y), Vector2(_en, r.size.y))


func _yazi_yer() -> void:
	var k := _kapak_yeri()
	for l: Label in [_baslik, _alt]:
		l.visible = _en > 0.0
		l.modulate.a = smoothstep(0.75, 1.0, _t)
		l.size = Vector2(_en - 84.0, 0)
		l.reset_size()
		l.size.x = _en - 84.0
	_baslik.position = Vector2(k.position.x + 42.0, k.position.y + 62.0)
	_alt.position = Vector2(k.position.x + 42.0, k.end.y - 62.0 - _alt.get_combined_minimum_size().y)


func _process(delta: float) -> void:
	if _t >= 1.0:
		return
	_t = minf(1.0, _t + (delta if _basladi else 0.0) / SURE)      # ilk kare menünün kurulma süresini taşır, sayılmaz; yavaş makinede de 0,24 sn'yi geçmez
	_basladi = true
	_yazi_yer()
	queue_redraw()
	ust.queue_redraw()


func _draw() -> void:
	if _sayfa.size.x < 10.0:
		return
	var alt := _sayfa.grow(TASMA)
	# Masaya düşen yumuşak gölge
	var tam := alt.merge(_kapak_yeri()) if _en > 0.0 and _t >= 1.0 else alt
	for i in 7:
		draw_rect(Rect2(tam.position + Vector2(-2.0 + i, 5.0 + i * 2.0), tam.size).grow(10.0 - i * 2.5), Color(0, 0, 0, 0.055))
	_kutu(get_canvas_item(), "menu", alt, _saga)
	# Sayfaların kalınlığı: altta ve sırtın karşısındaki yanda üst üste yaprak kenarları
	var kagit := Tema.renk("kagit")
	var yon := -1.0 if _saga else 1.0
	for i in range(4, 0, -1):
		draw_rect(Rect2(_sayfa.position + Vector2(yon * i * 1.3, i * 1.3), _sayfa.size), kagit.darkened(0.42 if i % 2 == 0 else 0.16))
	if _en > 0.0 and _t > 0.5:
		var k := _kapak_yeri()
		var c := sin((_t - 0.5) * PI)      # 0 → 1: kapak yana yatar
		var mentese := k.position.x if _saga else k.end.x
		TemaKutu.dis = _don(mentese, c, k, 1.0)
		_kutu(get_canvas_item(), "menu_astar", k, false, Color.WHITE.darkened(0.45 * (1.0 - c)))
		TemaKutu.dis = Transform2D.IDENTITY
		var s := Tema.resim("orta")
		var o := smoothstep(0.8, 1.0, _t)
		if o > 0.0:
			draw_texture_rect(_isik, k.grow(-6.0), false, Color(1, 1, 1, o))
			# Başlığın altında, bölüm adının üstünde altın cetvel
			for y: float in [_baslik.position.y + _baslik.size.y + 10.0, _alt.position.y - 12.0]:
				_cizgi(Vector2(k.get_center().x, y), minf(150.0, k.size.x * 0.32), o)
		if s != null and o > 0.0:
			var oran := s.get_size().x / s.get_size().y
			var yer := (_alt.position.y - 12.0) - (_baslik.position.y + _baslik.size.y + 10.0) - 44.0      # iki cetvelin arası
			var boy := Vector2(yer * oran, yer)
			boy *= minf(1.0, minf(k.size.x * (0.27 if oran < 0.6 else 0.46) / boy.x, 1.0))
			if boy.y > 60.0:
				draw_texture_rect(s, Rect2(Vector2(k.get_center().x, (_baslik.position.y + _baslik.size.y + _alt.position.y) * 0.5 - 1.0) - boy * 0.5, boy), false, Color(1, 1, 1, o))


## Ortası baklavalı altın çizgi
func _cizgi(orta: Vector2, yari: float, o: float) -> void:
	var altin := Color(Tema.renk("altin"), o)
	for yon: float in [-1.0, 1.0]:
		draw_line(orta + Vector2(yon * 9.0, 0), orta + Vector2(yon * yari, 0), altin, 1.5, true)
		draw_circle(orta + Vector2(yon * yari, 0), 1.8, altin, true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([orta + Vector2(0, -4.5), orta + Vector2(4.5, 0), orta + Vector2(0, 4.5), orta + Vector2(-4.5, 0)]), altin)


## Kapağın dönüşü: menteseden yatay daralır, uzak kenarı biraz eğilir. c: 1 düz, 0 dik
func _don(x: float, c: float, k: Rect2, egim: float) -> Transform2D:
	var y := k.get_center().y
	var e := (1.0 - c) * 0.10 * egim * (1.0 if _saga else -1.0)
	return Transform2D(Vector2(c, -e), Vector2(0, 1), Vector2(x, y)) * Transform2D(0.0, Vector2(-x, -y))


func _kutu(ci: RID, rol: String, r: Rect2, ayna := false, renk := Color.WHITE) -> void:
	var s := Tema.kutu(rol) as TemaKutu
	var d := TemaKutu.dis
	if ayna:      # Osmanlı cildinin sırtı sağda: kapak resmi (sırtı solda) aynalanır
		TemaKutu.dis = d * Transform2D(Vector2(-1, 0), Vector2(0, 1), Vector2(r.position.x * 2.0 + r.size.x, 0))
	s.renk = renk
	s.draw(ci, r)
	s.renk = Color.WHITE
	TemaKutu.dis = d


func _ust_ciz() -> void:
	if _sayfa.size.x < 10.0:
		return
	# Cilt payı: sayfa sırta doğru kıvrılıp kararır
	var g := 30.0
	if _saga:
		ust.draw_set_transform(Vector2(_sayfa.end.x, _sayfa.position.y), 0.0, Vector2(-1, 1))
	else:
		ust.draw_set_transform(_sayfa.position)
	ust.draw_texture_rect(_golge, Rect2(0, 0, g, _sayfa.size.y), false)
	ust.draw_set_transform(Vector2.ZERO)
	if _t < 0.5:      # kapak daha kalkmadı ya da kalkıyor: dış yüzü görünür
		var k := _sayfa.grow(TASMA)
		var c := cos(_t * PI)
		var x := k.end.x if _saga else k.position.x
		TemaKutu.dis = _don(x, c, k, -1.0)
		_kutu(ust.get_canvas_item(), "menu", k, _saga, Color.WHITE.darkened(0.35 * (1.0 - c)))
		var s := Tema.resim("orta")
		if s != null:
			var b := Tema.boyu("orta")
			RenderingServer.canvas_item_add_set_transform(ust.get_canvas_item(), TemaKutu.dis)
			s.draw_rect(ust.get_canvas_item(), Rect2(k.get_center() - b * 0.5, b), false)
			RenderingServer.canvas_item_add_set_transform(ust.get_canvas_item(), Transform2D.IDENTITY)
		TemaKutu.dis = Transform2D.IDENTITY
