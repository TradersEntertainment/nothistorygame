extends Node
## Yayın motoru (4.8) komuttan sahne almaz: arac/yayin_motor.sh istenen sahneyi YAYIN_SAHNE ile verir, burası ona geçer.


func _ready() -> void:
	var s := OS.get_environment("YAYIN_SAHNE")
	get_tree().change_scene_to_file.call_deferred(s if s != "" else "res://scenes/main.tscn")
