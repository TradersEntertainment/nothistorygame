extends Node
## Küçük ölçümler: statik değişkene örnek üstünden set() yazılıyor mu (yol.gd ıslık), 41o/37o ova kayması


class A extends Node:
	static var s = null


func _ready() -> void:
	var a := A.new()
	a.set("s", a)
	print("P5 set() statik: ", A.s == a)
	A.s = null
	a.s = a
	print("P5 nokta statik: ", A.s == a)
	var BB: Script = load("res://scripts/acikdunya/binek.gd")
	var b: Node = BB.new()
	b.set("son_at", b)
	print("P5 binek set: ", BB.son_at == b)
	BB.set("son_at", b)
	print("P5 binek betikten set: ", BB.son_at == b)
	BB.son_at = null
	b.free()
	a.free()
	for x: String in ["41o", "37o"]:
		var s := SurSet.sec(x)
		print("P5 ", x, " ofs=", s.ova_ofs())
	get_tree().quit()
