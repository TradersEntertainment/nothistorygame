extends Node
## 37o hendeği: kalastan düşünce işaret düşülen yandaki merdivenin dibinde mi, oraya yürüyüp W ile çıkılıyor mu (görüntüsüz)
var n_ok := 0
var n_kal := 0


func esit(ad: String, a: Variant, b: Variant) -> void:
	if a == b:
		n_ok += 1
	else:
		n_kal += 1
	print("MSINA %s %s -> %s%s" % ["TAMAM" if a == b else "KALDI", ad, a, "" if a == b else "   beklenen: %s" % b])


func bekle(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	TranslationServer.set_locale("tr")
	GameState.pad = true
	var c38 = load("res://scripts/chapter38o.gd")
	for k in ["UI_OBJ38O_STAIR", "UI_OBJ38O_AYA", "UI_OBJ38O_AYA_DONE"]:
		var y := GameState.pad_text(String(c38._fmt(k, "3:20")).replace("Start:", "B:"))
		esit("boru " + k, y.contains("B: boru çalsın") and not y.contains("Start"), true)
	esit("B kirmizi dugme eylemi", InputMap.action_get_events("red_button").any(func(e): return e is InputEventJoypadButton and e.button_index == JOY_BUTTON_B), true)
	GameState.pad = false
	await get_tree().process_frame
	var ch: Node3D = Node3D.new()
	ch.set_script(load("res://tests/_cevre/metin_kod_37o.gd"))
	get_tree().root.add_child(ch)
	get_tree().current_scene = ch
	print("MSINA kuruldu")
	for yan in [1.0, -1.0]:
		await dus(ch, yan)
	print("MSINA BITTI gecen=%d kalan=%d" % [n_ok, n_kal])
	get_tree().quit()


func dus(ch: Node, yan: float) -> void:
	var pl = ch.player
	var once: int = ch.falls
	ch._plank_down = false
	ch._carrying_plank = false
	if yan < 0.0:      # kalas zaten yerinde: aşama yalnız geçişten sürer
		ch._plank_down = true
	pl.global_position = ch.PLANK_PILE + Vector3(2.0, 0.05, 0)
	GameState.autotest = true      # konuşma kendiliğinden geçer, kalası bot indirir
	ch._plank_phase()
	var t := 0.0
	while ch.hud._hedef_ham != tr("UI_OBJ37O_CROSS") and t < 20.0:
		await bekle(0.05)
		t += 0.05
	GameState.autotest = false     # bundan sonrası oyuncunun kendi yürüyüşü
	print("MSINA kalas %.1f sn, hedef %s" % [t, ch.hud._hedef_ham])
	pl.frozen = false
	pl.global_position = Vector3(ch.PLANK_X, ch.PLANK_Y + 0.3, (ch.EDGE_Z + ch.FAR_Z) * 0.5)
	t = 0.0
	while ch.falls == once and t < 8.0:
		ch._bal = 1.3 * yan
		await get_tree().process_frame
		t += get_process_delta_time()
	t = 0.0
	while ch.hud._hedef_ham != tr("UI_OBJ37O_CLIMBOUT") and t < 6.0:
		await bekle(0.05)
		t += 0.05
	var mer: Vector3 = ch._hendek_merdiven.get(yan, Vector3.ZERO)
	esit("isaret %s merdivende" % ("sag" if yan > 0.0 else "sol"), ch.hud.marker.target, mer + Vector3(0, 1.2, 0))
	print("MSINA oyuncu %s merdiven %s uzaklik %.1f m, eski isaret %s" % [pl.global_position, mer,
		pl.global_position.distance_to(mer), Vector3(ch.PLANK_X, ch._far_y() + 0.5, ch.FAR_Z)])
	await bekle(0.5)
	Input.action_press("move_forward")
	t = 0.0
	while t < 20.0 and pl.global_position.y < ch._far_y() - 0.3:
		if pl.ladder == null:
			pl.face(Vector3(mer.x, pl.global_position.y + 1.6, mer.z - 0.6))
		await bekle(0.05)
		t += 0.05
	Input.action_release("move_forward")
	esit("%s merdivenden W ile cikildi" % ("sag" if yan > 0.0 else "sol"), pl.global_position.y > ch._far_y() - 0.6, true)
	print("MSINA cikis %.1f sn %s far_y=%.2f" % [t, pl.global_position, ch._far_y()])
	pl.global_position = Vector3(ch.PLANK_X, ch._far_y() + 0.1, ch.FAR_Z - 0.6)      # geçiş döngüsü kapansın
	await bekle(0.5)
