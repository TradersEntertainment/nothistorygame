extends "res://scripts/chapter23.gd"
## Yol denemesi (yol_dene.gd --asama=8): 23'ün kendi sahnesi, yalnız son anından başlar: tercüme bitti, heyet salondan çıkıyor


func _run() -> void:
	player.global_position = HALL + Vector3(5.6, 0.05, -0.3)
	player.face(city.emperor.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)
	await get_tree().create_timer(1.0, false).timeout
	hud.set_fade(0.0)


func bitir() -> void:
	_delegation_leaves()
	_outcome = "23.1"
	GameState.flags["ch23_deviation"] = 0
	Siege.record(23, _photo, "SIEGE_NOTE_23_1")
	await _end_chapter()
