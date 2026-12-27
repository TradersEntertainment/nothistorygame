extends RefCounted
## Denetçi raporu (7, 14): oda kararır, başlık üstte, metin altında dizilir. Eskiden başlık metnin altında kalıyor, ikisi de lambanın
## ve daktilonun üstünde okunmuyordu.


## elle: harfleri oyuncunun tuşları dizer; değilse kendiliğinden, harf başına `hiz` sn. karart: yazarken odanın karanlığı
## (14'te az: yazı daktilodaki kâğıtta da görünür, yazildi). Okuma payını hud verir
static func yaz(hud: Hud, baslik: String, metin: String, elle := true, hiz := 0.03, karart := 0.6, yazildi := Callable()) -> void:
	var hedef := hud._objective_box      # başlık hedef kutusunun üstüne biniyordu: yazı boyunca gizli
	var hedef_acik := is_instance_valid(hedef) and hedef.visible
	if hedef_acik:
		hedef.visible = false
	await hud.fade_to(karart, 0.4)      # daktilo ve kâğıdı seçilsin
	var vs := hud.get_viewport().get_visible_rect().size
	var b := hud._label(baslik, 24, Color("ffd070"))
	hud._outline(b, 6)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.position = Vector2(vs.x * 0.1, vs.y * 0.24 - 56.0)
	b.size = Vector2(vs.x * 0.8, 36)
	hud.add_child(b)
	var n0 := hud.get_child_count()
	var bitti := [false]
	var dizgi := func() -> void:
		if elle:
			await hud.typewriter_keys(metin)
		else:
			await hud.typewriter(metin, hiz)
		bitti[0] = true
	dizgi.call()
	var l: Label
	for c in hud.get_children().slice(n0):
		if c is Label:
			l = c
			break
	var son := ""
	while not bitti[0]:
		if yazildi.is_valid() and is_instance_valid(l) and l.text != son:
			son = l.text
			yazildi.call(son)
		await hud.get_tree().process_frame
	b.queue_free()
	if hedef_acik and is_instance_valid(hedef) and hud._hedef_ham != "":
		hedef.visible = true
	await hud.fade_to(0.0, 0.4)
