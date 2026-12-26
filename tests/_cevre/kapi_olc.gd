extends Node
## Şehrin cadde evlerinin kapıları (ByzCity yereli): yol_satir_p7.gd'deki sayının ölçümü


func _ready() -> void:
	var c := ByzCity.new()
	var h := [6.2, 7.0, 6.6, 7.4]
	for i in 4:
		c._house(Vector3(-7.0, 0, 10.0 - i * 7.0), 5.5, 5.0, h[i % 4], 1, i)
		c._house(Vector3(7.0, 0, 10.0 - i * 7.0), 5.5, 5.0, h[(i + 2) % 4], -1, i + 5)
	for n in c.get_children():
		if n.has_meta("kapi"):
			print("KAPI ev=", n.position, " kapi=", n.position + (n.get_meta("kapi") as Vector3))
	c.free()
	get_tree().quit()
