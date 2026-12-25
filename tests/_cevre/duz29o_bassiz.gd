extends Node
## Bölüm 29o'nun oyuncu tarifi, görüntüsüz: bassiz.sh res://tests/_cevre/duz29o_bassiz.tscn


func _ready() -> void:
	var ch: Node = (load("res://scenes/chapter29o.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(ch)
	await get_tree().create_timer(1.5).timeout
	ch.add_child((load("res://tests/_cevre/duz29o_tarif.gd") as GDScript).new())
