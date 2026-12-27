extends Node
## Atanmış tuş adları yazıda doğru mu ve tuş değişince geçici ipuçları siliniyor mu (görüntüsüz):
##   bash C:/oyun/arac/bassiz.sh res://tests/_cevre/yazi_tus.tscn
const CH4 := "extends \"res://scripts/chapter4.gd\"\nfunc _ready() -> void:\n\tset_process(false)\n\tset_physics_process(false)\nfunc _exit_tree() -> void:\n\tpass\n"
var _hata := 0


func _bak(ad: String, ok: bool, ek := "") -> void:
	print("%s %s %s" % ["TAMAM" if ok else "HATA", ad, ek])
	_hata += int(not ok)


func _metinler(sutun: int) -> Dictionary:
	var d := {}
	var f := FileAccess.open("res://i18n/strings.csv", FileAccess.READ)
	while not f.eof_reached():
		var r := f.get_csv_line()
		if r.size() > sutun and r[0] != "":
			d[r[0]] = r[sutun]
	return d


func _ready() -> void:
	GameState.shots_dir = "yok"      # ayar diske yazılmaz
	GameState.pad = false
	GameState.settings["keys"] = {}
	GameState.apply_settings()
	var hepsi := [_metinler(1), _metinler(2)]
	# 1) Tuşlar varsayılanken hiçbir yazı değişmez
	var n := 0
	for d: Dictionary in hepsi:
		for k: String in d:
			n += int(GameState.pad_text(d[k]) != d[k])
	_bak("varsayilan", n == 0, str(n))
	# 2) Tek tek: yalnız o tuşu anlatan yazılar değişir
	for e: Array in [["kick", KEY_K], ["fly", KEY_U], ["cloak", KEY_O], ["use_item", KEY_Y]]:
		GameState.rebind(e[0], e[1])
		var deg := []
		for d: Dictionary in hepsi:
			for k: String in d:
				if not k.ends_with("_PAD") and GameState.pad_text(d[k]) != d[k]:
					deg.append(k + "=" + GameState.pad_text(d[k]).left(60))
		print("DEGISEN %s: %s" % [e[0], "\n   ".join(deg)])
		GameState.reset_keys()
	# 3) Ekrandaki yazılar
	var hud := Hud.new()
	add_child(hud)
	await get_tree().process_frame
	hud.set_held(1, "")
	var mg := MiniGame.new()
	for e: Array in [["interact", KEY_T], ["move_left", KEY_J], ["move_right", KEY_L], ["kick", KEY_K], ["use_item", KEY_Y], ["fez", KEY_N], ["jump", KEY_B]]:
		GameState.rebind(e[0], e[1])
	print("ELDE   ", hud._held_label.text)
	_bak("elde", hud._held_label.text.contains("/Y:") and not hud._held_label.text.contains("/G:"))
	for dil in ["tr", "en"]:
		TranslationServer.set_locale(dil)
		var t := GameState.pad_text(tr("UI_TUNER_HINT"))
		_bak("telsiz " + dil, t.begins_with("J / L:") and (t.contains("T'yi") or t.ends_with("hold T")), t)
		t = GameState.pad_text(GameState.tr_pad("UI_KICK_HINT"))
		_bak("tekme " + dil, t.begins_with("K / "), t)
		t = GameState.pad_text(tr("UI_BOAT_PATROL") % GameState.key_hint("CTRL"))
		print("DEVRIYE ", t)
		print("CIP ", GameState.pad_text("WASD"), " | ", GameState.pad_text(tr("UI_KEY_SPACE")), " | ", GameState.pad_text("Shift"))
	TranslationServer.set_locale("tr")
	mg.free()
	GameState.reset_keys()
	# 4) Bölüm 4: ipucu ekrandayken tuş değişir, süresi dolunca yine silinir; başka istem yazıldıysa ona dokunulmaz
	var sc := GDScript.new()
	sc.source_code = CH4
	sc.reload()
	var ch = sc.new()
	ch.hud = hud
	add_child(ch)
	var ham: String = tr("UI_HINT4B")
	ch._flash_prompt(ham, 0.6)
	GameState.rebind("move_left", KEY_J)
	_bak("4b yazi yeni tusla", hud._prompt.text.begins_with("J / D"), hud._prompt.text)
	await get_tree().create_timer(1.0).timeout
	_bak("4b silindi", hud._prompt.text == "", hud._prompt.text)
	ch._flash_prompt(ham, 0.6)
	hud.set_prompt("[E] başka")
	await get_tree().create_timer(1.0).timeout
	_bak("4b baska istem kaldi", hud._prompt.text == "[E] başka", hud._prompt.text)
	ch.phase = "sneak"
	ch._arguing = true
	ch._hint_4a()
	GameState.rebind("interact", KEY_T)
	_bak("4a yazi yeni tusla", hud._prompt.text.contains("[T]"), hud._prompt.text)
	await get_tree().create_timer(4.6).timeout
	_bak("4a silindi", hud._prompt.text == "", hud._prompt.text)
	print("YAZI_TUS %s hata=%d" % ["PASS" if _hata == 0 else "FAIL", _hata])
	get_tree().quit()
