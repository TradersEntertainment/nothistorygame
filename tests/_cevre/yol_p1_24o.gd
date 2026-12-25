extends "res://scripts/chapter24o.gd"
## Yol denemesi: 24o'nun kendi sahnesi, yalnız son anından başlar (sabah, Kadri'nin önü); bölüm sonu akışı aynen


func _run() -> void:
	_morning_sky()
	hud.set_fade(0.0)
	player.global_position = _gy(CampDay.KADRI_FRONT + Vector3(0.8, 0, 2.0)) + Vector3(0, 0.05, 0)
	player.face(day.kadri.global_position + Vector3(0, 1.5, 0))
	player.show_remote(true)
	player.item_handler = _on_item
	phase = "son"
	calmed = [true, true, true]


func bitir() -> void:
	_outcome = "24O.1"
	Siege.record(24, _photo, "SIEGE_NOTE_24O_1")
	await _end_chapter()
