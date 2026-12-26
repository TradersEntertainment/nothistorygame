extends RefCounted
## Denetçi raporu (7, 14): oda kararır, başlık üstte, metin altında dizilir. Eskiden başlık metnin altında kalıyor, ikisi de lambanın
## ve daktilonun üstünde okunmuyordu.


## elle: harfleri oyuncunun tuşları dizer; değilse kendiliğinden, harf başına `hiz` sn. karart: yazarken odanın karanlığı
## (14'te az: yazı daktilodaki kâğıtta da görünür, hud.dizildi). Okuma payını hud verir
static func yaz(hud: Hud, baslik: String, metin: String, elle := true, hiz := 0.03, karart := 0.6) -> void:
	await hud.fade_to(karart, 0.4)      # daktilo ve kâğıdı seçilsin
	var vs := hud.get_viewport().get_visible_rect().size
	var b := hud._label(baslik, 24, Color("ffd070"))
	hud._outline(b, 6)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.position = Vector2(vs.x * 0.1, vs.y * 0.24 - 56.0)
	b.size = Vector2(vs.x * 0.8, 36)
	hud.add_child(b)
	if elle:
		await hud.typewriter_keys(metin)
	else:
		await hud.typewriter(metin, hiz)
	b.queue_free()
	await hud.fade_to(0.0, 0.4)
