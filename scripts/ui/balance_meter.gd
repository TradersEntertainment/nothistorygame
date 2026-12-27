class_name BalanceMeter
extends Control
## Zincirde denge: ibre ortada kalmalı. Kenarlara yaklaştıkça kırmızılaşır.
## value: -1 (sol) .. 1 (sağ). |value| >= 1 düşüş demektir.

const G := preload("res://scripts/ui/gosterge.gd")

var value := 0.0
var label_text := ""
## Çubuğun iki ucunda sola ve sağa çeken tuşlar (A/D ile sürülen göstergelerde açılır; E ya da Space ile sürülende
## kapalı kalır: 35o fren ipi, 34o krank)
var show_keys := false
## Kabul edilen aralık (|value| <= win) kesin yeşil bantla çizilir ("yeşilde E" denen işte: 33o vinci); 0: yumuşak geçiş
var win := 0.0
## Rüzgârın yönü ve gücü (-1..1): çubuğun altında o yöne akan oklar (24). 0: çizilmez
var ruzgar := 0.0
## KENARA GİTTİKÇE HIZLANAN DENGE (yurut): ibre ortadan ne kadar uzaksa o kadar hızlı kaçar, tuşa basmayan düşer. Kaçış payı
## olmayan göstergelerde ibre kendi salınımında kalıyor, hiçbir tuşa basmadan geçiliyordu (31o kiriş, 38o küpeşte).
##   if olcer.yurut(sin(t * 2.1) * 0.5, Input.get_axis("move_left", "move_right"), delta): dus()
## kacis: ortadan uzaklığın çarpanı (39o damında 0,4; 0: eskisi gibi düz) · guc: tuşun çekişi. Döner: ibre uca vardı mı.
## Ayarı oynamadan denemek için BalanceMeter.olc(itki(t), kacis, guc) → [tuşsuz kaç sn'de düşer, tuşla ibre en çok nereye gider]
var kacis := 0.4
var guc := 1.4


func yurut(itki: float, tus: float, delta: float) -> bool:
	value = adim(value, itki, tus, delta, kacis, guc)
	return absf(value) >= 1.0


## Göstergesi olmayan ya da değeri kendi tutan bölüm için aynı hesap
static func adim(v: float, itki: float, tus: float, delta: float, p_kacis := 0.4, p_guc := 1.4) -> float:
	return v + (itki + v * p_kacis + tus * p_guc) * delta


static func olc(itki: Callable, p_kacis := 0.4, p_guc := 1.4, en_cok := 60.0) -> Array:
	var dt := 1.0 / 60.0
	var v := 0.0
	var t := 0.0
	while t < en_cok and absf(v) < 1.0:
		v = adim(v, itki.call(t), 0.0, dt, p_kacis, p_guc)
		t += dt
	var dustu := t if absf(v) >= 1.0 else INF
	v = 0.0
	t = 0.0
	var uc := 0.0
	while t < en_cok and absf(v) < 1.0:      # botların tuşu: 0,1'i geçince ters yöne 0,9
		v = adim(v, itki.call(t), -signf(v) * 0.9 if absf(v) > 0.1 else 0.0, dt, p_kacis, p_guc)
		uc = maxf(uc, absf(v))
		t += dt
	return [dustu, uc]


## Gidip gelen ibre (vuruş anı: 32o çivi, tüfeğin harbisi): kenarda düşme uyarısı yok, çubuk titremez, uçlar kızarmaz
var vurus := false
var _isik := 0.0
var _isik_iyi := false
var _isik_v := 0.0


## Basıldı: ibrenin yerinde halka parlar (iyi yeşil, kötü kırmızı)
func vur(iyi: bool) -> void:
	_isik = 1.0
	_isik_iyi = iyi
	_isik_v = clampf(value, -1.0, 1.0)


func _init() -> void:
	custom_minimum_size = Vector2(420, 70)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


var _uyari := 0.0          # kenara yaklaşınca nabız


func _process(delta: float) -> void:
	_uyari = 0.0 if vurus else move_toward(_uyari, clampf((absf(value) - 0.55) / 0.35, 0.0, 1.0), delta * 4.0)
	_isik = maxf(0.0, _isik - delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var w := size.x
	# Kenarda ibre düşmek üzereyken çubuk titrer
	var sars := sin(Time.get_ticks_msec() * 0.045) * 2.5 * _uyari
	var bar := Rect2(8 + sars, 38, w - 16, 16)
	G.oluk(self, bar)
	var n := 40
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for i in n + 1:
		var f := float(i) / n * 2.0 - 1.0
		pts.append(Vector2(bar.position.x + bar.size.x * i / n, bar.get_center().y))
		var k := 0.0 if vurus else clampf(absf(f) * 1.3 - 0.2, 0.0, 1.0)
		cols.append(G.YESIL.lerp(G.KIRMIZI, k) if win <= 0.0 else G.ALTIN.darkened(0.35).lerp(G.KIRMIZI, k))
	draw_polyline_colors(pts, cols, bar.size.y)
	if win > 0.0:
		G.bolge(self, bar, 0.5 - win * 0.5, 0.5 + win * 0.5, G.YESIL, clampf(1.0 - absf(value) / 0.6, 0.0, 1.0) * 0.7 if vurus else 0.0)
	draw_line(bar.position + Vector2(4, 4), bar.position + Vector2(bar.size.x - 4, 4), Color(1, 1, 1, 0.16), 3.0)
	draw_line(Vector2(bar.get_center().x, bar.position.y - 4), Vector2(bar.get_center().x, bar.end.y + 4), Color(1, 1, 1, 0.7), 2.0)
	if absf(ruzgar) > 0.12:
		var yon := signf(ruzgar)
		var kay := fmod(Time.get_ticks_msec() * 0.05, 18.0)
		for i in 1 + int(ceilf(clampf(absf(ruzgar), 0.0, 1.0) * 4.0)):
			var ox := bar.get_center().x + yon * (18.0 + i * 18.0 + kay)
			draw_polyline(PackedVector2Array([Vector2(ox - yon * 5.0, bar.end.y + 7.0), Vector2(ox, bar.end.y + 13.0), Vector2(ox - yon * 5.0, bar.end.y + 19.0)]),
				Color(0.75, 0.88, 1.0, clampf(absf(ruzgar) * 1.2, 0.25, 0.95)), 3.0, true)
	var v := clampf(value, -1.0, 1.0)
	G.ibre(self, bar, bar.position.x + bar.size.x * (v * 0.5 + 0.5), G.KREM.lerp(Color("ff6a4a"), _uyari * (0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.02))), _uyari * 0.6)
	if _isik > 0.0:
		G.halka(self, Vector2(bar.position.x + bar.size.x * (_isik_v * 0.5 + 0.5), bar.get_center().y), _isik, G.YESIL.lightened(0.35) if _isik_iyi else Color("ff6a4a"))
	# Uçlarda tuşlar: A ibreyi sola, D sağa çeker (bütün denge bölümlerinde aynı yön). İbre kaçarken öbür tuş parlar
	if show_keys:
		var kl := "◀" if GameState.pad else GameState.key_name("move_left")
		var kr := "▶" if GameState.pad else GameState.key_name("move_right")
		G.tus(self, font, Vector2(-24, bar.get_center().y), kl, clampf(v * 1.6 - 0.35, 0.0, 1.0))
		G.tus(self, font, Vector2(w + 24, bar.get_center().y), kr, clampf(-v * 1.6 - 0.35, 0.0, 1.0))
	if label_text != "":
		G.yazi_zemin(self, font, Vector2(-80, 18), GameState.pad_text(label_text), 20, G.ALTIN, w + 160.0)       # kolda tuş adları kol düğmesiyle


## Ekranın alt ortasına, konuşma kutusunun üstüne yerleşir (çapa + kenar boşlukları; `position` ile verilince çapaya
## göre değil ekranın sol üstüne göre konuyordu: gösterge ekranın dışında kalıyordu)
func place_bottom(above := 330.0) -> void:
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -custom_minimum_size.x * 0.5
	offset_right = custom_minimum_size.x * 0.5
	offset_top = -above - custom_minimum_size.y
	offset_bottom = -above
