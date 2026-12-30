extends Node
## sinama.gd'nin sahne hâli: 4.8 yayın motoru --script ve sahne yolunu almaz, sahne override.cfg'den açılır


func _ready() -> void:
	var y: Object = (load("res://scripts/npc/hiz.gd") as GDScript).call("al")
	var n: int = -1 if y == null else int(y.call("sinama_kos"))
	print("HIZSINAMA ", "PASS" if n == 0 else "HATA", " farklı=", n)
	get_tree().quit(0 if n == 0 else 1)
