extends Node3D
## tarayici_kare.gd'nin bir yolunu görüntüsüz dener: bassiz.sh res://tests/_cevre/tarayici_yol.tscn 18kese


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var bos := Node3D.new()
	add_child(bos)
	await get_tree().process_frame
	load("res://tests/_cevre/tarayici_kare.gd").new().kos(bos, null, "zincir:" + (a[0] if a.size() > 0 else "18kese"))
