extends Control
## ŞÜPHE GÖZÜ: nöbetçilerin Tolga'ya ne kadar taktığını gösteren küçük göz (yazısız). Şüphe 0 iken görünmez, çizilmez.
## Arayüz: goster(deger 0..1, kademe 0..5, gizli) — kademe yer_kurali.gd'nin kademesi; gizli: Tolga saklanıyor (göz yarı kapalı).

const G := preload("res://scripts/ui/gosterge.gd")

var _v := -1.0
var _k := -1
var _g := false


func _init() -> void:
	name = "KuskuGozu"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(72, 44)
	visible = false


func goster(v: float, kademe: int, gizli := false) -> void:
	var ac := v > 0.02 or gizli
	if ac != visible:
		visible = ac
	if not ac:
		return
	_yerles()
	if absf(v - _v) < 0.012 and kademe == _k and gizli == _g:
		return
	_v = v
	_k = kademe
	_g = gizli
	queue_redraw()


## Üstte ortada ("Elde: …" satırının üstünde); kovalama çubuğu açıkken onun soluna geçer (yazısının üstüne biniyordu)
func _yerles() -> void:
	var y := Vector2(get_viewport_rect().size.x * 0.5 - size.x * 0.5, 42.0)
	var c := get_parent().get("_chase_box") as Control
	if c != null and c.visible:
		y = c.position + Vector2(-size.x - 12.0, (c.size.y - size.y) * 0.5)
	if y != position:
		position = y


func _draw() -> void:
	var c := size * 0.5
	var renk := G.KREM if _k <= 1 else (G.ALTIN if _k == 2 or _k == 5 else (G.PIRINC if _k == 3 else G.KIRMIZI))
	if _k == 0:
		renk = G.KREM.lerp(G.GRI, 0.35)
	# Göz kapakları: şüphe arttıkça açılır; saklanırken neredeyse kapalı
	var ac := 4.0 if _g else lerpf(6.0, 15.0, clampf(_v, 0.0, 1.0))
	var ust := PackedVector2Array()
	var alt := PackedVector2Array()
	for i in 17:
		var t := i / 16.0
		var y := sin(t * PI) * ac
		ust.append(c + Vector2((t - 0.5) * 52.0, -y))
		alt.append(c + Vector2((t - 0.5) * 52.0, y))
	var ic := ust.duplicate()
	for i in range(15, 0, -1):
		ic.append(alt[i])
	draw_colored_polygon(ic, Color(0.075, 0.055, 0.04, 0.72))
	for l: PackedVector2Array in [ust, alt]:
		draw_polyline(l, Color(0.05, 0.03, 0.02, 0.85), 6.0, true)
	for l: PackedVector2Array in [ust, alt]:
		draw_polyline(l, renk, 2.6, true)
	var r := minf(ac * 0.72, 9.5)
	draw_circle(c, r, renk)
	draw_circle(c, r * 0.45, Color(0.05, 0.03, 0.02, 0.95))
	# Doluluk: gözün altında ince yay
	if not _g and _v > 0.02:
		draw_arc(c + Vector2(0, -26), 46.0, PI * 0.5 + 0.62 - 1.24 * clampf(_v, 0.0, 1.0), PI * 0.5 + 0.62, 20, renk, 3.0, true)
