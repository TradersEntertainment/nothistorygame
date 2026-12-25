extends "res://scripts/chapter43o.gd"
## Yol denemesi: 43o'nun kendi sahnesi, yalnız son anından başlar (akşamüstü, serbest); bölüm sonunu yol.gd'ye bırakır


func _run() -> void:
	hud.set_fade(0.0)
	player.show_remote(true)
	player.frozen = false


func bitir() -> void:
	GameState.son_sonuc = {"yol": scene_file_path, "id": "43O.1"}
	GameState._yol_aday = "res://scenes/chapter25.tscn"
	GameState.change_scene("res://scenes/chapter25.tscn")
