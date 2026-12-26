extends Node
## KUSATMA2: 21'in peribolosunda boş yer (engel dikdörtgenleri ve aday lağım yerleri)
func _ready() -> void:
	var s := SurSet.sec("21", false)
	print("K2ENGEL depo=", s.depo())
	for r in s._engel:
		print("K2ENGEL r ", r)
	for z in range(1, 15):
		var satir := ""
		for x in range(-32, 33):
			satir += "#" if s.engelde(Vector3(x, 0, z), false) else "."
		print("K2ENGEL z=%02d %s" % [z, satir])
	get_tree().quit()
