extends Node
## Yayın motoru (4.8) komuttan sahne almaz: arac/yayin_motor.sh istenen sahneyi YAYIN_SAHNE ile verir, burası ona geçer.


func _ready() -> void:
	var s := OS.get_environment("YAYIN_SAHNE")
	# Menüden geçen koşuda ağır betikler bu ara karede derlenmesin (GameState._process): yoksa menünün arka hazırlığı ve gerçek açılış süresi
	# hiç ölçülmez. Oyuncunun açılışında bu ara kare yoktur; boot.gd kararı kendisi verir
	if s == "" or s.get_file() in ["main.tscn", "menu_olc.tscn", "takil_olc.tscn"]:
		load("res://scripts/veri/hazirlik.gd").menude = true
	get_tree().change_scene_to_file.call_deferred(s if s != "" else "res://scenes/main.tscn")
