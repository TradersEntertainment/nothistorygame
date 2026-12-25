class_name RadioTuner
extends Control
## Telsiz frekansı: A/D ile kadranı çevir, sinyal güçlenince E'yi basılı tutup kilitle.
## Süre çubuğu azalır (⏱). Hedef frekans gizlidir; parazit ve sinyal çubukları ipucu verir.

const G := preload("res://scripts/ui/gosterge.gd")

var freq := 96.0              # 88..108 MHz
var target := 101.3
var lock := 0.0               # 0..1 (E basılı tutuldukça dolar)
var time_left := 1.0          # 0..1
var label_text := ""
var hint_text := ""
var _t := 0.0


func _init() -> void:
	add_to_group("is_olcer")      # telsizde konuşma sürerken E basılı tutulur: o basış altyazıyı geçmesin (tus_sahibi.gd)
	custom_minimum_size = Vector2(520, 206)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func strength() -> float:
	return clampf(1.0 - absf(freq - target) / 3.0, 0.0, 1.0)


var _hiss_t := 0.0

func _process(delta: float) -> void:
	_t += delta
	# Parazit hışırtısı: sinyal güçlendikçe kısılır (kadran sessiz dönüyordu)
	_hiss_t -= delta
	if _hiss_t <= 0.0 and visible and not get_tree().paused:
		_hiss_t = 0.45
		var s := strength()
		if s < 0.95:
			Audio.sfx("radio_static", lerpf(-16.0, -32.0, s), randf_range(0.85, 1.15))
	queue_redraw()


func _draw() -> void:
	# Oyunun yazı tipi (yedek yazı tipinde kesme işareti yoktu: "E'yi" → "Eyi")
	var font: Font = get_theme_default_font() if get_theme_default_font() else ThemeDB.fallback_font
	var w := size.x
	var kg := G.kutu(Color(0.06, 0.07, 0.1, 0.92), Color("6ff2c8").lerp(G.ALTIN, strength() * strength()), 12, 2)
	kg.shadow_color = Color(0, 0, 0, 0.4)
	kg.shadow_size = 8
	draw_style_box(kg, Rect2(0, 0, w, size.y))
	if label_text != "":
		draw_string(font, Vector2(16, 28), label_text, HORIZONTAL_ALIGNMENT_LEFT, w - 32.0, G.sigan(font, label_text, 18, w - 32.0), Color("6ff2c8"))
	# Kadran
	var dial := Rect2(16, 44, w - 32, 44)
	draw_style_box(G.kutu(Color("1a2420"), Color(1, 1, 1, 0.12), 6, 1), dial)
	for i in 21:
		var x := dial.position.x + dial.size.x * i / 20.0
		var major := i % 5 == 0
		draw_line(Vector2(x, dial.end.y), Vector2(x, dial.end.y - (16 if major else 8)), Color(1, 1, 1, 0.6), 2.0)
		if major:
			draw_string(font, Vector2(x - 12, dial.position.y + 16), "%d" % (88 + i), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.7))
	var fx := dial.position.x + dial.size.x * (freq - 88.0) / 20.0
	if strength() > 0.0:      # istasyona yaklaşınca ibre ışır
		draw_line(Vector2(fx, dial.position.y + 2), Vector2(fx, dial.end.y - 2), Color(G.ALTIN, 0.45 * strength()), 16.0, true)
	draw_line(Vector2(fx, dial.position.y - 4), Vector2(fx, dial.end.y + 4), Color("ff5a4a").lerp(G.ALTIN, strength()), 3.5, true)
	G.elmas(self, Vector2(fx, dial.position.y - 4), 5.0, Color("ff5a4a").lerp(G.ALTIN, strength()))
	# Frekans alt sağda (başlığın üstüne biniyordu)
	draw_string(font, Vector2(w - 130, 168), "%.1f MHz" % freq, HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color.WHITE)
	# Sinyal: parazit dalgası sinyal güçlendikçe düzleşir
	var s := strength()
	var wave := PackedVector2Array()
	for i in 60:
		var x := 16.0 + (w * 0.55) * i / 59.0
		var noise := sin(_t * 40.0 + i * 1.7) * sin(i * 0.9 + _t * 7.0) * (1.0 - s) * 14.0
		var sig := sin(i * 0.35 + _t * 6.0) * s * 12.0
		wave.append(Vector2(x, 120.0 + noise + sig))
	draw_polyline(wave, Color("6ff2c8").lerp(Color("ffd60a"), s), 2.0)
	for i in 5:
		var on := s > (i + 1) / 5.5
		draw_rect(Rect2(w * 0.62 + i * 20, 134 - i * 8, 14, 10 + i * 8), Color("6ff2c8") if on else Color(1, 1, 1, 0.12))
	# Kilit ve süre
	# Kilit: E basılı tutuldukça dolan halka
	var kc := Vector2(w * 0.62 + 156, 118)
	draw_arc(kc, 17.0, 0, TAU, 40, Color(1, 1, 1, 0.14), 6.0, true)
	if lock > 0.0:
		draw_arc(kc, 17.0, -PI * 0.5, -PI * 0.5 + TAU * lock, 40, G.ALTIN, 6.0, true)
	draw_string(font, kc + Vector2(-20, 7), GameState.pad_text("E"), HORIZONTAL_ALIGNMENT_CENTER, 40, 18, Color(1, 1, 1, 0.5 + 0.5 * s))
	var az := time_left < 0.25
	draw_rect(Rect2(10, size.y - 7, (w - 20) * clampf(time_left, 0.0, 1.0), 4), Color("ff5a4a") if not az or fmod(_t, 0.4) < 0.2 else G.ALTIN)
	if hint_text != "":
		var ipucu := GameState.pad_text(hint_text)      # halkadaki harfle aynı: atanmış tuş
		draw_string(font, Vector2(16, size.y - 16), ipucu, HORIZONTAL_ALIGNMENT_LEFT, w - 32.0, G.sigan(font, ipucu, 16, w - 32.0), Color(1, 1, 1, 0.85))
