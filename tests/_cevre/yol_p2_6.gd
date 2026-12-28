extends "res://scripts/chapter6.gd"
## Yol denemesi (yol_dene.gd --asama=67): 6'nın kendi sahnesi (ordugâh), yalnız son anından başlar: çavuş otağın kapısından geri çevirdi


func _run() -> void:
	GameState.flags["route"] = "A"
	player.show_remote(true)
	player.global_position = Vector3(0, CampDay.height(0.0, OTAG_KAPI + 4.0) + 0.05, OTAG_KAPI + 4.0)
	player.face(Vector3(0, 1.6, OTAG_KAPI))
	await get_tree().create_timer(1.0, false).timeout
	hud.set_fade(0.0)
	phase = "done"


func bitir(o: String) -> void:
	_outcome = o
	await _end_chapter()
