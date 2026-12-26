class_name KickMeter
extends Control
## Tekme gücü çubuğu: imleç gidip gelir, oyuncu yeşil bölgede basar.
## Sol: zayıf (gri), orta-sağ: tam (yeşil), en sağ: fazla sert (kırmızı).

const G := preload("res://scripts/ui/gosterge.gd")
const WEAK_END := 0.55
const SWEET_END := 0.85

var value := 0.0          # imleç konumu 0..1
var label_text := ""
var flash := 0.0          # basıldığında imleç parlar


func _init() -> void:
	custom_minimum_size = Vector2(420, 74)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func zone(v: float) -> String:
	if v < WEAK_END:
		return "weak"
	if v < SWEET_END:
		return "sweet"
	return "strong"


func _process(delta: float) -> void:
	flash = maxf(0.0, flash - delta * 3.0)
	queue_redraw()


func _draw() -> void:
	var font := get_theme_default_font()
	var w := size.x
	var bar := Rect2(8, 34, w - 16, 20)
	var v := clampf(value, 0.0, 1.0)
	var z := zone(v)
	G.oluk(self, bar)
	G.bolge(self, bar, 0.0, WEAK_END, G.GRI)
	G.bolge(self, bar, SWEET_END, 1.0, G.KIRMIZI)
	# Yeşil bölge ibre yaklaştıkça ışır: basılacak an gözle beklenir
	var orta := (WEAK_END + SWEET_END) * 0.5
	G.bolge(self, bar, WEAK_END, SWEET_END, G.YESIL, maxf(flash if z == "sweet" else 0.0, clampf(1.0 - absf(v - orta) / 0.3, 0.0, 1.0) * 0.7))
	var c: Color = {"weak": Color("b8b2a4"), "sweet": G.YESIL.lightened(0.35), "strong": Color("ff7a5a")}[z]
	var x := bar.position.x + bar.size.x * v
	G.ibre(self, bar, x, G.KREM.lerp(c, flash), flash)
	G.halka(self, Vector2(x, bar.get_center().y), flash, c)
	if label_text != "":
		# Kolda tekme RT'dir ("F / SOL TIK" yazıp duruyordu)
		var yz := label_text.replace("F / SOL TIK", "RT").replace("F / LEFT CLICK", "RT") if GameState.pad else label_text
		G.yazi_zemin(self, font, Vector2(-60, 18), GameState.pad_text(yz), 22, G.ALTIN, w + 120.0)
