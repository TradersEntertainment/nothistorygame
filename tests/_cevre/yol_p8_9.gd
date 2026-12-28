extends "res://scripts/chapter9.gd"
## Yol denemesi (yol_dene.gd --asama=9, 9b, 9l, 9a, 9h): 9'un kendi sahnesi, yalnız son anından başlar: teklif kabul edildi


func _run() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--asama=9l") or a.begins_with("--asama=9a") or a.begins_with("--asama=9h"):      # Dragan, Theodoros ya da Lütfi'yle anlaştı
			var k: Person = miner if a.contains("9l") else day.lutfi if a.contains("9h") else theodoros
			if k == theodoros:
				k.position = THEO_POS
				k.visible = true
			player.global_position = k.global_position + (Vector3(1.6, 0.1, 1.8) if k == miner else Vector3(1.2, 0.05, -2.6))
			player.face(k.global_position + Vector3(0, 1.5, 0))
			player.show_remote(true)
			await get_tree().create_timer(1.0, false).timeout
			hud.set_fade(0.0)
			phase = "son"
			return
	var u := "--asama=9b" in OS.get_cmdline_user_args()
	var kisi: Node3D = day.urban if u else day.kadri
	player.global_position = CampDay.URBAN_POS + Vector3(1.4, 0.1, 2.6) if u else CampDay.KADRI_FRONT + Vector3(1.6, 0.1, 2.6)
	player.face(kisi.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)
	await get_tree().create_timer(1.0, false).timeout
	hud.set_fade(0.0)


func bitir(o: String) -> void:
	_set_outcome(o)
	await _end_chapter()
