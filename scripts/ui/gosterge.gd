extends RefCounted
## Bütün ibreli göstergelerin (tekme, kürek, denge, top, telsiz) ortak çizimi: pirinç çerçeveli koyu oluk, parlayan yeşil
## pencere, elmas başlı ibre, dış çizgili yazı, tuş rozeti. Her gösterge eskiden kendi düz dikdörtgenlerini çiziyordu.
## Kullanım: const G := preload("res://scripts/ui/gosterge.gd"); G.oluk(self, r); G.bolge(self, r, 0.7, 0.9, G.YESIL, parla)

const KREM := Color("f2e6c9")
const PIRINC := Color("c9a24a")
const YESIL := Color("4fb56a")
const KIRMIZI := Color("d8503a")
const ALTIN := Color("ffd24a")
const GRI := Color("6a665e")


static func kutu(zemin: Color, kenar: Color, yari: int, kal := 2) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = zemin
	sb.border_color = kenar
	sb.set_border_width_all(kal)
	sb.set_corner_radius_all(yari)
	return sb


## Koyu oluk, pirinç kenar, altında yumuşak gölge
static func oluk(ci: CanvasItem, r: Rect2) -> void:
	var k := kutu(Color(0.075, 0.055, 0.04, 0.9), PIRINC.darkened(0.15), int(r.size.y * 0.5) + 5, 2)
	k.shadow_color = Color(0, 0, 0, 0.35)
	k.shadow_size = 7
	ci.draw_style_box(k, r.grow(5))
	for x: float in [r.position.x - 5.0, r.end.x + 5.0]:
		elmas(ci, Vector2(x, r.get_center().y), 6.0, PIRINC)


## Oluğun içindeki renkli bölüm (a-b: 0..1); parla: 0..1 dışına ışık verir
static func bolge(ci: CanvasItem, r: Rect2, a: float, b: float, renk: Color, parla := 0.0) -> void:
	var q := Rect2(r.position + Vector2(r.size.x * a, 0), Vector2(r.size.x * (b - a), r.size.y))
	if q.size.x < 1.0:
		return
	if parla > 0.01:
		ci.draw_style_box(kutu(Color(renk.lightened(0.3), 0.28 * parla), Color(renk.lightened(0.5), 0.9 * parla), 8, 2), q.grow(4.0 + 3.0 * parla))
	ci.draw_style_box(kutu(renk.lightened(0.18 * parla), Color(0, 0, 0, 0), mini(6, int(r.size.y * 0.4)), 0), q)
	ci.draw_rect(Rect2(q.position + Vector2(3, 2), Vector2(maxf(q.size.x - 6.0, 0.0), r.size.y * 0.24)), Color(1, 1, 1, 0.14))


static func elmas(ci: CanvasItem, c: Vector2, r: float, renk: Color) -> void:
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r - 1.5), c + Vector2(r + 1.5, 0), c + Vector2(0, r + 1.5), c + Vector2(-r - 1.5, 0)]), Color(0.05, 0.03, 0.02, 0.85))
	ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -r), c + Vector2(r, 0), c + Vector2(0, r), c + Vector2(-r, 0)]), renk)


## İbre: x piksel; parla basış anında büyür
static func ibre(ci: CanvasItem, r: Rect2, x: float, renk := KREM, parla := 0.0) -> void:
	var u := 7.0 + 4.0 * parla
	var y0 := r.position.y - u
	var y1 := r.end.y + u
	ci.draw_line(Vector2(x, y0), Vector2(x, y1), Color(0.05, 0.03, 0.02, 0.85), 7.0 + 2.0 * parla, true)
	ci.draw_line(Vector2(x, y0), Vector2(x, y1), renk, 3.5 + 2.0 * parla, true)
	elmas(ci, Vector2(x, y0), 6.5 + 3.0 * parla, renk)
	elmas(ci, Vector2(x, y1), 3.5 + 2.0 * parla, renk)


## Basış halkası: t 1 → 0 sönerken büyür
static func halka(ci: CanvasItem, c: Vector2, t: float, renk: Color) -> void:
	if t <= 0.0:
		return
	ci.draw_arc(c, 14.0 + 34.0 * (1.0 - t), 0, TAU, 36, Color(renk, t * 0.9), 2.0 + 3.0 * t, true)


static func yazi(ci: CanvasItem, f: Font, p: Vector2, t: String, boy: int, renk: Color, en := -1.0, hiza := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if en > 0.0:
		boy = sigan(f, t, boy, en)
	ci.draw_string_outline(f, p, t, hiza, en, boy, maxi(6, boy / 3), Color(0.05, 0.03, 0.02, 0.88 * renk.a))
	ci.draw_string(f, p, t, hiza, en, boy, renk)


## Yazı, altında koyu yuvarlak zeminle: açık gökte, kalabalıkta, sis önünde de okunur (26 filmi: "TÜFEKÇİ!" bulutta kayboluyordu)
static func yazi_zemin(ci: CanvasItem, f: Font, p: Vector2, t: String, boy: int, renk: Color, en: float) -> void:
	boy = sigan(f, t, boy, en)
	var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x + boy * 1.1
	var h := boy * 1.5
	ci.draw_style_box(kutu(Color(0.07, 0.045, 0.03, 0.78 * renk.a), Color(renk, 0.5 * renk.a), int(boy * 0.4), 2), Rect2(p + Vector2((en - w) * 0.5, -boy * 0.36 - h * 0.5), Vector2(w, h)))
	yazi(ci, f, p, t, boy, renk, en)


static func sigan(f: Font, t: String, boy: int, en: float) -> int:
	while boy > 11 and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, boy).x > en:
		boy -= 1
	return boy


## Tuş rozeti; bas 0..1: basılıyken altın dolar ve iner
static func tus(ci: CanvasItem, f: Font, c: Vector2, t: String, bas := 0.0) -> void:
	var en := maxf(34.0, f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 18.0)
	var r := Rect2(c - Vector2(en, 34) * 0.5 + Vector2(0, 2.0 * bas), Vector2(en, 34))
	var k := kutu(Color(0.09, 0.06, 0.04, 0.92).lerp(ALTIN, bas * 0.75), PIRINC, 8, 2)
	k.shadow_color = Color(0, 0, 0, 0.4)
	k.shadow_offset = Vector2(0, 2.0 - 2.0 * bas)
	k.shadow_size = 2
	ci.draw_style_box(k, r)
	ci.draw_string(f, r.position + Vector2(0, 24), t, HORIZONTAL_ALIGNMENT_CENTER, en, 19, KREM.lerp(Color("2a1c12"), bas))
