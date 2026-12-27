extends "res://scripts/chapter17o.gd"
## Yol denemesi (yol_dene.gd --asama=7): 17o'nun kendi sahnesi, yalnız son anından başlar: şafak sökmüş, Tolga Kadri'nin yanında


func _run() -> void:
	await get_tree().create_timer(1.0, false).timeout
	_pours = POUR_GOAL
	_safak(true)
	player.global_position = KADRI_AT + Vector3(-0.4, 0.05, -2.0)
	player.face(KADRI_AT + Vector3(0, 1.5, 0))
	player.show_remote(true)
	phase = "end"
	hud.set_fade(0.0)


func bitir() -> void:
	_outcome = "17O.1"
	Siege.record(17, _photo, "SIEGE_NOTE_17O_1")
	await _end_chapter()
