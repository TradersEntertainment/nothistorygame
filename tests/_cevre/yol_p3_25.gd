extends "res://scripts/chapter25.gd"
## Yol denemesi (yol_p3_tam.gd): 25'in Osmanlı yanı, yalnız son anından başlar: otağın önü, ışıklı ordugâha bakıyor


func _run() -> void:
	await get_tree().create_timer(1.0, false).timeout
	player.global_position = _gy(OTAG + Vector3(4.0, 0, 18.0)) + Vector3(0, 0.05, 0)
	player.face(_gy(OTAG + Vector3(0, 0, 40.0)) + Vector3(0, 3.0, 0))
	player.show_remote(true)
	phase = "end"
	hud.set_fade(0.0)


func bitir() -> void:
	_outcome = "25.1"
	Siege.record(25, _photo, "SIEGE_NOTE_25O_1")
	await _end_chapter()
