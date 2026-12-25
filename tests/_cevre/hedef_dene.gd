extends Node
## Vaka Dosyası hedef kutusu, gerçek sahnelerde (geçici kullanıcı klasöründe): 9 yanlış kararla biter → "Bölümü yeniden oyna"
## → adım yine yazar → 10l'de yalnız final → "Bölümler"den 9'a dönülür → adım yine yazar. Kareler kare/kapak/hedef_*.jpg
##   ET=hedef SURE=600 bash kapak.sh 9 --bekle=6 --adet=0 --kodbekle=560 --kod='var t = load("res://tests/_cevre/hedef_dene.gd").new()|ch.get_tree().root.add_child(t)|t.kos(ch)'

var iyi := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _bak(ad: String, kosul: bool, ek: Variant = "") -> void:
	print("HEDEF %s %s | %s" % ["ok" if kosul else "HATA", ad, ek])
	iyi = iyi and kosul


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, true, false, true).timeout


## Yeni sahnenin (eskisi değil) kutusundaki yazı; "" = süre doldu
func _kutu(eski: int, ad: String, sahne: String) -> String:
	var bas := tr("UI_RV_GOAL").get_slice("%s", 0)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 170000:
		var sc := get_tree().current_scene
		if sc != null and sc.get_instance_id() != eski and sc.scene_file_path.get_file() == sahne + ".tscn" and sc.get("hud") != null:
			for l: Label in sc.hud.find_children("*", "Label", true, false):
				if l.text.begins_with(bas) and (l.get_parent() as Control).modulate.a > 0.95:
					await _bekle(1.5)
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/hedef_%s.jpg" % ad, 0.92)
					return l.text
		await get_tree().process_frame
	return ""


func kos(ch: Node) -> void:
	if not "oyun_gecici" in ProjectSettings.globalize_path("user://"):
		print("HEDEF HATA geçici kullanıcı klasörü değil, durdu")
		get_tree().quit(1)
		return
	get_tree().current_scene = ch
	# Vaka Dosyası'ndaki düğmenin yaptığı: finalin kartındaki adım yazısı
	var f := FinalReview.new()
	var adim: String = f._step_text({"ch": 9, "ok": ["9.2"]})
	f.free()
	GameState.review_goal = {"final": "big_bang", "step": adim, "ch": 9}
	GameState.set_outcome(9, "9.7")      # yanlış karar
	GameState.replay_scene()
	var y := await _kutu(ch.get_instance_id(), "1_yeniden_oyna", "chapter9")
	_bak("9 yeniden oynanınca adım var", y.ends_with(adim), y)
	GameState.set_outcome(9, "9.7")
	var e := get_tree().current_scene.get_instance_id()
	GameState.change_scene("res://scenes/chapter10l.tscn", false)
	y = await _kutu(e, "2_sonraki_bolum", "chapter10l")
	_bak("10'da yalnız final", y != "" and not adim in y and y.ends_with(tr("UI_CH15_FINAL_BIG_BANG")), y)
	e = get_tree().current_scene.get_instance_id()
	GameState.rewind_to(9)
	y = await _kutu(e, "3_bolumlerden_donus", "chapter9")
	_bak("9'a dönünce adım var", y.ends_with(adim), y)
	print("HEDEFDENE %s" % ("PASS" if iyi else "FAIL"))
	get_tree().quit(0 if iyi else 1)
