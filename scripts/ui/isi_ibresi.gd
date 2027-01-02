extends Control
## SICAKLIK İBRESİ: ibre yeşilden kırmızıya; sınırdan sonrası tehlike bölgesi. Kızgın namlu, kazan, fırın için; ısıyı bölüm verir.
##   var g := IsiIbresi.new(); hud.add_child(g); g.place_bottom(); g.isi = 0.8; g.kalan = 9
## Ayarlar: baslik (yazı anahtarı; içinde %d varsa kalan yazılır), uyari (tehlike bölgesinin altındaki yazı), sinir (0..1). Varsayılanı top namlusu

const G := preload("res://scripts/ui/gosterge.gd")

var baslik := "UI_20O_ISI"
var uyari := "UI_20O_CATLAR"
var sinir := 0.66
var isi := 1.0
var kalan := 0
var bas := false              # yağ dökülüyor
var _v := 1.0
var _bas := 0.0


func _init() -> void:
	custom_minimum_size = Vector2(440, 84)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Alt kenardan uzaklık: istem kutusu (ekranın ortasının altı) ile söz kutusunun arasına sığar (başlığı "Yağ dök" isteminin içine yazılıyordu)
func place_bottom(above := 190.0) -> void:
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -custom_minimum_size.x * 0.5
	offset_right = custom_minimum_size.x * 0.5
	offset_top = -above - custom_minimum_size.y
	offset_bottom = -above


func _process(delta: float) -> void:
	_v = lerpf(_v, isi, clampf(delta * 10.0, 0.0, 1.0))
	_bas = move_toward(_bas, 1.0 if bas else 0.0, delta * 6.0)
	queue_redraw()


func _draw() -> void:
	var f := get_theme_default_font()
	var teh := smoothstep(sinir - 0.1, 1.0, _v)
	var sars := sin(Time.get_ticks_msec() * 0.05) * 3.0 * teh * (1.0 - _bas)
	var r := Rect2(14 + sars, 40, size.x - 28, 18)
	G.oluk(self, r)
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in 33:
		var u := i / 32.0
		pts.append(Vector2(r.position.x + r.size.x * u, r.get_center().y))
		cols.append(G.YESIL.lerp(G.ALTIN.darkened(0.15), clampf(u / 0.45, 0.0, 1.0)).lerp(G.KIRMIZI, clampf((u - 0.4) / 0.3, 0.0, 1.0)))
	draw_polyline_colors(pts, cols, r.size.y)
	G.bolge(self, r, sinir, 1.0, G.KIRMIZI, teh * (0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.012)))
	G.ibre(self, r, r.position.x + r.size.x * clampf(_v, 0.0, 1.0), G.KREM.lerp(Color("ff6a4a"), teh), teh * 0.5)
	var ust := tr(baslik)
	G.yazi(self, f, Vector2(r.position.x, 24), ust % kalan if "%d" in ust else ust, 19, G.KREM, r.size.x)
	G.yazi(self, f, Vector2(r.position.x + r.size.x * sinir, 80), tr(uyari), 15, Color("ff8a6a"), r.size.x * (1.0 - sinir))
