extends Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var m := GameMenu.new("pause")
	add_child(m)
	await _yaz(m, "kok")
	m.show_slots(true)
	await _yaz(m, "yuva1")
	m.show_slots(true)
	await _yaz(m, "yuva2")
	m.show_slots(true)
	m._label("Kaydedildi. Hikmet Amca bir koli bandıyla mühürledi.", 18)
	await _yaz(m, "yuva3+yazi")
	m._layout()
	await _yaz(m, "yeniden _layout")
	m.show_slots(false)
	await _yaz(m, "yukle")
	m._confirm("Emin misin?", func() -> void: pass)
	await _yaz(m, "sor")
	m.show_slots(true)
	await _yaz(m, "yuva4")
	m.show_achievements()
	await _yaz(m, "basarim")
	m.show_quests()
	await _yaz(m, "gorev")
	get_tree().quit()


func _yaz(m: GameMenu, ad: String) -> void:
	for i in 12:
		await get_tree().process_frame
	var b := []
	for c in m._box.get_children():
		if c is Label:
			b.append((c as Label).size.round())
	print("BOY %s panel=%s etiket=%s" % [ad, m._panel.size.round(), b])
