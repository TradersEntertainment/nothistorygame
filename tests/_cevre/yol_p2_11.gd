extends "res://scripts/chapter11.gd"
## Yol denemesi (yol_dene.gd --asama=11): 11'in kendi sahnesi, yalnız son anından başlar: Nihat Tolga'ya katıldı, oyuncu Tolga


func _run() -> void:
	_tolga_at = KITCHEN_TOLGA
	if tolga_npc:
		tolga_npc.global_position = KITCHEN_TOLGA
	await _switch_to_tolga()
	hud.set_fade(0.0)
	phase = "son"


func bitir(o: String) -> void:
	_outcome = o
	GameState.flags["nihat_joined"] = true
	await _end_chapter()
