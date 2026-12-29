extends StyleBox
## Resimden kutu: dokuz parçalı doku + kutuya bağlı süs (alem, kartal, mühür, satır gülü). Kutuyu Tema.kutu(rol) verir, elle kurulmaz.
## Aynı kutu bütün düğümlerde paylaşılır: tema değişince Tema içini değiştirir, emit_changed ile açık kutular kendiliğinden yeniden çizilir.
## Süs ayrı düğüm değil: hedef ve kovalama kutularının çocuk sırasına bakan bölümler var, araya düğüm girmez.

static var dis := Transform2D.IDENTITY      # çizim sırasında bütün kutuya binen dönüşüm (menü kapağı açılırken döner); çizen eski hâline getirir

var doku: Texture2D
var olcek := 2.5                 # doku pikseli / ekran birimi
var pay := [0.0, 0.0, 0.0, 0.0]        # dokuz parça payı (doku pikseli): sol, üst, sağ, alt
var tasma := [0.0, 0.0, 0.0, 0.0]      # gölgenin kutudan taşan payı (doku pikseli)
var yatay := RenderingServer.NINE_PATCH_TILE_FIT
var dikey := RenderingServer.NINE_PATCH_TILE_FIT
var ekler: Array = []            # süsler: [doku, kutudaki yer (0..1), kayma (ekran birimi), boy (ekran birimi)]
var renk := Color.WHITE
var duz: StyleBox                # doku yoksa bu çizilir (görsel eksikse oyun bozulmasın)


func _draw(ci: RID, r: Rect2) -> void:
	if doku == null:
		if duz != null:
			duz.draw(ci, r)
	elif r.size.x >= 1.0 and r.size.y >= 1.0:
		var b := doku.get_size()
		var s := (r.size * olcek + Vector2(tasma[0] + tasma[2], tasma[1] + tasma[3]))
		# Kutu iki kenar payının toplamından küçükse köşeler üst üste binmesin: çizim o kadar küçülür
		var k := minf(1.0, minf(s.x / (pay[0] + pay[2] + 2.0), s.y / (pay[1] + pay[3] + 2.0)))
		var o := olcek / k
		s = r.size * o + Vector2(tasma[0] + tasma[2], tasma[1] + tasma[3])
		RenderingServer.canvas_item_add_set_transform(ci, dis * Transform2D(0.0, Vector2.ONE / o, 0.0, r.position - Vector2(tasma[0], tasma[1]) / o))
		RenderingServer.canvas_item_add_nine_patch(ci, Rect2(Vector2.ZERO, s), Rect2(Vector2.ZERO, b), doku.get_rid(), Vector2(pay[0], pay[1]), Vector2(pay[2], pay[3]),
			yatay, dikey, true, renk)
		RenderingServer.canvas_item_add_set_transform(ci, dis)
	for e: Array in ekler:
		(e[0] as Texture2D).draw_rect(ci, Rect2(r.position + r.size * (e[1] as Vector2) + (e[2] as Vector2), e[3]), false, Color(renk, 1.0))
	if dis != Transform2D.IDENTITY:
		RenderingServer.canvas_item_add_set_transform(ci, Transform2D.IDENTITY)
