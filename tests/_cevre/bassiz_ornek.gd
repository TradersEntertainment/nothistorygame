extends Node
## bassiz.sh için örnek mantık denemesi
func _ready() -> void:
	print("BASSIZ hazir ", Time.get_ticks_msec(), " ms")
	get_tree().quit()
