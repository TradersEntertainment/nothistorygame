extends "res://scripts/chapter43o.gd"
## Yol denemesi (yol_p3_tam.gd): 43o'nun kendi sahnesi, yalnız son anından başlar. 43O.1: otağın önü, akşamüstü.
## 43O.2: gece, nöbetçi çadırının arkası, zinciri yeni çözülmüş (_chained'in bıraktığı yer)
static var son := "43O.1"


func _run() -> void:
	await get_tree().create_timer(1.0, false).timeout
	if son == "43O.2":
		day.make_night()
		player.global_position = _gy(Vector3(-24.0, 0, -30.0)) + Vector3(0, 0.05, 0.3)
	else:
		player.global_position = _gy(PLAYER_AT) + Vector3(0, 0.05, 0)
	player.face(_gy(CampDay.KITCHEN_SPAWN) + Vector3(0, 1.5, 0))
	player.show_remote(true)
	phase = "end"
	hud.set_fade(0.0)


func bitir() -> void:
	_outcome = son
	await _end_chapter()
