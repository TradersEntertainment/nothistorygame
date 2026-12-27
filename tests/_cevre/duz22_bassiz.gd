extends Node
## Bölüm 22 gece tarifi, görüntüsüz: bassiz.sh res://tests/_cevre/duz22_bassiz.tscn


func _ready() -> void:
	GameState.chapter_outcomes[30] = "30.2"
	var ch: Node = (load("res://scenes/chapter22.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(3.0).timeout
	ch.add_child((load("res://tests/_cevre/duz22_tarif.gd") as GDScript).new())
