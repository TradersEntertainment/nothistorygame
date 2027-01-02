class_name BudgetMap
extends Control
## "Bütçe nedeniyle..." sahnesi (GDD §4): pahalı bir yolculuk, eski bir haritada
## kesik çizgili bir okla geçiştirilir.

var progress := 0.0
var title := ""
var from_label := ""
var to_label := ""
var kuzeyden := false      # yol Haliç'in kuzey kıyısından (Kasımpaşa) başlar, Haliç'in ucunu dolanır; yoksa surların içinden

const Tema := preload("res://scripts/ui/tema.gd")
const C_INK := Color("3b2e22")
const C_SEA := Color("8fb4c4")
const C_RED := Color("a8231f")
const ALT := 0.715      # haritanın alt kenarı (ekran payı): altyazı kutusu bunun altında kalır, surun ucu kutunun ardında kalıyordu

var _kagit: StyleBox


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kagit = Tema.kutu("belge")


func _process(_delta: float) -> void:
	queue_redraw()


func _p(x: float, y: float) -> Vector2:
	# Harita koordinatları (0..1) -> ekran
	return Vector2(lerpf(0.13, 0.87, x) * size.x, lerpf(0.15, ALT, y) * size.y)


## Elle çekilmiş mürekkep çizgisi: uçları tutan, arada bir iki piksel titreyen, kalınlığı oynayan çizgi
func _murekkep(n: PackedVector2Array, c: Color, en: float, kapali := false) -> void:
	var say := n.size() if kapali else n.size() - 1
	for i in say:
		var a := n[i]
		var b := n[(i + 1) % n.size()]
		var ad := maxi(1, int(a.distance_to(b) / 14.0))
		var dik := (b - a).orthogonal().normalized()
		var once := a
		for k in range(1, ad + 1):
			var q := a.lerp(b, float(k) / ad)
			if k < ad:
				q += dik * sin(k * 2.3 + i * 4.1 + a.x * 0.05) * 1.3
			draw_line(once, q, c, en * (0.8 + 0.3 * sin(k * 1.7 + i)), true)
			once = q


## Çadır: iki yamaç, direğin ucunda flama
func _cadir(o: Vector2, b: float) -> void:
	draw_colored_polygon(PackedVector2Array([o + Vector2(-b, 0), o + Vector2(0, -b * 1.25), o + Vector2(b, 0)]), Color("efe3c4"))
	_murekkep(PackedVector2Array([o + Vector2(-b, 0), o + Vector2(0, -b * 1.25), o + Vector2(b, 0)]), C_INK, 1.8, true)
	_murekkep(PackedVector2Array([o + Vector2(0, -b * 1.25), o + Vector2(-b * 0.18, 0)]), Color(C_INK, 0.7), 1.3)
	_murekkep(PackedVector2Array([o + Vector2(0, -b * 1.25), o + Vector2(0, -b * 1.7)]), C_INK, 1.5)
	draw_colored_polygon(PackedVector2Array([o + Vector2(0, -b * 1.7), o + Vector2(b * 0.55, -b * 1.56), o + Vector2(0, -b * 1.42)]), C_RED)


## Burç: dişli küçük kule
func _burc(o: Vector2, b: float, dolgu := Color("d9c79c")) -> void:
	var n := PackedVector2Array([o + Vector2(-b, b), o + Vector2(-b, -b), o + Vector2(-b * 0.45, -b), o + Vector2(-b * 0.45, -b * 0.5), o + Vector2(b * 0.45, -b * 0.5),
		o + Vector2(b * 0.45, -b), o + Vector2(b, -b), o + Vector2(b, b)])
	draw_colored_polygon(n, dolgu)
	_murekkep(n, C_INK, 1.8, true)


## Evler ve kubbeler: şehrin içi
func _ev(o: Vector2, b: float) -> void:
	_murekkep(PackedVector2Array([o + Vector2(-b, 0), o + Vector2(-b, -b * 0.8), o + Vector2(0, -b * 1.5), o + Vector2(b, -b * 0.8), o + Vector2(b, 0)]), Color(C_INK, 0.75), 1.4, true)


func _kubbe(o: Vector2, b: float) -> void:
	_murekkep(PackedVector2Array([o + Vector2(-b * 1.5, 0), o + Vector2(-b * 1.5, -b * 0.7), o + Vector2(b * 1.5, -b * 0.7), o + Vector2(b * 1.5, 0)]), C_INK, 1.6, true)
	draw_arc(o + Vector2(0, -b * 0.7), b, PI, TAU, 16, C_INK, 1.8, true)
	_murekkep(PackedVector2Array([o + Vector2(0, -b * 1.7), o + Vector2(0, -b * 2.15)]), C_INK, 1.4)
	_murekkep(PackedVector2Array([o + Vector2(-b * 0.2, -b * 1.98), o + Vector2(b * 0.2, -b * 1.98)]), C_INK, 1.4)


func _draw() -> void:
	var font := Tema.yazi()
	draw_rect(Rect2(Vector2.ZERO, size), Color("201a14"))
	_kagit.draw(get_canvas_item(), Rect2(_p(0, 0), _p(1, 1) - _p(0, 0)).grow_individual(34, 22, 34, 20))
	# Haliç (batıda biten kıvrık bir deniz kolu) ve Boğaz
	var kuzey := PackedVector2Array([_p(0.12, 0.655), _p(0.2, 0.585), _p(0.31, 0.495), _p(0.42, 0.42), _p(0.52, 0.375), _p(0.62, 0.36), _p(0.72, 0.37), _p(0.8, 0.4), _p(0.9, 0.44), _p(1.0, 0.5)])
	var guney := PackedVector2Array([_p(1.0, 0.62), _p(0.9, 0.57), _p(0.8, 0.52), _p(0.71, 0.49), _p(0.62, 0.48), _p(0.53, 0.5), _p(0.44, 0.54), _p(0.33, 0.61), _p(0.22, 0.68), _p(0.14, 0.7)])
	draw_colored_polygon(kuzey + guney, Color(C_SEA, 0.8))
	# kıyı taraması: suya doğru sönen iki ince çizgi, arada küçük dalgalar
	for k in 2:
		for kiyi: PackedVector2Array in [kuzey, guney]:
			var n := PackedVector2Array()
			for q in kiyi:
				n.append(q + Vector2(0, (5.0 + 5.0 * k) * (1.0 if kiyi == kuzey else -1.0)))
			_murekkep(n.slice(1, n.size() - 1), Color(C_INK, 0.3 - 0.13 * k), 1.2)
	_murekkep(kuzey, C_INK, 2.2)
	_murekkep(guney, C_INK, 2.2)
	_murekkep(PackedVector2Array([guney[-1], kuzey[0]]), C_INK, 2.2)
	for d: Vector2 in [Vector2(0.37, 0.52), Vector2(0.49, 0.44), Vector2(0.58, 0.42), Vector2(0.7, 0.44), Vector2(0.79, 0.465), Vector2(0.93, 0.53)]:
		for yan: float in [-5.0, 5.0]:
			draw_arc(_p(d.x, d.y) + Vector2(yan, 0), 5.0, PI, TAU, 8, Color(C_INK, 0.45), 1.3, true)
	# Kuzeyin tepeleri
	for d: Vector3 in [Vector3(0.24, 0.3, 30), Vector3(0.3, 0.26, 22), Vector3(0.82, 0.2, 26), Vector3(0.88, 0.24, 34)]:
		draw_arc(_p(d.x, d.y), d.z, PI * 1.12, PI * 1.9, 14, Color(C_INK, 0.4), 1.6, true)
	# Şehir surları: batıda kara suru (Marmara'dan Haliç'e), sonra Haliç boyunca. Ordugâh kara surunun dışında (batısında)
	# kalır; eskiden Haliç'in güneyindeki tek çizginin içinde, şehrin ortasındaydı
	var walls := PackedVector2Array([_p(0.35, 1.0), _p(0.33, 0.87), _p(0.3, 0.72), _p(0.45, 0.62), _p(0.62, 0.58), _p(0.82, 0.62), _p(0.95, 0.72)])
	_murekkep(walls, C_INK, 4.0)
	for i in walls.size() - 1:
		for k in 3:
			_burc(walls[i].lerp(walls[i + 1], k / 3.0), 7.0 if k == 0 else 4.5)
	_burc(walls[-1], 7.0)
	_kubbe(_p(0.84, 0.86), 15.0)
	for d: Vector2 in [Vector2(0.69, 0.74), Vector2(0.73, 0.79), Vector2(0.77, 0.73), Vector2(0.72, 0.93), Vector2(0.64, 0.95), Vector2(0.91, 0.84), Vector2(0.78, 0.96), Vector2(0.57, 0.7)]:
		_ev(_p(d.x, d.y), 7.0)
	if kuzeyden:      # öbüründe başlangıcın adı zaten şehir: iki kez yazılıyordu
		draw_string(font, _p(0.42, 0.86), "Konstantinopolis", HORIZONTAL_ALIGNMENT_LEFT, -1, 24, C_INK)
	# Galata: surlu kasaba, tepesinde kulesi
	_burc(_p(0.675, 0.27), 6.0)
	_burc(_p(0.745, 0.29), 6.0)
	_murekkep(PackedVector2Array([_p(0.675, 0.27), _p(0.705, 0.2), _p(0.745, 0.29)]), C_INK, 2.4)
	_burc(_p(0.705, 0.185), 9.0)
	draw_string(font, _p(0.69, 0.1), "Galata", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, C_INK)
	# Ordugâhın çadırları
	for d: Vector3 in [Vector3(0.04, 0.86, 13), Vector3(0.105, 0.9, 16), Vector3(0.17, 0.86, 12), Vector3(0.21, 0.93, 13)] if kuzeyden else [Vector3(0.03, 0.9, 13), Vector3(0.1, 0.95, 16), Vector3(0.17, 0.9, 12)]:
		_cadir(_p(d.x, d.y), d.z)
	# Kesik çizgili ok
	# Başlangıç surların içinde (Haliç'in güneyi; Galata tarafından çıkıyor gibi çiziliyordu)
	var a := _p(0.45, 0.33) if kuzeyden else _p(0.5, 0.72)
	var b := _p(0.07, 0.71) if kuzeyden else _p(0.1, 0.78)
	var ctrl := _p(-0.12, 0.48) if kuzeyden else _p(0.3, 0.9)
	var steps := 40
	var shown := int(steps * clampf(progress, 0.0, 1.0))
	var prev := a
	for i in range(1, shown + 1):
		var t := float(i) / steps
		var q := a.lerp(ctrl, t).lerp(ctrl.lerp(b, t), t)
		if i % 2 == 0:
			draw_line(prev, q, C_RED, 4.5, true)
		prev = q
	if progress >= 1.0:
		var dir := (b - ctrl).normalized()
		var side := Vector2(-dir.y, dir.x)
		draw_colored_polygon(PackedVector2Array([b + dir * 14, b - dir * 12 + side * 12, b - dir * 12 - side * 12]), C_RED)
	draw_circle(a, 7.0, C_RED, true, -1.0, true)
	draw_string(font, a + Vector2(14, -10), from_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, C_RED)
	# Yazı yolun geldiği yanın karşısında durur (kesik çizgi harflerin üstünden geçiyordu)
	draw_string(font, _p(0.01, 0.995) if kuzeyden else b + Vector2(-60, -17), to_label, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, C_RED)
	draw_string(Tema.yazi("baslik"), Vector2(0, size.y * 0.085), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, 28, Color("f2e6c9"))
