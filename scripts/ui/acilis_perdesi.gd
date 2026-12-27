extends CanvasLayer
## AÇILIŞ PERDESİ: motorun açılış resminin (project.godot boot_splash) aynısı, aynı yerde; üstünde dönen çark ve ilerleme çizgisi.
## Oyuncu açılış resmi hiç değişmeden canlandığını görür. boot.gd kurar, menünün betikleri iş parçacığında gelince soldurur.
##   var p := AcilisPerdesi.new(); add_child(p); p.pay = 0.4; await p.sol()

const RESIM := "res://assets/art/acilis/acilis.png"
const ZEMIN := Color(0.02, 0.018, 0.035, 1.0)      # project.godot boot_splash/bg_color
const ALTIN := Color("d9b45a")
const BOY := Vector2(1920.0, 1080.0)
const CARK := Vector2(960.0, 938.0)                # resimdeki "Yükleniyor" yazısının üstünde
const CIZGI := Rect2(800.0, 1030.0, 320.0, 3.0)    # yazının altında

var pay := 0.0
var _gor := 0.0
var _t := 0.0
var _kok: Control
var _ust: Control


func _init() -> void:
	layer = 119
	process_mode = Node.PROCESS_MODE_ALWAYS
	_kok = Control.new()
	_kok.set_anchors_preset(Control.PRESET_FULL_RECT)
	_kok.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_kok)
	var z := ColorRect.new()
	z.color = ZEMIN
	z.set_anchors_preset(Control.PRESET_FULL_RECT)
	z.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kok.add_child(z)
	if ResourceLoader.exists(RESIM):
		var r := TextureRect.new()
		r.texture = load(RESIM)
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED      # motor da böyle ortalar
		r.set_anchors_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_kok.add_child(r)
	_ust = Control.new()
	_ust.set_anchors_preset(Control.PRESET_FULL_RECT)
	_ust.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ust.draw.connect(_ciz)
	_kok.add_child(_ust)


func _process(d: float) -> void:
	_t += minf(d, 0.05)
	_gor = lerpf(_gor, clampf(pay, 0.0, 1.0), minf(1.0, d * 6.0))
	_ust.queue_redraw()


func _ciz() -> void:
	var s := _ust.size
	var k := minf(s.x / BOY.x, s.y / BOY.y)
	var o := (s - BOY * k) * 0.5
	var c := o + CARK * k
	var r := 15.0 * k
	var a := clampf(_t * 3.0, 0.0, 1.0)      # resmin üstünde birden belirmesin
	_ust.draw_arc(c, r, 0.0, TAU, 40, Color(1, 1, 1, 0.12 * a), 3.0 * k, true)
	_ust.draw_arc(c, r, _t * 4.0, _t * 4.0 + PI * 0.7, 24, Color(ALTIN, a), 3.0 * k, true)
	var h := -_t * 1.3
	_ust.draw_line(c, c + Vector2(cos(h), sin(h)) * r * 0.55, Color(1, 1, 1, 0.7 * a), 2.0 * k, true)
	_ust.draw_circle(c, 2.5 * k, Color(ALTIN, a))
	var y := Rect2(o + CIZGI.position * k, CIZGI.size * k)
	_ust.draw_rect(y, Color(1, 1, 1, 0.12 * a))
	_ust.draw_rect(Rect2(y.position, Vector2(y.size.x * _gor, y.size.y)), Color(ALTIN, a))


## Yumuşakça kalkar ve silinir
func sol(sn := 0.35) -> void:
	var tw := create_tween()
	tw.tween_property(_kok, "modulate:a", 0.0, sn)
	await tw.finished
	queue_free()
