extends Node
## 23'ün gerçek bölüm sonu: akış şemasında Esc → Kaydet → Devam → Esc → Ana menü (geçici kullanıcı klasöründe):
##   ET=sema SURE=600 bash kapak.sh 23 --bekle=6 --adet=0 --kodbekle=400 --kod='var t = load("res://tests/_cevre/sema_menu_dene.gd").new()|ch.get_tree().root.add_child(t)|t.kos(ch)'
## Kareler: kare/kapak/sema_*.jpg. Satırlar "SEMA ok|HATA …", sonda SEMADENE PASS/FAIL.

var iyi := true


func _bak(ad: String, kosul: bool, ek: Variant = "") -> void:
	print("SEMA %s %s %s" % ["ok" if kosul else "HATA", ad, ek])
	iyi = iyi and kosul


func _bekle(sn: float) -> void:
	await get_tree().create_timer(sn, true, false, true).timeout


func _olana(kosul: Callable, sn := 60.0) -> void:
	var t := Time.get_ticks_msec()
	while not kosul.call() and Time.get_ticks_msec() - t < sn * 1000.0:
		await get_tree().process_frame


func _tusla(kod: Key) -> void:
	for basili: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = kod
		e.physical_keycode = kod
		e.pressed = basili
		Input.parse_input_event(e)
		await _bekle(0.2)


func _cek(ad: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("C:/oyun/kare/kapak/sema_%s.jpg" % ad, 0.92)


func _dugme(m: Node, yazi: String) -> Button:
	for b: Button in m.find_children("*", "Button", true, false):
		if b.text.begins_with(yazi):
			return b
	return null


func kos(ch: Node) -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not "oyun_gecici" in ProjectSettings.globalize_path("user://"):
		print("SEMA HATA geçici kullanıcı klasörü değil, durdu")
		get_tree().quit(1)
		return
	for f in DirAccess.get_files_at("user://"):
		if f.begins_with("save_"):
			DirAccess.remove_absolute("user://" + f)
	get_tree().current_scene = ch
	var emanet: GDScript = load("res://scripts/acikdunya/emanet.gd")
	print("SEMA şehir=%s sıradaki=%s" % [IstBaglama.aktif_bolge, Siege.next_peek(23)])
	ch._outcome = "23.1"
	ch._end_chapter()
	await _olana(func() -> bool: return GameState.sema_bekliyor, 90.0)
	await _bekle(3.0)
	await _tusla(KEY_ESCAPE)
	await _olana(func() -> bool: return ch.hud._menu != null, 10.0)
	_bak("şemada menü açıldı", ch.hud._menu != null and GameState.sema_bekliyor and not GameState.changing)
	if ch.hud._menu == null:
		_bitir()
		return
	await _bekle(0.6)
	await _cek("menu")
	ch.hud._menu.show_slots(true)
	await _bekle(0.3)
	_dugme(ch.hud._menu, tr("UI_MENU_SLOT") % 1).pressed.emit()
	await _bekle(0.5)
	await _cek("yuva")
	var s: Dictionary = GameState.read_slot(1).get("sonraki", {})
	_bak("yuvada 24, 23'ün sonucuyla", String(s.get("path", "")) == "res://scenes/chapter24.tscn" and s["outcomes"].get(23, "") == "23.1", s.get("path", ""))
	ch.hud._menu.picked.emit("resume", 0)
	await _bekle(0.6)
	await _cek("devam")
	_bak("şema sürüyor", GameState.sema_bekliyor and not get_tree().paused)
	await _tusla(KEY_ESCAPE)
	await _olana(func() -> bool: return ch.hud._menu != null, 10.0)
	_dugme(ch.hud._menu, tr("UI_MENU_MAIN")).pressed.emit()
	await _olana(func() -> bool: return GameState.changing, 20.0)
	await _olana(func() -> bool: return get_tree().current_scene != null and "chapter1.tscn" in get_tree().current_scene.scene_file_path and not GameState.changing, 150.0)
	await _bekle(1.0)
	_bak("ana menüde bellekte şehir kalmadı", not emanet.call("var_mi") and not is_instance_valid(IstBaglama.kok), "bellek_mb=%.0f" % (Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0))
	_bak("Devam Et 24'ü açar", String(GameState.read_auto().get("sonraki", {}).get("path", "")).ends_with("chapter24.tscn"))
	_bitir()


func _bitir() -> void:
	print("SEMADENE %s" % ("PASS" if iyi else "FAIL"))
	get_tree().quit(0 if iyi else 1)
