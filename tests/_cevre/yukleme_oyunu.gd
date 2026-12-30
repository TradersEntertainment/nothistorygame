extends Node
## Yükleme oyununun kareleri: bekleme, soru, doğru, yanlış, İngilizce ve kurulum ortasında (nabız) tuşla cevap → kare/yuk_oyun_*.jpg

func _ready() -> void:
	var ls := LoadingScreen.new("res://scenes/chapter12b.tscn")
	add_child(ls)
	ls.set_progress(0.5)
	while ls._oyun._t < 2.0:      # kart belirene dek
		await get_tree().process_frame
	await _al("soru")
	var o: Variant = ls._oyun
	var q: Array = o.SORULAR[o._s]
	_bas(KEY_A if q[0] else KEY_D)
	await _sn(0.6)
	print("YUKOYUN dogru puan=%d sorulan=%d" % [o.puan, o.sorulan])
	await _al("dogru")
	await _sn(5.4)
	q = o.SORULAR[o._s]
	_bas(KEY_D if q[0] else KEY_A)
	await _sn(0.6)
	print("YUKOYUN yanlis puan=%d sorulan=%d" % [o.puan, o.sorulan])
	await _al("yanlis")
	TranslationServer.set_locale("en")
	await _sn(5.4)
	await _al("en")
	# Kurulum ortası: ağaç 1,5 sn işlemez, yalnız nabız; tuş yine alınmalı
	LoadingScreen.kurulum_basla("deneme")
	var n: int = o.sorulan
	var t := Time.get_ticks_msec()
	var basildi := false
	while Time.get_ticks_msec() - t < 1500:
		if not basildi and Time.get_ticks_msec() - t > 500:
			basildi = true
			_bas(KEY_A)
		LoadingScreen.nabiz("deneme")
		OS.delay_msec(5)
	LoadingScreen.kurulum_bitir()
	print("YUKOYUN nabizda_tus=%s" % (o.sorulan == n + 1))
	await _al("nabiz")
	ls.queue_free()
	await _sn(0.2)
	print("YUKOYUN bitti bagli=%d" % get_tree().root.window_input.get_connections().size())
	get_tree().quit()


func _bas(k: Key) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = true
	get_tree().root.window_input.emit(e)


func _sn(s: float) -> void:
	var son := Time.get_ticks_msec() + int(s * 1000.0)      # ilk uzun kare zamanlayıcıyı bitirmesin
	while Time.get_ticks_msec() < son:
		await get_tree().process_frame


func _al(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/yuk_oyun_%s.jpg" % ad)
