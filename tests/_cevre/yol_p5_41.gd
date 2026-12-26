extends "res://scripts/chapter41o.gd"
## Yol denemesi (yol_dene.gd --asama=41): 41o'nun kendi sahnesi, yalnız son anından başlar: talim bitti, hoca uğurladı


func _run() -> void:
	player.global_position = yard.at(Vector3(2.0, 0.1, 9.0))
	player.face(turgut.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)
	await get_tree().create_timer(1.0, false).timeout
	hud.set_fade(0.0)


func bitir() -> void:
	_outcome = "41O.1"
	await _end_chapter()
