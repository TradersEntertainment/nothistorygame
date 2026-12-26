extends "res://tests/_cevre/savas_20o_d.gd"
## Savaş ekibi: 20o gecesi, yürüyen botun (=yuru) gözünden: akşam, gece yürüyüşü, tüfek, koşu, tepedeki dövüş, dönüş.
## kapak.sh 20o --autotest=yuru --kod='load("res://tests/_cevre/savas_20o_f.gd").new().kos(ch, pl)'

func kos(c: Node, p: Player) -> void:
	ch = c
	pl = p
	ch.get_tree().root.add_child(self)
	process_mode = Node.PROCESS_MODE_ALWAYS
	var sayfa := 1
	var son := 0
	var evre := ""
	var n_evre := {}
	var ARA := {"evening": 5200, "assault": 1900, "rush": 1100, "geri": 1500}
	var TAVAN := {"evening": 4, "assault": 16, "rush": 26, "geri": 14}
	while is_instance_valid(ch) and ch.is_inside_tree():
		await get_tree().process_frame
		if not is_instance_valid(ch) or not is_instance_valid(pl):
			break
		var f := String(ch.phase)
		if not ARA.has(f) or ch.hud.is_faded():
			continue
		if f != evre:
			evre = f
			son = 0
		if ch.phase == "geri":      # omuzdaki yaralının kolu yalnız gerçek hızda sarılır
			GameState.pace = true
		var simdi := Time.get_ticks_msec()
		for t in ch.get_children():      # nişan anı: mazgaldaki 40 m öteden seçiliyor mu
			if t is Handgun and float(t.get("_aim")) > 0.85 and simdi - int(get_meta("nisan", 0)) > 1200 and int(n_evre.get("nisan", 0)) < 5:
				set_meta("nisan", simdi)
				n_evre["nisan"] = int(n_evre.get("nisan", 0)) + 1
				await _al("nisan")
		if simdi - son < int(ARA[f]) or int(n_evre.get(f, 0)) >= int(TAVAN[f]):
			continue
		son = simdi
		n_evre[f] = int(n_evre.get(f, 0)) + 1
		await _al("%s %s hp=%.0f" % [f, pl.global_position.snapped(Vector3.ONE * 0.1), pl.hp])
		if kl.size() >= 15:
			await _sayfa("f%d" % sayfa)
			sayfa += 1
		if f == "geri" and int(n_evre[f]) >= int(TAVAN[f]):
			break
	await _sayfa("f%d" % sayfa)


